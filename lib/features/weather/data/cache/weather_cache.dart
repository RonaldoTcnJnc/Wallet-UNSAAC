import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/weather.dart';

class CachedWeather {
  const CachedWeather({required this.weather, required this.cachedAt});

  final Weather weather;
  final DateTime cachedAt;
}

abstract interface class WeatherCache {
  Future<CachedWeather?> load();
  Future<void> save(Weather weather);
  Future<void> clear();
}

class SharedPreferencesWeatherCache implements WeatherCache {
  SharedPreferencesWeatherCache(this._preferences);

  static const _key = 'weather_last_valid_response';

  final SharedPreferences _preferences;

  static Future<SharedPreferencesWeatherCache> create() async {
    return SharedPreferencesWeatherCache(await SharedPreferences.getInstance());
  }

  @override
  Future<CachedWeather?> load() async {
    try {
      final raw = _preferences.getString(_key);
      if (raw == null) return null;

      final value = jsonDecode(raw);
      if (value is! Map) return null;

      final city = value['city'];
      final temperatureC = value['temperatureC'];
      final humidity = value['relativeHumidityPercent'];
      final wind = value['windSpeedKmh'];
      final weatherCode = value['weatherCode'];
      final condition = value['condition'];
      final observedAt = value['observedAt'];
      final cachedAt = value['cachedAt'];

      if (city is! String ||
          temperatureC is! num ||
          humidity is! num ||
          wind is! num ||
          weatherCode is! num ||
          condition is! String ||
          observedAt is! String ||
          cachedAt is! String) {
        await clear();
        return null;
      }

      final parsedObservedAt = DateTime.tryParse(observedAt);
      final parsedCachedAt = DateTime.tryParse(cachedAt);
      if (parsedObservedAt == null || parsedCachedAt == null) {
        await clear();
        return null;
      }

      return CachedWeather(
        cachedAt: parsedCachedAt,
        weather: Weather(
          city: city,
          temperatureC: temperatureC.toDouble(),
          relativeHumidityPercent: humidity.toDouble(),
          windSpeedKmh: wind.toDouble(),
          weatherCode: weatherCode.toInt(),
          condition: condition,
          observedAt: parsedObservedAt,
        ),
      );
    } catch (_) {
      await clear();
      return null;
    }
  }

  @override
  Future<void> save(Weather weather) async {
    await _preferences.setString(
      _key,
      jsonEncode({
        'city': weather.city,
        'temperatureC': weather.temperatureC,
        'relativeHumidityPercent': weather.relativeHumidityPercent,
        'windSpeedKmh': weather.windSpeedKmh,
        'weatherCode': weather.weatherCode,
        'condition': weather.condition,
        'observedAt': weather.observedAt.toIso8601String(),
        'cachedAt': DateTime.now().toIso8601String(),
      }),
    );
  }

  @override
  Future<void> clear() async {
    await _preferences.remove(_key);
  }
}

class MemoryWeatherCache implements WeatherCache {
  CachedWeather? _cached;

  @override
  Future<CachedWeather?> load() async => _cached;

  @override
  Future<void> save(Weather weather) async {
    _cached = CachedWeather(weather: weather, cachedAt: DateTime.now());
  }

  @override
  Future<void> clear() async {
    _cached = null;
  }
}
