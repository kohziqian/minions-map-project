// attendance/{sessionId}_{matricNo}
class AttendanceRecord {
  final String sessionId;
  final String studentId;
  final String studentName;
  final String method;
  final DateTime? checkInTime; // null while the server timestamp is pending

  const AttendanceRecord({
    required this.sessionId,
    required this.studentId,
    required this.studentName,
    required this.method,
    required this.checkInTime,
  });
}

// examSubmissions/{sessionId}_{matricNo}
class SubmissionRecord {
  final String sessionId;
  final String studentId;
  final String status; // 'Submitted'
  final DateTime? submissionTime; // null while the server timestamp is pending

  const SubmissionRecord({
    required this.sessionId,
    required this.studentId,
    required this.status,
    required this.submissionTime,
  });
}
