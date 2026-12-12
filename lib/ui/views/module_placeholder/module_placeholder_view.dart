import 'package:dockrent_app/ui/widgets/app_shell.dart';
import 'package:dockrent_app/ui/widgets/state_views.dart';
import 'package:flutter/material.dart';

class ModulePlaceholderView extends StatelessWidget {
  final String title;
  final String moduleKey;

  const ModulePlaceholderView({
    super.key,
    required this.title,
    required this.moduleKey,
  });

  @override
  Widget build(BuildContext context) {
    return AppShell(
      activeKey: moduleKey,
      title: title,
      child: EmptyStateView(
        icon: Icons.construction_outlined,
        title: '$title Module',
        message:
            'This module is scheduled for an upcoming implementation phase.',
      ),
    );
  }
}
