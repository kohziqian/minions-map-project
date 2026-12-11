import 'package:flutter_application_1/core/viewmodels/base_viewmodel.dart';
import 'package:flutter_application_1/features/attendance/models/record_result.dart';
import 'package:flutter_application_1/features/attendance/models/scan_mode.dart';
import 'package:flutter_application_1/features/attendance/services/attendance_service.dart';
import 'package:flutter_application_1/features/auth/services/auth_service.dart';
import 'package:flutter_application_1/features/exams/models/exam_session.dart';
import 'package:flutter_application_1/features/exams/services/exam_service.dart';
import 'package:flutter_application_1/features/profile/services/user_service.dart';
import 'package:flutter_application_1/features/namelist/models/namelist_entry.dart';
import 'package:flutter_application_1/features/namelist/services/namelist_service.dart';

enum VerifyStatus { ok, alreadyDone, error }

class VerifyOutcome {
  final VerifyStatus status;
  final String message;
  final NamelistEntry? entry;
  final ExamSession? session;
  final DateTime? time; // existing record time (alreadyDone)

  const VerifyOutcome._(
    this.status, {
    this.message = '',
    this.entry,
    this.session,
    this.time,
  });

  const VerifyOutcome.error(String message)
    : this._(VerifyStatus.error, message: message);

  const VerifyOutcome.already(NamelistEntry entry, DateTime? time)
    : this._(VerifyStatus.alreadyDone, entry: entry, time: time);

  const VerifyOutcome.ok(NamelistEntry entry, ExamSession session)
    : this._(VerifyStatus.ok, entry: entry, session: session);
}

class _Pending {
  final ScanMode mode;
  final ExamSession session;
  final NamelistEntry entry;
  final String uid;
  final bool byInvigilator;

  const _Pending(this.mode, this.session, this.entry, this.uid, this.byInvigilator);
}

// Manual matric entry (stands in for QR scanning until Sprint 3).
//   Student:     check in themselves          (attendance)
//   Invigilator: mark a student present       (attendance)
//                collect an answer script     (submission, own seat rows only)
// Flow: verify() -> View shows confirm dialog -> confirm()
class ManualEntryViewModel extends BaseViewModel {
  final AuthService _auth;
  final UserService _users;
  final ExamService _exams;
  final NamelistService _namelist;
  final AttendanceService _attendance;

  _Pending? _pending;

  ManualEntryViewModel({
    required AuthService auth,
    required UserService users,
    required ExamService exams,
    required NamelistService namelist,
    required AttendanceService attendance,
  }) : _auth = auth,
       _users = users,
       _exams = exams,
       _namelist = namelist,
       _attendance = attendance;

  Future<VerifyOutcome> verify({
    required ScanMode mode,
    required String sessionId,
    required String rawMatric, // invigilators only; students use their profile
    String? section, // students: the section they selected
  }) async {
    _pending = null;
    VerifyOutcome? out;
    final ok = await run(() async {
      out = await _verify(mode, sessionId, rawMatric, section);
    });
    return ok ? out! : VerifyOutcome.error(error ?? 'Something went wrong.');
  }

  Future<VerifyOutcome> _verify(
    ScanMode mode,
    String sessionId,
    String rawMatric,
    String? section,
  ) async {
    final uid = _auth.currentUid;
    final me = uid == null ? null : await _users.getUser(uid);
    if (uid == null || me == null) {
      return const VerifyOutcome.error('You are not signed in.');
    }

    // Students: the matric number is read from their own profile.
    final matric = me.isInvigilator
        ? rawMatric.trim().toUpperCase()
        : me.matricNo.trim().toUpperCase();
    if (matric.isEmpty) {
      return VerifyOutcome.error(
        me.isInvigilator
            ? 'Please enter a matric number.'
            : 'Your profile has no matric number.',
      );
    }

    // 1. The exam session must exist.
    final session = await _exams.getSession(sessionId);
    if (session == null) {
      return const VerifyOutcome.error('Exam session not found.');
    }

    // 2. Who is allowed to do this?
    if (me.isInvigilator) {
      if (!session.invigilatorIds.contains(uid)) {
        return const VerifyOutcome.error(
          'You are not assigned to this exam session.',
        );
      }
    } else {
      if (mode == ScanMode.submission) {
        return const VerifyOutcome.error(
          'Only invigilators can record submissions.',
        );
      }
    }

    // 3. The student must be registered for this exam.
    final entry = await _namelist.getEntry(sessionId, matric);
    if (entry == null) {
      return VerifyOutcome.error('$matric is not registered for this exam.');
    }

    // Students: the chosen section must be the one they are registered in.
    if (!me.isInvigilator &&
        section != null &&
        entry.sectionLabel.trim().toLowerCase() !=
            section.trim().toLowerCase()) {
      return const VerifyOutcome.error(
        'You are not registered in this section.',
      );
    }

    // 4. Submissions: only the invigilator's own seat rows.
    if (mode == ScanMode.submission) {
      final rows = session.rowsFor(uid);
      if (rows.isNotEmpty && !rows.contains(entry.seatRow)) {
        return VerifyOutcome.error(
          'Seat ${entry.seatNumber} is outside your rows (${rows.join(', ')}).',
        );
      }
    }

    // 5. Duplicate check.
    final existing = mode == ScanMode.attendance
        ? await _attendance.findAttendance(sessionId, matric)
        : await _attendance.findSubmission(sessionId, matric);
    if (existing != null) return VerifyOutcome.already(entry, existing.time);

    _pending = _Pending(mode, session, entry, uid, me.isInvigilator);
    return VerifyOutcome.ok(entry, session);
  }

  /// Writes the record verified by [verify]. null = failed (see [error]).
  Future<RecordResult?> confirm() async {
    final p = _pending;
    if (p == null) return null;

    RecordResult? result;
    final ok = await run(() async {
      final method = p.byInvigilator ? 'Invigilator (manual)' : 'Student (manual)';
      result = p.mode == ScanMode.attendance
          ? await _attendance.recordAttendance(
              sessionId: p.session.sessionId,
              studentId: p.entry.matricNo,
              studentName: p.entry.studentName,
              method: method,
              recordedBy: p.uid,
            )
          : await _attendance.recordSubmission(
              sessionId: p.session.sessionId,
              studentId: p.entry.matricNo,
              studentName: p.entry.studentName,
              method: method,
              recordedBy: p.uid,
            );
    });
    _pending = null;
    return ok ? result : null;
  }
}
