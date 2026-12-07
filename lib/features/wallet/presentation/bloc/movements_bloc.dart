import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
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
    on<MovementUpdated>(_onMovementUpdated);
  }

  final WalletRepository _repository;
  int _activeMovementUpdates = 0;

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
          isSyncing: currentState.isSyncing,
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

  Future<void> _onMovementUpdated(
    MovementUpdated event,
    Emitter<MovementsState> emit,
  ) async {
    final currentState = state;
    final previousSummary = switch (currentState) {
      MovementsReady(:final summary) => summary,
      MovementsFailure(:final summary) => summary,
      _ => null,
    };
    if (previousSummary == null) return;

    final previousIndex = previousSummary.movements.indexWhere(
      (movement) => movement.id == event.movement.id,
    );
    if (previousIndex < 0) return;

    final previousMovement = previousSummary.movements[previousIndex];
    final filter = switch (currentState) {
      MovementsReady(:final filter) => filter,
      MovementsFailure(:final filter) => filter,
      _ => MovementFilter.all,
    };
    final isSaving = currentState is MovementsReady && currentState.isSaving;

    _activeMovementUpdates++;
    final optimisticSummary = _replaceMovement(
      previousSummary,
      event.movement.id,
      event.movement,
    );
    emit(
      MovementsReady(
        optimisticSummary,
        isSaving: isSaving,
        isSyncing: true,
        filter: filter,
      ),
    );

    var updateFinished = false;
    try {
      final persistedSummary = await _repository.updateMovement(event.movement);
      if (emit.isDone) return;

      _activeMovementUpdates--;
      updateFinished = true;
      final latestState = state;
      final latestSummary =
          switch (latestState) {
            MovementsReady(:final summary) => summary,
            MovementsFailure(:final summary) => summary,
            _ => optimisticSummary,
          } ??
          optimisticSummary;
      final latestMovement = _movementById(latestSummary, event.movement.id);
      final persistedMovement = _movementById(
        persistedSummary,
        event.movement.id,
      );
      final reconciledSummary = latestMovement == event.movement
          ? _replaceMovement(
              latestSummary,
              event.movement.id,
              persistedMovement,
            )
          : latestSummary;
      emit(
        MovementsReady(
          reconciledSummary,
          isSaving: latestState is MovementsReady && latestState.isSaving,
          isSyncing: _activeMovementUpdates > 0,
          filter: switch (latestState) {
            MovementsReady(:final filter) => filter,
            MovementsFailure(:final filter) => filter,
            _ => filter,
          },
        ),
      );
    } on Exception {
      if (emit.isDone) return;

      _activeMovementUpdates--;
      updateFinished = true;
      final latestState = state;
      final latestSummary =
          switch (latestState) {
            MovementsReady(:final summary) => summary,
            MovementsFailure(:final summary) => summary,
            _ => optimisticSummary,
          } ??
          optimisticSummary;
      final latestMovement = _movementById(latestSummary, event.movement.id);
      final rolledBackSummary = latestMovement == event.movement
          ? _replaceMovement(latestSummary, event.movement.id, previousMovement)
          : latestSummary;
      emit(
        MovementsFailure(
          'No se pudo actualizar el movimiento.',
          summary: rolledBackSummary,
          filter: switch (latestState) {
            MovementsReady(:final filter) => filter,
            MovementsFailure(:final filter) => filter,
            _ => filter,
          },
          isSyncing: _activeMovementUpdates > 0,
        ),
      );
    } finally {
      if (!updateFinished) _activeMovementUpdates--;
    }
  }

  Movement? _movementById(WalletSummary summary, String movementId) {
    for (final movement in summary.movements) {
      if (movement.id == movementId) return movement;
    }
    return null;
  }

  WalletSummary _replaceMovement(
    WalletSummary summary,
    String movementId,
    Movement? replacement,
  ) {
    final movements = [...summary.movements];
    final index = movements.indexWhere((movement) => movement.id == movementId);
    if (index < 0) return summary;
    if (replacement == null) {
      movements.removeAt(index);
    } else {
      movements[index] = replacement;
    }
    return WalletSummary(movements: List.unmodifiable(movements));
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
    final previousIsSyncing = switch (currentState) {
      MovementsReady(:final isSyncing) => isSyncing,
      MovementsFailure(:final isSyncing) => isSyncing,
      _ => false,
    };
    if (currentState is MovementsFailure && previousSummary != null) {
      emit(
        MovementsReady(
          previousSummary,
          isSyncing: previousIsSyncing,
          filter: previousFilter,
        ),
      );
    }

    try {
      final summary = await operation();
      if (!emit.isDone) {
        emit(
          MovementsReady(
            summary,
            isSyncing: _activeMovementUpdates > 0,
            filter: previousFilter,
          ),
        );
      }
    } on Exception {
      if (!emit.isDone) {
        emit(
          MovementsFailure(
            errorMessage,
            summary: previousSummary,
            filter: previousFilter,
            isSyncing: _activeMovementUpdates > 0,
          ),
        );
      }
    }
  }
}
