import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/billing_pos/billing_pos_viewmodel.dart';
import 'package:dockrent_app/ui/views/billing_pos/invoice_detail_view.dart';
import 'package:dockrent_app/ui/views/billing_pos/invoice_form_view.dart';
import 'package:dockrent_app/ui/views/billing_pos/invoice_print_preview_view.dart';
import 'package:dockrent_app/ui/views/billing_pos/models/invoice_model.dart';
import 'package:dockrent_app/ui/views/billing_pos/pos_view.dart';
import 'package:dockrent_app/ui/widgets/app_dialogs.dart';
import 'package:dockrent_app/ui/widgets/app_shell.dart';
import 'package:dockrent_app/ui/widgets/app_toast.dart';
import 'package:dockrent_app/ui/widgets/confirm_delete_dialog.dart';
import 'package:dockrent_app/ui/widgets/responsive_data_view.dart';
import 'package:dockrent_app/ui/widgets/responsive_page_header.dart';
import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';

class BillingPosView extends StatefulWidget {
  final bool initialPosMode;

  const BillingPosView({super.key, this.initialPosMode = false});

  @override
  State<BillingPosView> createState() => _BillingPosViewState();
}

class _BillingPosViewState extends State<BillingPosView> {
  final _searchController = TextEditingController();
  final _dateFromController = TextEditingController();
  final _dateToController = TextEditingController();
  late bool _isPosMode;

  @override
  void initState() {
    super.initState();
    _isPosMode = widget.initialPosMode;
  }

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

    return ViewModelBuilder<BillingPosViewModel>.reactive(
      viewModelBuilder: () => BillingPosViewModel(),
      onViewModelReady: (vm) => vm.init(),
      builder: (context, viewModel, _) {
        Future<void> openForm({InvoiceModel? invoice}) async {
          InvoiceModel? detailed = invoice;
          if (invoice != null && invoice.items.isEmpty) {
            try {
              detailed = await viewModel.getInvoiceDetails(invoice.id);
            } catch (_) {
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Failed to load invoice details.')),
              );
              return;
            }
          }

          if (!context.mounted) return;
          if (detailed != null && !detailed.isDraft) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content: Text('Only draft invoices can be edited.')),
            );
            return;
          }

          await InvoiceFormView.show(
            context,
            invoice: detailed,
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
              required String invoiceDate,
              String? dueDate,
              String? invoiceDiscountType,
              double invoiceDiscountValue = 0.0,
              double roundOff = 0.0,
              String? notes,
              String? termsAndConditions,
              required items,
            }) =>
                viewModel.saveDraft(
              id: id,
              customerId: customerId,
              customerName: customerName,
              customerPhone: customerPhone,
              customerEmail: customerEmail,
              billingAddress: billingAddress,
              shippingAddress: shippingAddress,
              invoiceDate: invoiceDate,
              dueDate: dueDate,
              invoiceDiscountType: invoiceDiscountType,
              invoiceDiscountValue: invoiceDiscountValue,
              roundOff: roundOff,
              notes: notes,
              termsAndConditions: termsAndConditions,
              items: items,
            ),
            onSaveAndIssue: ({
              int? id,
              int? customerId,
              String? customerName,
              String? customerPhone,
              String? customerEmail,
              String? billingAddress,
              String? shippingAddress,
              required String invoiceDate,
              String? dueDate,
              String? invoiceDiscountType,
              double invoiceDiscountValue = 0.0,
              double roundOff = 0.0,
              String? notes,
              String? termsAndConditions,
              required items,
            }) =>
                viewModel.saveAndIssueInvoice(
              id: id,
              customerId: customerId,
              customerName: customerName,
              customerPhone: customerPhone,
              customerEmail: customerEmail,
              billingAddress: billingAddress,
              shippingAddress: shippingAddress,
              invoiceDate: invoiceDate,
              dueDate: dueDate,
              invoiceDiscountType: invoiceDiscountType,
              invoiceDiscountValue: invoiceDiscountValue,
              roundOff: roundOff,
              notes: notes,
              termsAndConditions: termsAndConditions,
              items: items,
            ),
          );
        }

        Future<void> openDetail(int invoiceId) async {
          await InvoiceDetailView.show(
            context,
            invoiceId: invoiceId,
            paymentMethods: viewModel.paymentMethods,
            onLoad: viewModel.getInvoiceDetails,
            onEdit: (inv) => openForm(invoice: inv),
            onIssue: (inv, payments) =>
                viewModel.issueInvoice(inv, payments: payments),
            onRecordPayments: (inv, payments) =>
                viewModel.recordPayments(inv, payments: payments),
            onCancel: viewModel.cancelInvoice,
            onDelete: viewModel.deleteDraft,
          );
        }

        Future<void> confirmDelete(InvoiceModel invoice) async {
          final confirmed = await ConfirmDeleteDialog.show(
            context,
            title: 'Delete Draft Invoice',
            message:
                'Are you sure you want to delete draft invoice "${invoice.invoiceNumber}"?',
          );
          if (!confirmed || !context.mounted) return;

          final err = await viewModel.deleteDraft(invoice);
          if (!context.mounted) return;
          if (err != null) {
            AppToast.error(context, err);
          } else {
            AppToast.success(context, 'Draft invoice deleted.');
          }
        }

        Future<void> handleIssue(InvoiceModel invoice) async {
          final confirmed = await AppDialogs.warning(
            context,
            title: 'Issue Invoice (Complete)?',
            message:
                'Issuing "${invoice.invoiceNumber}" will deduct item stock and finalize the invoice.',
            confirmLabel: 'Issue Invoice',
          );
          if (!confirmed || !context.mounted) return;

          final err = await viewModel.issueInvoice(invoice);
          if (!context.mounted) return;
          if (err != null) {
            AppToast.error(context, err);
          } else {
            AppToast.success(context, 'Invoice issued.');
          }
        }

        Future<void> handleCancel(InvoiceModel invoice) async {
          final confirmed = await AppDialogs.warning(
            context,
            title: 'Cancel Invoice?',
            message:
                'Are you sure you want to cancel "${invoice.invoiceNumber}"?',
            confirmLabel: 'Cancel Invoice',
          );
          if (!confirmed || !context.mounted) return;

          final err = await viewModel.cancelInvoice(invoice);
          if (!context.mounted) return;
          if (err != null) {
            AppToast.error(context, err);
          } else {
            AppToast.success(context, 'Invoice cancelled.');
          }
        }

        return AppShell(
          activeKey: 'billing_pos',
          title: 'Billing / POS',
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
                      title: 'Billing / POS',
                      subtitle: _isPosMode
                          ? 'Point of Sale checkout & held carts'
                          : 'Tax invoices, drafts, and payment status',
                      actions: _isPosMode
                          ? const []
                          : [
                              IconButton(
                                tooltip: 'Refresh',
                                onPressed: viewModel.isLoading
                                    ? null
                                    : () => viewModel.loadInvoices(force: true),
                                icon: const Icon(Icons.refresh),
                              ),
                              FilledButton.icon(
                                onPressed: viewModel.isMutating
                                    ? null
                                    : () => openForm(),
                                icon: const Icon(Icons.add),
                                label: const Text('New Invoice'),
                              ),
                            ],
                    ),
                    verticalSpaceTiny,
                    Align(
                      alignment: Alignment.centerLeft,
                      child: SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment<bool>(
                            value: false,
                            label: Text('Invoices'),
                          ),
                          ButtonSegment<bool>(
                            value: true,
                            label: Text('POS'),
                          ),
                        ],
                        selected: {_isPosMode},
                        onSelectionChanged: (s) =>
                            setState(() => _isPosMode = s.first),
                      ),
                    ),
                    verticalSpaceSmall,
                    if (_isPosMode)
                      Expanded(
                        child: PosWorkspaceView(
                          viewModel: viewModel,
                          onInvoiceIssued: (issued) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Issued ${issued.invoiceNumber} (${issued.statusLabel}).',
                                ),
                              ),
                            );
                            openDetail(issued.id);
                          },
                        ),
                      )
                    else ...[
                      if (isMobile) ...[
                        TextField(
                          controller: _searchController,
                          onChanged: viewModel.onSearchChanged,
                          decoration: InputDecoration(
                            hintText: 'Search invoice #, customer, phone...',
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
                                  value: 'issued',
                                  child: Text('Issued'),
                                ),
                                DropdownMenuItem<String?>(
                                  value: 'partially_paid',
                                  child: Text('Partially Paid'),
                                ),
                                DropdownMenuItem<String?>(
                                  value: 'paid',
                                  child: Text('Paid'),
                                ),
                                DropdownMenuItem<String?>(
                                  value: 'cancelled',
                                  child: Text('Cancelled'),
                                ),
                              ],
                              onChanged: viewModel.setStatusFilter,
                            ),
                            verticalSpaceSmall,
                            DropdownButtonFormField<String?>(
                              initialValue: viewModel.paymentStatusFilter,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Payment Status',
                              ),
                              items: const [
                                DropdownMenuItem<String?>(
                                  value: null,
                                  child: Text('All Payments'),
                                ),
                                DropdownMenuItem<String?>(
                                  value: 'unpaid',
                                  child: Text('Unpaid'),
                                ),
                                DropdownMenuItem<String?>(
                                  value: 'partially_paid',
                                  child: Text('Partially Paid'),
                                ),
                                DropdownMenuItem<String?>(
                                  value: 'paid',
                                  child: Text('Paid'),
                                ),
                              ],
                              onChanged: viewModel.setPaymentStatusFilter,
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
                              width: 240,
                              child: TextField(
                                controller: _searchController,
                                onChanged: viewModel.onSearchChanged,
                                decoration: InputDecoration(
                                  hintText:
                                      'Search invoice #, customer, phone...',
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
                              width: 190,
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
                              width: 165,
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
                                    value: 'issued',
                                    child: Text('Issued'),
                                  ),
                                  DropdownMenuItem<String?>(
                                    value: 'partially_paid',
                                    child: Text('Partially Paid'),
                                  ),
                                  DropdownMenuItem<String?>(
                                    value: 'paid',
                                    child: Text('Paid'),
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
                              width: 165,
                              child: DropdownButtonFormField<String?>(
                                initialValue: viewModel.paymentStatusFilter,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Payment',
                                ),
                                items: const [
                                  DropdownMenuItem<String?>(
                                    value: null,
                                    child: Text('All Payments'),
                                  ),
                                  DropdownMenuItem<String?>(
                                    value: 'unpaid',
                                    child: Text('Unpaid'),
                                  ),
                                  DropdownMenuItem<String?>(
                                    value: 'partially_paid',
                                    child: Text('Partially Paid'),
                                  ),
                                  DropdownMenuItem<String?>(
                                    value: 'paid',
                                    child: Text('Paid'),
                                  ),
                                ],
                                onChanged: viewModel.setPaymentStatusFilter,
                              ),
                            ),
                            SizedBox(
                              width: 185,
                              child: DropdownButtonFormField<String>(
                                initialValue:
                                    '${viewModel.sortBy}:${viewModel.sortDirection}',
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Sort By',
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'invoice_date:desc',
                                    child: Text('Date (Newest)'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'invoice_date:asc',
                                    child: Text('Date (Oldest)'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'grand_total:desc',
                                    child: Text('Total (High–Low)'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'balance_amount:desc',
                                    child: Text('Balance (High–Low)'),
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
                              width: 140,
                              child: TextField(
                                controller: _dateFromController,
                                decoration: const InputDecoration(
                                  labelText: 'From (YYYY-MM-DD)',
                                ),
                                onSubmitted: (_) =>
                                    viewModel.setDateRangeFilter(
                                  from: _dateFromController.text,
                                  to: _dateToController.text,
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 140,
                              child: TextField(
                                controller: _dateToController,
                                decoration: const InputDecoration(
                                  labelText: 'To (YYYY-MM-DD)',
                                ),
                                onSubmitted: (_) =>
                                    viewModel.setDateRangeFilter(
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
                      Expanded(
                        child: ResponsiveDataView<InvoiceModel>(
                          items: viewModel.invoices,
                          isLoading: viewModel.isLoading,
                          errorMessage: viewModel.errorMessage,
                          onRetry: () => viewModel.loadInvoices(force: true),
                          emptyTitle: 'No invoices found',
                          emptyMessage:
                              'Create a draft invoice or switch to POS.',
                          currentPage: viewModel.currentPage,
                          lastPage: viewModel.lastPage,
                          total: viewModel.total,
                          onPageChanged: (page) =>
                              viewModel.loadInvoices(page: page),
                          columns: const [
                            DataColumn(label: Text('Invoice #')),
                            DataColumn(label: Text('Customer')),
                            DataColumn(label: Text('Date')),
                            DataColumn(label: Text('Due Date')),
                            DataColumn(label: Text('Total'), numeric: true),
                            DataColumn(label: Text('Paid'), numeric: true),
                            DataColumn(label: Text('Balance'), numeric: true),
                            DataColumn(label: Text('Status')),
                            DataColumn(label: Text('Actions')),
                          ],
                          rowBuilder: (inv) => DataRow(
                            cells: [
                              DataCell(
                                InkWell(
                                  onTap: () => openDetail(inv.id),
                                  child: Text(
                                    inv.invoiceNumber,
                                    style: TextStyle(
                                      color: colorScheme.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                              DataCell(Text(inv.displayCustomerName)),
                              DataCell(Text(inv.invoiceDate)),
                              DataCell(Text(inv.dueDate ?? '—')),
                              DataCell(Text(inv.formattedGrandTotal)),
                              DataCell(Text(inv.formattedPaidAmount)),
                              DataCell(Text(inv.formattedBalanceAmount)),
                              DataCell(
                                (inv.isDraft ||
                                        inv.isIssued ||
                                        inv.isPartiallyPaid)
                                    ? PopupMenuButton<String>(
                                        tooltip: 'Change status',
                                        enabled: !viewModel.isMutating,
                                        onSelected: (value) {
                                          if (value == 'issue') {
                                            handleIssue(inv);
                                          } else if (value == 'cancel') {
                                            handleCancel(inv);
                                          }
                                        },
                                        itemBuilder: (_) => [
                                          if (inv.isDraft)
                                            const PopupMenuItem(
                                              value: 'issue',
                                              child: Row(
                                                children: [
                                                  Icon(
                                                    Icons.check_circle_outline,
                                                    size: 18,
                                                  ),
                                                  SizedBox(width: 8),
                                                  Text('Issue (Complete)'),
                                                ],
                                              ),
                                            ),
                                          if (inv.isDraft ||
                                              inv.isIssued ||
                                              inv.isPartiallyPaid)
                                            const PopupMenuItem(
                                              value: 'cancel',
                                              child: Row(
                                                children: [
                                                  Icon(
                                                    Icons.cancel_outlined,
                                                    size: 18,
                                                  ),
                                                  SizedBox(width: 8),
                                                  Text('Cancel Invoice'),
                                                ],
                                              ),
                                            ),
                                        ],
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            _ListStatusChip(invoice: inv),
                                            const SizedBox(width: 2),
                                            const Icon(
                                              Icons.arrow_drop_down,
                                              size: 18,
                                            ),
                                          ],
                                        ),
                                      )
                                    : _ListStatusChip(invoice: inv),
                              ),
                              DataCell(
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: 'View Details',
                                      onPressed: () => openDetail(inv.id),
                                      icon: const Icon(
                                        Icons.visibility_outlined,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Print / PDF',
                                      onPressed: () =>
                                          InvoicePrintPreviewView.show(
                                        context,
                                        invoice: inv,
                                      ),
                                      icon: const Icon(Icons.print_outlined),
                                    ),
                                    if (inv.isDraft) ...[
                                      IconButton(
                                        tooltip: 'Issue (Complete)',
                                        onPressed: viewModel.isMutating
                                            ? null
                                            : () => handleIssue(inv),
                                        icon: Icon(
                                          Icons.check_circle_outline,
                                          color: colorScheme.primary,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Edit Draft',
                                        onPressed: () => openForm(invoice: inv),
                                        icon: const Icon(Icons.edit_outlined),
                                      ),
                                      IconButton(
                                        tooltip: 'Delete Draft',
                                        onPressed: () => confirmDelete(inv),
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
                          mobileCardBuilder: (inv) => Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: InkWell(
                              onTap: () => openDetail(inv.id),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            inv.invoiceNumber,
                                            style: theme.textTheme.titleSmall
                                                ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                              color: colorScheme.primary,
                                            ),
                                          ),
                                        ),
                                        _ListStatusChip(invoice: inv),
                                      ],
                                    ),
                                    verticalSpaceTiny,
                                    Text(
                                      inv.displayCustomerName,
                                      style:
                                          theme.textTheme.bodyMedium?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    verticalSpaceTiny,
                                    Text(
                                      'Date: ${inv.invoiceDate} • Due: ${inv.dueDate ?? '—'}',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                    verticalSpaceTiny,
                                    Text(
                                      'Total: ${inv.formattedGrandTotal} • Paid: ${inv.formattedPaidAmount} • Bal: ${inv.formattedBalanceAmount}',
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    verticalSpaceSmall,
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        TextButton(
                                          onPressed: () => openDetail(inv.id),
                                          child: const Text('View'),
                                        ),
                                        IconButton(
                                          tooltip: 'Print / PDF',
                                          onPressed: () =>
                                              InvoicePrintPreviewView.show(
                                            context,
                                            invoice: inv,
                                          ),
                                          icon: const Icon(
                                            Icons.print_outlined,
                                            size: 20,
                                          ),
                                        ),
                                        if (inv.isDraft) ...[
                                          TextButton.icon(
                                            onPressed: viewModel.isMutating
                                                ? null
                                                : () => handleIssue(inv),
                                            icon: const Icon(
                                              Icons.check_circle_outline,
                                              size: 18,
                                            ),
                                            label: const Text('Issue'),
                                          ),
                                          IconButton(
                                            tooltip: 'Edit',
                                            onPressed: () =>
                                                openForm(invoice: inv),
                                            icon: const Icon(
                                              Icons.edit_outlined,
                                              size: 20,
                                            ),
                                          ),
                                          IconButton(
                                            tooltip: 'Delete',
                                            onPressed: () => confirmDelete(inv),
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
  final InvoiceModel invoice;

  const _ListStatusChip({required this.invoice});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final Color bg;
    final Color fg;

    if (invoice.isPaid) {
      bg = colorScheme.primaryContainer;
      fg = colorScheme.onPrimaryContainer;
    } else if (invoice.isCancelled) {
      bg = colorScheme.errorContainer;
      fg = colorScheme.onErrorContainer;
    } else if (invoice.isPartiallyPaid || invoice.isIssued) {
      bg = colorScheme.tertiaryContainer;
      fg = colorScheme.onTertiaryContainer;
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
        invoice.statusLabel,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}
