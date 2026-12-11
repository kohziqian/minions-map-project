import 'package:flutter_application_1/core/models/app_user.dart';

/// Contract for reading/writing user profiles.
abstract class UserService {
  /// Live profile. Emits null while the profile does not exist yet.
  Stream<AppUser?> watchUser(String uid);

  Future<AppUser?> getUser(String uid);

  Future<void> createProfile(AppUser user);

  /// Live map of student matric number -> phone number ("" if not set).
  Stream<Map<String, String>> watchStudentPhones();

  /// Updates only the fields that are passed.
  Future<void> updateContact({
    required String uid,
    String? secondaryEmail,
    String? phoneNumber,
  });
}
