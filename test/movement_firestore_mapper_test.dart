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
      'createdAt': null,
      'updatedAt': null,
      'createdBy': null,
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
      'createdAt': Timestamp.fromDate(DateTime.utc(2026, 11, 1)),
      'updatedAt': Timestamp.fromDate(DateTime.utc(2026, 11, 3)),
      'createdBy': 'uid-123',
    });

    expect(movement.id, 'tx-001');
    expect(movement.title, 'Sueldo');
    expect(movement.category, 'Trabajo');
    expect(movement.amount, 1200);
    expect(movement.type, MovementType.income);
    expect(movement.date.toUtc(), DateTime.utc(2026, 11, 2));
    expect(movement.deletedAt, isNull);
    expect(movement.createdAt?.toUtc(), DateTime.utc(2026, 11, 1));
    expect(movement.updatedAt?.toUtc(), DateTime.utc(2026, 11, 3));
    expect(movement.createdBy, 'uid-123');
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

  test('serializa y reconstruye los campos de auditoría', () {
    final movement = Movement(
      id: 'tx-audited',
      title: 'Beca',
      category: 'Estudios',
      amount: 500,
      type: MovementType.income,
      date: DateTime.utc(2026, 11, 10),
      createdAt: DateTime.utc(2026, 11, 1, 8),
      updatedAt: DateTime.utc(2026, 11, 3, 10),
      createdBy: 'uid-123',
    );

    final map = MovementFirestoreMapper.toMap(movement);
    final restored = MovementFirestoreMapper.fromMap('tx-audited', map);

    expect(map['createdAt'], Timestamp.fromDate(movement.createdAt!));
    expect(map['updatedAt'], Timestamp.fromDate(movement.updatedAt!));
    expect(map['createdBy'], 'uid-123');
    expect(restored.createdAt?.toUtc(), movement.createdAt);
    expect(restored.updatedAt?.toUtc(), movement.updatedAt);
    expect(restored.createdBy, 'uid-123');
  });

  test('el servidor asigna la auditoría de creación desde el UID recibido', () {
    final movement = Movement(
      id: 'tx-new',
      title: 'Ingreso',
      category: 'Trabajo',
      amount: 100,
      type: MovementType.income,
      date: DateTime.utc(2026, 11, 10),
      createdAt: DateTime.utc(2020),
      updatedAt: DateTime.utc(2020),
      createdBy: 'uid-no-confiable',
    );

    final map = MovementFirestoreMapper.toCreateMap(movement, 'uid-auth');

    expect(map['createdAt'], isA<FieldValue>());
    expect(map['updatedAt'], isA<FieldValue>());
    expect(map['createdBy'], 'uid-auth');
  });

  test('el mapeo de actualización no incluye los campos de creación', () {
    final movement = Movement(
      id: 'tx-existing',
      title: 'Ingreso actualizado',
      category: 'Trabajo',
      amount: 200,
      type: MovementType.income,
      date: DateTime.utc(2026, 11, 10),
      createdAt: DateTime.utc(2026, 11, 1),
      updatedAt: DateTime.utc(2026, 11, 2),
      createdBy: 'uid-original',
    );

    final map = MovementFirestoreMapper.toUpdateMap(movement);

    expect(map['updatedAt'], isA<FieldValue>());
    expect(map.containsKey('createdAt'), isFalse);
    expect(map.containsKey('createdBy'), isFalse);
    expect(map.containsKey('deletedAt'), isFalse);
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
    expect(movement.createdAt, isNull);
    expect(movement.updatedAt, isNull);
    expect(movement.createdBy, isNull);
    expect(MovementFirestoreMapper.isActive(const {}), isTrue);
    expect(MovementFirestoreMapper.isActive({'deletedAt': 'invalid'}), isFalse);
  });
}
