import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/views/masters/models/tax_rate_model.dart';
import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:flutter/material.dart';

typedef SaveTaxRateCallback = Future<TaxRateModel> Function({
  int? id,
  required String name,
  required String code,
  required double rate,
  String taxType,
  bool isDefault,
  bool isActive,
});

class TaxRateFormView extends StatefulWidget {
  final TaxRateModel? taxRate;
  final SaveTaxRateCallback onSave;

  const TaxRateFormView({
    super.key,
    required this.onSave,
    this.taxRate,
  });

  static Future<bool> show(
    BuildContext context, {
    TaxRateModel? taxRate,
    required SaveTaxRateCallback onSave,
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
          child: TaxRateFormView(taxRate: taxRate, onSave: onSave),
        ),
      );
      return result == true;
    }

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: TaxRateFormView(taxRate: taxRate, onSave: onSave),
        ),
      ),
    );
    return result == true;
  }

  @override
  State<TaxRateFormView> createState() => _TaxRateFormViewState();
}

class _TaxRateFormViewState extends State<TaxRateFormView> {
  late final TextEditingController _nameController;
  late final TextEditingController _codeController;
  late final TextEditingController _rateController;

  late String _taxType;
  late List<String> _taxTypeOptions;
  bool _isDefault = false;
  bool _isActive = true;
  bool _isSaving = false;
  String? _generalError;
  String? _nameError;
  String? _codeError;
  String? _rateError;
  String? _taxTypeError;

  bool get _isEditing => widget.taxRate != null;

  @override
  void initState() {
    super.initState();
    final taxRate = widget.taxRate;
    _nameController = TextEditingController(text: taxRate?.name ?? '');
    _codeController = TextEditingController(text: taxRate?.code ?? '');
    _rateController = TextEditingController(
      text: taxRate != null ? taxRate.rate.toString() : '',
    );

    _taxType = taxRate?.taxType ?? 'gst';
    _taxTypeOptions = {
      ...TaxRateModel.defaultTaxTypes,
      _taxType,
    }.toList();
    _isDefault = taxRate?.isDefault ?? false;
    _isActive = taxRate?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _rateController.dispose();
    super.dispose();
  }

  void _clearFieldErrors() {
    if (_generalError != null ||
        _nameError != null ||
        _codeError != null ||
        _rateError != null ||
        _taxTypeError != null) {
      setState(() {
        _generalError = null;
        _nameError = null;
        _codeError = null;
        _rateError = null;
        _taxTypeError = null;
      });
    }
  }

  Future<void> _submit() async {
    if (_isSaving) return;

    final name = _nameController.text.trim();
    final code = _codeController.text.trim();
    final rawRate = _rateController.text.trim();
    final parsedRate = double.tryParse(rawRate);

    String? nameErr;
    String? codeErr;
    String? rateErr;

    if (name.isEmpty) {
      nameErr = 'Tax rate name is required.';
    }
    if (code.isEmpty) {
      codeErr = 'Code is required.';
    } else if (code.length > 30) {
      codeErr = 'Code must not exceed 30 characters.';
    }
    if (parsedRate == null || parsedRate < 0 || parsedRate > 100) {
      rateErr = 'Rate must be between 0 and 100.';
    } else if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(rawRate)) {
      rateErr = 'Rate may have at most 2 decimal places.';
    }

    if (nameErr != null || codeErr != null || rateErr != null) {
      setState(() {
        _nameError = nameErr;
        _codeError = codeErr;
        _rateError = rateErr;
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _generalError = null;
      _nameError = null;
      _codeError = null;
      _rateError = null;
      _taxTypeError = null;
    });

    try {
      await widget.onSave(
        id: widget.taxRate?.id,
        name: name,
        code: code,
        rate: parsedRate!,
        taxType: _taxType,
        isDefault: _isDefault,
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
        _rateError = e.fieldError('rate');
        _taxTypeError = e.fieldError('tax_type');
        if (_nameError == null &&
            _codeError == null &&
            _rateError == null &&
            _taxTypeError == null) {
          _generalError = e.message;
        } else if (e.statusCode != 422) {
          _generalError = e.message;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _generalError = 'Failed to save tax rate. Please try again.';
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
                  _isEditing ? 'Edit Tax Rate' : 'Add Tax Rate',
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
              labelText: 'Tax Rate Name *',
              hintText: 'e.g., GST 18%',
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
              hintText: 'e.g., GST18',
              errorText: _codeError,
            ),
          ),
          verticalSpaceSmall,
          TextField(
            controller: _rateController,
            enabled: !_isSaving,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => _clearFieldErrors(),
            decoration: InputDecoration(
              labelText: 'Rate (%) *',
              hintText: '0.00 - 100.00',
              suffixText: '%',
              errorText: _rateError,
            ),
          ),
          verticalSpaceSmall,
          DropdownButtonFormField<String>(
            initialValue: _taxType,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'Tax Type',
              errorText: _taxTypeError,
            ),
            items: _taxTypeOptions
                .map(
                  (type) => DropdownMenuItem<String>(
                    value: type,
                    child: Text(type.toUpperCase()),
                  ),
                )
                .toList(),
            onChanged: _isSaving
                ? null
                : (value) {
                    if (value != null) {
                      setState(() {
                        _taxType = value;
                        _taxTypeError = null;
                      });
                    }
                  },
          ),
          verticalSpaceSmall,
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Default Tax Rate'),
            subtitle: const Text('Setting as default activates this tax rate'),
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
