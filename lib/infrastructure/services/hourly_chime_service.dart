import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:logging/logging.dart';

import '../../domain/interfaces/config_provider.dart';

/// Plays a short chime sound at the top of every hour (HH:00:00), if the
/// user has enabled it. Optionally stays quiet while the display's
/// day/night schedule says it's currently night.
class HourlyChimeService {
  HourlyChimeService({required ConfigProvider configProvider})
      : _config = configProvider;

  static const Map<String, String> soundAssetPaths = {
    'bell': 'sounds/chime_bell.wav',
    'digital': 'sounds/chime_digital.wav',
  };

  final ConfigProvider _config;
  final _log = Logger('HourlyChimeService');
  final _player = AudioPlayer();
  bool _lowLatencyModeSet = false;

  Timer? _timer;
  DateTime? _lastChimeMark;

  /// Starts the once-a-second clock check. Safe to call multiple times
  /// (restarts the timer).
  void start() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void dispose() {
    _timer?.cancel();
    _player.dispose();
  }

  void _tick() {
    if (!_config.hourlyChimeEnabled) return;
    final now = DateTime.now();
    if (now.minute != 0 || now.second != 0) return;

    final mark = DateTime(now.year, now.month, now.day, now.hour);
    if (_lastChimeMark == mark) return; // already chimed for this hour
    _lastChimeMark = mark;

    if (_config.hourlyChimeQuietAtNight && _isNightNow(now)) {
      _log.info('Hourly chime skipped (quiet hours) at $now');
      return;
    }

    _playChime();
  }

  /// Plays the configured chime immediately, ignoring the enabled flag and
  /// quiet-hours setting. Used by the settings screen's "test" button.
  Future<void> playTestChime() => _playChime();

  Future<void> _playChime() async {
    try {
      if (!_lowLatencyModeSet) {
        // On some embedded/locked-down devices (e.g. the Xiaomi Mi Smart
        // Clock this app targets), the default media-player playback path
        // routes through the vendor's audio post-processing chain (loudness/
        // DRC/EQ), which on at least one such device hung the entire system
        // and forced a hardware reboot the first time it was exercised by a
        // third-party app. PlayerMode.lowLatency uses SoundPool under the
        // hood, which takes the simpler/fast native-sample-rate output path
        // and skips that heavy processing chain - this is also why the
        // bundled chime WAVs are 48kHz (the device's logs showed its fast
        // path requires 48000 Hz and falls back to the heavy path at
        // 44100 Hz).
        await _player.setPlayerMode(PlayerMode.lowLatency);
        _lowLatencyModeSet = true;
      }
      await _player.stop();
      await _player.setVolume(_config.hourlyChimeVolume.clamp(0.0, 1.0));
      final asset =
          soundAssetPaths[_config.hourlyChimeSound] ?? soundAssetPaths['bell']!;
      await _player.play(AssetSource(asset));
    } catch (e, st) {
      _log.warning('Failed to play hourly chime', e, st);
    }
  }

  /// Mirrors the day/night determination used by the slideshow screen's
  /// display schedule, so "quiet at night" follows the same day/night
  /// boundaries (including the optional Friday/Saturday override).
  bool _isNightNow(DateTime now) {
    if (!_config.scheduleEnabled) return false;

    final dayStart = DateTime(
      now.year,
      now.month,
      now.day,
      _config.dayStartHour,
      _config.dayStartMinute,
    );
    final nightStart = _effectiveNightStartFor(now);

    if (nightStart.isAfter(dayStart)) {
      // Normal case: day is before night (e.g., 8:00 - 22:00)
      return now.isBefore(dayStart) || !now.isBefore(nightStart);
    } else {
      // Inverted case: night starts before day (e.g., 22:00 - 8:00 next day)
      return !now.isBefore(nightStart) && now.isBefore(dayStart);
    }
  }

  DateTime _effectiveNightStartFor(DateTime date) {
    final hasOverride = _config.fridaySaturdayNightStartHour != null &&
        _config.fridaySaturdayNightStartMinute != null;
    final useOverride = hasOverride &&
        (date.weekday == DateTime.friday || date.weekday == DateTime.saturday);

    final hour = useOverride
        ? _config.fridaySaturdayNightStartHour!
        : _config.nightStartHour;
    final minute = useOverride
        ? _config.fridaySaturdayNightStartMinute!
        : _config.nightStartMinute;

    return DateTime(date.year, date.month, date.day, hour, minute);
  }
}
