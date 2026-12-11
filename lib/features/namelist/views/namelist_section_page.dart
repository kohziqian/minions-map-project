import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/core/widgets/contact_actions.dart';
import 'package:flutter_application_1/core/widgets/state_views.dart';
import 'package:flutter_application_1/features/exams/models/exam_session.dart';
import 'package:flutter_application_1/features/namelist/viewmodels/namelist_viewmodel.dart';

// Students of one section (seat, name, matric, Call / WhatsApp menu).
// Uses the NamelistViewModel provided by NamelistPage.
class NamelistSectionPage extends StatelessWidget {
  final ExamSession session;
  final String section;

  const NamelistSectionPage({
    super.key,
    required this.session,
    required this.section,
  });

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<NamelistViewModel>();
    final rows = vm.bySection[section] ?? const <StudentRow>[];

    return Scaffold(
      appBar: AppBar(title: Text(section)),
      body: rows.isEmpty
          ? const MessageView('No students in this section.')
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              itemCount: rows.length + 1,
              itemBuilder: (context, i) {
                if (i == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      '${session.courseCode} · ${rows.length} students',
                      style: kCardMetaStyle,
                    ),
                  );
                }
                final row = rows[i - 1];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      radius: 22,
                      child: Text(
                        row.entry.seatNumber.isEmpty ? '-' : row.entry.seatNumber,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    title: Text(row.entry.studentName),
                    subtitle: Text(
                      '${row.entry.matricNo} · ${row.phone.isEmpty ? 'No phone' : row.phone}',
                    ),
                    trailing: ContactMenuButton(phone: row.phone),
                  ),
                );
              },
            ),
    );
  }
}
