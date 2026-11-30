import 'package:firebase_auth/firebase_auth.dart' as fb;

import '../../domain/entities/auth_user.dart';
import '../../domain/repositories/auth_repository.dart';
import 'firebase_auth_error_mapper.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({fb.FirebaseAuth? auth})
    : _auth = auth ?? fb.FirebaseAuth.instance;

  final fb.FirebaseAuth _auth;

  AuthUser _toUser(fb.User user) => AuthUser(
    uid: user.uid,
    email: user.email ?? '',
    displayName: user.displayName,
  );

  AuthException _map(Object error) {
    if (error is fb.FirebaseAuthException) {
      return FirebaseAuthErrorMapper.fromFirebase(error);
    }
    return const AuthException(AuthFailureReason.unknown);
  }

  @override
  Stream<AuthUser?> authStateChanges() => _auth.authStateChanges().map(
    (user) => user == null ? null : _toUser(user),
  );

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      if (credential.user == null) {
        throw const AuthException(AuthFailureReason.unknown);
      }
      return _toUser(credential.user!);
    } on fb.FirebaseAuthException catch (error) {
      throw _map(error);
    }
  }

  @override
  Future<AuthUser> register({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      if (credential.user == null) {
        throw const AuthException(AuthFailureReason.unknown);
      }
      return _toUser(credential.user!);
    } on fb.FirebaseAuthException catch (error) {
      throw _map(error);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } on fb.FirebaseAuthException catch (error) {
      throw _map(error);
    }
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on fb.FirebaseAuthException catch (error) {
      throw _map(error);
    }
  }

  @override
  Future<AuthUser> updateDisplayName(String name) async {
    final user = _auth.currentUser;
    if (user == null) throw const AuthException(AuthFailureReason.userNotFound);
    try {
      final value = name.trim();
      await user.updateDisplayName(value.isEmpty ? null : value);
      await user.reload();
      final refreshed = _auth.currentUser;
      if (refreshed == null) {
        throw const AuthException(AuthFailureReason.unknown);
      }
      return _toUser(refreshed);
    } on fb.FirebaseAuthException catch (error) {
      throw _map(error);
    }
  }
}
