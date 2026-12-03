package io.github.micw.openphotoframe

import android.app.AlarmManager
import android.app.PendingIntent
import android.app.admin.DevicePolicyManager
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageInstaller
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.Process
import android.util.Log
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * Handles app self-update via Flutter Method Channel (GitHub releases, opt-in).
 *
 * Uses [PackageInstaller], which covers both cases with a single code path:
 * - As Device Owner the install runs silently (no system dialog).
 * - Otherwise the system shows its install confirmation, which we launch from
 *   the STATUS_PENDING_USER_ACTION callback.
 */
class UpdaterHandler(private val context: Context) {
    companion object {
        private const val TAG = "UpdaterHandler"
        private const val CHANNEL = "io.github.micw.openphotoframe/updater"
        private const val INSTALL_ACTION = "io.github.micw.openphotoframe.INSTALL_STATUS"

        // Separate from Flutter's own config store (a plain SharedPreferences
        // file, not the JSON file JsonConfigService writes) so the result of
        // an install attempt survives even when the process is killed or
        // rebooted mid-flight before Flutter-side code gets a chance to
        // persist anything - PackageInstaller's result arrives via broadcast
        // to this native receiver, often right as the process is being torn
        // down. Read back through the "getLastInstallDiagnostics" method
        // call so a silent/unattended install failure is no longer invisible
        // - the Settings screen can show exactly what happened instead of
        // the update just quietly never taking effect.
        private const val DIAG_PREFS = "update_diagnostics"
        private const val KEY_STATUS_CODE = "last_install_status_code"
        private const val KEY_STATUS_MESSAGE = "last_install_status_message"
        private const val KEY_STATUS_TIME = "last_install_time"
    }

    private val devicePolicyManager: DevicePolicyManager by lazy {
        context.getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
    }

    // Same admin receiver used for Device Owner / Device Admin elsewhere
    // (ScreenControlHandler) - this app is provisioned as its own device
    // owner via this component, which is also what DevicePolicyManager.reboot()
    // requires as its admin argument.
    private val adminComponent: ComponentName by lazy {
        ComponentName(context, ScreenAdminReceiver::class.java)
    }

    private var statusReceiverRegistered = false

    fun configureChannel(flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "isDeviceOwner" -> result.success(isDeviceOwner())
                "getSupportedAbis" -> result.success(Build.SUPPORTED_ABIS.toList())
                "getLastInstallDiagnostics" -> result.success(getLastInstallDiagnostics())
                "installApk" -> {
                    val path = call.argument<String>("path")
                    if (path == null) {
                        result.error("INVALID_ARGUMENT", "path is required", null)
                    } else {
                        installApk(path, result)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun recordInstallStatus(statusCode: Int, message: String?) {
        try {
            context.getSharedPreferences(DIAG_PREFS, Context.MODE_PRIVATE).edit()
                .putInt(KEY_STATUS_CODE, statusCode)
                .putString(KEY_STATUS_MESSAGE, message)
                .putLong(KEY_STATUS_TIME, System.currentTimeMillis())
                .apply()
        } catch (e: Exception) {
            Log.w(TAG, "Failed to record install status", e)
        }
    }

    private fun getLastInstallDiagnostics(): Map<String, Any?> {
        val prefs = context.getSharedPreferences(DIAG_PREFS, Context.MODE_PRIVATE)
        if (!prefs.contains(KEY_STATUS_CODE)) {
            return mapOf("hasData" to false)
        }
        return mapOf(
            "hasData" to true,
            "statusCode" to prefs.getInt(KEY_STATUS_CODE, -999),
            "statusMessage" to prefs.getString(KEY_STATUS_MESSAGE, null),
            "timeMillis" to prefs.getLong(KEY_STATUS_TIME, 0L),
        )
    }

    private fun isDeviceOwner(): Boolean {
        return try {
            devicePolicyManager.isDeviceOwnerApp(context.packageName)
        } catch (e: Exception) {
            Log.w(TAG, "isDeviceOwner check failed", e)
            false
        }
    }

    private fun installApk(apkPath: String, result: MethodChannel.Result) {
        try {
            val apk = File(apkPath)
            if (!apk.exists()) {
                result.error("FILE_NOT_FOUND", "APK not found: $apkPath", null)
                return
            }

            registerStatusReceiverOnce()
            stopKeepAliveServiceForInstall()

            val installer = context.packageManager.packageInstaller
            val params = PackageInstaller.SessionParams(
                PackageInstaller.SessionParams.MODE_FULL_INSTALL
            )
            // As of Android 12 (API 31), a device owner's own PackageInstaller
            // session still shows the system install-confirmation screen
            // unless this is explicitly opted out of - being device owner is
            // no longer enough by itself. Without this, a silent/unattended
            // update sits waiting at that confirmation screen forever on a
            // kiosk device with no one to tap it, which looks exactly like
            // "the update process runs but never actually takes effect".
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && isDeviceOwner()) {
                params.setRequireUserAction(PackageInstaller.SessionParams.USER_ACTION_NOT_REQUIRED)
            }
            val sessionId = installer.createSession(params)
            installer.openSession(sessionId).use { session ->
                session.openWrite("package", 0, apk.length()).use { out ->
                    apk.inputStream().use { input -> input.copyTo(out) }
                    session.fsync(out)
                }

                val intent = Intent(INSTALL_ACTION).setPackage(context.packageName)
                val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    PendingIntent.FLAG_MUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
                } else {
                    PendingIntent.FLAG_UPDATE_CURRENT
                }
                val pending = PendingIntent.getBroadcast(context, sessionId, intent, flags)
                session.commit(pending.intentSender)
            }

            Log.i(TAG, "Install session committed (deviceOwner=${isDeviceOwner()})")
            result.success(true)
        } catch (e: Exception) {
            Log.e(TAG, "installApk failed", e)
            result.error("INSTALL_FAILED", e.message, null)
        }
    }

    /**
     * Stops the Keep Alive foreground service (if running) right before an
     * install is attempted.
     *
     * That service is `START_STICKY` and actively watches for MainActivity to
     * disappear so it can relaunch it (see [KeepAliveService] /
     * [MainActivityRestartScheduler]) - exactly what the system needs to do
     * for a moment while it swaps in the new APK. Left running, it keeps
     * fighting that swap (immediately relaunching the old process, or having
     * the system immediately respawn the sticky service), which matches what
     * was observed: an install/update attempted while the app is actively
     * running tends to fail or never actually take effect, while closing the
     * app first and installing lets it go through cleanly. Stopping it here
     * removes that interference for the duration of the install; it comes
     * back on its own the next time the slideshow screen starts (including
     * after the post-install restart/reboot), so this isn't a permanent
     * change to the user's Keep Alive setting.
     */
    private fun stopKeepAliveServiceForInstall() {
        try {
            context.stopService(Intent(context, KeepAliveService::class.java))
        } catch (e: Exception) {
            Log.w(TAG, "Failed to stop Keep Alive Service before install", e)
        }
    }

    private fun registerStatusReceiverOnce() {
        if (statusReceiverRegistered) return
        statusReceiverRegistered = true

        val receiver = object : BroadcastReceiver() {
            override fun onReceive(c: Context, intent: Intent) {
                val statusMessage = intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE)
                when (val status = intent.getIntExtra(PackageInstaller.EXTRA_STATUS, -999)) {
                    PackageInstaller.STATUS_PENDING_USER_ACTION -> {
                        // Not a terminal outcome by itself, but worth recording:
                        // if this is the LAST status ever seen for an install
                        // (never followed by SUCCESS or a failure), that in
                        // itself means the install got stuck waiting for a tap
                        // nobody gave it - exactly the silent-failure mode this
                        // diagnostics channel exists to surface.
                        recordInstallStatus(status, statusMessage)
                        @Suppress("DEPRECATION")
                        val confirm = intent.getParcelableExtra<Intent>(Intent.EXTRA_INTENT)
                        confirm?.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        if (confirm != null) {
                            context.startActivity(confirm)
                        } else {
                            Log.w(TAG, "Pending user action but no confirm intent")
                        }
                    }
                    PackageInstaller.STATUS_SUCCESS -> {
                        Log.i(TAG, "Update installed successfully - restarting app")
                        recordInstallStatus(status, statusMessage)
                        scheduleRestartAndKill()
                    }
                    else -> {
                        Log.w(TAG, "Install status=$status msg=$statusMessage")
                        recordInstallStatus(status, statusMessage)
                    }
                }
            }
        }

        val filter = IntentFilter(INSTALL_ACTION)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            context.registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("UnspecifiedRegisterReceiverFlag")
            context.registerReceiver(receiver, filter)
        }
    }

    /**
     * After a successful install, the currently-running process still has the
     * OLD code loaded in memory (installing an APK does not by itself restart
     * a running app), so the update appears to "do nothing" until the app is
     * manually force-stopped and reopened. As Device Owner, a full device
     * reboot is the cleanest way to make the update take effect (also
     * clearing out anything else holding onto the old build), so that's
     * preferred when available; otherwise we fall back to scheduling a
     * relaunch via AlarmManager (so it fires even after our process is gone)
     * and killing our own process - when the alarm fires a moment later,
     * Android starts a brand new process, which loads the newly installed
     * APK.
     */
    private fun scheduleRestartAndKill() {
        if (isDeviceOwner()) {
            try {
                Log.i(TAG, "Device owner - rebooting so the update takes effect cleanly")
                devicePolicyManager.reboot(adminComponent)
                return
            } catch (e: Exception) {
                Log.w(TAG, "DevicePolicyManager.reboot() failed, falling back to app-only restart", e)
            }
        }

        try {
            val relaunch = context.packageManager.getLaunchIntentForPackage(context.packageName)
            if (relaunch == null) {
                Log.w(TAG, "No launch intent found for self-restart; app will use the new code on next manual launch")
                return
            }
            relaunch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK)

            val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            } else {
                PendingIntent.FLAG_UPDATE_CURRENT
            }
            val pending = PendingIntent.getActivity(context, 0, relaunch, flags)

            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            // A plain (inexact) alarm needs no extra permission and a second
            // or two of delay is irrelevant here - we just need it to fire
            // after our process has already been killed below.
            alarmManager.set(AlarmManager.RTC, System.currentTimeMillis() + 1500, pending)
        } catch (e: Exception) {
            Log.w(TAG, "Failed to schedule self-restart", e)
            return
        }

        // Give the alarm a brief moment to be registered with the system
        // before we tear down this process.
        Handler(Looper.getMainLooper()).postDelayed({
            Log.i(TAG, "Killing process so the scheduled restart loads the updated app")
            Process.killProcess(Process.myPid())
        }, 300)
    }
}
