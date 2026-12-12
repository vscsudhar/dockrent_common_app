import 'package:dockrent_app/ui/common/app_colors.dart';
import 'package:dockrent_app/ui/common/app_spacing.dart';
import 'package:flutter/material.dart';

class StatusBadge extends StatelessWidget {
  final bool isActive;
  final String activeLabel;
  final String inactiveLabel;

  const StatusBadge({
    super.key,
    required this.isActive,
    this.activeLabel = 'Active',
    this.inactiveLabel = 'Inactive',
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final accent = isActive ? AppColors.success : AppColors.lightTextMuted;
    final bg = isActive
        ? (isDark ? AppColors.successDarkSoft : AppColors.successSoft)
        : AppColors.surfaceSubtle(context);
    final fg = isActive
        ? (isDark ? const Color(0xFF6EE7B7) : const Color(0xFF047857))
        : AppColors.textSecondary(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.pillAll,
        border: Border.all(
          color: accent.withValues(alpha: isActive ? 0.30 : 0.20),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: accent,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            isActive ? activeLabel : inactiveLabel,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
          ),
        ],
      ),
    );
  }
}

/// Semantic pill badge for workflow statuses (paid, issued, draft, cancelled, etc.).
class SemanticStatusBadge extends StatelessWidget {
  final String label;
  final Color color;

  const SemanticStatusBadge({
    super.key,
    required this.label,
    required this.color,
  });

  factory SemanticStatusBadge.forStatus(String rawStatus) {
    final normalized = rawStatus.trim().toLowerCase();
    final color = switch (normalized) {
      'paid' ||
      'completed' ||
      'processed' ||
      'received' ||
      'accepted' ||
      'delivered' ||
      'active' =>
        AppColors.success,
      'issued' || 'sent' || 'converted' || 'in_progress' => AppColors.info,
      'partially_paid' ||
      'partial' ||
      'pending' ||
      'draft' =>
        AppColors.warning,
      'cancelled' ||
      'rejected' ||
      'void' ||
      'overdue' ||
      'expired' =>
        AppColors.error,
      _ => AppColors.lightTextMuted,
    };
    final pretty = rawStatus.replaceAll('_', ' ').trim();
    final titleCased = pretty.isEmpty
        ? '-'
        : pretty
            .split(' ')
            .map(
                (w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
            .join(' ');
    return SemanticStatusBadge(label: titleCased, color: color);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: AppRadius.pillAll,
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: color,
            ),
      ),
    );
  }
}
