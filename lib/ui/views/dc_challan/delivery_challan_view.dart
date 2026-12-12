import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/dc_challan/delivery_challan_detail_view.dart';
import 'package:dockrent_app/ui/views/dc_challan/delivery_challan_form_view.dart';
import 'package:dockrent_app/ui/views/dc_challan/delivery_challan_viewmodel.dart';
import 'package:dockrent_app/ui/views/dc_challan/models/delivery_challan_model.dart';
import 'package:dockrent_app/ui/widgets/app_dialogs.dart';
import 'package:dockrent_app/ui/widgets/app_shell.dart';
import 'package:dockrent_app/ui/widgets/app_toast.dart';
import 'package:dockrent_app/ui/widgets/bulk_selection_bar.dart';
import 'package:dockrent_app/ui/widgets/confirm_delete_dialog.dart';
import 'package:dockrent_app/ui/widgets/document_print_dialog.dart';
import 'package:dockrent_app/ui/widgets/responsive_data_view.dart';
import 'package:dockrent_app/ui/widgets/responsive_page_header.dart';
import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';

class DeliveryChallanView extends StatefulWidget {
  const DeliveryChallanView({super.key});

  @override
  State<DeliveryChallanView> createState() => _DeliveryChallanViewState();
}

class _DeliveryChallanViewState extends State<DeliveryChallanView> {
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

    return ViewModelBuilder<DeliveryChallanViewModel>.reactive(
      viewModelBuilder: () => DeliveryChallanViewModel(),
      onViewModelReady: (vm) => vm.init(),
      builder: (context, viewModel, _) {
        Future<void> openForm({DeliveryChallanModel? challan}) async {
          DeliveryChallanModel? detailed = challan;
          if (challan != null && challan.items.isEmpty) {
            detailed = await viewModel.fetchChallanDetail(challan.id);
          }
          if (!context.mounted) return;

          final saved = await DeliveryChallanFormView.show(
            context,
            challan: detailed,
            customers: viewModel.customers,
            products: viewModel.products,
            onSave: viewModel.saveChallan,
          );
          if (saved && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  challan == null
                      ? 'Delivery challan created.'
                      : 'Delivery challan updated.',
                ),
              ),
            );
          }
        }

        Future<void> openDetail(DeliveryChallanModel challan) async {
          await DeliveryChallanDetailView.show(
            context,
            challanId: challan.id,
            onLoad: viewModel.fetchChallanDetail,
            onEdit: (c) => openForm(challan: c),
            onDeliver: viewModel.deliverChallan,
            onCancel: viewModel.cancelChallan,
            onDelete: viewModel.deleteChallan,
          );
        }

        Future<void> handleDelete(DeliveryChallanModel challan) async {
          final confirmed = await ConfirmDeleteDialog.show(
            context,
            title: 'Delete Challan',
            message:
                'Are you sure you want to delete draft challan "${challan.challanNumber}"?',
          );
          if (!confirmed) return;

          final err = await viewModel.deleteChallan(challan);
          if (!context.mounted) return;
          if (err != null) {
            AppToast.error(context, err);
          } else {
            AppToast.success(context, 'Delivery challan deleted.');
          }
        }

        Future<void> handleDeliver(DeliveryChallanModel challan) async {
          final confirmed = await AppDialogs.warning(
            context,
            title: 'Mark Challan as Delivered?',
            message:
                'Delivering "${challan.challanNumber}" will deduct the listed quantities from available inventory.',
            confirmLabel: 'Mark Delivered',
          );
          if (!confirmed) return;

          final err = await viewModel.deliverChallan(challan);
          if (!context.mounted) return;
          if (err != null) {
            AppToast.error(context, err);
          } else {
            AppToast.success(context, 'Challan marked as delivered.');
          }
        }

        Future<void> handleCancel(DeliveryChallanModel challan) async {
          final confirmed = await AppDialogs.warning(
            context,
            title: 'Cancel Challan?',
            message:
                'Are you sure you want to cancel draft challan "${challan.challanNumber}"?',
            confirmLabel: 'Cancel Challan',
          );
          if (!confirmed) return;

          final err = await viewModel.cancelChallan(challan);
          if (!context.mounted) return;
          if (err != null) {
            AppToast.error(context, err);
          } else {
            AppToast.success(context, 'Challan cancelled.');
          }
        }

        return AppShell(
          activeKey: 'dc_challan',
          title: 'DC / Challan',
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
                  'DC / Challan',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                verticalSpaceTiny,
                ResponsivePageHeader(
                  title: 'Delivery Challans',
                  subtitle:
                      'Manage outbound stock dispatches for customers and recipients',
                  actions: [
                    OutlinedButton.icon(
                      onPressed: viewModel.isLoading
                          ? null
                          : () => viewModel.loadChallans(force: true),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Refresh'),
                    ),
                    FilledButton.icon(
                      onPressed: viewModel.isMutating ? null : () => openForm(),
                      icon: const Icon(Icons.add),
                      label: const Text('New Challan'),
                    ),
                  ],
                ),
                verticalSpaceMedium,
                _buildFilters(context, viewModel),
                verticalSpaceMedium,
                BulkSelectionBar(
                  selectedCount: viewModel.selectedCount,
                  itemLabel: 'delivery challan(s)',
                  isBusy: viewModel.isMutating,
                  onClear: viewModel.clearSelection,
                  onSelectAllPage: viewModel.toggleSelectAllPage,
                  onBulkPrint: () => DocumentPrintDialog.show(
                    context,
                    title: 'Bulk Print Delivery Challans',
                    subtitle:
                        '${viewModel.selectedCount} challan(s) selected • Each starts on a fresh page',
                    onFetchPrintHtml: ({
                      required String format,
                      required String paperWidth,
                    }) =>
                        viewModel.getBulkPrintHtmlUrls(
                      format: format,
                      paperWidth: paperWidth,
                    ),
                    onFetchPdfDownload: ({
                      required String format,
                      required String paperWidth,
                    }) =>
                        viewModel.getBulkPdfUrl(
                      format: format,
                      paperWidth: paperWidth,
                    ),
                  ),
                  onBulkDownloadPdf: () => DocumentPrintDialog.show(
                    context,
                    title: 'Bulk Download Delivery Challans PDF',
                    subtitle:
                        'Combine ${viewModel.selectedCount} challan(s) into one PDF',
                    onFetchPrintHtml: ({
                      required String format,
                      required String paperWidth,
                    }) =>
                        viewModel.getBulkPrintHtmlUrls(
                      format: format,
                      paperWidth: paperWidth,
                    ),
                    onFetchPdfDownload: ({
                      required String format,
                      required String paperWidth,
                    }) =>
                        viewModel.getBulkPdfUrl(
                      format: format,
                      paperWidth: paperWidth,
                    ),
                  ),
                  onBulkDelete: () async {
                    final confirmed = await AppDialogs.confirmBulkDelete(
                      context,
                      count: viewModel.selectedCount,
                      itemLabel: 'delivery challan(s)',
                    );
                    if (!confirmed) return;
                    final (ok, msg) = await viewModel.bulkDeleteSelected();
                    if (!context.mounted) return;
                    if (ok) {
                      AppToast.success(context, msg);
                    } else {
                      AppToast.error(context, msg);
                    }
                  },
                ),
                ResponsiveDataView<DeliveryChallanModel>(
                  items: viewModel.challans,
                  isLoading: viewModel.isLoading,
                  errorMessage: viewModel.errorMessage,
                  onRetry: () => viewModel.loadChallans(force: true),
                  emptyTitle: viewModel.hasActiveFilters
                      ? 'No matching challans'
                      : 'No delivery challans yet',
                  emptyMessage: viewModel.hasActiveFilters
                      ? 'Try adjusting your search or filter selections.'
                      : 'Create your first delivery challan draft.',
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
                          label: const Text('New Challan'),
                        ),
                  currentPage: viewModel.currentPage,
                  lastPage: viewModel.lastPage,
                  total: viewModel.total,
                  onPageChanged: (page) =>
                      viewModel.loadChallans(page: page, force: true),
                  columns: [
                    DataColumn(
                      label: Checkbox(
                        value: viewModel.allPageSelected,
                        onChanged: (_) => viewModel.toggleSelectAllPage(),
                      ),
                    ),
                    const DataColumn(label: Text('Challan #')),
                    const DataColumn(label: Text('Type')),
                    const DataColumn(label: Text('Recipient')),
                    const DataColumn(label: Text('Phone')),
                    const DataColumn(label: Text('Challan Date')),
                    const DataColumn(label: Text('Expected')),
                    const DataColumn(label: Text('Items')),
                    const DataColumn(label: Text('Status')),
                    const DataColumn(label: Text('Actions')),
                  ],
                  rowBuilder: (challan) => DataRow(
                    selected: viewModel.isSelected(challan.id),
                    cells: [
                      DataCell(
                        Checkbox(
                          value: viewModel.isSelected(challan.id),
                          onChanged: (_) =>
                              viewModel.toggleSelection(challan.id),
                        ),
                      ),
                      DataCell(Text(challan.challanNumber)),
                      DataCell(Text(challan.recipientTypeLabel)),
                      DataCell(
                        Text(
                          challan.displayRecipientName,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DataCell(Text(challan.displayRecipientPhone)),
                      DataCell(Text(challan.challanDate)),
                      DataCell(Text(challan.expectedDeliveryDate ?? '—')),
                      DataCell(Text('${challan.itemsCount}')),
                      DataCell(
                        challan.isDraft
                            ? PopupMenuButton<String>(
                                tooltip: 'Change status',
                                enabled: !viewModel.isMutating,
                                onSelected: (value) {
                                  if (value == 'deliver') {
                                    handleDeliver(challan);
                                  } else if (value == 'cancel') {
                                    handleCancel(challan);
                                  }
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                    value: 'deliver',
                                    child: Row(
                                      children: [
                                        Icon(Icons.local_shipping_outlined,
                                            size: 18),
                                        SizedBox(width: 8),
                                        Text('Mark Delivered'),
                                      ],
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: 'cancel',
                                    child: Row(
                                      children: [
                                        Icon(Icons.cancel_outlined, size: 18),
                                        SizedBox(width: 8),
                                        Text('Cancel Challan'),
                                      ],
                                    ),
                                  ),
                                ],
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _ListChallanStatusChip(challan: challan),
                                    const SizedBox(width: 2),
                                    const Icon(Icons.arrow_drop_down, size: 18),
                                  ],
                                ),
                              )
                            : _ListChallanStatusChip(challan: challan),
                      ),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'View Details',
                              onPressed: () => openDetail(challan),
                              icon: const Icon(Icons.visibility_outlined),
                            ),
                            IconButton(
                              tooltip: 'Print / PDF',
                              onPressed: () => DocumentPrintDialog.show(
                                context,
                                title: 'Print ${challan.challanNumber}',
                                subtitle: challan.displayRecipientName,
                                onFetchPrintHtml: ({
                                  required String format,
                                  required String paperWidth,
                                }) =>
                                    viewModel.getSinglePrintHtmlUrls(
                                  challan.id,
                                  format: format,
                                  paperWidth: paperWidth,
                                ),
                                onFetchPdfDownload: ({
                                  required String format,
                                  required String paperWidth,
                                }) =>
                                    viewModel.getSinglePdfUrl(
                                  challan.id,
                                  format: format,
                                  paperWidth: paperWidth,
                                ),
                              ),
                              icon: const Icon(Icons.print_outlined),
                            ),
                            if (challan.isDraft) ...[
                              IconButton(
                                tooltip: 'Mark Delivered',
                                onPressed: viewModel.isMutating
                                    ? null
                                    : () => handleDeliver(challan),
                                icon: Icon(
                                  Icons.local_shipping_outlined,
                                  color: colorScheme.primary,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Cancel Challan',
                                onPressed: viewModel.isMutating
                                    ? null
                                    : () => handleCancel(challan),
                                icon: const Icon(Icons.cancel_outlined),
                              ),
                              IconButton(
                                tooltip: 'Edit',
                                onPressed: viewModel.isMutating
                                    ? null
                                    : () => openForm(challan: challan),
                                icon: const Icon(Icons.edit_outlined),
                              ),
                              IconButton(
                                tooltip: 'Delete',
                                onPressed: viewModel.isMutating
                                    ? null
                                    : () => handleDelete(challan),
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
                  mobileCardBuilder: (challan) => Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => openDetail(challan),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Checkbox(
                                  value: viewModel.isSelected(challan.id),
                                  onChanged: (_) =>
                                      viewModel.toggleSelection(challan.id),
                                ),
                                Expanded(
                                  child: Text(
                                    challan.challanNumber,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                ),
                                _ListChallanStatusChip(challan: challan),
                              ],
                            ),
                            verticalSpaceTiny,
                            Text(
                              '${challan.displayRecipientName} (${challan.recipientTypeLabel})',
                            ),
                            verticalSpaceTiny,
                            Wrap(
                              spacing: 12,
                              runSpacing: 4,
                              children: [
                                Text('Date: ${challan.challanDate}'),
                                if (challan.displayRecipientPhone != '—')
                                  Text(
                                      'Phone: ${challan.displayRecipientPhone}'),
                                Text('Items: ${challan.itemsCount}'),
                              ],
                            ),
                            verticalSpaceSmall,
                            Wrap(
                              spacing: 6,
                              children: [
                                TextButton.icon(
                                  onPressed: () => openDetail(challan),
                                  icon: const Icon(
                                    Icons.visibility_outlined,
                                    size: 18,
                                  ),
                                  label: const Text('Details'),
                                ),
                                if (challan.isDraft) ...[
                                  TextButton.icon(
                                    onPressed: viewModel.isMutating
                                        ? null
                                        : () => handleDeliver(challan),
                                    icon: const Icon(
                                      Icons.local_shipping_outlined,
                                      size: 18,
                                    ),
                                    label: const Text('Deliver'),
                                  ),
                                  TextButton.icon(
                                    onPressed: viewModel.isMutating
                                        ? null
                                        : () => handleCancel(challan),
                                    icon: const Icon(
                                      Icons.cancel_outlined,
                                      size: 18,
                                    ),
                                    label: const Text('Cancel'),
                                  ),
                                  TextButton.icon(
                                    onPressed: viewModel.isMutating
                                        ? null
                                        : () => openForm(challan: challan),
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 18,
                                    ),
                                    label: const Text('Edit'),
                                  ),
                                  TextButton.icon(
                                    onPressed: viewModel.isMutating
                                        ? null
                                        : () => handleDelete(challan),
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

  Widget _buildFilters(
    BuildContext context,
    DeliveryChallanViewModel viewModel,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = AppBreakpoints.isMobile(constraints.maxWidth);
        final searchWidth = isMobile ? constraints.maxWidth : 230.0;
        final filterWidth = isMobile ? constraints.maxWidth : 170.0;
        final dateWidth = isMobile ? constraints.maxWidth : 150.0;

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
                  hintText: 'Search challan #, recipient, phone...',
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
                initialValue: viewModel.recipientTypeFilter,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Recipient Type',
                  isDense: true,
                ),
                items: const [
                  DropdownMenuItem<String?>(value: null, child: Text('All')),
                  DropdownMenuItem<String?>(
                    value: 'customer',
                    child: Text('Customer'),
                  ),
                  DropdownMenuItem<String?>(
                    value: 'other',
                    child: Text('Other'),
                  ),
                ],
                onChanged: viewModel.setRecipientTypeFilter,
              ),
            ),
            SizedBox(
              width: filterWidth,
              child: DropdownButtonFormField<int?>(
                initialValue: viewModel.customerIdFilter,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Customer',
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem<int?>(value: null, child: Text('All')),
                  ...viewModel.customers.map(
                    (c) => DropdownMenuItem<int?>(
                      value: c.id,
                      child: Text(c.name, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
                onChanged: viewModel.setCustomerIdFilter,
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
                    value: 'delivered',
                    child: Text('Delivered'),
                  ),
                  DropdownMenuItem<String?>(
                    value: 'cancelled',
                    child: Text('Cancelled'),
                  ),
                ],
                onChanged: viewModel.setStatusFilter,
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

class _ListChallanStatusChip extends StatelessWidget {
  final DeliveryChallanModel challan;

  const _ListChallanStatusChip({required this.challan});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final Color bg;
    final Color fg;

    if (challan.isDelivered) {
      bg = colorScheme.primaryContainer;
      fg = colorScheme.onPrimaryContainer;
    } else if (challan.isCancelled) {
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
        challan.statusLabel,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}
