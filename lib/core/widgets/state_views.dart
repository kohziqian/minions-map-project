import 'package:flutter/material.dart';

import 'package:flutter_application_1/core/theme/app_theme.dart';

// Shared loading / empty / error states.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator());
}

class MessageView extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color? color;

  const MessageView(
    this.text, {
    super.key,
    this.icon = Icons.info_outline,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: color ?? kSlate),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class ErrorView extends MessageView {
  const ErrorView(super.text, {super.key})
    : super(icon: Icons.error_outline, color: Colors.redAccent);
}
