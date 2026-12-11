import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/core/utils/date_format.dart';
import 'package:flutter_application_1/core/widgets/action_tile.dart';
import 'package:flutter_application_1/core/widgets/section_header.dart';
import 'package:flutter_application_1/features/attendance/views/monitor_dashboard_page.dart';
import 'package:flutter_application_1/features/chat/views/chat_page.dart';
import 'package:flutter_application_1/features/exams/models/exam_session.dart';
import 'package:flutter_application_1/features/exams/viewmodels/session_viewmodel.dart';
import 'package:flutter_application_1/features/exams/views/exam_qr_page.dart';
import 'package:flutter_application_1/features/exams/views/widgets/exam_meta_row.dart';
import 'package:flutter_application_1/features/exams/views/widgets/exam_sessions_body.dart';
import 'package:flutter_application_1/features/namelist/views/namelist_page.dart';

// Exam Sessions (invigilator): assigned sessions, Today / Upcoming.
// Each card: QR code, student list, live dashboard, chat.
class ExamSessionsPage extends StatelessWidget {
  final String title;

  const ExamSessionsPage({super.key, this.title = 'Exam Sessions'});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ExamSessionsBody(
        emptyMessage: 'No exam sessions are assigned to you.',
        builder: (context, sessions) {
          final vm = context.read<SessionViewModel>();
          final groups = vm.groupForInvigilator();
          final children = <Widget>[];

          void addSection(String label, List<ExamSession> list,
              {bool completed = false}) {
            if (list.isEmpty) return;
            children.add(SectionHeader(label));
            for (final s in list) {
              children.add(_SessionCard(session: s, completed: completed, uid: vm.uid));
            }
          }

          addSection('Today', groups.today);
          addSection('Upcoming', groups.upcoming);
          addSection('Completed', groups.past, completed: true);
          addSection('Date not set', groups.undated);

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            children: children,
          );
        },
      ),
    );
  }
}

class _SessionCard extends StatelessWidget {
  final ExamSession session;
  final bool completed;
  final String? uid;

  const _SessionCard({
    required this.session,
    required this.completed,
    required this.uid,
  });

  void _open(BuildContext context, Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final rows = uid == null ? const <String>[] : session.rowsFor(uid!);

    return Opacity(
      opacity: completed ? 0.6 : 1,
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(session.title, style: kCardTitleStyle),
              ExamMetaRow(
                icon: Icons.calendar_today_outlined,
                text: session.date == null
                    ? 'Date not set'
                    : formatLongDate(session.date!),
              ),
              ExamMetaRow(icon: Icons.access_time, text: session.formattedTime),
              ExamMetaRow(
                icon: Icons.location_on_outlined,
                text: session.venue.isEmpty ? 'Hall not set' : session.venue,
              ),
              ExamMetaRow(
                icon: Icons.event_seat_outlined,
                text: rows.isEmpty
                    ? 'Paper collection rows: not assigned'
                    : 'Paper collection rows: ${rows.join(', ')}',
              ),
              const SizedBox(height: 8),
              const Divider(height: 24),
              // Four equal columns across the card width.
              Row(
                children: [
                  ActionTile(
                    icon: Icons.qr_code,
                    label: 'QR Code',
                    onTap: completed
                        ? null
                        : () => _open(context, ExamQRPage(session: session)),
                  ),
                  ActionTile(
                    icon: Icons.people_outline,
                    label: 'Students',
                    onTap: () => _open(context, NamelistPage(session: session)),
                  ),
                  ActionTile(
                    icon: Icons.monitor_heart_outlined,
                    label: 'Dashboard',
                    onTap: () =>
                        _open(context, MonitorDashboardPage(session: session)),
                  ),
                  ActionTile(
                    icon: Icons.chat_bubble_outline,
                    label: 'Chat',
                    onTap: () => _open(context, ChatPage(session: session)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
