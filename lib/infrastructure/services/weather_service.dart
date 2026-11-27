import 'dart:convert';
import 'package:http/http.dart' as http;

/// A single current-weather reading.
class WeatherReading {
  final double temperature;
  final int weatherCode;
  final DateTime fetchedAt;

  WeatherReading({
    required this.temperature,
    required this.weatherCode,
    required this.fetchedAt,
  });
}

/// One result from a place-name search.
class GeocodingResult {
  final String name;
  final String? admin1;
  final String? country;
  final double latitude;
  final double longitude;

  GeocodingResult({
    required this.name,
    this.admin1,
    this.country,
    required this.latitude,
    required this.longitude,
  });

  String get displayName =>
      [name, admin1, country].where((s) => s != null && s.isNotEmpty).join(', ');
}

/// Free, no-API-key weather + geocoding via Open-Meteo.
class WeatherService {
  static Future<WeatherReading?> fetchCurrent({
    required double latitude,
    required double longitude,
    required String unit, // 'celsius' or 'fahrenheit'
  }) async {
    final tempUnit = unit == 'fahrenheit' ? 'fahrenheit' : 'celsius';
    final uri = Uri.parse(
      'https://api.open-meteo.com/v1/forecast'
      '?latitude=$latitude&longitude=$longitude'
      '&current=temperature_2m,weather_code'
      '&temperature_unit=$tempUnit'
      '&timezone=auto',
    );
    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return null;
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final current = json['current'] as Map<String, dynamic>?;
      if (current == null) return null;
      final temp = current['temperature_2m'];
      final code = current['weather_code'];
      if (temp == null || code == null) return null;
      return WeatherReading(
        temperature: (temp as num).toDouble(),
        weatherCode: (code as num).toInt(),
        fetchedAt: DateTime.now(),
      );
    } catch (_) {
      return null;
    }
  }

  static Future<List<GeocodingResult>> searchLocation(String query) async {
    if (query.trim().isEmpty) return [];
    final uri = Uri.parse(
      'https://geocoding-api.open-meteo.com/v1/search'
      '?name=${Uri.encodeQueryComponent(query.trim())}&count=8&language=ko&format=json',
    );
    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return [];
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final results = json['results'] as List<dynamic>?;
      if (results == null) return [];
      return results.map((r) {
        final m = r as Map<String, dynamic>;
        return GeocodingResult(
          name: m['name'] as String? ?? '',
          admin1: m['admin1'] as String?,
          country: m['country'] as String?,
          latitude: (m['latitude'] as num).toDouble(),
          longitude: (m['longitude'] as num).toDouble(),
        );
      }).toList();
    } catch (_) {
      return [];
    }
  }

  /// Rough emoji mapping from WMO weather codes.
  static String iconFor(int code) {
    if (code == 0) return '☀️';
    if (code == 1 || code == 2) return '🌤️';
    if (code == 3) return '☁️';
    if (code == 45 || code == 48) return '🌫️';
    if (code >= 51 && code <= 57) return '🌦️';
    if (code >= 61 && code <= 67) return '🌧️';
    if (code >= 71 && code <= 77) return '❄️';
    if (code >= 80 && code <= 82) return '🌦️';
    if (code >= 85 && code <= 86) return '🌨️';
    if (code >= 95 && code <= 99) return '⛈️';
    return '🌡️';
  }
}
