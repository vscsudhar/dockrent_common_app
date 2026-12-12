import 'package:dockrent_app/ui/views/customer/models/customer_model.dart';
import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/customer/customer_form_view.dart';
import 'package:dockrent_app/ui/views/customer/customers_viewmodel.dart';
import 'package:dockrent_app/ui/widgets/app_shell.dart';
import 'package:dockrent_app/ui/widgets/confirm_delete_dialog.dart';
import 'package:dockrent_app/ui/widgets/responsive_data_view.dart';
import 'package:dockrent_app/ui/widgets/responsive_page_header.dart';
import 'package:dockrent_app/ui/widgets/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';

class CustomersView extends StatefulWidget {
  const CustomersView({super.key});

  @override
  State<CustomersView> createState() => _CustomersViewState();
}

class _CustomersViewState extends State<CustomersView> {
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

    return ViewModelBuilder<CustomersViewModel>.reactive(
      viewModelBuilder: () => CustomersViewModel(),
      onViewModelReady: (vm) => vm.init(),
      builder: (context, viewModel, _) {
        Future<void> openForm({CustomerModel? customer}) async {
          final saved = await CustomerFormView.show(
            context,
            customer: customer,
            onSave: viewModel.saveCustomer,
          );
          if (saved && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  customer == null ? 'Customer created.' : 'Customer updated.',
                ),
              ),
            );
          }
        }

        Future<void> handleDelete(CustomerModel customer) async {
          final confirmed = await ConfirmDeleteDialog.show(
            context,
            title: 'Delete Customer',
            message:
                'Are you sure you want to delete "${customer.name} (${customer.customerCode})"?',
          );
          if (!confirmed) return;

          final error = await viewModel.deleteCustomer(customer);
          if (!context.mounted) return;

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error ?? 'Customer deleted.')),
          );
        }

        Future<void> handleToggleStatus(CustomerModel customer) async {
          final error = await viewModel.toggleStatus(customer);
          if (!context.mounted) return;

          if (error != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(error)),
            );
          }
        }

        return AppShell(
          activeKey: 'customer',
          title: 'Customers',
          onCompanyChanged: () async {
            _searchController.clear();
            await viewModel.onCompanyChanged();
          },
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Customers',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                verticalSpaceTiny,
                ResponsivePageHeader(
                  title: 'Customers',
                  subtitle: 'Manage individual and business customers',
                  actions: [
                    FilledButton.icon(
                      onPressed: viewModel.isMutating ? null : () => openForm(),
                      icon: const Icon(Icons.add),
                      label: const Text('Add Customer'),
                    ),
                  ],
                ),
                verticalSpaceMedium,
                _buildFilters(context, viewModel),
                verticalSpaceMedium,
                ResponsiveDataView<CustomerModel>(
                  items: viewModel.customers,
                  isLoading: viewModel.isLoading,
                  errorMessage: viewModel.errorMessage,
                  onRetry: () => viewModel.loadCustomers(force: true),
                  emptyTitle: viewModel.hasActiveFilters
                      ? 'No matching customers'
                      : 'No customers yet',
                  emptyMessage: viewModel.hasActiveFilters
                      ? 'Try adjusting your search, type, or status filter.'
                      : 'Create your first customer to get started.',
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
                          label: const Text('Add Customer'),
                        ),
                  currentPage: viewModel.currentPage,
                  lastPage: viewModel.lastPage,
                  total: viewModel.total,
                  onPageChanged: (page) =>
                      viewModel.loadCustomers(page: page, force: true),
                  columns: const [
                    DataColumn(label: Text('Code')),
                    DataColumn(label: Text('Name')),
                    DataColumn(label: Text('Type')),
                    DataColumn(label: Text('Phone')),
                    DataColumn(label: Text('Email')),
                    DataColumn(label: Text('GSTIN')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rowBuilder: (customer) => DataRow(
                    cells: [
                      DataCell(Text(customer.customerCode)),
                      DataCell(Text(customer.name)),
                      DataCell(
                        StatusBadge(
                          isActive: customer.customerType == 'business',
                          activeLabel: 'Business',
                          inactiveLabel: 'Individual',
                        ),
                      ),
                      DataCell(Text(customer.phone ?? '—')),
                      DataCell(Text(customer.email ?? '—')),
                      DataCell(Text(customer.gstin ?? '—')),
                      DataCell(StatusBadge(isActive: customer.isActive)),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: viewModel.isMutating
                                  ? null
                                  : () => openForm(customer: customer),
                              icon: const Icon(Icons.edit_outlined),
                              tooltip: 'Edit',
                            ),
                            IconButton(
                              onPressed: viewModel.isMutating
                                  ? null
                                  : () => handleToggleStatus(customer),
                              icon: Icon(
                                customer.isActive
                                    ? Icons.toggle_on
                                    : Icons.toggle_off_outlined,
                              ),
                              tooltip:
                                  customer.isActive ? 'Deactivate' : 'Activate',
                            ),
                            IconButton(
                              onPressed: viewModel.isMutating
                                  ? null
                                  : () => handleDelete(customer),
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
                  mobileCardBuilder: (customer) => Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  customer.name,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              StatusBadge(isActive: customer.isActive),
                            ],
                          ),
                          verticalSpaceTiny,
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                customer.customerCode,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              StatusBadge(
                                isActive: customer.customerType == 'business',
                                activeLabel: 'Business',
                                inactiveLabel: 'Individual',
                              ),
                            ],
                          ),
                          if (customer.phone != null &&
                              customer.phone!.isNotEmpty) ...[
                            verticalSpaceTiny,
                            Text(
                              'Phone: ${customer.phone}',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                          if (customer.email != null &&
                              customer.email!.isNotEmpty) ...[
                            verticalSpaceTiny,
                            Text(
                              'Email: ${customer.email}',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                          if (customer.gstin != null &&
                              customer.gstin!.isNotEmpty) ...[
                            verticalSpaceTiny,
                            Text(
                              'GSTIN: ${customer.gstin}',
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
                                    : () => openForm(customer: customer),
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                label: const Text('Edit'),
                              ),
                              TextButton.icon(
                                onPressed: viewModel.isMutating
                                    ? null
                                    : () => handleToggleStatus(customer),
                                icon: Icon(
                                  customer.isActive
                                      ? Icons.block
                                      : Icons.check_circle_outline,
                                  size: 18,
                                ),
                                label: Text(
                                  customer.isActive ? 'Deactivate' : 'Activate',
                                ),
                              ),
                              TextButton.icon(
                                onPressed: viewModel.isMutating
                                    ? null
                                    : () => handleDelete(customer),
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

  Widget _buildFilters(BuildContext context, CustomersViewModel viewModel) {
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
          initialValue: viewModel.customerTypeFilter,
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
          onChanged: (value) => viewModel.setCustomerTypeFilter(value),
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
