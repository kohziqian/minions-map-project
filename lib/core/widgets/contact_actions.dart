import 'package:flutter/material.dart';

import 'package:flutter_application_1/core/utils/contact_launcher.dart';
import 'package:flutter_application_1/core/widgets/app_snackbar.dart';

Future<void> _launch(
  BuildContext context,
  Future<bool> Function(String) open,
  String phone,
) async {
  if (phone.trim().isEmpty) {
    showMessage(context, 'This student has no phone number on file.');
    return;
  }
  final ok = await open(phone);
  if (!ok && context.mounted) showMessage(context, 'Could not open the app.');
}

// Three-dot menu: Call / WhatsApp (swipe gesture comes in Sprint 3).
class ContactMenuButton extends StatelessWidget {
  final String phone;

  const ContactMenuButton({super.key, required this.phone});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Contact student',
      icon: const Icon(Icons.more_vert),
      onSelected: (v) => _launch(
        context,
        v == 'call' ? ContactLauncher.call : ContactLauncher.whatsApp,
        phone,
      ),
      itemBuilder: (_) => const [
        PopupMenuItem(
          value: 'call',
          child: Row(children: [Icon(Icons.call), SizedBox(width: 12), Text('Call')]),
        ),
        PopupMenuItem(
          value: 'whatsapp',
          child: Row(
            children: [Icon(Icons.chat), SizedBox(width: 12), Text('WhatsApp')],
          ),
        ),
      ],
    );
  }
}

// Inline Call + WhatsApp buttons (used for absent students).
class ContactButtons extends StatelessWidget {
  final String phone;

  const ContactButtons({super.key, required this.phone});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
          icon: const Icon(Icons.call, size: 16),
          label: const Text('Call'),
          onPressed: () => _launch(context, ContactLauncher.call, phone),
        ),
        const SizedBox(width: 8),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
          icon: const Icon(Icons.chat, size: 16),
          label: const Text('WhatsApp'),
          onPressed: () => _launch(context, ContactLauncher.whatsApp, phone),
        ),
      ],
    );
  }
}
