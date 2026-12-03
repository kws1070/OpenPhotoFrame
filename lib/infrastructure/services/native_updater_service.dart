import 'dart:io';
import 'package:flutter/services.dart';
import 'package:logging/logging.dart';

/// Thin wrapper around the native updater channel.
///
/// Provides Device Owner detection and APK installation via the Android
/// PackageInstaller (silent when Device Owner, otherwise a system prompt).
class NativeUpdaterService {
  static const _channel = MethodChannel('io.github.micw.openphotoframe/updater');
  static final _log = Logger('NativeUpdaterService');

  static bool get isSupported => Platform.isAndroid;

  /// Whether this app is the Device Owner (enables silent install).
  static Future<bool> isDeviceOwner() async {
    if (!isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>('isDeviceOwner') ?? false;
    } catch (e) {
      _log.warning('isDeviceOwner failed', e);
      return false;
    }
  }

  /// The device's supported ABIs, most preferred first (e.g. arm64-v8a).
  static Future<List<String>> getSupportedAbis() async {
    if (!isSupported) return const [];
    try {
      final result = await _channel.invokeMethod<List<dynamic>>('getSupportedAbis');
      return result?.map((e) => '$e').toList() ?? const [];
    } catch (e) {
      _log.warning('getSupportedAbis failed', e);
      return const [];
    }
  }

  /// Installs the APK at [path]. Silent when Device Owner, otherwise the
  /// system shows its install confirmation dialog.
  static Future<bool> installApk(String path) async {
    if (!isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>('installApk', {'path': path}) ??
          false;
    } catch (e) {
      _log.warning('installApk failed', e);
      return false;
    }
  }

  /// The outcome of the most recent install attempt, as reported by
  /// PackageInstaller's own status broadcast (see UpdaterHandler.kt). Null
  /// if no install has been attempted yet (or the native side couldn't be
  /// reached). This is what makes a silent/unattended install failure
  /// visible instead of the update just never taking effect with no trace.
  static Future<InstallDiagnostics?> getLastInstallDiagnostics() async {
    if (!isSupported) return null;
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>(
        'getLastInstallDiagnostics',
      );
      if (result == null || result['hasData'] != true) return null;
      return InstallDiagnostics(
        statusCode: result['statusCode'] as int? ?? -999,
        statusMessage: result['statusMessage'] as String?,
        time: result['timeMillis'] != null
            ? DateTime.fromMillisecondsSinceEpoch(result['timeMillis'] as int)
            : null,
      );
    } catch (e) {
      _log.warning('getLastInstallDiagnostics failed', e);
      return null;
    }
  }
}

/// Result of the most recent PackageInstaller install attempt.
class InstallDiagnostics {
  const InstallDiagnostics({
    required this.statusCode,
    this.statusMessage,
    this.time,
  });

  final int statusCode;
  final String? statusMessage;
  final DateTime? time;

  /// Whether the last attempt actually succeeded (PackageInstaller.STATUS_SUCCESS == 0).
  bool get succeeded => statusCode == 0;

  /// Whether the install got stuck waiting for a confirmation tap that never
  /// came (PackageInstaller.STATUS_PENDING_USER_ACTION == 1) - the classic
  /// "silent update" trap on an unattended kiosk device.
  bool get stuckPendingUserAction => statusCode == 1;

  /// Human-readable (Korean) summary for display in Settings.
  String describe() {
    if (succeeded) return '마지막 설치 성공';
    if (stuckPendingUserAction) {
      return '마지막 설치가 확인 화면에서 멈춤 (아무도 눌러줄 수 없어 완료되지 못함)';
    }
    final msg = statusMessage;
    return '마지막 설치 실패 (코드 $statusCode${msg != null && msg.isNotEmpty ? ': $msg' : ''})';
  }
}
