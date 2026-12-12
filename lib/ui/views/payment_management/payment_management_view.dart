import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/payment_management/models/payment_model.dart';
import 'package:dockrent_app/ui/views/payment_management/payment_detail_view.dart';
import 'package:dockrent_app/ui/views/payment_management/payment_form_view.dart';
import 'package:dockrent_app/ui/views/payment_management/payment_management_viewmodel.dart';
import 'package:dockrent_app/ui/widgets/app_shell.dart';
import 'package:dockrent_app/ui/widgets/responsive_data_view.dart';
import 'package:dockrent_app/ui/widgets/responsive_page_header.dart';
import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';

class PaymentManagementView extends StatefulWidget {
  const PaymentManagementView({super.key});

  @override
  State<PaymentManagementView> createState() => _PaymentManagementViewState();
}

class _PaymentManagementViewState extends State<PaymentManagementView> {
  final _searchController = TextEditingController();
  final _dateFromController = TextEditingController();
  final _dateToController = TextEditingController();
  final _summaryFromController = TextEditingController();
  final _summaryToController = TextEditingController();
  final _outstandingSearchController = TextEditingController();

  int _selectedSection = 0; // 0: Overview, 1: History, 2: Customers, 3: Vendors

  @override
  void dispose() {
    _searchController.dispose();
    _dateFromController.dispose();
    _dateToController.dispose();
    _summaryFromController.dispose();
    _summaryToController.dispose();
    _outstandingSearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ViewModelBuilder<PaymentManagementViewModel>.reactive(
      viewModelBuilder: () => PaymentManagementViewModel(),
      onViewModelReady: (vm) => vm.init(),
      builder: (context, viewModel, _) {
        Future<void> openCreateForm() async {
          await PaymentFormView.show(
            context,
            customers: viewModel.customers,
            vendors: viewModel.vendors,
            paymentMethods: viewModel.paymentMethods,
            onLoadEligibleInvoices: viewModel.loadEligibleInvoicesForCustomer,
            onLoadEligiblePurchases: viewModel.loadEligiblePurchasesForVendor,
            onSave: ({
              required partyType,
              customerId,
              vendorId,
              required paymentDate,
              notes,
              required transactions,
              allocations = const [],
            }) =>
                viewModel.createPayment(
              partyType: partyType,
              customerId: customerId,
              vendorId: vendorId,
              paymentDate: paymentDate,
              notes: notes,
              transactions: transactions,
              allocations: allocations,
            ),
          );
        }

        Future<void> openDetail(int paymentId) async {
          await PaymentDetailView.show(
            context,
            paymentId: paymentId,
            onLoad: viewModel.getPaymentDetails,
            onLoadEligibleInvoices: viewModel.loadEligibleInvoicesForCustomer,
            onLoadEligiblePurchases: viewModel.loadEligiblePurchasesForVendor,
            onAddAllocations: (id, allocs) =>
                viewModel.addAllocations(id, allocations: allocs),
            onRemoveAllocation: viewModel.removeAllocation,
            onReverse: viewModel.reversePayment,
          );
        }

        return AppShell(
          activeKey: 'payment_management',
          title: 'Payment Management',
          onCompanyChanged: viewModel.onCompanyChanged,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final isMobile = AppBreakpoints.isMobile(width);

              return Padding(
                padding: EdgeInsets.all(isMobile ? 12 : 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ResponsivePageHeader(
                      title: 'Payment Management',
                      subtitle:
                          'Customer receipts, vendor payments, advances & allocations',
                      actions: [
                        IconButton(
                          tooltip: 'Refresh',
                          onPressed: viewModel.isLoading
                              ? null
                              : () => viewModel.init(),
                          icon: const Icon(Icons.refresh),
                        ),
                        FilledButton.icon(
                          onPressed:
                              viewModel.isMutating ? null : openCreateForm,
                          icon: const Icon(Icons.add),
                          label: const Text('New Payment'),
                        ),
                      ],
                    ),
                    verticalSpaceTiny,
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SegmentedButton<int>(
                        segments: const [
                          ButtonSegment<int>(
                            value: 0,
                            label: Text('Overview'),
                          ),
                          ButtonSegment<int>(
                            value: 1,
                            label: Text('History'),
                          ),
                          ButtonSegment<int>(
                            value: 2,
                            label: Text('Customers'),
                          ),
                          ButtonSegment<int>(
                            value: 3,
                            label: Text('Vendors'),
                          ),
                        ],
                        selected: {_selectedSection},
                        onSelectionChanged: (sel) =>
                            setState(() => _selectedSection = sel.first),
                      ),
                    ),
                    verticalSpaceSmall,
                    if (_selectedSection == 0)
                      Expanded(
                        child: _buildOverview(
                          context,
                          viewModel,
                          isMobile,
                          width,
                          openDetail,
                        ),
                      )
                    else if (_selectedSection == 1)
                      ..._buildHistory(
                        context,
                        viewModel,
                        isMobile,
                        colorScheme,
                        theme,
                        openDetail,
                      )
                    else if (_selectedSection == 2)
                      Expanded(
                        child: _buildCustomerOutstanding(
                          context,
                          viewModel,
                          isMobile,
                        ),
                      )
                    else
                      Expanded(
                        child: _buildVendorOutstanding(
                          context,
                          viewModel,
                          isMobile,
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildOverview(
    BuildContext context,
    PaymentManagementViewModel viewModel,
    bool isMobile,
    double width,
    Future<void> Function(int paymentId) openDetail,
  ) {
    final theme = Theme.of(context);
    final summary = viewModel.summary;

    final cards = [
      _SummaryCard(
        label: 'Total Receipts',
        value: summary.totalReceipts.toStringAsFixed(2),
        icon: Icons.south_west,
      ),
      _SummaryCard(
        label: 'Vendor Payments',
        value: summary.totalPayments.toStringAsFixed(2),
        icon: Icons.north_east,
      ),
      _SummaryCard(
        label: 'Allocated Amount',
        value: summary.totalAllocated.toStringAsFixed(2),
        icon: Icons.link,
      ),
      _SummaryCard(
        label: 'Unallocated Advances',
        value: summary.totalUnallocated.toStringAsFixed(2),
        icon: Icons.account_balance_wallet_outlined,
      ),
      _SummaryCard(
        label: 'Payment Count',
        value: '${summary.totalCount}',
        icon: Icons.receipt_long_outlined,
      ),
    ];

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: isMobile ? 140 : 160,
                child: TextField(
                  controller: _summaryFromController,
                  decoration: const InputDecoration(
                    labelText: 'From (YYYY-MM-DD)',
                    isDense: true,
                  ),
                ),
              ),
              SizedBox(
                width: isMobile ? 140 : 160,
                child: TextField(
                  controller: _summaryToController,
                  decoration: const InputDecoration(
                    labelText: 'To (YYYY-MM-DD)',
                    isDense: true,
                  ),
                ),
              ),
              OutlinedButton(
                onPressed: () => viewModel.setSummaryDateRange(
                  from: _summaryFromController.text,
                  to: _summaryToController.text,
                ),
                child: const Text('Apply'),
              ),
            ],
          ),
          verticalSpaceMedium,
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: isMobile ? 2 : (width >= 1100 ? 5 : 3),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: isMobile ? 1.4 : 2.0,
            ),
            itemCount: cards.length,
            itemBuilder: (_, index) => cards[index],
          ),
          verticalSpaceMedium,
          Text('Recent Payments', style: theme.textTheme.titleMedium),
          verticalSpaceSmall,
          if (viewModel.payments.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('No payments recorded yet.'),
              ),
            )
          else
            ...viewModel.payments.take(5).map(
                  (p) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      onTap: () => openDetail(p.id),
                      title: Text('${p.paymentNumber} • ${p.displayPartyName}'),
                      subtitle: Text(
                        '${p.paymentDate} • ${p.partyTypeLabel} ${p.paymentTypeLabel} • ${p.statusLabel}',
                      ),
                      trailing: Text(
                        p.formattedTotalAmount,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  List<Widget> _buildHistory(
    BuildContext context,
    PaymentManagementViewModel viewModel,
    bool isMobile,
    ColorScheme colorScheme,
    ThemeData theme,
    Future<void> Function(int paymentId) openDetail,
  ) {
    return [
      if (isMobile) ...[
        TextField(
          controller: _searchController,
          onChanged: viewModel.onSearchChanged,
          decoration: const InputDecoration(
            hintText: 'Search payment #, party, reference...',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: const Text('Filters & Sort'),
          childrenPadding: const EdgeInsets.only(bottom: 8),
          children: [
            DropdownButtonFormField<String?>(
              initialValue: viewModel.partyTypeFilter,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Party Type'),
              items: const [
                DropdownMenuItem<String?>(value: null, child: Text('All')),
                DropdownMenuItem<String?>(
                  value: 'customer',
                  child: Text('Customer'),
                ),
                DropdownMenuItem<String?>(
                  value: 'vendor',
                  child: Text('Vendor'),
                ),
              ],
              onChanged: viewModel.setPartyTypeFilter,
            ),
            verticalSpaceSmall,
            DropdownButtonFormField<String?>(
              initialValue: viewModel.statusFilter,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Status'),
              items: const [
                DropdownMenuItem<String?>(value: null, child: Text('All')),
                DropdownMenuItem<String?>(
                  value: 'completed',
                  child: Text('Completed'),
                ),
                DropdownMenuItem<String?>(
                  value: 'partially_allocated',
                  child: Text('Partially Allocated'),
                ),
                DropdownMenuItem<String?>(
                  value: 'unallocated',
                  child: Text('Unallocated'),
                ),
                DropdownMenuItem<String?>(
                  value: 'reversed',
                  child: Text('Reversed'),
                ),
              ],
              onChanged: viewModel.setStatusFilter,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () {
                  _searchController.clear();
                  _dateFromController.clear();
                  _dateToController.clear();
                  viewModel.clearFilters();
                },
                child: const Text('Clear'),
              ),
            ),
          ],
        ),
      ] else
        Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 230,
              child: TextField(
                controller: _searchController,
                onChanged: viewModel.onSearchChanged,
                decoration: const InputDecoration(
                  hintText: 'Search payment #, party, ref...',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            SizedBox(
              width: 150,
              child: DropdownButtonFormField<String?>(
                initialValue: viewModel.partyTypeFilter,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Party Type'),
                items: const [
                  DropdownMenuItem<String?>(value: null, child: Text('All')),
                  DropdownMenuItem<String?>(
                    value: 'customer',
                    child: Text('Customer'),
                  ),
                  DropdownMenuItem<String?>(
                    value: 'vendor',
                    child: Text('Vendor'),
                  ),
                ],
                onChanged: viewModel.setPartyTypeFilter,
              ),
            ),
            SizedBox(
              width: 150,
              child: DropdownButtonFormField<String?>(
                initialValue: viewModel.paymentTypeFilter,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Type'),
                items: const [
                  DropdownMenuItem<String?>(value: null, child: Text('All')),
                  DropdownMenuItem<String?>(
                    value: 'receipt',
                    child: Text('Receipt'),
                  ),
                  DropdownMenuItem<String?>(
                    value: 'payment',
                    child: Text('Payment'),
                  ),
                ],
                onChanged: viewModel.setPaymentTypeFilter,
              ),
            ),
            SizedBox(
              width: 175,
              child: DropdownButtonFormField<String?>(
                initialValue: viewModel.statusFilter,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Status'),
                items: const [
                  DropdownMenuItem<String?>(value: null, child: Text('All')),
                  DropdownMenuItem<String?>(
                    value: 'completed',
                    child: Text('Completed'),
                  ),
                  DropdownMenuItem<String?>(
                    value: 'partially_allocated',
                    child: Text('Partially Allocated'),
                  ),
                  DropdownMenuItem<String?>(
                    value: 'unallocated',
                    child: Text('Unallocated'),
                  ),
                  DropdownMenuItem<String?>(
                    value: 'reversed',
                    child: Text('Reversed'),
                  ),
                ],
                onChanged: viewModel.setStatusFilter,
              ),
            ),
            SizedBox(
              width: 180,
              child: DropdownButtonFormField<int?>(
                initialValue: viewModel.paymentMethodIdFilter,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Method'),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('All Methods'),
                  ),
                  ...viewModel.paymentMethods.map(
                    (m) => DropdownMenuItem<int?>(
                      value: m.id,
                      child: Text(m.name, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
                onChanged: viewModel.setPaymentMethodIdFilter,
              ),
            ),
            SizedBox(
              width: 175,
              child: DropdownButtonFormField<String>(
                initialValue: '${viewModel.sortBy}:${viewModel.sortDirection}',
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Sort By'),
                items: const [
                  DropdownMenuItem(
                    value: 'payment_date:desc',
                    child: Text('Date (Newest)'),
                  ),
                  DropdownMenuItem(
                    value: 'payment_date:asc',
                    child: Text('Date (Oldest)'),
                  ),
                  DropdownMenuItem(
                    value: 'total_amount:desc',
                    child: Text('Amount (High–Low)'),
                  ),
                ],
                onChanged: (val) {
                  if (val == null) return;
                  final parts = val.split(':');
                  viewModel.setSort(parts[0], parts[1]);
                },
              ),
            ),
            TextButton(
              onPressed: () {
                _searchController.clear();
                _dateFromController.clear();
                _dateToController.clear();
                viewModel.clearFilters();
              },
              child: const Text('Clear'),
            ),
          ],
        ),
      verticalSpaceSmall,
      Expanded(
        child: ResponsiveDataView<PaymentModel>(
          items: viewModel.payments,
          isLoading: viewModel.isLoading,
          errorMessage: viewModel.errorMessage,
          onRetry: () => viewModel.loadPayments(force: true),
          emptyTitle: 'No payments found',
          emptyMessage: 'Record a customer receipt or vendor payment.',
          currentPage: viewModel.currentPage,
          lastPage: viewModel.lastPage,
          total: viewModel.total,
          onPageChanged: (p) => viewModel.loadPayments(page: p),
          columns: const [
            DataColumn(label: Text('Payment #')),
            DataColumn(label: Text('Date')),
            DataColumn(label: Text('Party')),
            DataColumn(label: Text('Party Type')),
            DataColumn(label: Text('Type')),
            DataColumn(label: Text('Total'), numeric: true),
            DataColumn(label: Text('Allocated'), numeric: true),
            DataColumn(label: Text('Unallocated'), numeric: true),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Actions')),
          ],
          rowBuilder: (p) => DataRow(
            cells: [
              DataCell(
                InkWell(
                  onTap: () => openDetail(p.id),
                  child: Text(
                    p.paymentNumber,
                    style: TextStyle(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              DataCell(Text(p.paymentDate)),
              DataCell(Text(p.displayPartyName)),
              DataCell(Text(p.partyTypeLabel)),
              DataCell(Text(p.paymentTypeLabel)),
              DataCell(Text(p.formattedTotalAmount)),
              DataCell(Text(p.formattedAllocatedAmount)),
              DataCell(Text(p.formattedUnallocatedAmount)),
              DataCell(Text(p.statusLabel)),
              DataCell(
                IconButton(
                  tooltip: 'View Details',
                  onPressed: () => openDetail(p.id),
                  icon: const Icon(Icons.visibility_outlined),
                ),
              ),
            ],
          ),
          mobileCardBuilder: (p) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              onTap: () => openDetail(p.id),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            p.paymentNumber,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: colorScheme.primary,
                            ),
                          ),
                        ),
                        Text(
                          p.statusLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    verticalSpaceTiny,
                    Text(
                      '${p.displayPartyName} (${p.partyTypeLabel} ${p.paymentTypeLabel})',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Date: ${p.paymentDate} • Total: ${p.formattedTotalAmount}',
                      style: theme.textTheme.bodySmall,
                    ),
                    Text(
                      'Allocated: ${p.formattedAllocatedAmount} • Unallocated: ${p.formattedUnallocatedAmount}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ];
  }

  Widget _buildCustomerOutstanding(
    BuildContext context,
    PaymentManagementViewModel viewModel,
    bool isMobile,
  ) {
    final rows = viewModel.customerOutstanding;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _outstandingSearchController,
          decoration: const InputDecoration(
            hintText: 'Search customer...',
            prefixIcon: Icon(Icons.search),
          ),
          onSubmitted: viewModel.setOutstandingSearch,
        ),
        verticalSpaceSmall,
        Expanded(
          child: rows.isEmpty
              ? const Center(child: Text('No customer outstanding data.'))
              : isMobile
                  ? ListView.separated(
                      itemCount: rows.length,
                      separatorBuilder: (_, __) => verticalSpaceSmall,
                      itemBuilder: (_, i) {
                        final r = rows[i];
                        return Card(
                          child: ListTile(
                            title: Text(r.name),
                            subtitle: Text(
                              'Invoiced: ${r.invoicedTotal.toStringAsFixed(2)} • Paid: ${r.paidTotal.toStringAsFixed(2)}\n'
                              'Credits: ${r.unallocatedCredits.toStringAsFixed(2)}',
                            ),
                            trailing: Text(
                              r.outstandingBalance.toStringAsFixed(2),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                        );
                      },
                    )
                  : SingleChildScrollView(
                      child: DataTable(
                        columns: const [
                          DataColumn(label: Text('Customer')),
                          DataColumn(label: Text('Invoiced'), numeric: true),
                          DataColumn(label: Text('Paid'), numeric: true),
                          DataColumn(label: Text('Outstanding'), numeric: true),
                          DataColumn(
                              label: Text('Unalloc. Credits'), numeric: true),
                        ],
                        rows: rows
                            .map(
                              (r) => DataRow(
                                cells: [
                                  DataCell(Text(r.name)),
                                  DataCell(
                                    Text(r.invoicedTotal.toStringAsFixed(2)),
                                  ),
                                  DataCell(
                                    Text(r.paidTotal.toStringAsFixed(2)),
                                  ),
                                  DataCell(
                                    Text(
                                      r.outstandingBalance.toStringAsFixed(2),
                                    ),
                                  ),
                                  DataCell(
                                    Text(
                                      r.unallocatedCredits.toStringAsFixed(2),
                                    ),
                                  ),
                                ],
                              ),
                            )
                            .toList(),
                      ),
                    ),
        ),
      ],
    );
  }

  Widget _buildVendorOutstanding(
    BuildContext context,
    PaymentManagementViewModel viewModel,
    bool isMobile,
  ) {
    final rows = viewModel.vendorOutstanding;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _outstandingSearchController,
          decoration: const InputDecoration(
            hintText: 'Search vendor...',
            prefixIcon: Icon(Icons.search),
          ),
          onSubmitted: viewModel.setOutstandingSearch,
        ),
        verticalSpaceSmall,
        Expanded(
          child: rows.isEmpty
              ? const Center(child: Text('No vendor outstanding data.'))
              : isMobile
                  ? ListView.separated(
                      itemCount: rows.length,
                      separatorBuilder: (_, __) => verticalSpaceSmall,
                      itemBuilder: (_, i) {
                        final r = rows[i];
                        return Card(
                          child: ListTile(
                            title: Text(r.name),
                            subtitle: Text(
                              'Purchases: ${r.purchasesTotal.toStringAsFixed(2)} • Paid: ${r.paidTotal.toStringAsFixed(2)}\n'
                              'Advances: ${r.unallocatedAdvances.toStringAsFixed(2)}',
                            ),
                            trailing: Text(
                              r.payableBalance.toStringAsFixed(2),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                        );
                      },
                    )
                  : SingleChildScrollView(
                      child: DataTable(
                        columns: const [
                          DataColumn(label: Text('Vendor')),
                          DataColumn(label: Text('Purchases'), numeric: true),
                          DataColumn(label: Text('Paid'), numeric: true),
                          DataColumn(label: Text('Payable'), numeric: true),
                          DataColumn(
                              label: Text('Unalloc. Advances'), numeric: true),
                        ],
                        rows: rows
                            .map(
                              (r) => DataRow(
                                cells: [
                                  DataCell(Text(r.name)),
                                  DataCell(
                                    Text(r.purchasesTotal.toStringAsFixed(2)),
                                  ),
                                  DataCell(
                                    Text(r.paidTotal.toStringAsFixed(2)),
                                  ),
                                  DataCell(
                                    Text(r.payableBalance.toStringAsFixed(2)),
                                  ),
                                  DataCell(
                                    Text(
                                      r.unallocatedAdvances.toStringAsFixed(2),
                                    ),
                                  ),
                                ],
                              ),
                            )
                            .toList(),
                      ),
                    ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: theme.colorScheme.primary),
                horizontalSpaceTiny,
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium,
                  ),
                ),
              ],
            ),
            verticalSpaceTiny,
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
