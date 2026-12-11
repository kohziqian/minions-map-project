import 'package:flutter_application_1/features/auth/services/auth_service.dart';
import 'package:flutter_application_1/features/auth/services/firebase/auth_error_messages.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:flutter_application_1/core/models/app_user.dart';
import 'package:flutter_application_1/core/errors/service_exception.dart';
import 'package:flutter_application_1/features/profile/services/user_service.dart';

// Firebase Authentication only (login, register, reset, logout)
class FirebaseAuthService implements AuthService {
  final UserService _users;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  FirebaseAuthService(this._users);

  // Emits the signed-in user's uid, or null when signed out
  @override
  Stream<String?> get uidChanges =>
      _auth.authStateChanges().map((user) => user?.uid);

  @override
  String? get currentUid => _auth.currentUser?.uid;

  @override
  String? get currentEmail => _auth.currentUser?.email;

  @override
  Future<void> login(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
    } on FirebaseAuthException catch (e) {
      throw ServiceException(authErrorMessage(e));
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw ServiceException(
        e.code == 'invalid-email'
            ? 'Please enter a valid email address.'
            : 'Unable to send reset email. Please try again.',
      );
    }
  }

  // Creates the Auth account match with the users{uid} profile
  @override
  Future<void> register({
    required String fullName,
    required String idNo,
    required String faculty,
    required String email,
    required String password,
    required String role,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      try {
        await _users.createProfile(
          AppUser(
            uid: cred.user!.uid,
            fullName: fullName,
            matricNo: idNo,
            faculty: faculty,
            email: email,
            role: role,
          ),
        );
      } on ServiceException {
        // Do not leave an account without a profile.
        await cred.user!.delete();
        rethrow;
      }
    } on FirebaseAuthException catch (e) {
      throw ServiceException(authErrorMessage(e));
    }
  }

  @override
  Future<void> logout() => _auth.signOut();
}
