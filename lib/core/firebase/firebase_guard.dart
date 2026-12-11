import 'package:firebase_core/firebase_core.dart';

import 'package:flutter_application_1/core/errors/service_exception.dart';

// Firebase implementations use this to convert FirebaseException
// into a ServiceException. Never import this from a ViewModel or View.
Future<T> guardFirebase<T>(
  Future<T> Function() action, {
  String prefix = '',
}) async {
  try {
    return await action();
  } on FirebaseException catch (e) {
    final msg = e.message ?? e.code;
    throw ServiceException(prefix.isEmpty ? msg : '$prefix: $msg');
  }
}
