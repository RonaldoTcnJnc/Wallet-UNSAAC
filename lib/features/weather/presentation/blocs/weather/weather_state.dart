import 'package:equatable/equatable.dart';

import '../../../domain/entities/weather.dart';
import '../../../domain/failures/weather_failure.dart';

sealed class WeatherState extends Equatable {
  const WeatherState();

  @override
  List<Object?> get props => const [];
}

final class WeatherInitial extends WeatherState {
  const WeatherInitial();
}

final class WeatherLoading extends WeatherState {
  const WeatherLoading();
}

final class WeatherReady extends WeatherState {
  const WeatherReady(this.weather, {this.isCached = false, this.cachedAt});

  final Weather weather;
  final bool isCached;
  final DateTime? cachedAt;

  @override
  List<Object?> get props => [weather, isCached, cachedAt];
}

final class WeatherFailure extends WeatherState {
  const WeatherFailure(this.failure);

  final WeatherFailureDetails failure;

  @override
  List<Object?> get props => [failure];
}
