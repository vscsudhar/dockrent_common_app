import 'package:dockrent_app/ui/views/masters/models/tax_rate_model.dart';
import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/masters/tax_rates/tax_rate_form_view.dart';
import 'package:dockrent_app/ui/views/masters/tax_rates/tax_rates_viewmodel.dart';
import 'package:dockrent_app/ui/widgets/app_shell.dart';
import 'package:dockrent_app/ui/widgets/confirm_delete_dialog.dart';
import 'package:dockrent_app/ui/widgets/responsive_data_view.dart';
import 'package:dockrent_app/ui/widgets/responsive_page_header.dart';
import 'package:dockrent_app/ui/widgets/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';

class TaxRatesView extends StatefulWidget {
  const TaxRatesView({super.key});

  @override
  State<TaxRatesView> createState() => _TaxRatesViewState();
}

class _TaxRatesViewState extends State<TaxRatesView> {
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

    return ViewModelBuilder<TaxRatesViewModel>.reactive(
      viewModelBuilder: () => TaxRatesViewModel(),
      onViewModelReady: (vm) => vm.init(),
      builder: (context, viewModel, _) {
        Future<void> openForm({TaxRateModel? taxRate}) async {
          final saved = await TaxRateFormView.show(
            context,
            taxRate: taxRate,
            onSave: viewModel.saveTaxRate,
          );
          if (saved && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  taxRate == null ? 'Tax rate created.' : 'Tax rate updated.',
                ),
              ),
            );
          }
        }

        Future<void> handleDelete(TaxRateModel taxRate) async {
          final confirmed = await ConfirmDeleteDialog.show(
            context,
            title: 'Delete Tax Rate',
            message:
                'Are you sure you want to delete "${taxRate.name} (${taxRate.formattedRate})"?',
          );
          if (!confirmed) return;

          final error = await viewModel.deleteTaxRate(taxRate);
          if (!context.mounted) return;

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error ?? 'Tax rate deleted.')),
          );
        }

        Future<void> handleToggleStatus(TaxRateModel taxRate) async {
          final error = await viewModel.toggleStatus(taxRate);
          if (!context.mounted) return;

          if (error != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(error)),
            );
          }
        }

        return AppShell(
          activeKey: 'masters.tax_rates',
          title: 'Tax Rates',
          onCompanyChanged: () async {
            _searchController.clear();
            await viewModel.onCompanyChanged();
          },
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Masters / Tax Rates',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                verticalSpaceTiny,
                ResponsivePageHeader(
                  title: 'Tax Rates',
                  subtitle: 'Manage GST and tax slabs for products and billing',
                  actions: [
                    FilledButton.icon(
                      onPressed: viewModel.isMutating ? null : () => openForm(),
                      icon: const Icon(Icons.add),
                      label: const Text('Add Tax Rate'),
                    ),
                  ],
                ),
                verticalSpaceMedium,
                _buildFilters(context, viewModel),
                verticalSpaceMedium,
                ResponsiveDataView<TaxRateModel>(
                  items: viewModel.taxRates,
                  isLoading: viewModel.isLoading,
                  errorMessage: viewModel.errorMessage,
                  onRetry: () => viewModel.loadTaxRates(),
                  emptyTitle: viewModel.hasActiveFilters
                      ? 'No matching tax rates'
                      : 'No tax rates yet',
                  emptyMessage: viewModel.hasActiveFilters
                      ? 'Try adjusting your search or status filter.'
                      : 'Create your first tax rate (e.g., GST 18%).',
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
                          label: const Text('Add Tax Rate'),
                        ),
                  currentPage: viewModel.currentPage,
                  lastPage: viewModel.lastPage,
                  total: viewModel.total,
                  onPageChanged: (page) => viewModel.loadTaxRates(page: page),
                  columns: const [
                    DataColumn(label: Text('Name')),
                    DataColumn(label: Text('Code')),
                    DataColumn(label: Text('Rate')),
                    DataColumn(label: Text('Type')),
                    DataColumn(label: Text('Default')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rowBuilder: (taxRate) => DataRow(
                    cells: [
                      DataCell(Text(taxRate.name)),
                      DataCell(Text(taxRate.code)),
                      DataCell(Text(taxRate.formattedRate)),
                      DataCell(Text(taxRate.taxType.toUpperCase())),
                      DataCell(
                        taxRate.isDefault
                            ? const StatusBadge(
                                isActive: true,
                                activeLabel: 'Default',
                              )
                            : const Text('—'),
                      ),
                      DataCell(StatusBadge(isActive: taxRate.isActive)),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: viewModel.isMutating
                                  ? null
                                  : () => openForm(taxRate: taxRate),
                              icon: const Icon(Icons.edit_outlined),
                              tooltip: 'Edit',
                            ),
                            IconButton(
                              onPressed: viewModel.isMutating
                                  ? null
                                  : () => handleToggleStatus(taxRate),
                              icon: Icon(
                                taxRate.isActive
                                    ? Icons.toggle_on
                                    : Icons.toggle_off_outlined,
                              ),
                              tooltip:
                                  taxRate.isActive ? 'Deactivate' : 'Activate',
                            ),
                            IconButton(
                              onPressed: viewModel.isMutating
                                  ? null
                                  : () => handleDelete(taxRate),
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
                  mobileCardBuilder: (taxRate) => Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${taxRate.name} (${taxRate.formattedRate})',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              StatusBadge(isActive: taxRate.isActive),
                            ],
                          ),
                          verticalSpaceTiny,
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Code: ${taxRate.code} • ${taxRate.taxType.toUpperCase()}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              if (taxRate.isDefault)
                                const StatusBadge(
                                  isActive: true,
                                  activeLabel: 'Default',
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
                                    : () => openForm(taxRate: taxRate),
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                label: const Text('Edit'),
                              ),
                              TextButton.icon(
                                onPressed: viewModel.isMutating
                                    ? null
                                    : () => handleToggleStatus(taxRate),
                                icon: Icon(
                                  taxRate.isActive
                                      ? Icons.block
                                      : Icons.check_circle_outline,
                                  size: 18,
                                ),
                                label: Text(
                                  taxRate.isActive ? 'Deactivate' : 'Activate',
                                ),
                              ),
                              TextButton.icon(
                                onPressed: viewModel.isMutating
                                    ? null
                                    : () => handleDelete(taxRate),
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

  Widget _buildFilters(BuildContext context, TaxRatesViewModel viewModel) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = AppBreakpoints.isMobile(constraints.maxWidth);

        final searchField = TextField(
          controller: _searchController,
          onChanged: viewModel.onSearchChanged,
          decoration: InputDecoration(
            hintText: 'Search tax rates...',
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
