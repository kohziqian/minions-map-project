import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/core/utils/date_format.dart';
import 'package:flutter_application_1/core/widgets/section_header.dart';
import 'package:flutter_application_1/core/widgets/state_views.dart';
import 'package:flutter_application_1/features/attendance/models/scan_mode.dart';
import 'package:flutter_application_1/features/attendance/views/manual_entry_page.dart';
import 'package:flutter_application_1/features/chat/views/chat_page.dart';
import 'package:flutter_application_1/features/exams/models/exam_session.dart';
import 'package:flutter_application_1/features/exams/viewmodels/session_viewmodel.dart';
import 'package:flutter_application_1/features/exams/views/widgets/exam_meta_row.dart';
import 'package:flutter_application_1/features/exams/views/widgets/exam_sessions_body.dart';
import 'package:flutter_application_1/features/namelist/models/namelist_entry.dart';

// My Examinations (student): assigned sessions grouped by date.
class StudentExamsPage extends StatelessWidget {
  const StudentExamsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Examinations')),
      body: ExamSessionsBody(
        emptyMessage: 'No examinations assigned to you yet.',
        errorPrefix: 'Could not load examinations.',
        builder: (context, sessions) {
          final groups = context.read<SessionViewModel>().groupForStudent();
          final children = <Widget>[];

          void addDays(List<DayGroup> days, {bool dimmed = false}) {
            for (final g in days) {
              final n = DateTime.now();
              final today = g.day == DateTime(n.year, n.month, n.day);
              children.add(
                SectionHeader('${formatLongDate(g.day)}${today ? ' · Today' : ''}'),
              );
              for (final s in g.sessions) {
                children.add(_ExamCard(session: s, completed: dimmed));
              }
            }
          }

          addDays(groups.active);
          if (groups.completed.isNotEmpty) {
            children.add(const SectionHeader('Completed'));
            addDays(groups.completed, dimmed: true);
          }
          if (groups.undated.isNotEmpty) {
            children.add(const SectionHeader('Date not set'));
            for (final s in groups.undated) {
              children.add(_ExamCard(session: s, completed: false));
            }
          }

          if (children.isEmpty) {
            return const MessageView('No examinations to show.');
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            children: children,
          );
        },
      ),
    );
  }
}

class _ExamCard extends StatelessWidget {
  final ExamSession session;
  final bool completed;

  const _ExamCard({required this.session, required this.completed});

  @override
  Widget build(BuildContext context) {
    final NamelistEntry? seat = context.select<SessionViewModel, NamelistEntry?>(
      (vm) => vm.seatFor(session.sessionId),
    );

    final seatText = seat == null
        ? 'Seat not assigned'
        : 'Seat ${seat.seatNumber.isEmpty ? '-' : seat.seatNumber}'
              '${seat.section.isEmpty ? '' : ' · ${seat.section}'}';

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
                text: session.formattedDate,
              ),
              ExamMetaRow(icon: Icons.access_time, text: session.formattedTime),
              ExamMetaRow(
                icon: Icons.location_on_outlined,
                text: session.venue.isEmpty ? 'Hall not set' : session.venue,
              ),
              ExamMetaRow(icon: Icons.event_seat_outlined, text: seatText),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  if (!completed)
                    FilledButton.tonalIcon(
                      icon: const Icon(Icons.how_to_reg, size: 18),
                      label: const Text('Check in'),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ManualEntryPage(
                            mode: ScanMode.attendance,
                            session: session,
                          ),
                        ),
                      ),
                    ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.chat_bubble_outline, size: 18),
                    label: const Text('Chat'),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ChatPage(session: session),
                      ),
                    ),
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
