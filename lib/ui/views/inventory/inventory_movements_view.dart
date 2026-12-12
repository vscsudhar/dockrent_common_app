import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/inventory/inventory_viewmodel.dart';
import 'package:dockrent_app/ui/views/inventory/models/stock_movement_model.dart';
import 'package:dockrent_app/ui/widgets/responsive_data_view.dart';
import 'package:flutter/material.dart';

class InventoryMovementsView extends StatelessWidget {
  final InventoryViewModel viewModel;
  final TextEditingController searchController;

  const InventoryMovementsView({
    super.key,
    required this.viewModel,
    required this.searchController,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildFilters(context),
        verticalSpaceMedium,
        ResponsiveDataView<StockMovementModel>(
          items: viewModel.movements,
          isLoading: viewModel.isLoadingMovements,
          errorMessage: viewModel.movementsError,
          onRetry: () => viewModel.loadMovements(force: true),
          emptyTitle: viewModel.hasMovementFilters
              ? 'No matching movements'
              : 'No stock movements yet',
          emptyMessage: viewModel.hasMovementFilters
              ? 'Try adjusting your search or movement type filter.'
              : 'Stock movements will appear here when opening stock or adjustments are recorded.',
          emptyAction: viewModel.hasMovementFilters
              ? OutlinedButton(
                  onPressed: () {
                    searchController.clear();
                    viewModel.clearMovementFilters();
                  },
                  child: const Text('Clear Filters'),
                )
              : null,
          currentPage: viewModel.movementsPage,
          lastPage: viewModel.movementsLastPage,
          total: viewModel.movementsTotal,
          onPageChanged: (page) =>
              viewModel.loadMovements(page: page, force: true),
          columns: const [
            DataColumn(label: Text('Date')),
            DataColumn(label: Text('Product')),
            DataColumn(label: Text('Type')),
            DataColumn(label: Text('In')),
            DataColumn(label: Text('Out')),
            DataColumn(label: Text('Balance')),
            DataColumn(label: Text('Unit Cost')),
            DataColumn(label: Text('Reference')),
            DataColumn(label: Text('Notes')),
          ],
          rowBuilder: (m) {
            final dateText = m.createdAt != null
                ? m.createdAt!.toLocal().toString().split('.').first
                : '—';
            return DataRow(
              cells: [
                DataCell(Text(dateText)),
                DataCell(
                  Text(
                    m.product != null
                        ? '${m.product!.name} (${m.product!.productCode})'
                        : '#${m.productId}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                DataCell(Text(m.movementTypeLabel)),
                DataCell(Text(m.formattedQuantityIn)),
                DataCell(Text(m.formattedQuantityOut)),
                DataCell(Text(m.formattedBalanceAfter)),
                DataCell(Text(m.formattedUnitCost)),
                DataCell(Text(m.referenceLabel)),
                DataCell(Text(m.notes ?? '—')),
              ],
            );
          },
          mobileCardBuilder: (m) {
            final dateText = m.createdAt != null
                ? m.createdAt!.toLocal().toString().split('.').first
                : '—';
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            m.product?.name ?? 'Product #${m.productId}',
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        Text(
                          m.quantityIn > 0
                              ? '+${m.formattedQuantityIn}'
                              : '-${m.formattedQuantityOut}',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: m.quantityIn > 0
                                ? colorScheme.primary
                                : colorScheme.error,
                          ),
                        ),
                      ],
                    ),
                    verticalSpaceTiny,
                    Text(
                      '${m.movementTypeLabel} • $dateText',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    verticalSpaceSmall,
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        Text('Balance: ${m.formattedBalanceAfter}'),
                        Text('Cost: ${m.formattedUnitCost}'),
                        Text('Ref: ${m.referenceLabel}'),
                      ],
                    ),
                    if (m.notes != null && m.notes!.isNotEmpty) ...[
                      verticalSpaceTiny,
                      Text(m.notes!, style: theme.textTheme.bodySmall),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildFilters(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = AppBreakpoints.isMobile(constraints.maxWidth);
        final searchWidth = isMobile ? constraints.maxWidth : 240.0;
        final filterWidth = isMobile ? constraints.maxWidth : 200.0;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: searchWidth,
              child: TextField(
                controller: searchController,
                onChanged: viewModel.onMovementSearchChanged,
                decoration: InputDecoration(
                  hintText: 'Search product or notes...',
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                  suffixIcon: viewModel.movementSearchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            searchController.clear();
                            viewModel.onMovementSearchChanged('');
                          },
                        )
                      : null,
                ),
              ),
            ),
            SizedBox(
              width: filterWidth,
              child: DropdownButtonFormField<String?>(
                initialValue: viewModel.movementTypeFilter,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Movement Type',
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('All'),
                  ),
                  ...StockMovementModel.allowedTypes.map(
                    (type) => DropdownMenuItem<String?>(
                      value: type,
                      child: Text(type),
                    ),
                  ),
                ],
                onChanged: (value) => viewModel.setMovementTypeFilter(value),
              ),
            ),
            if (viewModel.hasMovementFilters)
              OutlinedButton.icon(
                onPressed: () {
                  searchController.clear();
                  viewModel.clearMovementFilters();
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
