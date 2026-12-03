import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../infrastructure/services/weather_service.dart';

/// A beautiful clock overlay widget with customizable size, position, visual
/// style, color, font, layout, and date format, optionally showing seconds,
/// the date, a background card, and the current weather underneath the
/// time - optionally having the whole overlay periodically fade in and out
/// so it never permanently covers the photo.
class ClockOverlay extends StatefulWidget {
  /// Size of the time digits, 1 (smallest) to 5 (largest).
  final int timeSizeLevel;

  /// Size of the date (and weather) text, 1 (smallest) to 5 (largest) -
  /// independent of [timeSizeLevel], so the date can be made bigger or
  /// smaller relative to the time without the two being tied together.
  final int dateSizeLevel;

  /// One of: 'topLeft', 'topCenter', 'topRight', 'centerLeft', 'center',
  /// 'centerRight', 'bottomLeft', 'bottomCenter', 'bottomRight'.
  final String position;

  /// One of: 'elegant' (light, soft shadow), 'bold' (heavy weight),
  /// 'mono' (digital/monospace look), 'minimal' (thin, no shadow).
  final String style;

  /// One of: 'white', 'black', 'amber', 'cyan'.
  final String textColor;

  /// 'stacked' (date/time/weather on separate lines), 'inline' (all on one
  /// line, separated by dots), 'stackedReverse' (time first, then date and
  /// weather below it), or 'compact' (like inline but tighter, with no dot
  /// separators and smaller secondary text).
  final String layout;

  final bool use12HourFormat;
  final bool showSeconds;
  final bool showDate;

  /// One of: 'weekday_words_en' (e.g. "Wed, Dec 2, 2026"), 'korean_full'
  /// (e.g. "2026년 12월 2일 (수)"), 'korean_short' (e.g. "12월 2일 (수)"),
  /// 'numeric_dot' (e.g. "2026.12.02"), 'numeric_dash' (e.g. "2026-12-02"),
  /// or 'month_word_numeric' (month as a word, year/day as numbers, e.g.
  /// "Dec 2, 2026").
  final String dateFormat;

  /// When true (and [showDate] is true), the whole overlay - time, date,
  /// weather, and the translucent background card alike - fades in and out
  /// on a cycle instead of staying permanently visible, so it never
  /// continuously covers part of the underlying photo.
  final bool dateFadeEnabled;

  /// 'system' (platform/style default) or a Google Fonts family name such as
  /// 'notoSansKr', 'blackHanSans', 'nanumGothic', 'nanumMyeongjo',
  /// 'gothicA1', 'doHyeon', 'ibmPlexSansKr', 'poppins', 'robotoMono',
  /// 'playfairDisplay', 'bebasNeue'.
  final String font;

  final bool showBackground;
  final bool showWeather;
  final double? weatherLatitude;
  final double? weatherLongitude;
  final String weatherUnit; // 'celsius' or 'fahrenheit'

  const ClockOverlay({
    super.key,
    this.timeSizeLevel = 3,
    this.dateSizeLevel = 3,
    required this.position,
    this.style = 'elegant',
    this.textColor = 'white',
    this.layout = 'stacked',
    this.use12HourFormat = false,
    this.showSeconds = false,
    this.showDate = false,
    this.dateFormat = 'weekday_words_en',
    this.dateFadeEnabled = false,
    this.font = 'system',
    this.showBackground = false,
    this.showWeather = false,
    this.weatherLatitude,
    this.weatherLongitude,
    this.weatherUnit = 'celsius',
  });

  @override
  State<ClockOverlay> createState() => _ClockOverlayState();

  /// Applies [font] (one of the values above) to [base], the same way the
  /// clock overlay itself does - exposed statically on the public widget
  /// class (not the private State) so other widgets (e.g. the font picker's
  /// preview thumbnails in settings) render font samples with exactly the
  /// same mapping, instead of a second copy of this switch that could drift
  /// out of sync.
  static TextStyle applyFontFamily(String font, TextStyle base) {
    switch (font) {
      case 'notoSansKr':
        return GoogleFonts.notoSansKr(textStyle: base);
      case 'blackHanSans':
        return GoogleFonts.blackHanSans(textStyle: base);
      case 'nanumGothic':
        return GoogleFonts.nanumGothic(textStyle: base);
      case 'nanumMyeongjo':
        return GoogleFonts.nanumMyeongjo(textStyle: base);
      case 'gothicA1':
        return GoogleFonts.gothicA1(textStyle: base);
      case 'doHyeon':
        return GoogleFonts.doHyeon(textStyle: base);
      case 'ibmPlexSansKr':
        return GoogleFonts.ibmPlexSansKr(textStyle: base);
      case 'poppins':
        return GoogleFonts.poppins(textStyle: base);
      case 'robotoMono':
        return GoogleFonts.robotoMono(textStyle: base);
      case 'playfairDisplay':
        return GoogleFonts.playfairDisplay(textStyle: base);
      case 'bebasNeue':
        return GoogleFonts.bebasNeue(textStyle: base);
      case 'system':
      default:
        return base;
    }
  }
}

class _ClockOverlayState extends State<ClockOverlay> {
  static const _weatherRefreshInterval = Duration(minutes: 30);

  // How long the date stays visible / hidden in one fade cycle when
  // dateFadeEnabled is on, and how long the fade transition itself takes.
  static const _dateFadeVisibleDuration = Duration(seconds: 12);
  static const _dateFadeHiddenDuration = Duration(seconds: 8);
  static const _dateFadeTransitionDuration = Duration(milliseconds: 1500);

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

  static const List<String> _koreanWeekdays = ['월', '화', '수', '목', '금', '토', '일'];
  static const List<String> _englishMonthsShort = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  late Timer _clockTimer;
  Timer? _weatherTimer;
  Timer? _dateFadeTimer;
  DateTime _now = DateTime.now();
  WeatherReading? _weather;
  bool _dateVisible = true;

  @override
  void initState() {
    super.initState();
    // Update every second (needed whether or not seconds are displayed, so
    // the minute still rolls over promptly).
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _now = DateTime.now());
    });
    _setupWeather();
    _setupDateFade();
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
    if (oldWidget.showDate != widget.showDate ||
        oldWidget.dateFadeEnabled != widget.dateFadeEnabled) {
      _setupDateFade();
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

  void _setupDateFade() {
    _dateFadeTimer?.cancel();
    _dateFadeTimer = null;
    if (!widget.showDate || !widget.dateFadeEnabled) {
      setState(() => _dateVisible = true);
      return;
    }
    setState(() => _dateVisible = true);
    _scheduleNextDateFadeFlip(_dateFadeVisibleDuration);
  }

  void _scheduleNextDateFadeFlip(Duration delay) {
    _dateFadeTimer = Timer(delay, () {
      if (!mounted) return;
      setState(() => _dateVisible = !_dateVisible);
      _scheduleNextDateFadeFlip(
        _dateVisible ? _dateFadeVisibleDuration : _dateFadeHiddenDuration,
      );
    });
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    _weatherTimer?.cancel();
    _dateFadeTimer?.cancel();
    super.dispose();
  }

  // 5-level size scales for the time digits and the date text, set
  // independently of each other via widget.timeSizeLevel/dateSizeLevel.
  static const List<double> _timeSizeScale = [28, 38, 48, 60, 76];
  static const List<double> _dateSizeScale = [14, 18, 22, 28, 34];

  double get _fontSize =>
      _timeSizeScale[widget.timeSizeLevel.clamp(1, 5) - 1];

  double get _secondaryFontSize {
    final base = _dateSizeScale[widget.dateSizeLevel.clamp(1, 5) - 1];
    return widget.layout == 'compact' ? base * 0.85 : base;
  }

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

  // Only used when widget.font == 'system' and style == 'mono' - a real font
  // selection (Roboto Mono, etc.) takes over the monospace look otherwise.
  String? get _systemFontFamily =>
      widget.font == 'system' && widget.style == 'mono' ? 'monospace' : null;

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

  String get _dateString {
    final year = _now.year;
    final month = _now.month;
    final day = _now.day;
    final monthPadded = month.toString().padLeft(2, '0');
    final dayPadded = day.toString().padLeft(2, '0');
    final koreanWeekday = _koreanWeekdays[_now.weekday - 1];

    switch (widget.dateFormat) {
      case 'korean_full':
        return '$year년 $month월 $day일 ($koreanWeekday)';
      case 'korean_short':
        return '$month월 $day일 ($koreanWeekday)';
      case 'numeric_dot':
        return '$year.$monthPadded.$dayPadded';
      case 'numeric_dash':
        return '$year-$monthPadded-$dayPadded';
      case 'month_word_numeric':
        return '${_englishMonthsShort[month - 1]} $day, $year';
      case 'weekday_words_en':
      default:
        return DateFormat.yMMMEd(_localeCode).format(_now);
    }
  }

  String? get _weatherString {
    final weather = _weather;
    if (!widget.showWeather || weather == null) return null;
    final unitSuffix = widget.weatherUnit == 'fahrenheit' ? '°F' : '°C';
    return '${WeatherService.iconFor(weather.weatherCode)}  ${weather.temperature.round()}$unitSuffix';
  }

  // Applies the selected Google Fonts family (if any) on top of a base style,
  // preserving its size/weight/color/shadows/etc. 'system' leaves the base
  // style untouched. (See ClockOverlay.applyFontFamily above, which this
  // just delegates to.)
  TextStyle _applyFont(TextStyle base) =>
      ClockOverlay.applyFontFamily(widget.font, base);

  TextStyle get _primaryStyle => _applyFont(TextStyle(
        fontSize: _fontSize,
        fontWeight: _primaryWeight,
        fontFamily: _systemFontFamily,
        fontFeatures: _fontFeatures,
        letterSpacing: _letterSpacing,
        color: _textColor,
        shadows: _textShadows,
      ));

  TextStyle get _secondaryStyle => _applyFont(TextStyle(
        fontSize: _secondaryFontSize,
        fontWeight: _secondaryWeight,
        fontFamily: _systemFontFamily,
        color: _textColor,
        shadows: _textShadows,
      ));

  Widget _buildDateText() => Text(_dateString, style: _secondaryStyle);

  // The date, with the weather (icon + temperature) riding along right next
  // to it on the same line, instead of the weather taking a whole separate
  // line of its own - so there's no line spent on nothing but an icon and a
  // couple of digits. Falls back to plain date text when weather isn't
  // available.
  Widget _buildDateRow() {
    final weatherText = _weatherString;
    final dateText = _buildDateText();
    if (weatherText == null) return dateText;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        dateText,
        const SizedBox(width: 8),
        Text(weatherText, style: _secondaryStyle),
      ],
    );
  }

  Widget _buildStacked({bool reverse = false}) {
    final weatherText = _weatherString;
    final hasDate = widget.showDate;
    final dateWidget = hasDate
        ? Padding(
            padding: EdgeInsets.only(
              bottom: reverse ? 0 : 2,
              top: reverse ? 4 : 0,
            ),
            child: _buildDateRow(),
          )
        : null;
    final timeWidget = Text(_timeString, style: _primaryStyle);
    // Weather only gets its own line when there's no date line for it to
    // ride along with.
    final weatherWidget = (!hasDate && weatherText != null)
        ? Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(weatherText, style: _secondaryStyle),
          )
        : null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: _crossAxisAlignment,
      children: reverse
          ? [
              timeWidget,
              if (dateWidget != null) dateWidget,
              if (weatherWidget != null) weatherWidget,
            ]
          : [
              if (dateWidget != null) dateWidget,
              timeWidget,
              if (weatherWidget != null) weatherWidget,
            ],
    );
  }

  Widget _buildInline({bool compact = false}) {
    final weatherText = _weatherString;
    final hasDate = widget.showDate;
    final separator = compact
        ? const SizedBox(width: 10)
        : Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text('·', style: _secondaryStyle),
          );
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        if (hasDate) ...[
          _buildDateRow(),
          separator,
        ],
        Text(_timeString, style: _primaryStyle),
        // Only trails after the time when there's no date for it to sit
        // next to instead.
        if (!hasDate && weatherText != null) ...[
          separator,
          Text(weatherText, style: _secondaryStyle),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget content;
    switch (widget.layout) {
      case 'inline':
        content = _buildInline();
        break;
      case 'compact':
        content = _buildInline(compact: true);
        break;
      case 'stackedReverse':
        content = _buildStacked(reverse: true);
        break;
      case 'stacked':
      default:
        content = _buildStacked();
        break;
    }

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

    // When enabled (and a date is actually shown), the whole overlay - clock,
    // date, weather, and the translucent background card alike - fades in
    // and out on a cycle, so nothing about it permanently covers the photo.
    final fadedCard = (widget.showDate && widget.dateFadeEnabled)
        ? AnimatedOpacity(
            opacity: _dateVisible ? 1.0 : 0.0,
            duration: _dateFadeTransitionDuration,
            child: card,
          )
        : card;

    return Align(
      alignment: _alignment,
      child: Padding(
        padding: _outerPadding,
        child: fadedCard,
      ),
    );
  }
}
