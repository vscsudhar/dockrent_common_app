import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/expense/expense_report_viewmodel.dart';
import 'package:dockrent_app/ui/views/expense/models/expense_category_model.dart';
import 'package:dockrent_app/ui/views/expense/models/expense_model.dart';
import 'package:dockrent_app/ui/views/masters/models/payment_method_model.dart';
import 'package:dockrent_app/ui/views/vendors/models/vendor_model.dart';
import 'package:dockrent_app/ui/widgets/responsive_data_view.dart';
import 'package:flutter/material.dart';

class ExpenseReportView extends StatefulWidget {
  final ExpenseReportViewModel reportViewModel;
  final List<ExpenseCategoryModel> categories;
  final List<PaymentMethodModel> paymentMethods;
  final List<VendorModel> vendors;

  const ExpenseReportView({
    super.key,
    required this.reportViewModel,
    required this.categories,
    required this.paymentMethods,
    required this.vendors,
  });

  @override
  State<ExpenseReportView> createState() => _ExpenseReportViewState();
}

class _ExpenseReportViewState extends State<ExpenseReportView> {
  final _dateFromController = TextEditingController();
  final _dateToController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _dateFromController.text = widget.reportViewModel.dateFrom ?? '';
    _dateToController.text = widget.reportViewModel.dateTo ?? '';
  }

  @override
  void dispose() {
    _dateFromController.dispose();
    _dateToController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.reportViewModel;
    final theme = Theme.of(context);
    final report = vm.report;

    return AnimatedBuilder(
      animation: vm,
      builder: (context, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final isMobile = AppBreakpoints.isMobile(constraints.maxWidth);
                final filterWidth = isMobile ? constraints.maxWidth : 175.0;
                final dateWidth = isMobile ? constraints.maxWidth : 155.0;

                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: dateWidth,
                      child: TextField(
                        controller: _dateFromController,
                        decoration: const InputDecoration(
                          labelText: 'From (YYYY-MM-DD)',
                          isDense: true,
                        ),
                        onSubmitted: (_) => vm.setDateRange(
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
                        onSubmitted: (_) => vm.setDateRange(
                          from: _dateFromController.text,
                          to: _dateToController.text,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: filterWidth,
                      child: DropdownButtonFormField<int?>(
                        initialValue: vm.categoryId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Category',
                          isDense: true,
                        ),
                        items: [
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text('All'),
                          ),
                          ...widget.categories.map(
                            (c) => DropdownMenuItem<int?>(
                              value: c.id,
                              child: Text(
                                c.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: vm.setCategoryId,
                      ),
                    ),
                    SizedBox(
                      width: filterWidth,
                      child: DropdownButtonFormField<int?>(
                        initialValue: vm.paymentMethodId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Payment Method',
                          isDense: true,
                        ),
                        items: [
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text('All'),
                          ),
                          ...widget.paymentMethods.map(
                            (p) => DropdownMenuItem<int?>(
                              value: p.id,
                              child: Text(
                                p.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: vm.setPaymentMethodId,
                      ),
                    ),
                    SizedBox(
                      width: filterWidth,
                      child: DropdownButtonFormField<int?>(
                        initialValue: vm.vendorId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Vendor',
                          isDense: true,
                        ),
                        items: [
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text('All'),
                          ),
                          ...widget.vendors.map(
                            (v) => DropdownMenuItem<int?>(
                              value: v.id,
                              child: Text(
                                v.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: vm.setVendorId,
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: vm.isLoading
                          ? null
                          : () => vm.setDateRange(
                                from: _dateFromController.text,
                                to: _dateToController.text,
                              ),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Apply / Refresh'),
                    ),
                    if (vm.hasActiveFilters)
                      OutlinedButton.icon(
                        onPressed: () {
                          _dateFromController.clear();
                          _dateToController.clear();
                          vm.clearFilters();
                        },
                        icon: const Icon(Icons.filter_alt_off_outlined),
                        label: const Text('Clear'),
                      ),
                  ],
                );
              },
            ),
            verticalSpaceMedium,
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Total Expense Amount',
                            style: theme.textTheme.labelMedium),
                        verticalSpaceTiny,
                        Text(
                          report.formattedTotalAmount,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Expense Count',
                            style: theme.textTheme.labelMedium),
                        verticalSpaceTiny,
                        Text(
                          '${report.expenseCount}',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (report.categoryBreakdown.isNotEmpty) ...[
              verticalSpaceMedium,
              Text('Category Breakdown', style: theme.textTheme.titleSmall),
              verticalSpaceTiny,
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: report.categoryBreakdown
                    .map(
                      (c) => Chip(
                        label: Text(
                          '${c.categoryName}: ${c.formattedTotalAmount} (${c.count})',
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
            if (report.paymentMethodBreakdown.isNotEmpty) ...[
              verticalSpaceMedium,
              Text('Payment Method Breakdown',
                  style: theme.textTheme.titleSmall),
              verticalSpaceTiny,
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: report.paymentMethodBreakdown
                    .map(
                      (p) => Chip(
                        label: Text(
                          '${p.paymentMethodName}: ${p.formattedTotalAmount} (${p.count})',
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
            verticalSpaceMedium,
            ResponsiveDataView<ExpenseModel>(
              items: report.records.items,
              isLoading: vm.isLoading,
              errorMessage: vm.errorMessage,
              onRetry: () => vm.loadReport(force: true),
              emptyTitle: 'No matching report records',
              emptyMessage:
                  'Try adjusting the report date or category filters.',
              currentPage: report.records.meta.currentPage,
              lastPage: report.records.meta.lastPage,
              total: report.records.meta.total,
              onPageChanged: (page) => vm.loadReport(page: page, force: true),
              columns: const [
                DataColumn(label: Text('Number')),
                DataColumn(label: Text('Date')),
                DataColumn(label: Text('Category')),
                DataColumn(label: Text('Vendor')),
                DataColumn(label: Text('Payment Method')),
                DataColumn(label: Text('Total')),
              ],
              rowBuilder: (e) => DataRow(
                cells: [
                  DataCell(Text(e.expenseNumber)),
                  DataCell(Text(e.expenseDate)),
                  DataCell(Text(e.category?.name ?? '—')),
                  DataCell(Text(e.vendor?.name ?? '—')),
                  DataCell(Text(e.paymentMethod?.name ?? '—')),
                  DataCell(Text(e.formattedTotalAmount)),
                ],
              ),
              mobileCardBuilder: (e) => Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              e.expenseNumber,
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                          Text(
                            e.formattedTotalAmount,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      verticalSpaceTiny,
                      Text('${e.expenseDate} • ${e.category?.name ?? '—'}'),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
