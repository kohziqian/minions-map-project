import 'dart:async';

import 'package:flutter_application_1/core/utils/collection_utils.dart';
import 'package:flutter_application_1/core/viewmodels/base_viewmodel.dart';
import 'package:flutter_application_1/features/attendance/models/attendance_record.dart';
import 'package:flutter_application_1/features/attendance/services/attendance_service.dart';
import 'package:flutter_application_1/features/profile/services/user_service.dart';
import 'package:flutter_application_1/features/namelist/models/namelist_entry.dart';
import 'package:flutter_application_1/features/namelist/services/namelist_service.dart';

enum AttendanceFilter { all, absent }

class MonitorRow {
  final NamelistEntry entry;
  final String phone;
  final AttendanceRecord? attendance;
  final SubmissionRecord? submission;

  const MonitorRow(this.entry, this.phone, this.attendance, this.submission);

  bool get present => attendance != null;
  bool get submitted => submission != null;

  /// Present but the answer script has not been handed in.
  bool get missingScript => present && !submitted;
}

// Live dashboard for one exam: namelist + attendance + submissions (3 snapshots).
class MonitorViewModel extends BaseViewModel {
  final NamelistService _namelist;
  final AttendanceService _attendance;
  final UserService _users;

  final List<StreamSubscription<dynamic>> _subs = [];

  List<NamelistEntry> _entries = const [];
  Map<String, AttendanceRecord> _att = const {};
  Map<String, SubmissionRecord> _sub = const {};
  Map<String, String> _phones = const {};
  List<MonitorRow> _rows = const [];

  bool _namelistLoaded = false;
  bool _attLoaded = false;
  bool _subLoaded = false;
  String? _loadError;

  String _query = '';
  AttendanceFilter _filter = AttendanceFilter.all;

  MonitorViewModel(this._namelist, this._attendance, this._users);

  // ---- state ----
  bool get loaded => _namelistLoaded && _attLoaded && _subLoaded;
  String? get loadError => _loadError;
  String get query => _query;
  AttendanceFilter get filter => _filter;

  // ---- numbers ----
  int get total => _rows.length;
  int get presentCount => _rows.where((r) => r.present).length;
  int get absentCount => total - presentCount;
  double get presentFraction => total == 0 ? 0 : presentCount / total;
  int get presentPercent => (presentFraction * 100).round();

  int get submittedCount => _rows.where((r) => r.submitted).length;
  int get outstandingCount => _rows.where((r) => r.missingScript).length;
  double get submittedFraction {
    final all = submittedCount + outstandingCount;
    return all == 0 ? 0 : submittedCount / all;
  }

  /// Seats of students who are present but have not submitted.
  List<String> get outstandingSeats =>
      _rows.where((r) => r.missingScript).map((r) => r.entry.seatNumber).toList();

  // ---- list ----
  Map<String, List<MonitorRow>> get groups {
    final q = _query.trim().toLowerCase();
    final shown = _rows.where((r) {
      if (_filter == AttendanceFilter.absent && r.present) return false;
      if (q.isEmpty) return true;
      return r.entry.studentName.toLowerCase().contains(q) ||
          r.entry.matricNo.toLowerCase().contains(q) ||
          r.entry.seatNumber.toLowerCase().contains(q);
    });
    return groupSorted(shown, (r) => r.entry.sectionLabel);
  }

  void setQuery(String v) {
    _query = v;
    notifyListeners();
  }

  void setFilter(AttendanceFilter f) {
    _filter = f;
    notifyListeners();
  }

  void start(String sessionId) {
    void fail(Object e) {
      _loadError = e.toString();
      _namelistLoaded = _attLoaded = _subLoaded = true;
      notifyListeners();
    }

    _subs.add(
      _namelist.watchNamelist(sessionId).listen((list) {
        _entries = [...list]..sort(NamelistEntry.compareSeat);
        _namelistLoaded = true;
        _rebuild();
      }, onError: fail),
    );
    _subs.add(
      _attendance.watchAttendance(sessionId).listen((list) {
        _att = {for (final r in list) r.studentId: r};
        _attLoaded = true;
        _rebuild();
      }, onError: fail),
    );
    _subs.add(
      _attendance.watchSubmissions(sessionId).listen((list) {
        _sub = {for (final r in list) r.studentId: r};
        _subLoaded = true;
        _rebuild();
      }, onError: fail),
    );
    // Phones are optional: failure only hides the contact options.
    _subs.add(
      _users.watchStudentPhones().listen((m) {
        _phones = m;
        _rebuild();
      }, onError: (_) {}),
    );
  }

  void _rebuild() {
    _rows = [
      for (final e in _entries)
        MonitorRow(e, _phones[e.matricNo] ?? '', _att[e.matricNo], _sub[e.matricNo]),
    ];
    notifyListeners();
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }
}
