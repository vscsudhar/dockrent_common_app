import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/billing_pos/invoice_print_preview_view.dart';
import 'package:dockrent_app/ui/views/billing_pos/models/invoice_model.dart';
import 'package:dockrent_app/ui/views/billing_pos/payment_allocation_dialog.dart';
import 'package:dockrent_app/ui/views/billing_pos/services/invoice_service.dart';
import 'package:dockrent_app/ui/views/masters/models/payment_method_model.dart';
import 'package:dockrent_app/ui/widgets/confirm_delete_dialog.dart';
import 'package:flutter/material.dart';

class InvoiceDetailView extends StatefulWidget {
  final int invoiceId;
  final List<PaymentMethodModel> paymentMethods;
  final Future<InvoiceModel> Function(int id) onLoad;
  final Future<void> Function(InvoiceModel invoice) onEdit;
  final Future<String?> Function(
    InvoiceModel invoice,
    List<InvoicePaymentInput> payments,
  ) onIssue;
  final Future<String?> Function(
    InvoiceModel invoice,
    List<InvoicePaymentInput> payments,
  ) onRecordPayments;
  final Future<String?> Function(InvoiceModel invoice) onCancel;
  final Future<String?> Function(InvoiceModel invoice) onDelete;

  const InvoiceDetailView({
    super.key,
    required this.invoiceId,
    required this.paymentMethods,
    required this.onLoad,
    required this.onEdit,
    required this.onIssue,
    required this.onRecordPayments,
    required this.onCancel,
    required this.onDelete,
  });

  static Future<void> show(
    BuildContext context, {
    required int invoiceId,
    required List<PaymentMethodModel> paymentMethods,
    required Future<InvoiceModel> Function(int id) onLoad,
    required Future<void> Function(InvoiceModel invoice) onEdit,
    required Future<String?> Function(
      InvoiceModel invoice,
      List<InvoicePaymentInput> payments,
    ) onIssue,
    required Future<String?> Function(
      InvoiceModel invoice,
      List<InvoicePaymentInput> payments,
    ) onRecordPayments,
    required Future<String?> Function(InvoiceModel invoice) onCancel,
    required Future<String?> Function(InvoiceModel invoice) onDelete,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840, maxHeight: 800),
          child: InvoiceDetailView(
            invoiceId: invoiceId,
            paymentMethods: paymentMethods,
            onLoad: onLoad,
            onEdit: onEdit,
            onIssue: onIssue,
            onRecordPayments: onRecordPayments,
            onCancel: onCancel,
            onDelete: onDelete,
          ),
        ),
      ),
    );
  }

  @override
  State<InvoiceDetailView> createState() => _InvoiceDetailViewState();
}

class _InvoiceDetailViewState extends State<InvoiceDetailView> {
  InvoiceModel? _invoice;
  bool _isLoading = true;
  bool _isActing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final result = await widget.onLoad(widget.invoiceId);
      if (!mounted) return;
      setState(() {
        _invoice = result;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load invoice details.';
        _isLoading = false;
      });
    }
  }

  Future<void> _handleIssue(InvoiceModel invoice) async {
    final payments = await PaymentAllocationDialog.show(
      context,
      title: 'Issue Invoice ${invoice.invoiceNumber}',
      maxAmount: invoice.grandTotal,
      allowZeroPayment: true,
      paymentMethods: widget.paymentMethods,
    );
    if (payments == null || !mounted) return;

    final confirmed = await ConfirmDeleteDialog.show(
      context,
      title: 'Confirm Issue Invoice',
      message:
          'Issuing "${invoice.invoiceNumber}" will deduct tracked product stock from inventory and finalize the invoice. Continue?',
      confirmLabel: 'Issue',
    );
    if (!confirmed || !mounted) return;

    setState(() => _isActing = true);
    final err = await widget.onIssue(invoice, payments);
    if (!mounted) return;
    setState(() => _isActing = false);

    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      await _load();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invoice issued.')),
      );
      await _load();
    }
  }

  Future<void> _handleAddPayment(InvoiceModel invoice) async {
    final payments = await PaymentAllocationDialog.show(
      context,
      title: 'Record Payment (${invoice.invoiceNumber})',
      maxAmount: invoice.balanceAmount,
      allowZeroPayment: false,
      paymentMethods: widget.paymentMethods,
    );
    if (payments == null || payments.isEmpty || !mounted) return;

    final total = payments.fold<double>(0.0, (s, p) => s + p.amount);
    final confirmed = await ConfirmDeleteDialog.show(
      context,
      title: 'Confirm Payment',
      message:
          'Record payment of ${total.toStringAsFixed(2)} for "${invoice.invoiceNumber}"?',
      confirmLabel: 'Record Payment',
    );
    if (!confirmed || !mounted) return;

    setState(() => _isActing = true);
    final err = await widget.onRecordPayments(invoice, payments);
    if (!mounted) return;
    setState(() => _isActing = false);

    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      await _load();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payment recorded.')),
      );
      await _load();
    }
  }

  Future<void> _handleCancel(InvoiceModel invoice) async {
    final confirmed = await ConfirmDeleteDialog.show(
      context,
      title: 'Cancel Invoice',
      message:
          'Cancelling "${invoice.invoiceNumber}" will restore tracked product stock to inventory. Continue?',
      confirmLabel: 'Cancel Invoice',
    );
    if (!confirmed || !mounted) return;

    setState(() => _isActing = true);
    final err = await widget.onCancel(invoice);
    if (!mounted) return;
    setState(() => _isActing = false);

    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      await _load();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invoice cancelled.')),
      );
      await _load();
    }
  }

  Future<void> _handleDelete(InvoiceModel invoice) async {
    final confirmed = await ConfirmDeleteDialog.show(
      context,
      title: 'Delete Draft Invoice',
      message:
          'Are you sure you want to delete draft invoice "${invoice.invoiceNumber}"?',
    );
    if (!confirmed || !mounted) return;

    setState(() => _isActing = true);
    final err = await widget.onDelete(invoice);
    if (!mounted) return;
    setState(() => _isActing = false);

    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      await _load();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Draft invoice deleted.')),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SafeArea(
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
                    _invoice?.invoiceNumber ?? 'Invoice Details',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                if (_invoice != null) ...[
                  IconButton(
                    tooltip: 'Printable Invoice',
                    onPressed: () => InvoicePrintPreviewView.show(
                      context,
                      invoice: _invoice!,
                    ),
                    icon: const Icon(Icons.print_outlined),
                  ),
                  _InvoiceStatusChip(invoice: _invoice!),
                  horizontalSpaceSmall,
                ],
                IconButton(
                  onPressed:
                      _isActing ? null : () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            verticalSpaceSmall,
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Column(
                  children: [
                    Text(_error!, style: TextStyle(color: colorScheme.error)),
                    verticalSpaceSmall,
                    OutlinedButton(
                        onPressed: _load, child: const Text('Retry')),
                  ],
                ),
              )
            else if (_invoice != null)
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Wrap(
                            spacing: 24,
                            runSpacing: 8,
                            children: [
                              _InfoPair(
                                'Customer',
                                _invoice!.displayCustomerName,
                              ),
                              if (_invoice!.customerPhone != null)
                                _InfoPair('Phone', _invoice!.customerPhone!),
                              if (_invoice!.customerEmail != null)
                                _InfoPair('Email', _invoice!.customerEmail!),
                              _InfoPair('Invoice Date', _invoice!.invoiceDate),
                              if (_invoice!.dueDate != null)
                                _InfoPair('Due Date', _invoice!.dueDate!),
                              if (_invoice!.creatorName != null)
                                _InfoPair('Created By', _invoice!.creatorName!),
                              if (_invoice!.billingAddress != null)
                                _InfoPair(
                                  'Billing Address',
                                  _invoice!.billingAddress!,
                                ),
                              if (_invoice!.shippingAddress != null)
                                _InfoPair(
                                  'Shipping Address',
                                  _invoice!.shippingAddress!,
                                ),
                            ],
                          ),
                        ),
                      ),
                      verticalSpaceMedium,
                      Text(
                        'Items (${_invoice!.items.length})',
                        style: theme.textTheme.titleSmall,
                      ),
                      verticalSpaceSmall,
                      LayoutBuilder(
                        builder: (context, constraints) {
                          if (AppBreakpoints.isMobile(constraints.maxWidth)) {
                            return Column(
                              children: _invoice!.items
                                  .map(
                                    (item) => Card(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      child: ListTile(
                                        title: Text(item.description),
                                        subtitle: Text(
                                          '${item.formattedQuantity} ${item.displayUnit} × ${item.formattedUnitPrice}'
                                          '${item.discountAmount > 0 ? ' (-${item.formattedDiscountAmount})' : ''}'
                                          ' • GST ${item.taxPercentage.toStringAsFixed(0)}%',
                                        ),
                                        trailing: Text(
                                          item.formattedLineTotal,
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            );
                          }

                          return SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: DataTable(
                              columns: const [
                                DataColumn(label: Text('Description')),
                                DataColumn(label: Text('Qty'), numeric: true),
                                DataColumn(label: Text('Rate'), numeric: true),
                                DataColumn(label: Text('Disc.'), numeric: true),
                                DataColumn(label: Text('GST'), numeric: true),
                                DataColumn(label: Text('Total'), numeric: true),
                              ],
                              rows: _invoice!.items
                                  .map(
                                    (item) => DataRow(
                                      cells: [
                                        DataCell(Text(item.description)),
                                        DataCell(
                                          Text(
                                            '${item.formattedQuantity} ${item.displayUnit}',
                                          ),
                                        ),
                                        DataCell(Text(item.formattedUnitPrice)),
                                        DataCell(
                                          Text(item.formattedDiscountAmount),
                                        ),
                                        DataCell(
                                          Text(
                                            '${item.taxPercentage.toStringAsFixed(0)}% (${item.formattedTaxAmount})',
                                          ),
                                        ),
                                        DataCell(Text(item.formattedLineTotal)),
                                      ],
                                    ),
                                  )
                                  .toList(),
                            ),
                          );
                        },
                      ),
                      verticalSpaceSmall,
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('Subtotal: ${_invoice!.formattedSubtotal}'),
                              if (_invoice!.itemDiscountAmount > 0)
                                Text(
                                  'Item Discount: -${_invoice!.formattedItemDiscountAmount}',
                                ),
                              if (_invoice!.invoiceDiscountAmount > 0)
                                Text(
                                  'Invoice Discount: -${_invoice!.formattedInvoiceDiscountAmount}',
                                ),
                              Text('Tax: ${_invoice!.formattedTaxAmount}'),
                              if (_invoice!.roundOff != 0)
                                Text(
                                    'Round Off: ${_invoice!.formattedRoundOff}'),
                              const Divider(),
                              Text(
                                'Grand Total: ${_invoice!.formattedGrandTotal}',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text('Paid: ${_invoice!.formattedPaidAmount}'),
                              Text(
                                'Balance: ${_invoice!.formattedBalanceAmount}',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: _invoice!.balanceAmount > 0
                                      ? colorScheme.error
                                      : colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_invoice!.payments.isNotEmpty) ...[
                        verticalSpaceSmall,
                        Text('Payments (${_invoice!.payments.length})',
                            style: theme.textTheme.titleSmall),
                        verticalSpaceTiny,
                        ..._invoice!.payments.map(
                          (p) => Card(
                            margin: const EdgeInsets.only(bottom: 6),
                            child: ListTile(
                              dense: true,
                              title: Text(
                                '${p.paymentMethodName} (${p.paymentMode.toUpperCase()})',
                              ),
                              subtitle: Text(
                                '${p.paymentDate}'
                                '${p.referenceNumber != null ? ' • Ref: ${p.referenceNumber}' : ''}',
                              ),
                              trailing: Text(
                                p.formattedAmount,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (_invoice!.isDraft ||
                          _invoice!.canAcceptPayment ||
                          _invoice!.canCancel) ...[
                        verticalSpaceMedium,
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.end,
                          children: [
                            if (_invoice!.isDraft) ...[
                              OutlinedButton.icon(
                                onPressed: _isActing
                                    ? null
                                    : () async {
                                        await widget.onEdit(_invoice!);
                                        if (mounted) await _load();
                                      },
                                icon: const Icon(Icons.edit_outlined),
                                label: const Text('Edit'),
                              ),
                              FilledButton.icon(
                                onPressed: _isActing
                                    ? null
                                    : () => _handleIssue(_invoice!),
                                icon: const Icon(Icons.check_circle_outline),
                                label: const Text('Issue'),
                              ),
                              TextButton.icon(
                                onPressed: _isActing
                                    ? null
                                    : () => _handleDelete(_invoice!),
                                icon: Icon(
                                  Icons.delete_outline,
                                  color: colorScheme.error,
                                ),
                                label: Text(
                                  'Delete',
                                  style: TextStyle(color: colorScheme.error),
                                ),
                              ),
                            ],
                            if (_invoice!.canAcceptPayment)
                              FilledButton.icon(
                                onPressed: _isActing
                                    ? null
                                    : () => _handleAddPayment(_invoice!),
                                icon: const Icon(Icons.payments_outlined),
                                label: const Text('Add Payment'),
                              ),
                            if (_invoice!.canCancel)
                              OutlinedButton.icon(
                                onPressed: _isActing
                                    ? null
                                    : () => _handleCancel(_invoice!),
                                icon: Icon(
                                  Icons.cancel_outlined,
                                  color: colorScheme.error,
                                ),
                                label: Text(
                                  'Cancel Invoice',
                                  style: TextStyle(color: colorScheme.error),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _InfoPair extends StatelessWidget {
  final String label;
  final String value;
  const _InfoPair(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _InvoiceStatusChip extends StatelessWidget {
  final InvoiceModel invoice;

  const _InvoiceStatusChip({required this.invoice});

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
