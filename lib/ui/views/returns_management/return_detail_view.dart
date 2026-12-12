import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/returns_management/models/return_models.dart';
import 'package:dockrent_app/ui/widgets/app_dialogs.dart';
import 'package:dockrent_app/ui/widgets/app_toast.dart';
import 'package:dockrent_app/ui/widgets/state_views.dart';
import 'package:dockrent_app/ui/widgets/status_badge.dart';
import 'package:flutter/material.dart';

class ReturnDetailView extends StatefulWidget {
  final int returnId;
  final bool isSalesReturn;
  final Future<dynamic> Function(int id) onLoad;
  final Future<String?> Function(int id) onProcess;
  final Future<String?> Function(int id) onCancel;
  final Future<String?> Function(int id) onDelete;
  final VoidCallback? onEditDraft;

  const ReturnDetailView({
    super.key,
    required this.returnId,
    required this.isSalesReturn,
    required this.onLoad,
    required this.onProcess,
    required this.onCancel,
    required this.onDelete,
    this.onEditDraft,
  });

  @override
  State<ReturnDetailView> createState() => _ReturnDetailViewState();
}

class _ReturnDetailViewState extends State<ReturnDetailView> {
  dynamic _record;
  bool _isLoading = true;
  bool _isActing = false;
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
      final loaded = await widget.onLoad(widget.returnId);
      if (!mounted) return;
      setState(() => _record = loaded);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Failed to load return details.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _confirmAction({
    required String title,
    required String body,
    required String confirmLabel,
    required Future<String?> Function(int id) action,
    bool popOnSuccess = false,
  }) async {
    if (_isActing) return;
    final ok = await AppDialogs.warning(
      context,
      title: title,
      message: body,
      confirmLabel: confirmLabel,
    );
    if (!ok || !mounted) return;

    setState(() => _isActing = true);
    final err = await action(widget.returnId);
    if (!mounted) return;
    setState(() => _isActing = false);

    if (err != null) {
      AppToast.error(context, err);
      return;
    }

    if (popOnSuccess) {
      Navigator.of(context).pop(true);
    } else {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final SalesReturnModel? sr =
        _record is SalesReturnModel ? _record as SalesReturnModel : null;
    final PurchaseReturnModel? pr =
        _record is PurchaseReturnModel ? _record as PurchaseReturnModel : null;

    final returnNumber = sr?.returnNumber ?? pr?.returnNumber ?? '';
    final status = sr?.status ?? pr?.status ?? 'draft';
    final settlementStatus =
        sr?.settlementStatus ?? pr?.settlementStatus ?? 'pending';
    final sourceRef = sr != null
        ? 'Invoice: ${sr.invoiceNumber}'
        : (pr != null ? 'Purchase: ${pr.purchaseNumber}' : '');
    final partyLabel = sr != null ? 'Customer' : 'Vendor';
    final partyName = sr?.customerName ?? pr?.vendorName ?? '';
    final returnDate = sr?.returnDate ?? pr?.returnDate ?? '';
    final reason = sr?.reason ?? pr?.reason;
    final notes = sr?.notes ?? pr?.notes;
    final subtotal = sr?.subtotal ?? pr?.subtotal ?? 0.0;
    final taxAmount = sr?.taxAmount ?? pr?.taxAmount ?? 0.0;
    final totalAmount = sr?.totalAmount ?? pr?.totalAmount ?? 0.0;
    final creatorName = sr?.creatorName ?? pr?.creatorName;
    final processorName = sr?.processorName ?? pr?.processorName;
    final processedAt = sr?.processedAt ?? pr?.processedAt;
    final cancellerName = sr?.cancellerName ?? pr?.cancellerName;
    final cancelledAt = sr?.cancelledAt ?? pr?.cancelledAt;

    final isDraft = status == 'draft';
    final isProcessed = status == 'processed';
    final isCancelled = status == 'cancelled';

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 740, maxHeight: 760),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _record != null
                        ? '${widget.isSalesReturn ? 'Sales Return' : 'Purchase Return'} $returnNumber'
                        : 'Return Detail',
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
              const Expanded(
                child: LoadingView(message: 'Loading return details...'),
              )
            else if (_error != null || _record == null)
              Expanded(
                child: ErrorStateView(
                  message: _error ?? 'Return not found.',
                  onRetry: _load,
                ),
              )
            else
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusBadge(
                            isActive: isProcessed,
                            activeLabel: 'PROCESSED',
                            inactiveLabel: status.toUpperCase(),
                          ),
                          Chip(
                            label: Text(
                              'Settlement: ${settlementStatus.toUpperCase()}',
                            ),
                          ),
                        ],
                      ),
                      if (settlementStatus == 'pending') ...[
                        verticalSpaceSmall,
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: colorScheme.secondaryContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Financial settlement is pending. Cash/bank refund or credit settlement is deferred.',
                            style: TextStyle(
                              color: colorScheme.onSecondaryContainer,
                            ),
                          ),
                        ),
                      ],
                      verticalSpaceSmall,
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _Row('Source', sourceRef),
                              _Row(partyLabel, partyName),
                              _Row('Return Date', returnDate),
                              if (reason != null && reason.isNotEmpty)
                                _Row('Reason', reason),
                              if (notes != null && notes.isNotEmpty)
                                _Row('Notes', notes),
                              if (creatorName != null)
                                _Row('Created By', creatorName),
                              if (processorName != null)
                                _Row(
                                  'Processed By',
                                  processedAt != null
                                      ? '$processorName ($processedAt)'
                                      : processorName,
                                ),
                              if (cancellerName != null)
                                _Row(
                                  'Cancelled By',
                                  cancelledAt != null
                                      ? '$cancellerName ($cancelledAt)'
                                      : cancellerName,
                                ),
                            ],
                          ),
                        ),
                      ),
                      verticalSpaceSmall,
                      Text('Returned Items', style: theme.textTheme.titleSmall),
                      verticalSpaceTiny,
                      if (sr != null)
                        ...sr.items.map(
                          (item) => Card(
                            margin: const EdgeInsets.only(bottom: 6),
                            child: ListTile(
                              dense: true,
                              title: Text(item.description),
                              subtitle: Text(
                                'Qty: ${item.returnQuantity.toStringAsFixed(3)} of ${item.originalQuantity.toStringAsFixed(3)} • Price: ${item.unitPrice.toStringAsFixed(2)} • Tax: ${item.taxAmount.toStringAsFixed(2)}',
                              ),
                              trailing: Text(
                                item.lineTotal.toStringAsFixed(2),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        )
                      else if (pr != null)
                        ...pr.items.map(
                          (item) => Card(
                            margin: const EdgeInsets.only(bottom: 6),
                            child: ListTile(
                              dense: true,
                              title: Text(item.description),
                              subtitle: Text(
                                'Qty: ${item.returnQuantity.toStringAsFixed(3)} of ${item.originalQuantity.toStringAsFixed(3)} • Cost: ${item.unitCost.toStringAsFixed(2)} • Tax: ${item.taxAmount.toStringAsFixed(2)}',
                              ),
                              trailing: Text(
                                item.lineTotal.toStringAsFixed(2),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      verticalSpaceSmall,
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            children: [
                              _Row('Subtotal', subtotal.toStringAsFixed(2)),
                              _Row('Tax', taxAmount.toStringAsFixed(2)),
                              _Row(
                                'Total Return',
                                totalAmount.toStringAsFixed(2),
                                bold: true,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (!isCancelled) ...[
                        verticalSpaceMedium,
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.end,
                          children: [
                            if (isDraft && widget.onEditDraft != null)
                              OutlinedButton.icon(
                                onPressed: _isActing
                                    ? null
                                    : () {
                                        Navigator.of(context).pop();
                                        widget.onEditDraft!();
                                      },
                                icon: const Icon(Icons.edit_outlined),
                                label: const Text('Edit Draft'),
                              ),
                            if (isDraft)
                              OutlinedButton.icon(
                                onPressed: _isActing
                                    ? null
                                    : () => _confirmAction(
                                          title: 'Delete Draft Return?',
                                          body:
                                              'Delete draft return $returnNumber permanently?',
                                          confirmLabel: 'Delete',
                                          action: widget.onDelete,
                                          popOnSuccess: true,
                                        ),
                                icon: const Icon(Icons.delete_outline),
                                label: const Text('Delete'),
                              ),
                            if (isDraft)
                              FilledButton.icon(
                                onPressed: _isActing
                                    ? null
                                    : () => _confirmAction(
                                          title: 'Process Return?',
                                          body: widget.isSalesReturn
                                              ? 'Processing $returnNumber will restore eligible returned stock in inventory.'
                                              : 'Processing $returnNumber will deduct eligible returned stock from inventory.',
                                          confirmLabel: 'Process Return',
                                          action: widget.onProcess,
                                        ),
                                icon: const Icon(Icons.check_circle_outline),
                                label: const Text('Process Return'),
                              ),
                            if (isDraft || isProcessed)
                              OutlinedButton.icon(
                                onPressed: _isActing
                                    ? null
                                    : () => _confirmAction(
                                          title: 'Cancel Return?',
                                          body: isProcessed
                                              ? 'Cancelling processed return $returnNumber will post compensating inventory movements and mark it cancelled.'
                                              : 'Cancel draft return $returnNumber?',
                                          confirmLabel: 'Confirm Cancel',
                                          action: widget.onCancel,
                                        ),
                                icon: const Icon(Icons.cancel_outlined),
                                label: const Text('Cancel Return'),
                              ),
                          ],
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

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;

  const _Row(this.label, this.value, {this.bold = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
