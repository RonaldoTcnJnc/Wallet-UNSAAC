import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/bloc/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/bloc/movements_state.dart';

class MovementsBloc extends Bloc<MovementsEvent, MovementsState> {
  MovementsBloc(this._repository) : super(const MovementsInitial()) {
    on<MovementsStarted>(_onStarted);
    on<MovementAdded>(_onMovementAdded);
    on<MovementsFilterChanged>((event, emit) {
      final currentState = state;
      if (currentState is MovementsReady) {
        emit(currentState.copyWith(filter: event.filter));
      }
    });
    on<MovementRemoved>(
      (event, emit) => _execute(
        emit,
        () => _repository.removeMovement(event.movementId),
        'No se pudo eliminar el movimiento.',
      ),
    );
    on<MovementSoftDeleted>(
      (event, emit) => _execute(
        emit,
        () => _repository.softDelete(event.movementId),
        'No se pudo eliminar el movimiento.',
      ),
    );
    on<MovementsCleared>(
      (event, emit) => _execute(
        emit,
        _repository.clearMovements,
        'No se pudo limpiar el historial.',
      ),
    );
    on<MovementUpdated>(
      (event, emit) => _execute(
        emit,
        () => _repository.updateMovement(event.movement),
        'No se pudo actualizar el movimiento.',
      ),
    );
  }

  final WalletRepository _repository;

  Future<void> _onMovementAdded(
    MovementAdded event,
    Emitter<MovementsState> emit,
  ) async {
    final currentState = state;
    if (currentState is MovementsReady) {
      emit(currentState.copyWith(isSaving: true));
    } else if (currentState is MovementsFailure &&
        currentState.summary != null) {
      emit(
        MovementsReady(
          currentState.summary!,
          isSaving: true,
          filter: currentState.filter,
        ),
      );
    }

    await _execute(
      emit,
      () => _repository.addMovement(event.movement),
      'No se pudo guardar el movimiento.',
    );
  }

  Future<void> _onStarted(
    MovementsStarted event,
    Emitter<MovementsState> emit,
  ) async {
    emit(const MovementsLoading());
    await _execute(
      emit,
      _repository.loadSummary,
      'No se pudo cargar el resumen de la billetera.',
    );
  }

  Future<void> _execute(
    Emitter<MovementsState> emit,
    Future<WalletSummary> Function() operation,
    String errorMessage,
  ) async {
    final currentState = state;
    final previousSummary = switch (currentState) {
      MovementsReady(:final summary) => summary,
      MovementsFailure(:final summary) => summary,
      _ => null,
    };
    final previousFilter = switch (currentState) {
      MovementsReady(:final filter) => filter,
      MovementsFailure(:final filter) => filter,
      _ => MovementFilter.all,
    };
    if (currentState is MovementsFailure && previousSummary != null) {
      emit(MovementsReady(previousSummary, filter: previousFilter));
    }

    try {
      final summary = await operation();
      if (!emit.isDone) {
        emit(MovementsReady(summary, filter: previousFilter));
      }
    } on Exception {
      if (!emit.isDone) {
        emit(
          MovementsFailure(
            errorMessage,
            summary: previousSummary,
            filter: previousFilter,
          ),
        );
      }
    }
  }
}
