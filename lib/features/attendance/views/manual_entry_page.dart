import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/core/utils/text_formatters.dart';
import 'package:flutter_application_1/core/widgets/app_snackbar.dart';
import 'package:flutter_application_1/core/widgets/state_views.dart';
import 'package:flutter_application_1/features/attendance/models/scan_mode.dart';
import 'package:flutter_application_1/features/attendance/services/attendance_service.dart';
import 'package:flutter_application_1/features/attendance/viewmodels/manual_entry_viewmodel.dart';
import 'package:flutter_application_1/features/auth/services/auth_service.dart';
import 'package:flutter_application_1/features/exams/models/exam_session.dart';
import 'package:flutter_application_1/features/exams/services/exam_service.dart';
import 'package:flutter_application_1/features/exams/viewmodels/session_viewmodel.dart';
import 'package:flutter_application_1/features/profile/services/user_service.dart';
import 'package:flutter_application_1/features/profile/viewmodels/profile_viewmodel.dart';
import 'package:flutter_application_1/features/namelist/services/namelist_service.dart';

// Matric number entry that simulates a QR scan (camera comes in Sprint 3).
// Student:     mode = attendance            -> "Check In"
// Invigilator: mode = attendance/submission -> mark present / collect script
class ManualEntryPage extends StatelessWidget {
  final ScanMode mode;
  final ExamSession? session; // fixed session (from an exam card), or null

  const ManualEntryPage({super.key, required this.mode, this.session});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ManualEntryViewModel>(
      create: (ctx) => ManualEntryViewModel(
        auth: ctx.read<AuthService>(),
        users: ctx.read<UserService>(),
        exams: ctx.read<ExamService>(),
        namelist: ctx.read<NamelistService>(),
        attendance: ctx.read<AttendanceService>(),
      ),
      child: _EntryForm(mode: mode, fixedSession: session),
    );
  }
}

class _EntryForm extends StatefulWidget {
  final ScanMode mode;
  final ExamSession? fixedSession;

  const _EntryForm({required this.mode, required this.fixedSession});

  @override
  State<_EntryForm> createState() => _EntryFormState();
}

class _EntryFormState extends State<_EntryForm> {
  final _matric = TextEditingController();
  String? _sessionId;
  String? _section; // student: chosen section
  ({IconData icon, Color color, String text})? _banner;

  bool get _isAttendance => widget.mode == ScanMode.attendance;

  @override
  void initState() {
    super.initState();
    _sessionId = widget.fixedSession?.sessionId;
  }

  @override
  void dispose() {
    _matric.dispose();
    super.dispose();
  }

  void _setBanner(IconData icon, Color color, String text) =>
      setState(() => _banner = (icon: icon, color: color, text: text));

  Future<void> _submit(bool isInvigilator) async {
    final sessionId = _sessionId;
    if (sessionId == null) {
      showMessage(context, 'Select an exam session first.');
      return;
    }

    if (!isInvigilator && _section == null) {
      showMessage(context, 'Select your section first.');
      return;
    }

    final vm = context.read<ManualEntryViewModel>();
    setState(() => _banner = null);

    final out = await vm.verify(
      mode: widget.mode,
      sessionId: sessionId,
      rawMatric: isInvigilator ? _matric.text : '',
      section: isInvigilator ? null : _section,
    );
    if (!mounted) return;

    if (out.status == VerifyStatus.error) {
      _setBanner(Icons.error_outline, Colors.red, out.message);
      return;
    }
    if (out.status == VerifyStatus.alreadyDone) {
      _setBanner(
        Icons.info_outline,
        Colors.orange,
        _isAttendance ? 'Already checked in' : 'Already submitted',
      );
      return;
    }

    final entry = out.entry!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_isAttendance ? 'Confirm check-in' : 'Confirm submission'),
        content: Text(
          '${entry.studentName}\n${entry.matricNo} · Seat ${entry.seatNumber}\n'
          '${out.session!.title}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final result = await vm.confirm();
    if (!mounted) return;

    if (result == null) {
      _setBanner(Icons.error_outline, Colors.red, vm.error ?? 'Could not save.');
    } else if (!result.created) {
      // Another device recorded it between verify and confirm.
      _setBanner(
        Icons.info_outline,
        Colors.orange,
        _isAttendance ? 'Already checked in' : 'Already submitted',
      );
    } else {
      _setBanner(
        Icons.check_circle,
        Colors.green,
        _isAttendance ? 'Check in successfully' : 'Submission confirmed',
      );
      _matric.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isInvigilator =
        context.read<ProfileViewModel>().profile?.isInvigilator ?? false;
    final loading = context.watch<ManualEntryViewModel>().loading;
    final sessionVm = context.watch<SessionViewModel>();

    final title = !isInvigilator
        ? 'Check In'
        : (_isAttendance ? 'Mark Attendance' : 'Collect Answer Script');
    final hint = !isInvigilator
        ? 'Select your section. Your matric number is read from your profile (simulates scanning the exam QR).'
        : (_isAttendance
              ? 'Enter the matric number of a student who cannot scan.'
              : 'Enter the matric number of the student handing in the script.');

    // Session choices (only when not opened from an exam card).
    final choices = widget.fixedSession != null
        ? <ExamSession>[]
        : (sessionVm.sessions.where((s) => !s.isCompleted).toList()
            ..sort(sessionVm.compare));

    Widget sessionPicker;
    if (widget.fixedSession != null) {
      final s = widget.fixedSession!;
      sessionPicker = Card(
        child: ListTile(
          leading: const Icon(Icons.event),
          title: Text(s.title, style: kCardTitleStyle),
          subtitle: Text('${s.formattedDate} · ${s.formattedTime}'),
        ),
      );
    } else if (sessionVm.sessionsError != null) {
      sessionPicker = ErrorView('Could not load sessions.\n${sessionVm.sessionsError}');
    } else if (!sessionVm.loaded) {
      sessionPicker = const Padding(
        padding: EdgeInsets.all(16),
        child: LoadingView(),
      );
    } else if (choices.isEmpty) {
      sessionPicker = const MessageView(
        'No upcoming exam sessions available.',
        icon: Icons.event_busy,
      );
    } else {
      _sessionId ??= choices.length == 1 ? choices.first.sessionId : null;
      sessionPicker = DropdownButtonFormField<String>(
        initialValue: _sessionId,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'Exam session',
          border: OutlineInputBorder(),
        ),
        itemHeight: null,
        selectedItemBuilder: (_) => [
          for (final s in choices)
            Text(
              '${s.title} · ${s.formattedDate}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
        ],
        items: [
          for (final s in choices)
            DropdownMenuItem(
              value: s.sessionId,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text('${s.title} · ${s.formattedDate}'),
              ),
            ),
        ],
        onChanged: (v) => setState(() {
          _sessionId = v;
          _section = null;
        }),
      );
    }

    // Seat rows reminder for paper collection.
    final uid = sessionVm.uid;
    String? rowsNote;
    if (isInvigilator && !_isAttendance && uid != null) {
      final match = sessionVm.sessions.where((s) => s.sessionId == _sessionId);
      if (match.isNotEmpty) {
        final rows = match.first.rowsFor(uid);
        rowsNote = rows.isEmpty
            ? 'No seat rows assigned: all rows accepted.'
            : 'Your seat rows: ${rows.join(', ')}';
      }
    }

    // Student: choose the section; options come from the exam (or own entry).
    Widget? sectionPicker;
    if (!isInvigilator) {
      final picked = sessionVm.sessions.where((s) => s.sessionId == _sessionId);
      if (picked.isNotEmpty) {
        final s = picked.first;
        final own = sessionVm.seatFor(s.sessionId)?.sectionLabel;
        final options = [?own]; // the student's own section from the namelist
        if (_section != null && !options.contains(_section)) _section = null;
        _section ??= options.length == 1 ? options.first : null;
        sectionPicker = DropdownButtonFormField<String>(
          key: ValueKey(_sessionId),
          initialValue: _section,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Section',
            border: OutlineInputBorder(),
          ),
          itemHeight: null, // open menu: rows grow to fit long names
          selectedItemBuilder: (_) => [
            for (final o in options)
              Text(o, maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
          items: [
            for (final o in options)
              DropdownMenuItem(
                value: o,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(o), // wraps instead of being cut off
                ),
              ),
          ],
          onChanged: loading ? null : (v) => setState(() => _section = v),
        );
      }
    }

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(hint),
            const SizedBox(height: 16),
            sessionPicker,
            if (rowsNote != null) ...[
              const SizedBox(height: 8),
              Text(rowsNote, style: kCardMetaStyle),
            ],
            const SizedBox(height: 16),
            if (isInvigilator)
              TextField(
                controller: _matric,
                enabled: !loading,
                inputFormatters: matricInputFormatters,
                textCapitalization: TextCapitalization.characters,
                onSubmitted: (_) => loading ? null : _submit(isInvigilator),
                decoration: const InputDecoration(
                  labelText: 'Matric number',
                  border: OutlineInputBorder(),
                ),
              )
            else ?sectionPicker,
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: loading ? null : () => _submit(isInvigilator),
              child: loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_isAttendance ? 'Check In' : 'Confirm Submission'),
            ),
            if (_banner != null) ...[
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(_banner!.icon, color: _banner!.color, size: 32),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _banner!.text,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
