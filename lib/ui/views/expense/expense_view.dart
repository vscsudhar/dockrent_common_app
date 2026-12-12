import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/expense/expense_categories_view.dart';
import 'package:dockrent_app/ui/views/expense/expense_detail_view.dart';
import 'package:dockrent_app/ui/views/expense/expense_form_view.dart';
import 'package:dockrent_app/ui/views/expense/expense_report_view.dart';
import 'package:dockrent_app/ui/views/expense/expense_report_viewmodel.dart';
import 'package:dockrent_app/ui/views/expense/expense_viewmodel.dart';
import 'package:dockrent_app/ui/views/expense/models/expense_category_model.dart';
import 'package:dockrent_app/ui/views/expense/models/expense_model.dart';
import 'package:dockrent_app/ui/widgets/app_dialogs.dart';
import 'package:dockrent_app/ui/widgets/app_shell.dart';
import 'package:dockrent_app/ui/widgets/confirm_delete_dialog.dart';
import 'package:dockrent_app/ui/widgets/responsive_data_view.dart';
import 'package:dockrent_app/ui/widgets/responsive_page_header.dart';
import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';

class ExpenseView extends StatefulWidget {
  const ExpenseView({super.key});

  @override
  State<ExpenseView> createState() => _ExpenseViewState();
}

class _ExpenseViewState extends State<ExpenseView> {
  final _searchController = TextEditingController();
  final _dateFromController = TextEditingController();
  final _dateToController = TextEditingController();
  final _categorySearchController = TextEditingController();
  late final ExpenseReportViewModel _reportViewModel;

  @override
  void initState() {
    super.initState();
    _reportViewModel = ExpenseReportViewModel();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _dateFromController.dispose();
    _dateToController.dispose();
    _categorySearchController.dispose();
    _reportViewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ViewModelBuilder<ExpenseViewModel>.reactive(
      viewModelBuilder: () => ExpenseViewModel(),
      onViewModelReady: (vm) async {
        await Future.wait([
          vm.init(),
          _reportViewModel.loadReport(page: 1),
        ]);
      },
      builder: (context, viewModel, _) {
        Future<ExpenseCategoryModel?> showInlineCreateCategory(
          BuildContext dialogContext,
        ) async {
          final nameCtrl = TextEditingController();
          final descCtrl = TextEditingController();
          String? errorText;
          bool saving = false;

          final created = await showDialog<ExpenseCategoryModel>(
            context: dialogContext,
            builder: (ctx) => StatefulBuilder(
              builder: (ctx, setDialogState) => AppFormDialog(
                title: 'New Expense Category',
                subtitle: 'Add a category for organizing expenses',
                icon: Icons.category_outlined,
                maxWidth: 440,
                actions: [
                  OutlinedButton(
                    onPressed: saving ? null : () => Navigator.of(ctx).pop(),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: saving
                        ? null
                        : () async {
                            final name = nameCtrl.text.trim();
                            if (name.isEmpty) {
                              setDialogState(
                                  () => errorText = 'Category name is required.');
                              return;
                            }
                            setDialogState(() {
                              saving = true;
                              errorText = null;
                            });
                            try {
                              final savedCat = await viewModel.saveCategory(
                                name: name,
                                description: descCtrl.text.trim(),
                                isActive: true,
                              );
                              if (ctx.mounted) {
                                Navigator.of(ctx).pop(savedCat);
                              }
                            } catch (e) {
                              setDialogState(() {
                                saving = false;
                                errorText = e.toString();
                              });
                            }
                          },
                    child: saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Create'),
                  ),
                ],
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      autofocus: true,
                      enabled: !saving,
                      decoration: InputDecoration(
                        labelText: 'Category Name *',
                        errorText: errorText,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descCtrl,
                      enabled: !saving,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
          nameCtrl.dispose();
          descCtrl.dispose();
          return created;
        }

        Future<void> openExpenseForm({ExpenseModel? expense}) async {
          if (viewModel.activeCategories.isEmpty) {
            await viewModel.loadReferenceOptions();
            if (!context.mounted) return;
          }

          final saved = await ExpenseFormView.show(
            context,
            expense: expense,
            categories: viewModel.activeCategories,
            paymentMethods: viewModel.paymentMethods,
            financialAccounts: viewModel.financialAccounts,
            vendors: viewModel.vendors,
            onSave: viewModel.saveExpense,
            onCreateCategory: showInlineCreateCategory,
          );
          if (saved && context.mounted) {
            await _reportViewModel.loadReport(force: true);
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  expense == null ? 'Expense created.' : 'Expense updated.',
                ),
              ),
            );
          }
        }

        Future<void> openDetail(ExpenseModel expense) async {
          await ExpenseDetailView.show(
            context,
            expenseId: expense.id,
            onLoad: viewModel.fetchExpenseDetail,
            onDownloadAttachment: viewModel.downloadAttachment,
            onEdit: (e) => openExpenseForm(expense: e),
            onDelete: (e) async {
              final err = await viewModel.deleteExpense(e);
              if (err == null) {
                await _reportViewModel.loadReport(force: true);
              }
              return err;
            },
          );
        }

        Future<void> handleDelete(ExpenseModel expense) async {
          final confirmed = await ConfirmDeleteDialog.show(
            context,
            title: 'Delete Expense',
            message:
                'Are you sure you want to delete "${expense.expenseNumber}"?',
          );
          if (!confirmed) return;

          final err = await viewModel.deleteExpense(expense);
          if (!context.mounted) return;
          if (err == null) {
            await _reportViewModel.loadReport(force: true);
          }
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(err ?? 'Expense deleted.')),
          );
        }

        return AppShell(
          activeKey: 'expense',
          title: 'Expenses',
          onCompanyChanged: () async {
            _searchController.clear();
            _dateFromController.clear();
            _dateToController.clear();
            _categorySearchController.clear();
            await Future.wait([
              viewModel.onCompanyChanged(),
              _reportViewModel.onCompanyChanged(),
            ]);
          },
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Expense',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                verticalSpaceTiny,
                ResponsivePageHeader(
                  title: 'Expenses',
                  subtitle:
                      'Record business expenses, bill attachments, categories, and reports',
                  actions: [
                    OutlinedButton.icon(
                      onPressed: viewModel.isLoadingExpenses
                          ? null
                          : () {
                              viewModel.loadSummary();
                              viewModel.loadExpenses(force: true);
                              _reportViewModel.loadReport(force: true);
                            },
                      icon: const Icon(Icons.refresh),
                      label: const Text('Refresh'),
                    ),
                    FilledButton.icon(
                      onPressed:
                          viewModel.isMutating ? null : () => openExpenseForm(),
                      icon: const Icon(Icons.add),
                      label: const Text('Add Expense'),
                    ),
                  ],
                ),
                verticalSpaceMedium,
                _buildSummarySection(context, viewModel),
                verticalSpaceMedium,
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment<int>(
                      value: 0,
                      label: Text('Expenses'),
                      icon: Icon(Icons.receipt_long_outlined),
                    ),
                    ButtonSegment<int>(
                      value: 1,
                      label: Text('Categories'),
                      icon: Icon(Icons.category_outlined),
                    ),
                    ButtonSegment<int>(
                      value: 2,
                      label: Text('Report'),
                      icon: Icon(Icons.bar_chart_outlined),
                    ),
                  ],
                  selected: {viewModel.activeTabIndex},
                  onSelectionChanged: (selection) {
                    if (selection.isNotEmpty) {
                      viewModel.setActiveTab(selection.first);
                    }
                  },
                ),
                verticalSpaceMedium,
                if (viewModel.activeTabIndex == 0) ...[
                  _buildExpenseFilters(context, viewModel),
                  verticalSpaceMedium,
                  ResponsiveDataView<ExpenseModel>(
                    items: viewModel.expenses,
                    isLoading: viewModel.isLoadingExpenses,
                    errorMessage: viewModel.expensesError,
                    onRetry: () => viewModel.loadExpenses(force: true),
                    emptyTitle: viewModel.hasActiveFilters
                        ? 'No matching expenses'
                        : 'No expenses yet',
                    emptyMessage: viewModel.hasActiveFilters
                        ? 'Try adjusting your search or filter selections.'
                        : 'Record your first expense to track spending.',
                    emptyAction: viewModel.hasActiveFilters
                        ? OutlinedButton(
                            onPressed: () {
                              _searchController.clear();
                              _dateFromController.clear();
                              _dateToController.clear();
                              viewModel.clearFilters();
                            },
                            child: const Text('Clear Filters'),
                          )
                        : FilledButton.icon(
                            onPressed: () => openExpenseForm(),
                            icon: const Icon(Icons.add),
                            label: const Text('Add Expense'),
                          ),
                    currentPage: viewModel.currentPage,
                    lastPage: viewModel.lastPage,
                    total: viewModel.total,
                    onPageChanged: (page) =>
                        viewModel.loadExpenses(page: page, force: true),
                    columns: const [
                      DataColumn(label: Text('Number')),
                      DataColumn(label: Text('Date')),
                      DataColumn(label: Text('Category')),
                      DataColumn(label: Text('Vendor')),
                      DataColumn(label: Text('Payment Method')),
                      DataColumn(label: Text('Amount')),
                      DataColumn(label: Text('Tax')),
                      DataColumn(label: Text('Total')),
                      DataColumn(label: Text('Bill')),
                      DataColumn(label: Text('Actions')),
                    ],
                    rowBuilder: (expense) => DataRow(
                      cells: [
                        DataCell(Text(expense.expenseNumber)),
                        DataCell(Text(expense.expenseDate)),
                        DataCell(Text(expense.category?.name ?? '—')),
                        DataCell(Text(expense.vendor?.name ?? '—')),
                        DataCell(Text(expense.paymentMethod?.name ?? '—')),
                        DataCell(Text(expense.formattedAmount)),
                        DataCell(Text(expense.formattedTaxAmount)),
                        DataCell(Text(expense.formattedTotalAmount)),
                        DataCell(
                          expense.hasAttachment
                              ? const Icon(Icons.attach_file, size: 18)
                              : const Text('—'),
                        ),
                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'View Details',
                                onPressed: () => openDetail(expense),
                                icon: const Icon(Icons.visibility_outlined),
                              ),
                              IconButton(
                                tooltip: 'Edit',
                                onPressed: viewModel.isMutating
                                    ? null
                                    : () => openExpenseForm(expense: expense),
                                icon: const Icon(Icons.edit_outlined),
                              ),
                              IconButton(
                                tooltip: 'Delete',
                                onPressed: viewModel.isMutating
                                    ? null
                                    : () => handleDelete(expense),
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
                    mobileCardBuilder: (expense) => Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => openDetail(expense),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      expense.expenseNumber,
                                      style: theme.textTheme.titleMedium,
                                    ),
                                  ),
                                  if (expense.hasAttachment)
                                    const Padding(
                                      padding: EdgeInsets.only(right: 6),
                                      child: Icon(Icons.attach_file, size: 16),
                                    ),
                                  Text(
                                    expense.formattedTotalAmount,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              verticalSpaceTiny,
                              Text(
                                '${expense.expenseDate} • ${expense.category?.name ?? '—'}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              verticalSpaceSmall,
                              Wrap(
                                spacing: 12,
                                runSpacing: 4,
                                children: [
                                  if (expense.vendor != null)
                                    Text('Vendor: ${expense.vendor!.name}'),
                                  if (expense.paymentMethod != null)
                                    Text(
                                      'Method: ${expense.paymentMethod!.name}',
                                    ),
                                  Text('Amt: ${expense.formattedAmount}'),
                                  Text('Tax: ${expense.formattedTaxAmount}'),
                                ],
                              ),
                              verticalSpaceSmall,
                              Wrap(
                                spacing: 6,
                                children: [
                                  TextButton.icon(
                                    onPressed: () => openDetail(expense),
                                    icon: const Icon(
                                      Icons.visibility_outlined,
                                      size: 18,
                                    ),
                                    label: const Text('Details'),
                                  ),
                                  TextButton.icon(
                                    onPressed: viewModel.isMutating
                                        ? null
                                        : () =>
                                            openExpenseForm(expense: expense),
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 18,
                                    ),
                                    label: const Text('Edit'),
                                  ),
                                  TextButton.icon(
                                    onPressed: viewModel.isMutating
                                        ? null
                                        : () => handleDelete(expense),
                                    icon: Icon(
                                      Icons.delete_outline,
                                      size: 18,
                                      color: colorScheme.error,
                                    ),
                                    label: Text(
                                      'Delete',
                                      style:
                                          TextStyle(color: colorScheme.error),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ] else if (viewModel.activeTabIndex == 1)
                  ExpenseCategoriesView(
                    viewModel: viewModel,
                    searchController: _categorySearchController,
                  )
                else
                  ExpenseReportView(
                    reportViewModel: _reportViewModel,
                    categories: viewModel.activeCategories,
                    paymentMethods: viewModel.paymentMethods,
                    vendors: viewModel.vendors,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSummarySection(
    BuildContext context,
    ExpenseViewModel viewModel,
  ) {
    final summary = viewModel.summary;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (viewModel.summaryError != null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  viewModel.summaryError!,
                  style: TextStyle(color: colorScheme.error),
                ),
              ),
              OutlinedButton(
                onPressed: viewModel.loadSummary,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final cards = [
      _ExpenseSummaryCard(
        label: 'Selected Period',
        value: summary.formattedSelectedPeriodTotal,
        icon: Icons.date_range_outlined,
      ),
      _ExpenseSummaryCard(
        label: 'Current Month',
        value: summary.formattedCurrentMonthTotal,
        icon: Icons.calendar_today_outlined,
      ),
      _ExpenseSummaryCard(
        label: 'Previous Month',
        value: summary.formattedPreviousMonthTotal,
        icon: Icons.history_outlined,
      ),
      _ExpenseSummaryCard(
        label: 'Expense Count',
        value: '${summary.expenseCount}',
        icon: Icons.receipt_outlined,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final columns = AppBreakpoints.isMobile(width)
                ? 2
                : AppBreakpoints.isTablet(width)
                    ? 2
                    : 4;
            const spacing = 12.0;
            final cardWidth = (width - (spacing * (columns - 1))) / columns;

            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: cards
                  .map((c) => SizedBox(width: cardWidth, child: c))
                  .toList(),
            );
          },
        ),
        if (summary.categoryTotals.isNotEmpty ||
            summary.paymentMethodTotals.isNotEmpty) ...[
          verticalSpaceSmall,
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ...summary.categoryTotals.take(4).map(
                    (c) => Chip(
                      label:
                          Text('${c.categoryName}: ${c.formattedTotalAmount}'),
                    ),
                  ),
              ...summary.paymentMethodTotals.take(3).map(
                    (p) => Chip(
                      label: Text(
                        '${p.paymentMethodName}: ${p.formattedTotalAmount}',
                      ),
                    ),
                  ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildExpenseFilters(
    BuildContext context,
    ExpenseViewModel viewModel,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = AppBreakpoints.isMobile(constraints.maxWidth);
        final searchWidth = isMobile ? constraints.maxWidth : 230.0;
        final filterWidth = isMobile ? constraints.maxWidth : 170.0;
        final dateWidth = isMobile ? constraints.maxWidth : 150.0;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: searchWidth,
              child: TextField(
                controller: _searchController,
                onChanged: viewModel.onSearchChanged,
                decoration: InputDecoration(
                  hintText: 'Search expense # or ref #...',
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                  suffixIcon: viewModel.searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            viewModel.onSearchChanged('');
                          },
                        )
                      : null,
                ),
              ),
            ),
            SizedBox(
              width: filterWidth,
              child: DropdownButtonFormField<int?>(
                initialValue: viewModel.categoryIdFilter,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem<int?>(value: null, child: Text('All')),
                  ...viewModel.activeCategories.map(
                    (c) => DropdownMenuItem<int?>(
                      value: c.id,
                      child: Text(c.name, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
                onChanged: viewModel.setCategoryIdFilter,
              ),
            ),
            SizedBox(
              width: filterWidth,
              child: DropdownButtonFormField<int?>(
                initialValue: viewModel.paymentMethodIdFilter,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Payment Method',
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem<int?>(value: null, child: Text('All')),
                  ...viewModel.paymentMethods.map(
                    (p) => DropdownMenuItem<int?>(
                      value: p.id,
                      child: Text(p.name, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
                onChanged: viewModel.setPaymentMethodIdFilter,
              ),
            ),
            SizedBox(
              width: filterWidth,
              child: DropdownButtonFormField<int?>(
                initialValue: viewModel.vendorIdFilter,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Vendor',
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem<int?>(value: null, child: Text('All')),
                  ...viewModel.vendors.map(
                    (v) => DropdownMenuItem<int?>(
                      value: v.id,
                      child: Text(v.name, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
                onChanged: viewModel.setVendorIdFilter,
              ),
            ),
            SizedBox(
              width: dateWidth,
              child: TextField(
                controller: _dateFromController,
                decoration: const InputDecoration(
                  labelText: 'From (YYYY-MM-DD)',
                  isDense: true,
                ),
                onSubmitted: (_) => viewModel.setDateRangeFilter(
                  from: _dateFromController.text,
                  to: _dateToController.text,
                ),
              ),
            ),
            SizedBox(
              width: dateWidth,
              child: TextField(
                controller: _dateToController,
                decoration: const InputDecoration(
                  labelText: 'To (YYYY-MM-DD)',
                  isDense: true,
                ),
                onSubmitted: (_) => viewModel.setDateRangeFilter(
                  from: _dateFromController.text,
                  to: _dateToController.text,
                ),
              ),
            ),
            if (viewModel.hasActiveFilters)
              OutlinedButton.icon(
                onPressed: () {
                  _searchController.clear();
                  _dateFromController.clear();
                  _dateToController.clear();
                  viewModel.clearFilters();
                },
                icon: const Icon(Icons.filter_alt_off_outlined),
                label: const Text('Clear'),
              ),
          ],
        );
      },
    );
  }
}

class _ExpenseSummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _ExpenseSummaryCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: colorScheme.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            verticalSpaceSmall,
            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
