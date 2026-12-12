import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/inventory/inventory_viewmodel.dart';
import 'package:dockrent_app/ui/views/inventory/models/inventory_stock_model.dart';
import 'package:dockrent_app/ui/widgets/responsive_data_view.dart';
import 'package:flutter/material.dart';

class InventoryStockView extends StatelessWidget {
  final InventoryViewModel viewModel;
  final TextEditingController searchController;
  final ValueChanged<InventoryStockModel> onOpenDetail;

  const InventoryStockView({
    super.key,
    required this.viewModel,
    required this.searchController,
    required this.onOpenDetail,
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
        ResponsiveDataView<InventoryStockModel>(
          items: viewModel.stockItems,
          isLoading: viewModel.isLoadingStock,
          errorMessage: viewModel.stockError,
          onRetry: () => viewModel.loadStock(force: true),
          emptyTitle: viewModel.hasStockFilters
              ? 'No matching stock items'
              : 'No tracked products yet',
          emptyMessage: viewModel.hasStockFilters
              ? 'Try adjusting your search or filter selections.'
              : 'Products with inventory tracking enabled will appear here.',
          emptyAction: viewModel.hasStockFilters
              ? OutlinedButton(
                  onPressed: () {
                    searchController.clear();
                    viewModel.clearStockFilters();
                  },
                  child: const Text('Clear Filters'),
                )
              : null,
          currentPage: viewModel.stockPage,
          lastPage: viewModel.stockLastPage,
          total: viewModel.stockTotal,
          onPageChanged: (page) => viewModel.loadStock(page: page, force: true),
          columns: const [
            DataColumn(label: Text('Code')),
            DataColumn(label: Text('Product')),
            DataColumn(label: Text('Category')),
            DataColumn(label: Text('Brand')),
            DataColumn(label: Text('Unit')),
            DataColumn(label: Text('Current Stock')),
            DataColumn(label: Text('Min Stock')),
            DataColumn(label: Text('Selling Price')),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Actions')),
          ],
          rowBuilder: (item) => DataRow(
            cells: [
              DataCell(Text(item.productCode)),
              DataCell(
                Text(
                  item.name,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              DataCell(Text(item.category?.name ?? '—')),
              DataCell(Text(item.brand?.name ?? '—')),
              DataCell(Text(item.unit?.shortName ?? item.unit?.name ?? '—')),
              DataCell(Text(item.formattedCurrentStock)),
              DataCell(Text(item.formattedMinimumStock)),
              DataCell(Text(item.formattedSellingPrice)),
              DataCell(_StockStatusChip(item: item)),
              DataCell(
                IconButton(
                  tooltip: 'View Stock Details',
                  onPressed: () => onOpenDetail(item),
                  icon: const Icon(Icons.visibility_outlined),
                ),
              ),
            ],
          ),
          mobileCardBuilder: (item) => Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => onOpenDetail(item),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.name,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        _StockStatusChip(item: item),
                      ],
                    ),
                    verticalSpaceTiny,
                    Text(
                      '${item.productCode} • ${item.unit?.shortName ?? ''}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    verticalSpaceSmall,
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        if (item.category != null)
                          Text('Category: ${item.category!.name}'),
                        if (item.brand != null)
                          Text('Brand: ${item.brand!.name}'),
                        Text('Stock: ${item.formattedCurrentStock}'),
                        Text('Min: ${item.formattedMinimumStock}'),
                        Text('Price: ${item.formattedSellingPrice}'),
                      ],
                    ),
                    verticalSpaceSmall,
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => onOpenDetail(item),
                        icon: const Icon(Icons.visibility_outlined, size: 18),
                        label: const Text('Details'),
                      ),
                    ),
                  ],
                ),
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
                onChanged: viewModel.onStockSearchChanged,
                decoration: InputDecoration(
                  hintText: 'Search product, code, barcode...',
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                  suffixIcon: viewModel.stockSearchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            searchController.clear();
                            viewModel.onStockSearchChanged('');
                          },
                        )
                      : null,
                ),
              ),
            ),
            SizedBox(
              width: filterWidth,
              child: DropdownButtonFormField<int?>(
                initialValue: viewModel.categoryIdFilter,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem<int?>(value: null, child: Text('All')),
                  ...viewModel.categories.map(
                    (c) => DropdownMenuItem<int?>(
                      value: c.id,
                      child: Text(c.name, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
                onChanged: (value) => viewModel.setCategoryIdFilter(value),
              ),
            ),
            SizedBox(
              width: filterWidth,
              child: DropdownButtonFormField<int?>(
                initialValue: viewModel.brandIdFilter,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Brand',
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem<int?>(value: null, child: Text('All')),
                  ...viewModel.brands.map(
                    (b) => DropdownMenuItem<int?>(
                      value: b.id,
                      child: Text(b.name, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
                onChanged: (value) => viewModel.setBrandIdFilter(value),
              ),
            ),
            FilterChip(
              label: const Text('Low Stock'),
              selected: viewModel.lowStockOnly,
              onSelected: (selected) => viewModel.setLowStockOnly(selected),
            ),
            FilterChip(
              label: const Text('Out of Stock'),
              selected: viewModel.outOfStockOnly,
              onSelected: (selected) => viewModel.setOutOfStockOnly(selected),
            ),
            if (viewModel.hasStockFilters)
              OutlinedButton.icon(
                onPressed: () {
                  searchController.clear();
                  viewModel.clearStockFilters();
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

class _StockStatusChip extends StatelessWidget {
  final InventoryStockModel item;

  const _StockStatusChip({required this.item});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final Color bg;
    final Color fg;

    if (item.isOutOfStock) {
      bg = colorScheme.errorContainer;
      fg = colorScheme.onErrorContainer;
    } else if (item.isLowStock) {
      bg = colorScheme.tertiaryContainer;
      fg = colorScheme.onTertiaryContainer;
    } else {
      bg = colorScheme.primaryContainer;
      fg = colorScheme.onPrimaryContainer;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        item.stockStatusLabel,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}
