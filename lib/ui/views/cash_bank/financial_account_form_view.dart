import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/cash_bank/models/financial_account_model.dart';
import 'package:flutter/material.dart';

typedef SaveFinancialAccountCallback = Future<FinancialAccountModel> Function(
  Map<String, dynamic> payload,
);

class FinancialAccountFormView extends StatefulWidget {
  final FinancialAccountModel? existing;
  final SaveFinancialAccountCallback onSave;

  const FinancialAccountFormView({
    super.key,
    this.existing,
    required this.onSave,
  });

  @override
  State<FinancialAccountFormView> createState() =>
      _FinancialAccountFormViewState();
}

class _FinancialAccountFormViewState extends State<FinancialAccountFormView> {
  final _nameController = TextEditingController();
  final _codeController = TextEditingController();
  final _bankNameController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _ifscController = TextEditingController();
  final _branchController = TextEditingController();
  final _openingBalanceController = TextEditingController(text: '0.00');
  final _openingDateController = TextEditingController();
  final _notesController = TextEditingController();

  late String _accountType;
  late bool _allowNegative;
  late bool _isDefault;
  late bool _isActive;

  bool _isSaving = false;
  String? _formError;
  Map<String, String> _fieldErrors = const {};

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _accountType = e.accountType;
      _nameController.text = e.accountName;
      _codeController.text = e.accountCode;
      _bankNameController.text = e.bankName ?? '';
      _accountNumberController.text = e.accountNumber ?? '';
      _ifscController.text = e.ifscSwift ?? '';
      _branchController.text = e.branchName ?? '';
      _notesController.text = e.notes ?? '';
      _allowNegative = e.allowNegativeBalance;
      _isDefault = e.isDefault;
      _isActive = e.isActive;
    } else {
      _accountType = 'cash';
      _allowNegative = false;
      _isDefault = false;
      _isActive = true;
      _openingDateController.text = _todayString();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _bankNameController.dispose();
    _accountNumberController.dispose();
    _ifscController.dispose();
    _branchController.dispose();
    _openingBalanceController.dispose();
    _openingDateController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String _todayString() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> _pickOpeningDate() async {
    final initial =
        DateTime.tryParse(_openingDateController.text) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _openingDateController.text =
            '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      });
    }
  }

  Future<void> _submit() async {
    if (_isSaving) return;

    final errors = <String, String>{};
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      errors['account_name'] = 'Account name is required.';
    }

    double? openingBal;
    if (!_isEditing) {
      openingBal = double.tryParse(_openingBalanceController.text.trim());
      if (openingBal == null) {
        errors['opening_balance'] = 'Enter a valid opening balance.';
      } else if (!_allowNegative && openingBal < 0) {
        errors['opening_balance'] =
            'Opening balance cannot be negative when disallowed.';
      }
      if (_openingDateController.text.trim().isEmpty) {
        errors['opening_balance_date'] = 'Opening balance date is required.';
      }
    }

    if (errors.isNotEmpty) {
      setState(() {
        _fieldErrors = errors;
        _formError = 'Please fix the highlighted fields.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _fieldErrors = const {};
      _formError = null;
    });

    final payload = <String, dynamic>{
      'account_name': name,
      if (_codeController.text.trim().isNotEmpty)
        'account_code': _codeController.text.trim().toUpperCase(),
      if (!_isEditing) 'account_type': _accountType,
      if (_accountType == 'bank') ...{
        'bank_name': _bankNameController.text.trim(),
        'account_number': _accountNumberController.text.trim(),
        'ifsc_swift': _ifscController.text.trim(),
        'branch_name': _branchController.text.trim(),
      },
      if (!_isEditing) ...{
        'opening_balance': openingBal ?? 0.0,
        'opening_balance_date': _openingDateController.text.trim(),
      },
      'allow_negative_balance': _allowNegative,
      'is_default': _isDefault,
      'is_active': _isActive,
      'notes': _notesController.text.trim(),
    };

    try {
      final saved = await widget.onSave(payload);
      if (mounted) Navigator.of(context).pop(saved);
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
      setState(() => _formError = 'Failed to save financial account.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 600),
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
                    _isEditing
                        ? 'Edit Financial Account'
                        : 'New Financial Account',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  onPressed:
                      _isSaving ? null : () => Navigator.of(context).pop(),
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
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!_isEditing) ...[
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(
                            value: 'cash',
                            label: Text('Cash Account'),
                            icon: Icon(Icons.payments_outlined),
                          ),
                          ButtonSegment(
                            value: 'bank',
                            label: Text('Bank Account'),
                            icon: Icon(Icons.account_balance_outlined),
                          ),
                        ],
                        selected: {_accountType},
                        onSelectionChanged: _isSaving
                            ? null
                            : (v) => setState(() => _accountType = v.first),
                      ),
                      verticalSpaceSmall,
                    ],
                    TextFormField(
                      controller: _nameController,
                      enabled: !_isSaving,
                      decoration: InputDecoration(
                        labelText: 'Account Name *',
                        errorText: _fieldErrors['account_name'],
                      ),
                    ),
                    verticalSpaceSmall,
                    TextFormField(
                      controller: _codeController,
                      enabled: !_isSaving,
                      decoration: InputDecoration(
                        labelText: 'Account Code (optional, auto-generated)',
                        errorText: _fieldErrors['account_code'],
                      ),
                    ),
                    if (_accountType == 'bank') ...[
                      verticalSpaceSmall,
                      TextFormField(
                        controller: _bankNameController,
                        enabled: !_isSaving,
                        decoration: InputDecoration(
                          labelText: 'Bank Name',
                          errorText: _fieldErrors['bank_name'],
                        ),
                      ),
                      verticalSpaceSmall,
                      TextFormField(
                        controller: _accountNumberController,
                        enabled: !_isSaving,
                        decoration: InputDecoration(
                          labelText: 'Account Number',
                          errorText: _fieldErrors['account_number'],
                        ),
                      ),
                      verticalSpaceSmall,
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _ifscController,
                              enabled: !_isSaving,
                              decoration: InputDecoration(
                                labelText: 'IFSC / SWIFT',
                                errorText: _fieldErrors['ifsc_swift'],
                              ),
                            ),
                          ),
                          horizontalSpaceSmall,
                          Expanded(
                            child: TextFormField(
                              controller: _branchController,
                              enabled: !_isSaving,
                              decoration: InputDecoration(
                                labelText: 'Branch Name',
                                errorText: _fieldErrors['branch_name'],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (!_isEditing) ...[
                      verticalSpaceSmall,
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _openingBalanceController,
                              enabled: !_isSaving,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                                signed: true,
                              ),
                              decoration: InputDecoration(
                                labelText: 'Opening Balance',
                                errorText: _fieldErrors['opening_balance'],
                              ),
                            ),
                          ),
                          horizontalSpaceSmall,
                          Expanded(
                            child: TextFormField(
                              controller: _openingDateController,
                              readOnly: true,
                              onTap: _isSaving ? null : _pickOpeningDate,
                              decoration: InputDecoration(
                                labelText: 'Opening Date',
                                suffixIcon:
                                    const Icon(Icons.calendar_today_outlined),
                                errorText: _fieldErrors['opening_balance_date'],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    verticalSpaceSmall,
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Allow Negative Balance'),
                      subtitle: const Text(
                        'Permit overdraft / balance below zero',
                      ),
                      value: _allowNegative,
                      onChanged: _isSaving
                          ? null
                          : (v) => setState(() => _allowNegative = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Default Account'),
                      subtitle: Text(
                        'Default ${_accountType == 'cash' ? 'Cash' : 'Bank'} account for automatic postings',
                      ),
                      value: _isDefault,
                      onChanged: _isSaving
                          ? null
                          : (v) => setState(() => _isDefault = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Active'),
                      value: _isActive,
                      onChanged: _isSaving
                          ? null
                          : (v) => setState(() => _isActive = v),
                    ),
                    TextFormField(
                      controller: _notesController,
                      enabled: !_isSaving,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'Notes',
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
                      : Text(_isEditing ? 'Save Changes' : 'Create Account'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
