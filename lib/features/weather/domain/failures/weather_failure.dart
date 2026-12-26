import 'package:equatable/equatable.dart';

enum WeatherFailureReason {
  network,
  timeout,
  unauthorized,
  forbidden,
  notFound,
  server,
  invalidResponse,
  unknown,
}

class WeatherException implements Exception {
  const WeatherException(this.reason, this.message);

  final WeatherFailureReason reason;
  final String message;

  @override
  String toString() => 'WeatherException(${reason.name}: $message)';
}

class WeatherFailureDetails extends Equatable {
  const WeatherFailureDetails(this.reason, this.message);

  final WeatherFailureReason reason;
  final String message;

  @override
  List<Object?> get props => [reason, message];
}
