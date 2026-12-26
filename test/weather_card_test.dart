import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/weather/data/cache/weather_cache.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_bloc.dart';
import 'package:wallet_unsaac/features/weather/presentation/widgets/weather_card.dart';

class _FakeWeatherRepository implements WeatherRepository {
  _FakeWeatherRepository({this.weather, this.error});

  final Weather? weather;
  final WeatherException? error;

  @override
  Future<Weather> fetchWeather() async {
    if (error != null) throw error!;
    return weather!;
  }
}

Widget _host(WeatherBloc bloc) => MaterialApp(
  home: Scaffold(
    body: BlocProvider.value(value: bloc, child: const WeatherCard()),
  ),
);

void main() {
  testWidgets('estado inicial consulta y muestra clima', (tester) async {
    final weather = Weather(
      city: 'Cusco',
      temperatureC: 18,
      relativeHumidityPercent: 55,
      windSpeedKmh: 7,
      weatherCode: 0,
      condition: 'Despejado',
      observedAt: DateTime(2026, 12, 25, 12),
    );
    final bloc = WeatherBloc(_FakeWeatherRepository(weather: weather));
    await tester.pumpWidget(_host(bloc));

    expect(find.text('Consultar clima'), findsOneWidget);
    await tester.tap(find.byKey(const Key('weather-consult-button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('weather-temperature')), findsOneWidget);
    expect(find.text('18.0 °C'), findsOneWidget);
    expect(find.byKey(const Key('weather-refresh-button')), findsOneWidget);
    expect(find.byKey(const Key('weather-observed-at')), findsOneWidget);
  });

  testWidgets('error muestra mensaje y permite reintentar', (tester) async {
    final bloc = WeatherBloc(
      _FakeWeatherRepository(
        error: const WeatherException(
          WeatherFailureReason.network,
          'Sin conexión con el servicio externo.',
        ),
      ),
    );
    await tester.pumpWidget(_host(bloc));

    await tester.tap(find.text('Consultar clima'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('weather-error-message')), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
  });

  testWidgets('dato cacheado muestra desactualizado y reintento', (
    tester,
  ) async {
    final weather = Weather(
      city: 'Cusco',
      temperatureC: 18,
      relativeHumidityPercent: 55,
      windSpeedKmh: 7,
      weatherCode: 0,
      condition: 'Despejado',
      observedAt: DateTime(2026, 12, 25, 12),
    );
    final cache = MemoryWeatherCache();
    await cache.save(weather);
    final bloc = WeatherBloc(
      _FakeWeatherRepository(
        error: const WeatherException(
          WeatherFailureReason.network,
          'Sin conexión con el servicio externo.',
        ),
      ),
      cache: cache,
    );
    await tester.pumpWidget(_host(bloc));

    await tester.tap(find.text('Consultar clima'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('weather-stale-banner')), findsOneWidget);
    expect(find.textContaining('desactualizados'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
  });
}
