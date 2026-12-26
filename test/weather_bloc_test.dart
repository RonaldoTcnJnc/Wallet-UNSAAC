import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_bloc.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_event.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_state.dart';

class _FakeWeatherRepository implements WeatherRepository {
  _FakeWeatherRepository({this.weather, this.error});

  final Weather? weather;
  final WeatherException? error;
  int calls = 0;

  @override
  Future<Weather> fetchWeather() async {
    calls++;
    if (error != null) throw error!;
    return weather!;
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
    'emit Loading y Ready al consultar',
    build: () => WeatherBloc(_FakeWeatherRepository(weather: weather)),
    act: (bloc) => bloc.add(const WeatherRequested()),
    expect: () => [
      isA<WeatherLoading>(),
      isA<WeatherReady>().having((state) => state.weather, 'weather', weather),
    ],
  );

  blocTest<WeatherBloc, WeatherState>(
    'emit Loading y Failure ante error',
    build: () => WeatherBloc(
      _FakeWeatherRepository(
        error: const WeatherException(
          WeatherFailureReason.network,
          'Sin conexión con el servicio externo.',
        ),
      ),
    ),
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
