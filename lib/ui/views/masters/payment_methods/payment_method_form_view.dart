import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/views/cash_bank/models/financial_account_model.dart';
import 'package:dockrent_app/ui/views/masters/models/payment_method_model.dart';
import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:flutter/material.dart';

typedef SavePaymentMethodCallback = Future<PaymentMethodModel> Function({
  int? id,
  required String name,
  required String code,
  required String type,
  int? financialAccountId,
  bool requiresReference,
  bool isDefault,
  int sortOrder,
  bool isActive,
});

class PaymentMethodFormView extends StatefulWidget {
  final PaymentMethodModel? paymentMethod;
  final List<FinancialAccountModel> financialAccounts;
  final SavePaymentMethodCallback onSave;

  const PaymentMethodFormView({
    super.key,
    required this.onSave,
    this.paymentMethod,
    this.financialAccounts = const [],
  });

  static Future<bool> show(
    BuildContext context, {
    PaymentMethodModel? paymentMethod,
    List<FinancialAccountModel> financialAccounts = const [],
    required SavePaymentMethodCallback onSave,
  }) async {
    final width = MediaQuery.of(context).size.width;
    final isMobile = AppBreakpoints.isMobile(width);

    if (isMobile) {
      final result = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (ctx) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: PaymentMethodFormView(
            paymentMethod: paymentMethod,
            financialAccounts: financialAccounts,
            onSave: onSave,
          ),
        ),
      );
      return result == true;
    }

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: PaymentMethodFormView(
            paymentMethod: paymentMethod,
            financialAccounts: financialAccounts,
            onSave: onSave,
          ),
        ),
      ),
    );
    return result == true;
  }

  @override
  State<PaymentMethodFormView> createState() => _PaymentMethodFormViewState();
}

class _PaymentMethodFormViewState extends State<PaymentMethodFormView> {
  late final TextEditingController _nameController;
  late final TextEditingController _codeController;
  late final TextEditingController _sortOrderController;

  late String _type;
  int? _financialAccountId;
  bool _requiresReference = false;
  bool _isDefault = false;
  bool _isActive = true;
  bool _isSaving = false;

  String? _generalError;
  String? _nameError;
  String? _codeError;
  String? _typeError;
  String? _sortOrderError;

  bool get _isEditing => widget.paymentMethod != null;

  @override
  void initState() {
    super.initState();
    final method = widget.paymentMethod;
    _nameController = TextEditingController(text: method?.name ?? '');
    _codeController = TextEditingController(text: method?.code ?? '');
    _sortOrderController =
        TextEditingController(text: (method?.sortOrder ?? 0).toString());

    _type =
        method != null && PaymentMethodModel.allowedTypes.contains(method.type)
            ? method.type
            : PaymentMethodModel.allowedTypes.first;
    _financialAccountId = _type == 'credit' ? null : method?.financialAccountId;
    _requiresReference = method?.requiresReference ?? false;
    _isDefault = method?.isDefault ?? false;
    _isActive = method?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _sortOrderController.dispose();
    super.dispose();
  }

  String _labelForType(String type) => switch (type) {
        'upi' => 'UPI',
        'cash' => 'Cash',
        'card' => 'Card',
        'bank' => 'Bank',
        'cheque' => 'Cheque',
        'credit' => 'Credit',
        'other' => 'Other',
        _ => type.toUpperCase(),
      };

  void _clearFieldErrors() {
    if (_generalError != null ||
        _nameError != null ||
        _codeError != null ||
        _typeError != null ||
        _sortOrderError != null) {
      setState(() {
        _generalError = null;
        _nameError = null;
        _codeError = null;
        _typeError = null;
        _sortOrderError = null;
      });
    }
  }

  Future<void> _submit() async {
    if (_isSaving) return;

    final name = _nameController.text.trim();
    final code = _codeController.text.trim();
    final sortOrder = int.tryParse(_sortOrderController.text.trim());

    String? nameErr;
    String? codeErr;
    String? sortErr;

    if (name.isEmpty) {
      nameErr = 'Payment method name is required.';
    }
    if (code.isEmpty) {
      codeErr = 'Code is required.';
    } else if (code.length > 30) {
      codeErr = 'Code must not exceed 30 characters.';
    }
    if (sortOrder == null || sortOrder < 0) {
      sortErr = 'Sort order must be 0 or greater.';
    }

    if (nameErr != null || codeErr != null || sortErr != null) {
      setState(() {
        _nameError = nameErr;
        _codeError = codeErr;
        _sortOrderError = sortErr;
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _generalError = null;
      _nameError = null;
      _codeError = null;
      _typeError = null;
      _sortOrderError = null;
    });

    try {
      await widget.onSave(
        id: widget.paymentMethod?.id,
        name: name,
        code: code,
        type: _type,
        financialAccountId: _type == 'credit' ? null : _financialAccountId,
        requiresReference: _requiresReference,
        isDefault: _isDefault,
        sortOrder: sortOrder!,
        isActive: _isDefault ? true : _isActive,
      );

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _nameError = e.fieldError('name');
        _codeError = e.fieldError('code');
        _typeError = e.fieldError('type');
        _sortOrderError = e.fieldError('sort_order');
        if (_nameError == null &&
            _codeError == null &&
            _typeError == null &&
            _sortOrderError == null) {
          _generalError = e.message;
        } else if (e.statusCode != 422) {
          _generalError = e.message;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _generalError = 'Failed to save payment method. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _isEditing ? 'Edit Payment Method' : 'Add Payment Method',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
                tooltip: 'Close',
              ),
            ],
          ),
          verticalSpaceSmall,
          if (_generalError != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _generalError!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onErrorContainer,
                ),
              ),
            ),
            verticalSpaceSmall,
          ],
          TextField(
            controller: _nameController,
            enabled: !_isSaving,
            onChanged: (_) => _clearFieldErrors(),
            decoration: InputDecoration(
              labelText: 'Payment Method Name *',
              hintText: 'e.g., Cash, UPI QR',
              errorText: _nameError,
            ),
          ),
          verticalSpaceSmall,
          TextField(
            controller: _codeController,
            enabled: !_isSaving,
            maxLength: 30,
            onChanged: (_) => _clearFieldErrors(),
            decoration: InputDecoration(
              labelText: 'Code *',
              hintText: 'e.g., CASH, UPI',
              errorText: _codeError,
            ),
          ),
          verticalSpaceSmall,
          DropdownButtonFormField<String>(
            initialValue: _type,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'Type *',
              errorText: _typeError,
            ),
            items: PaymentMethodModel.allowedTypes
                .map(
                  (t) => DropdownMenuItem<String>(
                    value: t,
                    child: Text(_labelForType(t)),
                  ),
                )
                .toList(),
            onChanged: _isSaving
                ? null
                : (value) {
                    if (value != null) {
                      setState(() {
                        _type = value;
                        _typeError = null;
                        if (_type == 'credit') {
                          _financialAccountId = null;
                        }
                      });
                    }
                  },
          ),
          if (_type == 'credit') ...[
            verticalSpaceTiny,
            Text(
              'Credit payment methods do not post to Cash & Bank accounts.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ] else if (widget.financialAccounts.isNotEmpty) ...[
            verticalSpaceSmall,
            DropdownButtonFormField<int?>(
              initialValue: widget.financialAccounts
                      .any((a) => a.id == _financialAccountId)
                  ? _financialAccountId
                  : null,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Mapped Financial Account (Optional)',
                helperText: 'Leave blank to use company default account',
              ),
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('None (Auto-select default)'),
                ),
                ...widget.financialAccounts.map(
                  (a) => DropdownMenuItem<int?>(
                    value: a.id,
                    child: Text(
                      '${a.displayLabel} • ${a.typeLabel}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
              onChanged: _isSaving
                  ? null
                  : (v) => setState(() => _financialAccountId = v),
            ),
          ],
          verticalSpaceSmall,
          TextField(
            controller: _sortOrderController,
            enabled: !_isSaving,
            keyboardType: TextInputType.number,
            onChanged: (_) => _clearFieldErrors(),
            decoration: InputDecoration(
              labelText: 'Sort Order',
              errorText: _sortOrderError,
            ),
          ),
          verticalSpaceSmall,
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Requires Reference Number'),
            subtitle:
                const Text('Require UTR / cheque / transaction reference'),
            value: _requiresReference,
            onChanged: _isSaving
                ? null
                : (value) => setState(() => _requiresReference = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Default Payment Method'),
            subtitle: const Text('Setting as default activates this method'),
            value: _isDefault,
            onChanged: _isSaving
                ? null
                : (value) => setState(() {
                      _isDefault = value;
                      if (value) {
                        _isActive = true;
                      }
                    }),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Active'),
            value: _isActive,
            onChanged: _isSaving
                ? null
                : (value) => setState(() {
                      _isActive = value;
                      if (!value) {
                        _isDefault = false;
                      }
                    }),
          ),
          verticalSpaceMedium,
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: _isSaving ? null : _submit,
                child: _isSaving
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colorScheme.onPrimary,
                        ),
                      )
                    : Text(_isEditing ? 'Update' : 'Create'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
