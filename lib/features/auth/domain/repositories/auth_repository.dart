import '../entities/auth_user.dart';

enum AuthFailureReason {
  invalidEmail,
  userDisabled,
  userNotFound,
  wrongPassword,
  emailAlreadyInUse,
  weakPassword,
  invalidCredentials,
  network,
  operationNotAllowed,
  unknown,
}

class AuthException implements Exception {
  const AuthException(this.reason, [this.message]);

  final AuthFailureReason reason;
  final String? message;
}

abstract class AuthRepository {
  Stream<AuthUser?> authStateChanges();
  Future<AuthUser> signIn({required String email, required String password});
  Future<AuthUser> register({required String email, required String password});
  Future<void> signOut();
  Future<void> sendPasswordResetEmail(String email);
  Future<AuthUser> updateDisplayName(String name);
}
