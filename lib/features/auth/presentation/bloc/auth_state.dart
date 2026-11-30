import 'package:equatable/equatable.dart';
import '../../domain/entities/auth_user.dart';

sealed class AuthState extends Equatable {
  const AuthState();
  @override
  List<Object?> get props => const [];
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class AuthAuthenticated extends AuthState {
  const AuthAuthenticated(this.user, {this.message});
  final AuthUser user;
  final String? message;
  @override
  List<Object?> get props => [user, message];
}

class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated({this.message, this.expired = false});
  final String? message;
  final bool expired;
  @override
  List<Object?> get props => [message, expired];
}
