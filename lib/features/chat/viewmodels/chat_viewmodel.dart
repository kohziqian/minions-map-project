import 'dart:async';

import 'package:flutter_application_1/core/errors/service_exception.dart';
import 'package:flutter_application_1/core/models/app_user.dart';
import 'package:flutter_application_1/core/viewmodels/base_viewmodel.dart';
import 'package:flutter_application_1/features/auth/services/auth_service.dart';
import 'package:flutter_application_1/features/chat/models/chat_message.dart';
import 'package:flutter_application_1/features/chat/services/chat_service.dart';
import 'package:flutter_application_1/features/exams/models/exam_session.dart';
import 'package:flutter_application_1/features/profile/services/user_service.dart';
import 'package:flutter_application_1/features/namelist/services/namelist_service.dart';

// One exam's chat room. Access: namelist students + assigned invigilators
// (checked here for the UI, and again by Firestore Security Rules).
class ChatViewModel extends BaseViewModel {
  static const int maxLength = 1000;

  final ChatService _chat;
  final AuthService _auth;
  final UserService _users;
  final NamelistService _namelist;

  StreamSubscription<List<ChatMessage>>? _sub;

  late ExamSession _session;
  AppUser? _me;
  bool _checking = true;
  bool _allowed = false;
  bool _loaded = false;
  String? _loadError;
  List<ChatMessage> _messages = const [];

  ChatViewModel(this._chat, this._auth, this._users, this._namelist);

  bool get checking => _checking;
  bool get allowed => _allowed;
  bool get loaded => _loaded;
  String? get loadError => _loadError;
  List<ChatMessage> get messages => _messages; // newest first
  String? get uid => _auth.currentUid;

  Future<void> start(ExamSession session) async {
    _session = session;
    try {
      final uid = _auth.currentUid;
      final me = uid == null ? null : await _users.getUser(uid);
      if (me == null) throw const ServiceException('You are not signed in.');
      _me = me;

      _allowed = me.isInvigilator
          ? session.invigilatorIds.contains(uid)
          : await _namelist.getEntry(
                  session.sessionId,
                  me.matricNo.trim().toUpperCase(),
                ) !=
                null;
    } on ServiceException catch (e) {
      _loadError = e.message;
    }

    if (isDisposed) return;
    _checking = false;
    notifyListeners();

    if (_allowed) {
      _sub = _chat.watchMessages(session.sessionId).listen(
        (list) {
          _messages = list;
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
    }
  }

  Future<bool> send(String raw) => run(() async {
    final me = _me;
    final uid = _auth.currentUid;
    final text = raw.trim();
    if (me == null || uid == null) {
      throw const ServiceException('You are not signed in.');
    }
    if (text.isEmpty) throw const ServiceException('Type a message first.');
    if (text.length > maxLength) {
      throw const ServiceException('Message is too long (max 1000 characters).');
    }
    await _chat.send(
      sessionId: _session.sessionId,
      senderId: uid,
      senderName: me.displayName,
      role: me.role,
      text: text,
    );
  });

  // Own messages only (also enforced by the security rules).
  Future<bool> delete(ChatMessage m) => run(() async {
    if (m.senderId != _auth.currentUid) {
      throw const ServiceException('You can only delete your own messages.');
    }
    await _chat.delete(sessionId: _session.sessionId, messageId: m.id);
  });

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
