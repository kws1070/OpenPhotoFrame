import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_photo_frame/domain/interfaces/config_provider.dart';
import 'package:open_photo_frame/infrastructure/services/android_runtime_settings_sync.dart';
import 'package:open_photo_frame/infrastructure/services/app_initializer.dart';
import 'package:open_photo_frame/infrastructure/services/json_config_service.dart';

class FakeConfigProvider extends ChangeNotifier implements ConfigProvider {
  FakeConfigProvider({
    this.autostartOnBoot = false,
    this.keepAliveEnabled = false,
  });

  bool loadCalled = false;

  @override
  Future<void> load() async {
    loadCalled = true;
  }

  @override
  Future<void> save() async {}

  @override
  String get activeSourceType => '';

  @override
  set activeSourceType(String value) {}

  @override
  Map<String, dynamic> getSourceConfig(String type) => {};

  @override
  void setSourceConfig(String type, Map<String, dynamic> config) {}

  @override
  int get slideDurationSeconds => 600;

  @override
  set slideDurationSeconds(int value) {}

  @override
  int get transitionDurationMs => 2000;

  @override
  set transitionDurationMs(int value) {}

  @override
  bool get blurBorders => true;

  @override
  set blurBorders(bool value) {}

  @override
  bool get cropToFill => false;

  @override
  set cropToFill(bool value) {}

  @override
  int get syncIntervalMinutes => 0;

  @override
  set syncIntervalMinutes(int value) {}

  @override
  bool get deleteOrphanedFiles => false;

  @override
  set deleteOrphanedFiles(bool value) {}

  @override
  DateTime? get lastSuccessfulSync => null;

  @override
  set lastSuccessfulSync(DateTime? value) {}

  @override
  bool autostartOnBoot;

  @override
  bool keepAliveEnabled;

  @override
  bool get autoUpdateEnabled => false;
  @override
  set autoUpdateEnabled(bool value) {}
  @override
  bool get autoUpdateSilent => false;
  @override
  set autoUpdateSilent(bool value) {}
  @override
  String? get autoUpdateSkippedVersion => null;
  @override
  set autoUpdateSkippedVersion(String? value) {}
  @override
  DateTime? get autoUpdateLastCheck => null;
  @override
  set autoUpdateLastCheck(DateTime? value) {}
  @override
  String? get pendingUpdateVersion => null;
  @override
  set pendingUpdateVersion(String? value) {}
  @override
  String? get pendingUpdateChangelog => null;
  @override
  set pendingUpdateChangelog(String? value) {}
  @override
  int? get pendingUpdateBuildCommitCount => null;
  @override
  set pendingUpdateBuildCommitCount(int? value) {}

  @override
  bool get showClock => false;

  @override
  set showClock(bool value) {}

  @override
  int get clockTimeSizeLevel => 4;

  @override
  set clockTimeSizeLevel(int value) {}

  @override
  int get clockDateSizeLevel => 4;

  @override
  set clockDateSizeLevel(int value) {}

  @override
  String get clockPosition => 'bottomRight';

  @override
  set clockPosition(String value) {}

  @override
  bool get clockPositionRandomize => false;

  @override
  set clockPositionRandomize(bool value) {}

  @override
  String get clockStyle => 'elegant';

  @override
  set clockStyle(String value) {}

  @override
  String get clockTextColor => 'white';

  @override
  set clockTextColor(String value) {}

  @override
  String get clockLayout => 'stacked';

  @override
  set clockLayout(String value) {}

  @override
  bool get clockUse12HourFormat => false;

  @override
  set clockUse12HourFormat(bool value) {}

  @override
  bool get clockShowSeconds => false;

  @override
  set clockShowSeconds(bool value) {}

  @override
  bool get clockShowDate => false;

  @override
  set clockShowDate(bool value) {}

  @override
  String get clockDateFormat => 'weekday_words_en';

  @override
  set clockDateFormat(String value) {}

  @override
  String get clockFont => 'system';

  @override
  set clockFont(String value) {}

  @override
  bool get clockDateFadeEnabled => false;

  @override
  set clockDateFadeEnabled(bool value) {}

  @override
  bool get clockShowBackground => false;

  @override
  set clockShowBackground(bool value) {}

  @override
  bool get showWeather => false;

  @override
  set showWeather(bool value) {}

  @override
  double? get weatherLatitude => null;

  @override
  set weatherLatitude(double? value) {}

  @override
  double? get weatherLongitude => null;

  @override
  set weatherLongitude(double? value) {}

  @override
  String? get weatherLocationName => null;

  @override
  set weatherLocationName(String? value) {}

  @override
  String get weatherUnit => 'celsius';

  @override
  set weatherUnit(String value) {}

  @override
  bool get scheduleEnabled => false;

  @override
  set scheduleEnabled(bool value) {}

  @override
  int get dayStartHour => 8;

  @override
  set dayStartHour(int value) {}

  @override
  int get dayStartMinute => 0;

  @override
  set dayStartMinute(int value) {}

  @override
  int get nightStartHour => 22;

  @override
  set nightStartHour(int value) {}

  @override
  int get nightStartMinute => 0;

  @override
  set nightStartMinute(int value) {}

  @override
  int? get fridaySaturdayNightStartHour => null;

  @override
  set fridaySaturdayNightStartHour(int? value) {}

  @override
  int? get fridaySaturdayNightStartMinute => null;

  @override
  set fridaySaturdayNightStartMinute(int? value) {}

  @override
  bool get useNativeScreenOff => false;

  @override
  set useNativeScreenOff(bool value) {}

  @override
  bool get hourlyChimeEnabled => false;

  @override
  set hourlyChimeEnabled(bool value) {}

  @override
  String get hourlyChimeSound => 'bell';

  @override
  set hourlyChimeSound(String value) {}

  @override
  double get hourlyChimeVolume => 0.8;

  @override
  set hourlyChimeVolume(double value) {}

  @override
  bool get hourlyChimeQuietAtNight => true;

  @override
  set hourlyChimeQuietAtNight(bool value) {}

  @override
  String? get customPhotoPath => null;

  @override
  set customPhotoPath(String? value) {}

  @override
  bool get showPhotoInfo => false;

  @override
  set showPhotoInfo(bool value) {}

  @override
  String get photoInfoPosition => 'bottomRight';

  @override
  set photoInfoPosition(String value) {}

  @override
  String get photoInfoSize => 'large';

  @override
  set photoInfoSize(String value) {}

  @override
  bool get useScriptFontForMetadata => false;

  @override
  set useScriptFontForMetadata(bool value) {}

  @override
  bool get geocodingEnabled => false;

  @override
  set geocodingEnabled(bool value) {}

  @override
  String get screenOrientation => 'auto';

  @override
  set screenOrientation(String value) {}
}

class RecordingAndroidRuntimeSettingsWriter
    implements AndroidRuntimeSettingsWriter {
  bool? autostartEnabled;
  bool? keepAliveEnabled;
  final List<String> callOrder = [];

  @override
  Future<void> setAutostartEnabled(bool enabled) async {
    autostartEnabled = enabled;
    callOrder.add('autostart');
  }

  @override
  Future<void> setKeepAliveEnabled(bool enabled) async {
    keepAliveEnabled = enabled;
    callOrder.add('keepAlive');
  }
}

void main() {
  test('initializer loads config before syncing Android runtime settings',
      () async {
    final configProvider =
        FakeConfigProvider(autostartOnBoot: true, keepAliveEnabled: true);
    final writer = RecordingAndroidRuntimeSettingsWriter();
    var dateFormattingInitialized = false;

    final initializer = AppInitializer(
      configProvider: configProvider,
      runtimeSettingsSync: AndroidRuntimeSettingsSync(writer: writer),
      initializeDateFormatting: () async {
        dateFormattingInitialized = true;
      },
    );

    final result = await initializer.initialize();

    expect(configProvider.loadCalled, isTrue);
    expect(writer.autostartEnabled, isTrue);
    expect(writer.keepAliveEnabled, isTrue);
    expect(writer.callOrder, ['autostart', 'keepAlive']);
    expect(dateFormattingInitialized, isTrue);
    expect(result.configLoadResult.state, ConfigLoadState.clean);
  });
}