import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/cash_bank/cash_bank_book_panel.dart';
import 'package:dockrent_app/ui/views/cash_bank/models/financial_account_model.dart';
import 'package:dockrent_app/ui/views/cash_bank/models/financial_transaction_model.dart';
import 'package:dockrent_app/ui/widgets/app_dialogs.dart';
import 'package:dockrent_app/ui/widgets/app_toast.dart';
import 'package:dockrent_app/ui/widgets/state_views.dart';
import 'package:dockrent_app/ui/widgets/status_badge.dart';
import 'package:flutter/material.dart';

class FinancialAccountDetailView extends StatefulWidget {
  final int accountId;
  final bool canEdit;
  final Future<FinancialAccountModel> Function(int id) onLoadAccount;
  final Future<CashBankLedgerResult> Function(
    int accountId, {
    String? dateFrom,
    String? dateTo,
    String? search,
    int page,
  }) onLoadLedger;
  final Future<FinancialAccountModel> Function(
    int accountId, {
    required double openingBalance,
    required String openingBalanceDate,
    String? notes,
  }) onSetOpeningBalance;
  final Future<String?> Function(FinancialAccountModel account) onToggleStatus;
  final ValueChanged<int> onTransactionTap;

  const FinancialAccountDetailView({
    super.key,
    required this.accountId,
    required this.canEdit,
    required this.onLoadAccount,
    required this.onLoadLedger,
    required this.onSetOpeningBalance,
    required this.onToggleStatus,
    required this.onTransactionTap,
  });

  @override
  State<FinancialAccountDetailView> createState() =>
      _FinancialAccountDetailViewState();
}

class _FinancialAccountDetailViewState
    extends State<FinancialAccountDetailView> {
  FinancialAccountModel? _account;
  CashBankLedgerResult? _ledger;
  bool _isLoading = true;
  String? _error;

  String? _dateFrom;
  String? _dateTo;
  String _search = '';
  int _page = 1;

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
      final results = await Future.wait([
        widget.onLoadAccount(widget.accountId),
        widget.onLoadLedger(
          widget.accountId,
          dateFrom: _dateFrom,
          dateTo: _dateTo,
          search: _search,
          page: _page,
        ),
      ]);
      if (!mounted) return;
      setState(() {
        _account = results[0] as FinancialAccountModel;
        _ledger = results[1] as CashBankLedgerResult;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Failed to load account ledger.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _openOpeningBalanceDialog() async {
    final account = _account;
    if (account == null) return;

    final amountCtrl = TextEditingController(
      text: account.openingBalance.toStringAsFixed(2),
    );
    final dateCtrl = TextEditingController(
      text: account.openingBalanceDate ?? _todayString(),
    );
    final notesCtrl = TextEditingController();
    String? dialogError;
    bool saving = false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Opening Balance'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Current Opening Balance: ${account.formattedOpeningBalance}',
                    style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  verticalSpaceTiny,
                  const Text(
                    'Updating an existing opening balance creates a reversal entry for the previous opening balance and posts the corrected opening balance.',
                  ),
                  verticalSpaceSmall,
                  if (dialogError != null) ...[
                    Text(
                      dialogError!,
                      style: TextStyle(
                        color: Theme.of(ctx).colorScheme.error,
                      ),
                    ),
                    verticalSpaceSmall,
                  ],
                  TextField(
                    controller: amountCtrl,
                    enabled: !saving,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Opening Balance Amount *',
                    ),
                  ),
                  verticalSpaceSmall,
                  TextField(
                    controller: dateCtrl,
                    enabled: !saving,
                    decoration: const InputDecoration(
                      labelText: 'Opening Balance Date (YYYY-MM-DD) *',
                    ),
                  ),
                  verticalSpaceSmall,
                  TextField(
                    controller: notesCtrl,
                    enabled: !saving,
                    decoration: const InputDecoration(
                      labelText: 'Reason / Notes',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      final val = double.tryParse(amountCtrl.text.trim());
                      if (val == null) {
                        setDialogState(
                          () => dialogError = 'Enter a valid numeric amount.',
                        );
                        return;
                      }
                      if (dateCtrl.text.trim().isEmpty) {
                        setDialogState(
                          () => dialogError = 'Opening date is required.',
                        );
                        return;
                      }
                      setDialogState(() {
                        saving = true;
                        dialogError = null;
                      });
                      try {
                        await widget.onSetOpeningBalance(
                          account.id,
                          openingBalance: val,
                          openingBalanceDate: dateCtrl.text.trim(),
                          notes: notesCtrl.text.trim(),
                        );
                        if (ctx.mounted) Navigator.of(ctx).pop(true);
                      } on ApiException catch (e) {
                        setDialogState(() {
                          saving = false;
                          dialogError = e.message;
                        });
                      } catch (_) {
                        setDialogState(() {
                          saving = false;
                          dialogError = 'Failed to update opening balance.';
                        });
                      }
                    },
              child: Text(saving ? 'Saving...' : 'Confirm & Save'),
            ),
          ],
        ),
      ),
    );

    amountCtrl.dispose();
    dateCtrl.dispose();
    notesCtrl.dispose();

    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Opening balance updated.')),
      );
      await _load();
    }
  }

  Future<void> _confirmToggleStatus() async {
    final account = _account;
    if (account == null) return;
    final action = account.isActive ? 'Deactivate' : 'Activate';

    final confirmed = await AppDialogs.warning(
      context,
      title: '$action Account?',
      message: account.isActive
          ? 'Deactivating ${account.accountName} prevents new postings to it while preserving historical ledger entries.'
          : 'Reactivate ${account.accountName} for new postings?',
      confirmLabel: action,
    );

    if (!confirmed || !mounted) return;
    final err = await widget.onToggleStatus(account);
    if (!mounted) return;
    if (err != null) {
      AppToast.error(context, err);
      return;
    }
    await _load();
  }

  String _todayString() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final account = _account;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 960, maxHeight: 760),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    account != null
                        ? '${account.accountName} (${account.accountCode})'
                        : 'Account Ledger',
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
            if (_isLoading && account == null)
              const Expanded(
                child: LoadingView(message: 'Loading account ledger...'),
              )
            else if (_error != null && account == null)
              Expanded(
                child: ErrorStateView(message: _error!, onRetry: _load),
              )
            else if (account != null)
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Wrap(
                            spacing: 20,
                            runSpacing: 12,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Current Balance',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  Text(
                                    account.formattedCurrentBalance,
                                    style: theme.textTheme.headlineSmall
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Opening Balance',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  Text(
                                    account.formattedOpeningBalance,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                ],
                              ),
                              Chip(label: Text(account.typeLabel)),
                              StatusBadge(
                                isActive: account.isActive,
                                activeLabel: 'ACTIVE',
                                inactiveLabel: 'INACTIVE',
                              ),
                              if (account.isDefault)
                                const Chip(label: Text('DEFAULT')),
                            ],
                          ),
                        ),
                      ),
                      if (account.isBank &&
                          (account.bankName != null ||
                              account.accountNumber != null)) ...[
                        verticalSpaceTiny,
                        Text(
                          [
                            if (account.bankName != null &&
                                account.bankName!.isNotEmpty)
                              'Bank: ${account.bankName}',
                            if (account.accountNumber != null &&
                                account.accountNumber!.isNotEmpty)
                              'A/C: ${account.accountNumber}',
                            if (account.ifscSwift != null &&
                                account.ifscSwift!.isNotEmpty)
                              'IFSC/SWIFT: ${account.ifscSwift}',
                            if (account.branchName != null &&
                                account.branchName!.isNotEmpty)
                              'Branch: ${account.branchName}',
                          ].join(' • '),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                      if (widget.canEdit) ...[
                        verticalSpaceSmall,
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: _openOpeningBalanceDialog,
                              icon: const Icon(Icons.account_balance_wallet),
                              label: const Text('Opening Balance'),
                            ),
                            OutlinedButton.icon(
                              onPressed: _confirmToggleStatus,
                              icon: Icon(
                                account.isActive
                                    ? Icons.pause_circle_outline
                                    : Icons.play_circle_outline,
                              ),
                              label: Text(
                                account.isActive ? 'Deactivate' : 'Activate',
                              ),
                            ),
                          ],
                        ),
                      ],
                      verticalSpaceMedium,
                      Text(
                        'Account Ledger',
                        style: theme.textTheme.titleMedium,
                      ),
                      verticalSpaceSmall,
                      CashBankBookPanel(
                        title: 'Account Ledger',
                        result: _ledger,
                        isLoading: _isLoading,
                        errorMessage: _error,
                        dateFrom: _dateFrom,
                        dateTo: _dateTo,
                        onDateRangeChanged: (from, to) {
                          _dateFrom = from;
                          _dateTo = to;
                          _page = 1;
                          _load();
                        },
                        onSearchChanged: (val) {
                          _search = val;
                          _page = 1;
                          _load();
                        },
                        onPageChanged: (p) {
                          _page = p;
                          _load();
                        },
                        onTransactionTap: widget.onTransactionTap,
                        onRetry: _load,
                      ),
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
