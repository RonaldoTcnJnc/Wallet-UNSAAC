import '../domain/entities/weather.dart';
import '../domain/failures/weather_failure.dart';

abstract final class OpenMeteoMapper {
  static Weather fromJson(Object? source) {
    if (source is! Map<String, dynamic>) {
      throw const WeatherException(
        WeatherFailureReason.invalidResponse,
        'Respuesta del servicio no válida.',
      );
    }

    final current = source['current'];
    if (current is! Map) {
      throw const WeatherException(
        WeatherFailureReason.invalidResponse,
        'Respuesta del servicio no válida.',
      );
    }

    final temperature = _finiteDouble(current['temperature_2m']);
    final humidity = _finiteDouble(current['relative_humidity_2m']);
    final wind = _finiteDouble(current['wind_speed_10m']);
    final code = _weatherCode(current['weather_code']);
    final time = current['time'];

    if (temperature == null ||
        humidity == null ||
        wind == null ||
        code == null ||
        time is! String) {
      throw const WeatherException(
        WeatherFailureReason.invalidResponse,
        'Respuesta del servicio no válida.',
      );
    }

    final observedAt = DateTime.tryParse(time);
    if (observedAt == null) {
      throw const WeatherException(
        WeatherFailureReason.invalidResponse,
        'Respuesta del servicio no válida.',
      );
    }

    return Weather(
      city: 'Cusco',
      temperatureC: temperature,
      relativeHumidityPercent: humidity,
      windSpeedKmh: wind,
      weatherCode: code,
      condition: _condition(code),
      observedAt: observedAt,
    );
  }

  static double? _finiteDouble(Object? value) {
    if (value is! num || !value.isFinite) return null;
    return value.toDouble();
  }

  static int? _weatherCode(Object? value) {
    if (value is int) return value;
    if (value is num && value.isFinite && value == value.roundToDouble()) {
      return value.toInt();
    }
    return null;
  }

  static String _condition(int code) => switch (code) {
    0 => 'Despejado',
    1 || 2 => 'Parcialmente nublado',
    3 => 'Nublado',
    >= 45 && <= 46 => 'Niebla',
    >= 51 && <= 57 => 'Llovizna',
    >= 61 && <= 67 => 'Lluvia',
    >= 71 && <= 77 => 'Nieve',
    >= 80 && <= 82 => 'Chubascos',
    >= 95 && <= 99 => 'Tormenta',
    _ => 'Condición desconocida',
  };
}
