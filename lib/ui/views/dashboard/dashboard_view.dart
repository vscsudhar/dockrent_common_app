import 'package:dockrent_app/ui/common/app_colors.dart';
import 'package:dockrent_app/ui/common/app_spacing.dart';
import 'package:dockrent_app/ui/views/dashboard/dashboard_viewmodel.dart';
import 'package:dockrent_app/ui/views/dashboard/models/dashboard_models.dart';
import 'package:dockrent_app/ui/views/dashboard/widgets/dashboard_charts.dart';
import 'package:dockrent_app/ui/widgets/app_card.dart';
import 'package:dockrent_app/ui/widgets/app_shell.dart';
import 'package:dockrent_app/ui/widgets/responsive_page_header.dart';
import 'package:dockrent_app/ui/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';

class DashboardView extends StackedView<DashboardViewModel> {
  final DashboardViewModel? viewModel;

  const DashboardView({super.key, this.viewModel});

  @override
  DashboardViewModel viewModelBuilder(BuildContext context) =>
      viewModel ?? DashboardViewModel();

  @override
  void onViewModelReady(DashboardViewModel viewModel) {
    viewModel.init();
  }

  Future<void> _pickCustomRange(
    BuildContext context,
    DashboardViewModel vm,
  ) async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: DateTimeRange(
        start: now.subtract(const Duration(days: 7)),
        end: now,
      ),
    );
    if (picked == null) return;
    String fmt(DateTime d) =>
        '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    await vm.setCustomDateRange(fmt(picked.start), fmt(picked.end));
  }

  @override
  Widget builder(
    BuildContext context,
    DashboardViewModel viewModel,
    Widget? child,
  ) {
    return AppShell(
      activeKey: 'dashboard',
      title: 'Dashboard',
      onCompanyChanged: viewModel.onCompanyChanged,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ResponsivePageHeader(
              title: 'Dashboard',
              subtitle:
                  'Welcome, ${viewModel.userName} • ${viewModel.activeCompanyName}',
              actions: [
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: viewModel.loadAll,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            if (viewModel.activeCompany != null &&
                (viewModel.activeCompany!.planName != null ||
                    viewModel.activeCompany!.planExpiresAt != null)) ...[
              const SizedBox(height: 12),
              _buildPlanExpiryBanner(context, viewModel),
            ],
            const SizedBox(height: 14),
            _quickActionsBar(context, viewModel),
            const SizedBox(height: 14),
            _dateFilterStrip(context, viewModel),
            const SizedBox(height: 16),
            _overviewSection(context, viewModel),
            const SizedBox(height: 20),
            _chartsSection(context, viewModel),
            const SizedBox(height: 20),
            _insightsSection(context, viewModel),
            const SizedBox(height: 20),
            _recentActivitySection(context, viewModel),
            const SizedBox(height: 20),
            _pendingActionsSection(context, viewModel),
          ],
        ),
      ),
    );
  }

  Widget _buildPlanExpiryBanner(BuildContext context, DashboardViewModel vm) {
    final company = vm.activeCompany!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final exp = company.planExpiresAt?.toLocal();
    final dateStr = exp != null
        ? '${exp.day.toString().padLeft(2, '0')}/${exp.month.toString().padLeft(2, '0')}/${exp.year}'
        : null;
    final isExpired = company.isPlanExpired;
    final isExpiringSoon =
        !isExpired && company.daysRemaining != null && company.daysRemaining! <= 7;

    final Color accent = isExpired
        ? colorScheme.error
        : isExpiringSoon
            ? Colors.orange
            : colorScheme.primary;

    final String statusText;
    if (dateStr == null) {
      statusText = 'Active Plan';
    } else if (isExpired) {
      statusText = 'Expired on $dateStr';
    } else if (company.daysRemaining != null) {
      statusText = 'Expires on $dateStr (${company.daysRemaining} days left)';
    } else {
      statusText = 'Expires on $dateStr';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(
            isExpired
                ? Icons.error_outline
                : isExpiringSoon
                    ? Icons.warning_amber_rounded
                    : Icons.workspace_premium_outlined,
            color: accent,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  company.planName ?? 'Subscription Plan',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
                Text(
                  '•  $statusText',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickActionsBar(BuildContext context, DashboardViewModel vm) {
    final actions = [
      (
        label: 'Billing / POS',
        icon: Icons.point_of_sale_rounded,
        key: 'billing_pos',
      ),
      (
        label: 'Purchases',
        icon: Icons.shopping_bag_outlined,
        key: 'purchase',
      ),
      (
        label: 'Payments',
        icon: Icons.account_balance_wallet_outlined,
        key: 'payment_management',
      ),
      (
        label: 'Expenses',
        icon: Icons.receipt_long_outlined,
        key: 'expense',
      ),
      (
        label: 'Inventory',
        icon: Icons.inventory_2_outlined,
        key: 'inventory_management',
      ),
      (
        label: 'Reports',
        icon: Icons.analytics_outlined,
        key: 'reports',
      ),
    ];

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Text(
              'Quick Actions',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          for (final a in actions)
            FilledButton.tonalIcon(
              onPressed: () => vm.openModule(a.key),
              icon: Icon(
                a.icon,
                size: 17,
                color: AppModuleColors.forKey(a.key),
              ),
              label: Text(a.label),
              style: FilledButton.styleFrom(
                backgroundColor:
                    AppModuleColors.forKey(a.key).withValues(alpha: 0.11),
                foregroundColor: AppModuleColors.forKey(a.key),
                minimumSize: const Size(0, 38),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: AppRadius.pillAll),
              ),
            ),
        ],
      ),
    );
  }

  Widget _dateFilterStrip(BuildContext context, DashboardViewModel vm) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: DashboardDatePreset.values.map((preset) {
          final isCustom = preset == DashboardDatePreset.custom;
          final label = isCustom &&
                  vm.preset == DashboardDatePreset.custom &&
                  vm.customDateFrom != null &&
                  vm.customDateTo != null
              ? '${vm.customDateFrom} → ${vm.customDateTo}'
              : preset.label;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(label),
              selected: vm.preset == preset,
              onSelected: (_) {
                if (isCustom) {
                  _pickCustomRange(context, vm);
                } else {
                  vm.selectPreset(preset);
                }
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _overviewSection(BuildContext context, DashboardViewModel vm) {
    if (vm.isLoading && vm.overview.todayDate.isEmpty) {
      return const AppCard(
        padding: EdgeInsets.all(16),
        child: AppSkeletonLoader(rows: 3, height: 84),
      );
    }
    if (vm.overviewError != null) {
      return ErrorStateView(
        message: vm.overviewError!,
        onRetry: vm.loadAll,
      );
    }

    final o = vm.overview;
    final cards = [
      _KpiSpec(
        label: "Today's Sales",
        value: formatDashboardCurrency(o.todaySales),
        subtitle: 'Gross: ${formatDashboardCurrency(o.todayGrossSales)}',
        icon: Icons.trending_up_outlined,
        onTap: () => vm.openModule('billing_pos'),
      ),
      _KpiSpec(
        label: "Today's Purchases",
        value: formatDashboardCurrency(o.todayPurchase),
        subtitle: 'Gross: ${formatDashboardCurrency(o.todayGrossPurchase)}',
        icon: Icons.shopping_cart_outlined,
        onTap: () => vm.openModule('purchase'),
      ),
      _KpiSpec(
        label: "Today's Collections",
        value: formatDashboardCurrency(o.todayCollections),
        subtitle: 'Active receipts today',
        icon: Icons.account_balance_wallet_outlined,
        onTap: () => vm.openModule('payment_management'),
      ),
      _KpiSpec(
        label: "Today's Expenses",
        value: formatDashboardCurrency(o.todayExpenses),
        subtitle: 'Posted today',
        icon: Icons.receipt_long_outlined,
        onTap: () => vm.openModule('expense'),
      ),
      _KpiSpec(
        label: 'Customer Outstanding',
        value: formatDashboardCurrency(o.currentCustomerOutstanding),
        subtitle: 'Basis: ${o.outstandingBasis} live balance',
        icon: Icons.people_outline,
        onTap: () => vm.openModule('payment_management'),
      ),
      _KpiSpec(
        label: 'Vendor Outstanding',
        value: formatDashboardCurrency(o.currentVendorOutstanding),
        subtitle: 'Basis: ${o.outstandingBasis} live balance',
        icon: Icons.local_shipping_outlined,
        onTap: () => vm.openModule('payment_management'),
      ),
      _KpiSpec(
        label: 'Active Masters',
        value:
            '${o.totalActiveCustomers}C • ${o.totalActiveVendors}V • ${o.totalActiveProducts}P',
        subtitle: 'Customers • Vendors • Products',
        icon: Icons.inventory_2_outlined,
        onTap: () => vm.openModule('products'),
      ),
      _KpiSpec(
        label: 'Stock Alerts',
        value:
            '${o.lowStockProductCount} Low • ${o.outOfStockProductCount} Out',
        subtitle: 'Tracked inventory items',
        icon: Icons.warning_amber_outlined,
        onTap: () => vm.openModule('inventory_management'),
      ),
      _KpiSpec(
        label: 'Drafts & Quotations',
        value:
            '${o.draftInvoices} Inv • ${o.draftPurchases} Pur • ${o.pendingQuotations} Qtn',
        subtitle: 'Pending action documents',
        icon: Icons.pending_actions_outlined,
        onTap: () => vm.openModule('quotation'),
      ),
      _KpiSpec(
        label: 'Pending Return Settlements',
        value:
            '${o.pendingSalesReturnSettlements} Sales • ${o.pendingPurchaseReturnSettlements} Pur',
        subtitle: 'Processed returns awaiting settlement',
        icon: Icons.assignment_return_outlined,
        onTap: () => vm.openModule('returns_management'),
      ),
    ];

    return _responsiveGrid(
      context: context,
      desktopCols: 4,
      tabletCols: 2,
      mobileCols: 1,
      children: cards.map((c) => _kpiCard(context, c)).toList(),
    );
  }

  Widget _kpiCard(BuildContext context, _KpiSpec spec) {
    final cs = Theme.of(context).colorScheme;

    final (Color gradStart, Color gradEnd)? gradient = switch (spec.label) {
      "Today's Sales" => (const Color(0xFF059669), const Color(0xFF0D9488)),
      "Today's Purchases" => (
          const Color(0xFF2563EB),
          const Color(0xFF0891B2)
        ),
      "Today's Collections" => (
          const Color(0xFF4F46E5),
          const Color(0xFF7C3AED)
        ),
      "Today's Expenses" => (
          const Color(0xFFEA580C),
          const Color(0xFFE11D48)
        ),
      _ => null,
    };

    if (gradient != null) {
      return AppGradientStatCard(
        label: spec.label,
        value: spec.value,
        subtitle: spec.subtitle,
        icon: spec.icon,
        primaryColor: gradient.$1,
        secondaryColor: gradient.$2,
        onTap: spec.onTap,
      );
    }

    final accent = switch (spec.label) {
      'Customer Outstanding' => AppModuleColors.customers,
      'Vendor Outstanding' => AppModuleColors.vendors,
      'Active Masters' => AppModuleColors.inventory,
      'Stock Alerts' || 'Pending Return Settlements' => AppColors.warning,
      'Drafts & Quotations' => AppModuleColors.quotation,
      _ => cs.primary,
    };

    return AppStatCard(
      label: spec.label,
      value: spec.value,
      subtitle: spec.subtitle,
      icon: spec.icon,
      accentColor: accent,
      onTap: spec.onTap,
    );
  }

  Widget _chartsSection(BuildContext context, DashboardViewModel vm) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionHeader(context, 'Financial Trends'),
        const SizedBox(height: 10),
        _responsiveGrid(
          context: context,
          desktopCols: 3,
          tabletCols: 2,
          mobileCols: 1,
          children: [
            DashboardTrendChartCard(
              title: 'Sales Trend (Net vs Gross)',
              chart: vm.salesChart,
              isLoading: vm.isLoading && vm.salesChart.series.isEmpty,
              error: vm.chartsError,
              onRetry: vm.loadAll,
            ),
            DashboardTrendChartCard(
              title: 'Purchase Trend (Net vs Gross)',
              chart: vm.purchaseChart,
              isLoading: vm.isLoading && vm.purchaseChart.series.isEmpty,
              error: vm.chartsError,
              onRetry: vm.loadAll,
            ),
            CashFlowChartCard(
              chart: vm.cashFlowChart,
              isLoading: vm.isLoading && vm.cashFlowChart.series.isEmpty,
              error: vm.chartsError,
              onRetry: vm.loadAll,
            ),
          ],
        ),
      ],
    );
  }

  Widget _insightsSection(BuildContext context, DashboardViewModel vm) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionHeader(context, 'Business Insights'),
        const SizedBox(height: 10),
        if (vm.insightsError != null)
          ErrorStateView(message: vm.insightsError!, onRetry: vm.loadAll)
        else
          _responsiveGrid(
            context: context,
            desktopCols: 2,
            tabletCols: 2,
            mobileCols: 1,
            children: [
              _insightListCard(
                context,
                title: 'Top Selling Products',
                emptyLabel: 'No product sales in this period',
                rows: vm.topProducts
                    .map(
                      (p) => _InsightRow(
                        title: p.description,
                        subtitle: 'Net Qty: ${p.netQuantity}',
                        trailing: formatDashboardCurrency(p.netSales),
                      ),
                    )
                    .toList(),
                onViewAll: () => vm.openModule('reports'),
              ),
              _insightListCard(
                context,
                title: 'Top Customers',
                emptyLabel: 'No customer sales in this period',
                rows: vm.topCustomers
                    .map(
                      (c) => _InsightRow(
                        title: c.customerName,
                        subtitle: '${c.invoiceCount} invoices',
                        trailing: formatDashboardCurrency(c.netSales),
                      ),
                    )
                    .toList(),
                onViewAll: () => vm.openModule('customer'),
              ),
              _insightListCard(
                context,
                title: 'Top Vendors',
                emptyLabel: 'No vendor purchases in this period',
                rows: vm.topVendors
                    .map(
                      (v) => _InsightRow(
                        title: v.vendorName,
                        subtitle: '${v.purchaseCount} purchases',
                        trailing: formatDashboardCurrency(v.netPurchases),
                      ),
                    )
                    .toList(),
                onViewAll: () => vm.openModule('vendor'),
              ),
              _insightListCard(
                context,
                title: 'Low Stock Products',
                emptyLabel: 'All tracked stock is healthy',
                rows: vm.lowStock
                    .map(
                      (s) => _InsightRow(
                        title: s.name,
                        subtitle:
                            'Avail: ${s.currentStock} • Min: ${s.minimumStock}',
                        trailing: s.stockStatus == 'out_of_stock'
                            ? 'Out of stock'
                            : 'Low stock',
                      ),
                    )
                    .toList(),
                onViewAll: () => vm.openModule('inventory_management'),
              ),
            ],
          ),
      ],
    );
  }

  Widget _recentActivitySection(BuildContext context, DashboardViewModel vm) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionHeader(context, 'Recent Activity'),
        const SizedBox(height: 10),
        if (vm.recentError != null)
          ErrorStateView(message: vm.recentError!, onRetry: vm.loadAll)
        else
          _responsiveGrid(
            context: context,
            desktopCols: 2,
            tabletCols: 2,
            mobileCols: 1,
            children: [
              _insightListCard(
                context,
                title: 'Recent Invoices',
                emptyLabel: 'No recent invoices',
                rows: vm.recentInvoices
                    .map(
                      (r) => _InsightRow(
                        title: '${r.invoiceNumber} • ${r.customerName}',
                        subtitle: '${r.invoiceDate} • ${r.status}',
                        trailing: formatDashboardCurrency(r.grandTotal),
                        onTap: () => vm.openModule('billing_pos'),
                      ),
                    )
                    .toList(),
                onViewAll: () => vm.openModule('billing_pos'),
              ),
              _insightListCard(
                context,
                title: 'Recent Purchases',
                emptyLabel: 'No recent purchases',
                rows: vm.recentPurchases
                    .map(
                      (r) => _InsightRow(
                        title: '${r.purchaseNumber} • ${r.vendorName}',
                        subtitle: '${r.purchaseDate} • ${r.status}',
                        trailing: formatDashboardCurrency(r.grandTotal),
                        onTap: () => vm.openModule('purchase'),
                      ),
                    )
                    .toList(),
                onViewAll: () => vm.openModule('purchase'),
              ),
              _insightListCard(
                context,
                title: 'Recent Payments',
                emptyLabel: 'No recent payments',
                rows: vm.recentPayments
                    .map(
                      (r) => _InsightRow(
                        title: '${r.paymentNumber} • ${r.partyName}',
                        subtitle: '${r.paymentDate} • ${r.status}',
                        trailing: formatDashboardCurrency(r.totalAmount),
                        onTap: () => vm.openModule('payment_management'),
                      ),
                    )
                    .toList(),
                onViewAll: () => vm.openModule('payment_management'),
              ),
              _insightListCard(
                context,
                title: 'Recent Expenses',
                emptyLabel: 'No recent expenses',
                rows: vm.recentExpenses
                    .map(
                      (r) => _InsightRow(
                        title: '${r.expenseNumber} • ${r.categoryName}',
                        subtitle:
                            '${r.expenseDate}${r.vendorName != null ? ' • ${r.vendorName}' : ''}',
                        trailing: formatDashboardCurrency(r.totalAmount),
                        onTap: () => vm.openModule('expense'),
                      ),
                    )
                    .toList(),
                onViewAll: () => vm.openModule('expense'),
              ),
            ],
          ),
      ],
    );
  }

  Widget _pendingActionsSection(BuildContext context, DashboardViewModel vm) {
    final p = vm.pendingActions;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionHeader(context, 'Pending Actions'),
        const SizedBox(height: 10),
        if (vm.pendingError != null)
          ErrorStateView(message: vm.pendingError!, onRetry: vm.loadAll)
        else
          _responsiveGrid(
            context: context,
            desktopCols: 3,
            tabletCols: 2,
            mobileCols: 1,
            children: [
              _insightListCard(
                context,
                title: 'Draft Invoices (${p.counts.draftInvoices})',
                emptyLabel: 'No draft invoices',
                rows: p.draftInvoices
                    .map(
                      (r) => _InsightRow(
                        title: '${r.invoiceNumber} • ${r.customerName}',
                        subtitle: r.invoiceDate,
                        trailing: formatDashboardCurrency(r.grandTotal),
                        onTap: () => vm.openModule('billing_pos'),
                      ),
                    )
                    .toList(),
                onViewAll: () => vm.openModule('billing_pos'),
              ),
              _insightListCard(
                context,
                title: 'Draft Purchases (${p.counts.draftPurchases})',
                emptyLabel: 'No draft purchases',
                rows: p.draftPurchases
                    .map(
                      (r) => _InsightRow(
                        title: '${r.purchaseNumber} • ${r.vendorName}',
                        subtitle: r.purchaseDate,
                        trailing: formatDashboardCurrency(r.grandTotal),
                        onTap: () => vm.openModule('purchase'),
                      ),
                    )
                    .toList(),
                onViewAll: () => vm.openModule('purchase'),
              ),
              _insightListCard(
                context,
                title: 'Pending Quotations (${p.counts.pendingQuotations})',
                emptyLabel: 'No pending quotations',
                rows: p.pendingQuotations
                    .map(
                      (q) => _InsightRow(
                        title: '${q.quotationNumber} • ${q.customerName}',
                        subtitle: '${q.quotationDate} • ${q.status}',
                        trailing: formatDashboardCurrency(q.grandTotal),
                        onTap: () => vm.openModule('quotation'),
                      ),
                    )
                    .toList(),
                onViewAll: () => vm.openModule('quotation'),
              ),
            ],
          ),
      ],
    );
  }

  Widget _sectionHeader(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
    );
  }

  Widget _insightListCard(
    BuildContext context, {
    required String title,
    required String emptyLabel,
    required List<_InsightRow> rows,
    required VoidCallback onViewAll,
  }) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                TextButton(
                  onPressed: onViewAll,
                  child: const Text('Open'),
                ),
              ],
            ),
            const Divider(height: 12),
            if (rows.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  emptyLabel,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              )
            else
              ...rows.map(
                (r) => InkWell(
                  onTap: r.onTap,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                r.title,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                r.subtitle,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: cs.onSurfaceVariant,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          r.trailing,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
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
  }

  Widget _responsiveGrid({
    required BuildContext context,
    required int desktopCols,
    required int tabletCols,
    required int mobileCols,
    required List<Widget> children,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final cols = w >= 1024
            ? desktopCols
            : w >= 600
                ? tabletCols
                : mobileCols;
        const spacing = 12.0;
        final itemWidth = (w - (spacing * (cols - 1))) / cols;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: children
              .map((c) => SizedBox(width: itemWidth, child: c))
              .toList(),
        );
      },
    );
  }
}

class _KpiSpec {
  final String label;
  final String value;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _KpiSpec({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });
}

class _InsightRow {
  final String title;
  final String subtitle;
  final String trailing;
  final VoidCallback? onTap;

  const _InsightRow({
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.onTap,
  });
}
