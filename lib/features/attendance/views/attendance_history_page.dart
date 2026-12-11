import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/core/utils/date_format.dart';
import 'package:flutter_application_1/core/widgets/state_views.dart';
import 'package:flutter_application_1/features/attendance/services/attendance_service.dart';
import 'package:flutter_application_1/features/attendance/viewmodels/student_history_viewmodel.dart';
import 'package:flutter_application_1/features/auth/services/auth_service.dart';
import 'package:flutter_application_1/features/exams/models/exam_session.dart';
import 'package:flutter_application_1/features/exams/viewmodels/session_viewmodel.dart';
import 'package:flutter_application_1/features/exams/views/widgets/exam_meta_row.dart';
import 'package:flutter_application_1/features/exams/views/widgets/exam_sessions_body.dart';
import 'package:flutter_application_1/features/profile/services/user_service.dart';

// Student: per-exam check-in / check-out times + "Exams Completed x/y".
class AttendanceHistoryPage extends StatelessWidget {
  const AttendanceHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (ctx) => StudentHistoryViewModel(
        ctx.read<AuthService>(),
        ctx.read<UserService>(),
        ctx.read<AttendanceService>(),
      )..start(),
      child: Scaffold(
        appBar: AppBar(title: const Text('Attendance History')),
        body: ExamSessionsBody(
          emptyMessage: 'No examinations assigned to you yet.',
          errorPrefix: 'Could not load examinations.',
          builder: (context, sessions) => _HistoryList(sessions: sessions),
        ),
      ),
    );
  }
}

class _HistoryList extends StatelessWidget {
  final List<ExamSession> sessions;

  const _HistoryList({required this.sessions});

  @override
  Widget build(BuildContext context) {
    final h = context.watch<StudentHistoryViewModel>();
    if (h.loadError != null) {
      return ErrorView('Could not load history.\n${h.loadError}');
    }
    if (!h.loaded) return const LoadingView();

    final sorted = [...sessions]..sort(context.read<SessionViewModel>().compare);
    final done = sorted.where((s) => h.submissionFor(s.sessionId) != null).length;
    final total = sorted.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Exams Completed $done/$total', style: kSectionStyle),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    minHeight: 10,
                    value: total == 0 ? 0 : done / total,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (final s in sorted) _HistoryCard(session: s, history: h),
      ],
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final ExamSession session;
  final StudentHistoryViewModel history;

  const _HistoryCard({required this.session, required this.history});

  @override
  Widget build(BuildContext context) {
    final att = history.attendanceFor(session.sessionId);
    final sub = history.submissionFor(session.sessionId);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(session.title, style: kCardTitleStyle),
            ExamMetaRow(
              icon: Icons.calendar_today_outlined,
              text: '${session.formattedDate} · ${session.formattedTime}',
            ),
            const Divider(height: 24),
            ExamMetaRow(
              icon: Icons.login,
              text: att == null
                  ? 'Check-in: not yet'
                  : 'Check-in: ${formatTimestamp(att.checkInTime)}',
            ),
            ExamMetaRow(
              icon: Icons.logout,
              text: sub == null
                  ? 'Check-out (submission): not yet'
                  : 'Check-out (submission): ${formatTimestamp(sub.submissionTime)}',
            ),
          ],
        ),
      ),
    );
  }
}
