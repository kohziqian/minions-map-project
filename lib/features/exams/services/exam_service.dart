import 'package:flutter_application_1/features/exams/models/exam_session.dart';

/// Contract for exam session data.
abstract class ExamService {
  Stream<List<ExamSession>> watchSessions();

  /// null when the session does not exist.
  Future<ExamSession?> getSession(String sessionId);

  /// Number of users registered with role Student.
  Stream<int> watchStudentCount();
}
