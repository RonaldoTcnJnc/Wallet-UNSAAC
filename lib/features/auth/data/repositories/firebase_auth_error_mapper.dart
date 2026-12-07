import 'package:firebase_auth/firebase_auth.dart';

import '../../domain/repositories/auth_repository.dart';

abstract final class FirebaseAuthErrorMapper {
  static AuthException fromFirebase(FirebaseAuthException error) {
    if (error.code.toLowerCase() == 'configuration-not-found') {
      return const AuthException(
        AuthFailureReason.operationNotAllowed,
        'Firebase Authentication no está configurado. Habilita Email/Password en Firebase Console.',
      );
    }

    final normalized = error.code
        .toLowerCase()
        .replaceAll('auth/', '')
        .replaceAll('error_', '')
        .replaceAll('-', '');
    final reason = switch (normalized) {
      'invalidemail' || 'invalidemailaddress' => AuthFailureReason.invalidEmail,
      'userdisabled' => AuthFailureReason.userDisabled,
      'usernotfound' => AuthFailureReason.userNotFound,
      'wrongpassword' ||
      'invalidcredential' ||
      'invalidcredentials' => AuthFailureReason.invalidCredentials,
      'emailalreadyinuse' || 'accountexistswithdifferentcredential' =>
        AuthFailureReason.emailAlreadyInUse,
      'weakpassword' => AuthFailureReason.weakPassword,
      'networkrequestfailed' || 'networkfailed' => AuthFailureReason.network,
      'operationnotallowed' => AuthFailureReason.operationNotAllowed,
      _ => AuthFailureReason.unknown,
    };
    return AuthException(reason, messageFor(reason));
  }

  static String messageFor(AuthFailureReason reason) => switch (reason) {
    AuthFailureReason.invalidEmail => 'El correo electrónico no es válido.',
    AuthFailureReason.userDisabled => 'Esta cuenta fue deshabilitada.',
    AuthFailureReason.userNotFound => 'Correo o contraseña incorrectos.',
    AuthFailureReason.wrongPassword => 'Correo o contraseña incorrectos.',
    AuthFailureReason.invalidCredentials => 'Correo o contraseña incorrectos.',
    AuthFailureReason.emailAlreadyInUse =>
      'Ya existe una cuenta con este correo.',
    AuthFailureReason.weakPassword =>
      'La contraseña debe tener al menos 6 caracteres.',
    AuthFailureReason.network =>
      'No hay conexión. Revisa tu red e intenta nuevamente.',
    AuthFailureReason.operationNotAllowed =>
      'Este inicio de sesión no está disponible.',
    AuthFailureReason.unknown =>
      'No se pudo completar la operación. Intenta nuevamente.',
  };
}
