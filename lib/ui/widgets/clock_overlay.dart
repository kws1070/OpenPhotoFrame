import 'dart:async';
import 'package:flutter/material.dart';
import '../../infrastructure/services/weather_service.dart';

/// A beautiful clock overlay widget with customizable size and position,
/// optionally showing the current weather underneath the time.
class ClockOverlay extends StatefulWidget {
  final String size; // 'small', 'medium', 'large'
  final String position; // 'bottomRight', 'bottomLeft', 'topRight', 'topLeft'
  final bool showWeather;
  final double? weatherLatitude;
  final double? weatherLongitude;
  final String weatherUnit; // 'celsius' or 'fahrenheit'

  const ClockOverlay({
    super.key,
    required this.size,
    required this.position,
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
    // Update every second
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

  double get _weatherFontSize => _fontSize * 0.38;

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

  EdgeInsets get _padding {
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

  @override
  Widget build(BuildContext context) {
    final timeString =
        '${_now.hour.toString().padLeft(2, '0')}:${_now.minute.toString().padLeft(2, '0')}';
    final weather = _weather;
    final unitSuffix = widget.weatherUnit == 'fahrenheit' ? '°F' : '°C';

    return Align(
      alignment: _alignment,
      child: Padding(
        padding: _padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: _crossAxisAlignment,
          children: [
            Text(
              timeString,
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
                    fontSize: _weatherFontSize,
                    fontWeight: FontWeight.w400,
                    color: Colors.white,
                    shadows: _textShadows,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
