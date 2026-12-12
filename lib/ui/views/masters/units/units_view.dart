import 'package:dockrent_app/ui/views/masters/models/unit_model.dart';
import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/masters/units/units_form_view.dart';
import 'package:dockrent_app/ui/views/masters/units/units_viewmodel.dart';
import 'package:dockrent_app/ui/widgets/app_shell.dart';
import 'package:dockrent_app/ui/widgets/confirm_delete_dialog.dart';
import 'package:dockrent_app/ui/widgets/responsive_data_view.dart';
import 'package:dockrent_app/ui/widgets/responsive_page_header.dart';
import 'package:dockrent_app/ui/widgets/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';

class UnitsView extends StatefulWidget {
  const UnitsView({super.key});

  @override
  State<UnitsView> createState() => _UnitsViewState();
}

class _UnitsViewState extends State<UnitsView> {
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

    return ViewModelBuilder<UnitsViewModel>.reactive(
      viewModelBuilder: () => UnitsViewModel(),
      onViewModelReady: (vm) => vm.init(),
      builder: (context, viewModel, _) {
        Future<void> openForm({UnitModel? unit}) async {
          final saved = await UnitsFormView.show(
            context,
            unit: unit,
            onSave: viewModel.saveUnit,
          );
          if (saved && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(unit == null ? 'Unit created.' : 'Unit updated.'),
              ),
            );
          }
        }

        Future<void> handleDelete(UnitModel unit) async {
          final confirmed = await ConfirmDeleteDialog.show(
            context,
            title: 'Delete Unit',
            message:
                'Are you sure you want to delete "${unit.name} (${unit.shortName})"?',
          );
          if (!confirmed) return;

          final error = await viewModel.deleteUnit(unit);
          if (!context.mounted) return;

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error ?? 'Unit deleted.')),
          );
        }

        Future<void> handleToggleStatus(UnitModel unit) async {
          final error = await viewModel.toggleStatus(unit);
          if (!context.mounted) return;

          if (error != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(error)),
            );
          }
        }

        return AppShell(
          activeKey: 'masters.units',
          title: 'Units',
          onCompanyChanged: () async {
            _searchController.clear();
            await viewModel.onCompanyChanged();
          },
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Masters / Units',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                verticalSpaceTiny,
                ResponsivePageHeader(
                  title: 'Units',
                  subtitle:
                      'Manage units of measurement for products and billing',
                  actions: [
                    FilledButton.icon(
                      onPressed: viewModel.isMutating ? null : () => openForm(),
                      icon: const Icon(Icons.add),
                      label: const Text('Add Unit'),
                    ),
                  ],
                ),
                verticalSpaceMedium,
                _buildFilters(context, viewModel),
                verticalSpaceMedium,
                ResponsiveDataView<UnitModel>(
                  items: viewModel.units,
                  isLoading: viewModel.isLoading,
                  errorMessage: viewModel.errorMessage,
                  onRetry: () => viewModel.loadUnits(),
                  emptyTitle: viewModel.hasActiveFilters
                      ? 'No matching units'
                      : 'No units yet',
                  emptyMessage: viewModel.hasActiveFilters
                      ? 'Try adjusting your search or status filter.'
                      : 'Create your first unit of measurement (e.g., PCS, KG).',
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
                          label: const Text('Add Unit'),
                        ),
                  currentPage: viewModel.currentPage,
                  lastPage: viewModel.lastPage,
                  total: viewModel.total,
                  onPageChanged: (page) => viewModel.loadUnits(page: page),
                  columns: const [
                    DataColumn(label: Text('Name')),
                    DataColumn(label: Text('Short Name')),
                    DataColumn(label: Text('Decimals')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rowBuilder: (unit) => DataRow(
                    cells: [
                      DataCell(Text(unit.name)),
                      DataCell(Text(unit.shortName)),
                      DataCell(
                        StatusBadge(
                          isActive: unit.allowDecimal,
                          activeLabel: 'Decimal',
                          inactiveLabel: 'Whole',
                        ),
                      ),
                      DataCell(StatusBadge(isActive: unit.isActive)),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: viewModel.isMutating
                                  ? null
                                  : () => openForm(unit: unit),
                              icon: const Icon(Icons.edit_outlined),
                              tooltip: 'Edit',
                            ),
                            IconButton(
                              onPressed: viewModel.isMutating
                                  ? null
                                  : () => handleToggleStatus(unit),
                              icon: Icon(
                                unit.isActive
                                    ? Icons.toggle_on
                                    : Icons.toggle_off_outlined,
                              ),
                              tooltip:
                                  unit.isActive ? 'Deactivate' : 'Activate',
                            ),
                            IconButton(
                              onPressed: viewModel.isMutating
                                  ? null
                                  : () => handleDelete(unit),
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
                  mobileCardBuilder: (unit) => Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${unit.name} (${unit.shortName})',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              StatusBadge(isActive: unit.isActive),
                            ],
                          ),
                          verticalSpaceTiny,
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              StatusBadge(
                                isActive: unit.allowDecimal,
                                activeLabel: 'Allows Decimals',
                                inactiveLabel: 'Whole Numbers Only',
                              ),
                            ],
                          ),
                          verticalSpaceSmall,
                          Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            children: [
                              TextButton.icon(
                                onPressed: viewModel.isMutating
                                    ? null
                                    : () => openForm(unit: unit),
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                label: const Text('Edit'),
                              ),
                              TextButton.icon(
                                onPressed: viewModel.isMutating
                                    ? null
                                    : () => handleToggleStatus(unit),
                                icon: Icon(
                                  unit.isActive
                                      ? Icons.block
                                      : Icons.check_circle_outline,
                                  size: 18,
                                ),
                                label: Text(
                                  unit.isActive ? 'Deactivate' : 'Activate',
                                ),
                              ),
                              TextButton.icon(
                                onPressed: viewModel.isMutating
                                    ? null
                                    : () => handleDelete(unit),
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

  Widget _buildFilters(BuildContext context, UnitsViewModel viewModel) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = AppBreakpoints.isMobile(constraints.maxWidth);

        final searchField = TextField(
          controller: _searchController,
          onChanged: viewModel.onSearchChanged,
          decoration: InputDecoration(
            hintText: 'Search units...',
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
