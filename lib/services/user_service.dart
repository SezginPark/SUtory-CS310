import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';

/// Reads and writes user profiles. The app uses [FirestoreUserService];
/// tests use a fake that keeps the users in memory.
abstract class UserService {
  /// Creates or updates `users/{user.id}`.
  Future<void> saveUser(AppUser user);

  /// The profile for [uid], or null if it was never created.
  Future<AppUser?> getUser(String uid);
}

/// [UserService] backed by the `users` collection in Cloud Firestore.
/// Each document id is the user's Firebase Auth id.
class FirestoreUserService implements UserService {
  FirestoreUserService({FirebaseFirestore? firestore})
    : _firestoreOverride = firestore;

  final FirebaseFirestore? _firestoreOverride;

  CollectionReference<Map<String, dynamic>> get _users =>
      (_firestoreOverride ?? FirebaseFirestore.instance).collection('users');

  @override
  Future<void> saveUser(AppUser user) {
    return _users.doc(user.id).set(user.toMap(), SetOptions(merge: true));
  }

  @override
  Future<AppUser?> getUser(String uid) async {
    final DocumentSnapshot<Map<String, dynamic>> snapshot = await _users
        .doc(uid)
        .get();
    final Map<String, dynamic>? data = snapshot.data();
    if (!snapshot.exists || data == null) return null;

    // Firestore returns dates as Timestamps; the model expects DateTime.
    final Map<String, dynamic> map = Map<String, dynamic>.of(data);
    final Object? joinedAt = map['joinedAt'];
    if (joinedAt is Timestamp) map['joinedAt'] = joinedAt.toDate();
    return AppUser.fromMap(uid, map);
  }
}
