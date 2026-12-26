import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/exchange/domain/entities/exchange_rate.dart';
import 'package:wallet_unsaac/features/exchange/domain/failures/exchange_failure.dart';
import 'package:wallet_unsaac/features/exchange/domain/repositories/exchange_repository.dart';
import 'package:wallet_unsaac/features/exchange/presentation/blocs/exchange/exchange_bloc.dart';
import 'package:wallet_unsaac/features/exchange/presentation/widgets/exchange_card.dart';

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

Widget _host(ExchangeBloc bloc) => MaterialApp(
  home: Scaffold(
    body: BlocProvider.value(value: bloc, child: const ExchangeCard()),
  ),
);

void main() {
  testWidgets('estado inicial consulta y muestra tipo de cambio', (
    tester,
  ) async {
    final rate = ExchangeRate(
      base: 'PEN',
      target: 'USD',
      rate: 0.2685,
      updatedAt: DateTime.utc(2026, 12, 25),
    );
    final bloc = ExchangeBloc(_FakeExchangeRepository(rate: rate));
    await tester.pumpWidget(_host(bloc));

    expect(find.text('Consultar tipo de cambio'), findsOneWidget);
    await tester.tap(find.byKey(const Key('exchange-consult-button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('exchange-rate')), findsOneWidget);
    expect(find.text('1 PEN = 0.2685 USD'), findsOneWidget);
    expect(find.byKey(const Key('exchange-refresh-button')), findsOneWidget);
    expect(find.byKey(const Key('exchange-updated-at')), findsOneWidget);
    expect(find.byKey(const Key('exchange-source')), findsOneWidget);
  });

  testWidgets('error muestra mensaje y permite reintentar', (tester) async {
    final bloc = ExchangeBloc(
      _FakeExchangeRepository(
        error: const ExchangeException(
          ExchangeFailureReason.network,
          'Sin conexión con el servicio de tipo de cambio.',
        ),
      ),
    );
    await tester.pumpWidget(_host(bloc));

    await tester.tap(find.text('Consultar tipo de cambio'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('exchange-error-message')), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
  });
}
