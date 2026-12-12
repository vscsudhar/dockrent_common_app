import 'package:dockrent_app/ui/common/app_spacing.dart';
import 'package:dockrent_app/ui/common/app_typography.dart';
import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:flutter/material.dart';

class ResponsivePageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> actions;

  const ResponsivePageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = AppBreakpoints.isMobile(constraints.maxWidth);

        final titleColumn = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppTypography.pageTitle(context)),
            if (subtitle != null && subtitle!.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xxs),
              Text(subtitle!, style: AppTypography.pageSubtitle(context)),
            ],
          ],
        );

        if (actions.isEmpty) return titleColumn;

        final actionWrap = Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: actions,
        );

        if (isCompact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              titleColumn,
              const SizedBox(height: AppSpacing.sm),
              actionWrap,
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: titleColumn),
            const SizedBox(width: AppSpacing.md),
            actionWrap,
          ],
        );
      },
    );
  }
}
