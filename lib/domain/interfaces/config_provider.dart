import 'package:flutter/foundation.dart';

abstract class ConfigProvider extends ChangeNotifier {
  Future<void> load();
  Future<void> save();
  
  // Source settings
  String get activeSourceType;
  set activeSourceType(String value);
  Map<String, dynamic> getSourceConfig(String type);
  void setSourceConfig(String type, Map<String, dynamic> config);
  
  // Slideshow settings
  int get slideDurationSeconds; // How long each slide is shown
  set slideDurationSeconds(int value);
  
  int get transitionDurationMs; // Fade transition duration
  set transitionDurationMs(int value);

  bool get blurBorders; // Blur borders outside image
  set blurBorders(bool value);

  bool get cropToFill; // Crop photo edge-to-edge to fill screen (no borders at all)
  set cropToFill(bool value);
  
  // Sync settings
  int get syncIntervalMinutes; // 0 = disabled, otherwise interval in minutes
  set syncIntervalMinutes(int value);
  
  bool get deleteOrphanedFiles; // Delete local files not on server
  set deleteOrphanedFiles(bool value);
  
  DateTime? get lastSuccessfulSync; // Timestamp of last successful sync
  set lastSuccessfulSync(DateTime? value);
  
  // Android specific settings
  bool get autostartOnBoot; // Start app when device boots (Android only)
  set autostartOnBoot(bool value);
  
  bool get keepAliveEnabled; // Keep app running with foreground service (Android only)
  set keepAliveEnabled(bool value);

  // Auto-update settings (GitHub releases; opt-in, not for Play Store)
  bool get autoUpdateEnabled; // Periodically check GitHub for new releases
  set autoUpdateEnabled(bool value);

  bool get autoUpdateSilent; // Install silently without prompt (requires Device Owner)
  set autoUpdateSilent(bool value);

  String? get autoUpdateSkippedVersion; // Version the user chose to skip
  set autoUpdateSkippedVersion(String? value);

  DateTime? get autoUpdateLastCheck; // Timestamp of last update check
  set autoUpdateLastCheck(DateTime? value);

  // Set right before installing an update, so the "what's new" dialog can be
  // shown once on the next app start (after the install/reboot), even though
  // the process that downloaded the update is gone by then. Null when there
  // is nothing pending to show.
  String? get pendingUpdateVersion;
  set pendingUpdateVersion(String? value);

  String? get pendingUpdateChangelog;
  set pendingUpdateChangelog(String? value);

  // The commit count the pending update was expected to bring the app to.
  // Compared against the commit count actually running on the next start to
  // tell a genuinely-applied update apart from an install that silently
  // never completed (in which case the "what's new" dialog should NOT claim
  // the update happened). Null when not a dev build or nothing is pending.
  int? get pendingUpdateBuildCommitCount;
  set pendingUpdateBuildCommitCount(int? value);

  // Clock display settings
  bool get showClock; // Show clock overlay
  set showClock(bool value);
  
  // Size of the clock's time digits, 1 (smallest) to 5 (largest), independent
  // of the date's size (see clockDateSizeLevel below) - set separately so
  // either one can be made bigger or smaller without affecting the other.
  int get clockTimeSizeLevel;
  set clockTimeSizeLevel(int value);

  // Size of the date (and weather) text, 1 (smallest) to 5 (largest).
  int get clockDateSizeLevel;
  set clockDateSizeLevel(int value);

  // 'topLeft', 'topCenter', 'topRight', 'centerLeft', 'center', 'centerRight',
  // 'bottomLeft', 'bottomCenter', 'bottomRight'
  String get clockPosition;
  set clockPosition(String value);

  // Burn-in prevention: when true, the clock jumps to a random corner
  // (topLeft/topRight/bottomLeft/bottomRight) on every photo change,
  // ignoring clockPosition.
  bool get clockPositionRandomize;
  set clockPositionRandomize(bool value);

  String get clockStyle; // 'elegant', 'bold', 'mono', 'minimal'
  set clockStyle(String value);

  String get clockTextColor; // 'white', 'black', 'amber', 'cyan'
  set clockTextColor(String value);

  // 'stacked' (vertical), 'inline' (one line), 'stackedReverse' (time first,
  // then date/weather below), or 'compact' (inline, no dot separators,
  // smaller secondary text)
  String get clockLayout;
  set clockLayout(String value);

  bool get clockUse12HourFormat; // false = 24-hour (default), true = 12-hour with AM/PM
  set clockUse12HourFormat(bool value);

  bool get clockShowSeconds; // Show :SS after the time
  set clockShowSeconds(bool value);

  bool get clockShowDate; // Show the date above/below the time
  set clockShowDate(bool value);

  // One of: 'weekday_words_en' (default, e.g. "Wed, Dec 2, 2026"),
  // 'korean_full' (e.g. "2026년 12월 2일 (수)"), 'korean_short' (e.g. "12월
  // 2일 (수)"), 'numeric_dot' (e.g. "2026.12.02"), 'numeric_dash' (e.g.
  // "2026-12-02"), 'month_word_numeric' (month as a word, year/day as
  // numbers, e.g. "Dec 2, 2026").
  String get clockDateFormat;
  set clockDateFormat(String value);

  // Font family for the clock/date/weather text. 'system' (default) uses the
  // platform/style default; other values select a Google Fonts family (e.g.
  // 'notoSansKr', 'blackHanSans', 'poppins', 'robotoMono', ...).
  String get clockFont;
  set clockFont(String value);

  // When true (and showDate is true), the whole clock overlay - time, date,
  // weather, and the translucent background card alike - fades in and out
  // on a cycle instead of staying permanently visible, so it never
  // continuously covers part of the underlying photo.
  bool get clockDateFadeEnabled;
  set clockDateFadeEnabled(bool value);

  bool get clockShowBackground; // Rounded semi-transparent card behind the clock
  set clockShowBackground(bool value);

  // Weather overlay settings (shown together with the clock)
  bool get showWeather; // Show weather under the clock
  set showWeather(bool value);

  double? get weatherLatitude; // Location for weather lookup
  set weatherLatitude(double? value);

  double? get weatherLongitude;
  set weatherLongitude(double? value);

  String? get weatherLocationName; // Human-readable label for the chosen location
  set weatherLocationName(String? value);

  String get weatherUnit; // 'celsius' or 'fahrenheit'
  set weatherUnit(String value);

  // Display schedule settings (day/night mode)
  bool get scheduleEnabled; // Enable day/night schedule
  set scheduleEnabled(bool value);
  
  int get dayStartHour; // Hour when day mode starts (0-23), default 8
  set dayStartHour(int value);
  
  int get dayStartMinute; // Minute when day mode starts (0-59), default 0
  set dayStartMinute(int value);
  
  int get nightStartHour; // Hour when night mode starts (0-23), default 22
  set nightStartHour(int value);
  
  int get nightStartMinute; // Minute when night mode starts (0-59), default 0
  set nightStartMinute(int value);

  int? get fridaySaturdayNightStartHour; // Null = use regular night start time
  set fridaySaturdayNightStartHour(int? value);

  int? get fridaySaturdayNightStartMinute; // Null = use regular night start time
  set fridaySaturdayNightStartMinute(int? value);
  
  bool get useNativeScreenOff; // Use Device Admin lockNow() for true screen off (Android)
  set useNativeScreenOff(bool value);

  // Hourly chime settings
  bool get hourlyChimeEnabled; // Play a sound at the top of every hour
  set hourlyChimeEnabled(bool value);

  String get hourlyChimeSound; // 'bell' or 'digital'
  set hourlyChimeSound(String value);

  double get hourlyChimeVolume; // 0.0 - 1.0
  set hourlyChimeVolume(double value);

  bool get hourlyChimeQuietAtNight; // Skip the chime while the day/night schedule says it's night
  set hourlyChimeQuietAtNight(bool value);

  // Custom photo directory (for "local folder" mode)
  String? get customPhotoPath; // null = use internal app folder, otherwise external path
  set customPhotoPath(String? value);
  
  // Photo info overlay settings
  bool get showPhotoInfo; // Show photo info overlay (date, location)
  set showPhotoInfo(bool value);
  
  String get photoInfoPosition; // 'bottomRight', 'bottomLeft', 'topRight', 'topLeft'
  set photoInfoPosition(String value);
  
  String get photoInfoSize; // 'small', 'medium', 'large'
  set photoInfoSize(String value);
  
  bool get useScriptFontForMetadata; // Use handwritten script font (Rouge Script) for metadata
  set useScriptFontForMetadata(bool value);
  
  // Geocoding settings
  bool get geocodingEnabled; // Enable reverse geocoding for GPS coordinates
  set geocodingEnabled(bool value);
  
  // Screen orientation settings
  // Values: 'auto', 'portraitUp', 'portraitDown', 'landscapeLeft', 'landscapeRight'
  String get screenOrientation;
  set screenOrientation(String value);
}
