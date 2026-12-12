import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/views/masters/models/brand_model.dart';
import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:flutter/material.dart';

typedef SaveBrandCallback = Future<BrandModel> Function({
  int? id,
  required String name,
  required String slug,
  String? description,
  bool isActive,
});

class BrandsFormView extends StatefulWidget {
  final BrandModel? brand;
  final SaveBrandCallback onSave;

  const BrandsFormView({
    super.key,
    required this.onSave,
    this.brand,
  });

  static Future<bool> show(
    BuildContext context, {
    BrandModel? brand,
    required SaveBrandCallback onSave,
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
          child: BrandsFormView(brand: brand, onSave: onSave),
        ),
      );
      return result == true;
    }

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: BrandsFormView(brand: brand, onSave: onSave),
        ),
      ),
    );
    return result == true;
  }

  @override
  State<BrandsFormView> createState() => _BrandsFormViewState();
}

class _BrandsFormViewState extends State<BrandsFormView> {
  late final TextEditingController _nameController;
  late final TextEditingController _slugController;
  late final TextEditingController _descriptionController;

  bool _isActive = true;
  bool _slugEditedManually = false;
  bool _isSaving = false;
  String? _generalError;
  String? _nameError;
  String? _slugError;

  bool get _isEditing => widget.brand != null;

  @override
  void initState() {
    super.initState();
    final brand = widget.brand;
    _nameController = TextEditingController(text: brand?.name ?? '');
    _slugController = TextEditingController(text: brand?.slug ?? '');
    _descriptionController =
        TextEditingController(text: brand?.description ?? '');
    _isActive = brand?.isActive ?? true;
    _slugEditedManually = _isEditing;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _slugController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String _slugify(String input) {
    return input
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s-]'), '')
        .replaceAll(RegExp(r'[\s_]+'), '-')
        .replaceAll(RegExp(r'-+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');
  }

  void _onNameChanged(String value) {
    if (!_slugEditedManually) {
      _slugController.text = _slugify(value);
    }
    _clearFieldErrors();
  }

  void _clearFieldErrors() {
    if (_generalError != null || _nameError != null || _slugError != null) {
      setState(() {
        _generalError = null;
        _nameError = null;
        _slugError = null;
      });
    }
  }

  Future<void> _submit() async {
    if (_isSaving) return;

    final name = _nameController.text.trim();
    final slug = _slugController.text.trim();

    String? nameErr;
    String? slugErr;

    if (name.isEmpty) {
      nameErr = 'Brand name is required.';
    }
    if (slug.isEmpty) {
      slugErr = 'Slug is required.';
    }

    if (nameErr != null || slugErr != null) {
      setState(() {
        _nameError = nameErr;
        _slugError = slugErr;
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _generalError = null;
      _nameError = null;
      _slugError = null;
    });

    try {
      await widget.onSave(
        id: widget.brand?.id,
        name: name,
        slug: slug,
        description: _descriptionController.text,
        isActive: _isActive,
      );

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _nameError = e.fieldError('name');
        _slugError = e.fieldError('slug');
        if (_nameError == null && _slugError == null) {
          _generalError = e.message;
        } else if (e.statusCode != 422) {
          _generalError = e.message;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _generalError = 'Failed to save brand. Please try again.';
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
                  _isEditing ? 'Edit Brand' : 'Add Brand',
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
            onChanged: _onNameChanged,
            decoration: InputDecoration(
              labelText: 'Brand Name *',
              errorText: _nameError,
            ),
          ),
          verticalSpaceSmall,
          TextField(
            controller: _slugController,
            enabled: !_isSaving,
            onChanged: (_) {
              _slugEditedManually = true;
              _clearFieldErrors();
            },
            decoration: InputDecoration(
              labelText: 'Slug *',
              errorText: _slugError,
            ),
          ),
          verticalSpaceSmall,
          TextField(
            controller: _descriptionController,
            enabled: !_isSaving,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Description',
              alignLabelWithHint: true,
            ),
          ),
          verticalSpaceSmall,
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
