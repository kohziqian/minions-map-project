import 'dart:async';

import 'package:flutter_application_1/core/utils/qr_codec.dart';
import 'package:flutter_application_1/core/viewmodels/base_viewmodel.dart';
import 'package:flutter_application_1/features/attendance/services/attendance_service.dart';
import 'package:flutter_application_1/features/exams/models/exam_session.dart';
import 'package:flutter_application_1/features/namelist/models/namelist_entry.dart';
import 'package:flutter_application_1/features/namelist/services/namelist_service.dart';

// The invigilator's exam QR page: QR text + live registered / checked-in counts
class ExamViewModel extends BaseViewModel {
  final AttendanceService _attendance;
  final NamelistService _namelist;
  StreamSubscription<int>? _attSub;
  StreamSubscription<List<NamelistEntry>>? _namelistSub;

  int _attendanceCount = 0;
  int _registeredCount = 0;

  ExamViewModel(this._attendance, this._namelist);

  int get attendanceCount => _attendanceCount;
  int get registeredCount => _registeredCount;

  // QR code only contains the session id (details live in Firestore)
  String qrDataFor(ExamSession session) => sessionQrData(session.sessionId);

  // Call from the page's initState.
  void startWatchingAttendance(String sessionId) {
    stopWatchingAttendance();
    _attendanceCount = 0;
    _registeredCount = 0;
    _attSub = _attendance.watchAttendanceCount(sessionId).listen((n) {
      _attendanceCount = n;
      notifyListeners();
    }, onError: (_) {});
    _namelistSub = _namelist.watchNamelist(sessionId).listen((l) {
      _registeredCount = l.length;
      notifyListeners();
    }, onError: (_) {});
  }

  // Call from the page's dispose.
  void stopWatchingAttendance() {
    _attSub?.cancel();
    _namelistSub?.cancel();
    _attSub = null;
    _namelistSub = null;
  }

  @override
  void dispose() {
    stopWatchingAttendance();
    super.dispose();
  }
}
