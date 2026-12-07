import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/presentation/bloc/movements_state.dart';

sealed class MovementsEvent extends Equatable {
  const MovementsEvent();
}

final class MovementsStarted extends MovementsEvent {
  const MovementsStarted();

  @override
  List<Object?> get props => [];
}

final class MovementAdded extends MovementsEvent {
  const MovementAdded(this.movement);

  final Movement movement;

  @override
  List<Object?> get props => [movement];
}

final class MovementRemoved extends MovementsEvent {
  const MovementRemoved(this.movementId);

  final String movementId;

  @override
  List<Object?> get props => [movementId];
}

final class MovementSoftDeleted extends MovementsEvent {
  const MovementSoftDeleted(this.movementId);

  final String movementId;

  @override
  List<Object?> get props => [movementId];
}

final class MovementRestored extends MovementsEvent {
  const MovementRestored(this.movementId);

  final String movementId;

  @override
  List<Object?> get props => [movementId];
}

final class MovementsCleared extends MovementsEvent {
  const MovementsCleared();

  @override
  List<Object?> get props => [];
}

final class MovementUpdated extends MovementsEvent {
  const MovementUpdated(this.movement);

  final Movement movement;

  @override
  List<Object?> get props => [movement];
}

final class MovementsFilterChanged extends MovementsEvent {
  const MovementsFilterChanged(this.filter);

  final MovementFilter filter;

  @override
  List<Object?> get props => [filter];
}

final class MovementsSearchChanged extends MovementsEvent {
  const MovementsSearchChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}
