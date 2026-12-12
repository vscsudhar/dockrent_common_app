import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/products/models/product_model.dart';
import 'package:dockrent_app/ui/views/products/product_form_view.dart';
import 'package:dockrent_app/ui/views/products/products_viewmodel.dart';
import 'package:dockrent_app/ui/widgets/app_shell.dart';
import 'package:dockrent_app/ui/widgets/confirm_delete_dialog.dart';
import 'package:dockrent_app/ui/widgets/responsive_data_view.dart';
import 'package:dockrent_app/ui/widgets/responsive_page_header.dart';
import 'package:dockrent_app/ui/widgets/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';

class ProductsView extends StatefulWidget {
  const ProductsView({super.key});

  @override
  State<ProductsView> createState() => _ProductsViewState();
}

class _ProductsViewState extends State<ProductsView> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ViewModelBuilder<ProductsViewModel>.reactive(
      viewModelBuilder: () => ProductsViewModel(),
      onViewModelReady: (vm) => vm.init(),
      builder: (context, viewModel, _) {
        Future<void> openForm({ProductModel? product}) async {
          await viewModel.loadMasterOptions();
          if (!context.mounted) return;
          final saved = await ProductFormView.show(
            context,
            product: product,
            categories: viewModel.categories,
            brands: viewModel.brands,
            units: viewModel.units,
            taxRates: viewModel.taxRates,
            onSave: viewModel.saveProduct,
          );
          if (saved && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  product == null ? 'Product created.' : 'Product updated.',
                ),
              ),
            );
          }
        }

        Future<void> handleDelete(ProductModel product) async {
          final confirmed = await ConfirmDeleteDialog.show(
            context,
            title: 'Delete Product',
            message:
                'Are you sure you want to delete "${product.name} (${product.productCode})"?',
          );
          if (!confirmed) return;

          final error = await viewModel.deleteProduct(product);
          if (!context.mounted) return;

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error ?? 'Product deleted.')),
          );
        }

        Future<void> handleToggleStatus(ProductModel product) async {
          final error = await viewModel.toggleStatus(product);
          if (!context.mounted) return;

          if (error != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(error)),
            );
          }
        }

        return AppShell(
          activeKey: 'products',
          title: 'Products',
          onCompanyChanged: () async {
            _searchController.clear();
            await viewModel.onCompanyChanged();
          },
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Products',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                verticalSpaceTiny,
                ResponsivePageHeader(
                  title: 'Products',
                  subtitle:
                      'Manage products, services, pricing, and stock settings',
                  actions: [
                    FilledButton.icon(
                      onPressed: viewModel.isMutating ? null : () => openForm(),
                      icon: const Icon(Icons.add),
                      label: const Text('Add Product'),
                    ),
                  ],
                ),
                verticalSpaceMedium,
                _buildFilters(context, viewModel),
                verticalSpaceMedium,
                ResponsiveDataView<ProductModel>(
                  items: viewModel.products,
                  isLoading: viewModel.isLoading,
                  errorMessage: viewModel.errorMessage,
                  onRetry: () => viewModel.loadProducts(force: true),
                  emptyTitle: viewModel.hasActiveFilters
                      ? 'No matching products'
                      : 'No products yet',
                  emptyMessage: viewModel.hasActiveFilters
                      ? 'Try adjusting your search or filter selections.'
                      : 'Create your first product or service to get started.',
                  emptyAction: viewModel.hasActiveFilters
                      ? OutlinedButton(
                          onPressed: () {
                            _searchController.clear();
                            viewModel.clearFilters();
                          },
                          child: const Text('Clear Filters'),
                        )
                      : FilledButton.icon(
                          onPressed: () => openForm(),
                          icon: const Icon(Icons.add),
                          label: const Text('Add Product'),
                        ),
                  currentPage: viewModel.currentPage,
                  lastPage: viewModel.lastPage,
                  total: viewModel.total,
                  onPageChanged: (page) =>
                      viewModel.loadProducts(page: page, force: true),
                  columns: const [
                    DataColumn(label: Text('Code')),
                    DataColumn(label: Text('Name')),
                    DataColumn(label: Text('Type')),
                    DataColumn(label: Text('Category')),
                    DataColumn(label: Text('Brand')),
                    DataColumn(label: Text('Unit')),
                    DataColumn(label: Text('Selling Price')),
                    DataColumn(label: Text('Stock')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rowBuilder: (product) => DataRow(
                    cells: [
                      DataCell(Text(product.productCode)),
                      DataCell(
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (product.barcode != null &&
                                product.barcode!.isNotEmpty)
                              Text(
                                product.barcode!,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                      DataCell(Text(product.productTypeLabel)),
                      DataCell(Text(product.category?.name ?? '—')),
                      DataCell(Text(product.brand?.name ?? '—')),
                      DataCell(
                        Text(product.unit?.shortName ??
                            product.unit?.name ??
                            '—'),
                      ),
                      DataCell(Text(product.formattedSellingPrice)),
                      DataCell(
                        Text(
                            product.trackInventory ? 'Tracked' : 'Not Tracked'),
                      ),
                      DataCell(StatusBadge(isActive: product.isActive)),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Edit',
                              onPressed: viewModel.isMutating
                                  ? null
                                  : () => openForm(product: product),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                            IconButton(
                              tooltip:
                                  product.isActive ? 'Deactivate' : 'Activate',
                              onPressed: viewModel.isMutating
                                  ? null
                                  : () => handleToggleStatus(product),
                              icon: Icon(
                                product.isActive
                                    ? Icons.toggle_on_outlined
                                    : Icons.toggle_off_outlined,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Delete',
                              onPressed: viewModel.isMutating
                                  ? null
                                  : () => handleDelete(product),
                              icon: Icon(
                                Icons.delete_outline,
                                color: colorScheme.error,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  mobileCardBuilder: (product) => Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  product.name,
                                  style: theme.textTheme.titleMedium,
                                ),
                              ),
                              StatusBadge(isActive: product.isActive),
                            ],
                          ),
                          verticalSpaceTiny,
                          Text(
                            '${product.productCode} • ${product.productTypeLabel}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          if (product.barcode != null &&
                              product.barcode!.isNotEmpty) ...[
                            verticalSpaceTiny,
                            Text(
                              'Barcode: ${product.barcode}',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                          verticalSpaceSmall,
                          Wrap(
                            spacing: 12,
                            runSpacing: 4,
                            children: [
                              if (product.category != null)
                                Text('Category: ${product.category!.name}'),
                              if (product.brand != null)
                                Text('Brand: ${product.brand!.name}'),
                              if (product.unit != null)
                                Text('Unit: ${product.unit!.shortName}'),
                              Text('Price: ${product.formattedSellingPrice}'),
                              Text(
                                product.trackInventory
                                    ? 'Stock: Tracked'
                                    : 'Stock: Not Tracked',
                              ),
                            ],
                          ),
                          verticalSpaceSmall,
                          Wrap(
                            spacing: 4,
                            children: [
                              TextButton.icon(
                                onPressed: viewModel.isMutating
                                    ? null
                                    : () => openForm(product: product),
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                label: const Text('Edit'),
                              ),
                              TextButton.icon(
                                onPressed: viewModel.isMutating
                                    ? null
                                    : () => handleToggleStatus(product),
                                icon: Icon(
                                  product.isActive
                                      ? Icons.toggle_off_outlined
                                      : Icons.toggle_on_outlined,
                                  size: 18,
                                ),
                                label: Text(
                                  product.isActive ? 'Deactivate' : 'Activate',
                                ),
                              ),
                              TextButton.icon(
                                onPressed: viewModel.isMutating
                                    ? null
                                    : () => handleDelete(product),
                                icon: Icon(
                                  Icons.delete_outline,
                                  size: 18,
                                  color: colorScheme.error,
                                ),
                                label: Text(
                                  'Delete',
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
            ),
          ),
        );
      },
    );
  }

  Widget _buildFilters(BuildContext context, ProductsViewModel viewModel) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = AppBreakpoints.isMobile(constraints.maxWidth);
        final searchWidth = isMobile ? constraints.maxWidth : 260.0;
        final filterWidth = isMobile ? constraints.maxWidth : 175.0;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: searchWidth,
              child: TextField(
                controller: _searchController,
                onChanged: viewModel.onSearchChanged,
                decoration: InputDecoration(
                  hintText: 'Search name, code, barcode...',
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                  suffixIcon: viewModel.searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            viewModel.onSearchChanged('');
                          },
                        )
                      : null,
                ),
              ),
            ),
            SizedBox(
              width: filterWidth,
              child: DropdownButtonFormField<String?>(
                initialValue: viewModel.productTypeFilter,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Type',
                  isDense: true,
                ),
                items: const [
                  DropdownMenuItem<String?>(value: null, child: Text('All')),
                  DropdownMenuItem<String?>(
                    value: 'product',
                    child: Text('Product'),
                  ),
                  DropdownMenuItem<String?>(
                    value: 'service',
                    child: Text('Service'),
                  ),
                ],
                onChanged: (value) => viewModel.setProductTypeFilter(value),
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
            SizedBox(
              width: filterWidth,
              child: DropdownButtonFormField<bool?>(
                initialValue: viewModel.activeFilter,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Status',
                  isDense: true,
                ),
                items: const [
                  DropdownMenuItem<bool?>(value: null, child: Text('All')),
                  DropdownMenuItem<bool?>(value: true, child: Text('Active')),
                  DropdownMenuItem<bool?>(
                    value: false,
                    child: Text('Inactive'),
                  ),
                ],
                onChanged: (value) => viewModel.setActiveFilter(value),
              ),
            ),
            if (viewModel.hasActiveFilters)
              OutlinedButton.icon(
                onPressed: () {
                  _searchController.clear();
                  viewModel.clearFilters();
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
