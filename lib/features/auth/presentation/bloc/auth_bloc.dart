import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/auth_repository.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required this.repository}) : super(const AuthInitial()) {
    on<AuthStarted>(_onStarted);
    on<AuthLoginRequested>(_onLogin);
    on<AuthRegisterRequested>(_onRegister);
    on<AuthLogoutRequested>(_onLogout);
    on<AuthPasswordResetRequested>(_onPasswordReset);
    on<AuthUpdateDisplayNameRequested>(_onUpdateName);
    on<AuthSessionExpired>(_onSessionExpired);
  }

  final AuthRepository repository;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    emit(const AuthLoading());
    await emit.forEach(
      repository.authStateChanges(),
      onData: (user) =>
          user == null ? const AuthUnauthenticated() : AuthAuthenticated(user),
      onError: (error, stackTrace) =>
          const AuthUnauthenticated(message: 'No se pudo recuperar la sesión.'),
    );
  }

  Future<void> _onLogin(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final user = await repository.signIn(
        email: event.email,
        password: event.password,
      );
      emit(AuthAuthenticated(user));
    } on AuthException catch (error) {
      emit(AuthUnauthenticated(message: error.message));
    } catch (_) {
      emit(
        const AuthUnauthenticated(message: 'Correo o contraseña incorrectos.'),
      );
    }
  }

  Future<void> _onRegister(
    AuthRegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final user = await repository.register(
        email: event.email,
        password: event.password,
      );
      emit(AuthAuthenticated(user));
    } on AuthException catch (error) {
      emit(AuthUnauthenticated(message: error.message));
    } catch (_) {
      emit(
        const AuthUnauthenticated(
          message: 'No se pudo crear la cuenta. Intenta nuevamente.',
        ),
      );
    }
  }

  Future<void> _onLogout(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    final current = state;
    try {
      await repository.signOut();
      emit(const AuthUnauthenticated(message: 'Sesión cerrada.'));
    } on AuthException catch (error) {
      if (current is AuthAuthenticated) {
        emit(AuthAuthenticated(current.user, message: error.message));
      } else {
        emit(AuthUnauthenticated(message: error.message));
      }
    } catch (_) {
      if (current is AuthAuthenticated) {
        emit(
          AuthAuthenticated(
            current.user,
            message: 'No se pudo cerrar la sesión.',
          ),
        );
      } else {
        emit(
          const AuthUnauthenticated(message: 'No se pudo cerrar la sesión.'),
        );
      }
    }
  }

  Future<void> _onPasswordReset(
    AuthPasswordResetRequested event,
    Emitter<AuthState> emit,
  ) async {
    try {
      await repository.sendPasswordResetEmail(event.email);
      emit(
        const AuthUnauthenticated(
          message:
              'Si existe una cuenta, recibirás instrucciones para restablecer tu contraseña.',
        ),
      );
    } on AuthException {
      emit(
        const AuthUnauthenticated(
          message:
              'Si existe una cuenta, recibirás instrucciones para restablecer tu contraseña.',
        ),
      );
    }
  }

  Future<void> _onUpdateName(
    AuthUpdateDisplayNameRequested event,
    Emitter<AuthState> emit,
  ) async {
    final current = state;
    try {
      final user = await repository.updateDisplayName(event.name.trim());
      emit(AuthAuthenticated(user));
    } on AuthException catch (error) {
      if (current is AuthAuthenticated) {
        emit(AuthAuthenticated(current.user, message: error.message));
      }
    }
  }

  void _onSessionExpired(AuthSessionExpired event, Emitter<AuthState> emit) {
    emit(
      const AuthUnauthenticated(
        expired: true,
        message: 'Tu sesión expiró. Vuelve a iniciar sesión.',
      ),
    );
  }
}
