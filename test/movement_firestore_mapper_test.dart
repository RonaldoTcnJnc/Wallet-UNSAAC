import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/mappers/movement_firestore_mapper.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

void main() {
  test('convierte un movimiento a campos Firestore con Timestamp', () {
    final movement = Movement(
      id: 'tx-001',
      title: 'Sueldo',
      category: 'Trabajo',
      amount: 1200,
      type: MovementType.income,
      date: DateTime.utc(2026, 11, 2),
    );

    final map = MovementFirestoreMapper.toMap(movement);

    expect(map, {
      'title': 'Sueldo',
      'category': 'Trabajo',
      'amount': 1200.0,
      'type': 'income',
      'date': Timestamp.fromDate(DateTime.utc(2026, 11, 2)),
    });
    expect(map.containsKey('id'), isFalse);
  });

  test('reconstruye el movimiento y obtiene el ID del documento', () {
    final movement = MovementFirestoreMapper.fromMap('tx-001', {
      'title': 'Sueldo',
      'category': 'Trabajo',
      'amount': 1200,
      'type': 'income',
      'date': Timestamp.fromDate(DateTime.utc(2026, 11, 2)),
      'id': 'id-interno-ignorado',
    });

    expect(movement.id, 'tx-001');
    expect(movement.title, 'Sueldo');
    expect(movement.category, 'Trabajo');
    expect(movement.amount, 1200);
    expect(movement.type, MovementType.income);
    expect(movement.date.toUtc(), DateTime.utc(2026, 11, 2));
  });

  test('tolera campos faltantes con valores seguros', () {
    final movement = MovementFirestoreMapper.fromMap('legacy-id', const {});

    expect(movement.id, 'legacy-id');
    expect(movement.title, isEmpty);
    expect(movement.category, isEmpty);
    expect(movement.amount, 0);
    expect(movement.type, MovementType.expense);
    expect(movement.date, DateTime.fromMillisecondsSinceEpoch(0, isUtc: true));
  });
}
