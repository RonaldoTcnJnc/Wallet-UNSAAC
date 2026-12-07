import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

abstract final class MovementFirestoreMapper {
  static Movement fromMap(String id, Map<String, dynamic> data) {
    final rawAmount = data['amount'];
    final rawDate = data['date'];
    final rawType = data['type'];

    return Movement(
      id: id,
      title: data['title'] is String ? data['title'] as String : '',
      category: data['category'] is String ? data['category'] as String : '',
      amount: rawAmount is num && rawAmount.isFinite ? rawAmount.toDouble() : 0,
      type: rawType == MovementType.income.name
          ? MovementType.income
          : MovementType.expense,
      date: switch (rawDate) {
        Timestamp value => value.toDate(),
        DateTime value => value,
        _ => DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      },
      deletedAt: switch (data['deletedAt']) {
        Timestamp value => value.toDate(),
        DateTime value => value,
        _ => null,
      },
    );
  }

  static bool isActive(Map<String, dynamic> data) => data['deletedAt'] == null;

  static Map<String, dynamic> toMap(Movement movement) => {
    'title': movement.title,
    'category': movement.category,
    'amount': movement.amount,
    'type': movement.type.name,
    'date': Timestamp.fromDate(movement.date),
    'deletedAt': movement.deletedAt == null
        ? null
        : Timestamp.fromDate(movement.deletedAt!),
  };
}
