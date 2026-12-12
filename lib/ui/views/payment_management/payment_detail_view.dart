import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/billing_pos/models/invoice_model.dart';
import 'package:dockrent_app/ui/views/payment_management/models/payment_model.dart';
import 'package:dockrent_app/ui/views/payment_management/services/payment_service.dart';
import 'package:dockrent_app/ui/views/purchase/models/purchase_model.dart';
import 'package:dockrent_app/ui/widgets/confirm_delete_dialog.dart';
import 'package:flutter/material.dart';

class PaymentDetailView extends StatefulWidget {
  final int paymentId;
  final Future<PaymentModel> Function(int id) onLoad;
  final Future<List<InvoiceModel>> Function(int customerId)
      onLoadEligibleInvoices;
  final Future<List<PurchaseModel>> Function(int vendorId)
      onLoadEligiblePurchases;
  final Future<String?> Function(
    int paymentId,
    List<PaymentAllocationInput> allocations,
  ) onAddAllocations;
  final Future<String?> Function(int paymentId, int allocationId)
      onRemoveAllocation;
  final Future<String?> Function(int paymentId) onReverse;

  const PaymentDetailView({
    super.key,
    required this.paymentId,
    required this.onLoad,
    required this.onLoadEligibleInvoices,
    required this.onLoadEligiblePurchases,
    required this.onAddAllocations,
    required this.onRemoveAllocation,
    required this.onReverse,
  });

  static Future<void> show(
    BuildContext context, {
    required int paymentId,
    required Future<PaymentModel> Function(int id) onLoad,
    required Future<List<InvoiceModel>> Function(int customerId)
        onLoadEligibleInvoices,
    required Future<List<PurchaseModel>> Function(int vendorId)
        onLoadEligiblePurchases,
    required Future<String?> Function(
      int paymentId,
      List<PaymentAllocationInput> allocations,
    ) onAddAllocations,
    required Future<String?> Function(int paymentId, int allocationId)
        onRemoveAllocation,
    required Future<String?> Function(int paymentId) onReverse,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780, maxHeight: 780),
          child: PaymentDetailView(
            paymentId: paymentId,
            onLoad: onLoad,
            onLoadEligibleInvoices: onLoadEligibleInvoices,
            onLoadEligiblePurchases: onLoadEligiblePurchases,
            onAddAllocations: onAddAllocations,
            onRemoveAllocation: onRemoveAllocation,
            onReverse: onReverse,
          ),
        ),
      ),
    );
  }

  @override
  State<PaymentDetailView> createState() => _PaymentDetailViewState();
}

class _PaymentDetailViewState extends State<PaymentDetailView> {
  PaymentModel? _payment;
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
      final result = await widget.onLoad(widget.paymentId);
      if (!mounted) return;
      setState(() {
        _payment = result;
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
        _error = 'Failed to load payment details.';
        _isLoading = false;
      });
    }
  }

  Future<void> _handleAllocateRemaining(PaymentModel payment) async {
    setState(() => _isActing = true);
    List<Map<String, dynamic>> docs = [];
    try {
      if (payment.isCustomerReceipt && payment.customerId != null) {
        final invoices =
            await widget.onLoadEligibleInvoices(payment.customerId!);
        docs = invoices
            .map((inv) => {
                  'type': 'invoice',
                  'id': inv.id,
                  'number': inv.invoiceNumber,
                  'max': inv.balanceAmount,
                  'hasKnownBalance': true,
                })
            .toList();
      } else if (payment.isVendorPayment && payment.vendorId != null) {
        final purchases =
            await widget.onLoadEligiblePurchases(payment.vendorId!);
        docs = purchases
            .map((p) => {
                  'type': 'purchase',
                  'id': p.id,
                  'number': p.purchaseNumber,
                  'max': p.grandTotal,
                  'hasKnownBalance': false,
                })
            .toList();
      }
    } finally {
      if (mounted) setState(() => _isActing = false);
    }

    if (!mounted) return;
    if (docs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No eligible documents to allocate.')),
      );
      return;
    }

    final controllers = {
      for (final d in docs) d['id'] as int: TextEditingController(text: '0.00'),
    };
    String? dialogError;

    final allocations = await showDialog<List<PaymentAllocationInput>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            'Allocate Advance (${payment.formattedUnallocatedAmount})',
          ),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (dialogError != null) ...[
                    Text(
                      dialogError!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    verticalSpaceSmall,
                  ],
                  ...docs.map((d) {
                    final id = d['id'] as int;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              d['hasKnownBalance'] == true
                                  ? '${d['number']} (Due ${(d['max'] as double).toStringAsFixed(2)})'
                                  : '${d['number']} (Purchase Total ${(d['max'] as double).toStringAsFixed(2)} • Balance verified by server)',
                            ),
                          ),
                          SizedBox(
                            width: 110,
                            child: TextField(
                              controller: controllers[id],
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: const InputDecoration(
                                labelText: 'Amount',
                                isDense: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final list = <PaymentAllocationInput>[];
                double sum = 0.0;
                for (final d in docs) {
                  final id = d['id'] as int;
                  final val =
                      double.tryParse(controllers[id]!.text.trim()) ?? 0.0;
                  if (val > 0) {
                    if (val > (d['max'] as double) + 0.001) {
                      final limitLabel = d['hasKnownBalance'] == true
                          ? 'due balance'
                          : 'purchase total';
                      setDialogState(
                        () => dialogError =
                            'Amount for ${d['number']} exceeds $limitLabel.',
                      );
                      return;
                    }
                    sum += val;
                    list.add(
                      PaymentAllocationInput(
                        documentType: d['type'] as String,
                        documentId: id,
                        allocatedAmount: val,
                      ),
                    );
                  }
                }
                if (list.isEmpty) {
                  setDialogState(
                    () => dialogError = 'Enter at least one allocation amount.',
                  );
                  return;
                }
                if (sum > payment.unallocatedAmount + 0.001) {
                  setDialogState(
                    () => dialogError =
                        'Total exceeds unallocated balance (${payment.formattedUnallocatedAmount}).',
                  );
                  return;
                }
                Navigator.of(dialogContext).pop(list);
              },
              child: const Text('Allocate'),
            ),
          ],
        ),
      ),
    );
    for (final c in controllers.values) {
      c.dispose();
    }
    if (allocations == null || !mounted) return;

    setState(() => _isActing = true);
    final err = await widget.onAddAllocations(payment.id, allocations);
    if (!mounted) return;
    setState(() => _isActing = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(err ?? 'Allocations updated.')),
    );
    await _load();
  }

  Future<void> _handleRemoveAllocation(
    PaymentModel payment,
    PaymentAllocationModel allocation,
  ) async {
    final confirmed = await ConfirmDeleteDialog.show(
      context,
      title: 'Remove Allocation',
      message:
          'Remove allocation of ${allocation.formattedAmount} from ${allocation.documentNumber ?? allocation.documentTypeLabel}? The document balance will be restored.',
      confirmLabel: 'Remove',
    );
    if (!confirmed || !mounted) return;

    setState(() => _isActing = true);
    final err = await widget.onRemoveAllocation(payment.id, allocation.id);
    if (!mounted) return;
    setState(() => _isActing = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(err ?? 'Allocation removed.')),
    );
    await _load();
  }

  Future<void> _handleReverse(PaymentModel payment) async {
    final confirmed = await ConfirmDeleteDialog.show(
      context,
      title: 'Reverse Payment',
      message:
          'Reversing "${payment.paymentNumber}" will restore all allocated invoice/purchase balances and mark this payment as Reversed. It does NOT automatically issue a cash/bank refund. Continue?',
      confirmLabel: 'Reverse Payment',
    );
    if (!confirmed || !mounted) return;

    setState(() => _isActing = true);
    final err = await widget.onReverse(payment.id);
    if (!mounted) return;
    setState(() => _isActing = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(err ?? 'Payment reversed.')),
    );
    await _load();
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
                    _payment?.paymentNumber ?? 'Payment Details',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                if (_payment != null) ...[
                  _PaymentStatusChip(payment: _payment!),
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
            else if (_payment != null)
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
                              _InfoPair('Party', _payment!.displayPartyName),
                              _InfoPair('Party Type', _payment!.partyTypeLabel),
                              _InfoPair('Type', _payment!.paymentTypeLabel),
                              _InfoPair('Date', _payment!.paymentDate),
                              _InfoPair(
                                  'Total', _payment!.formattedTotalAmount),
                              _InfoPair(
                                'Allocated',
                                _payment!.formattedAllocatedAmount,
                              ),
                              _InfoPair(
                                'Unallocated',
                                _payment!.formattedUnallocatedAmount,
                              ),
                              if (_payment!.creatorName != null)
                                _InfoPair('Created By', _payment!.creatorName!),
                              if (_payment!.notes != null)
                                _InfoPair('Notes', _payment!.notes!),
                            ],
                          ),
                        ),
                      ),
                      verticalSpaceMedium,
                      Text(
                        'Transactions (${_payment!.transactions.length})',
                        style: theme.textTheme.titleSmall,
                      ),
                      verticalSpaceTiny,
                      ..._payment!.transactions.map(
                        (tx) => Card(
                          margin: const EdgeInsets.only(bottom: 6),
                          child: ListTile(
                            dense: true,
                            title: Text(
                              '${tx.paymentMethodName} (${tx.paymentMode.toUpperCase()})',
                            ),
                            subtitle: Text(
                              '${tx.transactionDate}'
                              '${tx.referenceNumber != null ? ' • Ref: ${tx.referenceNumber}' : ''}',
                            ),
                            trailing: Text(
                              tx.formattedAmount,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                      verticalSpaceMedium,
                      Text(
                        'Allocations (${_payment!.allocations.length})',
                        style: theme.textTheme.titleSmall,
                      ),
                      verticalSpaceTiny,
                      if (_payment!.allocations.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text('No document allocations.'),
                        )
                      else
                        ..._payment!.allocations.map(
                          (alloc) => Card(
                            margin: const EdgeInsets.only(bottom: 6),
                            child: ListTile(
                              dense: true,
                              title: Text(
                                '${alloc.documentTypeLabel}: ${alloc.documentNumber ?? '#${alloc.documentId}'}',
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    alloc.formattedAmount,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (!_payment!.isReversed)
                                    IconButton(
                                      tooltip: 'Remove Allocation',
                                      onPressed: _isActing
                                          ? null
                                          : () => _handleRemoveAllocation(
                                                _payment!,
                                                alloc,
                                              ),
                                      icon: Icon(
                                        Icons.delete_outline,
                                        color: colorScheme.error,
                                        size: 20,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      if (_payment!.canAllocate || _payment!.canReverse) ...[
                        verticalSpaceMedium,
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.end,
                          children: [
                            if (_payment!.canAllocate)
                              FilledButton.icon(
                                onPressed: _isActing
                                    ? null
                                    : () => _handleAllocateRemaining(_payment!),
                                icon: const Icon(Icons.link_outlined),
                                label: const Text('Allocate Advance'),
                              ),
                            if (_payment!.canReverse)
                              OutlinedButton.icon(
                                onPressed: _isActing
                                    ? null
                                    : () => _handleReverse(_payment!),
                                icon: Icon(
                                  Icons.undo_outlined,
                                  color: colorScheme.error,
                                ),
                                label: Text(
                                  'Reverse Payment',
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

class _PaymentStatusChip extends StatelessWidget {
  final PaymentModel payment;
  const _PaymentStatusChip({required this.payment});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final Color bg;
    final Color fg;

    if (payment.isCompleted) {
      bg = colorScheme.primaryContainer;
      fg = colorScheme.onPrimaryContainer;
    } else if (payment.isReversed) {
      bg = colorScheme.errorContainer;
      fg = colorScheme.onErrorContainer;
    } else if (payment.isPartiallyAllocated) {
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
        payment.statusLabel,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}
