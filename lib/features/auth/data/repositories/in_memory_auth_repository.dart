import 'dart:async';

import '../../domain/entities/auth_user.dart';
import '../../domain/repositories/auth_repository.dart';

class InMemoryAuthRepository implements AuthRepository {
  InMemoryAuthRepository({AuthUser? initialUser}) : _user = initialUser;

  AuthUser? _user;
  final _controller = StreamController<AuthUser?>.broadcast();

  void _emit() {
    if (!_controller.isClosed) _controller.add(_user);
  }

  @override
  Stream<AuthUser?> authStateChanges() async* {
    yield _user;
    yield* _controller.stream;
  }

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    if (!email.contains('@') || password.length < 6) {
      throw const AuthException(
        AuthFailureReason.invalidCredentials,
        'Correo o contraseña incorrectos.',
      );
    }
    _user = AuthUser(uid: 'demo-user', email: email);
    _emit();
    return _user!;
  }

  @override
  Future<AuthUser> register({
    required String email,
    required String password,
  }) async {
    if (!email.contains('@')) {
      throw const AuthException(
        AuthFailureReason.invalidEmail,
        'El correo electrónico no es válido.',
      );
    }
    if (password.length < 6) {
      throw const AuthException(
        AuthFailureReason.weakPassword,
        'La contraseña debe tener al menos 6 caracteres.',
      );
    }
    _user = AuthUser(uid: 'demo-user', email: email);
    _emit();
    return _user!;
  }

  @override
  Future<void> signOut() async {
    _user = null;
    _emit();
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {}

  @override
  Future<AuthUser> updateDisplayName(String name) async {
    if (_user == null) {
      throw const AuthException(AuthFailureReason.userNotFound);
    }
    _user = _user!.copyWith(
      displayName: name.trim().isEmpty ? null : name.trim(),
    );
    _emit();
    return _user!;
  }

  void dispose() => _controller.close();
}
