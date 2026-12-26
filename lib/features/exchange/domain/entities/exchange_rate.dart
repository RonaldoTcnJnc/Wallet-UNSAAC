import 'package:equatable/equatable.dart';

class ExchangeRate extends Equatable {
  const ExchangeRate({
    required this.base,
    required this.target,
    required this.rate,
    required this.updatedAt,
  });

  final String base;
  final String target;
  final double rate;
  final DateTime updatedAt;

  @override
  List<Object?> get props => [base, target, rate, updatedAt];
}
