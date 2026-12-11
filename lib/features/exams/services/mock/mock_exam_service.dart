import 'package:flutter_application_1/features/exams/models/exam_session.dart';
import 'package:flutter_application_1/features/exams/services/exam_service.dart';

/// In-memory ExamService for tests / UI previews.
class MockExamService implements ExamService {
  final List<ExamSession> _sessions;

  MockExamService([List<ExamSession>? seed]) : _sessions = seed ?? [];

  @override
  Stream<List<ExamSession>> watchSessions() =>
      Stream.value(List.unmodifiable(_sessions));

  @override
  Future<ExamSession?> getSession(String sessionId) async {
    for (final s in _sessions) {
      if (s.sessionId == sessionId) return s;
    }
    return null;
  }

  @override
  Stream<int> watchStudentCount() => Stream.value(0);
}
