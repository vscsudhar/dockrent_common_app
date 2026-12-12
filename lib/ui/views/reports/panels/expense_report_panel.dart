import 'package:dockrent_app/ui/views/reports/reports_viewmodel.dart';
import 'package:dockrent_app/ui/views/reports/widgets/report_common_widgets.dart';
import 'package:dockrent_app/ui/widgets/state_views.dart';
import 'package:flutter/material.dart';

class ExpenseReportPanel extends StatelessWidget {
  final ReportsViewModel vm;

  const ExpenseReportPanel({super.key, required this.vm});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _subTabs(),
        const SizedBox(height: 12),
        ReportFilterBar(
          filter: vm.filter,
          config: _filterConfig(),
          onApply: vm.applyFilter,
          onClear: vm.clearFilter,
        ),
        const SizedBox(height: 16),
        if (vm.isLoading)
          const LoadingView(message: 'Loading expense report...')
        else if (vm.errorMessage != null)
          ErrorStateView(
            message: vm.errorMessage!,
            onRetry: vm.loadCurrentReport,
          )
        else
          _body(),
      ],
    );
  }

  Widget _subTabs() {
    const labels = ['Summary', 'Register', 'By Category'];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(
          labels.length,
          (i) => Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(labels[i]),
              selected: vm.subTabIndex == i,
              onSelected: (_) => vm.selectSubTab(i),
            ),
          ),
        ),
      ),
    );
  }

  ReportFilterConfig _filterConfig() {
    switch (vm.subTabIndex) {
      case 0:
        return ReportFilterConfig(
          showDateRange: true,
          categoryOptions: vm.categoryOptions,
          vendorOptions: vm.vendorOptions,
          paymentMethodOptions: vm.paymentMethodOptions,
        );
      case 1:
        return ReportFilterConfig(
          showDateRange: true,
          showSearch: true,
          searchHint: 'Expense #, category, ref...',
          categoryOptions: vm.categoryOptions,
          vendorOptions: vm.vendorOptions,
          paymentMethodOptions: vm.paymentMethodOptions,
        );
      case 2:
        return const ReportFilterConfig(showDateRange: true);
      default:
        return const ReportFilterConfig();
    }
  }

  Widget _body() {
    switch (vm.subTabIndex) {
      case 0:
        final s = vm.expenseSummary;
        return ReportMetricGrid(
          cards: [
            ReportMetricCard(
              label: 'Expense Count',
              value: '${s.expenseCount}',
            ),
            ReportMetricCard(
              label: 'Base Amount',
              value: formatInr(s.amount),
            ),
            ReportMetricCard(
              label: 'Tax Amount',
              value: formatInr(s.taxAmount),
            ),
            ReportMetricCard(
              label: 'Total Expenses',
              value: formatInr(s.totalAmount),
            ),
          ],
        );
      case 1:
        final page = vm.expenseRegister;
        if (page == null || page.records.isEmpty) {
          return const EmptyStateView(title: 'No expenses found');
        }
        return Column(
          children: [
            ReportResponsiveTable(
              columns: const [
                ReportTableColumn('Expense #'),
                ReportTableColumn('Date'),
                ReportTableColumn('Category'),
                ReportTableColumn('Vendor'),
                ReportTableColumn('Payment Method'),
                ReportTableColumn('Tax', numeric: true),
                ReportTableColumn('Total', numeric: true),
              ],
              rows: page.records
                  .map(
                    (r) => [
                      Text(r.expenseNumber),
                      Text(r.expenseDate),
                      Text(r.categoryName),
                      Text(r.vendorName ?? '-'),
                      Text(r.paymentMethodName ?? '-'),
                      Text(formatInr(r.taxAmount)),
                      Text(formatInr(r.totalAmount)),
                    ],
                  )
                  .toList(),
              mobileCardBuilder: (_, i) {
                final r = page.records[i];
                return ReportMobileRecordCard(
                  title: r.expenseNumber,
                  subtitle: '${r.categoryName} • ${r.expenseDate}',
                  fields: [
                    MapEntry('Vendor', r.vendorName ?? '-'),
                    MapEntry('Method', r.paymentMethodName ?? '-'),
                    MapEntry('Tax', formatInr(r.taxAmount)),
                    MapEntry('Total', formatInr(r.totalAmount)),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            ReportPaginationBar(meta: page.meta, onPageChanged: vm.changePage),
          ],
        );
      case 2:
        final b = vm.expenseBreakdown;
        if (b.byCategory.isEmpty && b.byPaymentMethod.isEmpty) {
          return const EmptyStateView(title: 'No expense breakdown found');
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (b.byCategory.isNotEmpty) ...[
              ReportResponsiveTable(
                columns: const [
                  ReportTableColumn('Category'),
                  ReportTableColumn('Count', numeric: true),
                  ReportTableColumn('Total', numeric: true),
                ],
                rows: b.byCategory
                    .map(
                      (c) => [
                        Text(c.categoryName),
                        Text('${c.expenseCount}'),
                        Text(formatInr(c.totalAmount)),
                      ],
                    )
                    .toList(),
                mobileCardBuilder: (_, i) {
                  final c = b.byCategory[i];
                  return ReportMobileRecordCard(
                    title: c.categoryName,
                    fields: [
                      MapEntry('Count', '${c.expenseCount}'),
                      MapEntry('Total', formatInr(c.totalAmount)),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
            ],
            if (b.byPaymentMethod.isNotEmpty)
              ReportResponsiveTable(
                columns: const [
                  ReportTableColumn('Payment Method'),
                  ReportTableColumn('Count', numeric: true),
                  ReportTableColumn('Total', numeric: true),
                ],
                rows: b.byPaymentMethod
                    .map(
                      (m) => [
                        Text(m.paymentMethodName),
                        Text('${m.expenseCount}'),
                        Text(formatInr(m.totalAmount)),
                      ],
                    )
                    .toList(),
                mobileCardBuilder: (_, i) {
                  final m = b.byPaymentMethod[i];
                  return ReportMobileRecordCard(
                    title: m.paymentMethodName,
                    fields: [
                      MapEntry('Count', '${m.expenseCount}'),
                      MapEntry('Total', formatInr(m.totalAmount)),
                    ],
                  );
                },
              ),
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }
}
