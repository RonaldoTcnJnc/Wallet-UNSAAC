import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';

void main() {
  test('AuthUser conserva el UID al actualizar el nombre visible', () {
    const user = AuthUser(uid: 'uid-1', email: 'uno@unsaac.edu.pe');
    final updated = user.copyWith(displayName: 'Ronaldo');

    expect(updated.uid, 'uid-1');
    expect(updated.email, 'uno@unsaac.edu.pe');
    expect(updated.displayName, 'Ronaldo');
  });

  test('un nombre vacío se representa sin nombre visible', () {
    const user = AuthUser(
      uid: 'uid-1',
      email: 'uno@unsaac.edu.pe',
      displayName: 'Ronaldo',
    );

    final updated = user.copyWith(clearDisplayName: true);

    expect(updated.uid, 'uid-1');
    expect(updated.displayName, isNull);
  });
}
