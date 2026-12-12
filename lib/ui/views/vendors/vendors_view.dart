import 'package:dockrent_app/ui/views/vendors/models/vendor_model.dart';
import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/vendors/vendor_form_view.dart';
import 'package:dockrent_app/ui/views/vendors/vendors_viewmodel.dart';
import 'package:dockrent_app/ui/widgets/app_shell.dart';
import 'package:dockrent_app/ui/widgets/confirm_delete_dialog.dart';
import 'package:dockrent_app/ui/widgets/responsive_data_view.dart';
import 'package:dockrent_app/ui/widgets/responsive_page_header.dart';
import 'package:dockrent_app/ui/widgets/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';

class VendorsView extends StatefulWidget {
  const VendorsView({super.key});

  @override
  State<VendorsView> createState() => _VendorsViewState();
}

class _VendorsViewState extends State<VendorsView> {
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

    return ViewModelBuilder<VendorsViewModel>.reactive(
      viewModelBuilder: () => VendorsViewModel(),
      onViewModelReady: (vm) => vm.init(),
      builder: (context, viewModel, _) {
        Future<void> openForm({VendorModel? vendor}) async {
          final saved = await VendorFormView.show(
            context,
            vendor: vendor,
            onSave: viewModel.saveVendor,
          );
          if (saved && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  vendor == null ? 'Vendor created.' : 'Vendor updated.',
                ),
              ),
            );
          }
        }

        Future<void> handleDelete(VendorModel vendor) async {
          final confirmed = await ConfirmDeleteDialog.show(
            context,
            title: 'Delete Vendor',
            message:
                'Are you sure you want to delete "${vendor.name} (${vendor.vendorCode})"?',
          );
          if (!confirmed) return;

          final error = await viewModel.deleteVendor(vendor);
          if (!context.mounted) return;

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error ?? 'Vendor deleted.')),
          );
        }

        Future<void> handleToggleStatus(VendorModel vendor) async {
          final error = await viewModel.toggleStatus(vendor);
          if (!context.mounted) return;

          if (error != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(error)),
            );
          }
        }

        return AppShell(
          activeKey: 'vendor',
          title: 'Vendors',
          onCompanyChanged: () async {
            _searchController.clear();
            await viewModel.onCompanyChanged();
          },
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Vendors',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                verticalSpaceTiny,
                ResponsivePageHeader(
                  title: 'Vendors',
                  subtitle: 'Manage suppliers and service vendors',
                  actions: [
                    FilledButton.icon(
                      onPressed: viewModel.isMutating ? null : () => openForm(),
                      icon: const Icon(Icons.add),
                      label: const Text('Add Vendor'),
                    ),
                  ],
                ),
                verticalSpaceMedium,
                _buildFilters(context, viewModel),
                verticalSpaceMedium,
                ResponsiveDataView<VendorModel>(
                  items: viewModel.vendors,
                  isLoading: viewModel.isLoading,
                  errorMessage: viewModel.errorMessage,
                  onRetry: () => viewModel.loadVendors(force: true),
                  emptyTitle: viewModel.hasActiveFilters
                      ? 'No matching vendors'
                      : 'No vendors yet',
                  emptyMessage: viewModel.hasActiveFilters
                      ? 'Try adjusting your search, type, or status filter.'
                      : 'Create your first vendor to get started.',
                  emptyAction: viewModel.hasActiveFilters
                      ? OutlinedButton(
                          onPressed: () {
                            _searchController.clear();
                            viewModel.clearFilters();
                          },
                          child: const Text('Clear Filters'),
                        )
                      : FilledButton.icon(
                          onPressed: () => openForm(),
                          icon: const Icon(Icons.add),
                          label: const Text('Add Vendor'),
                        ),
                  currentPage: viewModel.currentPage,
                  lastPage: viewModel.lastPage,
                  total: viewModel.total,
                  onPageChanged: (page) =>
                      viewModel.loadVendors(page: page, force: true),
                  columns: const [
                    DataColumn(label: Text('Code')),
                    DataColumn(label: Text('Name')),
                    DataColumn(label: Text('Type')),
                    DataColumn(label: Text('Phone')),
                    DataColumn(label: Text('Email')),
                    DataColumn(label: Text('GSTIN')),
                    DataColumn(label: Text('Opening Balance')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rowBuilder: (vendor) => DataRow(
                    cells: [
                      DataCell(Text(vendor.vendorCode)),
                      DataCell(Text(vendor.name)),
                      DataCell(
                        StatusBadge(
                          isActive: vendor.vendorType == 'business',
                          activeLabel: 'Business',
                          inactiveLabel: 'Individual',
                        ),
                      ),
                      DataCell(Text(vendor.phone ?? '—')),
                      DataCell(Text(vendor.email ?? '—')),
                      DataCell(Text(vendor.gstin ?? '—')),
                      DataCell(
                        Text(
                          vendor.openingBalance > 0
                              ? '${vendor.formattedOpeningBalance} (${vendor.openingBalanceType})'
                              : vendor.formattedOpeningBalance,
                        ),
                      ),
                      DataCell(StatusBadge(isActive: vendor.isActive)),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: viewModel.isMutating
                                  ? null
                                  : () => openForm(vendor: vendor),
                              icon: const Icon(Icons.edit_outlined),
                              tooltip: 'Edit',
                            ),
                            IconButton(
                              onPressed: viewModel.isMutating
                                  ? null
                                  : () => handleToggleStatus(vendor),
                              icon: Icon(
                                vendor.isActive
                                    ? Icons.toggle_on
                                    : Icons.toggle_off_outlined,
                              ),
                              tooltip:
                                  vendor.isActive ? 'Deactivate' : 'Activate',
                            ),
                            IconButton(
                              onPressed: viewModel.isMutating
                                  ? null
                                  : () => handleDelete(vendor),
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
                  mobileCardBuilder: (vendor) => Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  vendor.name,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              StatusBadge(isActive: vendor.isActive),
                            ],
                          ),
                          verticalSpaceTiny,
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                vendor.vendorCode,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              StatusBadge(
                                isActive: vendor.vendorType == 'business',
                                activeLabel: 'Business',
                                inactiveLabel: 'Individual',
                              ),
                            ],
                          ),
                          if (vendor.phone != null &&
                              vendor.phone!.isNotEmpty) ...[
                            verticalSpaceTiny,
                            Text(
                              'Phone: ${vendor.phone}',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                          if (vendor.email != null &&
                              vendor.email!.isNotEmpty) ...[
                            verticalSpaceTiny,
                            Text(
                              'Email: ${vendor.email}',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                          if (vendor.gstin != null &&
                              vendor.gstin!.isNotEmpty) ...[
                            verticalSpaceTiny,
                            Text(
                              'GSTIN: ${vendor.gstin}',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                          if (vendor.openingBalance > 0) ...[
                            verticalSpaceTiny,
                            Text(
                              'Balance: ${vendor.formattedOpeningBalance} (${vendor.openingBalanceType})',
                              style: theme.textTheme.bodySmall,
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
                                    : () => openForm(vendor: vendor),
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                label: const Text('Edit'),
                              ),
                              TextButton.icon(
                                onPressed: viewModel.isMutating
                                    ? null
                                    : () => handleToggleStatus(vendor),
                                icon: Icon(
                                  vendor.isActive
                                      ? Icons.block
                                      : Icons.check_circle_outline,
                                  size: 18,
                                ),
                                label: Text(
                                  vendor.isActive ? 'Deactivate' : 'Activate',
                                ),
                              ),
                              TextButton.icon(
                                onPressed: viewModel.isMutating
                                    ? null
                                    : () => handleDelete(vendor),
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

  Widget _buildFilters(BuildContext context, VendorsViewModel viewModel) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = AppBreakpoints.isMobile(constraints.maxWidth);

        final searchField = TextField(
          controller: _searchController,
          onChanged: viewModel.onSearchChanged,
          decoration: InputDecoration(
            hintText: 'Search name, code, phone, email, GSTIN...',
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

        final typeFilter = DropdownButtonFormField<String?>(
          initialValue: viewModel.vendorTypeFilter,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Type'),
          items: const [
            DropdownMenuItem<String?>(value: null, child: Text('All Types')),
            DropdownMenuItem<String?>(
              value: 'individual',
              child: Text('Individual'),
            ),
            DropdownMenuItem<String?>(
              value: 'business',
              child: Text('Business'),
            ),
          ],
          onChanged: (value) => viewModel.setVendorTypeFilter(value),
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
              typeFilter,
              verticalSpaceSmall,
              statusFilter,
            ],
          );
        }

        return Row(
          children: [
            Expanded(child: searchField),
            horizontalSpaceSmall,
            SizedBox(width: 150, child: typeFilter),
            horizontalSpaceSmall,
            SizedBox(width: 140, child: statusFilter),
          ],
        );
      },
    );
  }
}
