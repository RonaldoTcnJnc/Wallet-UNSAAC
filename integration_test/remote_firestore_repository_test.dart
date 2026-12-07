import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/firestore_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/firebase_options.dart';

const _runRemoteTest = bool.fromEnvironment('FIREBASE_REMOTE_TEST');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'FirestoreWalletRepository realiza CRUD y papelera en Firebase',
    (tester) async {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      final auth = FirebaseAuth.instance;
      await auth.signOut();

      final random = Random.secure();
      final suffix = List.generate(
        12,
        (_) => random.nextInt(16).toRadixString(16),
      ).join();
      const alphabet =
          'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
      final password = List.generate(
        32,
        (_) => alphabet[random.nextInt(alphabet.length)],
      ).join();
      final email = 'd3-remote-$suffix@example.com';
      final movementId = 'd3-remote-$suffix';

      User? user;
      FirestoreWalletRepository? repository;
      try {
        final credential = await auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
        user = credential.user!;
        repository = FirestoreWalletRepository(
          authClient: auth,
          firestore: FirebaseFirestore.instance,
        );

        final movement = Movement(
          id: movementId,
          title: 'Remote integration test',
          category: 'Verification',
          amount: 19.95,
          type: MovementType.expense,
          date: DateTime.now(),
        );

        final created = await repository.addMovement(movement);
        expect(created.movements.single.id, movementId);
        debugPrint('PASS Flutter repository create/read');

        final updated = await repository.updateMovement(
          movement.copyWith(title: 'Remote integration test updated'),
        );
        expect(
          updated.movements.single.title,
          'Remote integration test updated',
        );
        debugPrint('PASS Flutter repository update');

        final activeAfterDelete = await repository.softDelete(movementId);
        expect(activeAfterDelete.movements, isEmpty);
        final trash = await repository.watchTrash().first;
        expect(trash.single.id, movementId);
        debugPrint('PASS Flutter repository soft delete/trash');

        final restored = await repository.restoreMovement(movementId);
        expect(restored.movements.single.id, movementId);
        debugPrint('PASS Flutter repository restore');

        final deleted = await repository.removeMovement(movementId);
        expect(deleted.movements, isEmpty);
        debugPrint('PASS Flutter repository hard delete');
      } finally {
        final activeUser = auth.currentUser;
        if (user != null && activeUser?.uid == user.uid) {
          await repository?.removeMovement(movementId);
          await user.delete();
          debugPrint('CLEANUP temporary Firebase Auth user and movement');
        }
      }
    },
    skip: !_runRemoteTest,
  );
}
