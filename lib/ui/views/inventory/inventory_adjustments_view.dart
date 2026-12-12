import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/inventory/inventory_viewmodel.dart';
import 'package:dockrent_app/ui/views/inventory/models/inventory_adjustment_model.dart';
import 'package:dockrent_app/ui/widgets/confirm_delete_dialog.dart';
import 'package:dockrent_app/ui/widgets/responsive_data_view.dart';
import 'package:flutter/material.dart';

class InventoryAdjustmentsView extends StatelessWidget {
  final InventoryViewModel viewModel;
  final TextEditingController searchController;

  const InventoryAdjustmentsView({
    super.key,
    required this.viewModel,
    required this.searchController,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    Future<void> handleCancel(InventoryAdjustmentModel adjustment) async {
      final confirmed = await ConfirmDeleteDialog.show(
        context,
        title: 'Cancel Adjustment',
        message:
            'Cancel "${adjustment.adjustmentNumber}"? This will create compensating stock movements.',
        confirmLabel: 'Cancel Adjustment',
      );
      if (!confirmed) return;

      final error = await viewModel.cancelAdjustment(adjustment);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error ?? 'Adjustment cancelled.')),
      );
    }

    Future<void> showDetail(InventoryAdjustmentModel adjustment) async {
      await showDialog<void>(
        context: context,
        builder: (ctx) => Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640, maxHeight: 760),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Adjustment ${adjustment.adjustmentNumber}',
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  verticalSpaceSmall,
                  Wrap(
                    spacing: 16,
                    runSpacing: 6,
                    children: [
                      Text('Date: ${adjustment.adjustmentDate}'),
                      Text('Type: ${adjustment.adjustmentTypeLabel}'),
                      Text('Status: ${adjustment.statusLabel}'),
                    ],
                  ),
                  verticalSpaceSmall,
                  Text('Reason: ${adjustment.reason}'),
                  if (adjustment.notes != null &&
                      adjustment.notes!.isNotEmpty) ...[
                    verticalSpaceTiny,
                    Text('Notes: ${adjustment.notes}'),
                  ],
                  verticalSpaceMedium,
                  Text('Items', style: theme.textTheme.titleMedium),
                  verticalSpaceSmall,
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: adjustment.items.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, index) {
                        final item = adjustment.items[index];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            item.product?.name ?? 'Product #${item.productId}',
                          ),
                          subtitle: item.notes != null && item.notes!.isNotEmpty
                              ? Text(item.notes!)
                              : null,
                          trailing: Text(
                            '${item.formattedQuantity} ${item.product?.unit?.shortName ?? ''}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildFilters(context),
        verticalSpaceMedium,
        ResponsiveDataView<InventoryAdjustmentModel>(
          items: viewModel.adjustments,
          isLoading: viewModel.isLoadingAdjustments,
          errorMessage: viewModel.adjustmentsError,
          onRetry: () => viewModel.loadAdjustments(force: true),
          emptyTitle: viewModel.hasAdjustmentFilters
              ? 'No matching adjustments'
              : 'No adjustments yet',
          emptyMessage: viewModel.hasAdjustmentFilters
              ? 'Try adjusting your search or filter selections.'
              : 'Create a stock adjustment to increase or decrease inventory.',
          emptyAction: viewModel.hasAdjustmentFilters
              ? OutlinedButton(
                  onPressed: () {
                    searchController.clear();
                    viewModel.clearAdjustmentFilters();
                  },
                  child: const Text('Clear Filters'),
                )
              : null,
          currentPage: viewModel.adjustmentsPage,
          lastPage: viewModel.adjustmentsLastPage,
          total: viewModel.adjustmentsTotal,
          onPageChanged: (page) =>
              viewModel.loadAdjustments(page: page, force: true),
          columns: const [
            DataColumn(label: Text('Number')),
            DataColumn(label: Text('Date')),
            DataColumn(label: Text('Type')),
            DataColumn(label: Text('Reason')),
            DataColumn(label: Text('Items')),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Actions')),
          ],
          rowBuilder: (adj) => DataRow(
            cells: [
              DataCell(Text(adj.adjustmentNumber)),
              DataCell(Text(adj.adjustmentDate)),
              DataCell(Text(adj.adjustmentTypeLabel)),
              DataCell(Text(adj.reason, overflow: TextOverflow.ellipsis)),
              DataCell(Text('${adj.items.length}')),
              DataCell(_AdjustmentStatusChip(adjustment: adj)),
              DataCell(
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'View Details',
                      onPressed: () => showDetail(adj),
                      icon: const Icon(Icons.visibility_outlined),
                    ),
                    if (adj.isCompleted)
                      IconButton(
                        tooltip: 'Cancel Adjustment',
                        onPressed: viewModel.isMutating
                            ? null
                            : () => handleCancel(adj),
                        icon: Icon(
                          Icons.cancel_outlined,
                          color: colorScheme.error,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          mobileCardBuilder: (adj) => Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          adj.adjustmentNumber,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      _AdjustmentStatusChip(adjustment: adj),
                    ],
                  ),
                  verticalSpaceTiny,
                  Text(
                    '${adj.adjustmentDate} • ${adj.adjustmentTypeLabel} • ${adj.items.length} items',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  verticalSpaceTiny,
                  Text(adj.reason),
                  verticalSpaceSmall,
                  Wrap(
                    spacing: 8,
                    children: [
                      TextButton.icon(
                        onPressed: () => showDetail(adj),
                        icon: const Icon(Icons.visibility_outlined, size: 18),
                        label: const Text('Details'),
                      ),
                      if (adj.isCompleted)
                        TextButton.icon(
                          onPressed: viewModel.isMutating
                              ? null
                              : () => handleCancel(adj),
                          icon: Icon(
                            Icons.cancel_outlined,
                            size: 18,
                            color: colorScheme.error,
                          ),
                          label: Text(
                            'Cancel',
                            style: TextStyle(color: colorScheme.error),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFilters(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = AppBreakpoints.isMobile(constraints.maxWidth);
        final searchWidth = isMobile ? constraints.maxWidth : 240.0;
        final filterWidth = isMobile ? constraints.maxWidth : 175.0;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: searchWidth,
              child: TextField(
                controller: searchController,
                onChanged: viewModel.onAdjustmentSearchChanged,
                decoration: InputDecoration(
                  hintText: 'Search number, reason...',
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                  suffixIcon: viewModel.adjustmentSearchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            searchController.clear();
                            viewModel.onAdjustmentSearchChanged('');
                          },
                        )
                      : null,
                ),
              ),
            ),
            SizedBox(
              width: filterWidth,
              child: DropdownButtonFormField<String?>(
                initialValue: viewModel.adjustmentTypeFilter,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Type',
                  isDense: true,
                ),
                items: const [
                  DropdownMenuItem<String?>(value: null, child: Text('All')),
                  DropdownMenuItem<String?>(
                    value: 'increase',
                    child: Text('Increase'),
                  ),
                  DropdownMenuItem<String?>(
                    value: 'decrease',
                    child: Text('Decrease'),
                  ),
                ],
                onChanged: (value) => viewModel.setAdjustmentTypeFilter(value),
              ),
            ),
            SizedBox(
              width: filterWidth,
              child: DropdownButtonFormField<String?>(
                initialValue: viewModel.adjustmentStatusFilter,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Status',
                  isDense: true,
                ),
                items: const [
                  DropdownMenuItem<String?>(value: null, child: Text('All')),
                  DropdownMenuItem<String?>(
                    value: 'completed',
                    child: Text('Completed'),
                  ),
                  DropdownMenuItem<String?>(
                    value: 'cancelled',
                    child: Text('Cancelled'),
                  ),
                ],
                onChanged: (value) =>
                    viewModel.setAdjustmentStatusFilter(value),
              ),
            ),
            if (viewModel.hasAdjustmentFilters)
              OutlinedButton.icon(
                onPressed: () {
                  searchController.clear();
                  viewModel.clearAdjustmentFilters();
                },
                icon: const Icon(Icons.filter_alt_off_outlined),
                label: const Text('Clear'),
              ),
          ],
        );
      },
    );
  }
}

class _AdjustmentStatusChip extends StatelessWidget {
  final InventoryAdjustmentModel adjustment;

  const _AdjustmentStatusChip({required this.adjustment});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isCancelled = adjustment.isCancelled;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isCancelled
            ? colorScheme.errorContainer
            : colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        adjustment.statusLabel,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: isCancelled
                  ? colorScheme.onErrorContainer
                  : colorScheme.onPrimaryContainer,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}
