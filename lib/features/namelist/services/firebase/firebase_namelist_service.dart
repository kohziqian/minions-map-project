import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:flutter_application_1/core/firebase/firebase_guard.dart';
import 'package:flutter_application_1/core/firebase/firestore_paths.dart';
import 'package:flutter_application_1/features/namelist/models/namelist_entry.dart';
import 'package:flutter_application_1/features/namelist/services/namelist_service.dart';

class FirebaseNamelistService implements NamelistService {
  final CollectionReference<Map<String, dynamic>> _col = FirebaseFirestore
      .instance
      .collection(FsPaths.namelist);

  List<NamelistEntry> _toList(QuerySnapshot<Map<String, dynamic>> snap) =>
      snap.docs.map((d) => NamelistEntry.fromMap(d.data())).toList();

  @override
  Stream<List<NamelistEntry>> watchNamelist(String sessionId) => _col
      .where('sessionId', isEqualTo: sessionId)
      .snapshots()
      .map(_toList);

  @override
  Stream<List<NamelistEntry>> watchForStudent(String matricNo) =>
      _col.where('matricNo', isEqualTo: matricNo).snapshots().map(_toList);

  @override
  Future<NamelistEntry?> getEntry(String sessionId, String matricNo) =>
      guardFirebase(() async {
        final doc = await _col.doc(FsPaths.recordId(sessionId, matricNo)).get();
        final data = doc.data();
        return data == null ? null : NamelistEntry.fromMap(data);
      });
}
