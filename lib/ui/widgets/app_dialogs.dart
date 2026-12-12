import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/common/app_colors.dart';
import 'package:dockrent_app/ui/common/app_spacing.dart';
import 'package:flutter/material.dart';

enum AppDialogTone { success, error, warning, info, danger, logout }

/// Centralized, animated SaaS dialog system for DockRent.
abstract final class AppDialogs {
  static Future<T?> _showAnimated<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    bool barrierDismissible = true,
  }) {
    return showGeneralDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: Colors.black.withValues(alpha: 0.48),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (ctx, anim, secondaryAnim) => builder(ctx),
      transitionBuilder: (ctx, anim, secondaryAnim, child) {
        final curved = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  /// 1. Success Dialog
  static Future<void> success(
    BuildContext context, {
    required String title,
    required String message,
    String buttonLabel = 'Done',
  }) {
    return _showAnimated<void>(
      context: context,
      builder: (ctx) => _StatusDialog(
        tone: AppDialogTone.success,
        icon: Icons.check_rounded,
        title: title,
        message: message,
        primaryLabel: buttonLabel,
        onPrimary: () => Navigator.of(ctx).pop(),
      ),
    );
  }

  /// 2. Error Dialog
  static Future<void> error(
    BuildContext context, {
    String title = 'Something went wrong',
    required String message,
    String closeLabel = 'Close',
    VoidCallback? onRetry,
    String retryLabel = 'Retry',
  }) {
    return _showAnimated<void>(
      context: context,
      builder: (ctx) => _StatusDialog(
        tone: AppDialogTone.error,
        icon: Icons.error_outline_rounded,
        title: title,
        message: message,
        primaryLabel: onRetry != null ? retryLabel : closeLabel,
        secondaryLabel: onRetry != null ? closeLabel : null,
        onPrimary: () {
          Navigator.of(ctx).pop();
          onRetry?.call();
        },
        onSecondary: onRetry != null ? () => Navigator.of(ctx).pop() : null,
      ),
    );
  }

  /// 3. Warning Dialog
  static Future<bool> warning(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Continue',
    String cancelLabel = 'Cancel',
  }) async {
    final res = await _showAnimated<bool>(
      context: context,
      builder: (ctx) => _StatusDialog(
        tone: AppDialogTone.warning,
        icon: Icons.warning_amber_rounded,
        title: title,
        message: message,
        primaryLabel: confirmLabel,
        secondaryLabel: cancelLabel,
        onPrimary: () => Navigator.of(ctx).pop(true),
        onSecondary: () => Navigator.of(ctx).pop(false),
      ),
    );
    return res == true;
  }

  /// 4. Delete Confirmation Dialog
  static Future<bool> confirmDelete(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Delete',
    String cancelLabel = 'Cancel',
  }) async {
    final res = await _showAnimated<bool>(
      context: context,
      builder: (ctx) => _StatusDialog(
        tone: AppDialogTone.danger,
        icon: Icons.delete_outline_rounded,
        title: title,
        message: message,
        primaryLabel: confirmLabel,
        secondaryLabel: cancelLabel,
        onPrimary: () => Navigator.of(ctx).pop(true),
        onSecondary: () => Navigator.of(ctx).pop(false),
      ),
    );
    return res == true;
  }

  /// 5. Logout Confirmation Dialog
  static Future<bool> confirmLogout(
    BuildContext context, {
    String title = 'Sign out of DockRent?',
    String message =
        'You will be signed out of your current session. Any unsaved changes on open forms will be lost.',
    String confirmLabel = 'Sign out',
    String cancelLabel = 'Stay signed in',
  }) async {
    final res = await _showAnimated<bool>(
      context: context,
      builder: (ctx) => _StatusDialog(
        tone: AppDialogTone.logout,
        icon: Icons.logout_rounded,
        title: title,
        message: message,
        primaryLabel: confirmLabel,
        secondaryLabel: cancelLabel,
        onPrimary: () => Navigator.of(ctx).pop(true),
        onSecondary: () => Navigator.of(ctx).pop(false),
      ),
    );
    return res == true;
  }

  /// 6. Information Dialog
  static Future<void> info(
    BuildContext context, {
    required String title,
    required String message,
    String buttonLabel = 'Got it',
  }) {
    return _showAnimated<void>(
      context: context,
      builder: (ctx) => _StatusDialog(
        tone: AppDialogTone.info,
        icon: Icons.info_outline_rounded,
        title: title,
        message: message,
        primaryLabel: buttonLabel,
        onPrimary: () => Navigator.of(ctx).pop(),
      ),
    );
  }

  /// 7. Loading Dialog
  static Future<void> showLoading(
    BuildContext context, {
    String message = 'Please wait...',
  }) {
    return _showAnimated<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: 240,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
              decoration: BoxDecoration(
                color: AppColors.surface(context),
                borderRadius: AppRadius.xlAll,
                border: Border.all(color: AppColors.border(context)),
                boxShadow: AppShadows.elevated(context),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 34,
                    height: 34,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static void hideLoading(BuildContext context) {
    final nav = Navigator.of(context, rootNavigator: true);
    if (nav.canPop()) nav.pop();
  }

  /// 9. Selection Dialog (searchable)
  static Future<T?> select<T>(
    BuildContext context, {
    required String title,
    String? subtitle,
    required List<AppSelectOption<T>> options,
    T? selectedValue,
    String searchHint = 'Search...',
  }) {
    return _showAnimated<T>(
      context: context,
      builder: (ctx) => _SelectionDialog<T>(
        title: title,
        subtitle: subtitle,
        options: options,
        selectedValue: selectedValue,
        searchHint: searchHint,
      ),
    );
  }

  /// 10. API Error Dialog
  static Future<void> apiError(
    BuildContext context, {
    required Object error,
    String title = 'Request Failed',
    VoidCallback? onRetry,
  }) {
    final msg = error is ApiException
        ? error.message
        : error.toString().replaceFirst('Exception: ', '');
    return AppDialogs.error(
      context,
      title: title,
      message: msg.isEmpty ? 'An unexpected server error occurred.' : msg,
      onRetry: onRetry,
    );
  }

  /// 11. Bulk Delete Confirmation Dialog
  static Future<bool> confirmBulkDelete(
    BuildContext context, {
    required int count,
    required String itemLabel,
  }) {
    return confirmDelete(
      context,
      title: 'Delete $count $itemLabel?',
      message:
          'You are about to delete $count selected $itemLabel. Only eligible draft/deletable records will be removed, and this cannot be undone.',
      confirmLabel: 'Delete $count Selected',
    );
  }

  /// 12. Download Confirmation Dialog
  static Future<bool> confirmDownload(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Download PDF',
  }) async {
    final res = await _showAnimated<bool>(
      context: context,
      builder: (ctx) => _StatusDialog(
        tone: AppDialogTone.info,
        icon: Icons.download_rounded,
        title: title,
        message: message,
        primaryLabel: confirmLabel,
        secondaryLabel: 'Cancel',
        onPrimary: () => Navigator.of(ctx).pop(true),
        onSecondary: () => Navigator.of(ctx).pop(false),
      ),
    );
    return res == true;
  }
}

class AppSelectOption<T> {
  final T value;
  final String label;
  final String? subtitle;
  final IconData? icon;

  const AppSelectOption({
    required this.value,
    required this.label,
    this.subtitle,
    this.icon,
  });
}

/// 8. Custom Form Dialog wrapper with premium header, scrollable content, and footer.
class AppFormDialog extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final Widget child;
  final List<Widget>? actions;
  final double maxWidth;

  const AppFormDialog({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.icon = Icons.edit_note_rounded,
    this.actions,
    this.maxWidth = 580,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.xlAll,
        side: BorderSide(color: AppColors.border(context)),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth,
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 18, 12, 16),
              decoration: BoxDecoration(
                color: AppColors.surfaceSubtle(context).withValues(alpha: 0.5),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.xl),
                ),
                border: Border(
                  bottom: BorderSide(color: AppColors.border(context)),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: cs.primary.withValues(alpha: 0.12),
                      borderRadius: AppRadius.mdAll,
                    ),
                    child: Icon(icon, color: cs.primary, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (subtitle != null && subtitle!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: child,
              ),
            ),
            if (actions != null && actions!.isNotEmpty)
              Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: AppColors.border(context)),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    for (int i = 0; i < actions!.length; i++) ...[
                      if (i > 0) const SizedBox(width: 10),
                      actions![i],
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatusDialog extends StatelessWidget {
  final AppDialogTone tone;
  final IconData icon;
  final String title;
  final String message;
  final String primaryLabel;
  final String? secondaryLabel;
  final VoidCallback onPrimary;
  final VoidCallback? onSecondary;

  const _StatusDialog({
    required this.tone,
    required this.icon,
    required this.title,
    required this.message,
    required this.primaryLabel,
    required this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
  });

  (Color accent, Color softBg) _palette(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final cs = Theme.of(context).colorScheme;
    switch (tone) {
      case AppDialogTone.success:
        return (
          AppColors.success,
          isDark ? AppColors.successDarkSoft : AppColors.successSoft,
        );
      case AppDialogTone.error:
      case AppDialogTone.danger:
      case AppDialogTone.logout:
        return (
          AppColors.error,
          isDark ? AppColors.errorDarkSoft : AppColors.errorSoft,
        );
      case AppDialogTone.warning:
        return (
          AppColors.warning,
          isDark ? AppColors.warningDarkSoft : AppColors.warningSoft,
        );
      case AppDialogTone.info:
        return (
          cs.primary,
          cs.primaryContainer.withValues(alpha: isDark ? 0.4 : 0.6),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final (accent, softBg) = _palette(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Material(
          color: Colors.transparent,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.surface(context),
              borderRadius: AppRadius.xlAll,
              border: Border.all(color: AppColors.border(context)),
              boxShadow: AppShadows.elevated(context),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: softBg,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: accent.withValues(alpha: 0.28),
                      width: 1.5,
                    ),
                  ),
                  child: Icon(icon, color: accent, size: 28),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    if (secondaryLabel != null) ...[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: onSecondary,
                          child: Text(secondaryLabel!),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: (tone == AppDialogTone.danger ||
                                  tone == AppDialogTone.error ||
                                  tone == AppDialogTone.logout)
                              ? AppColors.error
                              : accent,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: onPrimary,
                        child: Text(primaryLabel),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectionDialog<T> extends StatefulWidget {
  final String title;
  final String? subtitle;
  final List<AppSelectOption<T>> options;
  final T? selectedValue;
  final String searchHint;

  const _SelectionDialog({
    required this.title,
    required this.options,
    required this.searchHint,
    this.subtitle,
    this.selectedValue,
  });

  @override
  State<_SelectionDialog<T>> createState() => _SelectionDialogState<T>();
}

class _SelectionDialogState<T> extends State<_SelectionDialog<T>> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final filtered = widget.options.where((opt) {
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return opt.label.toLowerCase().contains(q) ||
          (opt.subtitle?.toLowerCase().contains(q) ?? false);
    }).toList();

    return AppFormDialog(
      title: widget.title,
      subtitle: widget.subtitle,
      icon: Icons.checklist_rounded,
      maxWidth: 460,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            autofocus: true,
            onChanged: (v) => setState(() => _query = v.trim()),
            decoration: InputDecoration(
              hintText: widget.searchHint,
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
            ),
          ),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Text(
                'No matching items found.',
                style: TextStyle(color: cs.onSurfaceVariant),
              ),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 320),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: filtered.length,
                separatorBuilder: (_, __) => const SizedBox(height: 4),
                itemBuilder: (ctx, i) {
                  final item = filtered[i];
                  final selected = item.value == widget.selectedValue;
                  return ListTile(
                    selected: selected,
                    selectedTileColor:
                        cs.primaryContainer.withValues(alpha: 0.45),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadius.mdAll,
                    ),
                    leading: item.icon != null
                        ? Icon(
                            item.icon,
                            color: selected ? cs.primary : cs.onSurfaceVariant,
                          )
                        : null,
                    title: Text(
                      item.label,
                      style: TextStyle(
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                    subtitle:
                        item.subtitle != null ? Text(item.subtitle!) : null,
                    trailing: selected
                        ? Icon(Icons.check_circle_rounded, color: cs.primary)
                        : null,
                    onTap: () => Navigator.of(context).pop(item.value),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
