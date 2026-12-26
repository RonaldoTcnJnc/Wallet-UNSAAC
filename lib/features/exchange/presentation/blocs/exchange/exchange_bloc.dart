import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/failures/exchange_failure.dart';
import '../../../domain/repositories/exchange_repository.dart';
import 'exchange_event.dart';
import 'exchange_state.dart';

class ExchangeBloc extends Bloc<ExchangeEvent, ExchangeState> {
  ExchangeBloc(this._repository) : super(const ExchangeInitial()) {
    on<ExchangeRequested>(_onRequested);
    on<ExchangeRetryRequested>(_onRequested);
  }

  final ExchangeRepository _repository;

  Future<void> _onRequested(
    ExchangeEvent event,
    Emitter<ExchangeState> emit,
  ) async {
    emit(const ExchangeLoading());
    try {
      final rate = await _repository.fetchPenToUsd();
      emit(ExchangeReady(rate));
    } on ExchangeException catch (error) {
      emit(
        ExchangeFailure(ExchangeFailureDetails(error.reason, error.message)),
      );
    } catch (_) {
      emit(
        const ExchangeFailure(
          ExchangeFailureDetails(
            ExchangeFailureReason.unknown,
            'No fue posible consultar el tipo de cambio.',
          ),
        ),
      );
    }
  }
}
