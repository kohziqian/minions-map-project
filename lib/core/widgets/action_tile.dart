import 'package:flutter/material.dart';

import 'package:flutter_application_1/core/theme/app_theme.dart';

// Icon-above-label shortcut. Use inside a Row: 
// each tile takes an equal width of screen
// onTap == null renders it disabled
class ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const ActionTile({
    super.key,
    required this.icon,
    required this.label,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onTap != null;
    final disabled = scheme.onSurface.withValues(alpha: 0.38);

    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(kTileRadius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: enabled
                      ? scheme.secondaryContainer
                      : scheme.onSurface.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(kTileRadius),
                ),
                child: Icon(
                  icon,
                  size: 24,
                  color: enabled ? scheme.onSecondaryContainer : disabled,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: kActionLabelStyle.copyWith(
                  color: enabled ? scheme.onSurface : disabled,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
