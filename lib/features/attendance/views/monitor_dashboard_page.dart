import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/core/widgets/contact_actions.dart';
import 'package:flutter_application_1/core/widgets/section_header.dart';
import 'package:flutter_application_1/core/widgets/state_views.dart';
import 'package:flutter_application_1/core/widgets/status_badge.dart';
import 'package:flutter_application_1/features/attendance/services/attendance_service.dart';
import 'package:flutter_application_1/features/attendance/viewmodels/monitor_viewmodel.dart';
import 'package:flutter_application_1/features/exams/models/exam_session.dart';
import 'package:flutter_application_1/features/profile/services/user_service.dart';
import 'package:flutter_application_1/features/namelist/services/namelist_service.dart';

// Invigilator: live attendance & submission dashboard for one exam.
class MonitorDashboardPage extends StatelessWidget {
  final ExamSession session;

  const MonitorDashboardPage({super.key, required this.session});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (ctx) => MonitorViewModel(
        ctx.read<NamelistService>(),
        ctx.read<AttendanceService>(),
        ctx.read<UserService>(),
      )..start(session.sessionId),
      child: Scaffold(
        appBar: AppBar(title: const Text('Attendance & Submissions')),
        body: _Body(session: session),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  final ExamSession session;

  const _Body({required this.session});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MonitorViewModel>();

    if (vm.loadError != null) {
      return ErrorView('Could not load the dashboard.\n${vm.loadError}');
    }
    if (!vm.loaded) return const LoadingView();
    if (vm.total == 0) {
      return const MessageView(
        'No students are registered for this exam.',
        icon: Icons.people_outline,
      );
    }

    final items = <Object>[];
    vm.groups.forEach((section, rows) {
      items.add('$section (${rows.length})');
      items.addAll(rows);
    });

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: _Summary(session: session, vm: vm)),
        SliverToBoxAdapter(child: _Filters(vm: vm)),
        if (items.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: MessageView('No students match.', icon: Icons.search_off),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            sliver: SliverList.builder(
              itemCount: items.length,
              itemBuilder: (context, i) {
                final item = items[i];
                if (item is String) {
                  return SectionHeader(item, style: kSubSectionStyle);
                }
                return _StudentTile(row: item as MonitorRow);
              },
            ),
          ),
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  final ExamSession session;
  final MonitorViewModel vm;

  const _Summary({required this.session, required this.vm});

  @override
  Widget build(BuildContext context) {
    final seats = vm.outstandingSeats;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(session.title, style: kCardTitleStyle),
          const SizedBox(height: 12),
          Row(
            children: [
              _Stat('Registered', vm.total, kBlue),
              _Stat('Present', vm.presentCount, Colors.green),
              _Stat('Absent', vm.absentCount, Colors.red),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Attendance ${vm.presentCount}/${vm.total} (${vm.presentPercent}%)',
                    style: kCardTitleStyle,
                  ),
                  const SizedBox(height: 8),
                  _Bar(vm.presentFraction, Colors.green),
                  const SizedBox(height: 16),
                  Text(
                    'Answer scripts: ${vm.submittedCount} submitted · '
                    '${vm.outstandingCount} outstanding',
                    style: kCardTitleStyle,
                  ),
                  const SizedBox(height: 8),
                  _Bar(vm.submittedFraction, kTeal),
                  if (seats.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Missing scripts (seat numbers):',
                      style: kCardMetaStyle,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final s in seats)
                          Chip(
                            label: Text(s),
                            visualDensity: VisualDensity.compact,
                            backgroundColor: kAmber.withValues(alpha: 0.2),
                            side: const BorderSide(color: kAmber),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final int value;
  final Color color;

  const _Stat(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            children: [
              Text(
                '$value',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              Text(label, style: kCardMetaStyle),
            ],
          ),
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  final double value;
  final Color color;

  const _Bar(this.value, this.color);

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(8),
    child: LinearProgressIndicator(minHeight: 10, value: value, color: color),
  );
}

class _Filters extends StatelessWidget {
  final MonitorViewModel vm;

  const _Filters({required this.vm});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          TextField(
            onChanged: vm.setQuery,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Search name, matric or seat',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: vm.filter == AttendanceFilter.all,
                onSelected: (_) => vm.setFilter(AttendanceFilter.all),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Absent'),
                selected: vm.filter == AttendanceFilter.absent,
                onSelected: (_) => vm.setFilter(AttendanceFilter.absent),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StudentTile extends StatelessWidget {
  final MonitorRow row;

  const _StudentTile({required this.row});

  @override
  Widget build(BuildContext context) {
    final missing = row.missingScript;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Seat of a missing script is highlighted.
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: missing ? kAmber.withValues(alpha: 0.25) : kCanvas,
                    border: Border.all(color: missing ? kAmber : Colors.black12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    row.entry.seatNumber.isEmpty ? '-' : row.entry.seatNumber,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(row.entry.studentName, style: kCardTitleStyle),
                      Text(row.entry.matricNo, style: kCardMetaStyle),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    StatusBadge(
                      row.present ? 'Present' : 'Absent',
                      color: row.present ? Colors.green : Colors.red,
                    ),
                    if (row.present) ...[
                      const SizedBox(height: 4),
                      StatusBadge(
                        row.submitted ? 'Submitted' : 'Pending',
                        color: row.submitted ? kTeal : kAmber,
                      ),
                    ],
                  ],
                ),
              ],
            ),
            if (!row.present) ...[
              const SizedBox(height: 8),
              ContactButtons(phone: row.phone),
            ],
          ],
        ),
      ),
    );
  }
}
