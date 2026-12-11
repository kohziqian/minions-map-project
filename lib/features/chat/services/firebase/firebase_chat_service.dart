import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:flutter_application_1/core/firebase/firebase_guard.dart';
import 'package:flutter_application_1/core/firebase/firestore_paths.dart';
import 'package:flutter_application_1/features/chat/models/chat_message.dart';
import 'package:flutter_application_1/features/chat/services/chat_service.dart';

class FirebaseChatService implements ChatService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _messages(String sessionId) => _db
      .collection(FsPaths.examSessions)
      .doc(sessionId)
      .collection(FsPaths.messages);

  @override
  Stream<List<ChatMessage>> watchMessages(String sessionId) => _messages(sessionId)
      .orderBy('timestamp', descending: true)
      .limit(200)
      .snapshots()
      .map(
        (snap) => snap.docs.map((d) {
          final m = d.data();
          final ts = m['timestamp'];
          return ChatMessage(
            id: d.id,
            senderId: (m['senderID'] ?? '').toString(),
            senderName: (m['senderName'] ?? '').toString(),
            role: (m['role'] ?? '').toString(),
            text: (m['text'] ?? '').toString(),
            timestamp: ts is Timestamp ? ts.toDate() : null,
          );
        }).toList(),
      );

  @override
  Future<void> send({
    required String sessionId,
    required String senderId,
    required String senderName,
    required String role,
    required String text,
  }) => guardFirebase(() async {
    await _messages(sessionId).add({
      'senderID': senderId,
      'senderName': senderName,
      'role': role,
      'text': text,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }, prefix: 'Could not send message');

  @override
  Future<void> delete({required String sessionId, required String messageId}) =>
      guardFirebase(
        () => _messages(sessionId).doc(messageId).delete(),
        prefix: 'Could not delete message',
      );
}
