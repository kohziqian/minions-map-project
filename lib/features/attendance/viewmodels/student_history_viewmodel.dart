import 'dart:async';

import 'package:flutter_application_1/core/errors/service_exception.dart';
import 'package:flutter_application_1/core/viewmodels/base_viewmodel.dart';
import 'package:flutter_application_1/features/attendance/models/attendance_record.dart';
import 'package:flutter_application_1/features/attendance/services/attendance_service.dart';
import 'package:flutter_application_1/features/auth/services/auth_service.dart';
import 'package:flutter_application_1/features/profile/services/user_service.dart';

// Student's own check-in / check-out (submission) records, live.
class StudentHistoryViewModel extends BaseViewModel {
  final AuthService _auth;
  final UserService _users;
  final AttendanceService _attendance;

  StreamSubscription<List<AttendanceRecord>>? _attSub;
  StreamSubscription<List<SubmissionRecord>>? _subSub;

  Map<String, AttendanceRecord> _att = const {};
  Map<String, SubmissionRecord> _sub = const {};
  bool _attLoaded = false;
  bool _subLoaded = false;
  String? _loadError;

  StudentHistoryViewModel(this._auth, this._users, this._attendance);

  bool get loaded => _attLoaded && _subLoaded;
  String? get loadError => _loadError;

  AttendanceRecord? attendanceFor(String sessionId) => _att[sessionId];
  SubmissionRecord? submissionFor(String sessionId) => _sub[sessionId];

  Future<void> start() async {
    try {
      final uid = _auth.currentUid;
      final me = uid == null ? null : await _users.getUser(uid);
      if (isDisposed) return;
      final matric = me?.matricNo.trim().toUpperCase() ?? '';
      if (matric.isEmpty) {
        throw const ServiceException('Your profile has no Student ID.');
      }

      void fail(Object e) {
        _loadError = e.toString();
        _attLoaded = _subLoaded = true;
        notifyListeners();
      }

      _attSub = _attendance.watchStudentAttendance(matric).listen((list) {
        _att = {for (final r in list) r.sessionId: r};
        _attLoaded = true;
        notifyListeners();
      }, onError: fail);
      _subSub = _attendance.watchStudentSubmissions(matric).listen((list) {
        _sub = {for (final r in list) r.sessionId: r};
        _subLoaded = true;
        notifyListeners();
      }, onError: fail);
    } on ServiceException catch (e) {
      _loadError = e.message;
      _attLoaded = _subLoaded = true;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _attSub?.cancel();
    _subSub?.cancel();
    super.dispose();
  }
}
