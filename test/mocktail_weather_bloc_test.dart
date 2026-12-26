import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_bloc.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_event.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_state.dart';

class _MockWeatherRepository extends Mock implements WeatherRepository {}

void main() {
  late WeatherRepository repository;
  late WeatherBloc bloc;

  final weather = Weather(
    city: 'Cusco',
    temperatureC: 15.0,
    relativeHumidityPercent: 60.0,
    windSpeedKmh: 10.0,
    weatherCode: 0,
    condition: 'Despejado',
    observedAt: DateTime(2026, 12, 14),
  );

  setUp(() {
    repository = _MockWeatherRepository();
    bloc = WeatherBloc(repository);
  });

  tearDown(() {
    bloc.close();
  });

  group('WeatherBloc (Mocktail)', () {
    test('el estado inicial es WeatherInitial', () {
      expect(bloc.state, const WeatherInitial());
    });

    blocTest<WeatherBloc, WeatherState>(
      'emite [Loading, Ready] cuando la consulta es exitosa',
      setUp: () {
        when(() => repository.fetchWeather()).thenAnswer((_) async => weather);
      },
      build: () => bloc,
      act: (bloc) => bloc.add(const WeatherRequested()),
      expect: () => [
        const WeatherLoading(),
        WeatherReady(weather),
      ],
      verify: (_) {
        verify(() => repository.fetchWeather()).called(1);
      },
    );

    blocTest<WeatherBloc, WeatherState>(
      'emite [Loading, Failure] cuando hay un error de red (sin caché)',
      setUp: () {
        when(() => repository.fetchWeather()).thenThrow(
          const WeatherException(
            WeatherFailureReason.network,
            'Sin conexión a internet.',
          ),
        );
      },
      build: () => bloc,
      act: (bloc) => bloc.add(const WeatherRequested()),
      expect: () => [
        const WeatherLoading(),
        const WeatherFailure(
          WeatherFailureDetails(
            WeatherFailureReason.network,
            'Sin conexión a internet.',
          ),
        ),
      ],
    );

    blocTest<WeatherBloc, WeatherState>(
      'emite [Loading, Failure] cuando ocurre un timeout',
      setUp: () {
        when(() => repository.fetchWeather()).thenThrow(
          const WeatherException(
            WeatherFailureReason.timeout,
            'Tiempo de espera agotado.',
          ),
        );
      },
      build: () => bloc,
      act: (bloc) => bloc.add(const WeatherRequested()),
      expect: () => [
        const WeatherLoading(),
        const WeatherFailure(
          WeatherFailureDetails(
            WeatherFailureReason.timeout,
            'Tiempo de espera agotado.',
          ),
        ),
      ],
    );
  });
}
