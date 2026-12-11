import 'package:flutter_application_1/features/namelist/models/namelist_entry.dart';

// Contract for exam namelists (who sits which exam, in which seat).
abstract class NamelistService {
  // Live namelist of one exam.
  Stream<List<NamelistEntry>> watchNamelist(String sessionId);

  // Live list of the exams one student is registered for.
  Stream<List<NamelistEntry>> watchForStudent(String matricNo);

  // null when the student is not on that exam's namelist.
  Future<NamelistEntry?> getEntry(String sessionId, String matricNo);
}
