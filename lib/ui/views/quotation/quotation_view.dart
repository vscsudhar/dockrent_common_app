import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/quotation/models/quotation_model.dart';
import 'package:dockrent_app/ui/views/quotation/quotation_detail_view.dart';
import 'package:dockrent_app/ui/views/quotation/quotation_form_view.dart';
import 'package:dockrent_app/ui/views/quotation/quotation_viewmodel.dart';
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

class QuotationView extends StatefulWidget {
  const QuotationView({super.key});

  @override
  State<QuotationView> createState() => _QuotationViewState();
}

class _QuotationViewState extends State<QuotationView> {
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

    return ViewModelBuilder<QuotationViewModel>.reactive(
      viewModelBuilder: () => QuotationViewModel(),
      onViewModelReady: (vm) => vm.init(),
      builder: (context, viewModel, _) {
        Future<void> openForm({QuotationModel? quotation}) async {
          QuotationModel? detailed = quotation;
          if (quotation != null && quotation.items.isEmpty) {
            try {
              detailed = await viewModel.getQuotationDetails(quotation.id);
            } catch (_) {
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Failed to load quotation details.'),
                ),
              );
              return;
            }
          }

          if (!context.mounted) return;
          if (detailed != null && !detailed.isDraft) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Only draft quotations can be edited.'),
              ),
            );
            return;
          }

          await QuotationFormView.show(
            context,
            quotation: detailed,
            customers: viewModel.customers,
            products: viewModel.products,
            units: viewModel.units,
            taxRates: viewModel.taxRates,
            onSave: ({
              int? id,
              int? customerId,
              String? customerName,
              String? customerPhone,
              String? customerEmail,
              String? billingAddress,
              String? shippingAddress,
              required String quotationDate,
              String? validUntil,
              String? discountType,
              double discountValue = 0.0,
              String? notes,
              String? termsAndConditions,
              required items,
            }) =>
                viewModel.saveQuotation(
              id: id,
              customerId: customerId,
              customerName: customerName,
              customerPhone: customerPhone,
              customerEmail: customerEmail,
              billingAddress: billingAddress,
              shippingAddress: shippingAddress,
              quotationDate: quotationDate,
              validUntil: validUntil,
              discountType: discountType,
              discountValue: discountValue,
              notes: notes,
              termsAndConditions: termsAndConditions,
              items: items,
            ),
          );
        }

        Future<void> openDetail(QuotationModel quotation) async {
          await QuotationDetailView.show(
            context,
            quotationId: quotation.id,
            onLoad: viewModel.getQuotationDetails,
            onEdit: (q) => openForm(quotation: q),
            onSend: viewModel.sendQuotation,
            onAccept: viewModel.acceptQuotation,
            onReject: viewModel.rejectQuotation,
            onDelete: viewModel.deleteQuotation,
          );
        }

        Future<void> confirmDelete(QuotationModel quotation) async {
          final confirmed = await ConfirmDeleteDialog.show(
            context,
            title: 'Delete Quotation',
            message:
                'Are you sure you want to delete draft quotation "${quotation.quotationNumber}"?',
          );
          if (!confirmed || !context.mounted) return;

          final err = await viewModel.deleteQuotation(quotation);
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(err ?? 'Quotation deleted.')),
          );
        }

        return AppShell(
          activeKey: 'quotation',
          title: 'Quotations',
          onCompanyChanged: viewModel.onCompanyChanged,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final isMobile = AppBreakpoints.isMobile(width);

              return Padding(
                padding: EdgeInsets.all(isMobile ? 12 : 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ResponsivePageHeader(
                      title: 'Quotations',
                      subtitle: 'Create, send, and track customer quotations',
                      actions: [
                        IconButton(
                          tooltip: 'Refresh',
                          onPressed: viewModel.isLoading
                              ? null
                              : () => viewModel.loadQuotations(force: true),
                          icon: const Icon(Icons.refresh),
                        ),
                        FilledButton.icon(
                          onPressed:
                              viewModel.isMutating ? null : () => openForm(),
                          icon: const Icon(Icons.add),
                          label: const Text('New Quotation'),
                        ),
                      ],
                    ),
                    verticalSpaceSmall,
                    if (isMobile) ...[
                      TextField(
                        controller: _searchController,
                        onChanged: viewModel.onSearchChanged,
                        decoration: InputDecoration(
                          hintText: 'Search number, customer, phone...',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _searchController.text.isNotEmpty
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
                      ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        title: const Text('Filters & Sort'),
                        childrenPadding: const EdgeInsets.only(bottom: 8),
                        children: [
                          DropdownButtonFormField<int?>(
                            initialValue: viewModel.customerIdFilter,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Customer',
                            ),
                            items: [
                              const DropdownMenuItem<int?>(
                                value: null,
                                child: Text('All Customers'),
                              ),
                              ...viewModel.customers.map(
                                (c) => DropdownMenuItem<int?>(
                                  value: c.id,
                                  child: Text(
                                    c.name,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                            onChanged: viewModel.setCustomerIdFilter,
                          ),
                          verticalSpaceSmall,
                          DropdownButtonFormField<String?>(
                            initialValue: viewModel.statusFilter,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Status',
                            ),
                            items: const [
                              DropdownMenuItem<String?>(
                                value: null,
                                child: Text('All Statuses'),
                              ),
                              DropdownMenuItem<String?>(
                                value: 'draft',
                                child: Text('Draft'),
                              ),
                              DropdownMenuItem<String?>(
                                value: 'sent',
                                child: Text('Sent'),
                              ),
                              DropdownMenuItem<String?>(
                                value: 'accepted',
                                child: Text('Accepted'),
                              ),
                              DropdownMenuItem<String?>(
                                value: 'rejected',
                                child: Text('Rejected'),
                              ),
                              DropdownMenuItem<String?>(
                                value: 'expired',
                                child: Text('Expired'),
                              ),
                              DropdownMenuItem<String?>(
                                value: 'converted',
                                child: Text('Converted'),
                              ),
                            ],
                            onChanged: viewModel.setStatusFilter,
                          ),
                          verticalSpaceSmall,
                          DropdownButtonFormField<String>(
                            initialValue:
                                '${viewModel.sortBy}:${viewModel.sortDirection}',
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Sort By',
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'quotation_date:desc',
                                child: Text('Date (Newest)'),
                              ),
                              DropdownMenuItem(
                                value: 'quotation_date:asc',
                                child: Text('Date (Oldest)'),
                              ),
                              DropdownMenuItem(
                                value: 'grand_total:desc',
                                child: Text('Total (High–Low)'),
                              ),
                              DropdownMenuItem(
                                value: 'grand_total:asc',
                                child: Text('Total (Low–High)'),
                              ),
                              DropdownMenuItem(
                                value: 'quotation_number:desc',
                                child: Text('Number (Desc)'),
                              ),
                            ],
                            onChanged: (val) {
                              if (val == null) return;
                              final parts = val.split(':');
                              viewModel.setSort(parts[0], parts[1]);
                            },
                          ),
                          verticalSpaceSmall,
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _dateFromController,
                                  decoration: const InputDecoration(
                                    labelText: 'From',
                                  ),
                                  onSubmitted: (_) =>
                                      viewModel.setDateRangeFilter(
                                    from: _dateFromController.text,
                                    to: _dateToController.text,
                                  ),
                                ),
                              ),
                              horizontalSpaceSmall,
                              Expanded(
                                child: TextField(
                                  controller: _dateToController,
                                  decoration: const InputDecoration(
                                    labelText: 'To',
                                  ),
                                  onSubmitted: (_) =>
                                      viewModel.setDateRangeFilter(
                                    from: _dateFromController.text,
                                    to: _dateToController.text,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () {
                                _searchController.clear();
                                _dateFromController.clear();
                                _dateToController.clear();
                                viewModel.clearFilters();
                              },
                              child: const Text('Clear'),
                            ),
                          ),
                        ],
                      ),
                    ] else
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          SizedBox(
                            width: 260,
                            child: TextField(
                              controller: _searchController,
                              onChanged: viewModel.onSearchChanged,
                              decoration: InputDecoration(
                                hintText: 'Search number, customer, phone...',
                                prefixIcon: const Icon(Icons.search),
                                suffixIcon: _searchController.text.isNotEmpty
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
                            width: 200,
                            child: DropdownButtonFormField<int?>(
                              initialValue: viewModel.customerIdFilter,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Customer',
                              ),
                              items: [
                                const DropdownMenuItem<int?>(
                                  value: null,
                                  child: Text('All Customers'),
                                ),
                                ...viewModel.customers.map(
                                  (c) => DropdownMenuItem<int?>(
                                    value: c.id,
                                    child: Text(
                                      c.name,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                              ],
                              onChanged: viewModel.setCustomerIdFilter,
                            ),
                          ),
                          SizedBox(
                            width: 175,
                            child: DropdownButtonFormField<String?>(
                              initialValue: viewModel.statusFilter,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Status',
                              ),
                              items: const [
                                DropdownMenuItem<String?>(
                                  value: null,
                                  child: Text('All Statuses'),
                                ),
                                DropdownMenuItem<String?>(
                                  value: 'draft',
                                  child: Text('Draft'),
                                ),
                                DropdownMenuItem<String?>(
                                  value: 'sent',
                                  child: Text('Sent'),
                                ),
                                DropdownMenuItem<String?>(
                                  value: 'accepted',
                                  child: Text('Accepted'),
                                ),
                                DropdownMenuItem<String?>(
                                  value: 'rejected',
                                  child: Text('Rejected'),
                                ),
                                DropdownMenuItem<String?>(
                                  value: 'expired',
                                  child: Text('Expired'),
                                ),
                                DropdownMenuItem<String?>(
                                  value: 'converted',
                                  child: Text('Converted'),
                                ),
                              ],
                              onChanged: viewModel.setStatusFilter,
                            ),
                          ),
                          SizedBox(
                            width: 190,
                            child: DropdownButtonFormField<String>(
                              initialValue:
                                  '${viewModel.sortBy}:${viewModel.sortDirection}',
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Sort By',
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'quotation_date:desc',
                                  child: Text('Date (Newest)'),
                                ),
                                DropdownMenuItem(
                                  value: 'quotation_date:asc',
                                  child: Text('Date (Oldest)'),
                                ),
                                DropdownMenuItem(
                                  value: 'grand_total:desc',
                                  child: Text('Total (High–Low)'),
                                ),
                                DropdownMenuItem(
                                  value: 'grand_total:asc',
                                  child: Text('Total (Low–High)'),
                                ),
                                DropdownMenuItem(
                                  value: 'quotation_number:desc',
                                  child: Text('Number (Desc)'),
                                ),
                              ],
                              onChanged: (val) {
                                if (val == null) return;
                                final parts = val.split(':');
                                viewModel.setSort(parts[0], parts[1]);
                              },
                            ),
                          ),
                          SizedBox(
                            width: 145,
                            child: TextField(
                              controller: _dateFromController,
                              decoration: const InputDecoration(
                                labelText: 'From (YYYY-MM-DD)',
                              ),
                              onSubmitted: (_) => viewModel.setDateRangeFilter(
                                from: _dateFromController.text,
                                to: _dateToController.text,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 145,
                            child: TextField(
                              controller: _dateToController,
                              decoration: const InputDecoration(
                                labelText: 'To (YYYY-MM-DD)',
                              ),
                              onSubmitted: (_) => viewModel.setDateRangeFilter(
                                from: _dateFromController.text,
                                to: _dateToController.text,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              _searchController.clear();
                              _dateFromController.clear();
                              _dateToController.clear();
                              viewModel.clearFilters();
                            },
                            child: const Text('Clear'),
                          ),
                        ],
                      ),
                    verticalSpaceSmall,
                    BulkSelectionBar(
                      selectedCount: viewModel.selectedCount,
                      itemLabel: 'quotation(s)',
                      isBusy: viewModel.isMutating,
                      onClear: viewModel.clearSelection,
                      onSelectAllPage: viewModel.toggleSelectAllPage,
                      onBulkPrint: () => DocumentPrintDialog.show(
                        context,
                        title: 'Bulk Print Quotations',
                        subtitle:
                            '${viewModel.selectedCount} quotation(s) selected • Each starts on a fresh page',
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
                        title: 'Bulk Download Quotations PDF',
                        subtitle:
                            'Combine ${viewModel.selectedCount} quotation(s) into one PDF',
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
                          itemLabel: 'quotation(s)',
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
                    Expanded(
                      child: ResponsiveDataView<QuotationModel>(
                        items: viewModel.quotations,
                        isLoading: viewModel.isLoading,
                        errorMessage: viewModel.errorMessage,
                        onRetry: () => viewModel.loadQuotations(force: true),
                        emptyTitle: 'No quotations found',
                        emptyMessage:
                            'Create a draft quotation to get started.',
                        currentPage: viewModel.currentPage,
                        lastPage: viewModel.lastPage,
                        total: viewModel.total,
                        onPageChanged: (page) =>
                            viewModel.loadQuotations(page: page),
                        columns: [
                          DataColumn(
                            label: Checkbox(
                              value: viewModel.allPageSelected,
                              onChanged: (_) => viewModel.toggleSelectAllPage(),
                            ),
                          ),
                          const DataColumn(label: Text('Quotation #')),
                          const DataColumn(label: Text('Customer')),
                          const DataColumn(label: Text('Date')),
                          const DataColumn(label: Text('Valid Until')),
                          const DataColumn(
                            label: Text('Grand Total'),
                            numeric: true,
                          ),
                          const DataColumn(label: Text('Status')),
                          const DataColumn(label: Text('Actions')),
                        ],
                        rowBuilder: (q) => DataRow(
                          selected: viewModel.isSelected(q.id),
                          cells: [
                            DataCell(
                              Checkbox(
                                value: viewModel.isSelected(q.id),
                                onChanged: (_) =>
                                    viewModel.toggleSelection(q.id),
                              ),
                            ),
                            DataCell(
                              InkWell(
                                onTap: () => openDetail(q),
                                child: Text(
                                  q.quotationNumber,
                                  style: TextStyle(
                                    color: colorScheme.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            DataCell(Text(q.displayCustomerName)),
                            DataCell(Text(q.quotationDate)),
                            DataCell(Text(q.validUntil ?? '—')),
                            DataCell(Text(q.formattedGrandTotal)),
                            DataCell(_ListStatusChip(quotation: q)),
                            DataCell(
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: 'View Details',
                                    onPressed: () => openDetail(q),
                                    icon: const Icon(
                                      Icons.visibility_outlined,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Print / PDF',
                                    onPressed: () => DocumentPrintDialog.show(
                                      context,
                                      title: 'Print ${q.quotationNumber}',
                                      subtitle: q.displayCustomerName,
                                      onFetchPrintHtml: ({
                                        required String format,
                                        required String paperWidth,
                                      }) =>
                                          viewModel.getSinglePrintHtmlUrls(
                                        q.id,
                                        format: format,
                                        paperWidth: paperWidth,
                                      ),
                                      onFetchPdfDownload: ({
                                        required String format,
                                        required String paperWidth,
                                      }) =>
                                          viewModel.getSinglePdfUrl(
                                        q.id,
                                        format: format,
                                        paperWidth: paperWidth,
                                      ),
                                    ),
                                    icon: const Icon(Icons.print_outlined),
                                  ),
                                  if (q.isDraft) ...[
                                    IconButton(
                                      tooltip: 'Edit Draft',
                                      onPressed: () => openForm(quotation: q),
                                      icon: const Icon(Icons.edit_outlined),
                                    ),
                                    IconButton(
                                      tooltip: 'Delete Draft',
                                      onPressed: () => confirmDelete(q),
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
                        mobileCardBuilder: (q) => Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: InkWell(
                            onTap: () => openDetail(q),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Checkbox(
                                        value: viewModel.isSelected(q.id),
                                        onChanged: (_) =>
                                            viewModel.toggleSelection(q.id),
                                      ),
                                      Expanded(
                                        child: Text(
                                          q.quotationNumber,
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: colorScheme.primary,
                                          ),
                                        ),
                                      ),
                                      _ListStatusChip(quotation: q),
                                    ],
                                  ),
                                  verticalSpaceTiny,
                                  Text(
                                    q.displayCustomerName,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  verticalSpaceTiny,
                                  Text(
                                    'Date: ${q.quotationDate}  •  Valid: ${q.validUntil ?? '—'}',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  verticalSpaceSmall,
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          'Total: ${q.formattedGrandTotal}',
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: () => openDetail(q),
                                        child: const Text('View'),
                                      ),
                                      if (q.isDraft) ...[
                                        IconButton(
                                          tooltip: 'Edit',
                                          onPressed: () =>
                                              openForm(quotation: q),
                                          icon: const Icon(
                                            Icons.edit_outlined,
                                            size: 20,
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'Delete',
                                          onPressed: () => confirmDelete(q),
                                          icon: Icon(
                                            Icons.delete_outline,
                                            size: 20,
                                            color: colorScheme.error,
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
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _ListStatusChip extends StatelessWidget {
  final QuotationModel quotation;

  const _ListStatusChip({required this.quotation});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final Color bg;
    final Color fg;

    if (quotation.isAccepted || quotation.isConverted) {
      bg = colorScheme.primaryContainer;
      fg = colorScheme.onPrimaryContainer;
    } else if (quotation.isRejected || quotation.isExpiredStatus) {
      bg = colorScheme.errorContainer;
      fg = colorScheme.onErrorContainer;
    } else if (quotation.isSent) {
      bg = colorScheme.tertiaryContainer;
      fg = colorScheme.onTertiaryContainer;
    } else {
      bg = colorScheme.secondaryContainer;
      fg = colorScheme.onSecondaryContainer;
    }

    final label = quotation.isExpired && !quotation.isExpiredStatus
        ? '${quotation.statusLabel} (Expired)'
        : quotation.statusLabel;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}
