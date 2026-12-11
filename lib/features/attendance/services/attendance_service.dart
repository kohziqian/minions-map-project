import 'package:flutter_application_1/features/attendance/models/attendance_record.dart';
import 'package:flutter_application_1/features/attendance/models/record_result.dart';

/// Contract for attendance check-in and answer-script submission records.
abstract class AttendanceService {
  /// Creates the record once. created=false when it already existed.
  Future<RecordResult> recordAttendance({
    required String sessionId,
    required String studentId,
    required String studentName,
    required String method,
    String? recordedBy,
  });

  Future<RecordResult> recordSubmission({
    required String sessionId,
    required String studentId,
    required String studentName,
    required String method,
    String? recordedBy,
  });

  /// Existing record (time may be null) or null when there is none.
  Future<RecordResult?> findAttendance(String sessionId, String studentId);
  Future<RecordResult?> findSubmission(String sessionId, String studentId);

  /// Live number of students who have checked in to a session.
  Stream<int> watchAttendanceCount(String sessionId);

  // Live lists (Firestore snapshots)
  Stream<List<AttendanceRecord>> watchAttendance(String sessionId);
  Stream<List<SubmissionRecord>> watchSubmissions(String sessionId);
  Stream<List<AttendanceRecord>> watchStudentAttendance(String studentId);
  Stream<List<SubmissionRecord>> watchStudentSubmissions(String studentId);
}
