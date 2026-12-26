import 'package:equatable/equatable.dart';

sealed class WeatherEvent extends Equatable {
  const WeatherEvent();

  @override
  List<Object?> get props => const [];
}

final class WeatherRequested extends WeatherEvent {
  const WeatherRequested();
}

final class WeatherRetryRequested extends WeatherEvent {
  const WeatherRetryRequested();
}
