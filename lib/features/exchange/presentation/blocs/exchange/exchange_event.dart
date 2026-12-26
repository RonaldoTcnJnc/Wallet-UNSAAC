import 'package:equatable/equatable.dart';

sealed class ExchangeEvent extends Equatable {
  const ExchangeEvent();

  @override
  List<Object?> get props => const [];
}

final class ExchangeRequested extends ExchangeEvent {
  const ExchangeRequested();
}

final class ExchangeRetryRequested extends ExchangeEvent {
  const ExchangeRetryRequested();
}
