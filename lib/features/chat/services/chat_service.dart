import 'package:flutter_application_1/features/chat/models/chat_message.dart';

/// Contract for the per-exam Q&A chat.
abstract class ChatService {
  /// Live messages, NEWEST FIRST (the view reverses the list).
  Stream<List<ChatMessage>> watchMessages(String sessionId);

  Future<void> send({
    required String sessionId,
    required String senderId,
    required String senderName,
    required String role,
    required String text,
  });

  Future<void> delete({required String sessionId, required String messageId});
}
