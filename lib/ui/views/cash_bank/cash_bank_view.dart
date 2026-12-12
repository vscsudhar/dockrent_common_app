import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/cash_bank/cash_bank_book_panel.dart';
import 'package:dockrent_app/ui/views/cash_bank/cash_bank_transaction_form_view.dart';
import 'package:dockrent_app/ui/views/cash_bank/cash_bank_viewmodel.dart';
import 'package:dockrent_app/ui/views/cash_bank/financial_account_detail_view.dart';
import 'package:dockrent_app/ui/views/cash_bank/financial_account_form_view.dart';
import 'package:dockrent_app/ui/views/cash_bank/financial_transaction_detail_view.dart';
import 'package:dockrent_app/ui/views/cash_bank/models/financial_account_model.dart';
import 'package:dockrent_app/ui/views/cash_bank/models/financial_transaction_model.dart';
import 'package:dockrent_app/ui/widgets/app_shell.dart';
import 'package:dockrent_app/ui/widgets/responsive_page_header.dart';
import 'package:dockrent_app/ui/widgets/state_views.dart';
import 'package:dockrent_app/ui/widgets/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';

class CashBankView extends StatefulWidget {
  final CashBankViewModel? viewModel;

  const CashBankView({super.key, this.viewModel});

  @override
  State<CashBankView> createState() => _CashBankViewState();
}

class _CashBankViewState extends State<CashBankView> {
  int _selectedTab = 0;

  bool _hasPermission(String slug) => true;

  Future<void> _openAccountForm(
    CashBankViewModel vm, {
    FinancialAccountModel? existing,
  }) async {
    await showDialog<FinancialAccountModel>(
      context: context,
      builder: (_) => Dialog(
        child: FinancialAccountFormView(
          existing: existing,
          onSave: (payload) => vm.saveAccount(payload, editingId: existing?.id),
        ),
      ),
    );
  }

  Future<void> _openAccountDetail(
    CashBankViewModel vm,
    int accountId,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        child: FinancialAccountDetailView(
          accountId: accountId,
          canEdit: _hasPermission('cash_bank.edit'),
          onLoadAccount: vm.getAccount,
          onLoadLedger: (
            id, {
            dateFrom,
            dateTo,
            search,
            page = 1,
          }) =>
              vm.getAccountLedger(
            id,
            dateFrom: dateFrom,
            dateTo: dateTo,
            search: search,
            page: page,
          ),
          onSetOpeningBalance: (
            id, {
            required openingBalance,
            required openingBalanceDate,
            notes,
          }) =>
              vm.setOpeningBalance(
            id,
            openingBalance: openingBalance,
            openingBalanceDate: openingBalanceDate,
            notes: notes,
          ),
          onToggleStatus: vm.toggleAccountStatus,
          onTransactionTap: (txId) => _openTransactionDetail(vm, txId),
        ),
      ),
    );
  }

  Future<void> _openTransactionForm(
    CashBankViewModel vm,
    CashBankTransactionMode mode,
  ) async {
    if (vm.activeAccounts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Create an active cash or bank account first.'),
        ),
      );
      return;
    }
    if (mode == CashBankTransactionMode.transfer &&
        vm.activeAccounts.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('At least two active accounts are needed to transfer.'),
        ),
      );
      return;
    }

    await showDialog<FinancialTransactionModel>(
      context: context,
      builder: (_) => Dialog(
        child: CashBankTransactionFormView(
          mode: mode,
          activeAccounts: vm.activeAccounts,
          paymentMethods: vm.paymentMethods,
          onSubmit: (payload) => switch (mode) {
            CashBankTransactionMode.receipt => vm.recordReceipt(payload),
            CashBankTransactionMode.payment => vm.recordPayment(payload),
            CashBankTransactionMode.transfer => vm.recordTransfer(payload),
            CashBankTransactionMode.adjustment => vm.recordAdjustment(payload),
          },
        ),
      ),
    );
  }

  Future<void> _openTransactionDetail(
    CashBankViewModel vm,
    int transactionId,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        child: FinancialTransactionDetailView(
          transactionId: transactionId,
          canReverse: _hasPermission('cash_bank.edit'),
          onLoad: vm.getTransaction,
          onReverse: (id, {reason}) =>
              vm.reverseTransaction(id, reason: reason),
        ),
      ),
    );
  }

  Future<void> _pickSummaryDate(CashBankViewModel vm, bool isFrom) async {
    final current = isFrom ? vm.summaryDateFrom : vm.summaryDateTo;
    final initial = DateTime.tryParse(current) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    final formatted =
        '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    if (isFrom) {
      vm.setSummaryDates(formatted, vm.summaryDateTo);
    } else {
      vm.setSummaryDates(vm.summaryDateFrom, formatted);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<CashBankViewModel>.reactive(
      viewModelBuilder: () => widget.viewModel ?? CashBankViewModel(),
      onViewModelReady: (vm) => vm.initialize(),
      builder: (context, vm, _) {
        final canCreate = _hasPermission('cash_bank.create');
        final canEdit = _hasPermission('cash_bank.edit');

        return AppShell(
          title: 'Cash & Bank',
          activeKey: 'cash_bank',
          onCompanyChanged: vm.onCompanyChanged,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ResponsivePageHeader(
                  title: 'Cash & Bank',
                  subtitle:
                      'Accounts, transfers, cash/bank books, and financial ledger',
                  actions: [
                    if (canCreate)
                      FilledButton.icon(
                        onPressed: () => _openAccountForm(vm),
                        icon: const Icon(Icons.add),
                        label: const Text('New Account'),
                      ),
                  ],
                ),
                if (canCreate || canEdit) ...[
                  verticalSpaceSmall,
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (canCreate)
                        OutlinedButton.icon(
                          onPressed: () => _openTransactionForm(
                            vm,
                            CashBankTransactionMode.receipt,
                          ),
                          icon: const Icon(Icons.arrow_downward),
                          label: const Text('Receipt'),
                        ),
                      if (canCreate)
                        OutlinedButton.icon(
                          onPressed: () => _openTransactionForm(
                            vm,
                            CashBankTransactionMode.payment,
                          ),
                          icon: const Icon(Icons.arrow_upward),
                          label: const Text('Payment'),
                        ),
                      if (canCreate)
                        OutlinedButton.icon(
                          onPressed: () => _openTransactionForm(
                            vm,
                            CashBankTransactionMode.transfer,
                          ),
                          icon: const Icon(Icons.swap_horiz),
                          label: const Text('Transfer'),
                        ),
                      if (canEdit)
                        OutlinedButton.icon(
                          onPressed: () => _openTransactionForm(
                            vm,
                            CashBankTransactionMode.adjustment,
                          ),
                          icon: const Icon(Icons.tune),
                          label: const Text('Adjustment'),
                        ),
                    ],
                  ),
                ],
                verticalSpaceSmall,
                DefaultTabController(
                  length: 5,
                  initialIndex: _selectedTab,
                  child: TabBar(
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    onTap: (i) => setState(() => _selectedTab = i),
                    tabs: const [
                      Tab(text: 'Overview'),
                      Tab(text: 'Accounts'),
                      Tab(text: 'Transactions'),
                      Tab(text: 'Cash Book'),
                      Tab(text: 'Bank Book'),
                    ],
                  ),
                ),
                verticalSpaceSmall,
                if (vm.isLoading && vm.accounts.isEmpty)
                  const LoadingView(
                    message: 'Loading Cash & Bank ledger...',
                  )
                else if (vm.errorMessage != null && vm.accounts.isEmpty)
                  ErrorStateView(
                    message: vm.errorMessage!,
                    onRetry: vm.refreshAll,
                  )
                else
                  switch (_selectedTab) {
                    0 => _buildOverviewTab(context, vm),
                    1 => _buildAccountsTab(context, vm, canEdit),
                    2 => _buildTransactionsTab(context, vm),
                    3 => CashBankBookPanel(
                        title: 'Cash Book',
                        result: vm.cashBook,
                        isLoading: vm.isBooksLoading,
                        errorMessage: vm.booksErrorMessage,
                        filterAccounts:
                            vm.activeAccounts.where((a) => a.isCash).toList(),
                        selectedAccountId: vm.cashBookAccountId,
                        dateFrom: vm.bookDateFrom,
                        dateTo: vm.bookDateTo,
                        onAccountChanged: (id) =>
                            vm.setCashBookFilters(accountId: id),
                        onDateRangeChanged: vm.setBookDateRange,
                        onSearchChanged: (s) => vm.setCashBookFilters(
                          accountId: vm.cashBookAccountId,
                          search: s,
                        ),
                        onPageChanged: vm.goToCashBookPage,
                        onTransactionTap: (id) =>
                            _openTransactionDetail(vm, id),
                        onRetry: vm.loadBooks,
                      ),
                    _ => CashBankBookPanel(
                        title: 'Bank Book',
                        result: vm.bankBook,
                        isLoading: vm.isBooksLoading,
                        errorMessage: vm.booksErrorMessage,
                        filterAccounts:
                            vm.activeAccounts.where((a) => a.isBank).toList(),
                        selectedAccountId: vm.bankBookAccountId,
                        dateFrom: vm.bookDateFrom,
                        dateTo: vm.bookDateTo,
                        onAccountChanged: (id) =>
                            vm.setBankBookFilters(accountId: id),
                        onDateRangeChanged: vm.setBookDateRange,
                        onSearchChanged: (s) => vm.setBankBookFilters(
                          accountId: vm.bankBookAccountId,
                          search: s,
                        ),
                        onPageChanged: vm.goToBankBookPage,
                        onTransactionTap: (id) =>
                            _openTransactionDetail(vm, id),
                        onRetry: vm.loadBooks,
                      ),
                  },
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildOverviewTab(BuildContext context, CashBankViewModel vm) {
    final width = MediaQuery.sizeOf(context).width;
    final columns = AppBreakpoints.isDesktop(width)
        ? 4
        : AppBreakpoints.isTablet(width)
            ? 2
            : 1;
    final summary = vm.summary;

    final cards = [
      _OverviewCard(
        title: 'Total Cash Balance',
        value: summary.totalCashBalance.toStringAsFixed(2),
        icon: Icons.payments_outlined,
      ),
      _OverviewCard(
        title: 'Total Bank Balance',
        value: summary.totalBankBalance.toStringAsFixed(2),
        icon: Icons.account_balance_outlined,
      ),
      _OverviewCard(
        title: 'Total Available Balance',
        value: summary.totalBalance.toStringAsFixed(2),
        icon: Icons.account_balance_wallet_outlined,
      ),
      _OverviewCard(
        title: 'Active Accounts',
        value: summary.activeAccountCount.toString(),
        icon: Icons.check_circle_outline,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: () => _pickSummaryDate(vm, true),
              icon: const Icon(Icons.date_range, size: 16),
              label: Text(
                vm.summaryDateFrom.isNotEmpty
                    ? 'From: ${vm.summaryDateFrom}'
                    : 'From Date',
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => _pickSummaryDate(vm, false),
              icon: const Icon(Icons.date_range, size: 16),
              label: Text(
                vm.summaryDateTo.isNotEmpty
                    ? 'To: ${vm.summaryDateTo}'
                    : 'To Date',
              ),
            ),
            if (vm.summaryDateFrom.isNotEmpty || vm.summaryDateTo.isNotEmpty)
              TextButton(
                onPressed: () => vm.setSummaryDates('', ''),
                child: const Text('Clear Dates'),
              ),
          ],
        ),
        verticalSpaceSmall,
        LayoutBuilder(
          builder: (context, constraints) {
            const spacing = 12.0;
            final itemWidth =
                (constraints.maxWidth - spacing * (columns - 1)) / columns;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: cards
                  .map((c) => SizedBox(width: itemWidth, child: c))
                  .toList(),
            );
          },
        ),
        verticalSpaceMedium,
        Text(
          'Account Summary',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        verticalSpaceSmall,
        if (summary.accounts.isEmpty)
          const EmptyStateView(
            title: 'No financial accounts yet',
            message:
                'Create a cash or bank account to start tracking balances.',
            icon: Icons.account_balance_outlined,
          )
        else
          ...summary.accounts.map(
            (acc) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                onTap: () => _openAccountDetail(vm, acc.id),
                title: Text('${acc.accountName} (${acc.accountCode})'),
                subtitle: Text(
                  'Inflow: ${acc.totalInflow.toStringAsFixed(2)} • Outflow: ${acc.totalOutflow.toStringAsFixed(2)}',
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      acc.currentBalance.toStringAsFixed(2),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    Text(
                      acc.accountType.toUpperCase(),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
        verticalSpaceMedium,
        Text(
          'Recent Financial Transactions',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        verticalSpaceSmall,
        if (vm.transactions.isEmpty)
          const EmptyStateView(
            title: 'No transactions yet',
            message:
                'Recorded receipts, payments, transfers, and adjustments appear here.',
            icon: Icons.receipt_long_outlined,
          )
        else
          ...vm.transactions.take(5).map(
                (tx) => _TransactionCard(
                  tx: tx,
                  onTap: () => _openTransactionDetail(vm, tx.id),
                ),
              ),
      ],
    );
  }

  Widget _buildAccountsTab(
    BuildContext context,
    CashBankViewModel vm,
    bool canEdit,
  ) {
    final isCompact = AppBreakpoints.isMobile(MediaQuery.sizeOf(context).width);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            SizedBox(
              width: isCompact ? double.infinity : 240,
              child: TextField(
                onChanged: vm.setAccountSearch,
                decoration: const InputDecoration(
                  labelText: 'Search accounts',
                  prefixIcon: Icon(Icons.search, size: 18),
                  isDense: true,
                ),
              ),
            ),
            SizedBox(
              width: isCompact ? double.infinity : 160,
              child: DropdownButtonFormField<String?>(
                initialValue: vm.accountTypeFilter,
                decoration: const InputDecoration(
                  labelText: 'Type',
                  isDense: true,
                ),
                items: const [
                  DropdownMenuItem(value: null, child: Text('All Types')),
                  DropdownMenuItem(value: 'cash', child: Text('Cash')),
                  DropdownMenuItem(value: 'bank', child: Text('Bank')),
                ],
                onChanged: (v) => vm.setAccountFilters(
                  accountType: v,
                  isActive: vm.accountActiveFilter,
                ),
              ),
            ),
            SizedBox(
              width: isCompact ? double.infinity : 160,
              child: DropdownButtonFormField<bool?>(
                initialValue: vm.accountActiveFilter,
                decoration: const InputDecoration(
                  labelText: 'Status',
                  isDense: true,
                ),
                items: const [
                  DropdownMenuItem(value: null, child: Text('All')),
                  DropdownMenuItem(value: true, child: Text('Active')),
                  DropdownMenuItem(value: false, child: Text('Inactive')),
                ],
                onChanged: (v) => vm.setAccountFilters(
                  accountType: vm.accountTypeFilter,
                  isActive: v,
                ),
              ),
            ),
          ],
        ),
        verticalSpaceSmall,
        if (vm.accounts.isEmpty)
          const EmptyStateView(
            title: 'No matching accounts',
            message: 'Adjust filters or create a new cash/bank account.',
            icon: Icons.account_balance_outlined,
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: vm.accounts.length,
            itemBuilder: (context, index) {
              final acc = vm.accounts[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  onTap: () => _openAccountDetail(vm, acc.id),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${acc.accountName} (${acc.accountCode})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Chip(label: Text(acc.typeLabel)),
                      const SizedBox(width: 6),
                      StatusBadge(
                        isActive: acc.isActive,
                        activeLabel: 'ACTIVE',
                        inactiveLabel: 'INACTIVE',
                      ),
                    ],
                  ),
                  subtitle: Text(
                    'Current: ${acc.formattedCurrentBalance} • Opening: ${acc.formattedOpeningBalance}',
                  ),
                  trailing: canEdit
                      ? IconButton(
                          tooltip: 'Edit Account',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _openAccountForm(vm, existing: acc),
                        )
                      : const Icon(Icons.chevron_right),
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _buildTransactionsTab(BuildContext context, CashBankViewModel vm) {
    final isCompact = AppBreakpoints.isMobile(MediaQuery.sizeOf(context).width);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            SizedBox(
              width: isCompact ? double.infinity : 220,
              child: TextField(
                onChanged: vm.setTxSearch,
                decoration: const InputDecoration(
                  labelText: 'Search # / ref / desc',
                  prefixIcon: Icon(Icons.search, size: 18),
                  isDense: true,
                ),
              ),
            ),
            SizedBox(
              width: isCompact ? double.infinity : 170,
              child: DropdownButtonFormField<String?>(
                initialValue: vm.txTypeFilter,
                decoration: const InputDecoration(
                  labelText: 'Type',
                  isDense: true,
                ),
                items: const [
                  DropdownMenuItem(value: null, child: Text('All Types')),
                  DropdownMenuItem(value: 'receipt', child: Text('Receipt')),
                  DropdownMenuItem(value: 'payment', child: Text('Payment')),
                  DropdownMenuItem(value: 'transfer', child: Text('Transfer')),
                  DropdownMenuItem(
                    value: 'opening_balance',
                    child: Text('Opening Balance'),
                  ),
                  DropdownMenuItem(
                    value: 'adjustment_in',
                    child: Text('Adjustment (+)'),
                  ),
                  DropdownMenuItem(
                    value: 'adjustment_out',
                    child: Text('Adjustment (-)'),
                  ),
                  DropdownMenuItem(value: 'reversal', child: Text('Reversal')),
                ],
                onChanged: (v) => vm.setTxFilters(
                  transactionType: v,
                  status: vm.txStatusFilter,
                  financialAccountId: vm.txAccountIdFilter,
                  dateFrom: vm.txDateFrom,
                  dateTo: vm.txDateTo,
                ),
              ),
            ),
            SizedBox(
              width: isCompact ? double.infinity : 150,
              child: DropdownButtonFormField<String?>(
                initialValue: vm.txStatusFilter,
                decoration: const InputDecoration(
                  labelText: 'Status',
                  isDense: true,
                ),
                items: const [
                  DropdownMenuItem(value: null, child: Text('All')),
                  DropdownMenuItem(value: 'posted', child: Text('Posted')),
                  DropdownMenuItem(value: 'reversed', child: Text('Reversed')),
                ],
                onChanged: (v) => vm.setTxFilters(
                  transactionType: vm.txTypeFilter,
                  status: v,
                  financialAccountId: vm.txAccountIdFilter,
                  dateFrom: vm.txDateFrom,
                  dateTo: vm.txDateTo,
                ),
              ),
            ),
          ],
        ),
        verticalSpaceSmall,
        if (vm.transactions.isEmpty)
          const EmptyStateView(
            title: 'No matching transactions',
            message: 'Adjust filters or record a new cash/bank transaction.',
            icon: Icons.receipt_long_outlined,
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: vm.transactions.length,
            itemBuilder: (context, index) {
              final tx = vm.transactions[index];
              return _TransactionCard(
                tx: tx,
                onTap: () => _openTransactionDetail(vm, tx.id),
              );
            },
          ),
        if (vm.txLastPage > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text('Page ${vm.txPage} of ${vm.txLastPage}'),
              IconButton(
                onPressed:
                    vm.txPage > 1 ? () => vm.goToTxPage(vm.txPage - 1) : null,
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                onPressed: vm.txPage < vm.txLastPage
                    ? () => vm.goToTxPage(vm.txPage + 1)
                    : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
      ],
    );
  }
}

class _OverviewCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _OverviewCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            horizontalSpaceSmall,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.bodySmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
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
          ],
        ),
      ),
    );
  }
}

class _TransactionCard extends StatelessWidget {
  final FinancialTransactionModel tx;
  final VoidCallback onTap;

  const _TransactionCard({
    required this.tx,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${tx.transactionNumber} • ${tx.transactionDate}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${tx.typeLabel} • ${tx.accountSummary}',
                      style: theme.textTheme.bodySmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if ((tx.description ?? '').isNotEmpty ||
                        (tx.referenceNumber ?? '').isNotEmpty)
                      Text(
                        [
                          if ((tx.description ?? '').isNotEmpty)
                            tx.description!,
                          if ((tx.referenceNumber ?? '').isNotEmpty)
                            'Ref: ${tx.referenceNumber!}',
                        ].join(' • '),
                        style: theme.textTheme.bodySmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              horizontalSpaceSmall,
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    tx.totalAmount.toStringAsFixed(2),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  StatusBadge(
                    isActive: !tx.isReversed,
                    activeLabel: 'POSTED',
                    inactiveLabel: 'REVERSED',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
