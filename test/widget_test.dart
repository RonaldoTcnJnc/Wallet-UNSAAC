import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';
import 'package:wallet_unsaac/features/exchange/domain/entities/exchange_rate.dart';
import 'package:wallet_unsaac/features/exchange/domain/repositories/exchange_repository.dart';

class _MemoryThemePreferences implements ThemePreferences {
  @override
  Future<ThemeMode> loadMode() async => ThemeMode.system;

  @override
  Future<void> saveMode(ThemeMode mode) async {}
}

WalletApp _createApp({WalletRepository? walletRepository}) => WalletApp(
  firebaseStatus: const FirebaseStatus.notConfigured(),
  themePreferences: _MemoryThemePreferences(),
  initialThemeMode: ThemeMode.system,
  walletRepository: walletRepository,
  weatherRepository: _FakeWeatherRepository(),
  exchangeRepository: _FakeExchangeRepository(),
);

class _FailingAddWalletRepository implements WalletRepository {
  _FailingAddWalletRepository({this.failLoad = false});

  final bool failLoad;

  final summary = WalletSummary(
    movements: [
      Movement(
        id: 'existing-income',
        title: 'Beca conservada',
        category: 'Estudios',
        amount: 500,
        type: MovementType.income,
        date: DateTime(2026, 11, 1),
      ),
    ],
  );

  int watchCalls = 0;

  @override
  Stream<WalletSummary> watchSummary() {
    watchCalls++;
    if (failLoad) return Stream<WalletSummary>.error(Exception('offline'));
    return Stream<WalletSummary>.value(summary);
  }

  @override
  Stream<List<Movement>> watchTrash() => Stream.value(const []);

  @override
  Stream<WalletSummary> watchMonth(DateTime month) => watchSummary();

  @override
  Future<WalletSummary> loadSummary() async {
    if (failLoad) {
      throw Exception('network unavailable');
    }
    return summary;
  }

  @override
  Future<WalletSummary> addMovement(Movement movement) async {
    throw Exception('write failed');
  }

  @override
  Future<WalletSummary> removeMovement(String movementId) async => summary;

  @override
  Future<WalletSummary> softDelete(String movementId) async => summary;

  @override
  Future<WalletSummary> restoreMovement(String movementId) async => summary;

  @override
  Future<WalletSummary> clearMovements() async =>
      const WalletSummary(movements: []);

  @override
  Future<WalletSummary> updateMovement(Movement movement) async => summary;
}

class _RetryingTrashWalletRepository extends InMemoryWalletRepository {
  _RetryingTrashWalletRepository() : super(latency: Duration.zero);

  int attempts = 0;

  @override
  Stream<List<Movement>> watchTrash() {
    attempts++;
    if (attempts == 1) return Stream.error(Exception('offline'));
    return Stream.value(const []);
  }
}

class _FakeWeatherRepository implements WeatherRepository {
  @override
  Future<Weather> fetchWeather() async => Weather(
    city: 'Cusco',
    temperatureC: 18,
    relativeHumidityPercent: 55,
    windSpeedKmh: 7,
    weatherCode: 0,
    condition: 'Despejado',
    observedAt: DateTime(2026, 12, 25, 12),
  );
}

class _FakeExchangeRepository implements ExchangeRepository {
  @override
  Future<ExchangeRate> fetchPenToUsd() async => ExchangeRate(
    base: 'PEN',
    target: 'USD',
    rate: 0.2685,
    updatedAt: DateTime.utc(2026, 12, 25),
  );
}

void main() {
  testWidgets('la pantalla principal muestra el saldo de demostración', (
    tester,
  ) async {
    await tester.pumpWidget(_createApp());
    await tester.pumpAndSettle();

    expect(find.text('Wallet UNSAAC'), findsOneWidget);
    expect(find.text('Saldo disponible'), findsOneWidget);
    expect(find.text('S/ 1,274.60'), findsOneWidget);

    await tester.dragUntilVisible(
      find.text('Firebase: no configurado (modo local)'),
      find.byKey(const Key('wallet-movements-list')).first,
      const Offset(0, -250),
    );
    await tester.pumpAndSettle();
    expect(find.text('Firebase: no configurado (modo local)'), findsOneWidget);
  });

  testWidgets('muestra el estado vacío cuando no hay movimientos', (
    tester,
  ) async {
    final repository = InMemoryWalletRepository(
      latency: Duration.zero,
      movements: const [],
    );
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_createApp(walletRepository: repository));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('wallet-empty-state'), skipOffstage: false),
      findsOneWidget,
    );
  });

  testWidgets('valida el monto y registra desde el estado vacío', (
    tester,
  ) async {
    final repository = InMemoryWalletRepository(
      latency: Duration.zero,
      movements: const [],
    );
    await tester.pumpWidget(_createApp(walletRepository: repository));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ingreso').first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('new-movement-title')),
      'Ingreso inválido',
    );
    await tester.enterText(
      find.byKey(const Key('new-movement-category')),
      'Trabajo',
    );
    await tester.enterText(find.byKey(const Key('new-movement-amount')), '0');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('Escribe un monto mayor que cero.'), findsOneWidget);
    expect(find.text('Registrar movimiento'), findsOneWidget);
    expect(find.byKey(const Key('movement-saving-progress')), findsNothing);
    expect((await repository.loadSummary()).movements, isEmpty);

    await tester.enterText(find.byKey(const Key('new-movement-amount')), 'NaN');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Escribe un monto mayor que cero.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('new-movement-amount')),
      '1000001',
    );
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('El monto no puede superar 1 000 000.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('new-movement-amount')), '100');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    final savedMovements = (await repository.loadSummary()).movements;
    expect(savedMovements, hasLength(1));
    expect(savedMovements.single.title, 'Ingreso inválido');
  });

  testWidgets('confirma antes de eliminar un movimiento', (tester) async {
    final repository = InMemoryWalletRepository(
      latency: Duration.zero,
      movements: [
        Movement(
          id: 'delete-confirmation',
          title: 'Movimiento de prueba',
          category: 'Pruebas',
          amount: 25,
          type: MovementType.expense,
          date: DateTime(2026, 11, 1),
        ),
      ],
    );
    await tester.pumpWidget(_createApp(walletRepository: repository));
    await tester.pumpAndSettle();

    await tester.dragUntilVisible(
      find.text('Movimiento de prueba'),
      find.byKey(const Key('wallet-movements-list')).first,
      const Offset(0, -300),
    );
    final deleteButton = find.byTooltip('Eliminar movimiento').first;
    await tester.ensureVisible(deleteButton);
    await tester.tap(deleteButton);
    await tester.pumpAndSettle();

    expect(find.text('Eliminar movimiento'), findsOneWidget);
    expect(
      find.text(
        '¿Eliminar "Movimiento de prueba"? Podrás restaurarlo desde la papelera.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('Movimiento de prueba'), findsOneWidget);

    await tester.ensureVisible(deleteButton);
    await tester.tap(deleteButton);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Eliminar'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Movimiento de prueba'), findsNothing);
  });

  testWidgets('abre la papelera y permite restaurar el mismo movimiento', (
    tester,
  ) async {
    final deleted = Movement(
      id: 'tx-004',
      title: 'Pensión universitaria',
      category: 'Educación',
      amount: 350,
      type: MovementType.expense,
      date: DateTime(2026, 11, 4),
      deletedAt: DateTime(2026, 11, 5),
      createdBy: 'demo-user',
    );
    final repository = InMemoryWalletRepository(
      latency: Duration.zero,
      movements: [deleted],
    );
    await tester.pumpWidget(_createApp(walletRepository: repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Más opciones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Papelera'));
    await tester.pumpAndSettle();

    expect(find.text('Pensión universitaria'), findsOneWidget);
    expect(find.byTooltip('Restaurar movimiento'), findsOneWidget);
    await tester.tap(find.byTooltip('Restaurar movimiento'));
    await tester.pumpAndSettle();

    expect(find.text('La papelera está vacía.'), findsOneWidget);
    final activeSummary = await repository.loadSummary();
    expect(activeSummary.movements.single.id, 'tx-004');
    expect(activeSummary.movements.single.deletedAt, isNull);
  });

  testWidgets('muestra error de papelera y permite reintentar', (tester) async {
    final repository = _RetryingTrashWalletRepository();
    await tester.pumpWidget(_createApp(walletRepository: repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Más opciones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Papelera'));
    await tester.pumpAndSettle();

    expect(find.text('No se pudo cargar la papelera.'), findsOneWidget);
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(repository.attempts, 2);
    expect(find.text('La papelera está vacía.'), findsOneWidget);
  });

  testWidgets('el botón recorre los tres modos y refleja el modo actual', (
    tester,
  ) async {
    await tester.pumpWidget(_createApp());
    await tester.pumpAndSettle();

    MaterialApp app() => tester.widget<MaterialApp>(find.byType(MaterialApp));

    expect(app().themeMode, ThemeMode.system);
    expect(
      find.byTooltip('Tema del sistema. Cambiar a tema claro'),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Tema del sistema. Cambiar a tema claro'));
    await tester.pumpAndSettle();

    expect(app().themeMode, ThemeMode.light);
    expect(find.byTooltip('Tema claro. Cambiar a tema oscuro'), findsOneWidget);

    await tester.tap(find.byTooltip('Tema claro. Cambiar a tema oscuro'));
    await tester.pumpAndSettle();
    expect(app().themeMode, ThemeMode.dark);

    await tester.tap(find.byTooltip('Tema oscuro. Cambiar a tema del sistema'));
    await tester.pumpAndSettle();
    expect(app().themeMode, ThemeMode.system);
  });

  testWidgets('edita un movimiento y actualiza el saldo visible', (
    tester,
  ) async {
    await tester.pumpWidget(_createApp());
    await tester.pumpAndSettle();

    await tester.dragUntilVisible(
      find.text('Sueldo de prácticas'),
      find.byKey(const Key('wallet-movements-list')).first,
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    final editButton = find.byTooltip('Editar movimiento').first;
    await tester.ensureVisible(editButton);
    await tester.pumpAndSettle();
    await tester.tap(editButton);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('edit-movement-title')),
      'Sueldo corregido',
    );
    await tester.enterText(
      find.byKey(const Key('edit-movement-amount')),
      '1300',
    );
    await tester.tap(find.text('Guardar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('movement-tx-001')),
        matching: find.text('Sueldo corregido'),
      ),
      findsOneWidget,
    );
    await tester.drag(
      find.byKey(const Key('wallet-movements-list')).first,
      const Offset(0, 1000),
    );
    await tester.pump();
    expect(find.text('Sincronizando…'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text('S/ 1,374.60'),
      find.byKey(const Key('wallet-movements-list')).first,
      const Offset(0, 1000),
    );
    expect(find.text('S/ 1,374.60'), findsOneWidget);
    await tester.dragUntilVisible(
      find.text('Sueldo corregido'),
      find.byKey(const Key('wallet-movements-list')).first,
      const Offset(0, -300),
    );

    expect(find.text('Sueldo corregido'), findsOneWidget);
  });

  testWidgets('muestra el guardado sin ocultar el resumen', (tester) async {
    await tester.pumpWidget(_createApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ingreso'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('new-movement-title')),
      'Ingreso de prueba',
    );
    await tester.enterText(
      find.byKey(const Key('new-movement-category')),
      'Trabajo',
    );
    await tester.enterText(find.byKey(const Key('new-movement-amount')), '100');
    await tester.tap(find.text('Guardar'));
    await tester.pump();

    expect(find.byKey(const Key('movement-saving-progress')), findsOneWidget);
    expect(find.text('Guardando…'), findsOneWidget);
    expect(find.text('Saldo disponible'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('movement-saving-progress')), findsNothing);
    expect(find.text('S/ 1,374.60'), findsOneWidget);
  });

  testWidgets(
    'muestra fallo de alta y permite reintentar sin perder la lista',
    (tester) async {
      final repository = _FailingAddWalletRepository();
      await tester.pumpWidget(_createApp(walletRepository: repository));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ingreso'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('new-movement-title')),
        'Ingreso fallido',
      );
      await tester.enterText(
        find.byKey(const Key('new-movement-category')),
        'Trabajo',
      );
      await tester.enterText(
        find.byKey(const Key('new-movement-amount')),
        '100',
      );
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      expect(find.text('No se pudo guardar el movimiento.'), findsOneWidget);
      expect(find.text('S/ 500.00'), findsNWidgets(2));
      await tester.dragUntilVisible(
        find.text('Beca conservada'),
        find.byKey(const Key('wallet-movements-list')).first,
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      expect(find.text('Beca conservada'), findsOneWidget);
      expect(find.text('Reintentar'), findsOneWidget);
      expect(repository.watchCalls, 1);

      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();

      expect(repository.watchCalls, 2);
      expect(find.text('Beca conservada'), findsOneWidget);
      expect(
        find.text('No se pudo cargar el resumen de la billetera.'),
        findsNothing,
      );
    },
  );

  testWidgets('conserva la vista de error cuando falla la carga inicial', (
    tester,
  ) async {
    final repository = _FailingAddWalletRepository(failLoad: true);
    await tester.pumpWidget(_createApp(walletRepository: repository));
    await tester.pumpAndSettle();

    expect(
      find.text('No se pudo cargar el resumen de la billetera.'),
      findsOneWidget,
    );
    expect(
      find.text('Revisa la conexión y vuelve a intentarlo.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('wallet-movements-list')), findsNothing);
  });

  testWidgets('filtra la lista y conserva el saldo total', (tester) async {
    await tester.pumpWidget(_createApp());
    await tester.pumpAndSettle();

    final listView = find.byKey(const Key('wallet-movements-list')).first;
    final filterControl = find.byKey(const Key('movement-filter-control'));
    await tester.dragUntilVisible(
      filterControl,
      listView,
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: filterControl, matching: find.text('Egresos')),
    );
    await tester.pumpAndSettle();

    await tester.dragUntilVisible(
      find.text('Pensión universitaria'),
      listView,
      const Offset(0, -300),
    );
    expect(find.text('Pensión universitaria'), findsOneWidget);
    expect(find.text('Sueldo de prácticas'), findsNothing);

    await tester.dragUntilVisible(
      find.text('S/ 1,274.60'),
      listView,
      const Offset(0, 1000),
    );
    expect(find.text('S/ 1,274.60'), findsOneWidget);

    await tester.dragUntilVisible(
      filterControl,
      listView,
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: filterControl, matching: find.text('Ingresos')),
    );
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text('Sueldo de prácticas'),
      listView,
      const Offset(0, -300),
    );

    expect(find.text('Sueldo de prácticas'), findsOneWidget);
    expect(find.text('Pensión universitaria'), findsNothing);
  });

  testWidgets(
    'busca por categoría, combina el tipo y presenta vacío con opción de limpiar',
    (tester) async {
      await tester.pumpWidget(_createApp());
      await tester.pumpAndSettle();

      final listView = find.byKey(const Key('wallet-movements-list')).first;
      final filterControl = find.byKey(const Key('movement-filter-control'));
      final searchField = find.byKey(const Key('movement-search-field'));
      await tester.dragUntilVisible(
        filterControl,
        listView,
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(of: filterControl, matching: find.text('Egresos')),
      );
      await tester.pumpAndSettle();

      await tester.dragUntilVisible(
        searchField,
        listView,
        const Offset(0, 250),
      );
      await tester.enterText(searchField, 'transporte');
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
        find.text('Pasajes al campus'),
        listView,
        const Offset(0, -300),
      );
      expect(find.text('Pasajes al campus'), findsOneWidget);
      expect(find.text('Sueldo de prácticas'), findsNothing);

      await tester.dragUntilVisible(
        searchField,
        listView,
        const Offset(0, 250),
      );
      await tester.enterText(searchField, 'sin-coincidencias');
      await tester.pumpAndSettle();
      final emptyMessage = find
          .descendant(
            of: listView.first,
            matching: find.text(
              'No hay movimientos que coincidan con "sin-coincidencias".',
            ),
          )
          .first;
      await tester.dragUntilVisible(
        emptyMessage,
        listView,
        const Offset(0, -300),
      );
      expect(emptyMessage, findsOneWidget);

      await tester.dragUntilVisible(
        find.byKey(const Key('movement-search-clear')),
        listView,
        const Offset(0, 250),
      );
      await tester.tap(find.byKey(const Key('movement-search-clear')));
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
        find.text('Pensión universitaria'),
        listView,
        const Offset(0, -300),
      );
      expect(find.text('Pensión universitaria'), findsOneWidget);
      expect(find.text('Sueldo de prácticas'), findsNothing);

      await tester.dragUntilVisible(
        filterControl,
        listView,
        const Offset(0, 250),
      );
      await tester.tap(
        find.descendant(of: filterControl, matching: find.text('Todos')),
      );
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
        find.text('Sueldo de prácticas'),
        listView,
        const Offset(0, -300),
      );
      expect(find.text('Sueldo de prácticas'), findsOneWidget);
    },
  );
}
