import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/billing_pos/services/invoice_service.dart';
import 'package:dockrent_app/ui/views/masters/models/payment_method_model.dart';
import 'package:flutter/material.dart';

class _PaymentRowDraft {
  int? paymentMethodId;
  final TextEditingController amountController;
  final TextEditingController referenceController;
  final TextEditingController notesController;

  _PaymentRowDraft({
    this.paymentMethodId,
    String amount = '',
    String reference = '',
    String notes = '',
  })  : amountController = TextEditingController(text: amount),
        referenceController = TextEditingController(text: reference),
        notesController = TextEditingController(text: notes);

  void dispose() {
    amountController.dispose();
    referenceController.dispose();
    notesController.dispose();
  }
}

class PaymentAllocationDialog extends StatefulWidget {
  final String title;
  final double maxAmount;
  final bool allowZeroPayment;
  final List<PaymentMethodModel> paymentMethods;

  const PaymentAllocationDialog({
    super.key,
    required this.title,
    required this.maxAmount,
    this.allowZeroPayment = false,
    required this.paymentMethods,
  });

  static Future<List<InvoicePaymentInput>?> show(
    BuildContext context, {
    required String title,
    required double maxAmount,
    bool allowZeroPayment = false,
    required List<PaymentMethodModel> paymentMethods,
  }) {
    return showDialog<List<InvoicePaymentInput>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 680),
          child: PaymentAllocationDialog(
            title: title,
            maxAmount: maxAmount,
            allowZeroPayment: allowZeroPayment,
            paymentMethods: paymentMethods,
          ),
        ),
      ),
    );
  }

  @override
  State<PaymentAllocationDialog> createState() =>
      _PaymentAllocationDialogState();
}

class _PaymentAllocationDialogState extends State<PaymentAllocationDialog> {
  final List<_PaymentRowDraft> _rows = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    final defaultMethod = widget.paymentMethods.isNotEmpty
        ? widget.paymentMethods.firstWhere(
            (m) => m.isDefault,
            orElse: () => widget.paymentMethods.first,
          )
        : null;

    if (!widget.allowZeroPayment || widget.maxAmount > 0) {
      _rows.add(
        _PaymentRowDraft(
          paymentMethodId: defaultMethod?.id,
          amount: widget.maxAmount > 0
              ? widget.maxAmount.toStringAsFixed(2)
              : '0.00',
        ),
      );
    }
  }

  @override
  void dispose() {
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  PaymentMethodModel? _findMethod(int? id) {
    if (id == null) return null;
    for (final m in widget.paymentMethods) {
      if (m.id == id) return m;
    }
    return null;
  }

  double _totalEntered() {
    double sum = 0.0;
    for (final row in _rows) {
      sum += double.tryParse(row.amountController.text.trim()) ?? 0.0;
    }
    return (sum * 100).roundToDouble() / 100;
  }

  void _addSplitRow() {
    final remaining =
        ((widget.maxAmount - _totalEntered()).clamp(0.0, widget.maxAmount) *
                    100)
                .roundToDouble() /
            100;
    final defaultMethod =
        widget.paymentMethods.isNotEmpty ? widget.paymentMethods.first : null;
    setState(() {
      _rows.add(
        _PaymentRowDraft(
          paymentMethodId: defaultMethod?.id,
          amount: remaining.toStringAsFixed(2),
        ),
      );
    });
  }

  void _submit() {
    if (_rows.isEmpty) {
      if (widget.allowZeroPayment) {
        Navigator.of(context).pop(const <InvoicePaymentInput>[]);
        return;
      }
      setState(() => _error = 'Add at least one payment.');
      return;
    }

    final inputs = <InvoicePaymentInput>[];
    double sum = 0.0;

    for (var i = 0; i < _rows.length; i++) {
      final row = _rows[i];
      final method = _findMethod(row.paymentMethodId);
      if (method == null) {
        setState(() => _error = 'Select a payment method for row ${i + 1}.');
        return;
      }
      final amount = double.tryParse(row.amountController.text.trim());
      if (amount == null || amount <= 0) {
        setState(
          () =>
              _error = 'Payment amount must be greater than 0 in row ${i + 1}.',
        );
        return;
      }
      final ref = row.referenceController.text.trim();
      if (method.requiresReference && ref.isEmpty) {
        setState(
          () => _error = 'Reference number is required for ${method.name}.',
        );
        return;
      }

      sum = ((sum + amount) * 100).roundToDouble() / 100;
      inputs.add(
        InvoicePaymentInput(
          paymentMethodId: method.id,
          amount: amount,
          referenceNumber: ref.isEmpty ? null : ref,
          notes: row.notesController.text.trim().isEmpty
              ? null
              : row.notesController.text.trim(),
        ),
      );
    }

    if (sum > widget.maxAmount + 0.001) {
      setState(
        () => _error =
            'Total payment (${sum.toStringAsFixed(2)}) exceeds balance (${widget.maxAmount.toStringAsFixed(2)}).',
      );
      return;
    }

    Navigator.of(context).pop(inputs);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final total = _totalEntered();

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(widget.title, style: theme.textTheme.titleLarge),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          Text(
            'Outstanding / Payable: ${widget.maxAmount.toStringAsFixed(2)}',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          verticalSpaceSmall,
          if (_error != null) ...[
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _error!,
                style: TextStyle(color: colorScheme.onErrorContainer),
              ),
            ),
            verticalSpaceSmall,
          ],
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  ...List.generate(_rows.length, (index) {
                    final row = _rows[index];
                    final method = _findMethod(row.paymentMethodId);

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: DropdownButtonFormField<int?>(
                                    initialValue: row.paymentMethodId,
                                    isExpanded: true,
                                    decoration: const InputDecoration(
                                      labelText: 'Payment Method *',
                                    ),
                                    items: widget.paymentMethods
                                        .map(
                                          (m) => DropdownMenuItem<int?>(
                                            value: m.id,
                                            child: Text(
                                              '${m.name} (${m.typeLabel})',
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (v) => setState(
                                      () => row.paymentMethodId = v,
                                    ),
                                  ),
                                ),
                                if (_rows.length > 1 || widget.allowZeroPayment)
                                  IconButton(
                                    tooltip: 'Remove Payment',
                                    onPressed: () {
                                      setState(() {
                                        final removed = _rows.removeAt(index);
                                        removed.dispose();
                                      });
                                    },
                                    icon: Icon(
                                      Icons.delete_outline,
                                      color: colorScheme.error,
                                    ),
                                  ),
                              ],
                            ),
                            verticalSpaceSmall,
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: row.amountController,
                                    onChanged: (_) => setState(() {}),
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                    decoration: const InputDecoration(
                                      labelText: 'Amount *',
                                    ),
                                  ),
                                ),
                                horizontalSpaceSmall,
                                Expanded(
                                  child: TextFormField(
                                    controller: row.referenceController,
                                    decoration: InputDecoration(
                                      labelText:
                                          method?.requiresReference == true
                                              ? 'Reference # *'
                                              : 'Reference #',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed:
                          widget.paymentMethods.isEmpty ? null : _addSplitRow,
                      icon: const Icon(Icons.add),
                      label: const Text('Add Split Payment'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          verticalSpaceSmall,
          Text(
            'Total Entering: ${total.toStringAsFixed(2)}',
            textAlign: TextAlign.right,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          verticalSpaceMedium,
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              if (widget.allowZeroPayment) ...[
                horizontalSpaceSmall,
                OutlinedButton(
                  onPressed: () =>
                      Navigator.of(context).pop(const <InvoicePaymentInput>[]),
                  child: const Text('Issue Unpaid (Credit)'),
                ),
              ],
              horizontalSpaceSmall,
              FilledButton(
                onPressed: _submit,
                child: const Text('Confirm'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
