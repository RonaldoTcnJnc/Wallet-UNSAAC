import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

Movement _movement(String id, DateTime date) => Movement(
  id: id,
  title: id,
  category: 'Prueba',
  amount: 10,
  type: MovementType.income,
  date: date,
);

void main() {
  test('watchSummary emite el estado actual y los cambios', () async {
    final repository = InMemoryWalletRepository(latency: Duration.zero);
    final updates = StreamIterator(repository.watchSummary());

    expect(await updates.moveNext(), isTrue);
    expect(updates.current.movements, hasLength(7));

    final movement = Movement(
      id: 'tx-new',
      title: 'Nuevo ingreso',
      category: 'Trabajo',
      amount: 25,
      type: MovementType.income,
      date: DateTime(2026, 11, 8),
    );
    await repository.addMovement(movement);

    expect(await updates.moveNext(), isTrue);
    expect(updates.current.movements.last, movement);
    await updates.cancel();
  });

  test('softDelete oculta el movimiento sin perder su identificador', () async {
    final repository = InMemoryWalletRepository(
      latency: Duration.zero,
      movements: [
        _movement('to-delete', DateTime(2026, 11, 1)),
        _movement('keep', DateTime(2026, 11, 2)),
      ],
    );
    final updates = StreamIterator(repository.watchSummary());

    expect(await updates.moveNext(), isTrue);
    expect(updates.current.movements.map((movement) => movement.id), [
      'to-delete',
      'keep',
    ]);

    final summary = await repository.softDelete('to-delete');

    expect(summary.movements.map((movement) => movement.id), ['keep']);
    expect(await updates.moveNext(), isTrue);
    expect(updates.current.movements.map((movement) => movement.id), ['keep']);

    await repository.softDelete('to-delete');
    await updates.cancel();
  });

  test(
    'watchTrash reconstruye la papelera y la restauración conserva datos',
    () async {
      final createdAt = DateTime(2026, 10, 1, 9);
      final repository = InMemoryWalletRepository(
        latency: Duration.zero,
        movements: [
          Movement(
            id: 'to-restore',
            title: 'Movimiento auditado',
            category: 'Prueba',
            amount: 25,
            type: MovementType.income,
            date: DateTime(2026, 11, 1),
            createdAt: createdAt,
            createdBy: 'uid-test',
          ),
          _movement('legacy', DateTime(2026, 11, 2)),
          _movement('unrelated', DateTime(2026, 11, 3)),
        ],
      );
      final activeUpdates = StreamIterator(repository.watchSummary());
      final trashUpdates = StreamIterator(repository.watchTrash());

      expect(await activeUpdates.moveNext(), isTrue);
      expect(await trashUpdates.moveNext(), isTrue);
      expect(trashUpdates.current, isEmpty);
      expect(activeUpdates.current.movements.map((movement) => movement.id), [
        'to-restore',
        'legacy',
        'unrelated',
      ]);

      await repository.softDelete('to-restore');
      expect(await activeUpdates.moveNext(), isTrue);
      expect(activeUpdates.current.movements.map((movement) => movement.id), [
        'legacy',
        'unrelated',
      ]);
      expect(await trashUpdates.moveNext(), isTrue);
      expect(trashUpdates.current.single.id, 'to-restore');
      expect(trashUpdates.current.single.deletedAt, isA<DateTime>());

      final restoredSummary = await repository.restoreMovement('to-restore');
      expect(await activeUpdates.moveNext(), isTrue);
      expect(activeUpdates.current.movements.map((movement) => movement.id), [
        'to-restore',
        'legacy',
        'unrelated',
      ]);
      expect(await trashUpdates.moveNext(), isTrue);
      expect(trashUpdates.current, isEmpty);

      final restored = restoredSummary.movements.first;
      expect(restored.id, 'to-restore');
      expect(restored.title, 'Movimiento auditado');
      expect(restored.amount, 25);
      expect(restored.createdAt, createdAt);
      expect(restored.createdBy, 'uid-test');
      expect(restored.updatedAt, isA<DateTime>());
      expect(restored.deletedAt, isNull);

      await activeUpdates.cancel();
      await trashUpdates.cancel();
    },
  );

  test('restoreMovement reporta un identificador inexistente', () async {
    final repository = InMemoryWalletRepository(latency: Duration.zero);

    await expectLater(
      repository.restoreMovement('missing'),
      throwsA(isA<StateError>()),
    );
  });

  test('watchMonth incluye límites del mes y ordena descendente', () async {
    final repository = InMemoryWalletRepository(
      latency: Duration.zero,
      movements: [
        _movement('october', DateTime(2026, 10, 31, 23, 59, 59)),
        _movement('november-start', DateTime(2026, 11, 1)),
        _movement('november-end', DateTime(2026, 11, 30, 23, 59, 59)),
        _movement('december-start', DateTime(2026, 12, 1)),
      ],
    );
    final updates = StreamIterator(
      repository.watchMonth(DateTime(2026, 11, 15)),
    );

    expect(await updates.moveNext(), isTrue);
    expect(updates.current.movements.map((movement) => movement.id), [
      'november-end',
      'november-start',
    ]);

    await repository.addMovement(
      _movement('november-middle', DateTime(2026, 11, 15)),
    );
    expect(await updates.moveNext(), isTrue);
    expect(updates.current.movements.map((movement) => movement.id), [
      'november-end',
      'november-middle',
      'november-start',
    ]);
    await updates.cancel();
  });

  test('watchMonth cambia de año al cerrar diciembre', () async {
    final repository = InMemoryWalletRepository(
      latency: Duration.zero,
      movements: [
        _movement('november', DateTime.utc(2026, 11, 30, 23, 59, 59)),
        _movement('december-start', DateTime.utc(2026, 12, 1)),
        _movement('december-end', DateTime.utc(2026, 12, 31, 23, 59, 59)),
        _movement('january', DateTime.utc(2027, 1, 1)),
      ],
    );
    final updates = StreamIterator(
      repository.watchMonth(DateTime.utc(2026, 12, 15)),
    );

    expect(await updates.moveNext(), isTrue);
    expect(updates.current.movements.map((movement) => movement.id), [
      'december-end',
      'december-start',
    ]);
    await updates.cancel();
  });

  test(
    'el repositorio en memoria entrega los movimientos de demostración',
    () async {
      final repository = InMemoryWalletRepository(latency: Duration.zero);

      final summary = await repository.loadSummary();

      expect(summary.movements, hasLength(7));
      expect(summary.income, 1770);
      expect(summary.expenses, 495.40);
      expect(summary.balance, closeTo(1274.60, 0.001));
    },
  );

  test(
    'actualiza por id sin cambiar la posición ni duplicar movimientos',
    () async {
      final repository = InMemoryWalletRepository(latency: Duration.zero);
      final before = await repository.loadSummary();
      final original = before.movements[1];
      final updated = original.copyWith(title: 'Beca actualizada', amount: 500);

      final after = await repository.updateMovement(updated);

      expect(after.movements, hasLength(before.movements.length));
      expect(after.movements[1].id, updated.id);
      expect(after.movements[1].title, updated.title);
      expect(after.movements[1].amount, updated.amount);
      expect(after.movements[1].createdAt, original.createdAt);
      expect(after.movements[1].updatedAt, isA<DateTime>());
      expect(
        after.movements.map((movement) => movement.id).toSet(),
        hasLength(before.movements.length),
      );
      expect(after.balance, closeTo(before.balance + 50, 0.001));
    },
  );

  test('ignora la actualización de un identificador inexistente', () async {
    final repository = InMemoryWalletRepository(latency: Duration.zero);
    final before = await repository.loadSummary();
    final unknown = before.movements.first.copyWith();
    final updated = Movement(
      id: 'unknown',
      title: unknown.title,
      category: unknown.category,
      amount: 999,
      type: unknown.type,
      date: unknown.date,
    );

    final after = await repository.updateMovement(updated);

    expect(after, before);
  });
}
