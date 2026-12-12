import 'package:dockrent_app/ui/common/app_colors.dart';
import 'package:dockrent_app/ui/common/app_spacing.dart';
import 'package:flutter/material.dart';

class AppMenuAction<T> {
  final T value;
  final String label;
  final IconData icon;
  final bool isDestructive;

  const AppMenuAction({
    required this.value,
    required this.label,
    required this.icon,
    this.isDestructive = false,
  });
}

/// Clean SaaS row action menu button.
class AppActionMenuButton<T> extends StatelessWidget {
  final List<AppMenuAction<T>> actions;
  final ValueChanged<T> onSelected;
  final String tooltip;

  const AppActionMenuButton({
    super.key,
    required this.actions,
    required this.onSelected,
    this.tooltip = 'More actions',
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return PopupMenuButton<T>(
      tooltip: tooltip,
      onSelected: onSelected,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.mdAll,
        side: BorderSide(color: AppColors.border(context)),
      ),
      icon: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: AppColors.surfaceSubtle(context),
          borderRadius: AppRadius.smAll,
        ),
        child: Icon(
          Icons.more_horiz_rounded,
          size: 18,
          color: cs.onSurfaceVariant,
        ),
      ),
      itemBuilder: (context) => actions
          .map(
            (a) => PopupMenuItem<T>(
              value: a.value,
              child: Row(
                children: [
                  Icon(
                    a.icon,
                    size: 18,
                    color: a.isDestructive ? AppColors.error : cs.onSurface,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    a.label,
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      color: a.isDestructive ? AppColors.error : cs.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}
