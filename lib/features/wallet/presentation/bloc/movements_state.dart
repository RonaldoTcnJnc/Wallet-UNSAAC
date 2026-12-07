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
    this.query = '',
  });

  final WalletSummary summary;
  final bool isSaving;
  final bool isSyncing;
  final MovementFilter filter;
  final String query;

  List<Movement> get visibleMovements =>
      _filterMovements(summary.movements, filter, query);

  MovementsReady copyWith({
    WalletSummary? summary,
    bool? isSaving,
    bool? isSyncing,
    MovementFilter? filter,
    String? query,
  }) => MovementsReady(
    summary ?? this.summary,
    isSaving: isSaving ?? this.isSaving,
    isSyncing: isSyncing ?? this.isSyncing,
    filter: filter ?? this.filter,
    query: query ?? this.query,
  );

  @override
  List<Object?> get props => [summary, isSaving, isSyncing, filter, query];
}

final class MovementsFailure extends MovementsState {
  const MovementsFailure(
    this.message, {
    this.summary,
    this.filter = MovementFilter.all,
    this.isSyncing = false,
    this.query = '',
  });

  final String message;
  final WalletSummary? summary;
  final MovementFilter filter;
  final bool isSyncing;
  final String query;

  List<Movement> get visibleMovements => summary == null
      ? const []
      : _filterMovements(summary!.movements, filter, query);

  @override
  List<Object?> get props => [message, summary, filter, isSyncing, query];
}

List<Movement> _filterMovements(
  List<Movement> movements,
  MovementFilter filter,
  String query,
) {
  final typeFiltered = switch (filter) {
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
  final normalizedQuery = query.trim().toLowerCase();
  if (normalizedQuery.isEmpty) return typeFiltered;

  return typeFiltered
      .where(
        (movement) =>
            movement.title.toLowerCase().contains(normalizedQuery) ||
            movement.category.toLowerCase().contains(normalizedQuery),
      )
      .toList();
}
