import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/views/reports/panels/cash_bank_report_panel.dart';
import 'package:dockrent_app/ui/views/reports/panels/documents_returns_report_panel.dart';
import 'package:dockrent_app/ui/views/reports/panels/expense_report_panel.dart';
import 'package:dockrent_app/ui/views/reports/panels/inventory_report_panel.dart';
import 'package:dockrent_app/ui/views/reports/panels/payments_report_panel.dart';
import 'package:dockrent_app/ui/views/reports/panels/purchase_report_panel.dart';
import 'package:dockrent_app/ui/views/reports/panels/sales_report_panel.dart';
import 'package:dockrent_app/ui/views/reports/reports_viewmodel.dart';
import 'package:dockrent_app/ui/views/reports/widgets/report_common_widgets.dart';
import 'package:dockrent_app/ui/widgets/app_shell.dart';
import 'package:dockrent_app/ui/widgets/responsive_page_header.dart';
import 'package:dockrent_app/ui/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';

class ReportsView extends StackedView<ReportsViewModel> {
  final ReportsViewModel? viewModel;

  const ReportsView({super.key, this.viewModel});

  @override
  ReportsViewModel viewModelBuilder(BuildContext context) =>
      viewModel ?? ReportsViewModel();

  @override
  void onViewModelReady(ReportsViewModel viewModel) {
    viewModel.init();
  }

  @override
  Widget builder(
    BuildContext context,
    ReportsViewModel viewModel,
    Widget? child,
  ) {
    return AppShell(
      activeKey: 'reports',
      title: 'Reports',
      onCompanyChanged: viewModel.onCompanyChanged,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isDesktop = AppBreakpoints.isDesktop(constraints.maxWidth);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: ResponsivePageHeader(
                  title: 'Reports',
                  subtitle:
                      'Authoritative financial, inventory, and operational reports',
                  actions: [
                    ReportExportMenuButton(
                      onRequestExportUrls: viewModel.getExportUrls,
                    ),
                    IconButton(
                      tooltip: 'Refresh',
                      onPressed: viewModel.loadCurrentReport,
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (!isDesktop) ...[
                _mobileCategoryStrip(viewModel),
                const SizedBox(height: 8),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    child: _activePanel(context, viewModel),
                  ),
                ),
              ] else
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _desktopCategoryNav(context, viewModel),
                      const VerticalDivider(width: 1),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                          child: _activePanel(context, viewModel),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _mobileCategoryStrip(ReportsViewModel vm) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: ReportsCategory.values.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final cat = ReportsCategory.values[i];
          return ChoiceChip(
            avatar: Icon(cat.icon, size: 16),
            label: Text(cat.label),
            selected: vm.category == cat,
            onSelected: (_) => vm.selectCategory(cat),
          );
        },
      ),
    );
  }

  Widget _desktopCategoryNav(BuildContext context, ReportsViewModel vm) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      width: 220,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        children: ReportsCategory.values.map((cat) {
          final selected = vm.category == cat;
          return Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: ListTile(
              dense: true,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              selected: selected,
              selectedTileColor: cs.primaryContainer.withValues(alpha: 0.5),
              leading: Icon(cat.icon, size: 18),
              title: Text(
                cat.label,
                style: TextStyle(
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              onTap: () => vm.selectCategory(cat),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _activePanel(BuildContext context, ReportsViewModel vm) {
    switch (vm.category) {
      case ReportsCategory.overview:
        return _overviewDashboard(context, vm);
      case ReportsCategory.sales:
        return SalesReportPanel(vm: vm);
      case ReportsCategory.purchases:
        return PurchaseReportPanel(vm: vm);
      case ReportsCategory.inventory:
        return InventoryReportPanel(vm: vm);
      case ReportsCategory.payments:
        return PaymentsReportPanel(vm: vm);
      case ReportsCategory.cashBank:
        return CashBankReportPanel(vm: vm);
      case ReportsCategory.expenses:
        return ExpenseReportPanel(vm: vm);
      case ReportsCategory.documents:
        return DocumentsReportPanel(vm: vm);
      case ReportsCategory.returns:
        return ReturnsReportPanel(vm: vm);
    }
  }

  Widget _overviewDashboard(BuildContext context, ReportsViewModel vm) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ReportFilterBar(
          filter: vm.filter,
          config: const ReportFilterConfig(showDateRange: true),
          onApply: vm.applyFilter,
          onClear: vm.clearFilter,
        ),
        const SizedBox(height: 16),
        if (vm.isLoading)
          const LoadingView(message: 'Loading reports overview...')
        else if (vm.errorMessage != null)
          ErrorStateView(
            message: vm.errorMessage!,
            onRetry: vm.loadCurrentReport,
          )
        else ...[
          ReportMetricGrid(
            cards: [
              ReportMetricCard(
                label: 'Net Sales',
                value: formatInr(vm.overview.sales.netSales),
                subtitle:
                    'Gross: ${formatInr(vm.overview.sales.grossSales)} • ${vm.overview.sales.invoiceCount} invoices',
                icon: Icons.trending_up_outlined,
              ),
              ReportMetricCard(
                label: 'Net Purchases',
                value: formatInr(vm.overview.purchases.netPurchases),
                subtitle:
                    'Gross: ${formatInr(vm.overview.purchases.grossPurchases)} • ${vm.overview.purchases.purchaseCount} purchases',
                icon: Icons.shopping_bag_outlined,
              ),
              ReportMetricCard(
                label: 'Inventory Valuation',
                value: formatInr(vm.overview.inventory.inventoryValuation),
                subtitle:
                    '${vm.overview.inventory.totalTrackedProducts} tracked • ${vm.overview.inventory.lowStockCount} low stock',
                icon: Icons.inventory_2_outlined,
              ),
              ReportMetricCard(
                label: 'Cash & Bank Balance',
                value: formatInr(vm.overview.totalCashBankBalance),
                subtitle:
                    'Cash: ${formatInr(vm.overview.cashBalance)} • Bank: ${formatInr(vm.overview.bankBalance)}',
                icon: Icons.account_balance_outlined,
              ),
              ReportMetricCard(
                label: 'Expenses',
                value: formatInr(vm.overview.expenseTotal),
                subtitle: '${vm.overview.expenseCount} expenses',
                icon: Icons.receipt_long_outlined,
              ),
              ReportMetricCard(
                label: 'Returns',
                value: 'S: ${formatInr(vm.overview.returns.salesReturnTotal)}',
                subtitle:
                    'P: ${formatInr(vm.overview.returns.purchaseReturnTotal)}',
                icon: Icons.assignment_return_outlined,
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'Report Categories',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 10),
          _categoryGrid(context, vm),
        ],
      ],
    );
  }

  Widget _categoryGrid(BuildContext context, ReportsViewModel vm) {
    final cats = ReportsCategory.values
        .where((c) => c != ReportsCategory.overview)
        .toList();
    final cs = Theme.of(context).colorScheme;

    const descriptions = <ReportsCategory, String>{
      ReportsCategory.sales:
          'Sales summary, register, customer/product sales, returns, GST, collections',
      ReportsCategory.purchases:
          'Purchase summary, register, vendor/product purchases, returns, tax',
      ReportsCategory.inventory:
          'Stock levels, current purchase-price valuation, movements, low/out-of-stock, adjustments',
      ReportsCategory.payments:
          'Customer & vendor current outstanding, collections, allocations, advances',
      ReportsCategory.cashBank:
          'Cash/bank balance summary, cash book, bank book, account-wise ledger',
      ReportsCategory.expenses:
          'Expense summary, register, category and payment mode breakdown',
      ReportsCategory.documents:
          'Delivery challan register and quotation status summary',
      ReportsCategory.returns:
          'Sales returns, purchase returns, and pending financial settlement',
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final cols = w >= 900
            ? 4
            : w >= 560
                ? 2
                : 1;
        const spacing = 12.0;
        final itemWidth = (w - (spacing * (cols - 1))) / cols;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cats.map((cat) {
            return SizedBox(
              width: itemWidth,
              child: Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: cs.outlineVariant),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => vm.selectCategory(cat),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Icon(cat.icon, color: cs.primary),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                cat.label,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                            Icon(
                              Icons.arrow_forward_ios,
                              size: 14,
                              color: cs.onSurfaceVariant,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          descriptions[cat] ?? '',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: cs.onSurfaceVariant,
                                  ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}
