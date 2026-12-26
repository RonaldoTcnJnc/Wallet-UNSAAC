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

class WeatherFailureDetails {
  const WeatherFailureDetails(this.reason, this.message);

  final WeatherFailureReason reason;
  final String message;
}
