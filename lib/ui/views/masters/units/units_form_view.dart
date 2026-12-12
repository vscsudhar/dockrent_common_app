import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/views/masters/models/unit_model.dart';
import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:flutter/material.dart';

typedef SaveUnitCallback = Future<UnitModel> Function({
  int? id,
  required String name,
  required String shortName,
  bool allowDecimal,
  bool isActive,
});

class UnitsFormView extends StatefulWidget {
  final UnitModel? unit;
  final SaveUnitCallback onSave;

  const UnitsFormView({
    super.key,
    required this.onSave,
    this.unit,
  });

  static Future<bool> show(
    BuildContext context, {
    UnitModel? unit,
    required SaveUnitCallback onSave,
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
          child: UnitsFormView(unit: unit, onSave: onSave),
        ),
      );
      return result == true;
    }

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: UnitsFormView(unit: unit, onSave: onSave),
        ),
      ),
    );
    return result == true;
  }

  @override
  State<UnitsFormView> createState() => _UnitsFormViewState();
}

class _UnitsFormViewState extends State<UnitsFormView> {
  late final TextEditingController _nameController;
  late final TextEditingController _shortNameController;

  bool _allowDecimal = false;
  bool _isActive = true;
  bool _isSaving = false;
  String? _generalError;
  String? _nameError;
  String? _shortNameError;

  bool get _isEditing => widget.unit != null;

  @override
  void initState() {
    super.initState();
    final unit = widget.unit;
    _nameController = TextEditingController(text: unit?.name ?? '');
    _shortNameController = TextEditingController(text: unit?.shortName ?? '');
    _allowDecimal = unit?.allowDecimal ?? false;
    _isActive = unit?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _shortNameController.dispose();
    super.dispose();
  }

  void _clearFieldErrors() {
    if (_generalError != null ||
        _nameError != null ||
        _shortNameError != null) {
      setState(() {
        _generalError = null;
        _nameError = null;
        _shortNameError = null;
      });
    }
  }

  Future<void> _submit() async {
    if (_isSaving) return;

    final name = _nameController.text.trim();
    final shortName = _shortNameController.text.trim();

    String? nameErr;
    String? shortErr;

    if (name.isEmpty) {
      nameErr = 'Unit name is required.';
    }
    if (shortName.isEmpty) {
      shortErr = 'Short name is required.';
    } else if (shortName.length > 20) {
      shortErr = 'Short name must not exceed 20 characters.';
    }

    if (nameErr != null || shortErr != null) {
      setState(() {
        _nameError = nameErr;
        _shortNameError = shortErr;
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _generalError = null;
      _nameError = null;
      _shortNameError = null;
    });

    try {
      await widget.onSave(
        id: widget.unit?.id,
        name: name,
        shortName: shortName,
        allowDecimal: _allowDecimal,
        isActive: _isActive,
      );

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _nameError = e.fieldError('name');
        _shortNameError = e.fieldError('short_name');
        if (_nameError == null && _shortNameError == null) {
          _generalError = e.message;
        } else if (e.statusCode != 422) {
          _generalError = e.message;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _generalError = 'Failed to save unit. Please try again.';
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
                  _isEditing ? 'Edit Unit' : 'Add Unit',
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
              labelText: 'Unit Name *',
              hintText: 'e.g., Kilogram, Piece',
              errorText: _nameError,
            ),
          ),
          verticalSpaceSmall,
          TextField(
            controller: _shortNameController,
            enabled: !_isSaving,
            maxLength: 20,
            onChanged: (_) => _clearFieldErrors(),
            decoration: InputDecoration(
              labelText: 'Short Name *',
              hintText: 'e.g., KG, PCS',
              errorText: _shortNameError,
            ),
          ),
          verticalSpaceSmall,
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Allow Decimal Quantities'),
            subtitle:
                const Text('Enable for weight/volume units like KG or LTR'),
            value: _allowDecimal,
            onChanged: _isSaving
                ? null
                : (value) => setState(() => _allowDecimal = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Active'),
            value: _isActive,
            onChanged:
                _isSaving ? null : (value) => setState(() => _isActive = value),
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
