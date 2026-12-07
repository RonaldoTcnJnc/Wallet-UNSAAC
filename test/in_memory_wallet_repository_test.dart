import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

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
      expect(after.movements[1], updated);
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
