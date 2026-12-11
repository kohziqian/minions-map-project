import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:flutter_application_1/core/firebase/firebase_guard.dart';
import 'package:flutter_application_1/core/firebase/firestore_paths.dart';
import 'package:flutter_application_1/features/attendance/models/attendance_record.dart';
import 'package:flutter_application_1/features/attendance/models/record_result.dart';
import 'package:flutter_application_1/features/attendance/services/attendance_service.dart';

// attendance/{sessionId}_{studentId} and examSubmissions/{sessionId}_{studentId}
// The student id is part of the document id, so a duplicate is impossible.
class FirebaseAttendanceService implements AttendanceService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  DateTime? _toDate(dynamic v) => v is Timestamp ? v.toDate() : null;

  // Transaction: read + create atomically, so two devices cannot both create.
  Future<RecordResult> _createOnce(
    String collection,
    String id,
    Map<String, dynamic> data,
    String timeField,
  ) => guardFirebase(() {
    final ref = _db.collection(collection).doc(id);
    return _db.runTransaction<RecordResult>((tx) async {
      final snap = await tx.get(ref);
      if (snap.exists) {
        return RecordResult(
          created: false,
          time: _toDate(snap.data()?[timeField]),
        );
      }
      tx.set(ref, data);
      return const RecordResult(created: true);
    });
  });

  Future<RecordResult?> _find(String collection, String id, String timeField) =>
      guardFirebase(() async {
        final doc = await _db.collection(collection).doc(id).get();
        if (!doc.exists) return null;
        return RecordResult(
          created: false,
          time: _toDate(doc.data()?[timeField]),
        );
      });

  @override
  Future<RecordResult> recordAttendance({
    required String sessionId,
    required String studentId,
    required String studentName,
    required String method,
    String? recordedBy,
  }) => _createOnce(
    FsPaths.attendance,
    FsPaths.recordId(sessionId, studentId),
    {
      'sessionId': sessionId,
      'studentId': studentId,
      'studentName': studentName,
      'status': 'Present',
      'method': method,
      'recordedBy': recordedBy,
      'checkInTime': FieldValue.serverTimestamp(),
    },
    'checkInTime',
  );

  @override
  Future<RecordResult> recordSubmission({
    required String sessionId,
    required String studentId,
    required String studentName,
    required String method,
    String? recordedBy,
  }) => _createOnce(
    FsPaths.submissions,
    FsPaths.recordId(sessionId, studentId),
    {
      'sessionId': sessionId,
      'studentId': studentId,
      'studentName': studentName,
      'status': 'Submitted',
      'method': method,
      'invigilatorId': recordedBy,
      'submissionTime': FieldValue.serverTimestamp(),
    },
    'submissionTime',
  );

  @override
  Future<RecordResult?> findAttendance(String sessionId, String studentId) =>
      _find(
        FsPaths.attendance,
        FsPaths.recordId(sessionId, studentId),
        'checkInTime',
      );

  @override
  Future<RecordResult?> findSubmission(String sessionId, String studentId) =>
      _find(
        FsPaths.submissions,
        FsPaths.recordId(sessionId, studentId),
        'submissionTime',
      );

  // ---- live streams ----

  AttendanceRecord _toAttendance(Map<String, dynamic> m) => AttendanceRecord(
    sessionId: (m['sessionId'] ?? '').toString(),
    studentId: (m['studentId'] ?? '').toString(),
    studentName: (m['studentName'] ?? '').toString(),
    method: (m['method'] ?? '').toString(),
    checkInTime: _toDate(m['checkInTime']),
  );

  SubmissionRecord _toSubmission(Map<String, dynamic> m) => SubmissionRecord(
    sessionId: (m['sessionId'] ?? '').toString(),
    studentId: (m['studentId'] ?? '').toString(),
    status: (m['status'] ?? 'Submitted').toString(),
    submissionTime: _toDate(m['submissionTime']),
  );

  Stream<List<AttendanceRecord>> _attendanceWhere(String field, String value) =>
      _db
          .collection(FsPaths.attendance)
          .where(field, isEqualTo: value)
          .snapshots()
          .map((s) => s.docs.map((d) => _toAttendance(d.data())).toList());

  Stream<List<SubmissionRecord>> _submissionsWhere(String field, String value) =>
      _db
          .collection(FsPaths.submissions)
          .where(field, isEqualTo: value)
          .snapshots()
          .map((s) => s.docs.map((d) => _toSubmission(d.data())).toList());

  @override
  Stream<int> watchAttendanceCount(String sessionId) =>
      watchAttendance(sessionId).map((l) => l.length);

  @override
  Stream<List<AttendanceRecord>> watchAttendance(String sessionId) =>
      _attendanceWhere('sessionId', sessionId);

  @override
  Stream<List<SubmissionRecord>> watchSubmissions(String sessionId) =>
      _submissionsWhere('sessionId', sessionId);

  @override
  Stream<List<AttendanceRecord>> watchStudentAttendance(String studentId) =>
      _attendanceWhere('studentId', studentId);

  @override
  Stream<List<SubmissionRecord>> watchStudentSubmissions(String studentId) =>
      _submissionsWhere('studentId', studentId);
}
