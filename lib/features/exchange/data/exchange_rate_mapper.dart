import '../domain/entities/exchange_rate.dart';
import '../domain/failures/exchange_failure.dart';

abstract final class ExchangeRateMapper {
  static ExchangeRate fromJson(Object? source) {
    if (source is! Map<String, dynamic>) {
      throw const ExchangeException(
        ExchangeFailureReason.invalidResponse,
        'Respuesta de tipo de cambio no válida.',
      );
    }

    if (source['result'] != 'success') {
      throw const ExchangeException(
        ExchangeFailureReason.invalidResponse,
        'Respuesta de tipo de cambio no válida.',
      );
    }

    final base = source['base_code'];
    final rates = source['rates'];
    final rawUpdated = source['time_last_update_unix'];

    if (base is! String || rates is! Map || rawUpdated is! num) {
      throw const ExchangeException(
        ExchangeFailureReason.invalidResponse,
        'Respuesta de tipo de cambio no válida.',
      );
    }

    final usd = rates['USD'];
    if (usd is! num || !usd.isFinite || usd <= 0) {
      throw const ExchangeException(
        ExchangeFailureReason.invalidResponse,
        'Respuesta de tipo de cambio no válida.',
      );
    }

    return ExchangeRate(
      base: base,
      target: 'USD',
      rate: usd.toDouble(),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        rawUpdated.toInt() * 1000,
        isUtc: true,
      ),
    );
  }
}
