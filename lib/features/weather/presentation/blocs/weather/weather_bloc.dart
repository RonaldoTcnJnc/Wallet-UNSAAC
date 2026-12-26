import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/failures/weather_failure.dart';
import '../../../domain/repositories/weather_repository.dart';
import 'weather_event.dart';
import 'weather_state.dart';

class WeatherBloc extends Bloc<WeatherEvent, WeatherState> {
  WeatherBloc(this._repository) : super(const WeatherInitial()) {
    on<WeatherRequested>(_onRequested);
    on<WeatherRetryRequested>(_onRequested);
  }

  final WeatherRepository _repository;

  Future<void> _onRequested(
    WeatherEvent event,
    Emitter<WeatherState> emit,
  ) async {
    emit(const WeatherLoading());
    try {
      final weather = await _repository.fetchWeather();
      emit(WeatherReady(weather));
    } on WeatherException catch (error) {
      emit(WeatherFailure(WeatherFailureDetails(error.reason, error.message)));
    } catch (_) {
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
