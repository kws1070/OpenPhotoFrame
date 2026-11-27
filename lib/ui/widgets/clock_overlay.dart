import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../infrastructure/services/weather_service.dart';

/// A beautiful clock overlay widget with customizable size and position,
/// optionally showing seconds, the date, a background card, and the
/// current weather underneath the time.
class ClockOverlay extends StatefulWidget {
  final String size; // 'small', 'medium', 'large'
  final String position; // 'bottomRight', 'bottomLeft', 'topRight', 'topLeft'
  final bool use12HourFormat;
  final bool showSeconds;
  final bool showDate;
  final bool showBackground;
  final bool showWeather;
  final double? weatherLatitude;
  final double? weatherLongitude;
  final String weatherUnit; // 'celsius' or 'fahrenheit'

  const ClockOverlay({
    super.key,
    required this.size,
    required this.position,
    this.use12HourFormat = false,
    this.showSeconds = false,
    this.showDate = false,
    this.showBackground = false,
    this.showWeather = false,
    this.weatherLatitude,
    this.weatherLongitude,
    this.weatherUnit = 'celsius',
  });

  @override
  State<ClockOverlay> createState() => _ClockOverlayState();
}

class _ClockOverlayState extends State<ClockOverlay> {
  static const _weatherRefreshInterval = Duration(minutes: 30);

  late Timer _clockTimer;
  Timer? _weatherTimer;
  DateTime _now = DateTime.now();
  WeatherReading? _weather;

  @override
  void initState() {
    super.initState();
    // Update every second (needed whether or not seconds are displayed, so
    // the minute still rolls over promptly).
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _now = DateTime.now());
    });
    _setupWeather();
  }

  @override
  void didUpdateWidget(covariant ClockOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.showWeather != widget.showWeather ||
        oldWidget.weatherLatitude != widget.weatherLatitude ||
        oldWidget.weatherLongitude != widget.weatherLongitude ||
        oldWidget.weatherUnit != widget.weatherUnit) {
      _setupWeather();
    }
  }

  void _setupWeather() {
    _weatherTimer?.cancel();
    _weatherTimer = null;
    if (!widget.showWeather ||
        widget.weatherLatitude == null ||
        widget.weatherLongitude == null) {
      setState(() => _weather = null);
      return;
    }
    _fetchWeather();
    _weatherTimer = Timer.periodic(_weatherRefreshInterval, (_) => _fetchWeather());
  }

  Future<void> _fetchWeather() async {
    final lat = widget.weatherLatitude;
    final lon = widget.weatherLongitude;
    if (lat == null || lon == null) return;
    final reading = await WeatherService.fetchCurrent(
      latitude: lat,
      longitude: lon,
      unit: widget.weatherUnit,
    );
    if (mounted && reading != null) {
      setState(() => _weather = reading);
    }
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    _weatherTimer?.cancel();
    super.dispose();
  }

  double get _fontSize {
    switch (widget.size) {
      case 'small':
        return 32;
      case 'large':
        return 72;
      case 'medium':
      default:
        return 48;
    }
  }

  double get _secondaryFontSize => _fontSize * 0.38;

  Alignment get _alignment {
    switch (widget.position) {
      case 'bottomLeft':
        return Alignment.bottomLeft;
      case 'topRight':
        return Alignment.topRight;
      case 'topLeft':
        return Alignment.topLeft;
      case 'bottomRight':
      default:
        return Alignment.bottomRight;
    }
  }

  CrossAxisAlignment get _crossAxisAlignment {
    switch (widget.position) {
      case 'bottomLeft':
      case 'topLeft':
        return CrossAxisAlignment.start;
      case 'bottomRight':
      case 'topRight':
      default:
        return CrossAxisAlignment.end;
    }
  }

  EdgeInsets get _outerPadding {
    const base = 24.0;
    switch (widget.position) {
      case 'bottomLeft':
        return const EdgeInsets.only(left: base, bottom: base);
      case 'topRight':
        return const EdgeInsets.only(right: base, top: base);
      case 'topLeft':
        return const EdgeInsets.only(left: base, top: base);
      case 'bottomRight':
      default:
        return const EdgeInsets.only(right: base, bottom: base);
    }
  }

  List<Shadow> get _textShadows => const [
        // Shadow for readability on any background
        Shadow(
          offset: Offset(2, 2),
          blurRadius: 8,
          color: Colors.black54,
        ),
        Shadow(
          offset: Offset(-1, -1),
          blurRadius: 4,
          color: Colors.black26,
        ),
      ];

  // Platform locale (e.g. "ko_KR" from "ko_KR.UTF-8"), matching the pattern
  // used by PhotoInfoOverlay for locale-aware date formatting.
  String get _localeCode =>
      Platform.localeName.split('.').first.replaceAll('-', '_');

  String get _timeString {
    final seconds = _now.second.toString().padLeft(2, '0');
    if (widget.use12HourFormat) {
      final hour12 = _now.hour % 12 == 0 ? 12 : _now.hour % 12;
      final minute = _now.minute.toString().padLeft(2, '0');
      final amPm = DateFormat('a', _localeCode).format(_now);
      final base = '$hour12:$minute${widget.showSeconds ? ':$seconds' : ''}';
      return '$base $amPm';
    }
    final hour = _now.hour.toString().padLeft(2, '0');
    final minute = _now.minute.toString().padLeft(2, '0');
    return '$hour:$minute${widget.showSeconds ? ':$seconds' : ''}';
  }

  String get _dateString => DateFormat.yMMMEd(_localeCode).format(_now);

  @override
  Widget build(BuildContext context) {
    final weather = _weather;
    final unitSuffix = widget.weatherUnit == 'fahrenheit' ? '°F' : '°C';

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: _crossAxisAlignment,
      children: [
        if (widget.showDate)
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Text(
              _dateString,
              style: TextStyle(
                fontSize: _secondaryFontSize,
                fontWeight: FontWeight.w400,
                color: Colors.white,
                shadows: _textShadows,
              ),
            ),
          ),
        Text(
          _timeString,
          style: TextStyle(
            fontSize: _fontSize,
            fontWeight: FontWeight.w300, // Light weight for elegant look
            color: Colors.white,
            shadows: _textShadows,
          ),
        ),
        if (widget.showWeather && weather != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '${WeatherService.iconFor(weather.weatherCode)}  ${weather.temperature.round()}$unitSuffix',
              style: TextStyle(
                fontSize: _secondaryFontSize,
                fontWeight: FontWeight.w400,
                color: Colors.white,
                shadows: _textShadows,
              ),
            ),
          ),
      ],
    );

    final card = widget.showBackground
        ? Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.35),
              borderRadius: BorderRadius.circular(18),
            ),
            child: content,
          )
        : content;

    return Align(
      alignment: _alignment,
      child: Padding(
        padding: _outerPadding,
        child: card,
      ),
    );
  }
}
