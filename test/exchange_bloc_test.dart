import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/exchange/domain/entities/exchange_rate.dart';
import 'package:wallet_unsaac/features/exchange/domain/failures/exchange_failure.dart';
import 'package:wallet_unsaac/features/exchange/domain/repositories/exchange_repository.dart';
import 'package:wallet_unsaac/features/exchange/presentation/blocs/exchange/exchange_bloc.dart';
import 'package:wallet_unsaac/features/exchange/presentation/blocs/exchange/exchange_event.dart';
import 'package:wallet_unsaac/features/exchange/presentation/blocs/exchange/exchange_state.dart';

class _FakeExchangeRepository implements ExchangeRepository {
  _FakeExchangeRepository({this.rate, this.error});

  final ExchangeRate? rate;
  final ExchangeException? error;

  @override
  Future<ExchangeRate> fetchPenToUsd() async {
    if (error != null) throw error!;
    return rate!;
  }
}

void main() {
  final rate = ExchangeRate(
    base: 'PEN',
    target: 'USD',
    rate: 0.2685,
    updatedAt: DateTime.utc(2026, 12, 25),
  );

  blocTest<ExchangeBloc, ExchangeState>(
    'emit Loading y Ready al consultar',
    build: () => ExchangeBloc(_FakeExchangeRepository(rate: rate)),
    act: (bloc) => bloc.add(const ExchangeRequested()),
    expect: () => [
      isA<ExchangeLoading>(),
      isA<ExchangeReady>().having((state) => state.rate, 'rate', rate),
    ],
  );

  blocTest<ExchangeBloc, ExchangeState>(
    'emit Loading y Failure ante error',
    build: () => ExchangeBloc(
      _FakeExchangeRepository(
        error: const ExchangeException(
          ExchangeFailureReason.network,
          'Sin conexión con el servicio de tipo de cambio.',
        ),
      ),
    ),
    act: (bloc) => bloc.add(const ExchangeRequested()),
    expect: () => [
      isA<ExchangeLoading>(),
      isA<ExchangeFailure>().having(
        (state) => state.failure.reason,
        'reason',
        ExchangeFailureReason.network,
      ),
    ],
  );
}
