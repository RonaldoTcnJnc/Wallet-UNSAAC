import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_unsaac/features/weather/data/cache/weather_cache.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';

void main() {
  test('guarda y recupera la última respuesta válida', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final cache = SharedPreferencesWeatherCache(preferences);
    final weather = Weather(
      city: 'Cusco',
      temperatureC: 18,
      relativeHumidityPercent: 55,
      windSpeedKmh: 7,
      weatherCode: 0,
      condition: 'Despejado',
      observedAt: DateTime(2026, 12, 25, 12),
    );

    await cache.save(weather);
    final cached = await cache.load();

    expect(cached, isNotNull);
    expect(cached!.weather, weather);
    expect(cached.cachedAt, isA<DateTime>());
  });

  test('JSON corrupto se limpia sin lanzar excepción', () async {
    SharedPreferences.setMockInitialValues({
      'weather_last_valid_response': '{broken',
    });
    final preferences = await SharedPreferences.getInstance();
    final cache = SharedPreferencesWeatherCache(preferences);

    expect(await cache.load(), isNull);
  });

  test('clear elimina la respuesta cacheada', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final cache = SharedPreferencesWeatherCache(preferences);
    final weather = Weather(
      city: 'Cusco',
      temperatureC: 18,
      relativeHumidityPercent: 55,
      windSpeedKmh: 7,
      weatherCode: 0,
      condition: 'Despejado',
      observedAt: DateTime(2026, 12, 25, 12),
    );

    await cache.save(weather);
    await cache.clear();

    expect(await cache.load(), isNull);
  });
}
