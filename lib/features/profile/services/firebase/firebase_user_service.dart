import 'package:flutter_application_1/features/profile/services/user_service.dart';
import 'package:flutter_application_1/core/firebase/firebase_guard.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:flutter_application_1/core/models/app_user.dart';

/// All reads/writes of the `users/{uid}` collection.
class FirebaseUserService implements UserService {
  final CollectionReference<Map<String, dynamic>> _users = FirebaseFirestore
      .instance
      .collection('users');

  AppUser? _toUser(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    return data == null ? null : AppUser.fromMap(doc.id, data);
  }

  /// Live profile. Emits null while the document does not exist
  /// (e.g. right after registration, before it is written).
  @override
  Stream<AppUser?> watchUser(String uid) =>
      _users.doc(uid).snapshots().map(_toUser);

  @override
  Stream<Map<String, String>> watchStudentPhones() => _users
      .where('role', isEqualTo: AppUser.roleStudent)
      .snapshots()
      .map((snap) {
        final out = <String, String>{};
        for (final d in snap.docs) {
          final m = d.data();
          final matric = (m['matricNo'] ?? '').toString().trim().toUpperCase();
          if (matric.isNotEmpty) {
            out[matric] = (m['phoneNumber'] ?? '').toString().trim();
          }
        }
        return out;
      });

  @override
  Future<AppUser?> getUser(String uid) => guardFirebase(() async {
    final doc = await _users.doc(uid).get();
    return _toUser(doc);
  });

  @override
  Future<void> createProfile(AppUser user) => guardFirebase(
    () => _users.doc(user.uid).set({
      'fullName': user.fullName,
      'matricNo': user.matricNo, // Student ID or Staff ID
      'faculty': user.faculty,
      'email': user.email, // primary email = registered email
      'role': user.role,
      'createdAt': FieldValue.serverTimestamp(),
    }),
    prefix: 'Could not save profile',
  );

  /// Updates only the fields that are passed.
  @override
  Future<void> updateContact({
    required String uid,
    String? secondaryEmail,
    String? phoneNumber,
  }) => guardFirebase(
    () => _users.doc(uid).update({
      'secondaryEmail': ?secondaryEmail,
      'phoneNumber': ?phoneNumber,
      'updatedAt': FieldValue.serverTimestamp(),
    }),
    prefix: 'Could not update profile',
  );
}
