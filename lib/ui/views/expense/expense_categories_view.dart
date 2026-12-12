import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/expense/expense_viewmodel.dart';
import 'package:dockrent_app/ui/views/expense/models/expense_category_model.dart';
import 'package:dockrent_app/ui/widgets/confirm_delete_dialog.dart';
import 'package:dockrent_app/ui/widgets/responsive_data_view.dart';
import 'package:dockrent_app/ui/widgets/status_badge.dart';
import 'package:flutter/material.dart';

class ExpenseCategoriesView extends StatelessWidget {
  final ExpenseViewModel viewModel;
  final TextEditingController searchController;

  const ExpenseCategoriesView({
    super.key,
    required this.viewModel,
    required this.searchController,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    Future<void> openCategoryForm({ExpenseCategoryModel? category}) async {
      final saved = await _ExpenseCategoryFormDialog.show(
        context,
        category: category,
        onSave: viewModel.saveCategory,
      );
      if (saved && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              category == null
                  ? 'Expense category created.'
                  : 'Expense category updated.',
            ),
          ),
        );
      }
    }

    Future<void> handleDelete(ExpenseCategoryModel category) async {
      final confirmed = await ConfirmDeleteDialog.show(
        context,
        title: 'Delete Expense Category',
        message: 'Are you sure you want to delete "${category.name}"?',
      );
      if (!confirmed) return;

      final error = await viewModel.deleteCategory(category);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error ?? 'Expense category deleted.')),
      );
    }

    Future<void> handleToggle(ExpenseCategoryModel category) async {
      final error = await viewModel.toggleCategoryStatus(category);
      if (!context.mounted) return;
      if (error != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error)));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final isMobile = AppBreakpoints.isMobile(constraints.maxWidth);
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: isMobile ? constraints.maxWidth : 280,
                  child: TextField(
                    controller: searchController,
                    onChanged: viewModel.onCategorySearchChanged,
                    decoration: InputDecoration(
                      hintText: 'Search categories...',
                      prefixIcon: const Icon(Icons.search),
                      isDense: true,
                      suffixIcon: viewModel.categorySearchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                searchController.clear();
                                viewModel.onCategorySearchChanged('');
                              },
                            )
                          : null,
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed:
                      viewModel.isMutating ? null : () => openCategoryForm(),
                  icon: const Icon(Icons.add),
                  label: const Text('Add Category'),
                ),
              ],
            );
          },
        ),
        verticalSpaceMedium,
        ResponsiveDataView<ExpenseCategoryModel>(
          items: viewModel.categories,
          isLoading: viewModel.isLoadingCategories,
          errorMessage: viewModel.categoriesError,
          onRetry: () => viewModel.loadCategories(force: true),
          emptyTitle: 'No expense categories yet',
          emptyMessage:
              'Create categories like Rent, Utilities, or Travel to organize expenses.',
          emptyAction: FilledButton.icon(
            onPressed: () => openCategoryForm(),
            icon: const Icon(Icons.add),
            label: const Text('Add Category'),
          ),
          currentPage: viewModel.categoriesPage,
          lastPage: viewModel.categoriesLastPage,
          total: viewModel.categoriesTotal,
          onPageChanged: (page) =>
              viewModel.loadCategories(page: page, force: true),
          columns: const [
            DataColumn(label: Text('Name')),
            DataColumn(label: Text('Description')),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Actions')),
          ],
          rowBuilder: (cat) => DataRow(
            cells: [
              DataCell(Text(cat.name)),
              DataCell(Text(cat.description ?? '—')),
              DataCell(StatusBadge(isActive: cat.isActive)),
              DataCell(
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Edit',
                      onPressed: viewModel.isMutating
                          ? null
                          : () => openCategoryForm(category: cat),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      tooltip: cat.isActive ? 'Deactivate' : 'Activate',
                      onPressed:
                          viewModel.isMutating ? null : () => handleToggle(cat),
                      icon: Icon(
                        cat.isActive
                            ? Icons.toggle_on_outlined
                            : Icons.toggle_off_outlined,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Delete',
                      onPressed:
                          viewModel.isMutating ? null : () => handleDelete(cat),
                      icon: Icon(
                        Icons.delete_outline,
                        color: colorScheme.error,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          mobileCardBuilder: (cat) => Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          cat.name,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      StatusBadge(isActive: cat.isActive),
                    ],
                  ),
                  if (cat.description != null &&
                      cat.description!.isNotEmpty) ...[
                    verticalSpaceTiny,
                    Text(cat.description!),
                  ],
                  verticalSpaceSmall,
                  Wrap(
                    spacing: 6,
                    children: [
                      TextButton.icon(
                        onPressed: viewModel.isMutating
                            ? null
                            : () => openCategoryForm(category: cat),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Edit'),
                      ),
                      TextButton.icon(
                        onPressed: viewModel.isMutating
                            ? null
                            : () => handleToggle(cat),
                        icon: Icon(
                          cat.isActive
                              ? Icons.toggle_off_outlined
                              : Icons.toggle_on_outlined,
                          size: 18,
                        ),
                        label: Text(cat.isActive ? 'Deactivate' : 'Activate'),
                      ),
                      TextButton.icon(
                        onPressed: viewModel.isMutating
                            ? null
                            : () => handleDelete(cat),
                        icon: Icon(
                          Icons.delete_outline,
                          size: 18,
                          color: colorScheme.error,
                        ),
                        label: Text(
                          'Delete',
                          style: TextStyle(color: colorScheme.error),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ExpenseCategoryFormDialog extends StatefulWidget {
  final ExpenseCategoryModel? category;
  final Future<ExpenseCategoryModel> Function({
    int? id,
    required String name,
    String? description,
    bool isActive,
  }) onSave;

  const _ExpenseCategoryFormDialog({
    this.category,
    required this.onSave,
  });

  static Future<bool> show(
    BuildContext context, {
    ExpenseCategoryModel? category,
    required Future<ExpenseCategoryModel> Function({
      int? id,
      required String name,
      String? description,
      bool isActive,
    }) onSave,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: _ExpenseCategoryFormDialog(
            category: category,
            onSave: onSave,
          ),
        ),
      ),
    );
    return result == true;
  }

  @override
  State<_ExpenseCategoryFormDialog> createState() =>
      _ExpenseCategoryFormDialogState();
}

class _ExpenseCategoryFormDialogState
    extends State<_ExpenseCategoryFormDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late bool _isActive;
  bool _isSaving = false;
  String? _nameError;
  String? _generalError;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.category?.name ?? '');
    _descriptionController =
        TextEditingController(text: widget.category?.description ?? '');
    _isActive = widget.category?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'Category name is required.');
      return;
    }

    setState(() {
      _isSaving = true;
      _nameError = null;
      _generalError = null;
    });

    try {
      await widget.onSave(
        id: widget.category?.id,
        name: name,
        description: _descriptionController.text,
        isActive: _isActive,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _nameError = e.fieldError('name');
        if (_nameError == null) _generalError = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _generalError = 'Failed to save category.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.category != null;
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isEditing ? 'Edit Expense Category' : 'Add Expense Category',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          verticalSpaceMedium,
          if (_generalError != null) ...[
            Text(_generalError!, style: TextStyle(color: colorScheme.error)),
            verticalSpaceSmall,
          ],
          TextFormField(
            controller: _nameController,
            enabled: !_isSaving,
            decoration: InputDecoration(
              labelText: 'Category Name *',
              errorText: _nameError,
            ),
          ),
          verticalSpaceSmall,
          TextFormField(
            controller: _descriptionController,
            enabled: !_isSaving,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Description'),
          ),
          if (isEditing) ...[
            verticalSpaceSmall,
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Active'),
              value: _isActive,
              onChanged:
                  _isSaving ? null : (v) => setState(() => _isActive = v),
            ),
          ],
          verticalSpaceMedium,
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed:
                    _isSaving ? null : () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              horizontalSpaceSmall,
              FilledButton(
                onPressed: _isSaving ? null : _submit,
                child: Text(isEditing ? 'Save' : 'Create'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
