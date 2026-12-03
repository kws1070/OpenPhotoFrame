import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:logging/logging.dart';
import 'package:path_provider/path_provider.dart';
import '../../domain/interfaces/config_provider.dart';

enum ConfigLoadState {
  clean,
  recoveredFromBackup,
  resetToDefaults,
}

class ConfigLoadResult {
  const ConfigLoadResult._(
    this.state, {
    this.primaryError,
    this.backupError,
  });

  const ConfigLoadResult.clean()
    : this._(ConfigLoadState.clean);

  const ConfigLoadResult.recoveredFromBackup({Object? primaryError})
    : this._(
        ConfigLoadState.recoveredFromBackup,
        primaryError: primaryError,
      );

  const ConfigLoadResult.resetToDefaults({
    Object? primaryError,
    Object? backupError,
  }) : this._(
         ConfigLoadState.resetToDefaults,
         primaryError: primaryError,
         backupError: backupError,
       );

  final ConfigLoadState state;
  final Object? primaryError;
  final Object? backupError;

  bool get requiresUserNotice => state != ConfigLoadState.clean;
}

class JsonConfigService extends ConfigProvider {
  JsonConfigService({
    Future<String> Function()? defaultConfigLoader,
    Future<Directory> Function()? documentsDirectoryProvider,
  }) : _defaultConfigLoader =
           defaultConfigLoader ??
           (() => rootBundle.loadString('assets/config.json')),
       _documentsDirectoryProvider =
           documentsDirectoryProvider ?? getApplicationDocumentsDirectory;

  final _log = Logger('JsonConfigService');
  final Future<String> Function() _defaultConfigLoader;
  final Future<Directory> Function() _documentsDirectoryProvider;
  Map<String, dynamic> _config = {};
  File? _configFile;
  ConfigLoadResult _lastLoadResult = const ConfigLoadResult.clean();

  ConfigLoadResult get lastLoadResult => _lastLoadResult;

  @override
  Future<void> load() async {
    try {
      // 1. Load asset config as base (contains all defaults)
      final defaultJsonString = await _defaultConfigLoader();
      _config = _decodeConfigJson(defaultJsonString, source: 'assets/config.json');
      _lastLoadResult = const ConfigLoadResult.clean();
      _log.info("Loaded default config from assets");
      
      // 2. Determine user config path
      final dir = await _documentsDirectoryProvider();
      // Use a subfolder on Desktop to keep things tidy
      final configDir = (Platform.isLinux || Platform.isWindows || Platform.isMacOS)
          ? Directory('${dir.path}/OpenPhotoFrame')
          : dir;
          
      if (!await configDir.exists()) {
        await configDir.create(recursive: true);
      }

      _configFile = File('${configDir.path}/config.json');
      final backupFile = _backupFileFor(_configFile!);

      // 3. Load user config and merge over defaults
      if (await _configFile!.exists()) {
        _log.info("Loading user config from ${_configFile!.path}");
        _lastLoadResult = await _loadUserConfigWithRecovery(
          primaryFile: _configFile!,
          backupFile: backupFile,
        );
      } else {
        _log.info("No user config found at ${_configFile!.path}");
      }

      _log.info("Config loaded successfully. Active source: $activeSourceType");
    } catch (e) {
      _log.severe("Failed to load config", e);
      rethrow;
    }
  }

  Future<ConfigLoadResult> _loadUserConfigWithRecovery({
    required File primaryFile,
    required File backupFile,
  }) async {
    try {
      final userConfig = await _readConfigFile(primaryFile);
      _mergeConfig(_config, userConfig);
      return const ConfigLoadResult.clean();
    } catch (primaryError) {
      _log.warning(
        'Failed to read config from ${primaryFile.path}. Trying backup...',
        primaryError,
      );

      if (await backupFile.exists()) {
        try {
          final backupConfig = await _readConfigFile(backupFile);
          _mergeConfig(_config, backupConfig);
          await _repairConfigFilesIfPossible(primaryFile: primaryFile, backupFile: backupFile);
          return ConfigLoadResult.recoveredFromBackup(primaryError: primaryError);
        } catch (backupError) {
          _log.warning(
            'Failed to read backup config from ${backupFile.path}. Falling back to defaults...',
            backupError,
          );
          await _repairConfigFilesIfPossible(primaryFile: primaryFile, backupFile: backupFile);
          return ConfigLoadResult.resetToDefaults(
            primaryError: primaryError,
            backupError: backupError,
          );
        }
      }

      _log.warning(
        'No backup config found at ${backupFile.path}. Falling back to defaults...',
      );
      await _repairConfigFilesIfPossible(primaryFile: primaryFile, backupFile: backupFile);
      return ConfigLoadResult.resetToDefaults(primaryError: primaryError);
    }
  }

  Future<Map<String, dynamic>> _readConfigFile(File file) async {
    final jsonString = await file.readAsString();
    return _decodeConfigJson(jsonString, source: file.path);
  }

  Map<String, dynamic> _decodeConfigJson(String jsonString, {required String source}) {
    if (jsonString.trim().isEmpty) {
      throw FormatException('Config file is empty: $source');
    }

    final decoded = json.decode(jsonString);
    if (decoded is! Map) {
      throw FormatException('Config root must be an object: $source');
    }

    return Map<String, dynamic>.from(decoded as Map);
  }
  
  /// Recursively merges [overlay] into [base], modifying [base] in place.
  void _mergeConfig(Map<String, dynamic> base, Map<String, dynamic> overlay) {
    for (final key in overlay.keys) {
      if (base[key] is Map<String, dynamic> && overlay[key] is Map<String, dynamic>) {
        _mergeConfig(base[key] as Map<String, dynamic>, overlay[key] as Map<String, dynamic>);
      } else {
        base[key] = overlay[key];
      }
    }
  }

  File _backupFileFor(File file) => File('${file.path}.bak');

  Future<void> _repairConfigFilesIfPossible({
    required File primaryFile,
    required File backupFile,
  }) async {
    try {
      await _persistCurrentConfig(primaryFile: primaryFile, backupFile: backupFile);
    } catch (e) {
      _log.warning('Failed to repair config files after recovery', e);
    }
  }

  Future<void> _persistCurrentConfig({
    required File primaryFile,
    required File backupFile,
  }) async {
    final jsonString = const JsonEncoder.withIndent('  ').convert(_config);
    await _writeConfigAtomically(primaryFile, jsonString);
    await _writeConfigAtomically(backupFile, jsonString);
  }

  Future<void> _writeConfigAtomically(File file, String jsonString) async {
    await file.parent.create(recursive: true);
    final tempFile = File('${file.path}.tmp');
    if (await tempFile.exists()) {
      await tempFile.delete();
    }
    await tempFile.writeAsString(jsonString, flush: true);
    await tempFile.rename(file.path);
  }

  @override
  Future<void> save() async {
    if (_configFile == null) {
      _log.warning("Cannot save config: config file not initialized");
      return;
    }
    try {
      await _persistCurrentConfig(
        primaryFile: _configFile!,
        backupFile: _backupFileFor(_configFile!),
      );
      _log.info("Config saved successfully");
      notifyListeners(); // Notify UI to rebuild with new config values
    } catch (e) {
      _log.severe("Failed to save config", e);
    }
  }

  @override
  String get activeSourceType => _config['active_source'] ?? '';
  
  @override
  set activeSourceType(String value) {
    _config['active_source'] = value;
  }

  @override
  Map<String, dynamic> getSourceConfig(String type) {
    final sources = _config['sources'] as Map<String, dynamic>?;
    return Map<String, dynamic>.from(sources?[type] ?? {});
  }
  
  @override
  void setSourceConfig(String type, Map<String, dynamic> config) {
    _config['sources'] ??= <String, dynamic>{};
    (_config['sources'] as Map<String, dynamic>)[type] = config;
  }
  
  // Slideshow settings with defaults
  @override
  int get slideDurationSeconds => _config['slide_duration_seconds'] ?? 600;
  
  @override
  set slideDurationSeconds(int value) {
    _config['slide_duration_seconds'] = value;
  }
  
  @override
  int get transitionDurationMs => _config['transition_duration_ms'] ?? 2000;
  
  @override
  set transitionDurationMs(int value) {
    _config['transition_duration_ms'] = value;
  }

  @override
  bool get blurBorders => _config['blur_borders'] ?? true;

  @override
  set blurBorders(bool value) {
    _config['blur_borders'] = value;
  }

  @override
  bool get cropToFill => _config['crop_to_fill'] ?? false;

  @override
  set cropToFill(bool value) {
    _config['crop_to_fill'] = value;
  }


  // Sync settings
  @override
  int get syncIntervalMinutes => _config['sync_interval_minutes'] ?? 15;
  
  @override
  set syncIntervalMinutes(int value) {
    _config['sync_interval_minutes'] = value;
  }
  
  @override
  bool get deleteOrphanedFiles => _config['delete_orphaned_files'] ?? true;
  
  @override
  set deleteOrphanedFiles(bool value) {
    _config['delete_orphaned_files'] = value;
  }
  
  @override
  DateTime? get lastSuccessfulSync {
    final timestamp = _config['last_successful_sync'];
    if (timestamp == null) return null;
    return DateTime.tryParse(timestamp);
  }
  
  @override
  set lastSuccessfulSync(DateTime? value) {
    _config['last_successful_sync'] = value?.toIso8601String();
  }
  
  @override
  bool get autostartOnBoot => _config['autostart_on_boot'] ?? false;
  
  @override
  set autostartOnBoot(bool value) {
    _config['autostart_on_boot'] = value;
  }
  
  @override
  bool get keepAliveEnabled => _config['keep_alive_enabled'] ?? false;

  @override
  set keepAliveEnabled(bool value) {
    _config['keep_alive_enabled'] = value;
  }

  // Auto-update settings
  @override
  bool get autoUpdateEnabled => _config['auto_update_enabled'] ?? false;

  @override
  set autoUpdateEnabled(bool value) {
    _config['auto_update_enabled'] = value;
  }

  @override
  bool get autoUpdateSilent => _config['auto_update_silent'] ?? false;

  @override
  set autoUpdateSilent(bool value) {
    _config['auto_update_silent'] = value;
  }

  @override
  String? get autoUpdateSkippedVersion => _config['auto_update_skipped_version'];

  @override
  set autoUpdateSkippedVersion(String? value) {
    if (value == null) {
      _config.remove('auto_update_skipped_version');
    } else {
      _config['auto_update_skipped_version'] = value;
    }
  }

  @override
  DateTime? get autoUpdateLastCheck {
    final timestamp = _config['auto_update_last_check'];
    if (timestamp == null) return null;
    return DateTime.tryParse(timestamp);
  }

  @override
  set autoUpdateLastCheck(DateTime? value) {
    if (value == null) {
      _config.remove('auto_update_last_check');
    } else {
      _config['auto_update_last_check'] = value.toIso8601String();
    }
  }

  @override
  String? get pendingUpdateVersion => _config['pending_update_version'];

  @override
  set pendingUpdateVersion(String? value) {
    if (value == null) {
      _config.remove('pending_update_version');
    } else {
      _config['pending_update_version'] = value;
    }
  }

  @override
  String? get pendingUpdateChangelog => _config['pending_update_changelog'];

  @override
  set pendingUpdateChangelog(String? value) {
    if (value == null) {
      _config.remove('pending_update_changelog');
    } else {
      _config['pending_update_changelog'] = value;
    }
  }

  @override
  int? get pendingUpdateBuildCommitCount =>
      _config['pending_update_build_commit_count'] as int?;

  @override
  set pendingUpdateBuildCommitCount(int? value) {
    if (value == null) {
      _config.remove('pending_update_build_commit_count');
    } else {
      _config['pending_update_build_commit_count'] = value;
    }
  }

  // Clock display settings
  @override
  bool get showClock => _config['show_clock'] ?? true;
  
  @override
  set showClock(bool value) {
    _config['show_clock'] = value;
  }
  
  @override
  int get clockTimeSizeLevel {
    final stored = _config['clock_time_size_level'];
    if (stored is int) return stored.clamp(1, 5);
    // Migrate from the old small/medium/large clockSize setting so existing
    // configs don't suddenly jump to a different size.
    switch (_config['clock_size']) {
      case 'small':
        return 2;
      case 'medium':
        return 3;
      case 'large':
      default:
        return 4;
    }
  }

  @override
  set clockTimeSizeLevel(int value) {
    _config['clock_time_size_level'] = value.clamp(1, 5);
  }

  @override
  int get clockDateSizeLevel =>
      ((_config['clock_date_size_level'] as int?) ?? 4).clamp(1, 5);

  @override
  set clockDateSizeLevel(int value) {
    _config['clock_date_size_level'] = value.clamp(1, 5);
  }

  @override
  String get clockPosition => _config['clock_position'] ?? 'bottomRight';

  @override
  set clockPosition(String value) {
    _config['clock_position'] = value;
  }

  @override
  bool get clockPositionRandomize => _config['clock_position_randomize'] ?? false;

  @override
  set clockPositionRandomize(bool value) {
    _config['clock_position_randomize'] = value;
  }

  @override
  String get clockStyle => _config['clock_style'] ?? 'elegant';

  @override
  set clockStyle(String value) {
    _config['clock_style'] = value;
  }

  @override
  String get clockTextColor => _config['clock_text_color'] ?? 'white';

  @override
  set clockTextColor(String value) {
    _config['clock_text_color'] = value;
  }

  @override
  String get clockLayout => _config['clock_layout'] ?? 'stacked';

  @override
  set clockLayout(String value) {
    _config['clock_layout'] = value;
  }

  @override
  bool get clockUse12HourFormat => _config['clock_use_12_hour_format'] ?? false;

  @override
  set clockUse12HourFormat(bool value) {
    _config['clock_use_12_hour_format'] = value;
  }

  @override
  bool get clockShowSeconds => _config['clock_show_seconds'] ?? false;

  @override
  set clockShowSeconds(bool value) {
    _config['clock_show_seconds'] = value;
  }

  @override
  bool get clockShowDate => _config['clock_show_date'] ?? false;

  @override
  set clockShowDate(bool value) {
    _config['clock_show_date'] = value;
  }

  @override
  String get clockDateFormat => _config['clock_date_format'] ?? 'weekday_words_en';

  @override
  set clockDateFormat(String value) {
    _config['clock_date_format'] = value;
  }

  @override
  String get clockFont => _config['clock_font'] ?? 'system';

  @override
  set clockFont(String value) {
    _config['clock_font'] = value;
  }

  @override
  bool get clockDateFadeEnabled => _config['clock_date_fade_enabled'] ?? false;

  @override
  set clockDateFadeEnabled(bool value) {
    _config['clock_date_fade_enabled'] = value;
  }

  @override
  bool get clockShowBackground => _config['clock_show_background'] ?? false;

  @override
  set clockShowBackground(bool value) {
    _config['clock_show_background'] = value;
  }

  // Weather overlay settings
  @override
  bool get showWeather => _config['show_weather'] ?? false;

  @override
  set showWeather(bool value) {
    _config['show_weather'] = value;
  }

  @override
  double? get weatherLatitude => (_config['weather_latitude'] as num?)?.toDouble();

  @override
  set weatherLatitude(double? value) {
    if (value == null) {
      _config.remove('weather_latitude');
    } else {
      _config['weather_latitude'] = value;
    }
  }

  @override
  double? get weatherLongitude => (_config['weather_longitude'] as num?)?.toDouble();

  @override
  set weatherLongitude(double? value) {
    if (value == null) {
      _config.remove('weather_longitude');
    } else {
      _config['weather_longitude'] = value;
    }
  }

  @override
  String? get weatherLocationName => _config['weather_location_name'];

  @override
  set weatherLocationName(String? value) {
    if (value == null) {
      _config.remove('weather_location_name');
    } else {
      _config['weather_location_name'] = value;
    }
  }

  @override
  String get weatherUnit => _config['weather_unit'] ?? 'celsius';

  @override
  set weatherUnit(String value) {
    _config['weather_unit'] = value;
  }

  // Display schedule settings (day/night mode)
  @override
  bool get scheduleEnabled => _config['schedule_enabled'] ?? false;
  
  @override
  set scheduleEnabled(bool value) {
    _config['schedule_enabled'] = value;
  }
  
  @override
  int get dayStartHour => _config['day_start_hour'] ?? 8;
  
  @override
  set dayStartHour(int value) {
    _config['day_start_hour'] = value;
  }
  
  @override
  int get dayStartMinute => _config['day_start_minute'] ?? 0;
  
  @override
  set dayStartMinute(int value) {
    _config['day_start_minute'] = value;
  }
  
  @override
  int get nightStartHour => _config['night_start_hour'] ?? 22;
  
  @override
  set nightStartHour(int value) {
    _config['night_start_hour'] = value;
  }
  
  @override
  int get nightStartMinute => _config['night_start_minute'] ?? 0;
  
  @override
  set nightStartMinute(int value) {
    _config['night_start_minute'] = value;
  }

  @override
  int? get fridaySaturdayNightStartHour => _config['friday_saturday_night_start_hour'];

  @override
  set fridaySaturdayNightStartHour(int? value) {
    if (value == null) {
      _config.remove('friday_saturday_night_start_hour');
    } else {
      _config['friday_saturday_night_start_hour'] = value;
    }
  }

  @override
  int? get fridaySaturdayNightStartMinute => _config['friday_saturday_night_start_minute'];

  @override
  set fridaySaturdayNightStartMinute(int? value) {
    if (value == null) {
      _config.remove('friday_saturday_night_start_minute');
    } else {
      _config['friday_saturday_night_start_minute'] = value;
    }
  }
  
  @override
  bool get useNativeScreenOff => _config['use_native_screen_off'] ?? false;
  
  @override
  set useNativeScreenOff(bool value) {
    _config['use_native_screen_off'] = value;
  }

  // Hourly chime settings
  @override
  bool get hourlyChimeEnabled => _config['hourly_chime_enabled'] ?? false;

  @override
  set hourlyChimeEnabled(bool value) {
    _config['hourly_chime_enabled'] = value;
  }

  @override
  String get hourlyChimeSound => _config['hourly_chime_sound'] ?? 'bell';

  @override
  set hourlyChimeSound(String value) {
    _config['hourly_chime_sound'] = value;
  }

  @override
  double get hourlyChimeVolume =>
      (_config['hourly_chime_volume'] as num?)?.toDouble() ?? 0.8;

  @override
  set hourlyChimeVolume(double value) {
    _config['hourly_chime_volume'] = value;
  }

  @override
  bool get hourlyChimeQuietAtNight => _config['hourly_chime_quiet_at_night'] ?? true;

  @override
  set hourlyChimeQuietAtNight(bool value) {
    _config['hourly_chime_quiet_at_night'] = value;
  }

  // Custom photo directory (for "local folder" mode)
  @override
  String? get customPhotoPath => _config['custom_photo_path'];
  
  @override
  set customPhotoPath(String? value) {
    if (value == null) {
      _config.remove('custom_photo_path');
    } else {
      _config['custom_photo_path'] = value;
    }
  }
  
  // Photo info overlay settings
  @override
  bool get showPhotoInfo => _config['show_photo_info'] ?? false;
  
  @override
  set showPhotoInfo(bool value) {
    _config['show_photo_info'] = value;
  }
  
  @override
  String get photoInfoPosition => _config['photo_info_position'] ?? 'topLeft';
  
  @override
  set photoInfoPosition(String value) {
    _config['photo_info_position'] = value;
  }
  
  @override
  String get photoInfoSize => _config['photo_info_size'] ?? 'small';
  
  @override
  set photoInfoSize(String value) {
    _config['photo_info_size'] = value;
  }
  
  @override
  bool get useScriptFontForMetadata => _config['use_script_font_for_metadata'] ?? false;
  
  @override
  set useScriptFontForMetadata(bool value) {
    _config['use_script_font_for_metadata'] = value;
  }
  
  // Geocoding settings
  @override
  bool get geocodingEnabled => _config['geocoding_enabled'] ?? false;
  
  @override
  set geocodingEnabled(bool value) {
    _config['geocoding_enabled'] = value;
  }
  
  // Screen orientation settings
  @override
  String get screenOrientation => _config['screen_orientation'] ?? 'auto';
  
  @override
  set screenOrientation(String value) {
    _config['screen_orientation'] = value;
  }
}
