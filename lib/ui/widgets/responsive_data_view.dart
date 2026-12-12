import 'package:dockrent_app/ui/common/app_colors.dart';
import 'package:dockrent_app/ui/common/app_spacing.dart';
import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/widgets/app_card.dart';
import 'package:dockrent_app/ui/widgets/state_views.dart';
import 'package:flutter/material.dart';

class ResponsiveDataView<T> extends StatelessWidget {
  final List<T> items;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback? onRetry;
  final String emptyTitle;
  final String? emptyMessage;
  final Widget? emptyAction;
  final List<DataColumn> columns;
  final DataRow Function(T item) rowBuilder;
  final Widget Function(T item) mobileCardBuilder;
  final int currentPage;
  final int lastPage;
  final int total;
  final ValueChanged<int>? onPageChanged;

  const ResponsiveDataView({
    super.key,
    required this.items,
    required this.columns,
    required this.rowBuilder,
    required this.mobileCardBuilder,
    this.isLoading = false,
    this.errorMessage,
    this.onRetry,
    this.emptyTitle = 'No records found',
    this.emptyMessage,
    this.emptyAction,
    this.currentPage = 1,
    this.lastPage = 1,
    this.total = 0,
    this.onPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading && items.isEmpty) {
      return const AppCard(
        padding: EdgeInsets.all(16),
        child: AppSkeletonLoader(rows: 6, height: 46),
      );
    }

    if (errorMessage != null && items.isEmpty) {
      return AppCard(
        child: ErrorStateView(message: errorMessage!, onRetry: onRetry),
      );
    }

    if (items.isEmpty) {
      return AppCard(
        child: EmptyStateView(
          title: emptyTitle,
          message: emptyMessage,
          action: emptyAction,
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = AppBreakpoints.isMobile(constraints.maxWidth);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isLoading)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ClipRRect(
                  borderRadius: AppRadius.pillAll,
                  child: const LinearProgressIndicator(minHeight: 3),
                ),
              ),
            if (isMobile)
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: items.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AppSpacing.xs),
                itemBuilder: (context, index) =>
                    mobileCardBuilder(items[index]),
              )
            else
              AppCard(
                padding: EdgeInsets.zero,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minWidth: constraints.maxWidth - 2,
                    ),
                    child: DataTable(
                      showCheckboxColumn: false,
                      columns: columns,
                      rows: items.map(rowBuilder).toList(),
                    ),
                  ),
                ),
              ),
            if (lastPage > 1 && onPageChanged != null) ...[
              const SizedBox(height: AppSpacing.sm),
              _PaginationBar(
                currentPage: currentPage,
                lastPage: lastPage,
                total: total,
                onPageChanged: onPageChanged!,
              ),
            ],
          ],
        );
      },
    );
  }
}

class _PaginationBar extends StatelessWidget {
  final int currentPage;
  final int lastPage;
  final int total;
  final ValueChanged<int> onPageChanged;

  const _PaginationBar({
    required this.currentPage,
    required this.lastPage,
    required this.total,
    required this.onPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface(context),
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.border(context)),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          Text(
            'Page $currentPage of $lastPage • $total total records',
            style: theme.textTheme.bodySmall?.copyWith(
              color: cs.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton.icon(
                onPressed: currentPage > 1
                    ? () => onPageChanged(currentPage - 1)
                    : null,
                icon: const Icon(Icons.chevron_left_rounded, size: 18),
                label: const Text('Previous'),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: currentPage < lastPage
                    ? () => onPageChanged(currentPage + 1)
                    : null,
                icon: const Icon(Icons.chevron_right_rounded, size: 18),
                label: const Text('Next'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
