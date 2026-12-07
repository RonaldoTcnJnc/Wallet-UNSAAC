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
      'deletedAt': null,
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
    expect(movement.deletedAt, isNull);
  });

  test('convierte deletedAt entre DateTime y Timestamp', () {
    final deletedAt = DateTime.utc(2026, 11, 12, 10);
    final movement = Movement(
      id: 'tx-deleted',
      title: 'Almuerzo',
      category: 'Comida',
      amount: 15,
      type: MovementType.expense,
      date: DateTime.utc(2026, 11, 11),
      deletedAt: deletedAt,
    );

    final map = MovementFirestoreMapper.toMap(movement);
    final restored = MovementFirestoreMapper.fromMap('tx-deleted', map);

    expect(map['deletedAt'], Timestamp.fromDate(deletedAt));
    expect(MovementFirestoreMapper.isActive(map), isFalse);
    expect(restored.id, 'tx-deleted');
    expect(restored.deletedAt?.toUtc(), deletedAt);
  });

  test('tolera campos faltantes con valores seguros', () {
    final movement = MovementFirestoreMapper.fromMap('legacy-id', const {});

    expect(movement.id, 'legacy-id');
    expect(movement.title, isEmpty);
    expect(movement.category, isEmpty);
    expect(movement.amount, 0);
    expect(movement.type, MovementType.expense);
    expect(movement.date, DateTime.fromMillisecondsSinceEpoch(0, isUtc: true));
    expect(movement.deletedAt, isNull);
    expect(MovementFirestoreMapper.isActive(const {}), isTrue);
    expect(MovementFirestoreMapper.isActive({'deletedAt': 'invalid'}), isFalse);
  });
}
