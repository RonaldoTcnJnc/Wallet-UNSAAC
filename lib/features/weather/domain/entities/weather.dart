import 'package:equatable/equatable.dart';

class Weather extends Equatable {
  const Weather({
    required this.city,
    required this.temperatureC,
    required this.relativeHumidityPercent,
    required this.windSpeedKmh,
    required this.weatherCode,
    required this.condition,
    required this.observedAt,
  });

  final String city;
  final double temperatureC;
  final double relativeHumidityPercent;
  final double windSpeedKmh;
  final int weatherCode;
  final String condition;
  final DateTime observedAt;

  @override
  List<Object?> get props => [
    city,
    temperatureC,
    relativeHumidityPercent,
    windSpeedKmh,
    weatherCode,
    condition,
    observedAt,
  ];
}
