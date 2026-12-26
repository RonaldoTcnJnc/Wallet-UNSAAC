import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/cache/weather_cache.dart';
import '../../../domain/failures/weather_failure.dart';
import '../../../domain/repositories/weather_repository.dart';
import 'weather_event.dart';
import 'weather_state.dart';

class WeatherBloc extends Bloc<WeatherEvent, WeatherState> {
  WeatherBloc(this._repository, {WeatherCache? cache})
    : _cache = cache ?? MemoryWeatherCache(),
      super(const WeatherInitial()) {
    on<WeatherRequested>(_onRequested);
    on<WeatherRetryRequested>(_onRequested);
  }

  final WeatherRepository _repository;
  final WeatherCache _cache;

  Future<void> _onRequested(
    WeatherEvent event,
    Emitter<WeatherState> emit,
  ) async {
    emit(const WeatherLoading());
    try {
      final weather = await _repository.fetchWeather();
      await _cache.save(weather);
      emit(WeatherReady(weather));
    } on WeatherException catch (error) {
      final canUseCache =
          error.reason == WeatherFailureReason.network ||
          error.reason == WeatherFailureReason.timeout ||
          error.reason == WeatherFailureReason.server;
      if (canUseCache) {
        final cached = await _cache.load();
        if (cached != null) {
          emit(
            WeatherReady(
              cached.weather,
              isCached: true,
              cachedAt: cached.cachedAt,
            ),
          );
          return;
        }
      }
      emit(WeatherFailure(WeatherFailureDetails(error.reason, error.message)));
    } catch (error, stackTrace) {
      final cached = await _cache.load();
      if (cached != null) {
        emit(
          WeatherReady(
            cached.weather,
            isCached: true,
            cachedAt: cached.cachedAt,
          ),
        );
      } else {
        emit(
          const WeatherFailure(
            WeatherFailureDetails(
              WeatherFailureReason.unknown,
              'No fue posible consultar el clima.',
            ),
          ),
        );
      }
    }
  }
}
