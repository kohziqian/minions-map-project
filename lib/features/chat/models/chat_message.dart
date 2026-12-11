// examSessions/{examId}/messages/{messageId}
class ChatMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String role; // 'Student' | 'Invigilator'
  final String text;
  final DateTime? timestamp; // null while the server timestamp is pending

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.role,
    required this.text,
    required this.timestamp,
  });

  bool get isInvigilator => role == 'Invigilator';
}
