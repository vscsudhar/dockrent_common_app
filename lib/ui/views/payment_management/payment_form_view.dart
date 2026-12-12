import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/billing_pos/models/invoice_model.dart';
import 'package:dockrent_app/ui/views/customer/models/customer_model.dart';
import 'package:dockrent_app/ui/views/masters/models/payment_method_model.dart';
import 'package:dockrent_app/ui/views/payment_management/models/payment_model.dart';
import 'package:dockrent_app/ui/views/payment_management/services/payment_service.dart';
import 'package:dockrent_app/ui/views/purchase/models/purchase_model.dart';
import 'package:dockrent_app/ui/views/vendors/models/vendor_model.dart';
import 'package:flutter/material.dart';

typedef SavePaymentCallback = Future<PaymentModel> Function({
  required String partyType,
  int? customerId,
  int? vendorId,
  required String paymentDate,
  String? notes,
  required List<PaymentTransactionInput> transactions,
  List<PaymentAllocationInput> allocations,
});

class _TxRowDraft {
  int? paymentMethodId;
  final TextEditingController amountController;
  final TextEditingController referenceController;

  _TxRowDraft({
    this.paymentMethodId,
    String amount = '',
    String reference = '',
  })  : amountController = TextEditingController(text: amount),
        referenceController = TextEditingController(text: reference);

  void dispose() {
    amountController.dispose();
    referenceController.dispose();
  }
}

class _EligibleDocument {
  final String documentType;
  final int documentId;
  final String documentNumber;
  final String date;
  final double total;
  final double? knownOutstanding;
  final TextEditingController allocController;

  _EligibleDocument({
    required this.documentType,
    required this.documentId,
    required this.documentNumber,
    required this.date,
    required this.total,
    this.knownOutstanding,
  }) : allocController = TextEditingController(text: '0.00');

  void dispose() {
    allocController.dispose();
  }
}

class PaymentFormView extends StatefulWidget {
  final List<CustomerModel> customers;
  final List<VendorModel> vendors;
  final List<PaymentMethodModel> paymentMethods;
  final Future<List<InvoiceModel>> Function(int customerId)
      onLoadEligibleInvoices;
  final Future<List<PurchaseModel>> Function(int vendorId)
      onLoadEligiblePurchases;
  final SavePaymentCallback onSave;

  const PaymentFormView({
    super.key,
    required this.customers,
    required this.vendors,
    required this.paymentMethods,
    required this.onLoadEligibleInvoices,
    required this.onLoadEligiblePurchases,
    required this.onSave,
  });

  static Future<bool> show(
    BuildContext context, {
    required List<CustomerModel> customers,
    required List<VendorModel> vendors,
    required List<PaymentMethodModel> paymentMethods,
    required Future<List<InvoiceModel>> Function(int customerId)
        onLoadEligibleInvoices,
    required Future<List<PurchaseModel>> Function(int vendorId)
        onLoadEligiblePurchases,
    required SavePaymentCallback onSave,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840, maxHeight: 780),
          child: PaymentFormView(
            customers: customers,
            vendors: vendors,
            paymentMethods: paymentMethods,
            onLoadEligibleInvoices: onLoadEligibleInvoices,
            onLoadEligiblePurchases: onLoadEligiblePurchases,
            onSave: onSave,
          ),
        ),
      ),
    );
    return result ?? false;
  }

  @override
  State<PaymentFormView> createState() => _PaymentFormViewState();
}

class _PaymentFormViewState extends State<PaymentFormView> {
  String _partyType = 'customer';
  int? _customerId;
  int? _vendorId;
  late final TextEditingController _paymentDateController;
  late final TextEditingController _notesController;

  final List<_TxRowDraft> _txRows = [];
  final List<_EligibleDocument> _eligibleDocs = [];
  bool _loadingDocs = false;
  bool _isSaving = false;
  Map<String, String> _fieldErrors = const {};
  String? _formError;

  @override
  void initState() {
    super.initState();
    final today = DateTime.now().toIso8601String().split('T').first;
    _paymentDateController = TextEditingController(text: today);
    _notesController = TextEditingController();

    final defaultMethod = widget.paymentMethods.isNotEmpty
        ? widget.paymentMethods.firstWhere(
            (m) => m.isDefault,
            orElse: () => widget.paymentMethods.first,
          )
        : null;
    _txRows.add(_TxRowDraft(paymentMethodId: defaultMethod?.id));
  }

  @override
  void dispose() {
    _paymentDateController.dispose();
    _notesController.dispose();
    for (final row in _txRows) {
      row.dispose();
    }
    for (final doc in _eligibleDocs) {
      doc.dispose();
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

  double _round2(double v) => (v * 100).roundToDouble() / 100;

  double _txTotal() {
    double sum = 0.0;
    for (final r in _txRows) {
      sum += double.tryParse(r.amountController.text.trim()) ?? 0.0;
    }
    return _round2(sum);
  }

  double _allocTotal() {
    double sum = 0.0;
    for (final d in _eligibleDocs) {
      sum += double.tryParse(d.allocController.text.trim()) ?? 0.0;
    }
    return _round2(sum);
  }

  Future<void> _loadDocsForCustomer(int customerId) async {
    setState(() => _loadingDocs = true);
    try {
      final invoices = await widget.onLoadEligibleInvoices(customerId);
      if (!mounted) return;
      for (final d in _eligibleDocs) {
        d.dispose();
      }
      _eligibleDocs
        ..clear()
        ..addAll(
          invoices.map(
            (inv) => _EligibleDocument(
              documentType: 'invoice',
              documentId: inv.id,
              documentNumber: inv.invoiceNumber,
              date: inv.invoiceDate,
              total: inv.grandTotal,
              knownOutstanding: inv.balanceAmount,
            ),
          ),
        );
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingDocs = false);
    }
  }

  Future<void> _loadDocsForVendor(int vendorId) async {
    setState(() => _loadingDocs = true);
    try {
      final purchases = await widget.onLoadEligiblePurchases(vendorId);
      if (!mounted) return;
      for (final d in _eligibleDocs) {
        d.dispose();
      }
      _eligibleDocs
        ..clear()
        ..addAll(
          purchases.map(
            (p) => _EligibleDocument(
              documentType: 'purchase',
              documentId: p.id,
              documentNumber: p.purchaseNumber,
              date: p.purchaseDate,
              total: p.grandTotal,
            ),
          ),
        );
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingDocs = false);
    }
  }

  Future<void> _pickDate() async {
    final initial =
        DateTime.tryParse(_paymentDateController.text.trim()) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() {
        _paymentDateController.text = picked.toIso8601String().split('T').first;
      });
    }
  }

  Future<void> _submit() async {
    final errors = <String, String>{};
    if (_partyType == 'customer' && _customerId == null) {
      errors['customer_id'] = 'Customer is required.';
    }
    if (_partyType == 'vendor' && _vendorId == null) {
      errors['vendor_id'] = 'Vendor is required.';
    }
    final paymentDate = _paymentDateController.text.trim();
    if (paymentDate.isEmpty) {
      errors['payment_date'] = 'Payment date is required.';
    }

    final txInputs = <PaymentTransactionInput>[];
    for (var i = 0; i < _txRows.length; i++) {
      final row = _txRows[i];
      final method = _findMethod(row.paymentMethodId);
      if (method == null) {
        errors['transactions.$i.payment_method_id'] =
            'Select a payment method.';
      }
      final amount = double.tryParse(row.amountController.text.trim());
      if (amount == null || amount <= 0) {
        errors['transactions.$i.amount'] = 'Amount must be greater than 0.';
      }
      final ref = row.referenceController.text.trim();
      if (method?.requiresReference == true && ref.isEmpty) {
        errors['transactions.$i.reference_number'] =
            'Reference number is required for ${method!.name}.';
      }
      if (method != null && amount != null && amount > 0) {
        txInputs.add(
          PaymentTransactionInput(
            paymentMethodId: method.id,
            amount: amount,
            referenceNumber: ref.isEmpty ? null : ref,
          ),
        );
      }
    }

    final txTotal = _txTotal();
    final allocInputs = <PaymentAllocationInput>[];
    final submittedAllocDocIds = <int>[];
    double allocTotal = 0.0;
    for (final doc in _eligibleDocs) {
      final val = double.tryParse(doc.allocController.text.trim()) ?? 0.0;
      if (val < 0) {
        errors['doc_${doc.documentId}'] = 'Cannot be negative';
        errors['allocations'] = 'Allocation amount cannot be negative.';
        break;
      }
      if (val > 0) {
        final maxLimit = doc.knownOutstanding ?? doc.total;
        if (val > maxLimit + 0.001) {
          final label =
              doc.knownOutstanding != null ? 'outstanding' : 'purchase total';
          errors['doc_${doc.documentId}'] =
              'Exceeds ${maxLimit.toStringAsFixed(2)}';
          errors['allocations'] =
              'Allocation for ${doc.documentNumber} exceeds $label (${maxLimit.toStringAsFixed(2)}).';
          break;
        }
        allocTotal = _round2(allocTotal + val);
        submittedAllocDocIds.add(doc.documentId);
        allocInputs.add(
          PaymentAllocationInput(
            documentType: doc.documentType,
            documentId: doc.documentId,
            allocatedAmount: val,
          ),
        );
      }
    }

    if (allocTotal > txTotal + 0.001) {
      errors['allocations'] =
          'Total allocated (${allocTotal.toStringAsFixed(2)}) exceeds payment total (${txTotal.toStringAsFixed(2)}).';
    }

    if (errors.isNotEmpty) {
      setState(() {
        _fieldErrors = errors;
        _formError = errors['allocations'] ?? 'Please fix highlighted fields.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _fieldErrors = const {};
      _formError = null;
    });

    try {
      await widget.onSave(
        partyType: _partyType,
        customerId: _partyType == 'customer' ? _customerId : null,
        vendorId: _partyType == 'vendor' ? _vendorId : null,
        paymentDate: paymentDate,
        notes: _notesController.text,
        transactions: txInputs,
        allocations: allocInputs,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      final mapped = <String, String>{};
      final allocMessages = <String>[];
      e.errors.forEach((key, messages) {
        if (messages.isEmpty) return;
        mapped[key] = messages.first;
        final match = RegExp(r'^allocations\.(\d+)\.').firstMatch(key);
        if (match != null) {
          final idx = int.tryParse(match.group(1) ?? '');
          if (idx != null && idx < submittedAllocDocIds.length) {
            mapped['doc_${submittedAllocDocIds[idx]}'] = messages.first;
          }
          allocMessages.add(messages.first);
        } else if (key == 'allocations') {
          allocMessages.add(messages.first);
        }
      });
      final bannerMessage =
          allocMessages.isNotEmpty && !e.message.contains(allocMessages.first)
              ? '${e.message} ${allocMessages.first}'.trim()
              : (e.message.trim().isNotEmpty
                  ? e.message
                  : (mapped.values.isNotEmpty
                      ? mapped.values.first
                      : 'Validation failed.'));
      setState(() {
        _fieldErrors = mapped;
        _formError = bannerMessage;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _formError = 'Failed to record payment.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final txTotal = _txTotal();
    final allocTotal = _allocTotal();
    final unallocated =
        _round2((txTotal - allocTotal).clamp(0.0, double.infinity));

    return Padding(
      padding: const EdgeInsets.all(20),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isMobile = AppBreakpoints.isMobile(constraints.maxWidth);

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _partyType == 'customer'
                          ? 'New Customer Receipt'
                          : 'New Vendor Payment',
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    onPressed: _isSaving
                        ? null
                        : () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              verticalSpaceSmall,
              if (_formError != null) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _formError!,
                    style: TextStyle(color: colorScheme.onErrorContainer),
                  ),
                ),
                verticalSpaceSmall,
              ],
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment<String>(
                            value: 'customer',
                            label: Text('Customer Receipt'),
                          ),
                          ButtonSegment<String>(
                            value: 'vendor',
                            label: Text('Vendor Payment'),
                          ),
                        ],
                        selected: {_partyType},
                        onSelectionChanged: _isSaving
                            ? null
                            : (sel) {
                                setState(() {
                                  _partyType = sel.first;
                                  _customerId = null;
                                  _vendorId = null;
                                  for (final d in _eligibleDocs) {
                                    d.dispose();
                                  }
                                  _eligibleDocs.clear();
                                });
                              },
                      ),
                      verticalSpaceSmall,
                      if (_partyType == 'customer')
                        DropdownButtonFormField<int?>(
                          initialValue: _customerId,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'Customer *',
                            errorText: _fieldErrors['customer_id'],
                          ),
                          items: widget.customers
                              .map(
                                (c) => DropdownMenuItem<int?>(
                                  value: c.id,
                                  child: Text(
                                    '${c.name} (${c.customerCode})',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: _isSaving
                              ? null
                              : (v) {
                                  setState(() => _customerId = v);
                                  if (v != null) _loadDocsForCustomer(v);
                                },
                        )
                      else
                        DropdownButtonFormField<int?>(
                          initialValue: _vendorId,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'Vendor *',
                            errorText: _fieldErrors['vendor_id'],
                          ),
                          items: widget.vendors
                              .map(
                                (v) => DropdownMenuItem<int?>(
                                  value: v.id,
                                  child: Text(
                                    '${v.name} (${v.vendorCode})',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: _isSaving
                              ? null
                              : (v) {
                                  setState(() => _vendorId = v);
                                  if (v != null) _loadDocsForVendor(v);
                                },
                        ),
                      verticalSpaceSmall,
                      if (isMobile) ...[
                        TextFormField(
                          controller: _paymentDateController,
                          enabled: !_isSaving,
                          decoration: InputDecoration(
                            labelText: 'Payment Date (YYYY-MM-DD) *',
                            errorText: _fieldErrors['payment_date'],
                            suffixIcon: IconButton(
                              onPressed: _isSaving ? null : _pickDate,
                              icon: const Icon(Icons.calendar_today),
                            ),
                          ),
                        ),
                        verticalSpaceSmall,
                        TextFormField(
                          controller: _notesController,
                          enabled: !_isSaving,
                          decoration: const InputDecoration(labelText: 'Notes'),
                        ),
                      ] else
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _paymentDateController,
                                enabled: !_isSaving,
                                decoration: InputDecoration(
                                  labelText: 'Payment Date (YYYY-MM-DD) *',
                                  errorText: _fieldErrors['payment_date'],
                                  suffixIcon: IconButton(
                                    onPressed: _isSaving ? null : _pickDate,
                                    icon: const Icon(Icons.calendar_today),
                                  ),
                                ),
                              ),
                            ),
                            horizontalSpaceSmall,
                            Expanded(
                              child: TextFormField(
                                controller: _notesController,
                                enabled: !_isSaving,
                                decoration:
                                    const InputDecoration(labelText: 'Notes'),
                              ),
                            ),
                          ],
                        ),
                      verticalSpaceMedium,
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Payment Methods (Split Supported)',
                              style: theme.textTheme.titleSmall),
                          TextButton.icon(
                            onPressed: _isSaving
                                ? null
                                : () {
                                    final def = widget.paymentMethods.isNotEmpty
                                        ? widget.paymentMethods.first.id
                                        : null;
                                    setState(
                                      () => _txRows.add(
                                          _TxRowDraft(paymentMethodId: def)),
                                    );
                                  },
                            icon: const Icon(Icons.add),
                            label: const Text('Add Method'),
                          ),
                        ],
                      ),
                      ...List.generate(_txRows.length, (i) {
                        final row = _txRows[i];
                        final method = _findMethod(row.paymentMethodId);
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: DropdownButtonFormField<int?>(
                                        initialValue: row.paymentMethodId,
                                        isExpanded: true,
                                        decoration: InputDecoration(
                                          labelText: 'Method *',
                                          errorText: _fieldErrors[
                                              'transactions.$i.payment_method_id'],
                                        ),
                                        items: widget.paymentMethods
                                            .map(
                                              (m) => DropdownMenuItem<int?>(
                                                value: m.id,
                                                child: Text(
                                                  '${m.name} (${m.typeLabel})',
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            )
                                            .toList(),
                                        onChanged: _isSaving
                                            ? null
                                            : (v) => setState(
                                                  () => row.paymentMethodId = v,
                                                ),
                                      ),
                                    ),
                                    if (_txRows.length > 1)
                                      IconButton(
                                        tooltip: 'Remove Method',
                                        onPressed: _isSaving
                                            ? null
                                            : () {
                                                setState(() {
                                                  final rem =
                                                      _txRows.removeAt(i);
                                                  rem.dispose();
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
                                        enabled: !_isSaving,
                                        onChanged: (_) => setState(() {}),
                                        keyboardType: const TextInputType
                                            .numberWithOptions(
                                          decimal: true,
                                        ),
                                        decoration: InputDecoration(
                                          labelText: 'Amount *',
                                          errorText: _fieldErrors[
                                              'transactions.$i.amount'],
                                        ),
                                      ),
                                    ),
                                    horizontalSpaceSmall,
                                    Expanded(
                                      child: TextFormField(
                                        controller: row.referenceController,
                                        enabled: !_isSaving,
                                        decoration: InputDecoration(
                                          labelText:
                                              method?.requiresReference == true
                                                  ? 'Reference # *'
                                                  : 'Reference #',
                                          errorText: _fieldErrors[
                                              'transactions.$i.reference_number'],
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
                      verticalSpaceSmall,
                      Text(
                        _partyType == 'customer'
                            ? 'Allocate to Outstanding Invoices (Optional — leave 0 for Advance)'
                            : 'Allocate to Received Purchases (Optional — leave 0 for Advance)',
                        style: theme.textTheme.titleSmall,
                      ),
                      verticalSpaceTiny,
                      if (_loadingDocs)
                        const Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (_eligibleDocs.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            'No eligible documents loaded. Payment will be recorded as an unallocated advance.',
                          ),
                        )
                      else
                        ..._eligibleDocs.map(
                          (doc) => Card(
                            margin: const EdgeInsets.only(bottom: 6),
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${doc.documentNumber} (${doc.date})',
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          doc.knownOutstanding != null
                                              ? 'Total: ${doc.total.toStringAsFixed(2)} • Due: ${doc.knownOutstanding!.toStringAsFixed(2)}'
                                              : 'Purchase Total: ${doc.total.toStringAsFixed(2)} (Balance verified by server)',
                                          style: theme.textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(
                                    width: 140,
                                    child: TextFormField(
                                      controller: doc.allocController,
                                      enabled: !_isSaving,
                                      onChanged: (_) => setState(() {}),
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                      decoration: InputDecoration(
                                        labelText: 'Allocate',
                                        isDense: true,
                                        errorText: _fieldErrors[
                                            'doc_${doc.documentId}'],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      verticalSpaceSmall,
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Payment Total: ${txTotal.toStringAsFixed(2)}  |  '
                          'Allocated: ${allocTotal.toStringAsFixed(2)}  |  '
                          'Unallocated Advance: ${unallocated.toStringAsFixed(2)}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              verticalSpaceMedium,
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _isSaving
                        ? null
                        : () => Navigator.of(context).pop(false),
                    child: const Text('Cancel'),
                  ),
                  horizontalSpaceSmall,
                  FilledButton(
                    onPressed: _isSaving ? null : _submit,
                    child: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            _partyType == 'customer'
                                ? 'Record Receipt'
                                : 'Record Payment',
                          ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
