import 'package:dockrent_app/ui/common/app_colors.dart';
import 'package:dockrent_app/ui/common/app_spacing.dart';
import 'package:flutter/material.dart';

enum AppToastTone { success, error, warning, info }

/// Clean floating toast notifications built on ScaffoldMessenger.
abstract final class AppToast {
  static void success(BuildContext context, String message) =>
      show(context, message: message, tone: AppToastTone.success);

  static void error(BuildContext context, String message) =>
      show(context, message: message, tone: AppToastTone.error);

  static void warning(BuildContext context, String message) =>
      show(context, message: message, tone: AppToastTone.warning);

  static void info(BuildContext context, String message) =>
      show(context, message: message, tone: AppToastTone.info);

  static void show(
    BuildContext context, {
    required String message,
    AppToastTone tone = AppToastTone.info,
    Duration duration = const Duration(seconds: 3),
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    final (IconData icon, Color accent) = switch (tone) {
      AppToastTone.success => (Icons.check_circle_rounded, AppColors.success),
      AppToastTone.error => (Icons.error_rounded, AppColors.error),
      AppToastTone.warning => (Icons.warning_rounded, AppColors.warning),
      AppToastTone.info => (Icons.info_rounded, AppColors.info),
    };

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: duration,
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.isDark(context)
              ? AppColors.darkSurfaceSubtle
              : const Color(0xFF0F172A),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.mdAll,
            side: BorderSide(color: accent.withValues(alpha: 0.35)),
          ),
          content: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: accent, size: 17),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                    fontSize: 13.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }
}
