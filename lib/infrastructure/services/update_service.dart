import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:logging/logging.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

import '../../domain/interfaces/config_provider.dart';
import 'native_updater_service.dart';

/// A release available on GitHub.
class UpdateInfo {
  const UpdateInfo({
    required this.version,
    required this.tag,
    required this.downloadUrl,
    required this.assetName,
    this.releaseNotes,
    this.buildCommitCount,
  });

  /// Display version/build label (e.g. "1.11.0" for a tagged release, or
  /// "dev-0083" for a continuous build from master).
  final String version;
  final String tag;
  final String downloadUrl;
  final String assetName;
  final String? releaseNotes;

  /// Commit count embedded in the dev build's filename (the `dev-NNNN`
  /// segment). Used to compare two untagged dev builds when a semantic
  /// version comparison isn't meaningful (pubspec version stays the same
  /// across commits). Null for a proper tagged release.
  final int? buildCommitCount;
}

typedef UpdatePromptCallback = void Function(UpdateInfo info);

/// Opt-in self-update against GitHub releases.
///
/// Checks at most once per [_checkInterval], compares against the installed
/// version, and either installs silently (Device Owner + opt-in) or asks the
/// UI to prompt the user. Not included in Play Store builds.
class UpdateService extends ChangeNotifier with WidgetsBindingObserver {
  UpdateService({
    required ConfigProvider configProvider,
    Dio? dio,
  })  : _config = configProvider,
        _dio = dio ?? Dio();

  // Points at this fork, which publishes continuous dev builds to the
  // `dev-latest` pre-release on every push to master.
  static const _owner = 'kws1070';
  static const _repo = 'OpenPhotoFrame';
  static const _devTag = 'dev-latest';

  /// Commit count this running build was compiled from (injected via
  /// `--dart-define=BUILD_COMMIT_COUNT=...` in the CI workflow). 0 if the
  /// build didn't set it (e.g. a local build made without the CI workflow).
  static const _buildCommitCount = int.fromEnvironment(
    'BUILD_COMMIT_COUNT',
    defaultValue: 0,
  );

  /// The commit count this running build was compiled from. Used to confirm
  /// whether a previously-attempted update actually took effect (see
  /// SlideshowScreen._showWhatsNewIfPending) - comparing this against what
  /// was pending is what tells a genuinely-applied update apart from an
  /// install that silently never completed.
  static int get runningBuildCommitCount => _buildCommitCount;

  /// Periodic fallback interval while the app keeps running. Checking once a
  /// day is plenty for a continuous dev-build feed - the point is to not
  /// require the user to open Settings and tap "check now" themselves.
  static const _checkInterval = Duration(hours: 24);

  /// Minimum gap between opportunistic checks (app start / resume) so frequent
  /// restarts or wake-ups don't hammer GitHub, and so a resume shortly after
  /// the daily periodic check doesn't immediately check again.
  static const _minCheckGap = Duration(hours: 20);

  final ConfigProvider _config;
  final Dio _dio;
  final _log = Logger('UpdateService');

  Timer? _timer;
  bool _busy = false;

  /// Invoked when a (non-silent) update should be presented to the user.
  UpdatePromptCallback? onUpdateAvailable;

  double? _downloadProgress;
  double? get downloadProgress => _downloadProgress;

  bool _installing = false;
  bool get isInstalling => _installing;

  void start() {
    if (!Platform.isAndroid) return;
    _timer?.cancel();
    // 8h periodic fallback while the app stays alive.
    _timer = Timer.periodic(_checkInterval, (_) => checkForUpdate());
    // Check on every resume (e.g. the frame waking from its night schedule),
    // and once at startup.
    WidgetsBinding.instance.addObserver(this);
    unawaited(_maybeCheckOpportunistic());
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_maybeCheckOpportunistic());
    }
  }

  /// A check triggered by app start or resume, throttled to at most once per
  /// [_minCheckGap] so restarts/wake-ups don't check too often.
  Future<void> _maybeCheckOpportunistic() async {
    if (!_config.autoUpdateEnabled) return;
    final last = _config.autoUpdateLastCheck;
    if (last != null && DateTime.now().difference(last) < _minCheckGap) {
      return;
    }
    await checkForUpdate();
  }

  /// Checks GitHub for a newer release. Returns the update if a newer one is
  /// available (and not skipped), else null. Triggers the silent install or the
  /// prompt callback as configured.
  Future<UpdateInfo?> checkForUpdate({bool manual = false}) async {
    if (!Platform.isAndroid) return null;
    if (!manual && !_config.autoUpdateEnabled) return null;
    if (_busy) return null;
    _busy = true;
    try {
      final info = await _fetchLatest();
      _config.autoUpdateLastCheck = DateTime.now();
      await _config.save();
      if (info == null) return null;

      if (!await _isNewer(info)) {
        _log.info(
          'No newer build available (current build #$_buildCommitCount, '
          'latest ${info.version})',
        );
        return null;
      }
      if (!manual && _config.autoUpdateSkippedVersion == info.version) {
        _log.info('Update ${info.version} was skipped by user');
        return null;
      }

      if (_config.autoUpdateSilent && await NativeUpdaterService.isDeviceOwner()) {
        _log.info('Silently updating to ${info.version}');
        await downloadAndInstall(info);
      } else {
        onUpdateAvailable?.call(info);
      }
      return info;
    } catch (e, st) {
      _log.warning('Update check failed', e, st);
      return null;
    } finally {
      _busy = false;
    }
  }

  /// Whether [info] is newer than the running build. Prefers comparing the
  /// dev-build commit counts (reliable for continuous `dev-latest` builds,
  /// where the pubspec version doesn't change between commits); falls back
  /// to semantic version comparison for a proper tagged release, or if this
  /// build wasn't compiled with the commit count embedded.
  Future<bool> _isNewer(UpdateInfo info) async {
    final remoteCount = info.buildCommitCount;
    if (remoteCount != null && _buildCommitCount > 0) {
      return remoteCount > _buildCommitCount;
    }
    final pkg = await PackageInfo.fromPlatform();
    return _compareVersions(info.version, pkg.version) > 0;
  }

  Future<UpdateInfo?> _fetchLatest() async {
    final res = await _dio.get(
      'https://api.github.com/repos/$_owner/$_repo/releases/tags/$_devTag',
      options: Options(
        responseType: ResponseType.json,
        headers: {'Accept': 'application/vnd.github+json'},
      ),
    );

    final data = res.data as Map<String, dynamic>;
    final body = data['body'] as String?;

    final assets = (data['assets'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final abis = await NativeUpdaterService.getSupportedAbis();
    final asset = _pickAsset(assets, abis);
    if (asset == null) {
      _log.warning('No installable APK asset found in $_devTag release');
      return null;
    }

    final assetName = '${asset['name']}';
    final commitCount = _parseCommitCount(assetName);
    final version = _parseVersionPrefix(assetName) ?? _devTag;

    return UpdateInfo(
      version: version,
      tag: _devTag,
      downloadUrl: '${asset['browser_download_url']}',
      assetName: assetName,
      releaseNotes: body,
      buildCommitCount: commitCount,
    );
  }

  /// Extracts the commit-count segment from a dev build's filename, e.g.
  /// "OpenPhotoFrame-1.12.98-dev-0098-arm64-v8a.apk" -> 98.
  int? _parseCommitCount(String assetName) {
    final match = RegExp(r'-dev-(\d+)-').firstMatch(assetName);
    if (match == null) return null;
    return int.tryParse(match.group(1)!);
  }

  /// Extracts the actual app version embedded in a build's filename, e.g.
  /// "OpenPhotoFrame-1.12.98-dev-0098-arm64-v8a.apk" -> "1.12.98". CI sets
  /// this as the APK's own `--build-name`, so it's the same version the
  /// installed app reports via PackageInfo once that build is running -
  /// letting [currentVersionLabel] and this stay in sync.
  String? _parseVersionPrefix(String assetName) {
    final match =
        RegExp(r'OpenPhotoFrame-(\d+\.\d+\.\d+)-').firstMatch(assetName);
    return match?.group(1);
  }

  /// Picks the APK asset matching the device ABI, falling back to a universal
  /// APK (no ABI tag) and finally the first APK.
  Map<String, dynamic>? _pickAsset(
    List<Map<String, dynamic>> assets,
    List<String> abis,
  ) {
    final apks = assets
        .where((a) => '${a['name']}'.toLowerCase().endsWith('.apk'))
        .toList();
    if (apks.isEmpty) return null;

    for (final abi in abis) {
      for (final apk in apks) {
        if ('${apk['name']}'.toLowerCase().contains(abi.toLowerCase())) {
          return apk;
        }
      }
    }
    for (final apk in apks) {
      final name = '${apk['name']}'.toLowerCase();
      if (!name.contains('arm') && !name.contains('x86')) return apk;
    }
    return apks.first;
  }

  /// Compares two dotted versions. Returns >0 if [a] is newer than [b].
  int _compareVersions(String a, String b) {
    List<int> parse(String v) => v
        .split(RegExp(r'[+\- ]'))
        .first
        .split('.')
        .map((part) => int.tryParse(part.trim()) ?? 0)
        .toList();

    final pa = parse(a);
    final pb = parse(b);
    final len = pa.length > pb.length ? pa.length : pb.length;
    for (var i = 0; i < len; i++) {
      final x = i < pa.length ? pa[i] : 0;
      final y = i < pb.length ? pb[i] : 0;
      if (x != y) return x.compareTo(y);
    }
    return 0;
  }

  /// Remembers [info] as skipped so it is not prompted again.
  Future<void> skip(UpdateInfo info) async {
    _config.autoUpdateSkippedVersion = info.version;
    await _config.save();
  }

  /// Downloads the APK and triggers installation (silent or prompted).
  Future<bool> downloadAndInstall(UpdateInfo info) async {
    if (_installing) return false;
    _installing = true;
    _downloadProgress = 0;
    notifyListeners();
    try {
      final dir = await getTemporaryDirectory();
      // Every build has a distinct, commit-numbered asset filename (see
      // _parseCommitCount below), so without this, each day's download would
      // land next to every previous day's and never get cleaned up - on a
      // device with limited storage that adds up fast. Clear out anything
      // left over from a previous run (e.g. one that crashed or was killed
      // before reaching the cleanup below) before starting a new download.
      await _deleteLeftoverDownloadedApks(dir);

      final file = File('${dir.path}/${info.assetName}');
      await _dio.download(
        info.downloadUrl,
        file.path,
        onReceiveProgress: (received, total) {
          if (total > 0) {
            _downloadProgress = received / total;
            notifyListeners();
          }
        },
      );
      _downloadProgress = null;
      notifyListeners();

      // Save what's changing BEFORE triggering the install: once the install
      // succeeds the app (and, if the device reboots, the whole process
      // list) is torn down, so this is the only chance to persist it for the
      // "what's new" dialog to read back on the next app start.
      _config.pendingUpdateVersion = info.version;
      _config.pendingUpdateChangelog = _extractChangelog(info.releaseNotes);
      _config.pendingUpdateBuildCommitCount = info.buildCommitCount;
      await _config.save();

      final installInitiated = await NativeUpdaterService.installApk(file.path);

      // installApk() only returns after the APK's bytes have already been
      // copied into the PackageInstaller session and fsynced (see
      // UpdaterHandler.kt), so our downloaded copy is safe to delete here
      // regardless of whether the install itself goes on to succeed - it's
      // no longer needed either way.
      await _deleteIfExists(file);

      return installInitiated;
    } catch (e, st) {
      _log.warning('Download/install failed', e, st);
      return false;
    } finally {
      _installing = false;
      _downloadProgress = null;
      notifyListeners();
    }
  }

  /// Pulls the human-readable "what's new" line out of the dev-latest
  /// release body (see build-apk.yml), which looks like:
  ///   Latest development build from master branch.
  ///
  ///   **What's new:** <commit subject>
  ///
  ///   Commit: <sha>
  ///   Built: <timestamp>
  /// Falls back to the raw body (or null) if that line isn't found, e.g. for
  /// an older release created before this format existed.
  static String? _extractChangelog(String? body) {
    if (body == null) return null;
    final match = RegExp(r"\*\*What's new:\*\*\s*(.+)").firstMatch(body);
    final extracted = match?.group(1)?.trim();
    if (extracted != null && extracted.isNotEmpty) return extracted;
    return body.trim().isEmpty ? null : body.trim();
  }

  /// Best-effort delete; a missing or locked file is not worth failing the
  /// whole update over.
  Future<void> _deleteIfExists(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e, st) {
      _log.warning('Failed to delete downloaded APK ${file.path}', e, st);
    }
  }

  /// Removes any previously-downloaded update APKs still sitting in [dir].
  /// Every build has a distinct, commit-numbered filename (OpenPhotoFrame
  /// -dev-NNNN-...apk), so these never get overwritten by a later download -
  /// only an explicit cleanup like this one removes them.
  Future<void> _deleteLeftoverDownloadedApks(Directory dir) async {
    try {
      await for (final entity in dir.list()) {
        if (entity is File &&
            entity.path.toLowerCase().endsWith('.apk') &&
            entity.uri.pathSegments.last.startsWith('OpenPhotoFrame')) {
          await _deleteIfExists(entity);
        }
      }
    } catch (e, st) {
      _log.warning('Failed to scan for leftover downloaded APKs', e, st);
    }
  }

  /// Human-readable label for the build actually running right now, e.g.
  /// "1.12.98". CI gives every build its own actual version name (the patch
  /// number is the commit count, via `--build-name` - see build-apk.yml), so
  /// the real package version already goes up by one with every build; this
  /// just reads it back rather than deriving a separate display number.
  static Future<String> currentVersionLabel() async {
    final pkg = await PackageInfo.fromPlatform();
    return pkg.version;
  }
}
