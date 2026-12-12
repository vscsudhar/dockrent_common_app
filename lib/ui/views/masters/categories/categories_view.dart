import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/masters/categories/categories_viewmodel.dart';
import 'package:dockrent_app/ui/views/masters/categories/category_form_view.dart';
import 'package:dockrent_app/ui/widgets/app_shell.dart';
import 'package:dockrent_app/ui/widgets/confirm_delete_dialog.dart';
import 'package:dockrent_app/ui/widgets/responsive_data_view.dart';
import 'package:dockrent_app/ui/widgets/responsive_page_header.dart';
import 'package:dockrent_app/ui/widgets/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';

class CategoriesView extends StatefulWidget {
  const CategoriesView({super.key});

  @override
  State<CategoriesView> createState() => _CategoriesViewState();
}

class _CategoriesViewState extends State<CategoriesView> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ViewModelBuilder<CategoriesViewModel>.reactive(
      viewModelBuilder: () => CategoriesViewModel(),
      onViewModelReady: (vm) => vm.init(),
      builder: (context, viewModel, _) {
        Future<void> openForm({dynamic category}) async {
          final saved = await CategoryFormView.show(
            context,
            category: category,
            parentOptions: viewModel.eligibleParentsFor(category),
            onSave: viewModel.saveCategory,
          );
          if (saved && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  category == null ? 'Category created.' : 'Category updated.',
                ),
              ),
            );
          }
        }

        Future<void> handleDelete(category) async {
          final confirmed = await ConfirmDeleteDialog.show(
            context,
            title: 'Delete Category',
            message:
                'Are you sure you want to delete "${category.name}"? This action cannot be undone.',
          );
          if (!confirmed) return;

          final error = await viewModel.deleteCategory(category);
          if (!context.mounted) return;

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(error ?? 'Category deleted.'),
            ),
          );
        }

        Future<void> handleToggleStatus(category) async {
          final error = await viewModel.toggleStatus(category);
          if (!context.mounted) return;

          if (error != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(error)),
            );
          }
        }

        return AppShell(
          activeKey: 'masters.categories',
          title: 'Categories',
          onCompanyChanged: () async {
            _searchController.clear();
            await viewModel.onCompanyChanged();
          },
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Masters / Categories',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                verticalSpaceTiny,
                ResponsivePageHeader(
                  title: 'Categories',
                  subtitle:
                      'Organize products into parent and child categories',
                  actions: [
                    FilledButton.icon(
                      onPressed: viewModel.isMutating ? null : () => openForm(),
                      icon: const Icon(Icons.add),
                      label: const Text('Add Category'),
                    ),
                  ],
                ),
                verticalSpaceMedium,
                _buildFilters(context, viewModel),
                verticalSpaceMedium,
                ResponsiveDataView(
                  items: viewModel.categories,
                  isLoading: viewModel.isLoading,
                  errorMessage: viewModel.errorMessage,
                  onRetry: () => viewModel.loadCategories(),
                  emptyTitle: viewModel.hasActiveFilters
                      ? 'No matching categories'
                      : 'No categories yet',
                  emptyMessage: viewModel.hasActiveFilters
                      ? 'Try adjusting your search or status filter.'
                      : 'Create your first product category to get started.',
                  emptyAction: viewModel.hasActiveFilters
                      ? OutlinedButton(
                          onPressed: () {
                            _searchController.clear();
                            viewModel.onSearchChanged('');
                            viewModel.setActiveFilter(null);
                          },
                          child: const Text('Clear Filters'),
                        )
                      : FilledButton.icon(
                          onPressed: () => openForm(),
                          icon: const Icon(Icons.add),
                          label: const Text('Add Category'),
                        ),
                  currentPage: viewModel.currentPage,
                  lastPage: viewModel.lastPage,
                  total: viewModel.total,
                  onPageChanged: (page) => viewModel.loadCategories(page: page),
                  columns: const [
                    DataColumn(label: Text('Name')),
                    DataColumn(label: Text('Slug')),
                    DataColumn(label: Text('Parent')),
                    DataColumn(label: Text('Order')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rowBuilder: (cat) => DataRow(
                    cells: [
                      DataCell(Text(cat.name)),
                      DataCell(Text(cat.slug)),
                      DataCell(Text(cat.parent?.name ?? '—')),
                      DataCell(Text(cat.sortOrder.toString())),
                      DataCell(StatusBadge(isActive: cat.isActive)),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: viewModel.isMutating
                                  ? null
                                  : () => openForm(category: cat),
                              icon: const Icon(Icons.edit_outlined),
                              tooltip: 'Edit',
                            ),
                            IconButton(
                              onPressed: viewModel.isMutating
                                  ? null
                                  : () => handleToggleStatus(cat),
                              icon: Icon(
                                cat.isActive
                                    ? Icons.toggle_on
                                    : Icons.toggle_off_outlined,
                              ),
                              tooltip: cat.isActive ? 'Deactivate' : 'Activate',
                            ),
                            IconButton(
                              onPressed: viewModel.isMutating
                                  ? null
                                  : () => handleDelete(cat),
                              icon: Icon(
                                Icons.delete_outline,
                                color: colorScheme.error,
                              ),
                              tooltip: 'Delete',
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
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              StatusBadge(isActive: cat.isActive),
                            ],
                          ),
                          verticalSpaceTiny,
                          Text(
                            'Slug: ${cat.slug}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          if (cat.parent != null) ...[
                            verticalSpaceTiny,
                            Text(
                              'Parent: ${cat.parent!.name}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                          verticalSpaceSmall,
                          Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            children: [
                              TextButton.icon(
                                onPressed: viewModel.isMutating
                                    ? null
                                    : () => openForm(category: cat),
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                label: const Text('Edit'),
                              ),
                              TextButton.icon(
                                onPressed: viewModel.isMutating
                                    ? null
                                    : () => handleToggleStatus(cat),
                                icon: Icon(
                                  cat.isActive
                                      ? Icons.block
                                      : Icons.check_circle_outline,
                                  size: 18,
                                ),
                                label: Text(
                                  cat.isActive ? 'Deactivate' : 'Activate',
                                ),
                              ),
                              TextButton.icon(
                                onPressed: viewModel.isMutating
                                    ? null
                                    : () => handleDelete(cat),
                                style: TextButton.styleFrom(
                                  foregroundColor: colorScheme.error,
                                ),
                                icon:
                                    const Icon(Icons.delete_outline, size: 18),
                                label: const Text('Delete'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFilters(BuildContext context, CategoriesViewModel viewModel) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = AppBreakpoints.isMobile(constraints.maxWidth);

        final searchField = TextField(
          controller: _searchController,
          onChanged: viewModel.onSearchChanged,
          decoration: InputDecoration(
            hintText: 'Search categories...',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    onPressed: () {
                      _searchController.clear();
                      viewModel.onSearchChanged('');
                    },
                    icon: const Icon(Icons.clear),
                    tooltip: 'Clear search',
                  )
                : null,
          ),
        );

        final statusFilter = DropdownButtonFormField<bool?>(
          initialValue: viewModel.activeFilter,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Status'),
          items: const [
            DropdownMenuItem<bool?>(value: null, child: Text('All')),
            DropdownMenuItem<bool?>(value: true, child: Text('Active')),
            DropdownMenuItem<bool?>(value: false, child: Text('Inactive')),
          ],
          onChanged: (value) => viewModel.setActiveFilter(value),
        );

        if (isMobile) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              searchField,
              verticalSpaceSmall,
              statusFilter,
            ],
          );
        }

        return Row(
          children: [
            Expanded(child: searchField),
            horizontalSpaceSmall,
            SizedBox(width: 160, child: statusFilter),
          ],
        );
      },
    );
  }
}
