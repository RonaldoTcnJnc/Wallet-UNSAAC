import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as auth;
import 'package:wallet_unsaac/features/wallet/data/mappers/movement_firestore_mapper.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/month_range.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

class FirestoreWalletRepository implements WalletRepository {
  FirestoreWalletRepository({
    auth.FirebaseAuth? authClient,
    FirebaseFirestore? firestore,
  }) : _auth = authClient ?? auth.FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance;

  final auth.FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _transactions(String uid) =>
      _firestore.collection('users').doc(uid).collection('transactions');

  Future<auth.User?> _resolveUser() async {
    final currentUser = _auth.currentUser;
    if (currentUser != null) return currentUser;
    return _auth.authStateChanges().first;
  }

  Future<String> _requireUid() async {
    final user = await _resolveUser();
    if (user == null) {
      throw StateError(
        'Se requiere una sesión autenticada para esta operación.',
      );
    }
    return user.uid;
  }

  WalletSummary _summaryFromDocuments(
    Iterable<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
  ) => WalletSummary(
    movements: List<Movement>.unmodifiable(
      documents
          .where(
            (document) => MovementFirestoreMapper.isActive(document.data()),
          )
          .map(
            (document) =>
                MovementFirestoreMapper.fromMap(document.id, document.data()),
          ),
    ),
  );

  @override
  Future<WalletSummary> loadSummary() async {
    final user = await _resolveUser();
    if (user == null) return const WalletSummary(movements: []);

    final snapshot = await _transactions(
      user.uid,
    ).orderBy('date', descending: true).get();
    return _summaryFromDocuments(snapshot.docs);
  }

  @override
  Stream<WalletSummary> watchSummary() => _watchForUser(
    (uid) => _transactions(uid).orderBy('date', descending: true),
  );

  @override
  Stream<List<Movement>> watchTrash() => _auth
      .authStateChanges()
      .distinct((previous, current) => previous?.uid == current?.uid)
      .asyncExpand((user) {
        if (user == null) {
          return Stream<List<Movement>>.value(const []);
        }
        return _transactions(user.uid)
            .orderBy('date', descending: true)
            .snapshots()
            .map(
              (snapshot) => List<Movement>.unmodifiable(
                snapshot.docs
                    .where(
                      (document) =>
                          !MovementFirestoreMapper.isActive(document.data()),
                    )
                    .map(
                      (document) => MovementFirestoreMapper.fromMap(
                        document.id,
                        document.data(),
                      ),
                    ),
              ),
            );
      });

  @override
  Stream<WalletSummary> watchMonth(DateTime month) {
    final range = MonthRange.forDate(month);
    return _watchForUser(
      (uid) => _transactions(uid)
          .where(
            'date',
            isGreaterThanOrEqualTo: Timestamp.fromDate(range.startInclusive),
          )
          .where('date', isLessThan: Timestamp.fromDate(range.endExclusive))
          .orderBy('date', descending: true),
    );
  }

  Stream<WalletSummary> _watchForUser(
    Query<Map<String, dynamic>> Function(String uid) queryForUser,
  ) => _auth
      .authStateChanges()
      .distinct((previous, current) => previous?.uid == current?.uid)
      .asyncExpand((user) {
        if (user == null) {
          return Stream<WalletSummary>.value(
            const WalletSummary(movements: []),
          );
        }
        return queryForUser(
          user.uid,
        ).snapshots().map((snapshot) => _summaryFromDocuments(snapshot.docs));
      });

  @override
  Future<WalletSummary> addMovement(Movement movement) async {
    final uid = await _requireUid();
    await _transactions(
      uid,
    ).doc(movement.id).set(MovementFirestoreMapper.toCreateMap(movement, uid));
    return loadSummary();
  }

  @override
  Future<WalletSummary> removeMovement(String movementId) async {
    final uid = await _requireUid();
    await _transactions(uid).doc(movementId).delete();
    return loadSummary();
  }

  @override
  Future<WalletSummary> softDelete(String movementId) async {
    final uid = await _requireUid();
    await _transactions(uid).doc(movementId).update({
      'deletedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return loadSummary();
  }

  @override
  Future<WalletSummary> restoreMovement(String movementId) async {
    final uid = await _requireUid();
    await _transactions(uid).doc(movementId).update({
      'deletedAt': null,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return loadSummary();
  }

  @override
  Future<WalletSummary> clearMovements() async {
    final uid = await _requireUid();
    final snapshot = await _transactions(uid).get();
    for (var start = 0; start < snapshot.docs.length; start += 500) {
      final batch = _firestore.batch();
      final end = start + 500 < snapshot.docs.length
          ? start + 500
          : snapshot.docs.length;
      for (final document in snapshot.docs.sublist(start, end)) {
        batch.delete(document.reference);
      }
      await batch.commit();
    }
    return loadSummary();
  }

  @override
  Future<WalletSummary> updateMovement(Movement movement) async {
    final uid = await _requireUid();
    final reference = _transactions(uid).doc(movement.id);
    await _firestore.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(reference);
      if (snapshot.exists) {
        transaction.update(
          reference,
          MovementFirestoreMapper.toUpdateMap(movement),
        );
      } else {
        transaction.set(
          reference,
          MovementFirestoreMapper.toCreateMap(movement, uid),
        );
      }
    });
    return loadSummary();
  }
}
