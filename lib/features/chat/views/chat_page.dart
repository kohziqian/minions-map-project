import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/core/utils/date_format.dart';
import 'package:flutter_application_1/core/widgets/app_snackbar.dart';
import 'package:flutter_application_1/core/widgets/state_views.dart';
import 'package:flutter_application_1/core/widgets/status_badge.dart';
import 'package:flutter_application_1/features/auth/services/auth_service.dart';
import 'package:flutter_application_1/features/chat/models/chat_message.dart';
import 'package:flutter_application_1/features/chat/services/chat_service.dart';
import 'package:flutter_application_1/features/chat/viewmodels/chat_viewmodel.dart';
import 'package:flutter_application_1/features/exams/models/exam_session.dart';
import 'package:flutter_application_1/features/profile/services/user_service.dart';
import 'package:flutter_application_1/features/namelist/services/namelist_service.dart';

// Exam Q&A chat room (one per exam session).
class ChatPage extends StatelessWidget {
  final ExamSession session;

  const ChatPage({super.key, required this.session});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (ctx) => ChatViewModel(
        ctx.read<ChatService>(),
        ctx.read<AuthService>(),
        ctx.read<UserService>(),
        ctx.read<NamelistService>(),
      )..start(session),
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            session.courseCode.isEmpty ? 'Exam Chat' : '${session.courseCode} Q&A',
          ),
        ),
        body: const _ChatBody(),
      ),
    );
  }
}

class _ChatBody extends StatefulWidget {
  const _ChatBody();

  @override
  State<_ChatBody> createState() => _ChatBodyState();
}

class _ChatBodyState extends State<_ChatBody> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final vm = context.read<ChatViewModel>();
    final text = _input.text;
    if (text.trim().isEmpty) return;

    _input.clear(); // clear at once; restore if sending fails
    final ok = await vm.send(text);
    if (!ok && mounted) {
      _input.text = text;
      showMessage(context, vm.error ?? 'Could not send message.');
    }
  }

  Future<void> _confirmDelete(ChatMessage m) async {
    final vm = context.read<ChatViewModel>();
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete message'),
        content: const Text('Delete this message for everyone?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (yes != true) return;
    final ok = await vm.delete(m);
    if (!ok && mounted) {
      showMessage(context, vm.error ?? 'Could not delete message.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ChatViewModel>();

    if (vm.checking) return const LoadingView();
    if (!vm.allowed) {
      return ErrorView(
        vm.loadError ??
            'You do not have access to this exam chat room.\n'
                'Only registered students and assigned invigilators can join.',
      );
    }

    Widget feed;
    if (vm.loadError != null) {
      feed = ErrorView('Could not load messages.\n${vm.loadError}');
    } else if (!vm.loaded) {
      feed = const LoadingView();
    } else if (vm.messages.isEmpty) {
      feed = const MessageView(
        'No messages yet. Ask your first question!',
        icon: Icons.chat_bubble_outline,
      );
    } else {
      feed = ListView.builder(
        reverse: true, // newest at the bottom
        padding: const EdgeInsets.all(12),
        itemCount: vm.messages.length,
        itemBuilder: (context, i) {
          final m = vm.messages[i];
          final mine = m.senderId == vm.uid;
          return _Bubble(
            message: m,
            mine: mine,
            onDelete: mine ? () => _confirmDelete(m) : null,
          );
        },
      );
    }

    return Column(
      children: [
        Expanded(child: feed),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 8, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: ChatViewModel.maxLength,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      hintText: 'Type a message',
                      border: OutlineInputBorder(),
                      isDense: true,
                      counterText: '',
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                vm.loading
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : IconButton(
                        tooltip: 'Send',
                        icon: const Icon(Icons.send),
                        onPressed: _send,
                      ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  final ChatMessage message;
  final bool mine;
  final VoidCallback? onDelete;

  const _Bubble({required this.message, required this.mine, this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.8,
        ),
        child: Card(
          color: mine ? kBlue.withValues(alpha: 0.12) : Colors.white,
          margin: const EdgeInsets.symmetric(vertical: 4),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        message.senderName,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 6),
                    StatusBadge(
                      message.isInvigilator ? 'Invigilator' : 'Student',
                      color: message.isInvigilator ? kPurple : kBlue,
                    ),
                    if (onDelete != null)
                      InkWell(
                        onTap: onDelete,
                        child: const Padding(
                          padding: EdgeInsets.only(left: 8),
                          child: Icon(Icons.delete_outline, size: 18, color: kSlate),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(message.text),
                const SizedBox(height: 2),
                Text(formatChatTime(message.timestamp), style: kCardMetaStyle.copyWith(fontSize: 11)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
