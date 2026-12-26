import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/weather/data/cache/weather_cache.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_bloc.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_event.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_state.dart';

class _OfflineWeatherRepository implements WeatherRepository {
  @override
  Future<Weather> fetchWeather() async {
    throw const WeatherException(
      WeatherFailureReason.network,
      'Sin conexión con el servicio externo.',
    );
  }
}

void main() {
  final weather = Weather(
    city: 'Cusco',
    temperatureC: 18,
    relativeHumidityPercent: 55,
    windSpeedKmh: 7,
    weatherCode: 0,
    condition: 'Despejado',
    observedAt: DateTime(2026, 12, 25, 12),
  );

  blocTest<WeatherBloc, WeatherState>(
    'sin red muestra la última respuesta como desactualizada',
    build: () {
      final cache = MemoryWeatherCache();
      cache.save(weather);
      return WeatherBloc(_OfflineWeatherRepository(), cache: cache);
    },
    act: (bloc) => bloc.add(const WeatherRequested()),
    expect: () => [
      isA<WeatherLoading>(),
      isA<WeatherReady>()
          .having((state) => state.isCached, 'isCached', isTrue)
          .having((state) => state.weather, 'weather', weather)
          .having((state) => state.cachedAt, 'cachedAt', isA<DateTime>()),
    ],
  );

  blocTest<WeatherBloc, WeatherState>(
    'sin red y sin caché conserva el estado de error',
    build: () =>
        WeatherBloc(_OfflineWeatherRepository(), cache: MemoryWeatherCache()),
    act: (bloc) => bloc.add(const WeatherRequested()),
    expect: () => [
      isA<WeatherLoading>(),
      isA<WeatherFailure>().having(
        (state) => state.failure.reason,
        'reason',
        WeatherFailureReason.network,
      ),
    ],
  );
}
