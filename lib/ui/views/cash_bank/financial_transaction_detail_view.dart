import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/cash_bank/models/financial_transaction_model.dart';
import 'package:dockrent_app/ui/widgets/app_dialogs.dart';
import 'package:dockrent_app/ui/widgets/state_views.dart';
import 'package:dockrent_app/ui/widgets/status_badge.dart';
import 'package:flutter/material.dart';

class FinancialTransactionDetailView extends StatefulWidget {
  final int transactionId;
  final bool canReverse;
  final Future<FinancialTransactionModel> Function(int id) onLoad;
  final Future<String?> Function(int id, {String? reason}) onReverse;

  const FinancialTransactionDetailView({
    super.key,
    required this.transactionId,
    required this.canReverse,
    required this.onLoad,
    required this.onReverse,
  });

  @override
  State<FinancialTransactionDetailView> createState() =>
      _FinancialTransactionDetailViewState();
}

class _FinancialTransactionDetailViewState
    extends State<FinancialTransactionDetailView> {
  FinancialTransactionModel? _tx;
  bool _isLoading = true;
  bool _isReversing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final loaded = await widget.onLoad(widget.transactionId);
      if (!mounted) return;
      setState(() => _tx = loaded);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Failed to load transaction details.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _confirmAndReverse() async {
    final tx = _tx;
    if (tx == null || !tx.canReverse || _isReversing) return;

    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AppFormDialog(
        title: 'Reverse Financial Transaction?',
        subtitle: 'Compensating ledger entry',
        icon: Icons.undo_rounded,
        maxWidth: 460,
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Confirm Reversal'),
          ),
        ],
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Reversing ${tx.transactionNumber} (${tx.totalAmount.toStringAsFixed(2)}) will create a compensating reversal entry and restore affected account balances. Posted history cannot be deleted.',
            ),
            verticalSpaceSmall,
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: 'Reversal Reason (optional)',
              ),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) {
      reasonController.dispose();
      return;
    }

    setState(() => _isReversing = true);
    final err = await widget.onReverse(
      tx.id,
      reason: reasonController.text.trim(),
    );
    reasonController.dispose();

    if (!mounted) return;
    setState(() => _isReversing = false);

    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err)),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Transaction reversed successfully.')),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tx = _tx;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 700),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    tx != null
                        ? 'Transaction ${tx.transactionNumber}'
                        : 'Transaction Detail',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            verticalSpaceSmall,
            if (_isLoading)
              const LoadingView(message: 'Loading transaction...')
            else if (_error != null || tx == null)
              ErrorStateView(
                message: _error ?? 'Transaction not found.',
                onRetry: _load,
              )
            else
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Chip(label: Text(tx.typeLabel)),
                          StatusBadge(
                            isActive: !tx.isReversed,
                            activeLabel: 'POSTED',
                            inactiveLabel: 'REVERSED',
                          ),
                        ],
                      ),
                      verticalSpaceSmall,
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _InfoRow('Date', tx.transactionDate),
                              _InfoRow(
                                'Amount',
                                tx.totalAmount.toStringAsFixed(2),
                              ),
                              if (tx.paymentMethodName != null)
                                _InfoRow(
                                    'Payment Method', tx.paymentMethodName!),
                              if (tx.referenceNumber != null &&
                                  tx.referenceNumber!.isNotEmpty)
                                _InfoRow('Reference #', tx.referenceNumber!),
                              if (tx.sourceType != null)
                                _InfoRow(
                                  'Source',
                                  tx.sourceId != null
                                      ? '${tx.sourceType} #${tx.sourceId}'
                                      : tx.sourceType!,
                                ),
                              if (tx.description != null &&
                                  tx.description!.isNotEmpty)
                                _InfoRow('Description', tx.description!),
                              if (tx.notes != null && tx.notes!.isNotEmpty)
                                _InfoRow('Notes', tx.notes!),
                              if (tx.creatorName != null)
                                _InfoRow('Created By', tx.creatorName!),
                              if (tx.reversedByName != null)
                                _InfoRow('Reversed By', tx.reversedByName!),
                              if (tx.reversedAt != null)
                                _InfoRow('Reversed At', tx.reversedAt!),
                              if (tx.reversalTransactionNumber != null)
                                _InfoRow(
                                  'Reversal Txn',
                                  tx.reversalTransactionNumber!,
                                ),
                              if (tx.reversedTransactionNumber != null)
                                _InfoRow(
                                  'Reverses Txn',
                                  tx.reversedTransactionNumber!,
                                ),
                            ],
                          ),
                        ),
                      ),
                      verticalSpaceSmall,
                      Text(
                        'Double-Entry Ledger Lines',
                        style: theme.textTheme.titleSmall,
                      ),
                      verticalSpaceTiny,
                      ...tx.entries.map(
                        (e) => Card(
                          margin: const EdgeInsets.only(bottom: 6),
                          child: ListTile(
                            dense: true,
                            title: Text(
                              e.accountName ??
                                  e.counterpartyAccountCode ??
                                  'Contra',
                            ),
                            subtitle: Text(
                              [
                                e.entrySide.toUpperCase(),
                                if (e.runningBalance != null)
                                  'Bal: ${e.runningBalance!.toStringAsFixed(2)}',
                                if (e.notes != null && e.notes!.isNotEmpty)
                                  e.notes!,
                              ].join(' • '),
                            ),
                            trailing: Text(
                              e.debitAmount > 0
                                  ? 'Dr ${e.debitAmount.toStringAsFixed(2)}'
                                  : 'Cr ${e.creditAmount.toStringAsFixed(2)}',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (widget.canReverse && tx.canReverse) ...[
                        verticalSpaceMedium,
                        Align(
                          alignment: Alignment.centerRight,
                          child: OutlinedButton.icon(
                            onPressed: _isReversing ? null : _confirmAndReverse,
                            icon: const Icon(Icons.undo),
                            label: Text(
                              _isReversing
                                  ? 'Reversing...'
                                  : 'Reverse Transaction',
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
