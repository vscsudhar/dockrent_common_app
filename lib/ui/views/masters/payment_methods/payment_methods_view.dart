import 'package:dockrent_app/ui/views/masters/models/payment_method_model.dart';
import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/masters/payment_methods/payment_method_form_view.dart';
import 'package:dockrent_app/ui/views/masters/payment_methods/payment_methods_viewmodel.dart';
import 'package:dockrent_app/ui/widgets/app_shell.dart';
import 'package:dockrent_app/ui/widgets/confirm_delete_dialog.dart';
import 'package:dockrent_app/ui/widgets/responsive_data_view.dart';
import 'package:dockrent_app/ui/widgets/responsive_page_header.dart';
import 'package:dockrent_app/ui/widgets/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';

class PaymentMethodsView extends StatefulWidget {
  const PaymentMethodsView({super.key});

  @override
  State<PaymentMethodsView> createState() => _PaymentMethodsViewState();
}

class _PaymentMethodsViewState extends State<PaymentMethodsView> {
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

    return ViewModelBuilder<PaymentMethodsViewModel>.reactive(
      viewModelBuilder: () => PaymentMethodsViewModel(),
      onViewModelReady: (vm) => vm.init(),
      builder: (context, viewModel, _) {
        Future<void> openForm({PaymentMethodModel? paymentMethod}) async {
          final saved = await PaymentMethodFormView.show(
            context,
            paymentMethod: paymentMethod,
            financialAccounts: viewModel.financialAccounts,
            onSave: viewModel.savePaymentMethod,
          );
          if (saved && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  paymentMethod == null
                      ? 'Payment method created.'
                      : 'Payment method updated.',
                ),
              ),
            );
          }
        }

        Future<void> handleDelete(PaymentMethodModel method) async {
          final confirmed = await ConfirmDeleteDialog.show(
            context,
            title: 'Delete Payment Method',
            message: 'Are you sure you want to delete "${method.name}"?',
          );
          if (!confirmed) return;

          final error = await viewModel.deletePaymentMethod(method);
          if (!context.mounted) return;

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error ?? 'Payment method deleted.')),
          );
        }

        Future<void> handleToggleStatus(PaymentMethodModel method) async {
          final error = await viewModel.toggleStatus(method);
          if (!context.mounted) return;

          if (error != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(error)),
            );
          }
        }

        return AppShell(
          activeKey: 'masters.payment_methods',
          title: 'Payment Methods',
          onCompanyChanged: () async {
            _searchController.clear();
            await viewModel.onCompanyChanged();
          },
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Masters / Payment Methods',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                verticalSpaceTiny,
                ResponsivePageHeader(
                  title: 'Payment Methods',
                  subtitle:
                      'Configure accepted tender types for POS and payments',
                  actions: [
                    FilledButton.icon(
                      onPressed: viewModel.isMutating ? null : () => openForm(),
                      icon: const Icon(Icons.add),
                      label: const Text('Add Payment Method'),
                    ),
                  ],
                ),
                verticalSpaceMedium,
                _buildFilters(context, viewModel),
                verticalSpaceMedium,
                ResponsiveDataView<PaymentMethodModel>(
                  items: viewModel.paymentMethods,
                  isLoading: viewModel.isLoading,
                  errorMessage: viewModel.errorMessage,
                  onRetry: () => viewModel.loadPaymentMethods(),
                  emptyTitle: viewModel.hasActiveFilters
                      ? 'No matching payment methods'
                      : 'No payment methods yet',
                  emptyMessage: viewModel.hasActiveFilters
                      ? 'Try adjusting your search or status filter.'
                      : 'Create your first payment method (e.g., Cash, UPI).',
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
                          label: const Text('Add Payment Method'),
                        ),
                  currentPage: viewModel.currentPage,
                  lastPage: viewModel.lastPage,
                  total: viewModel.total,
                  onPageChanged: (page) =>
                      viewModel.loadPaymentMethods(page: page),
                  columns: const [
                    DataColumn(label: Text('Name')),
                    DataColumn(label: Text('Code')),
                    DataColumn(label: Text('Type')),
                    DataColumn(label: Text('Reference')),
                    DataColumn(label: Text('Order')),
                    DataColumn(label: Text('Default')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rowBuilder: (method) => DataRow(
                    cells: [
                      DataCell(Text(method.name)),
                      DataCell(Text(method.code)),
                      DataCell(Text(method.typeLabel)),
                      DataCell(
                        StatusBadge(
                          isActive: method.requiresReference,
                          activeLabel: 'Required',
                          inactiveLabel: 'Optional',
                        ),
                      ),
                      DataCell(Text(method.sortOrder.toString())),
                      DataCell(
                        method.isDefault
                            ? const StatusBadge(
                                isActive: true,
                                activeLabel: 'Default',
                              )
                            : const Text('—'),
                      ),
                      DataCell(StatusBadge(isActive: method.isActive)),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: viewModel.isMutating
                                  ? null
                                  : () => openForm(paymentMethod: method),
                              icon: const Icon(Icons.edit_outlined),
                              tooltip: 'Edit',
                            ),
                            IconButton(
                              onPressed: viewModel.isMutating
                                  ? null
                                  : () => handleToggleStatus(method),
                              icon: Icon(
                                method.isActive
                                    ? Icons.toggle_on
                                    : Icons.toggle_off_outlined,
                              ),
                              tooltip:
                                  method.isActive ? 'Deactivate' : 'Activate',
                            ),
                            IconButton(
                              onPressed: viewModel.isMutating
                                  ? null
                                  : () => handleDelete(method),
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
                  mobileCardBuilder: (method) => Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  method.name,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              StatusBadge(isActive: method.isActive),
                            ],
                          ),
                          verticalSpaceTiny,
                          Text(
                            'Code: ${method.code} • ${method.typeLabel} • Order: ${method.sortOrder}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          verticalSpaceTiny,
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              StatusBadge(
                                isActive: method.requiresReference,
                                activeLabel: 'Ref Required',
                                inactiveLabel: 'No Ref',
                              ),
                              if (method.isDefault)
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
                                    : () => openForm(paymentMethod: method),
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                label: const Text('Edit'),
                              ),
                              TextButton.icon(
                                onPressed: viewModel.isMutating
                                    ? null
                                    : () => handleToggleStatus(method),
                                icon: Icon(
                                  method.isActive
                                      ? Icons.block
                                      : Icons.check_circle_outline,
                                  size: 18,
                                ),
                                label: Text(
                                  method.isActive ? 'Deactivate' : 'Activate',
                                ),
                              ),
                              TextButton.icon(
                                onPressed: viewModel.isMutating
                                    ? null
                                    : () => handleDelete(method),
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

  Widget _buildFilters(
    BuildContext context,
    PaymentMethodsViewModel viewModel,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = AppBreakpoints.isMobile(constraints.maxWidth);

        final searchField = TextField(
          controller: _searchController,
          onChanged: viewModel.onSearchChanged,
          decoration: InputDecoration(
            hintText: 'Search payment methods...',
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
