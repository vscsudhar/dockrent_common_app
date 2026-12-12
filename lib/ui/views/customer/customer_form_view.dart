import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/views/customer/models/customer_model.dart';
import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:flutter/material.dart';

typedef SaveCustomerCallback = Future<CustomerModel> Function({
  int? id,
  required String customerType,
  required String name,
  String? customerCode,
  String? phone,
  String? alternatePhone,
  String? email,
  String? gstin,
  String? billingAddress,
  String? billingCity,
  String? billingState,
  String? billingPincode,
  String? billingCountry,
  bool shippingSameAsBilling,
  String? shippingAddress,
  String? shippingCity,
  String? shippingState,
  String? shippingPincode,
  String? shippingCountry,
  double openingBalance,
  String openingBalanceType,
  String? notes,
  bool isActive,
});

class CustomerFormView extends StatefulWidget {
  final CustomerModel? customer;
  final SaveCustomerCallback onSave;

  const CustomerFormView({
    super.key,
    required this.onSave,
    this.customer,
  });

  static Future<bool> show(
    BuildContext context, {
    CustomerModel? customer,
    required SaveCustomerCallback onSave,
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
          child: CustomerFormView(customer: customer, onSave: onSave),
        ),
      );
      return result == true;
    }

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680, maxHeight: 820),
          child: CustomerFormView(customer: customer, onSave: onSave),
        ),
      ),
    );
    return result == true;
  }

  @override
  State<CustomerFormView> createState() => _CustomerFormViewState();
}

class _CustomerFormViewState extends State<CustomerFormView> {
  static final RegExp _gstinRegex = RegExp(
    r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z]{1}[1-9A-Z]{1}Z[0-9A-Z]{1}$',
    caseSensitive: false,
  );
  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  late final TextEditingController _nameController;
  late final TextEditingController _codeController;
  late final TextEditingController _phoneController;
  late final TextEditingController _altPhoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _gstinController;
  late final TextEditingController _billingAddressController;
  late final TextEditingController _billingCityController;
  late final TextEditingController _billingStateController;
  late final TextEditingController _billingPincodeController;
  late final TextEditingController _billingCountryController;
  late final TextEditingController _shippingAddressController;
  late final TextEditingController _shippingCityController;
  late final TextEditingController _shippingStateController;
  late final TextEditingController _shippingPincodeController;
  late final TextEditingController _shippingCountryController;
  late final TextEditingController _openingBalanceController;
  late final TextEditingController _notesController;

  late String _customerType;
  late String _openingBalanceType;
  late bool _shippingSameAsBilling;
  late bool _isActive;
  bool _isSaving = false;

  String? _generalError;
  Map<String, String> _fieldErrors = const {};

  bool get _isEditing => widget.customer != null;

  @override
  void initState() {
    super.initState();
    final c = widget.customer;
    _nameController = TextEditingController(text: c?.name ?? '');
    _codeController = TextEditingController(text: c?.customerCode ?? '');
    _phoneController = TextEditingController(text: c?.phone ?? '');
    _altPhoneController = TextEditingController(text: c?.alternatePhone ?? '');
    _emailController = TextEditingController(text: c?.email ?? '');
    _gstinController = TextEditingController(text: c?.gstin ?? '');
    _billingAddressController =
        TextEditingController(text: c?.billingAddress ?? '');
    _billingCityController = TextEditingController(text: c?.billingCity ?? '');
    _billingStateController =
        TextEditingController(text: c?.billingState ?? '');
    _billingPincodeController =
        TextEditingController(text: c?.billingPincode ?? '');
    _billingCountryController =
        TextEditingController(text: c?.billingCountry ?? '');
    _shippingAddressController =
        TextEditingController(text: c?.shippingAddress ?? '');
    _shippingCityController =
        TextEditingController(text: c?.shippingCity ?? '');
    _shippingStateController =
        TextEditingController(text: c?.shippingState ?? '');
    _shippingPincodeController =
        TextEditingController(text: c?.shippingPincode ?? '');
    _shippingCountryController =
        TextEditingController(text: c?.shippingCountry ?? '');
    _openingBalanceController = TextEditingController(
      text: c != null ? c.formattedOpeningBalance : '0.00',
    );
    _notesController = TextEditingController(text: c?.notes ?? '');

    _customerType =
        c != null && CustomerModel.allowedTypes.contains(c.customerType)
            ? c.customerType
            : 'individual';
    _openingBalanceType = c != null &&
            CustomerModel.allowedBalanceTypes.contains(c.openingBalanceType)
        ? c.openingBalanceType
        : 'none';
    _shippingSameAsBilling = c?.shippingSameAsBilling ?? true;
    _isActive = c?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _phoneController.dispose();
    _altPhoneController.dispose();
    _emailController.dispose();
    _gstinController.dispose();
    _billingAddressController.dispose();
    _billingCityController.dispose();
    _billingStateController.dispose();
    _billingPincodeController.dispose();
    _billingCountryController.dispose();
    _shippingAddressController.dispose();
    _shippingCityController.dispose();
    _shippingStateController.dispose();
    _shippingPincodeController.dispose();
    _shippingCountryController.dispose();
    _openingBalanceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _clearErrors() {
    if (_generalError != null || _fieldErrors.isNotEmpty) {
      setState(() {
        _generalError = null;
        _fieldErrors = const {};
      });
    }
  }

  Future<void> _submit() async {
    if (_isSaving) return;

    final errors = <String, String>{};
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final gstin = _gstinController.text.trim();
    final rawBalance = _openingBalanceController.text.trim();
    final parsedBalance =
        rawBalance.isEmpty ? 0.0 : double.tryParse(rawBalance);

    if (name.isEmpty) {
      errors['name'] = 'Customer name is required.';
    }
    if (email.isNotEmpty && !_emailRegex.hasMatch(email)) {
      errors['email'] = 'Enter a valid email address.';
    }
    if (gstin.isNotEmpty && !_gstinRegex.hasMatch(gstin)) {
      errors['gstin'] = 'Enter a valid 15-character GSTIN.';
    }
    if (parsedBalance == null || parsedBalance < 0) {
      errors['opening_balance'] = 'Opening balance must be 0.00 or greater.';
    } else if (parsedBalance > 0 && _openingBalanceType == 'none') {
      errors['opening_balance_type'] =
          'Select Receivable or Payable when balance is greater than 0.';
    }

    if (errors.isNotEmpty) {
      setState(() => _fieldErrors = errors);
      return;
    }

    setState(() {
      _isSaving = true;
      _generalError = null;
      _fieldErrors = const {};
    });

    try {
      await widget.onSave(
        id: widget.customer?.id,
        customerType: _customerType,
        name: name,
        customerCode: _isEditing ? _codeController.text : null,
        phone: _phoneController.text,
        alternatePhone: _altPhoneController.text,
        email: email,
        gstin: gstin,
        billingAddress: _billingAddressController.text,
        billingCity: _billingCityController.text,
        billingState: _billingStateController.text,
        billingPincode: _billingPincodeController.text,
        billingCountry: _billingCountryController.text,
        shippingSameAsBilling: _shippingSameAsBilling,
        shippingAddress: _shippingAddressController.text,
        shippingCity: _shippingCityController.text,
        shippingState: _shippingStateController.text,
        shippingPincode: _shippingPincodeController.text,
        shippingCountry: _shippingCountryController.text,
        openingBalance: parsedBalance!,
        openingBalanceType: _openingBalanceType,
        notes: _notesController.text,
        isActive: _isActive,
      );

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      final mapped = <String, String>{};
      for (final entry in e.errors.entries) {
        if (entry.value.isNotEmpty) {
          mapped[entry.key] = entry.value.first;
        }
      }
      setState(() {
        _fieldErrors = mapped;
        if (mapped.isEmpty || e.statusCode != 422) {
          _generalError = e.message;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _generalError = 'Failed to save customer. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Widget _sectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
    );
  }

  Widget _twoColRow(
    BuildContext context,
    Widget left,
    Widget right,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (AppBreakpoints.isMobile(constraints.maxWidth)) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [left, verticalSpaceSmall, right],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: left),
            horizontalSpaceSmall,
            Expanded(child: right),
          ],
        );
      },
    );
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
                  _isEditing ? 'Edit Customer' : 'Add Customer',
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
          if (_generalError != null) ...[
            verticalSpaceSmall,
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
          ],
          _sectionTitle(context, 'Customer Details'),
          _twoColRow(
            context,
            DropdownButtonFormField<String>(
              initialValue: _customerType,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Customer Type *',
                errorText: _fieldErrors['customer_type'],
              ),
              items: const [
                DropdownMenuItem(
                    value: 'individual', child: Text('Individual')),
                DropdownMenuItem(value: 'business', child: Text('Business')),
              ],
              onChanged: _isSaving
                  ? null
                  : (v) {
                      if (v != null) {
                        setState(() => _customerType = v);
                      }
                    },
            ),
            TextField(
              controller: _codeController,
              enabled: false,
              decoration: InputDecoration(
                labelText: 'Customer Code',
                hintText: _isEditing ? null : 'Auto-generated on save',
                errorText: _fieldErrors['customer_code'],
              ),
            ),
          ),
          verticalSpaceSmall,
          TextField(
            controller: _nameController,
            enabled: !_isSaving,
            onChanged: (_) => _clearErrors(),
            decoration: InputDecoration(
              labelText: 'Customer Name *',
              errorText: _fieldErrors['name'],
            ),
          ),
          verticalSpaceSmall,
          _twoColRow(
            context,
            TextField(
              controller: _phoneController,
              enabled: !_isSaving,
              keyboardType: TextInputType.phone,
              onChanged: (_) => _clearErrors(),
              decoration: InputDecoration(
                labelText: 'Phone',
                errorText: _fieldErrors['phone'],
              ),
            ),
            TextField(
              controller: _altPhoneController,
              enabled: !_isSaving,
              keyboardType: TextInputType.phone,
              onChanged: (_) => _clearErrors(),
              decoration: InputDecoration(
                labelText: 'Alternate Phone',
                errorText: _fieldErrors['alternate_phone'],
              ),
            ),
          ),
          verticalSpaceSmall,
          _twoColRow(
            context,
            TextField(
              controller: _emailController,
              enabled: !_isSaving,
              keyboardType: TextInputType.emailAddress,
              onChanged: (_) => _clearErrors(),
              decoration: InputDecoration(
                labelText: 'Email',
                errorText: _fieldErrors['email'],
              ),
            ),
            TextField(
              controller: _gstinController,
              enabled: !_isSaving,
              textCapitalization: TextCapitalization.characters,
              maxLength: 15,
              onChanged: (_) => _clearErrors(),
              decoration: InputDecoration(
                labelText: 'GSTIN (Optional)',
                errorText: _fieldErrors['gstin'],
              ),
            ),
          ),
          _sectionTitle(context, 'Billing Address'),
          TextField(
            controller: _billingAddressController,
            enabled: !_isSaving,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Billing Address',
              alignLabelWithHint: true,
            ),
          ),
          verticalSpaceSmall,
          _twoColRow(
            context,
            TextField(
              controller: _billingCityController,
              enabled: !_isSaving,
              decoration: const InputDecoration(labelText: 'City'),
            ),
            TextField(
              controller: _billingStateController,
              enabled: !_isSaving,
              decoration: const InputDecoration(labelText: 'State'),
            ),
          ),
          verticalSpaceSmall,
          _twoColRow(
            context,
            TextField(
              controller: _billingPincodeController,
              enabled: !_isSaving,
              decoration: InputDecoration(
                labelText: 'Pincode',
                errorText: _fieldErrors['billing_pincode'],
              ),
            ),
            TextField(
              controller: _billingCountryController,
              enabled: !_isSaving,
              decoration: const InputDecoration(labelText: 'Country'),
            ),
          ),
          _sectionTitle(context, 'Shipping Address'),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Shipping address same as billing address'),
            value: _shippingSameAsBilling,
            onChanged: _isSaving
                ? null
                : (v) => setState(() => _shippingSameAsBilling = v ?? true),
          ),
          if (!_shippingSameAsBilling) ...[
            verticalSpaceSmall,
            TextField(
              controller: _shippingAddressController,
              enabled: !_isSaving,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Shipping Address',
                alignLabelWithHint: true,
              ),
            ),
            verticalSpaceSmall,
            _twoColRow(
              context,
              TextField(
                controller: _shippingCityController,
                enabled: !_isSaving,
                decoration: const InputDecoration(labelText: 'Shipping City'),
              ),
              TextField(
                controller: _shippingStateController,
                enabled: !_isSaving,
                decoration: const InputDecoration(labelText: 'Shipping State'),
              ),
            ),
            verticalSpaceSmall,
            _twoColRow(
              context,
              TextField(
                controller: _shippingPincodeController,
                enabled: !_isSaving,
                decoration: InputDecoration(
                  labelText: 'Shipping Pincode',
                  errorText: _fieldErrors['shipping_pincode'],
                ),
              ),
              TextField(
                controller: _shippingCountryController,
                enabled: !_isSaving,
                decoration:
                    const InputDecoration(labelText: 'Shipping Country'),
              ),
            ),
          ],
          _sectionTitle(context, 'Opening Balance'),
          _twoColRow(
            context,
            TextField(
              controller: _openingBalanceController,
              enabled: !_isSaving,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => _clearErrors(),
              decoration: InputDecoration(
                labelText: 'Opening Balance',
                errorText: _fieldErrors['opening_balance'],
              ),
            ),
            DropdownButtonFormField<String>(
              initialValue: _openingBalanceType,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Balance Type',
                errorText: _fieldErrors['opening_balance_type'],
              ),
              items: const [
                DropdownMenuItem(value: 'none', child: Text('None')),
                DropdownMenuItem(
                  value: 'receivable',
                  child: Text('Receivable'),
                ),
                DropdownMenuItem(value: 'payable', child: Text('Payable')),
              ],
              onChanged: _isSaving
                  ? null
                  : (v) {
                      if (v != null) {
                        setState(() {
                          _openingBalanceType = v;
                          _clearErrors();
                        });
                      }
                    },
            ),
          ),
          _sectionTitle(context, 'Additional Details'),
          TextField(
            controller: _notesController,
            enabled: !_isSaving,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Notes',
              alignLabelWithHint: true,
            ),
          ),
          verticalSpaceSmall,
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Active'),
            value: _isActive,
            onChanged: _isSaving ? null : (v) => setState(() => _isActive = v),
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
