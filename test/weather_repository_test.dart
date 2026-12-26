import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wallet_unsaac/features/weather/data/repositories/open_meteo_weather_repository.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';

String validWeatherJson() => '''
{
  "current": {
    "temperature_2m": 17.5,
    "relative_humidity_2m": 62,
    "wind_speed_10m": 8.4,
    "weather_code": 1,
    "time": "2026-12-25T12:00"
  }
}
''';

void main() {
  test('200 válido transforma JSON en Weather', () async {
    final repository = OpenMeteoWeatherRepository(
      client: MockClient(
        (request) async => http.Response(validWeatherJson(), 200),
      ),
    );

    final weather = await repository.fetchWeather();

    expect(weather.city, 'Cusco');
    expect(weather.temperatureC, 17.5);
    expect(weather.relativeHumidityPercent, 62);
    expect(weather.windSpeedKmh, 8.4);
    expect(weather.condition, 'Parcialmente nublado');
  });

  test('500 reintenta una vez y luego devuelve error server', () async {
    var calls = 0;
    final repository = OpenMeteoWeatherRepository(
      client: MockClient((request) async {
        calls++;
        return http.Response('{}', 500);
      }),
    );

    await expectLater(
      repository.fetchWeather(),
      throwsA(
        isA<WeatherException>().having(
          (e) => e.reason,
          'reason',
          WeatherFailureReason.server,
        ),
      ),
    );
    expect(calls, 2);
  });

  test('401 no reintenta', () async {
    var calls = 0;
    final repository = OpenMeteoWeatherRepository(
      client: MockClient((request) async {
        calls++;
        return http.Response('{}', 401);
      }),
    );

    await expectLater(
      repository.fetchWeather(),
      throwsA(
        isA<WeatherException>().having(
          (e) => e.reason,
          'reason',
          WeatherFailureReason.unauthorized,
        ),
      ),
    );
    expect(calls, 1);
  });

  test('JSON inválido produce invalidResponse', () async {
    final repository = OpenMeteoWeatherRepository(
      client: MockClient((request) async => http.Response('{broken', 200)),
    );

    await expectLater(
      repository.fetchWeather(),
      throwsA(
        isA<WeatherException>().having(
          (e) => e.reason,
          'reason',
          WeatherFailureReason.invalidResponse,
        ),
      ),
    );
  });

  test('timeout reintenta una vez', () async {
    var calls = 0;
    final repository = OpenMeteoWeatherRepository(
      client: MockClient((request) async {
        calls++;
        await Future<void>.delayed(const Duration(seconds: 9));
        return http.Response(validWeatherJson(), 200);
      }),
    );

    await expectLater(
      repository.fetchWeather(),
      throwsA(
        isA<WeatherException>().having(
          (e) => e.reason,
          'reason',
          WeatherFailureReason.timeout,
        ),
      ),
    );
    expect(calls, 2);
  });

  test('falla de red reintenta una vez', () async {
    var calls = 0;
    final repository = OpenMeteoWeatherRepository(
      client: MockClient((request) async {
        calls++;
        throw http.ClientException('sin red');
      }),
    );

    await expectLater(
      repository.fetchWeather(),
      throwsA(
        isA<WeatherException>().having(
          (e) => e.reason,
          'reason',
          WeatherFailureReason.network,
        ),
      ),
    );
    expect(calls, 2);
  });

  test('envía Authorization Bearer cuando se inyecta una clave', () async {
    String? authorization;
    final repository = OpenMeteoWeatherRepository(
      apiKey: 'test-key-not-real',
      client: MockClient((request) async {
        authorization = request.headers['authorization'];
        return http.Response(validWeatherJson(), 200);
      }),
    );

    await repository.fetchWeather();

    expect(authorization, 'Bearer test-key-not-real');
  });

  test('clave requerida ausente falla sin consultar HTTP', () async {
    var calls = 0;
    final repository = OpenMeteoWeatherRepository(
      apiKey: '',
      requireApiKey: true,
      client: MockClient((request) async {
        calls++;
        return http.Response(validWeatherJson(), 200);
      }),
    );

    await expectLater(
      repository.fetchWeather(),
      throwsA(
        isA<WeatherException>().having(
          (e) => e.reason,
          'reason',
          WeatherFailureReason.unauthorized,
        ),
      ),
    );
    expect(calls, 0);
  });

  test('403 no reintenta', () async {
    var calls = 0;
    final repository = OpenMeteoWeatherRepository(
      client: MockClient((request) async {
        calls++;
        return http.Response('{}', 403);
      }),
    );

    await expectLater(
      repository.fetchWeather(),
      throwsA(
        isA<WeatherException>().having(
          (e) => e.reason,
          'reason',
          WeatherFailureReason.forbidden,
        ),
      ),
    );
    expect(calls, 1);
  });

  test('404 no reintenta', () async {
    var calls = 0;
    final repository = OpenMeteoWeatherRepository(
      client: MockClient((request) async {
        calls++;
        return http.Response('{}', 404);
      }),
    );

    await expectLater(
      repository.fetchWeather(),
      throwsA(
        isA<WeatherException>().having(
          (error) => error.reason,
          'reason',
          WeatherFailureReason.notFound,
        ),
      ),
    );
    expect(calls, 1);
  });
}
