import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/bloc/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/bloc/movements_event.dart';

void main() {
  testWidgets('muestra indicadores y las dos gráficas', (tester) async {
    final bloc = MovementsBloc(
      InMemoryWalletRepository(
        latency: Duration.zero,
        movements: [
          _movement('1', 'Sueldo', 'Trabajo', 1000, MovementType.income),
          _movement('2', 'Bus', 'Transporte', 50, MovementType.expense),
        ],
      ),
    )..add(const MovementsStarted());

    await tester.pumpWidget(_host(bloc));
    await tester.pump(const Duration(milliseconds: 1200));

    expect(find.text('Ingresos'), findsWidgets);
    expect(find.text('Egresos'), findsWidgets);
    expect(find.text('Saldo'), findsOneWidget);
    expect(find.text('Movimientos'), findsOneWidget);
    expect(
      find.byKey(const Key('dashboard-expense-comparison')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('dashboard-category-chart')), findsOneWidget);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -800));
    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.byKey(const Key('dashboard-monthly-chart')), findsOneWidget);
    expect(find.text('Saldo acumulado'), findsWidgets);
  });

  testWidgets('el filtro ofrece todos, ingresos y egresos', (tester) async {
    final bloc = MovementsBloc(
      InMemoryWalletRepository(
        latency: Duration.zero,
        movements: [
          _movement('1', 'Sueldo', 'Trabajo', 1000, MovementType.income),
          _movement('2', 'Bus', 'Transporte', 50, MovementType.expense),
        ],
      ),
    )..add(const MovementsStarted());

    await tester.pumpWidget(_host(bloc));
    await tester.pump(const Duration(milliseconds: 1200));

    expect(find.byKey(const Key('dashboard-type-filter')), findsOneWidget);
    expect(find.text('Todos'), findsOneWidget);
    expect(find.text('Ingresos'), findsWidgets);
    expect(find.text('Egresos'), findsWidgets);

    final control = tester.widget<SegmentedButton<DashboardTypeFilter>>(
      find.byKey(const Key('dashboard-type-filter')),
    );
    expect(control.selected, {DashboardTypeFilter.all});
  });

  testWidgets('muestra estado vacío sin movimientos', (tester) async {
    final bloc = MovementsBloc(
      InMemoryWalletRepository(latency: Duration.zero, movements: const []),
    )..add(const MovementsStarted());

    await tester.pumpWidget(_host(bloc));
    await tester.pump(const Duration(milliseconds: 1200));

    expect(find.text('No hay categorías para mostrar'), findsOneWidget);
    expect(
      find.text('No hay movimientos mensuales para mostrar'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('dashboard-monthly-chart')), findsNothing);
    expect(find.text('Sin comparación'), findsOneWidget);
    expect(
      tester
          .widget<OutlinedButton>(find.byKey(const Key('dashboard-copy-csv')))
          .onPressed,
      isNull,
    );
  });

  testWidgets('muestra estado de error y permite reintentar', (tester) async {
    final bloc = MovementsBloc(_ErrorWalletRepository())
      ..add(const MovementsStarted());

    await tester.pumpWidget(_host(bloc));
    await tester.pump(const Duration(milliseconds: 1200));

    expect(
      find.text('No se pudo cargar el resumen de la billetera.'),
      findsOneWidget,
    );
    expect(find.text('Reintentar'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1200));
  });
}

Widget _host(MovementsBloc bloc) {
  return MaterialApp(
    home: BlocProvider<MovementsBloc>.value(
      value: bloc,
      child: const DashboardPage(),
    ),
  );
}

Movement _movement(
  String id,
  String title,
  String category,
  double amount,
  MovementType type,
) => Movement(
  id: id,
  title: title,
  category: category,
  amount: amount,
  type: type,
  date: DateTime(2026, 1, 10),
);

class _ErrorWalletRepository extends InMemoryWalletRepository {
  _ErrorWalletRepository() : super(latency: Duration.zero, movements: const []);

  @override
  Stream<WalletSummary> watchSummary() async* {
    await Future<void>.delayed(Duration.zero);
    throw StateError('fallo controlado');
  }
}
