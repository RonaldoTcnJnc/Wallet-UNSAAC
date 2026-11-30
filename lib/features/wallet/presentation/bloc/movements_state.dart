import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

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
  const MovementsReady(this.summary, {this.isSaving = false});

  final WalletSummary summary;
  final bool isSaving;

  MovementsReady copyWith({WalletSummary? summary, bool? isSaving}) =>
      MovementsReady(
        summary ?? this.summary,
        isSaving: isSaving ?? this.isSaving,
      );

  @override
  List<Object?> get props => [summary, isSaving];
}

final class MovementsFailure extends MovementsState {
  const MovementsFailure(this.message, {this.summary});

  final String message;
  final WalletSummary? summary;

  @override
  List<Object?> get props => [message, summary];
}
