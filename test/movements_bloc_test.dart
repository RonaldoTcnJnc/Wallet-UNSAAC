import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/bloc/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/bloc/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/bloc/movements_state.dart';

class _FailingWalletRepository implements WalletRepository {
  @override
  Stream<WalletSummary> watchSummary() =>
      Stream<WalletSummary>.error(Exception('network unavailable'));

  @override
  Stream<List<Movement>> watchTrash() => Stream<List<Movement>>.empty();

  @override
  Stream<WalletSummary> watchMonth(DateTime month) => watchSummary();

  @override
  Future<WalletSummary> loadSummary() async =>
      throw Exception('network unavailable');

  @override
  Future<WalletSummary> addMovement(Movement movement) async =>
      throw Exception('write failed');

  @override
  Future<WalletSummary> removeMovement(String movementId) async =>
      throw Exception('delete failed');

  @override
  Future<WalletSummary> softDelete(String movementId) async =>
      throw Exception('delete failed');

  @override
  Future<WalletSummary> restoreMovement(String movementId) async =>
      throw StateError('restore failed');

  @override
  Future<WalletSummary> clearMovements() async =>
      throw Exception('clear failed');

  @override
  Future<WalletSummary> updateMovement(Movement movement) async =>
      throw Exception('update failed');
}

class _ControlledWalletRepository extends InMemoryWalletRepository {
  _ControlledWalletRepository(List<Movement> movements)
    : super(latency: Duration.zero, movements: movements);

  final Map<String, Completer<WalletSummary>> pendingUpdates = {};

  @override
  Future<WalletSummary> updateMovement(Movement movement) => pendingUpdates
      .putIfAbsent(movement.id, Completer<WalletSummary>.new)
      .future;
}

void main() {
  late _ControlledWalletRepository repository;

  final initialMovements = [
    Movement(
      id: 'income-1',
      title: 'Beca',
      category: 'Estudios',
      amount: 500,
      type: MovementType.income,
      date: DateTime(2026, 11, 1),
    ),
    Movement(
      id: 'expense-1',
      title: 'Libros',
      category: 'Estudios',
      amount: 100,
      type: MovementType.expense,
      date: DateTime(2026, 11, 2),
    ),
  ];

  test('MovementsReady copia isSaving sin mutar el estado original', () {
    final ready = MovementsReady(WalletSummary(movements: initialMovements));
    final saving = ready.copyWith(isSaving: true);

    expect(ready.isSaving, isFalse);
    expect(saving.isSaving, isTrue);
    expect(saving.summary, ready.summary);
    expect(saving, isNot(ready));
    expect(saving.copyWith(isSaving: true), saving);
  });

  blocTest<MovementsBloc, MovementsState>(
    'parte de estado inicial',
    build: () => MovementsBloc(
      InMemoryWalletRepository(
        latency: Duration.zero,
        movements: initialMovements,
      ),
    ),
    expect: () => <MovementsState>[],
    verify: (bloc) => expect(bloc.state, const MovementsInitial()),
  );

  blocTest<MovementsBloc, MovementsState>(
    'carga el resumen al iniciar',
    build: () => MovementsBloc(
      InMemoryWalletRepository(
        latency: Duration.zero,
        movements: initialMovements,
      ),
    ),
    act: (bloc) => bloc.add(const MovementsStarted()),
    expect: () => [const MovementsLoading(), isA<MovementsReady>()],
  );

  blocTest<MovementsBloc, MovementsState>(
    'restaura un movimiento y publica el resumen activo',
    build: () => MovementsBloc(
      InMemoryWalletRepository(
        latency: Duration.zero,
        movements: [
          initialMovements.first.copyWith(deletedAt: DateTime(2026, 11, 3)),
          initialMovements.last,
        ],
      ),
    ),
    seed: () =>
        MovementsReady(WalletSummary(movements: [initialMovements.last])),
    act: (bloc) => bloc.add(const MovementRestored('income-1')),
    expect: () => [
      isA<MovementsReady>().having(
        (state) => state.isSaving,
        'isSaving',
        isTrue,
      ),
      isA<MovementsReady>().having(
        (state) => state.summary.movements.map((movement) => movement.id),
        'active movement ids',
        ['income-1', 'expense-1'],
      ),
    ],
  );

  blocTest<MovementsBloc, MovementsState>(
    'expone el error si falla la restauración',
    build: () => MovementsBloc(_FailingWalletRepository()),
    seed: () => MovementsReady(WalletSummary(movements: initialMovements)),
    act: (bloc) => bloc.add(const MovementRestored('income-1')),
    expect: () => [
      isA<MovementsReady>().having(
        (state) => state.isSaving,
        'isSaving',
        isTrue,
      ),
      isA<MovementsFailure>().having(
        (state) => state.message,
        'message',
        'No se pudo restaurar el movimiento.',
      ),
    ],
  );

  blocTest<MovementsBloc, MovementsState>(
    'ignora el filtro mientras el bloc no está listo',
    build: () => MovementsBloc(
      InMemoryWalletRepository(
        latency: Duration.zero,
        movements: initialMovements,
      ),
    ),
    act: (bloc) =>
        bloc.add(const MovementsFilterChanged(MovementFilter.income)),
    expect: () => <MovementsState>[],
  );

  blocTest<MovementsBloc, MovementsState>(
    'filtra ingresos sin modificar el resumen ni el saldo',
    build: () => MovementsBloc(
      InMemoryWalletRepository(
        latency: Duration.zero,
        movements: initialMovements,
      ),
    ),
    seed: () => MovementsReady(WalletSummary(movements: initialMovements)),
    act: (bloc) =>
        bloc.add(const MovementsFilterChanged(MovementFilter.income)),
    expect: () => [
      isA<MovementsReady>().having(
        (state) => state.filter,
        'filter',
        MovementFilter.income,
      ),
    ],
    verify: (bloc) {
      final state = bloc.state as MovementsReady;
      expect(state.visibleMovements.map((movement) => movement.id), [
        'income-1',
      ]);
      expect(state.summary, WalletSummary(movements: initialMovements));
      expect(state.summary.balance, 400);
    },
  );

  blocTest<MovementsBloc, MovementsState>(
    'filtra egresos sin modificar el resumen ni el saldo',
    build: () => MovementsBloc(
      InMemoryWalletRepository(
        latency: Duration.zero,
        movements: initialMovements,
      ),
    ),
    seed: () => MovementsReady(WalletSummary(movements: initialMovements)),
    act: (bloc) =>
        bloc.add(const MovementsFilterChanged(MovementFilter.expense)),
    expect: () => [
      isA<MovementsReady>().having(
        (state) => state.filter,
        'filter',
        MovementFilter.expense,
      ),
    ],
    verify: (bloc) {
      final state = bloc.state as MovementsReady;
      expect(state.visibleMovements.map((movement) => movement.id), [
        'expense-1',
      ]);
      expect(state.summary, WalletSummary(movements: initialMovements));
      expect(state.summary.balance, 400);
    },
  );

  blocTest<MovementsBloc, MovementsState>(
    'muestra todos los movimientos al seleccionar todos',
    build: () => MovementsBloc(
      InMemoryWalletRepository(
        latency: Duration.zero,
        movements: initialMovements,
      ),
    ),
    seed: () => MovementsReady(
      WalletSummary(movements: initialMovements),
      filter: MovementFilter.income,
    ),
    act: (bloc) => bloc.add(const MovementsFilterChanged(MovementFilter.all)),
    expect: () => [
      isA<MovementsReady>().having(
        (state) => state.filter,
        'filter',
        MovementFilter.all,
      ),
    ],
    verify: (bloc) {
      final state = bloc.state as MovementsReady;
      expect(state.visibleMovements, initialMovements);
      expect(state.summary.balance, 400);
    },
  );

  blocTest<MovementsBloc, MovementsState>(
    'busca coincidencias en el título sin distinguir mayúsculas',
    build: () => MovementsBloc(
      InMemoryWalletRepository(
        latency: Duration.zero,
        movements: initialMovements,
      ),
    ),
    seed: () => MovementsReady(WalletSummary(movements: initialMovements)),
    act: (bloc) => bloc.add(const MovementsSearchChanged('  bEcA  ')),
    expect: () => [
      isA<MovementsReady>().having((state) => state.query, 'query', '  bEcA  '),
    ],
    verify: (bloc) {
      final state = bloc.state as MovementsReady;
      expect(state.visibleMovements.map((movement) => movement.id), [
        'income-1',
      ]);
      expect(state.summary.movements, initialMovements);
      expect(state.summary.balance, 400);
    },
  );

  blocTest<MovementsBloc, MovementsState>(
    'busca coincidencias en la categoría',
    build: () => MovementsBloc(
      InMemoryWalletRepository(
        latency: Duration.zero,
        movements: initialMovements,
      ),
    ),
    seed: () => MovementsReady(WalletSummary(movements: initialMovements)),
    act: (bloc) => bloc.add(const MovementsSearchChanged('estudios')),
    expect: () => [isA<MovementsReady>()],
    verify: (bloc) {
      final state = bloc.state as MovementsReady;
      expect(state.visibleMovements.map((movement) => movement.id), [
        'income-1',
        'expense-1',
      ]);
      expect(state.summary.balance, 400);
    },
  );

  blocTest<MovementsBloc, MovementsState>(
    'combina el tipo con la búsqueda y restablece los resultados al limpiar',
    build: () => MovementsBloc(
      InMemoryWalletRepository(
        latency: Duration.zero,
        movements: initialMovements,
      ),
    ),
    seed: () => MovementsReady(
      WalletSummary(movements: initialMovements),
      filter: MovementFilter.expense,
    ),
    act: (bloc) async {
      bloc.add(const MovementsSearchChanged('estudios'));
      await bloc.stream.firstWhere(
        (state) => state is MovementsReady && state.query == 'estudios',
      );
      bloc.add(const MovementsSearchChanged(''));
      await bloc.stream.firstWhere(
        (state) => state is MovementsReady && state.query.isEmpty,
      );
    },
    expect: () => [
      isA<MovementsReady>().having((state) => state.query, 'query', 'estudios'),
      isA<MovementsReady>().having((state) => state.query, 'query', ''),
    ],
    verify: (bloc) {
      final state = bloc.state as MovementsReady;
      expect(state.visibleMovements.map((movement) => movement.id), [
        'expense-1',
      ]);
      expect(state.summary.movements, initialMovements);
      expect(state.summary.balance, 400);
    },
  );

  blocTest<MovementsBloc, MovementsState>(
    'mantiene el resumen ante una búsqueda sin coincidencias',
    build: () => MovementsBloc(
      InMemoryWalletRepository(
        latency: Duration.zero,
        movements: initialMovements,
      ),
    ),
    seed: () => MovementsReady(WalletSummary(movements: initialMovements)),
    act: (bloc) =>
        bloc.add(const MovementsSearchChanged('categoría inexistente')),
    expect: () => [isA<MovementsReady>()],
    verify: (bloc) {
      final state = bloc.state as MovementsReady;
      expect(state.visibleMovements, isEmpty);
      expect(state.query, 'categoría inexistente');
      expect(state.summary.movements, initialMovements);
      expect(state.summary.balance, 400);
    },
  );

  blocTest<MovementsBloc, MovementsState>(
    'conserva el filtro al agregar un movimiento',
    build: () => MovementsBloc(
      InMemoryWalletRepository(
        latency: Duration.zero,
        movements: initialMovements,
      ),
    ),
    seed: () => MovementsReady(
      WalletSummary(movements: initialMovements),
      filter: MovementFilter.income,
    ),
    act: (bloc) => bloc.add(
      MovementAdded(
        Movement(
          id: 'income-2',
          title: 'Trabajo',
          category: 'Empleo',
          amount: 200,
          type: MovementType.income,
          date: DateTime(2026, 11, 3),
        ),
      ),
    ),
    expect: () => [
      isA<MovementsReady>()
          .having((state) => state.filter, 'filter', MovementFilter.income)
          .having((state) => state.isSaving, 'isSaving', isTrue),
      isA<MovementsReady>()
          .having((state) => state.filter, 'filter', MovementFilter.income)
          .having((state) => state.isSaving, 'isSaving', isFalse),
    ],
    verify: (bloc) {
      final state = bloc.state as MovementsReady;
      expect(state.summary.balance, 600);
      expect(state.visibleMovements.map((movement) => movement.id), [
        'income-1',
        'income-2',
      ]);
    },
  );

  blocTest<MovementsBloc, MovementsState>(
    'agrega un movimiento y publica el resumen actualizado',
    build: () => MovementsBloc(
      InMemoryWalletRepository(
        latency: Duration.zero,
        movements: initialMovements,
      ),
    ),
    seed: () => MovementsReady(WalletSummary(movements: initialMovements)),
    act: (bloc) => bloc.add(
      MovementAdded(
        Movement(
          id: 'income-2',
          title: 'Trabajo',
          category: 'Empleo',
          amount: 200,
          type: MovementType.income,
          date: DateTime(2026, 11, 3),
        ),
      ),
    ),
    expect: () => [
      isA<MovementsReady>().having(
        (state) => state.isSaving,
        'isSaving',
        isTrue,
      ),
      isA<MovementsReady>().having(
        (state) => state.isSaving,
        'isSaving',
        isFalse,
      ),
    ],
    verify: (bloc) {
      final summary = (bloc.state as MovementsReady).summary;
      expect(summary.movements, hasLength(3));
      expect(summary.balance, 600);
    },
  );

  blocTest<MovementsBloc, MovementsState>(
    'elimina un movimiento por id',
    build: () => MovementsBloc(
      InMemoryWalletRepository(
        latency: Duration.zero,
        movements: initialMovements,
      ),
    ),
    seed: () => MovementsReady(WalletSummary(movements: initialMovements)),
    act: (bloc) => bloc.add(const MovementRemoved('expense-1')),
    expect: () => [isA<MovementsReady>()],
    verify: (bloc) {
      final summary = (bloc.state as MovementsReady).summary;
      expect(summary.movements, hasLength(1));
      expect(summary.balance, 500);
    },
  );

  blocTest<MovementsBloc, MovementsState>(
    'elimina lógicamente un movimiento y lo oculta del resumen',
    build: () => MovementsBloc(
      InMemoryWalletRepository(
        latency: Duration.zero,
        movements: initialMovements,
      ),
    ),
    seed: () => MovementsReady(WalletSummary(movements: initialMovements)),
    act: (bloc) => bloc.add(const MovementSoftDeleted('expense-1')),
    expect: () => [isA<MovementsReady>()],
    verify: (bloc) {
      final summary = (bloc.state as MovementsReady).summary;
      expect(summary.movements.map((movement) => movement.id), ['income-1']);
      expect(summary.balance, 500);
    },
  );

  blocTest<MovementsBloc, MovementsState>(
    'edita en el mismo lugar, conserva id y actualiza el saldo',
    build: () => MovementsBloc(
      InMemoryWalletRepository(
        latency: Duration.zero,
        movements: initialMovements,
      ),
    ),
    seed: () => MovementsReady(WalletSummary(movements: initialMovements)),
    act: (bloc) => bloc.add(
      MovementUpdated(
        initialMovements[1].copyWith(title: 'Textos', amount: 150),
      ),
    ),
    expect: () => [
      isA<MovementsReady>().having(
        (state) => state.isSyncing,
        'isSyncing',
        isTrue,
      ),
      isA<MovementsReady>().having(
        (state) => state.isSyncing,
        'isSyncing',
        isFalse,
      ),
    ],
    verify: (bloc) {
      final updated = (bloc.state as MovementsReady).summary;
      expect(updated.movements, hasLength(2));
      expect(updated.movements[1].id, 'expense-1');
      expect(updated.movements[1].title, 'Textos');
      expect(updated.balance, 350);
    },
  );

  blocTest<MovementsBloc, MovementsState>(
    'muestra la edición inmediatamente y la confirma al responder el repositorio',
    build: () {
      repository = _ControlledWalletRepository(initialMovements);
      return MovementsBloc(repository);
    },
    seed: () => MovementsReady(WalletSummary(movements: initialMovements)),
    act: (bloc) async {
      bloc.add(
        MovementUpdated(initialMovements[1].copyWith(title: 'Textos nuevos')),
      );
      final optimisticState =
          await bloc.stream.firstWhere(
                (state) => state is MovementsReady && state.isSyncing,
              )
              as MovementsReady;
      expect(optimisticState.summary.movements[1].title, 'Textos nuevos');

      final confirmedMovement = initialMovements[1].copyWith(
        title: 'Textos nuevos',
        updatedAt: DateTime(2026, 11, 8),
      );
      repository.pendingUpdates['expense-1']!.complete(
        WalletSummary(movements: [initialMovements[0], confirmedMovement]),
      );
      await bloc.stream.firstWhere(
        (state) => state is MovementsReady && !state.isSyncing,
      );
    },
    expect: () => [
      isA<MovementsReady>()
          .having((state) => state.isSyncing, 'isSyncing', isTrue)
          .having(
            (state) => state.summary.movements[1].title,
            'optimistic title',
            'Textos nuevos',
          ),
      isA<MovementsReady>()
          .having((state) => state.isSyncing, 'isSyncing', isFalse)
          .having(
            (state) => state.summary.movements[1].updatedAt,
            'confirmed updatedAt',
            DateTime(2026, 11, 8),
          ),
    ],
  );

  blocTest<MovementsBloc, MovementsState>(
    'revierte la edición optimista y conserva el resumen al fallar',
    build: () {
      repository = _ControlledWalletRepository(initialMovements);
      return MovementsBloc(repository);
    },
    seed: () => MovementsReady(WalletSummary(movements: initialMovements)),
    act: (bloc) async {
      bloc.add(
        MovementUpdated(initialMovements[1].copyWith(title: 'No guardado')),
      );
      await bloc.stream.firstWhere(
        (state) => state is MovementsReady && state.isSyncing,
      );
      repository.pendingUpdates['expense-1']!.completeError(
        Exception('write failed'),
      );
      await bloc.stream.firstWhere((state) => state is MovementsFailure);
    },
    expect: () => [
      isA<MovementsReady>()
          .having((state) => state.isSyncing, 'isSyncing', isTrue)
          .having(
            (state) => state.summary.movements[1].title,
            'optimistic title',
            'No guardado',
          ),
      isA<MovementsFailure>()
          .having(
            (state) => state.summary,
            'rolled back summary',
            WalletSummary(movements: initialMovements),
          )
          .having((state) => state.isSyncing, 'isSyncing', isFalse),
    ],
  );

  blocTest<MovementsBloc, MovementsState>(
    'el rollback de una edición no sobrescribe otra edición confirmada',
    build: () {
      repository = _ControlledWalletRepository(initialMovements);
      return MovementsBloc(repository);
    },
    seed: () => MovementsReady(WalletSummary(movements: initialMovements)),
    act: (bloc) async {
      final updatedIncome = initialMovements[0].copyWith(
        title: 'Ingreso confirmado',
      );
      final updatedExpense = initialMovements[1].copyWith(
        title: 'Egreso fallido',
      );
      bloc
        ..add(MovementUpdated(updatedIncome))
        ..add(MovementUpdated(updatedExpense));

      await bloc.stream.firstWhere((state) {
        if (state is! MovementsReady || !state.isSyncing) return false;
        return state.summary.movements[0].title == 'Ingreso confirmado' &&
            state.summary.movements[1].title == 'Egreso fallido';
      });

      final confirmedIncome = updatedIncome.copyWith(
        updatedAt: DateTime(2026, 11, 8),
      );
      final afterIncomeUpdate = bloc.stream.firstWhere(
        (state) =>
            state is MovementsReady &&
            state.isSyncing &&
            state.summary.movements[0].updatedAt == DateTime(2026, 11, 8),
      );
      repository.pendingUpdates['income-1']!.complete(
        WalletSummary(movements: [confirmedIncome, initialMovements[1]]),
      );
      await afterIncomeUpdate;

      repository.pendingUpdates['expense-1']!.completeError(
        Exception('write failed'),
      );
      await bloc.stream.firstWhere((state) => state is MovementsFailure);
    },
    expect: () => [
      isA<MovementsReady>().having(
        (state) => state.isSyncing,
        'isSyncing',
        isTrue,
      ),
      isA<MovementsReady>().having(
        (state) => state.isSyncing,
        'isSyncing',
        isTrue,
      ),
      isA<MovementsReady>()
          .having((state) => state.isSyncing, 'isSyncing', isTrue)
          .having(
            (state) => state.summary.movements[0].updatedAt,
            'confirmed updatedAt',
            DateTime(2026, 11, 8),
          ),
      isA<MovementsFailure>()
          .having(
            (state) => state.summary!.movements[0].title,
            'unrelated confirmed title',
            'Ingreso confirmado',
          )
          .having(
            (state) => state.summary!.movements[1].title,
            'rolled back title',
            'Libros',
          )
          .having((state) => state.isSyncing, 'isSyncing', isFalse),
    ],
  );

  blocTest<MovementsBloc, MovementsState>(
    'emite fallo estable cuando falla la carga',
    build: () => MovementsBloc(_FailingWalletRepository()),
    act: (bloc) => bloc.add(const MovementsStarted()),
    expect: () => [
      const MovementsLoading(),
      const MovementsFailure('No se pudo cargar el resumen de la billetera.'),
    ],
  );

  blocTest<MovementsBloc, MovementsState>(
    'emite fallo cuando falla una edición',
    build: () => MovementsBloc(_FailingWalletRepository()),
    seed: () => MovementsReady(WalletSummary(movements: initialMovements)),
    act: (bloc) => bloc.add(
      MovementUpdated(initialMovements.first.copyWith(title: 'Actualizado')),
    ),
    expect: () => [
      isA<MovementsReady>()
          .having((state) => state.isSyncing, 'isSyncing', isTrue)
          .having(
            (state) => state.summary.movements.first.title,
            'optimistic title',
            'Actualizado',
          ),
      isA<MovementsFailure>()
          .having(
            (state) => state.message,
            'message',
            'No se pudo actualizar el movimiento.',
          )
          .having((state) => state.summary, 'summary', isNotNull),
    ],
  );

  blocTest<MovementsBloc, MovementsState>(
    'emite fallo cuando falla un alta',
    build: () => MovementsBloc(_FailingWalletRepository()),
    seed: () => MovementsReady(WalletSummary(movements: initialMovements)),
    act: (bloc) => bloc.add(MovementAdded(initialMovements.first)),
    expect: () => [
      isA<MovementsReady>().having(
        (state) => state.isSaving,
        'isSaving',
        isTrue,
      ),
      isA<MovementsFailure>()
          .having(
            (state) => state.message,
            'message',
            'No se pudo guardar el movimiento.',
          )
          .having((state) => state.summary, 'summary', isNotNull),
    ],
  );

  blocTest<MovementsBloc, MovementsState>(
    'permite mostrar de nuevo el mismo fallo en un segundo intento',
    build: () => MovementsBloc(_FailingWalletRepository()),
    seed: () => MovementsReady(WalletSummary(movements: initialMovements)),
    act: (bloc) async {
      bloc.add(MovementAdded(initialMovements.first));
      await bloc.stream.firstWhere((state) => state is MovementsFailure);
      bloc.add(MovementAdded(initialMovements.first));
      await bloc.stream.firstWhere(
        (state) => state is MovementsReady && state.isSaving,
      );
    },
    expect: () => [
      isA<MovementsReady>().having(
        (state) => state.isSaving,
        'isSaving',
        isTrue,
      ),
      isA<MovementsFailure>()
          .having(
            (state) => state.message,
            'message',
            'No se pudo guardar el movimiento.',
          )
          .having((state) => state.summary, 'summary', isNotNull),
      isA<MovementsReady>().having(
        (state) => state.isSaving,
        'isSaving',
        isTrue,
      ),
      isA<MovementsFailure>()
          .having(
            (state) => state.message,
            'message',
            'No se pudo guardar el movimiento.',
          )
          .having((state) => state.summary, 'summary', isNotNull),
    ],
  );

  blocTest<MovementsBloc, MovementsState>(
    'emite fallo cuando falla una baja',
    build: () => MovementsBloc(_FailingWalletRepository()),
    seed: () => MovementsReady(WalletSummary(movements: initialMovements)),
    act: (bloc) => bloc.add(const MovementRemoved('expense-1')),
    expect: () => [
      isA<MovementsFailure>()
          .having(
            (state) => state.message,
            'message',
            'No se pudo eliminar el movimiento.',
          )
          .having((state) => state.summary, 'summary', isNotNull),
    ],
  );

  blocTest<MovementsBloc, MovementsState>(
    'no emite un estado nuevo al editar un id inexistente',
    build: () => MovementsBloc(
      InMemoryWalletRepository(
        latency: Duration.zero,
        movements: initialMovements,
      ),
    ),
    seed: () => MovementsReady(WalletSummary(movements: initialMovements)),
    act: (bloc) => bloc.add(
      MovementUpdated(
        Movement(
          id: 'unknown',
          title: 'No existe',
          category: 'Prueba',
          amount: 10,
          type: MovementType.income,
          date: DateTime(2026, 11, 4),
        ),
      ),
    ),
    expect: () => <MovementsState>[],
  );

  blocTest<MovementsBloc, MovementsState>(
    'limpia todos los movimientos',
    build: () => MovementsBloc(
      InMemoryWalletRepository(
        latency: Duration.zero,
        movements: initialMovements,
      ),
    ),
    seed: () => MovementsReady(WalletSummary(movements: initialMovements)),
    act: (bloc) => bloc.add(const MovementsCleared()),
    expect: () => [isA<MovementsReady>()],
    verify: (bloc) {
      expect((bloc.state as MovementsReady).summary.movements, isEmpty);
    },
  );
}
