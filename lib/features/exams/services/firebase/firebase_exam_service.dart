import 'package:flutter_application_1/features/exams/services/exam_service.dart';
import 'package:flutter_application_1/core/firebase/firebase_guard.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:flutter_application_1/features/exams/models/exam_session.dart';

// Reads exam sessions examSessions{sessionId}
class FirebaseExamService implements ExamService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  List<String> _stringList(dynamic v) =>
      v is List ? v.map((e) => e.toString()).toList() : const <String>[];

  Map<String, List<String>> _rowsMap(dynamic v) => v is Map
      ? {for (final e in v.entries) e.key.toString(): _stringList(e.value)}
      : const <String, List<String>>{};

  ExamSession _toSession(DocumentSnapshot<Map<String, dynamic>> doc) {
    final s = doc.data() ?? {};
    final dateValue = s['date'];

    return ExamSession(
      sessionId: doc.id,
      courseCode: (s['courseCode'] ?? '').toString(),
      courseName: (s['courseName'] ?? '').toString(),
      venue: (s['venue'] ?? '').toString(),
      date: dateValue is Timestamp ? dateValue.toDate() : null,
      startTime: (s['startTime'] ?? '').toString(),
      endTime: (s['endTime'] ?? '').toString(),
      registeredStudents: (s['registeredStudents'] as num?)?.toInt(),
      invigilatorIds: _stringList(s['invigilatorIds']),
      invigilatorRows: _rowsMap(s['invigilatorRows']),
    );
  }

  @override
  Stream<List<ExamSession>> watchSessions() => _db
      .collection('examSessions')
      .snapshots()
      .map((snap) => snap.docs.map(_toSession).toList());

  // null when the session does not exists
  @override
  Future<ExamSession?> getSession(String sessionId) => guardFirebase(() async {
    final doc = await _db.collection('examSessions').doc(sessionId).get();
    return doc.exists ? _toSession(doc) : null;
  });
}
