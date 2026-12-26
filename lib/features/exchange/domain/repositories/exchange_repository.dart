import '../entities/exchange_rate.dart';

abstract interface class ExchangeRepository {
  Future<ExchangeRate> fetchPenToUsd();
}
