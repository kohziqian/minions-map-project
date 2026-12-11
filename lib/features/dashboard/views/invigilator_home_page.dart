import 'package:flutter/material.dart';

import 'package:flutter_application_1/features/attendance/models/scan_mode.dart';
import 'package:flutter_application_1/features/exams/views/exam_sessions_page.dart';
import 'package:flutter_application_1/features/attendance/views/manual_entry_page.dart';
import 'package:flutter_application_1/features/profile/views/widgets/profile_icon_button.dart';

class InvigilatorHomePage extends StatelessWidget {
  final String userName;

  const InvigilatorHomePage({super.key, required this.userName});

  void _openScanner(BuildContext context, ScanMode mode) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ManualEntryPage(mode: mode),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ExamGuard - Invigilator'),
        actions: const [ProfileIconButton()],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome, $userName',
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text('Manage examination sessions'),
              const SizedBox(height: 30),

              // EXAM SESSIONS (select a session to display its QR code)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.event),
                  title: const Text('Exam Sessions'),
                  subtitle: const Text(
                    'QR code, student list, live dashboard and chat per session',
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ExamSessionsPage(),
                      ),
                    );
                  },
                ),
              ),

              // SCAN STUDENT ATTENDANCE
              Card(
                child: ListTile(
                  leading: const Icon(Icons.how_to_reg),
                  title: const Text('Mark Attendance'),
                  subtitle: const Text(
                    'Enter matric number if the student cannot scan',
                  ),
                  onTap: () => _openScanner(context, ScanMode.attendance),
                ),
              ),

              // SCAN EXAMINATION
              Card(
                child: ListTile(
                  leading: const Icon(Icons.assignment_turned_in),
                  title: const Text('Collect Answer Script'),
                  subtitle: const Text(
                    'Enter matric number when receiving the answer script',
                  ),
                  onTap: () => _openScanner(context, ScanMode.submission),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
