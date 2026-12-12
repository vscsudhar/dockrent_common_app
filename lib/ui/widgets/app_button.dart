import 'package:dockrent_app/ui/common/app_colors.dart';
import 'package:dockrent_app/ui/common/app_spacing.dart';
import 'package:flutter/material.dart';

enum AppButtonVariant { primary, secondary, outline, danger, ghost }

/// Reusable SaaS button with loading state and subtle press feedback.
class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final AppButtonVariant variant;
  final bool isLoading;
  final bool expanded;

  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = AppButtonVariant.primary,
    this.isLoading = false,
    this.expanded = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final effectiveOnPressed = isLoading ? null : onPressed;

    final content = isLoading
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: variant == AppButtonVariant.outline ||
                          variant == AppButtonVariant.ghost
                      ? cs.primary
                      : Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              Text(label),
            ],
          )
        : (icon != null
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 18),
                  const SizedBox(width: 8),
                  Text(label),
                ],
              )
            : Text(label));

    Widget btn = switch (variant) {
      AppButtonVariant.primary => FilledButton(
          onPressed: effectiveOnPressed,
          child: content,
        ),
      AppButtonVariant.secondary => FilledButton.tonal(
          onPressed: effectiveOnPressed,
          child: content,
        ),
      AppButtonVariant.outline => OutlinedButton(
          onPressed: effectiveOnPressed,
          child: content,
        ),
      AppButtonVariant.danger => FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.error,
            foregroundColor: Colors.white,
          ),
          onPressed: effectiveOnPressed,
          child: content,
        ),
      AppButtonVariant.ghost => TextButton(
          onPressed: effectiveOnPressed,
          child: content,
        ),
    };

    if (expanded) {
      btn = SizedBox(width: double.infinity, child: btn);
    }

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 140),
      opacity: effectiveOnPressed == null && !isLoading ? 0.6 : 1.0,
      child: ClipRRect(
        borderRadius: AppRadius.mdAll,
        child: btn,
      ),
    );
  }
}
