import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

enum MovementFilter { all, income, expense }

sealed class MovementsState extends Equatable {
  const MovementsState();
}

final class MovementsInitial extends MovementsState {
  const MovementsInitial();

  @override
  List<Object?> get props => [];
}

final class MovementsLoading extends MovementsState {
  const MovementsLoading();

  @override
  List<Object?> get props => [];
}

final class MovementsReady extends MovementsState {
  const MovementsReady(
    this.summary, {
    this.isSaving = false,
    this.isSyncing = false,
    this.filter = MovementFilter.all,
  });

  final WalletSummary summary;
  final bool isSaving;
  final bool isSyncing;
  final MovementFilter filter;

  List<Movement> get visibleMovements =>
      _filterMovements(summary.movements, filter);

  MovementsReady copyWith({
    WalletSummary? summary,
    bool? isSaving,
    bool? isSyncing,
    MovementFilter? filter,
  }) => MovementsReady(
    summary ?? this.summary,
    isSaving: isSaving ?? this.isSaving,
    isSyncing: isSyncing ?? this.isSyncing,
    filter: filter ?? this.filter,
  );

  @override
  List<Object?> get props => [summary, isSaving, isSyncing, filter];
}

final class MovementsFailure extends MovementsState {
  const MovementsFailure(
    this.message, {
    this.summary,
    this.filter = MovementFilter.all,
    this.isSyncing = false,
  });

  final String message;
  final WalletSummary? summary;
  final MovementFilter filter;
  final bool isSyncing;

  List<Movement> get visibleMovements =>
      summary == null ? const [] : _filterMovements(summary!.movements, filter);

  @override
  List<Object?> get props => [message, summary, filter, isSyncing];
}

List<Movement> _filterMovements(
  List<Movement> movements,
  MovementFilter filter,
) => switch (filter) {
  MovementFilter.all => movements,
  MovementFilter.income =>
    movements
        .where((movement) => movement.type == MovementType.income)
        .toList(),
  MovementFilter.expense =>
    movements
        .where((movement) => movement.type == MovementType.expense)
        .toList(),
};
