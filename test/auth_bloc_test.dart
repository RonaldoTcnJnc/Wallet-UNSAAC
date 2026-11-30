import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_state.dart';

class FakeAuthRepository implements AuthRepository {
  final controller = StreamController<AuthUser?>();
  AuthUser? signedUser;
  AuthException? signInError;
  AuthException? signOutError;

  @override
  Stream<AuthUser?> authStateChanges() => controller.stream;

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    if (signInError != null) throw signInError!;
    signedUser = AuthUser(uid: 'uid-1', email: email);
    return signedUser!;
  }

  @override
  Future<AuthUser> register({
    required String email,
    required String password,
  }) async {
    signedUser = AuthUser(uid: 'uid-1', email: email);
    return signedUser!;
  }

  @override
  Future<void> signOut() async {
    if (signOutError != null) throw signOutError!;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {}

  @override
  Future<AuthUser> updateDisplayName(String name) async {
    signedUser = signedUser!.copyWith(
      displayName: name.trim().isEmpty ? null : name.trim(),
    );
    return signedUser!;
  }
}

void main() {
  late FakeAuthRepository repository;
  setUp(() => repository = FakeAuthRepository());

  blocTest<AuthBloc, AuthState>(
    'estado inicial',
    build: () => AuthBloc(repository: repository),
    expect: () => <AuthState>[],
  );

  blocTest<AuthBloc, AuthState>(
    'restaura usuario autenticado desde el stream',
    build: () => AuthBloc(repository: repository),
    act: (bloc) {
      bloc.add(const AuthStarted());
      repository.controller.add(
        const AuthUser(uid: 'uid-1', email: 'uno@unsaac.edu.pe'),
      );
    },
    expect: () => [
      const AuthLoading(),
      const AuthAuthenticated(
        AuthUser(uid: 'uid-1', email: 'uno@unsaac.edu.pe'),
      ),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'acceso correcto',
    build: () => AuthBloc(repository: repository),
    act: (bloc) => bloc.add(
      const AuthLoginRequested(email: 'uno@unsaac.edu.pe', password: '123456'),
    ),
    expect: () => [
      const AuthLoading(),
      const AuthAuthenticated(
        AuthUser(uid: 'uid-1', email: 'uno@unsaac.edu.pe'),
      ),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'acceso fallido conserva el mensaje',
    build: () {
      repository.signInError = const AuthException(
        AuthFailureReason.invalidCredentials,
        'Correo o contraseña incorrectos.',
      );
      return AuthBloc(repository: repository);
    },
    act: (bloc) => bloc.add(
      const AuthLoginRequested(email: 'uno@unsaac.edu.pe', password: '123456'),
    ),
    expect: () => [
      const AuthLoading(),
      const AuthUnauthenticated(message: 'Correo o contraseña incorrectos.'),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'cierre fallido conserva la sesión',
    build: () => AuthBloc(repository: repository),
    seed: () => const AuthAuthenticated(
      AuthUser(uid: 'uid-1', email: 'uno@unsaac.edu.pe'),
    ),
    act: (bloc) {
      repository.signOutError = const AuthException(
        AuthFailureReason.unknown,
        'No se pudo cerrar la sesión.',
      );
      bloc.add(const AuthLogoutRequested());
    },
    expect: () => [
      const AuthAuthenticated(
        AuthUser(uid: 'uid-1', email: 'uno@unsaac.edu.pe'),
        message: 'No se pudo cerrar la sesión.',
      ),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'recuperación usa mensaje genérico',
    build: () => AuthBloc(repository: repository),
    act: (bloc) =>
        bloc.add(const AuthPasswordResetRequested('uno@unsaac.edu.pe')),
    expect: () => [
      const AuthUnauthenticated(
        message:
            'Si existe una cuenta, recibirás instrucciones para restablecer tu contraseña.',
      ),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'actualiza nombre sin perder UID',
    build: () => AuthBloc(repository: repository),
    seed: () => const AuthAuthenticated(
      AuthUser(uid: 'uid-1', email: 'uno@unsaac.edu.pe'),
    ),
    act: (bloc) {
      repository.signedUser = const AuthUser(
        uid: 'uid-1',
        email: 'uno@unsaac.edu.pe',
      );
      bloc.add(const AuthUpdateDisplayNameRequested('Ronaldo'));
    },
    expect: () => [
      const AuthAuthenticated(
        AuthUser(
          uid: 'uid-1',
          email: 'uno@unsaac.edu.pe',
          displayName: 'Ronaldo',
        ),
      ),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'expiración distingue sesión vencida',
    build: () => AuthBloc(repository: repository),
    act: (bloc) => bloc.add(const AuthSessionExpired()),
    expect: () => [
      const AuthUnauthenticated(
        expired: true,
        message: 'Tu sesión expiró. Vuelve a iniciar sesión.',
      ),
    ],
  );
}
