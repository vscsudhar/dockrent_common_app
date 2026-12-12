import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/views/masters/models/category_model.dart';
import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:flutter/material.dart';

typedef SaveCategoryCallback = Future<CategoryModel> Function({
  int? id,
  required String name,
  required String slug,
  String? description,
  int? parentId,
  int sortOrder,
  bool isActive,
});

class CategoryFormView extends StatefulWidget {
  final CategoryModel? category;
  final List<CategoryModel> parentOptions;
  final SaveCategoryCallback onSave;
  final bool isBottomSheet;

  const CategoryFormView({
    super.key,
    required this.parentOptions,
    required this.onSave,
    this.category,
    this.isBottomSheet = false,
  });

  static Future<bool> show(
    BuildContext context, {
    CategoryModel? category,
    required List<CategoryModel> parentOptions,
    required SaveCategoryCallback onSave,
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
          child: CategoryFormView(
            category: category,
            parentOptions: parentOptions,
            onSave: onSave,
            isBottomSheet: true,
          ),
        ),
      );
      return result == true;
    }

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: CategoryFormView(
            category: category,
            parentOptions: parentOptions,
            onSave: onSave,
          ),
        ),
      ),
    );
    return result == true;
  }

  @override
  State<CategoryFormView> createState() => _CategoryFormViewState();
}

class _CategoryFormViewState extends State<CategoryFormView> {
  late final TextEditingController _nameController;
  late final TextEditingController _slugController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _sortOrderController;

  int? _selectedParentId;
  bool _isActive = true;
  bool _slugEditedManually = false;
  bool _isSaving = false;
  String? _generalError;
  String? _nameError;
  String? _slugError;
  String? _parentError;
  String? _sortOrderError;

  bool get _isEditing => widget.category != null;

  @override
  void initState() {
    super.initState();
    final cat = widget.category;
    _nameController = TextEditingController(text: cat?.name ?? '');
    _slugController = TextEditingController(text: cat?.slug ?? '');
    _descriptionController =
        TextEditingController(text: cat?.description ?? '');
    _sortOrderController =
        TextEditingController(text: (cat?.sortOrder ?? 0).toString());

    final candidateParentId = cat?.parentId;
    final validParentIds = widget.parentOptions.map((c) => c.id).toSet();
    _selectedParentId =
        candidateParentId != null && validParentIds.contains(candidateParentId)
            ? candidateParentId
            : null;
    _isActive = cat?.isActive ?? true;
    _slugEditedManually = _isEditing;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _slugController.dispose();
    _descriptionController.dispose();
    _sortOrderController.dispose();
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
    if (_generalError != null ||
        _nameError != null ||
        _slugError != null ||
        _parentError != null ||
        _sortOrderError != null) {
      setState(() {
        _generalError = null;
        _nameError = null;
        _slugError = null;
        _parentError = null;
        _sortOrderError = null;
      });
    }
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    final slug = _slugController.text.trim();
    final sortOrder = int.tryParse(_sortOrderController.text.trim());

    String? nameErr;
    String? slugErr;
    String? sortErr;

    if (name.isEmpty) {
      nameErr = 'Category name is required.';
    }
    if (slug.isEmpty) {
      slugErr = 'Slug is required.';
    }
    if (sortOrder == null || sortOrder < 0) {
      sortErr = 'Sort order must be 0 or greater.';
    }

    if (nameErr != null || slugErr != null || sortErr != null) {
      setState(() {
        _nameError = nameErr;
        _slugError = slugErr;
        _sortOrderError = sortErr;
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _generalError = null;
      _nameError = null;
      _slugError = null;
      _parentError = null;
      _sortOrderError = null;
    });

    try {
      await widget.onSave(
        id: widget.category?.id,
        name: name,
        slug: slug,
        description: _descriptionController.text,
        parentId: _selectedParentId,
        sortOrder: sortOrder!,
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
        _parentError = e.fieldError('parent_id');
        _sortOrderError = e.fieldError('sort_order');
        if (_nameError == null &&
            _slugError == null &&
            _parentError == null &&
            _sortOrderError == null) {
          _generalError = e.message;
        } else if (e.statusCode != 422) {
          _generalError = e.message;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _generalError = 'Failed to save category. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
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
                  _isEditing ? 'Edit Category' : 'Add Category',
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
              labelText: 'Category Name *',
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
          DropdownButtonFormField<int?>(
            initialValue: _selectedParentId,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'Parent Category',
              errorText: _parentError,
            ),
            items: [
              const DropdownMenuItem<int?>(
                value: null,
                child: Text('None (Root Category)'),
              ),
              ...widget.parentOptions.map(
                (option) => DropdownMenuItem<int?>(
                  value: option.id,
                  child: Text(
                    option.name,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
            onChanged: _isSaving
                ? null
                : (value) {
                    setState(() {
                      _selectedParentId = value;
                      _parentError = null;
                    });
                  },
          ),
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
