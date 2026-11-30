import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

void main() {
  test('copyWith cambia campos editables y conserva la identidad', () {
    final movement = Movement(
      id: 'movement-1',
      title: 'Almuerzo',
      category: 'Alimentación',
      amount: 15,
      type: MovementType.expense,
      date: DateTime(2026, 11, 12),
    );

    final updated = movement.copyWith(title: 'Cena', amount: 20);

    expect(updated.id, 'movement-1');
    expect(updated.title, 'Cena');
    expect(updated.category, movement.category);
    expect(updated.amount, 20);
    expect(updated.type, movement.type);
    expect(updated.date, movement.date);
    expect(updated, isNot(movement));
  });
}
