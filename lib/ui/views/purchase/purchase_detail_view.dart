import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/purchase/models/purchase_model.dart';
import 'package:dockrent_app/ui/widgets/confirm_delete_dialog.dart';
import 'package:flutter/material.dart';

class PurchaseDetailView extends StatefulWidget {
  final int purchaseId;
  final Future<PurchaseModel> Function(int id) onLoad;
  final Future<void> Function(PurchaseModel purchase) onEdit;
  final Future<String?> Function(PurchaseModel purchase) onReceive;
  final Future<String?> Function(PurchaseModel purchase) onCancel;
  final Future<String?> Function(PurchaseModel purchase) onDelete;

  const PurchaseDetailView({
    super.key,
    required this.purchaseId,
    required this.onLoad,
    required this.onEdit,
    required this.onReceive,
    required this.onCancel,
    required this.onDelete,
  });

  static Future<void> show(
    BuildContext context, {
    required int purchaseId,
    required Future<PurchaseModel> Function(int id) onLoad,
    required Future<void> Function(PurchaseModel purchase) onEdit,
    required Future<String?> Function(PurchaseModel purchase) onReceive,
    required Future<String?> Function(PurchaseModel purchase) onCancel,
    required Future<String?> Function(PurchaseModel purchase) onDelete,
  }) async {
    final width = MediaQuery.of(context).size.width;
    final isMobile = AppBreakpoints.isMobile(width);

    if (isMobile) {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => PurchaseDetailView(
          purchaseId: purchaseId,
          onLoad: onLoad,
          onEdit: onEdit,
          onReceive: onReceive,
          onCancel: onCancel,
          onDelete: onDelete,
        ),
      );
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820, maxHeight: 840),
          child: PurchaseDetailView(
            purchaseId: purchaseId,
            onLoad: onLoad,
            onEdit: onEdit,
            onReceive: onReceive,
            onCancel: onCancel,
            onDelete: onDelete,
          ),
        ),
      ),
    );
  }

  @override
  State<PurchaseDetailView> createState() => _PurchaseDetailViewState();
}

class _PurchaseDetailViewState extends State<PurchaseDetailView> {
  PurchaseModel? _purchase;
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
      final result = await widget.onLoad(widget.purchaseId);
      if (!mounted) return;
      setState(() {
        _purchase = result;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load purchase details.';
        _isLoading = false;
      });
    }
  }

  Future<void> _handleReceive(PurchaseModel purchase) async {
    final confirmed = await ConfirmDeleteDialog.show(
      context,
      title: 'Receive Purchase',
      message:
          'Receiving "${purchase.purchaseNumber}" will update inventory stock for all items. Continue?',
      confirmLabel: 'Receive',
    );
    if (!confirmed || !mounted) return;

    setState(() => _isActing = true);
    final err = await widget.onReceive(purchase);
    if (!mounted) return;
    setState(() => _isActing = false);

    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Purchase received and stock updated.')),
      );
      await _load();
    }
  }

  Future<void> _handleCancel(PurchaseModel purchase) async {
    final confirmed = await ConfirmDeleteDialog.show(
      context,
      title: 'Cancel Purchase',
      message:
          'Are you sure you want to cancel draft purchase "${purchase.purchaseNumber}"?',
      confirmLabel: 'Cancel Purchase',
    );
    if (!confirmed || !mounted) return;

    setState(() => _isActing = true);
    final err = await widget.onCancel(purchase);
    if (!mounted) return;
    setState(() => _isActing = false);

    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Purchase cancelled.')),
      );
      await _load();
    }
  }

  Future<void> _handleDelete(PurchaseModel purchase) async {
    final confirmed = await ConfirmDeleteDialog.show(
      context,
      title: 'Delete Purchase',
      message:
          'Are you sure you want to delete draft purchase "${purchase.purchaseNumber}"?',
    );
    if (!confirmed || !mounted) return;

    setState(() => _isActing = true);
    final err = await widget.onDelete(purchase);
    if (!mounted) return;
    setState(() => _isActing = false);

    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Purchase deleted.')),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SafeArea(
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
                    _purchase?.purchaseNumber ?? 'Purchase Details',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                if (_purchase != null) ...[
                  _PurchaseStatusChip(purchase: _purchase!),
                  horizontalSpaceSmall,
                ],
                IconButton(
                  onPressed:
                      _isActing ? null : () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            verticalSpaceSmall,
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Column(
                  children: [
                    Text(_error!, style: TextStyle(color: colorScheme.error)),
                    verticalSpaceSmall,
                    OutlinedButton(
                        onPressed: _load, child: const Text('Retry')),
                  ],
                ),
              )
            else if (_purchase != null)
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: 16,
                        runSpacing: 6,
                        children: [
                          Text(
                            'Vendor: ${_purchase!.vendor?.name ?? '#${_purchase!.vendorId}'}',
                          ),
                          Text('Purchase Date: ${_purchase!.purchaseDate}'),
                          if (_purchase!.dueDate != null &&
                              _purchase!.dueDate!.isNotEmpty)
                            Text('Due Date: ${_purchase!.dueDate}'),
                          if (_purchase!.vendorInvoiceNumber != null &&
                              _purchase!.vendorInvoiceNumber!.isNotEmpty)
                            Text(
                              'Vendor Invoice: ${_purchase!.vendorInvoiceNumber}',
                            ),
                          if (_purchase!.createdAt != null)
                            Text(
                              'Created: ${_purchase!.createdAt!.toLocal().toString().split('.').first}',
                            ),
                        ],
                      ),
                      if (_purchase!.notes != null &&
                          _purchase!.notes!.isNotEmpty) ...[
                        verticalSpaceSmall,
                        Text('Notes: ${_purchase!.notes}'),
                      ],
                      verticalSpaceMedium,
                      Text('Items', style: theme.textTheme.titleMedium),
                      verticalSpaceSmall,
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _purchase!.items.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, index) {
                          final item = _purchase!.items[index];
                          final unit = item.product?.unit?.shortName ?? '';
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              item.product?.name ??
                                  item.description ??
                                  'Product #${item.productId}',
                            ),
                            subtitle: Text(
                              'Qty: ${item.formattedQuantity} $unit • Cost: ${item.formattedUnitCost} • Disc: ${item.formattedDiscountAmount} • Tax (${item.formattedTaxRate}%): ${item.formattedTaxAmount}',
                            ),
                            trailing: Text(
                              item.formattedLineTotal,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          );
                        },
                      ),
                      verticalSpaceMedium,
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            children: [
                              _DetailSummaryRow(
                                label: 'Subtotal',
                                value: _purchase!.formattedSubtotal,
                              ),
                              _DetailSummaryRow(
                                label: 'Discount',
                                value: '-${_purchase!.formattedDiscountAmount}',
                              ),
                              _DetailSummaryRow(
                                label: 'Tax Amount',
                                value: _purchase!.formattedTaxAmount,
                              ),
                              _DetailSummaryRow(
                                label: 'Additional Charges',
                                value: _purchase!.formattedAdditionalCharges,
                              ),
                              _DetailSummaryRow(
                                label: 'Round Off',
                                value: _purchase!.formattedRoundOff,
                              ),
                              const Divider(),
                              _DetailSummaryRow(
                                label: 'Grand Total',
                                value: _purchase!.formattedGrandTotal,
                                isBold: true,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_purchase!.isDraft) ...[
                        verticalSpaceMedium,
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.end,
                          children: [
                            OutlinedButton.icon(
                              onPressed: _isActing
                                  ? null
                                  : () async {
                                      await widget.onEdit(_purchase!);
                                      if (mounted) await _load();
                                    },
                              icon: const Icon(Icons.edit_outlined),
                              label: const Text('Edit'),
                            ),
                            FilledButton.icon(
                              onPressed: _isActing
                                  ? null
                                  : () => _handleReceive(_purchase!),
                              icon: const Icon(Icons.inventory_outlined),
                              label: const Text('Receive'),
                            ),
                            OutlinedButton.icon(
                              onPressed: _isActing
                                  ? null
                                  : () => _handleCancel(_purchase!),
                              icon: const Icon(Icons.cancel_outlined),
                              label: const Text('Cancel'),
                            ),
                            TextButton.icon(
                              onPressed: _isActing
                                  ? null
                                  : () => _handleDelete(_purchase!),
                              icon: Icon(
                                Icons.delete_outline,
                                color: colorScheme.error,
                              ),
                              label: Text(
                                'Delete',
                                style: TextStyle(color: colorScheme.error),
                              ),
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

class _DetailSummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;

  const _DetailSummaryRow({
    required this.label,
    required this.value,
    this.isBold = false,
  });

  @override
  Widget build(BuildContext context) {
    final style = isBold
        ? Theme.of(context)
            .textTheme
            .titleMedium
            ?.copyWith(fontWeight: FontWeight.w700)
        : Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }
}

class _PurchaseStatusChip extends StatelessWidget {
  final PurchaseModel purchase;

  const _PurchaseStatusChip({required this.purchase});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final Color bg;
    final Color fg;

    if (purchase.isReceived) {
      bg = colorScheme.primaryContainer;
      fg = colorScheme.onPrimaryContainer;
    } else if (purchase.isCancelled) {
      bg = colorScheme.errorContainer;
      fg = colorScheme.onErrorContainer;
    } else {
      bg = colorScheme.secondaryContainer;
      fg = colorScheme.onSecondaryContainer;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        purchase.statusLabel,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}
