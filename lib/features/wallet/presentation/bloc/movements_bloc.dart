import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/bloc/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/bloc/movements_state.dart';

class MovementsBloc extends Bloc<MovementsEvent, MovementsState> {
  MovementsBloc(this._repository) : super(const MovementsInitial()) {
    on<MovementsStarted>(_onStarted, transformer: restartable());
    on<MovementAdded>(_onMovementAdded);
    on<MovementsFilterChanged>(_onFilterChanged);
    on<MovementsSearchChanged>(_onSearchChanged);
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
    on<MovementRestored>(_onMovementRestored);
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
  final Map<String, Movement> _optimisticMovements = {};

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
          query: currentState.query,
        ),
      );
    }

    await _execute(
      emit,
      () => _repository.addMovement(event.movement),
      'No se pudo guardar el movimiento.',
    );
  }

  Future<void> _onMovementRestored(
    MovementRestored event,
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
          query: currentState.query,
        ),
      );
    }

    await _execute(
      emit,
      () => _repository.restoreMovement(event.movementId),
      'No se pudo restaurar el movimiento.',
    );
  }

  Future<void> _onStarted(
    MovementsStarted event,
    Emitter<MovementsState> emit,
  ) async {
    final previousFilter = _filterOf(state);
    final previousQuery = _queryOf(state);
    emit(const MovementsLoading());
    await emit.forEach<WalletSummary>(
      _repository.watchSummary(),
      onData: (summary) {
        final currentState = state;
        var currentSummary = summary;
        for (final movement in _optimisticMovements.values) {
          currentSummary = _replaceMovement(
            currentSummary,
            movement.id,
            movement,
          );
        }
        return MovementsReady(
          currentSummary,
          isSaving: currentState is MovementsReady && currentState.isSaving,
          isSyncing: _activeMovementUpdates > 0,
          filter: currentState is MovementsLoading
              ? previousFilter
              : _filterOf(currentState),
          query: currentState is MovementsLoading
              ? previousQuery
              : _queryOf(currentState),
        );
      },
      onError: (Object error, StackTrace stackTrace) {
        final currentState = state;
        final summary = switch (currentState) {
          MovementsReady(:final summary) => summary,
          MovementsFailure(:final summary) => summary,
          _ => null,
        };
        return MovementsFailure(
          'No se pudo cargar el resumen de la billetera.',
          summary: summary,
          filter: currentState is MovementsLoading
              ? previousFilter
              : _filterOf(currentState),
          isSyncing: _activeMovementUpdates > 0,
          query: currentState is MovementsLoading
              ? previousQuery
              : _queryOf(currentState),
        );
      },
    );
  }

  void _onFilterChanged(
    MovementsFilterChanged event,
    Emitter<MovementsState> emit,
  ) {
    final currentState = state;
    switch (currentState) {
      case MovementsReady():
        emit(currentState.copyWith(filter: event.filter));
      case MovementsFailure():
        emit(
          MovementsFailure(
            currentState.message,
            summary: currentState.summary,
            filter: event.filter,
            isSyncing: currentState.isSyncing,
            query: currentState.query,
          ),
        );
      case MovementsInitial() || MovementsLoading():
        break;
    }
  }

  void _onSearchChanged(
    MovementsSearchChanged event,
    Emitter<MovementsState> emit,
  ) {
    final currentState = state;
    switch (currentState) {
      case MovementsReady():
        emit(currentState.copyWith(query: event.query));
      case MovementsFailure():
        emit(
          MovementsFailure(
            currentState.message,
            summary: currentState.summary,
            filter: currentState.filter,
            isSyncing: currentState.isSyncing,
            query: event.query,
          ),
        );
      case MovementsInitial() || MovementsLoading():
        break;
    }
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
    final filter = _filterOf(currentState);
    final query = _queryOf(currentState);
    final isSaving = currentState is MovementsReady && currentState.isSaving;

    _activeMovementUpdates++;
    _optimisticMovements[event.movement.id] = event.movement;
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
        query: query,
      ),
    );

    var updateFinished = false;
    try {
      final persistedSummary = await _repository.updateMovement(event.movement);
      if (emit.isDone) return;

      _activeMovementUpdates--;
      if (_optimisticMovements[event.movement.id] == event.movement) {
        _optimisticMovements.remove(event.movement.id);
      }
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
          filter: _filterOf(latestState),
          query: _queryOf(latestState),
        ),
      );
    } on Exception {
      if (emit.isDone) return;

      _activeMovementUpdates--;
      if (_optimisticMovements[event.movement.id] == event.movement) {
        _optimisticMovements.remove(event.movement.id);
      }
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
          filter: _filterOf(latestState),
          isSyncing: _activeMovementUpdates > 0,
          query: _queryOf(latestState),
        ),
      );
    } finally {
      if (!updateFinished) {
        _activeMovementUpdates--;
        if (_optimisticMovements[event.movement.id] == event.movement) {
          _optimisticMovements.remove(event.movement.id);
        }
      }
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
    String errorMessage, {
    MovementFilter? filter,
    String? query,
  }) async {
    final currentState = state;
    final previousSummary = switch (currentState) {
      MovementsReady(:final summary) => summary,
      MovementsFailure(:final summary) => summary,
      _ => null,
    };
    final previousFilter = filter ?? _filterOf(currentState);
    final previousQuery = query ?? _queryOf(currentState);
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
          query: previousQuery,
        ),
      );
    }

    try {
      final summary = await operation();
      if (!emit.isDone) {
        final latestState = state;
        emit(
          MovementsReady(
            summary,
            isSyncing: _activeMovementUpdates > 0,
            filter: filter ?? _filterOf(latestState),
            query: query ?? _queryOf(latestState),
          ),
        );
      }
    } on Exception {
      _emitFailure(
        emit,
        errorMessage: errorMessage,
        summary: previousSummary,
        filter: filter,
        query: query,
      );
    } on StateError {
      _emitFailure(
        emit,
        errorMessage: errorMessage,
        summary: previousSummary,
        filter: filter,
        query: query,
      );
    }
  }

  void _emitFailure(
    Emitter<MovementsState> emit, {
    required String errorMessage,
    required WalletSummary? summary,
    MovementFilter? filter,
    String? query,
  }) {
    if (emit.isDone) return;
    final latestState = state;
    emit(
      MovementsFailure(
        errorMessage,
        summary: summary,
        filter: filter ?? _filterOf(latestState),
        isSyncing: _activeMovementUpdates > 0,
        query: query ?? _queryOf(latestState),
      ),
    );
  }

  MovementFilter _filterOf(MovementsState state) => switch (state) {
    MovementsReady(:final filter) => filter,
    MovementsFailure(:final filter) => filter,
    _ => MovementFilter.all,
  };

  String _queryOf(MovementsState state) => switch (state) {
    MovementsReady(:final query) => query,
    MovementsFailure(:final query) => query,
    _ => '',
  };
}
