import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_state.dart';

class _ResetFakeRepository implements AuthRepository {
  AuthException? resetError;

  @override
  Stream<AuthUser?> authStateChanges() => const Stream.empty();
  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async => AuthUser(uid: 'u', email: email);
  @override
  Future<AuthUser> register({
    required String email,
    required String password,
  }) async => AuthUser(uid: 'u', email: email);
  @override
  Future<void> signOut() async {}
  @override
  Future<void> sendPasswordResetEmail(String email) async {
    if (resetError != null) throw resetError!;
  }

  @override
  Future<AuthUser> updateDisplayName(String name) async =>
      const AuthUser(uid: 'u', email: 'u@unsaac.edu.pe');
}

void main() {
  test('solicitud de recuperación conserva el mensaje genérico', () async {
    final bloc = AuthBloc(repository: _ResetFakeRepository());
    final states = <AuthState>[];
    final subscription = bloc.stream.listen(states.add);

    bloc.add(const AuthPasswordResetRequested('persona@unsaac.edu.pe'));
    await pumpEventQueue();

    expect(states, contains(isA<AuthUnauthenticated>()));
    expect(
      states.whereType<AuthUnauthenticated>().last.message,
      'Si existe una cuenta, recibirás instrucciones para restablecer tu contraseña.',
    );

    await subscription.cancel();
    await bloc.close();
  });

  test('error de recuperación no revela si la cuenta existe', () async {
    final repository = _ResetFakeRepository()
      ..resetError = const AuthException(AuthFailureReason.unknown);
    final bloc = AuthBloc(repository: repository);
    final states = <AuthState>[];
    final subscription = bloc.stream.listen(states.add);

    bloc.add(const AuthPasswordResetRequested('persona@unsaac.edu.pe'));
    await pumpEventQueue();

    expect(
      states.whereType<AuthUnauthenticated>().last.message,
      'Si existe una cuenta, recibirás instrucciones para restablecer tu contraseña.',
    );

    await subscription.cancel();
    await bloc.close();
  });
}
