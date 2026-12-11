import 'package:flutter_application_1/features/attendance/models/record_result.dart';

/// Contract for attendance check-in and answer-script submission records.
abstract class AttendanceService {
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
    required String studentQrData,
    String? recordedBy,
  });

  /// Live number of students who have checked in to a session.
  Stream<int> watchAttendanceCount(String sessionId);
}
