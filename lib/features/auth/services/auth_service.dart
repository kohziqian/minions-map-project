/// Contract for authentication. ViewModels depend on this, never on Firebase.
abstract class AuthService {
  /// Emits the signed-in user's uid, or null when signed out.
  Stream<String?> get uidChanges;

  String? get currentUid;

  String? get currentEmail;

  Future<void> login(String email, String password);

  Future<void> sendPasswordReset(String email);

  /// Creates the account AND the user profile.
  Future<void> register({
    required String fullName,
    required String idNo,
    required String faculty,
    required String email,
    required String password,
    required String role,
  });

  Future<void> logout();
}
