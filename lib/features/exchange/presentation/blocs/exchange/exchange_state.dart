import 'package:equatable/equatable.dart';

import '../../../domain/entities/exchange_rate.dart';
import '../../../domain/failures/exchange_failure.dart';

sealed class ExchangeState extends Equatable {
  const ExchangeState();

  @override
  List<Object?> get props => const [];
}

final class ExchangeInitial extends ExchangeState {
  const ExchangeInitial();
}

final class ExchangeLoading extends ExchangeState {
  const ExchangeLoading();
}

final class ExchangeReady extends ExchangeState {
  const ExchangeReady(this.rate);

  final ExchangeRate rate;

  @override
  List<Object?> get props => [rate];
}

final class ExchangeFailure extends ExchangeState {
  const ExchangeFailure(this.failure);

  final ExchangeFailureDetails failure;

  @override
  List<Object?> get props => [failure];
}
