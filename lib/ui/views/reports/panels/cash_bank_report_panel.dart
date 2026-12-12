import 'package:dockrent_app/ui/views/cash_bank/models/financial_transaction_model.dart';
import 'package:dockrent_app/ui/views/reports/reports_viewmodel.dart';
import 'package:dockrent_app/ui/views/reports/widgets/report_common_widgets.dart';
import 'package:dockrent_app/ui/widgets/state_views.dart';
import 'package:flutter/material.dart';

class CashBankReportPanel extends StatelessWidget {
  final ReportsViewModel vm;

  const CashBankReportPanel({super.key, required this.vm});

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
          const LoadingView(message: 'Loading cash & bank report...')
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
    const labels = [
      'Summary',
      'Cash Book',
      'Bank Book',
      'Account Ledger',
    ];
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
        return const ReportFilterConfig(showDateRange: true);
      case 1:
      case 2:
        return ReportFilterConfig(
          showDateRange: true,
          showSearch: true,
          searchHint: 'Transaction #, description...',
          financialAccountOptions: vm.financialAccountOptions,
        );
      case 3:
        return ReportFilterConfig(
          showDateRange: true,
          showSearch: true,
          searchHint: 'Transaction #, description...',
          financialAccountOptions: vm.financialAccountOptions,
        );
      default:
        return const ReportFilterConfig();
    }
  }

  Widget _body() {
    switch (vm.subTabIndex) {
      case 0:
        final s = vm.cashBankSummary;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ReportMetricGrid(
              cards: [
                ReportMetricCard(
                  label: 'Total Cash Balance',
                  value: formatInr(s.totalCashBalance.toStringAsFixed(2)),
                ),
                ReportMetricCard(
                  label: 'Total Bank Balance',
                  value: formatInr(s.totalBankBalance.toStringAsFixed(2)),
                ),
                ReportMetricCard(
                  label: 'Combined Balance',
                  value: formatInr(s.totalBalance.toStringAsFixed(2)),
                  subtitle: '${s.activeAccountCount} active accounts',
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (s.accounts.isEmpty)
              const EmptyStateView(title: 'No financial accounts found')
            else
              ReportResponsiveTable(
                columns: const [
                  ReportTableColumn('Account'),
                  ReportTableColumn('Type'),
                  ReportTableColumn('Opening', numeric: true),
                  ReportTableColumn('Receipts / In', numeric: true),
                  ReportTableColumn('Payments / Out', numeric: true),
                  ReportTableColumn('Closing', numeric: true),
                  ReportTableColumn('Current', numeric: true),
                ],
                rows: s.accounts
                    .map(
                      (a) => [
                        Text('${a.accountName} (${a.accountCode})'),
                        ReportStatusChip(status: a.accountType),
                        Text(formatInr(a.openingBalance.toStringAsFixed(2))),
                        Text(formatInr(a.totalInflow.toStringAsFixed(2))),
                        Text(formatInr(a.totalOutflow.toStringAsFixed(2))),
                        Text(formatInr(a.closingBalance.toStringAsFixed(2))),
                        Text(formatInr(a.currentBalance.toStringAsFixed(2))),
                      ],
                    )
                    .toList(),
                mobileCardBuilder: (_, i) {
                  final a = s.accounts[i];
                  return ReportMobileRecordCard(
                    title: a.accountName,
                    subtitle: a.accountCode,
                    trailing: ReportStatusChip(status: a.accountType),
                    fields: [
                      MapEntry('Opening',
                          formatInr(a.openingBalance.toStringAsFixed(2))),
                      MapEntry('Receipts / In',
                          formatInr(a.totalInflow.toStringAsFixed(2))),
                      MapEntry('Payments / Out',
                          formatInr(a.totalOutflow.toStringAsFixed(2))),
                      MapEntry('Closing',
                          formatInr(a.closingBalance.toStringAsFixed(2))),
                    ],
                  );
                },
              ),
          ],
        );
      case 1:
      case 2:
        return _ledgerResultView(vm.cashBankBook);
      case 3:
        if (vm.financialAccountOptions.isEmpty) {
          return const EmptyStateView(
            title: 'No financial accounts available',
            message: 'Create a cash or bank account to view its ledger.',
          );
        }
        return _ledgerResultView(vm.cashBankLedger);
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _ledgerResultView(CashBankLedgerResult? result) {
    if (result == null) {
      return const EmptyStateView(title: 'Select an account to view ledger');
    }
    final s = result.summary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ReportMetricGrid(
          cards: [
            ReportMetricCard(
              label: 'Opening Balance',
              value: formatInr(s.openingBalance.toStringAsFixed(2)),
            ),
            ReportMetricCard(
              label: 'Receipts / Debit',
              value: formatInr(s.totalDebit.toStringAsFixed(2)),
            ),
            ReportMetricCard(
              label: 'Payments / Credit',
              value: formatInr(s.totalCredit.toStringAsFixed(2)),
            ),
            ReportMetricCard(
              label: 'Closing Balance',
              value: formatInr(s.closingBalance.toStringAsFixed(2)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (result.entries.isEmpty)
          const EmptyStateView(title: 'No ledger entries found')
        else
          Column(
            children: [
              ReportResponsiveTable(
                columns: const [
                  ReportTableColumn('Date'),
                  ReportTableColumn('Txn #'),
                  ReportTableColumn('Type'),
                  ReportTableColumn('Account'),
                  ReportTableColumn('Debit', numeric: true),
                  ReportTableColumn('Credit', numeric: true),
                  ReportTableColumn('Balance', numeric: true),
                ],
                rows: result.entries.map((e) {
                  final tx = e.transaction;
                  return [
                    Text(tx?.transactionDate ?? '-'),
                    Text(tx?.transactionNumber ??
                        '#${e.financialTransactionId}'),
                    ReportStatusChip(
                      status: tx?.status == 'reversed'
                          ? 'reversed'
                          : (tx?.transactionType ?? e.entrySide),
                    ),
                    Text(e.accountName ?? '-'),
                    Text(formatInr(e.debitAmount.toStringAsFixed(2))),
                    Text(formatInr(e.creditAmount.toStringAsFixed(2))),
                    Text(
                      e.runningBalance != null
                          ? formatInr(e.runningBalance!.toStringAsFixed(2))
                          : '-',
                    ),
                  ];
                }).toList(),
                mobileCardBuilder: (_, i) {
                  final e = result.entries[i];
                  final tx = e.transaction;
                  return ReportMobileRecordCard(
                    title:
                        tx?.transactionNumber ?? '#${e.financialTransactionId}',
                    subtitle:
                        '${e.accountName ?? ''} • ${tx?.transactionDate ?? ''}',
                    trailing: ReportStatusChip(
                      status: tx?.status == 'reversed'
                          ? 'reversed'
                          : (tx?.transactionType ?? e.entrySide),
                    ),
                    fields: [
                      MapEntry(
                          'Debit', formatInr(e.debitAmount.toStringAsFixed(2))),
                      MapEntry('Credit',
                          formatInr(e.creditAmount.toStringAsFixed(2))),
                      MapEntry(
                        'Balance',
                        e.runningBalance != null
                            ? formatInr(e.runningBalance!.toStringAsFixed(2))
                            : '-',
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 8),
              ReportPaginationBar(
                meta: result.meta,
                onPageChanged: vm.changePage,
              ),
            ],
          ),
      ],
    );
  }
}
