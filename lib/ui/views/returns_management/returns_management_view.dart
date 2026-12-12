import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/returns_management/models/return_models.dart';
import 'package:dockrent_app/ui/views/returns_management/purchase_return_form_view.dart';
import 'package:dockrent_app/ui/views/returns_management/return_detail_view.dart';
import 'package:dockrent_app/ui/views/returns_management/returns_management_viewmodel.dart';
import 'package:dockrent_app/ui/views/returns_management/sales_return_form_view.dart';
import 'package:dockrent_app/ui/widgets/app_shell.dart';
import 'package:dockrent_app/ui/widgets/responsive_page_header.dart';
import 'package:dockrent_app/ui/widgets/state_views.dart';
import 'package:dockrent_app/ui/widgets/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';

class ReturnsManagementView extends StatefulWidget {
  final ReturnsManagementViewModel? viewModel;

  const ReturnsManagementView({super.key, this.viewModel});

  @override
  State<ReturnsManagementView> createState() => _ReturnsManagementViewState();
}

class _ReturnsManagementViewState extends State<ReturnsManagementView> {
  int _selectedTab = 0;

  Future<void> _openSalesReturnForm(
    ReturnsManagementViewModel vm, {
    SalesReturnModel? existing,
  }) async {
    if (existing == null) {
      await vm.ensureEligibleInvoicesLoaded();
      if (!mounted) return;
      if (vm.eligibleInvoices.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No eligible issued invoices found for return.'),
          ),
        );
        return;
      }
    }
    await showDialog<SalesReturnModel>(
      context: context,
      builder: (_) => Dialog(
        child: SalesReturnFormView(
          existing: existing,
          eligibleInvoices: vm.eligibleInvoices,
          onLoadEligibleItems: vm.loadEligibleInvoiceItems,
          onSave: (payload) =>
              vm.saveSalesReturn(payload, editingId: existing?.id),
        ),
      ),
    );
  }

  Future<void> _openPurchaseReturnForm(
    ReturnsManagementViewModel vm, {
    PurchaseReturnModel? existing,
  }) async {
    if (existing == null) {
      await vm.ensureEligiblePurchasesLoaded();
      if (!mounted) return;
      if (vm.eligiblePurchases.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No eligible received purchases found for return.'),
          ),
        );
        return;
      }
    }
    await showDialog<PurchaseReturnModel>(
      context: context,
      builder: (_) => Dialog(
        child: PurchaseReturnFormView(
          existing: existing,
          eligiblePurchases: vm.eligiblePurchases,
          onLoadEligibleItems: vm.loadEligiblePurchaseItems,
          onSave: (payload) =>
              vm.savePurchaseReturn(payload, editingId: existing?.id),
        ),
      ),
    );
  }

  Future<void> _openSalesDetail(
    ReturnsManagementViewModel vm,
    SalesReturnModel sr,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        child: ReturnDetailView(
          returnId: sr.id,
          isSalesReturn: true,
          onLoad: vm.getSalesReturn,
          onProcess: vm.processSalesReturn,
          onCancel: vm.cancelSalesReturn,
          onDelete: vm.deleteSalesReturn,
          onEditDraft:
              sr.canEdit ? () => _openSalesReturnForm(vm, existing: sr) : null,
        ),
      ),
    );
  }

  Future<void> _openPurchaseDetail(
    ReturnsManagementViewModel vm,
    PurchaseReturnModel pr,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        child: ReturnDetailView(
          returnId: pr.id,
          isSalesReturn: false,
          onLoad: vm.getPurchaseReturn,
          onProcess: vm.processPurchaseReturn,
          onCancel: vm.cancelPurchaseReturn,
          onDelete: vm.deletePurchaseReturn,
          onEditDraft: pr.canEdit
              ? () => _openPurchaseReturnForm(vm, existing: pr)
              : null,
        ),
      ),
    );
  }

  Future<void> _pickDate({
    required bool isSales,
    required bool isFrom,
    required ReturnsManagementViewModel vm,
  }) async {
    final current = isSales
        ? (isFrom ? vm.salesDateFrom : vm.salesDateTo)
        : (isFrom ? vm.purchaseDateFrom : vm.purchaseDateTo);
    final initial = DateTime.tryParse(current ?? '') ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    final formatted =
        '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';

    if (isSales) {
      vm.setSalesFilters(
        status: vm.salesStatusFilter,
        settlementStatus: vm.salesSettlementFilter,
        dateFrom: isFrom ? formatted : vm.salesDateFrom,
        dateTo: isFrom ? vm.salesDateTo : formatted,
      );
    } else {
      vm.setPurchaseFilters(
        status: vm.purchaseStatusFilter,
        settlementStatus: vm.purchaseSettlementFilter,
        dateFrom: isFrom ? formatted : vm.purchaseDateFrom,
        dateTo: isFrom ? vm.purchaseDateTo : formatted,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<ReturnsManagementViewModel>.reactive(
      viewModelBuilder: () => widget.viewModel ?? ReturnsManagementViewModel(),
      onViewModelReady: (vm) => vm.initialize(),
      builder: (context, vm, _) {
        final width = MediaQuery.sizeOf(context).width;
        final isCompact = AppBreakpoints.isMobile(width);
        final cols = AppBreakpoints.isDesktop(width)
            ? 4
            : AppBreakpoints.isTablet(width)
                ? 2
                : 1;

        final summaryCards = [
          _SummaryCard(
            title: 'Sales Returns',
            value: vm.summary.salesReturnsTotal.toStringAsFixed(2),
            subtitle:
                '${vm.summary.salesReturnsCount} processed • ${vm.summary.salesReturnsDraftCount} drafts',
          ),
          _SummaryCard(
            title: 'Purchase Returns',
            value: vm.summary.purchaseReturnsTotal.toStringAsFixed(2),
            subtitle:
                '${vm.summary.purchaseReturnsCount} processed • ${vm.summary.purchaseReturnsDraftCount} drafts',
          ),
        ];

        return AppShell(
          title: 'Returns Management',
          activeKey: 'returns_management',
          onCompanyChanged: vm.onCompanyChanged,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ResponsivePageHeader(
                  title: 'Returns Management',
                  subtitle:
                      'Sales returns (customer) and purchase returns (vendor)',
                  actions: [
                    FilledButton.icon(
                      onPressed: () => _selectedTab == 0
                          ? _openSalesReturnForm(vm)
                          : _openPurchaseReturnForm(vm),
                      icon: const Icon(Icons.add),
                      label: Text(
                        _selectedTab == 0
                            ? 'New Sales Return'
                            : 'New Purchase Return',
                      ),
                    ),
                  ],
                ),
                verticalSpaceSmall,
                LayoutBuilder(
                  builder: (context, constraints) {
                    const spacing = 12.0;
                    final itemCols = cols >= 2 ? 2 : 1;
                    final w =
                        (constraints.maxWidth - spacing * (itemCols - 1)) /
                            itemCols;
                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: summaryCards
                          .map((c) => SizedBox(width: w, child: c))
                          .toList(),
                    );
                  },
                ),
                verticalSpaceSmall,
                DefaultTabController(
                  length: 2,
                  initialIndex: _selectedTab,
                  child: TabBar(
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    onTap: (i) => setState(() => _selectedTab = i),
                    tabs: const [
                      Tab(text: 'Sales Returns'),
                      Tab(text: 'Purchase Returns'),
                    ],
                  ),
                ),
                verticalSpaceSmall,
                if (vm.isLoading &&
                    vm.salesReturns.isEmpty &&
                    vm.purchaseReturns.isEmpty)
                  const LoadingView(message: 'Loading returns...')
                else if (vm.errorMessage != null &&
                    vm.salesReturns.isEmpty &&
                    vm.purchaseReturns.isEmpty)
                  ErrorStateView(
                    message: vm.errorMessage!,
                    onRetry: vm.refreshAll,
                  )
                else if (_selectedTab == 0)
                  _buildSalesTab(context, vm, isCompact)
                else
                  _buildPurchaseTab(context, vm, isCompact),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSalesTab(
    BuildContext context,
    ReturnsManagementViewModel vm,
    bool isCompact,
  ) {
    final list = vm.salesReturns;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: isCompact ? double.infinity : 220,
              child: TextField(
                onChanged: vm.setSalesSearch,
                decoration: const InputDecoration(
                  labelText: 'Search SR # / Invoice / Customer',
                  prefixIcon: Icon(Icons.search, size: 18),
                  isDense: true,
                ),
              ),
            ),
            SizedBox(
              width: isCompact ? double.infinity : 150,
              child: DropdownButtonFormField<String?>(
                initialValue: vm.salesStatusFilter,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Status',
                  isDense: true,
                ),
                items: const [
                  DropdownMenuItem(value: null, child: Text('All')),
                  DropdownMenuItem(value: 'draft', child: Text('Draft')),
                  DropdownMenuItem(
                      value: 'processed', child: Text('Processed')),
                  DropdownMenuItem(
                      value: 'cancelled', child: Text('Cancelled')),
                ],
                onChanged: (v) => vm.setSalesFilters(
                  status: v,
                  settlementStatus: vm.salesSettlementFilter,
                  dateFrom: vm.salesDateFrom,
                  dateTo: vm.salesDateTo,
                ),
              ),
            ),
            SizedBox(
              width: isCompact ? double.infinity : 160,
              child: DropdownButtonFormField<String?>(
                initialValue: vm.salesSettlementFilter,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Settlement',
                  isDense: true,
                ),
                items: const [
                  DropdownMenuItem(value: null, child: Text('All')),
                  DropdownMenuItem(value: 'pending', child: Text('Pending')),
                  DropdownMenuItem(value: 'adjusted', child: Text('Adjusted')),
                ],
                onChanged: (v) => vm.setSalesFilters(
                  status: vm.salesStatusFilter,
                  settlementStatus: v,
                  dateFrom: vm.salesDateFrom,
                  dateTo: vm.salesDateTo,
                ),
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => _pickDate(isSales: true, isFrom: true, vm: vm),
              icon: const Icon(Icons.date_range, size: 16),
              label: Text(vm.salesDateFrom ?? 'From Date'),
            ),
            OutlinedButton.icon(
              onPressed: () => _pickDate(isSales: true, isFrom: false, vm: vm),
              icon: const Icon(Icons.date_range, size: 16),
              label: Text(vm.salesDateTo ?? 'To Date'),
            ),
            IconButton(
              tooltip: 'Toggle Date Order',
              onPressed: vm.toggleSalesSort,
              icon: Icon(
                vm.salesSortAsc ? Icons.arrow_upward : Icons.arrow_downward,
              ),
            ),
          ],
        ),
        verticalSpaceSmall,
        if (list.isEmpty)
          const EmptyStateView(
            title: 'No sales returns found',
            message: 'Create a sales return against an issued invoice.',
            icon: Icons.assignment_return_outlined,
          )
        else if (isCompact)
          ...list.map(
            (sr) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                onTap: () => _openSalesDetail(vm, sr),
                title: Text('${sr.returnNumber} • ${sr.customerName}'),
                subtitle: Text(
                  '${sr.invoiceNumber} • ${sr.returnDate} • Settlement: ${sr.settlementStatus}',
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      sr.totalAmount.toStringAsFixed(2),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    StatusBadge(
                      isActive: sr.isProcessed,
                      activeLabel: 'PROCESSED',
                      inactiveLabel: sr.status.toUpperCase(),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          Card(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Return #')),
                  DataColumn(label: Text('Invoice #')),
                  DataColumn(label: Text('Customer')),
                  DataColumn(label: Text('Date')),
                  DataColumn(label: Text('Status')),
                  DataColumn(label: Text('Settlement')),
                  DataColumn(label: Text('Total'), numeric: true),
                ],
                rows: list
                    .map(
                      (sr) => DataRow(
                        onSelectChanged: (_) => _openSalesDetail(vm, sr),
                        cells: [
                          DataCell(Text(sr.returnNumber)),
                          DataCell(Text(sr.invoiceNumber)),
                          DataCell(Text(sr.customerName)),
                          DataCell(Text(sr.returnDate)),
                          DataCell(
                            StatusBadge(
                              isActive: sr.isProcessed,
                              activeLabel: 'PROCESSED',
                              inactiveLabel: sr.status.toUpperCase(),
                            ),
                          ),
                          DataCell(Text(sr.settlementStatus.toUpperCase())),
                          DataCell(Text(sr.totalAmount.toStringAsFixed(2))),
                        ],
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
        if (vm.salesLastPage > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text('Page ${vm.salesPage} of ${vm.salesLastPage}'),
              IconButton(
                onPressed: vm.salesPage > 1
                    ? () => vm.goToSalesPage(vm.salesPage - 1)
                    : null,
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                onPressed: vm.salesPage < vm.salesLastPage
                    ? () => vm.goToSalesPage(vm.salesPage + 1)
                    : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildPurchaseTab(
    BuildContext context,
    ReturnsManagementViewModel vm,
    bool isCompact,
  ) {
    final list = vm.purchaseReturns;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: isCompact ? double.infinity : 220,
              child: TextField(
                onChanged: vm.setPurchaseSearch,
                decoration: const InputDecoration(
                  labelText: 'Search PR # / Purchase / Vendor',
                  prefixIcon: Icon(Icons.search, size: 18),
                  isDense: true,
                ),
              ),
            ),
            SizedBox(
              width: isCompact ? double.infinity : 150,
              child: DropdownButtonFormField<String?>(
                initialValue: vm.purchaseStatusFilter,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Status',
                  isDense: true,
                ),
                items: const [
                  DropdownMenuItem(value: null, child: Text('All')),
                  DropdownMenuItem(value: 'draft', child: Text('Draft')),
                  DropdownMenuItem(
                      value: 'processed', child: Text('Processed')),
                  DropdownMenuItem(
                      value: 'cancelled', child: Text('Cancelled')),
                ],
                onChanged: (v) => vm.setPurchaseFilters(
                  status: v,
                  settlementStatus: vm.purchaseSettlementFilter,
                  dateFrom: vm.purchaseDateFrom,
                  dateTo: vm.purchaseDateTo,
                ),
              ),
            ),
            SizedBox(
              width: isCompact ? double.infinity : 160,
              child: DropdownButtonFormField<String?>(
                initialValue: vm.purchaseSettlementFilter,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Settlement',
                  isDense: true,
                ),
                items: const [
                  DropdownMenuItem(value: null, child: Text('All')),
                  DropdownMenuItem(value: 'pending', child: Text('Pending')),
                  DropdownMenuItem(value: 'adjusted', child: Text('Adjusted')),
                ],
                onChanged: (v) => vm.setPurchaseFilters(
                  status: vm.purchaseStatusFilter,
                  settlementStatus: v,
                  dateFrom: vm.purchaseDateFrom,
                  dateTo: vm.purchaseDateTo,
                ),
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => _pickDate(isSales: false, isFrom: true, vm: vm),
              icon: const Icon(Icons.date_range, size: 16),
              label: Text(vm.purchaseDateFrom ?? 'From Date'),
            ),
            OutlinedButton.icon(
              onPressed: () => _pickDate(isSales: false, isFrom: false, vm: vm),
              icon: const Icon(Icons.date_range, size: 16),
              label: Text(vm.purchaseDateTo ?? 'To Date'),
            ),
            IconButton(
              tooltip: 'Toggle Date Order',
              onPressed: vm.togglePurchaseSort,
              icon: Icon(
                vm.purchaseSortAsc ? Icons.arrow_upward : Icons.arrow_downward,
              ),
            ),
          ],
        ),
        verticalSpaceSmall,
        if (list.isEmpty)
          const EmptyStateView(
            title: 'No purchase returns found',
            message: 'Create a purchase return against a received purchase.',
            icon: Icons.assignment_return_outlined,
          )
        else if (isCompact)
          ...list.map(
            (pr) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                onTap: () => _openPurchaseDetail(vm, pr),
                title: Text('${pr.returnNumber} • ${pr.vendorName}'),
                subtitle: Text(
                  '${pr.purchaseNumber} • ${pr.returnDate} • Settlement: ${pr.settlementStatus}',
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      pr.totalAmount.toStringAsFixed(2),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    StatusBadge(
                      isActive: pr.isProcessed,
                      activeLabel: 'PROCESSED',
                      inactiveLabel: pr.status.toUpperCase(),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          Card(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Return #')),
                  DataColumn(label: Text('Purchase #')),
                  DataColumn(label: Text('Vendor')),
                  DataColumn(label: Text('Date')),
                  DataColumn(label: Text('Status')),
                  DataColumn(label: Text('Settlement')),
                  DataColumn(label: Text('Total'), numeric: true),
                ],
                rows: list
                    .map(
                      (pr) => DataRow(
                        onSelectChanged: (_) => _openPurchaseDetail(vm, pr),
                        cells: [
                          DataCell(Text(pr.returnNumber)),
                          DataCell(Text(pr.purchaseNumber)),
                          DataCell(Text(pr.vendorName)),
                          DataCell(Text(pr.returnDate)),
                          DataCell(
                            StatusBadge(
                              isActive: pr.isProcessed,
                              activeLabel: 'PROCESSED',
                              inactiveLabel: pr.status.toUpperCase(),
                            ),
                          ),
                          DataCell(Text(pr.settlementStatus.toUpperCase())),
                          DataCell(Text(pr.totalAmount.toStringAsFixed(2))),
                        ],
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
        if (vm.purchaseLastPage > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text('Page ${vm.purchasePage} of ${vm.purchaseLastPage}'),
              IconButton(
                onPressed: vm.purchasePage > 1
                    ? () => vm.goToPurchasePage(vm.purchasePage - 1)
                    : null,
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                onPressed: vm.purchasePage < vm.purchaseLastPage
                    ? () => vm.goToPurchasePage(vm.purchasePage + 1)
                    : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;

  const _SummaryCard({
    required this.title,
    required this.value,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.bodySmall),
            const SizedBox(height: 4),
            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: theme.textTheme.bodySmall,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
