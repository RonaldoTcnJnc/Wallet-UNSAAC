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
  Future<WalletSummary> clearMovements() async =>
      throw Exception('clear failed');

  @override
  Future<WalletSummary> updateMovement(Movement movement) async =>
      throw Exception('update failed');
}

void main() {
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
    expect: () => [isA<MovementsReady>()],
    verify: (bloc) {
      final updated = (bloc.state as MovementsReady).summary;
      expect(updated.movements, hasLength(2));
      expect(updated.movements[1].id, 'expense-1');
      expect(updated.movements[1].title, 'Textos');
      expect(updated.balance, 350);
    },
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
