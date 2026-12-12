import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/cash_bank/models/financial_account_model.dart';
import 'package:dockrent_app/ui/views/cash_bank/models/financial_transaction_model.dart';
import 'package:dockrent_app/ui/views/masters/models/payment_method_model.dart';
import 'package:dockrent_app/ui/widgets/app_dialogs.dart';
import 'package:flutter/material.dart';

enum CashBankTransactionMode { receipt, payment, transfer, adjustment }

typedef SubmitCashBankTransactionCallback = Future<FinancialTransactionModel>
    Function(Map<String, dynamic> payload);

class CashBankTransactionFormView extends StatefulWidget {
  final CashBankTransactionMode mode;
  final List<FinancialAccountModel> activeAccounts;
  final List<PaymentMethodModel> paymentMethods;
  final SubmitCashBankTransactionCallback onSubmit;

  const CashBankTransactionFormView({
    super.key,
    required this.mode,
    required this.activeAccounts,
    this.paymentMethods = const [],
    required this.onSubmit,
  });

  @override
  State<CashBankTransactionFormView> createState() =>
      _CashBankTransactionFormViewState();
}

class _CashBankTransactionFormViewState
    extends State<CashBankTransactionFormView> {
  final _amountController = TextEditingController();
  final _dateController = TextEditingController();
  final _referenceController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _notesController = TextEditingController();

  int? _accountId;
  int? _fromAccountId;
  int? _toAccountId;
  int? _paymentMethodId;
  String _adjustmentType = 'adjustment_in';

  bool _isSaving = false;
  String? _formError;
  Map<String, String> _fieldErrors = const {};

  @override
  void initState() {
    super.initState();
    _dateController.text = _todayString();
    if (widget.activeAccounts.isNotEmpty) {
      _accountId = widget.activeAccounts.first.id;
      _fromAccountId = widget.activeAccounts.first.id;
      if (widget.activeAccounts.length > 1) {
        _toAccountId = widget.activeAccounts[1].id;
      }
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _dateController.dispose();
    _referenceController.dispose();
    _descriptionController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String _todayString() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  String get _title => switch (widget.mode) {
        CashBankTransactionMode.receipt => 'Record Cash / Bank Receipt',
        CashBankTransactionMode.payment => 'Record Cash / Bank Payment',
        CashBankTransactionMode.transfer => 'Transfer Between Accounts',
        CashBankTransactionMode.adjustment => 'Manual Balance Adjustment',
      };

  Future<void> _pickDate() async {
    final initial = DateTime.tryParse(_dateController.text) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _dateController.text =
            '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      });
    }
  }

  Future<bool> _confirmCriticalAction(double amount) async {
    if (widget.mode != CashBankTransactionMode.transfer &&
        widget.mode != CashBankTransactionMode.adjustment) {
      return true;
    }

    final String title;
    final String body;
    if (widget.mode == CashBankTransactionMode.transfer) {
      final fromAcc = widget.activeAccounts
          .where((a) => a.id == _fromAccountId)
          .firstOrNull;
      final toAcc =
          widget.activeAccounts.where((a) => a.id == _toAccountId).firstOrNull;
      title = 'Confirm Atomic Transfer';
      body =
          'Transfer ${amount.toStringAsFixed(2)} from ${fromAcc?.displayLabel ?? '-'} to ${toAcc?.displayLabel ?? '-'}?\n\nBoth accounts will be updated atomically.';
    } else {
      final acc =
          widget.activeAccounts.where((a) => a.id == _accountId).firstOrNull;
      final dir = _adjustmentType == 'adjustment_in' ? 'Increase' : 'Decrease';
      title = 'Confirm Manual Adjustment';
      body =
          'Post a manual $dir of ${amount.toStringAsFixed(2)} on ${acc?.displayLabel ?? '-'}? This directly affects the financial ledger.';
    }

    return AppDialogs.warning(
      context,
      title: title,
      message: body,
      confirmLabel: 'Confirm',
    );
  }

  Future<void> _submit() async {
    if (_isSaving) return;

    final errors = <String, String>{};
    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      errors['amount'] = 'Enter a valid amount greater than 0.';
    }
    if (_dateController.text.trim().isEmpty) {
      errors['transaction_date'] = 'Date is required.';
    }

    if (widget.mode == CashBankTransactionMode.transfer) {
      if (_fromAccountId == null) {
        errors['from_account_id'] = 'Source account is required.';
      }
      if (_toAccountId == null) {
        errors['to_account_id'] = 'Destination account is required.';
      } else if (_toAccountId == _fromAccountId) {
        errors['to_account_id'] =
            'Destination account must differ from source account.';
      }
    } else {
      if (_accountId == null) {
        errors['financial_account_id'] = 'Account is required.';
      }
      if (_descriptionController.text.trim().isEmpty) {
        errors['description'] = 'Description is required.';
      }
    }

    if (widget.mode == CashBankTransactionMode.adjustment &&
        _notesController.text.trim().isEmpty) {
      errors['notes'] = 'Audit reason / notes is required for adjustments.';
    }

    if (errors.isNotEmpty) {
      setState(() {
        _fieldErrors = errors;
        _formError = 'Please fix the highlighted fields.';
      });
      return;
    }

    final confirmed = await _confirmCriticalAction(amount!);
    if (!confirmed || !mounted) return;

    setState(() {
      _isSaving = true;
      _fieldErrors = const {};
      _formError = null;
    });

    final payload = switch (widget.mode) {
      CashBankTransactionMode.receipt || CashBankTransactionMode.payment => {
          'financial_account_id': _accountId,
          'transaction_date': _dateController.text.trim(),
          'amount': amount,
          if (_paymentMethodId != null) 'payment_method_id': _paymentMethodId,
          if (_referenceController.text.trim().isNotEmpty)
            'reference_number': _referenceController.text.trim(),
          'description': _descriptionController.text.trim(),
          if (_notesController.text.trim().isNotEmpty)
            'notes': _notesController.text.trim(),
        },
      CashBankTransactionMode.transfer => {
          'from_account_id': _fromAccountId,
          'to_account_id': _toAccountId,
          'transaction_date': _dateController.text.trim(),
          'amount': amount,
          if (_referenceController.text.trim().isNotEmpty)
            'reference_number': _referenceController.text.trim(),
          if (_descriptionController.text.trim().isNotEmpty)
            'description': _descriptionController.text.trim(),
          if (_notesController.text.trim().isNotEmpty)
            'notes': _notesController.text.trim(),
        },
      CashBankTransactionMode.adjustment => {
          'financial_account_id': _accountId,
          'adjustment_type': _adjustmentType,
          'transaction_date': _dateController.text.trim(),
          'amount': amount,
          if (_referenceController.text.trim().isNotEmpty)
            'reference_number': _referenceController.text.trim(),
          'description': _descriptionController.text.trim(),
          'notes': _notesController.text.trim(),
        },
    };

    try {
      final tx = await widget.onSubmit(payload);
      if (mounted) Navigator.of(context).pop(tx);
    } on ApiException catch (e) {
      if (!mounted) return;
      final mapped = <String, String>{};
      e.errors.forEach((k, msgs) {
        if (msgs.isNotEmpty) mapped[k] = msgs.first;
      });
      setState(() {
        _fieldErrors = mapped;
        _formError = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _formError = 'Failed to submit transaction.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 580),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(_title, style: theme.textTheme.titleLarge),
                ),
                IconButton(
                  onPressed:
                      _isSaving ? null : () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            verticalSpaceSmall,
            if (widget.mode == CashBankTransactionMode.adjustment) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colorScheme.tertiaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Warning: Manual adjustments directly affect financial balances and require an audit reason.',
                  style: TextStyle(color: colorScheme.onTertiaryContainer),
                ),
              ),
              verticalSpaceSmall,
            ],
            if (widget.mode == CashBankTransactionMode.transfer) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Transfers debit the destination account and credit the source account atomically.',
                  style: TextStyle(color: colorScheme.onPrimaryContainer),
                ),
              ),
              verticalSpaceSmall,
            ],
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
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.mode == CashBankTransactionMode.adjustment) ...[
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(
                            value: 'adjustment_in',
                            label: Text('Increase (+)'),
                            icon: Icon(Icons.add_circle_outline),
                          ),
                          ButtonSegment(
                            value: 'adjustment_out',
                            label: Text('Decrease (-)'),
                            icon: Icon(Icons.remove_circle_outline),
                          ),
                        ],
                        selected: {_adjustmentType},
                        onSelectionChanged: _isSaving
                            ? null
                            : (v) => setState(() => _adjustmentType = v.first),
                      ),
                      verticalSpaceSmall,
                    ],
                    if (widget.mode == CashBankTransactionMode.transfer) ...[
                      DropdownButtonFormField<int?>(
                        initialValue: _fromAccountId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'From (Source Account) *',
                          errorText: _fieldErrors['from_account_id'],
                        ),
                        items: widget.activeAccounts
                            .map(
                              (a) => DropdownMenuItem<int?>(
                                value: a.id,
                                child: Text(
                                  '${a.displayLabel} — Bal: ${a.formattedCurrentBalance}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: _isSaving
                            ? null
                            : (v) => setState(() => _fromAccountId = v),
                      ),
                      verticalSpaceSmall,
                      DropdownButtonFormField<int?>(
                        initialValue: _toAccountId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'To (Destination Account) *',
                          errorText: _fieldErrors['to_account_id'],
                        ),
                        items: widget.activeAccounts
                            .map(
                              (a) => DropdownMenuItem<int?>(
                                value: a.id,
                                child: Text(
                                  '${a.displayLabel} — Bal: ${a.formattedCurrentBalance}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: _isSaving
                            ? null
                            : (v) => setState(() => _toAccountId = v),
                      ),
                    ] else
                      DropdownButtonFormField<int?>(
                        initialValue: _accountId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Financial Account *',
                          errorText: _fieldErrors['financial_account_id'],
                        ),
                        items: widget.activeAccounts
                            .map(
                              (a) => DropdownMenuItem<int?>(
                                value: a.id,
                                child: Text(
                                  '${a.displayLabel} — Bal: ${a.formattedCurrentBalance}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: _isSaving
                            ? null
                            : (v) => setState(() => _accountId = v),
                      ),
                    verticalSpaceSmall,
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _amountController,
                            enabled: !_isSaving,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Amount *',
                              errorText: _fieldErrors['amount'],
                            ),
                          ),
                        ),
                        horizontalSpaceSmall,
                        Expanded(
                          child: TextFormField(
                            controller: _dateController,
                            readOnly: true,
                            onTap: _isSaving ? null : _pickDate,
                            decoration: InputDecoration(
                              labelText: 'Date *',
                              suffixIcon:
                                  const Icon(Icons.calendar_today_outlined),
                              errorText: _fieldErrors['transaction_date'],
                            ),
                          ),
                        ),
                      ],
                    ),
                    if ((widget.mode == CashBankTransactionMode.receipt ||
                            widget.mode == CashBankTransactionMode.payment) &&
                        widget.paymentMethods.isNotEmpty) ...[
                      verticalSpaceSmall,
                      DropdownButtonFormField<int?>(
                        initialValue: _paymentMethodId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Payment Method (Optional)',
                          errorText: _fieldErrors['payment_method_id'],
                        ),
                        items: [
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text('None'),
                          ),
                          ...widget.paymentMethods.map(
                            (m) => DropdownMenuItem<int?>(
                              value: m.id,
                              child: Text(
                                '${m.name} (${m.typeLabel})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: _isSaving
                            ? null
                            : (v) => setState(() => _paymentMethodId = v),
                      ),
                    ],
                    verticalSpaceSmall,
                    TextFormField(
                      controller: _referenceController,
                      enabled: !_isSaving,
                      decoration: InputDecoration(
                        labelText: 'Reference # (Optional)',
                        errorText: _fieldErrors['reference_number'],
                      ),
                    ),
                    verticalSpaceSmall,
                    TextFormField(
                      controller: _descriptionController,
                      enabled: !_isSaving,
                      decoration: InputDecoration(
                        labelText:
                            widget.mode == CashBankTransactionMode.transfer
                                ? 'Description (Optional)'
                                : 'Description *',
                        errorText: _fieldErrors['description'],
                      ),
                    ),
                    verticalSpaceSmall,
                    TextFormField(
                      controller: _notesController,
                      enabled: !_isSaving,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText:
                            widget.mode == CashBankTransactionMode.adjustment
                                ? 'Audit Reason / Notes *'
                                : 'Notes (Optional)',
                        errorText: _fieldErrors['notes'],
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
                  onPressed:
                      _isSaving ? null : () => Navigator.of(context).pop(),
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
                      : const Text('Post Transaction'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
