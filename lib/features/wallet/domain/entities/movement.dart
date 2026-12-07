import 'package:equatable/equatable.dart';

/// Tipo de movimiento financiero.
enum MovementType { income, expense }

/// Movimiento individual de la billetera.
///
/// `amount` siempre es positivo; el signo se deriva del [type]. Esta decisión
/// evita inconsistencias al sumar y simplifica el cálculo del saldo.
class Movement extends Equatable {
  const Movement({
    required this.id,
    required this.title,
    required this.category,
    required this.amount,
    required this.type,
    required this.date,
    this.deletedAt,
  });

  final String id;
  final String title;
  final String category;
  final double amount;
  final MovementType type;
  final DateTime date;
  final DateTime? deletedAt;

  bool get isIncome => type == MovementType.income;

  double get signedAmount => isIncome ? amount : -amount;

  Movement copyWith({
    String? title,
    String? category,
    double? amount,
    MovementType? type,
    DateTime? date,
    DateTime? deletedAt,
  }) => Movement(
    id: id,
    title: title ?? this.title,
    category: category ?? this.category,
    amount: amount ?? this.amount,
    type: type ?? this.type,
    date: date ?? this.date,
    deletedAt: deletedAt ?? this.deletedAt,
  );

  @override
  List<Object?> get props => [
    id,
    title,
    category,
    amount,
    type,
    date,
    deletedAt,
  ];
}
