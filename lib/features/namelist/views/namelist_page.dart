import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/core/widgets/state_views.dart';
import 'package:flutter_application_1/features/exams/models/exam_session.dart';
import 'package:flutter_application_1/features/namelist/services/namelist_service.dart';
import 'package:flutter_application_1/features/namelist/viewmodels/namelist_viewmodel.dart';
import 'package:flutter_application_1/features/namelist/views/namelist_section_page.dart';
import 'package:flutter_application_1/features/profile/services/user_service.dart';

// Invigilator: sections of one exam. Tap a section to see its students.
class NamelistPage extends StatelessWidget {
  final ExamSession session;

  const NamelistPage({super.key, required this.session});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (ctx) =>
          NamelistViewModel(ctx.read<NamelistService>(), ctx.read<UserService>())
            ..start(session.sessionId),
      child: Scaffold(
        appBar: AppBar(title: const Text('Registered Students')),
        body: _NamelistBody(session: session),
      ),
    );
  }
}

class _NamelistBody extends StatelessWidget {
  final ExamSession session;

  const _NamelistBody({required this.session});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<NamelistViewModel>();

    if (vm.loadError != null) {
      return ErrorView('Could not load students.\n${vm.loadError}');
    }
    if (!vm.loaded) return const LoadingView();
    if (vm.total == 0) {
      return const MessageView(
        'No students are registered for this exam.',
        icon: Icons.people_outline,
      );
    }

    final sections = vm.bySection;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(session.title, style: kCardTitleStyle),
        const SizedBox(height: 4),
        Text(
          'Registered students: ${vm.total} · ${sections.length} sections',
          style: kCardMetaStyle,
        ),
        const SizedBox(height: 12),
        for (final e in sections.entries)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.groups_outlined)),
              title: Text(e.key, style: kCardTitleStyle),
              subtitle: Text('${e.value.length} students'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                // Share this page's ViewModel so the list stays live.
                final namelistVm = context.read<NamelistViewModel>();
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChangeNotifierProvider.value(
                      value: namelistVm,
                      child: NamelistSectionPage(
                        session: session,
                        section: e.key,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
