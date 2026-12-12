import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/cash_bank/models/financial_account_model.dart';
import 'package:dockrent_app/ui/views/cash_bank/models/financial_transaction_model.dart';
import 'package:dockrent_app/ui/widgets/state_views.dart';
import 'package:dockrent_app/ui/widgets/status_badge.dart';
import 'package:flutter/material.dart';

class CashBankBookPanel extends StatelessWidget {
  final String title;
  final CashBankLedgerResult? result;
  final bool isLoading;
  final String? errorMessage;
  final List<FinancialAccountModel> filterAccounts;
  final int? selectedAccountId;
  final String? dateFrom;
  final String? dateTo;
  final ValueChanged<int?>? onAccountChanged;
  final void Function(String? from, String? to) onDateRangeChanged;
  final ValueChanged<String>? onSearchChanged;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<int> onTransactionTap;
  final VoidCallback onRetry;

  const CashBankBookPanel({
    super.key,
    required this.title,
    required this.result,
    required this.isLoading,
    this.errorMessage,
    this.filterAccounts = const [],
    this.selectedAccountId,
    this.dateFrom,
    this.dateTo,
    this.onAccountChanged,
    required this.onDateRangeChanged,
    this.onSearchChanged,
    required this.onPageChanged,
    required this.onTransactionTap,
    required this.onRetry,
  });

  Future<void> _pickDate(BuildContext context, bool isFrom) async {
    final current = isFrom ? dateFrom : dateTo;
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
    if (isFrom) {
      onDateRangeChanged(formatted, dateTo);
    } else {
      onDateRangeChanged(dateFrom, formatted);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final summary = result?.summary ?? const CashBankLedgerSummary();
    final entries = result?.entries ?? const [];
    final meta = result?.meta;
    final isCompact = AppBreakpoints.isMobile(MediaQuery.sizeOf(context).width);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (onAccountChanged != null && filterAccounts.isNotEmpty)
              SizedBox(
                width: isCompact ? double.infinity : 240,
                child: DropdownButtonFormField<int?>(
                  initialValue: selectedAccountId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Account',
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('All Accounts'),
                    ),
                    ...filterAccounts.map(
                      (a) => DropdownMenuItem<int?>(
                        value: a.id,
                        child: Text(
                          a.displayLabel,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: onAccountChanged,
                ),
              ),
            OutlinedButton.icon(
              onPressed: () => _pickDate(context, true),
              icon: const Icon(Icons.date_range, size: 16),
              label: Text(
                dateFrom != null && dateFrom!.isNotEmpty
                    ? 'From: $dateFrom'
                    : 'From Date',
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => _pickDate(context, false),
              icon: const Icon(Icons.date_range, size: 16),
              label: Text(
                dateTo != null && dateTo!.isNotEmpty
                    ? 'To: $dateTo'
                    : 'To Date',
              ),
            ),
            if ((dateFrom != null && dateFrom!.isNotEmpty) ||
                (dateTo != null && dateTo!.isNotEmpty))
              TextButton(
                onPressed: () => onDateRangeChanged(null, null),
                child: const Text('Clear Dates'),
              ),
            if (onSearchChanged != null)
              SizedBox(
                width: isCompact ? double.infinity : 220,
                child: TextField(
                  onChanged: onSearchChanged,
                  decoration: const InputDecoration(
                    labelText: 'Search ref / # / desc',
                    prefixIcon: Icon(Icons.search, size: 18),
                    isDense: true,
                  ),
                ),
              ),
          ],
        ),
        verticalSpaceSmall,
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 20,
              runSpacing: 10,
              children: [
                _SummaryMetric(
                  label: 'Opening Balance',
                  value: summary.openingBalance.toStringAsFixed(2),
                ),
                _SummaryMetric(
                  label: 'Total Debit (Inflow)',
                  value: summary.totalDebit.toStringAsFixed(2),
                ),
                _SummaryMetric(
                  label: 'Total Credit (Outflow)',
                  value: summary.totalCredit.toStringAsFixed(2),
                ),
                _SummaryMetric(
                  label: 'Closing Balance',
                  value: summary.closingBalance.toStringAsFixed(2),
                  bold: true,
                ),
              ],
            ),
          ),
        ),
        verticalSpaceSmall,
        if (isLoading && result == null)
          const LoadingView(message: 'Loading ledger entries...')
        else if (errorMessage != null && result == null)
          ErrorStateView(message: errorMessage!, onRetry: onRetry)
        else if (entries.isEmpty)
          EmptyStateView(
            title: 'No $title entries',
            message: 'No posted entries match the selected filters.',
            icon: Icons.menu_book_outlined,
          )
        else ...[
          if (isCompact)
            ...entries.map((entry) => _MobileLedgerCard(
                  entry: entry,
                  onTap: () => onTransactionTap(entry.financialTransactionId),
                ))
          else
            Card(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('Date')),
                    DataColumn(label: Text('Txn #')),
                    DataColumn(label: Text('Account')),
                    DataColumn(label: Text('Description / Ref')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Debit'), numeric: true),
                    DataColumn(label: Text('Credit'), numeric: true),
                    DataColumn(label: Text('Balance'), numeric: true),
                  ],
                  rows: entries.map((entry) {
                    final tx = entry.transaction;
                    return DataRow(
                      onSelectChanged: (_) =>
                          onTransactionTap(entry.financialTransactionId),
                      cells: [
                        DataCell(Text(tx?.transactionDate ?? '-')),
                        DataCell(Text(tx?.transactionNumber ?? '-')),
                        DataCell(Text(entry.accountName ?? '-')),
                        DataCell(
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 240),
                            child: Text(
                              [
                                tx?.description ?? entry.notes ?? '',
                                if (tx?.referenceNumber != null)
                                  'Ref: ${tx!.referenceNumber}',
                              ].where((s) => s.isNotEmpty).join(' • '),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        DataCell(
                          StatusBadge(
                            isActive: tx?.status != 'reversed',
                            activeLabel: 'POSTED',
                            inactiveLabel: 'REVERSED',
                          ),
                        ),
                        DataCell(
                          Text(
                            entry.debitAmount > 0
                                ? entry.debitAmount.toStringAsFixed(2)
                                : '-',
                          ),
                        ),
                        DataCell(
                          Text(
                            entry.creditAmount > 0
                                ? entry.creditAmount.toStringAsFixed(2)
                                : '-',
                          ),
                        ),
                        DataCell(
                          Text(
                            entry.runningBalance != null
                                ? entry.runningBalance!.toStringAsFixed(2)
                                : '-',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
          if (meta != null && meta.lastPage > 1) ...[
            verticalSpaceSmall,
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text('Page ${meta.currentPage} of ${meta.lastPage}'),
                horizontalSpaceSmall,
                IconButton(
                  onPressed: meta.currentPage > 1
                      ? () => onPageChanged(meta.currentPage - 1)
                      : null,
                  icon: const Icon(Icons.chevron_left),
                ),
                IconButton(
                  onPressed: meta.currentPage < meta.lastPage
                      ? () => onPageChanged(meta.currentPage + 1)
                      : null,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ],
        ],
      ],
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;

  const _SummaryMetric({
    required this.label,
    required this.value,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: theme.textTheme.bodySmall),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _MobileLedgerCard extends StatelessWidget {
  final FinancialTransactionEntryModel entry;
  final VoidCallback onTap;

  const _MobileLedgerCard({
    required this.entry,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tx = entry.transaction;
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${tx?.transactionNumber ?? '-'} • ${tx?.transactionDate ?? '-'}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  StatusBadge(
                    isActive: tx?.status != 'reversed',
                    activeLabel: 'POSTED',
                    inactiveLabel: 'REVERSED',
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                entry.accountName ?? '-',
                style: theme.textTheme.bodySmall,
              ),
              if ((tx?.description ?? '').isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(tx!.description!, style: theme.textTheme.bodySmall),
              ],
              const SizedBox(height: 6),
              Wrap(
                spacing: 16,
                runSpacing: 4,
                children: [
                  if (entry.debitAmount > 0)
                    Text('Dr: ${entry.debitAmount.toStringAsFixed(2)}'),
                  if (entry.creditAmount > 0)
                    Text('Cr: ${entry.creditAmount.toStringAsFixed(2)}'),
                  if (entry.runningBalance != null)
                    Text(
                      'Bal: ${entry.runningBalance!.toStringAsFixed(2)}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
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
