// One place for collection names and the document-id convention.
// Rename a collection here and every Firebase service follows.
class FsPaths {
  static const users = 'users';
  static const examSessions = 'examSessions';
  static const attendance = 'attendance';
  static const submissions = 'examSubmissions'; // the "submissions" collection
  static const namelist = 'examNamelist'; // one doc per (exam, student)
  static const messages = 'messages'; // subcollection of examSessions/{id}

  /// attendance / submissions / namelist document id: "{sessionId}_{matricNo}"
  static String recordId(String sessionId, String matricNo) =>
      '${sessionId}_$matricNo';
}
