enum ExchangeFailureReason {
  network,
  timeout,
  unauthorized,
  forbidden,
  notFound,
  server,
  invalidResponse,
  unknown,
}

class ExchangeException implements Exception {
  const ExchangeException(this.reason, this.message);

  final ExchangeFailureReason reason;
  final String message;

  @override
  String toString() => 'ExchangeException(${reason.name}: $message)';
}

class ExchangeFailureDetails {
  const ExchangeFailureDetails(this.reason, this.message);

  final ExchangeFailureReason reason;
  final String message;
}
