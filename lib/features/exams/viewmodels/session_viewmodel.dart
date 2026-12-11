import 'dart:async';

import 'package:flutter_application_1/core/models/app_user.dart';
import 'package:flutter_application_1/core/viewmodels/base_viewmodel.dart';
import 'package:flutter_application_1/features/auth/services/auth_service.dart';
import 'package:flutter_application_1/features/exams/models/exam_session.dart';
import 'package:flutter_application_1/features/exams/services/exam_service.dart';
import 'package:flutter_application_1/features/profile/services/user_service.dart';
import 'package:flutter_application_1/features/namelist/models/namelist_entry.dart';
import 'package:flutter_application_1/features/namelist/services/namelist_service.dart';

// Sessions of one calendar day (student list).
class DayGroup {
  final DateTime day;
  final List<ExamSession> sessions;

  const DayGroup(this.day, this.sessions);
}

// Student "My Examinations": grouped by date.
class StudentExamGroups {
  final List<DayGroup> active; // today + upcoming, soonest first
  final List<DayGroup> completed; // most recent first
  final List<ExamSession> undated;

  const StudentExamGroups(this.active, this.completed, this.undated);
}

// Invigilator "Exam Sessions": Today / Upcoming (+ Completed, Date not set).
class InvigilatorExamGroups {
  final List<ExamSession> today;
  final List<ExamSession> upcoming;
  final List<ExamSession> past;
  final List<ExamSession> undated;

  const InvigilatorExamGroups(this.today, this.upcoming, this.past, this.undated);
}

// Live list of the exam sessions ASSIGNED to the signed-in user:
//   student     -> sessions where they are on the namelist (+ their seat)
//   invigilator -> sessions listing their uid in invigilatorIds
// Starts listening on sign-in, stops on sign-out.
class SessionViewModel extends BaseViewModel {
  final ExamService _exams;
  final AuthService _auth;
  final UserService _users;
  final NamelistService _namelist;

  StreamSubscription<String?>? _authSub;
  StreamSubscription<List<ExamSession>>? _sessionsSub;
  StreamSubscription<AppUser?>? _profileSub;
  StreamSubscription<List<NamelistEntry>>? _namelistSub;

  List<ExamSession> _all = const [];
  bool _sessionsLoaded = false;
  String? _sessionsError;

  AppUser? _me;
  String? _namelistMatric;
  bool _namelistLoaded = false;
  Map<String, NamelistEntry> _myNamelist = const {};

  SessionViewModel(this._exams, this._auth, this._users, this._namelist) {
    _authSub = _auth.uidChanges.listen(_onUidChanged);
  }

  String? get uid => _auth.currentUid;

  // Sessions assigned to the current user.
  List<ExamSession> get sessions {
    final me = _me;
    if (me == null) return const [];
    if (me.isInvigilator) {
      return _all.where((s) => s.invigilatorIds.contains(me.uid)).toList();
    }
    return _all.where((s) => _myNamelist.containsKey(s.sessionId)).toList();
  }

  // Student's namelist entry (seat, section) for a session.
  NamelistEntry? seatFor(String sessionId) => _myNamelist[sessionId];

  // False until sessions, profile (and the student's namelist) have arrived
  bool get loaded =>
      _sessionsLoaded &&
      _me != null &&
      (_me!.isInvigilator || _namelistLoaded);

  String? get sessionsError => _sessionsError;

  void _cancelAll() {
    _sessionsSub?.cancel();
    _profileSub?.cancel();
    _namelistSub?.cancel();
    _sessionsSub = _profileSub = _namelistSub = null;
  }

  void _onUidChanged(String? uid) {
    _cancelAll();
    _all = const [];
    _sessionsLoaded = false;
    _sessionsError = null;
    _me = null;
    _namelistMatric = null;
    _namelistLoaded = false;
    _myNamelist = const {};

    if (uid != null) {
      _sessionsSub = _exams.watchSessions().listen(
        (list) {
          _all = list;
          _sessionsLoaded = true;
          _sessionsError = null;
          notifyListeners();
        },
        onError: (Object e) {
          _sessionsError = e.toString();
          _sessionsLoaded = true;
          notifyListeners();
        },
      );
      // watch (not get): right after registration the profile may not exist yet
      _profileSub = _users.watchUser(uid).listen(
        _onProfile,
        onError: (Object e) {
          _sessionsError = e.toString();
          notifyListeners();
        },
      );
    }
    notifyListeners();
  }

  void _onProfile(AppUser? user) {
    _me = user;

    if (user != null && !user.isInvigilator) {
      final matric = user.matricNo.trim().toUpperCase();
      if (matric != _namelistMatric) {
        _namelistMatric = matric;
        _namelistSub?.cancel();
        _namelistLoaded = false;
        _namelistSub = _namelist.watchForStudent(matric).listen(
          (list) {
            _myNamelist = {for (final e in list) e.sessionId: e};
            _namelistLoaded = true;
            notifyListeners();
          },
          onError: (Object e) {
            _sessionsError = e.toString();
            _namelistLoaded = true;
            notifyListeners();
          },
        );
      }
    } else {
      _namelistSub?.cancel();
      _namelistSub = null;
      _namelistMatric = null;
      _myNamelist = const {};
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _cancelAll();
    super.dispose();
  }

  // Sorting by date, then start time. Undated sessions last.
  int compare(ExamSession a, ExamSession b) {
    final ad = a.day;
    final bd = b.day;
    if (ad == null && bd == null) return 0;
    if (ad == null) return 1;
    if (bd == null) return -1;
    final c = ad.compareTo(bd);
    return c != 0 ? c : a.startMinutes.compareTo(b.startMinutes);
  }

  List<DayGroup> _byDay(List<ExamSession> sorted) {
    final out = <DayGroup>[];
    for (final s in sorted) {
      if (out.isEmpty || out.last.day != s.day) {
        out.add(DayGroup(s.day!, <ExamSession>[]));
      }
      out.last.sessions.add(s);
    }
    return out;
  }

  StudentExamGroups groupForStudent() {
    final mine = sessions;
    final dated = mine.where((s) => s.date != null);
    final active = dated.where((s) => !s.isCompleted).toList()..sort(compare);
    final done = dated.where((s) => s.isCompleted).toList()
      ..sort((a, b) => compare(b, a));
    final undated = mine.where((s) => s.date == null).toList();
    return StudentExamGroups(_byDay(active), _byDay(done), undated);
  }

  InvigilatorExamGroups groupForInvigilator() {
    final mine = sessions;
    final dated = mine.where((s) => s.date != null).toList();

    final today = dated.where((s) => s.isToday).toList()..sort(compare);
    final upcoming = dated.where((s) => !s.isToday && !s.isCompleted).toList()
      ..sort(compare);
    final past = dated.where((s) => !s.isToday && s.isCompleted).toList()
      ..sort((a, b) => compare(b, a));
    final undated = mine.where((s) => s.date == null).toList();

    return InvigilatorExamGroups(today, upcoming, past, undated);
  }
}
