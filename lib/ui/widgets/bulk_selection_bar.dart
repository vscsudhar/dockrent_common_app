import 'package:dockrent_app/ui/common/app_colors.dart';
import 'package:dockrent_app/ui/common/app_spacing.dart';
import 'package:flutter/material.dart';

/// Floating bulk selection toolbar shown when >= 1 rows are selected.
class BulkSelectionBar extends StatelessWidget {
  final int selectedCount;
  final String itemLabel;
  final bool isBusy;
  final VoidCallback onClear;
  final VoidCallback? onSelectAllPage;
  final VoidCallback onBulkPrint;
  final VoidCallback onBulkDownloadPdf;
  final VoidCallback onBulkDelete;

  const BulkSelectionBar({
    super.key,
    required this.selectedCount,
    required this.itemLabel,
    required this.onClear,
    required this.onBulkPrint,
    required this.onBulkDownloadPdf,
    required this.onBulkDelete,
    this.onSelectAllPage,
    this.isBusy = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      child: selectedCount <= 0
          ? const SizedBox.shrink()
          : Container(
              key: const ValueKey('bulk-selection-bar'),
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: 0.08),
                borderRadius: AppRadius.mdAll,
                border: Border.all(color: cs.primary.withValues(alpha: 0.28)),
              ),
              child: Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: cs.primary,
                          borderRadius: AppRadius.pillAll,
                        ),
                        child: Text(
                          '$selectedCount selected',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        itemLabel,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (onSelectAllPage != null) ...[
                        const SizedBox(width: 6),
                        TextButton(
                          onPressed: isBusy ? null : onSelectAllPage,
                          child: const Text('Select Page'),
                        ),
                      ],
                      TextButton(
                        onPressed: isBusy ? null : onClear,
                        child: const Text('Clear'),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: isBusy ? null : onBulkPrint,
                        icon: const Icon(Icons.print_outlined, size: 17),
                        label: const Text('Bulk Print'),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: isBusy ? null : onBulkDownloadPdf,
                        icon:
                            const Icon(Icons.picture_as_pdf_outlined, size: 17),
                        label: const Text('Bulk PDF'),
                      ),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.error,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: isBusy ? null : onBulkDelete,
                        icon:
                            const Icon(Icons.delete_outline_rounded, size: 17),
                        label: const Text('Bulk Delete'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }
}
