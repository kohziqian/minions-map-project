import 'dart:async';

import 'package:flutter_application_1/core/utils/collection_utils.dart';
import 'package:flutter_application_1/core/viewmodels/base_viewmodel.dart';
import 'package:flutter_application_1/features/profile/services/user_service.dart';
import 'package:flutter_application_1/features/namelist/models/namelist_entry.dart';
import 'package:flutter_application_1/features/namelist/services/namelist_service.dart';

class StudentRow {
  final NamelistEntry entry;
  final String phone; // from the student's profile, "" if missing

  const StudentRow(this.entry, this.phone);
}

// Registered students of one exam, with phone numbers joined from profiles.
class NamelistViewModel extends BaseViewModel {
  final NamelistService _namelist;
  final UserService _users;

  StreamSubscription<List<NamelistEntry>>? _namelistSub;
  StreamSubscription<Map<String, String>>? _phoneSub;

  List<NamelistEntry> _entries = const [];
  Map<String, String> _phones = const {};
  bool _loaded = false;
  String? _loadError;

  NamelistViewModel(this._namelist, this._users);

  bool get loaded => _loaded;
  String? get loadError => _loadError;
  int get total => _entries.length;

  Map<String, List<StudentRow>> get bySection => groupSorted(
    _entries.map((e) => StudentRow(e, _phones[e.matricNo] ?? '')),
    (r) => r.entry.sectionLabel,
  );

  void start(String sessionId) {
    _namelistSub = _namelist
        .watchNamelist(sessionId)
        .listen(
          (list) {
            _entries = [...list]..sort(NamelistEntry.compareSeat);
            _loaded = true;
            _loadError = null;
            notifyListeners();
          },
          onError: (Object e) {
            _loadError = e.toString();
            _loaded = true;
            notifyListeners();
          },
        );
    // Phones are optional: a failure here only hides the contact options.
    _phoneSub = _users.watchStudentPhones().listen((m) {
      _phones = m;
      notifyListeners();
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _namelistSub?.cancel();
    _phoneSub?.cancel();
    super.dispose();
  }
}
