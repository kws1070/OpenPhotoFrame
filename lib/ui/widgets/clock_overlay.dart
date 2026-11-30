import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../infrastructure/services/weather_service.dart';

/// A beautiful clock overlay widget with customizable size, position, visual
/// style, color, and layout, optionally showing seconds, the date, a
/// background card, and the current weather underneath the time.
class ClockOverlay extends StatefulWidget {
  final String size; // 'small', 'medium', 'large'

  /// One of: 'topLeft', 'topCenter', 'topRight', 'centerLeft', 'center',
  /// 'centerRight', 'bottomLeft', 'bottomCenter', 'bottomRight'.
  final String position;

  /// One of: 'elegant' (light, soft shadow), 'bold' (heavy weight),
  /// 'mono' (digital/monospace look), 'minimal' (thin, no shadow).
  final String style;

  /// One of: 'white', 'black', 'amber', 'cyan'.
  final String textColor;

  /// 'stacked' (date/time/weather on separate lines) or 'inline' (all on
  /// one line, separated by dots).
  final String layout;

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
    this.style = 'elegant',
    this.textColor = 'white',
    this.layout = 'stacked',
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

  static const Map<String, Color> _colorPalette = {
    'white': Colors.white,
    'black': Colors.black,
    'amber': Colors.amber,
    'cyan': Colors.cyanAccent,
  };

  static const Map<String, Alignment> _alignments = {
    'topLeft': Alignment.topLeft,
    'topCenter': Alignment.topCenter,
    'topRight': Alignment.topRight,
    'centerLeft': Alignment.centerLeft,
    'center': Alignment.center,
    'centerRight': Alignment.centerRight,
    'bottomLeft': Alignment.bottomLeft,
    'bottomCenter': Alignment.bottomCenter,
    'bottomRight': Alignment.bottomRight,
  };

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

  Color get _textColor => _colorPalette[widget.textColor] ?? Colors.white;

  FontWeight get _primaryWeight {
    switch (widget.style) {
      case 'bold':
        return FontWeight.w700;
      case 'mono':
        return FontWeight.w500;
      case 'minimal':
        return FontWeight.w200;
      case 'elegant':
      default:
        return FontWeight.w300;
    }
  }

  FontWeight get _secondaryWeight =>
      widget.style == 'bold' ? FontWeight.w600 : FontWeight.w400;

  String? get _fontFamily => widget.style == 'mono' ? 'monospace' : null;

  List<FontFeature>? get _fontFeatures =>
      widget.style == 'mono' ? const [FontFeature.tabularFigures()] : null;

  double get _letterSpacing => widget.style == 'mono' ? 1.5 : 0;

  Alignment get _alignment =>
      _alignments[widget.position] ?? Alignment.bottomRight;

  CrossAxisAlignment get _crossAxisAlignment {
    if (widget.position.endsWith('Left')) return CrossAxisAlignment.start;
    if (widget.position.endsWith('Right')) return CrossAxisAlignment.end;
    return CrossAxisAlignment.center;
  }

  EdgeInsets get _outerPadding {
    const base = 24.0;
    final pos = widget.position;
    final left = pos.endsWith('Left') ? base : 0.0;
    final right = pos.endsWith('Right') ? base : 0.0;
    final top = pos.startsWith('top') ? base : 0.0;
    final bottom = pos.startsWith('bottom') ? base : 0.0;
    return EdgeInsets.fromLTRB(left, top, right, bottom);
  }

  List<Shadow> get _textShadows {
    if (widget.style == 'minimal') return const [];
    return const [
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
  }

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

  String? get _weatherString {
    final weather = _weather;
    if (!widget.showWeather || weather == null) return null;
    final unitSuffix = widget.weatherUnit == 'fahrenheit' ? '°F' : '°C';
    return '${WeatherService.iconFor(weather.weatherCode)}  ${weather.temperature.round()}$unitSuffix';
  }

  TextStyle get _primaryStyle => TextStyle(
        fontSize: _fontSize,
        fontWeight: _primaryWeight,
        fontFamily: _fontFamily,
        fontFeatures: _fontFeatures,
        letterSpacing: _letterSpacing,
        color: _textColor,
        shadows: _textShadows,
      );

  TextStyle get _secondaryStyle => TextStyle(
        fontSize: _secondaryFontSize,
        fontWeight: _secondaryWeight,
        fontFamily: _fontFamily,
        color: _textColor,
        shadows: _textShadows,
      );

  Widget _buildStacked() {
    final weatherText = _weatherString;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: _crossAxisAlignment,
      children: [
        if (widget.showDate)
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Text(_dateString, style: _secondaryStyle),
          ),
        Text(_timeString, style: _primaryStyle),
        if (weatherText != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(weatherText, style: _secondaryStyle),
          ),
      ],
    );
  }

  Widget _buildInline() {
    final weatherText = _weatherString;
    final separator = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Text('·', style: _secondaryStyle),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        if (widget.showDate) ...[
          Text(_dateString, style: _secondaryStyle),
          separator,
        ],
        Text(_timeString, style: _primaryStyle),
        if (weatherText != null) ...[
          separator,
          Text(weatherText, style: _secondaryStyle),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final content = widget.layout == 'inline' ? _buildInline() : _buildStacked();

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
