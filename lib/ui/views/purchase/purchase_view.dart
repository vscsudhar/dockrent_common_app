import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/purchase/models/purchase_model.dart';
import 'package:dockrent_app/ui/views/purchase/purchase_detail_view.dart';
import 'package:dockrent_app/ui/views/purchase/purchase_form_view.dart';
import 'package:dockrent_app/ui/views/purchase/purchase_viewmodel.dart';
import 'package:dockrent_app/ui/widgets/app_shell.dart';
import 'package:dockrent_app/ui/widgets/confirm_delete_dialog.dart';
import 'package:dockrent_app/ui/widgets/responsive_data_view.dart';
import 'package:dockrent_app/ui/widgets/responsive_page_header.dart';
import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';

class PurchaseView extends StatefulWidget {
  const PurchaseView({super.key});

  @override
  State<PurchaseView> createState() => _PurchaseViewState();
}

class _PurchaseViewState extends State<PurchaseView> {
  final _searchController = TextEditingController();
  final _dateFromController = TextEditingController();
  final _dateToController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    _dateFromController.dispose();
    _dateToController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ViewModelBuilder<PurchaseViewModel>.reactive(
      viewModelBuilder: () => PurchaseViewModel(),
      onViewModelReady: (vm) => vm.init(),
      builder: (context, viewModel, _) {
        Future<void> openForm({PurchaseModel? purchase}) async {
          await viewModel.loadFormOptions();
          if (!context.mounted) return;
          PurchaseModel? detailed = purchase;
          if (purchase != null && purchase.items.isEmpty) {
            detailed = await viewModel.fetchPurchaseDetail(purchase.id);
          }
          if (!context.mounted) return;

          final saved = await PurchaseFormView.show(
            context,
            purchase: detailed,
            vendors: viewModel.vendors,
            products: viewModel.products,
            taxRates: viewModel.taxRates,
            onSave: viewModel.savePurchase,
          );
          if (saved && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  purchase == null ? 'Purchase created.' : 'Purchase updated.',
                ),
              ),
            );
          }
        }

        Future<void> openDetail(PurchaseModel purchase) async {
          await PurchaseDetailView.show(
            context,
            purchaseId: purchase.id,
            onLoad: viewModel.fetchPurchaseDetail,
            onEdit: (p) => openForm(purchase: p),
            onReceive: viewModel.receivePurchase,
            onCancel: viewModel.cancelPurchase,
            onDelete: viewModel.deletePurchase,
          );
        }

        Future<void> handleDelete(PurchaseModel purchase) async {
          final confirmed = await ConfirmDeleteDialog.show(
            context,
            title: 'Delete Purchase',
            message:
                'Are you sure you want to delete draft purchase "${purchase.purchaseNumber}"?',
          );
          if (!confirmed) return;

          final error = await viewModel.deletePurchase(purchase);
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error ?? 'Purchase deleted.')),
          );
        }

        return AppShell(
          activeKey: 'purchase',
          title: 'Purchases',
          onCompanyChanged: () async {
            _searchController.clear();
            _dateFromController.clear();
            _dateToController.clear();
            await viewModel.onCompanyChanged();
          },
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Purchase',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                verticalSpaceTiny,
                ResponsivePageHeader(
                  title: 'Purchases',
                  subtitle:
                      'Create purchase drafts, receive stock, and track bills',
                  actions: [
                    OutlinedButton.icon(
                      onPressed: viewModel.isLoading
                          ? null
                          : () => viewModel.loadPurchases(force: true),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Refresh'),
                    ),
                    FilledButton.icon(
                      onPressed: viewModel.isMutating ? null : () => openForm(),
                      icon: const Icon(Icons.add),
                      label: const Text('New Purchase'),
                    ),
                  ],
                ),
                verticalSpaceMedium,
                _buildFilters(context, viewModel),
                verticalSpaceMedium,
                ResponsiveDataView<PurchaseModel>(
                  items: viewModel.purchases,
                  isLoading: viewModel.isLoading,
                  errorMessage: viewModel.errorMessage,
                  onRetry: () => viewModel.loadPurchases(force: true),
                  emptyTitle: viewModel.hasActiveFilters
                      ? 'No matching purchases'
                      : 'No purchases yet',
                  emptyMessage: viewModel.hasActiveFilters
                      ? 'Try adjusting your search, vendor, status, or date filters.'
                      : 'Create your first purchase draft to get started.',
                  emptyAction: viewModel.hasActiveFilters
                      ? OutlinedButton(
                          onPressed: () {
                            _searchController.clear();
                            _dateFromController.clear();
                            _dateToController.clear();
                            viewModel.clearFilters();
                          },
                          child: const Text('Clear Filters'),
                        )
                      : FilledButton.icon(
                          onPressed: () => openForm(),
                          icon: const Icon(Icons.add),
                          label: const Text('New Purchase'),
                        ),
                  currentPage: viewModel.currentPage,
                  lastPage: viewModel.lastPage,
                  total: viewModel.total,
                  onPageChanged: (page) =>
                      viewModel.loadPurchases(page: page, force: true),
                  columns: const [
                    DataColumn(label: Text('Number')),
                    DataColumn(label: Text('Vendor')),
                    DataColumn(label: Text('Vendor Inv #')),
                    DataColumn(label: Text('Date')),
                    DataColumn(label: Text('Due Date')),
                    DataColumn(label: Text('Grand Total')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rowBuilder: (purchase) => DataRow(
                    cells: [
                      DataCell(Text(purchase.purchaseNumber)),
                      DataCell(
                        Text(
                          purchase.vendor?.name ?? '#${purchase.vendorId}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DataCell(Text(purchase.vendorInvoiceNumber ?? '—')),
                      DataCell(Text(purchase.purchaseDate)),
                      DataCell(Text(purchase.dueDate ?? '—')),
                      DataCell(Text(purchase.formattedGrandTotal)),
                      DataCell(_ListStatusChip(purchase: purchase)),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'View Details',
                              onPressed: () => openDetail(purchase),
                              icon: const Icon(Icons.visibility_outlined),
                            ),
                            if (purchase.isDraft) ...[
                              IconButton(
                                tooltip: 'Edit',
                                onPressed: viewModel.isMutating
                                    ? null
                                    : () => openForm(purchase: purchase),
                                icon: const Icon(Icons.edit_outlined),
                              ),
                              IconButton(
                                tooltip: 'Delete',
                                onPressed: viewModel.isMutating
                                    ? null
                                    : () => handleDelete(purchase),
                                icon: Icon(
                                  Icons.delete_outline,
                                  color: colorScheme.error,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  mobileCardBuilder: (purchase) => Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => openDetail(purchase),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    purchase.purchaseNumber,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                ),
                                _ListStatusChip(purchase: purchase),
                              ],
                            ),
                            verticalSpaceTiny,
                            Text(
                              purchase.vendor?.name ?? '#${purchase.vendorId}',
                              style: theme.textTheme.bodyMedium,
                            ),
                            verticalSpaceTiny,
                            Wrap(
                              spacing: 12,
                              runSpacing: 4,
                              children: [
                                Text('Date: ${purchase.purchaseDate}'),
                                if (purchase.dueDate != null &&
                                    purchase.dueDate!.isNotEmpty)
                                  Text('Due: ${purchase.dueDate}'),
                                if (purchase.vendorInvoiceNumber != null &&
                                    purchase.vendorInvoiceNumber!.isNotEmpty)
                                  Text(
                                    'Inv: ${purchase.vendorInvoiceNumber}',
                                  ),
                                Text('Total: ${purchase.formattedGrandTotal}'),
                              ],
                            ),
                            verticalSpaceSmall,
                            Wrap(
                              spacing: 6,
                              children: [
                                TextButton.icon(
                                  onPressed: () => openDetail(purchase),
                                  icon: const Icon(
                                    Icons.visibility_outlined,
                                    size: 18,
                                  ),
                                  label: const Text('Details'),
                                ),
                                if (purchase.isDraft) ...[
                                  TextButton.icon(
                                    onPressed: viewModel.isMutating
                                        ? null
                                        : () => openForm(purchase: purchase),
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 18,
                                    ),
                                    label: const Text('Edit'),
                                  ),
                                  TextButton.icon(
                                    onPressed: viewModel.isMutating
                                        ? null
                                        : () => handleDelete(purchase),
                                    icon: Icon(
                                      Icons.delete_outline,
                                      size: 18,
                                      color: colorScheme.error,
                                    ),
                                    label: Text(
                                      'Delete',
                                      style: TextStyle(
                                        color: colorScheme.error,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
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

  Widget _buildFilters(BuildContext context, PurchaseViewModel viewModel) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = AppBreakpoints.isMobile(constraints.maxWidth);
        final searchWidth = isMobile ? constraints.maxWidth : 240.0;
        final filterWidth = isMobile ? constraints.maxWidth : 175.0;
        final dateWidth = isMobile ? constraints.maxWidth : 155.0;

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
                  hintText: 'Search purchase # or invoice #...',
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
              child: DropdownButtonFormField<int?>(
                initialValue: viewModel.vendorIdFilter,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Vendor',
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem<int?>(value: null, child: Text('All')),
                  ...viewModel.vendors.map(
                    (v) => DropdownMenuItem<int?>(
                      value: v.id,
                      child: Text(v.name, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
                onChanged: (value) => viewModel.setVendorIdFilter(value),
              ),
            ),
            SizedBox(
              width: filterWidth,
              child: DropdownButtonFormField<String?>(
                initialValue: viewModel.statusFilter,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Status',
                  isDense: true,
                ),
                items: const [
                  DropdownMenuItem<String?>(value: null, child: Text('All')),
                  DropdownMenuItem<String?>(
                    value: 'draft',
                    child: Text('Draft'),
                  ),
                  DropdownMenuItem<String?>(
                    value: 'received',
                    child: Text('Received'),
                  ),
                  DropdownMenuItem<String?>(
                    value: 'cancelled',
                    child: Text('Cancelled'),
                  ),
                ],
                onChanged: (value) => viewModel.setStatusFilter(value),
              ),
            ),
            SizedBox(
              width: dateWidth,
              child: TextField(
                controller: _dateFromController,
                decoration: const InputDecoration(
                  labelText: 'From (YYYY-MM-DD)',
                  isDense: true,
                ),
                onSubmitted: (_) => viewModel.setDateRangeFilter(
                  from: _dateFromController.text,
                  to: _dateToController.text,
                ),
              ),
            ),
            SizedBox(
              width: dateWidth,
              child: TextField(
                controller: _dateToController,
                decoration: const InputDecoration(
                  labelText: 'To (YYYY-MM-DD)',
                  isDense: true,
                ),
                onSubmitted: (_) => viewModel.setDateRangeFilter(
                  from: _dateFromController.text,
                  to: _dateToController.text,
                ),
              ),
            ),
            if (viewModel.hasActiveFilters)
              OutlinedButton.icon(
                onPressed: () {
                  _searchController.clear();
                  _dateFromController.clear();
                  _dateToController.clear();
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

class _ListStatusChip extends StatelessWidget {
  final PurchaseModel purchase;

  const _ListStatusChip({required this.purchase});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final Color bg;
    final Color fg;

    if (purchase.isReceived) {
      bg = colorScheme.primaryContainer;
      fg = colorScheme.onPrimaryContainer;
    } else if (purchase.isCancelled) {
      bg = colorScheme.errorContainer;
      fg = colorScheme.onErrorContainer;
    } else {
      bg = colorScheme.secondaryContainer;
      fg = colorScheme.onSecondaryContainer;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        purchase.statusLabel,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}
