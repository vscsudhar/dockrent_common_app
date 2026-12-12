import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/dc_challan/challan_print_preview_view.dart';
import 'package:dockrent_app/ui/views/dc_challan/models/delivery_challan_model.dart';
import 'package:dockrent_app/ui/widgets/app_dialogs.dart';
import 'package:dockrent_app/ui/widgets/app_toast.dart';
import 'package:dockrent_app/ui/widgets/confirm_delete_dialog.dart';
import 'package:flutter/material.dart';

class DeliveryChallanDetailView extends StatefulWidget {
  final int challanId;
  final Future<DeliveryChallanModel> Function(int id) onLoad;
  final Future<void> Function(DeliveryChallanModel challan) onEdit;
  final Future<String?> Function(DeliveryChallanModel challan) onDeliver;
  final Future<String?> Function(DeliveryChallanModel challan) onCancel;
  final Future<String?> Function(DeliveryChallanModel challan) onDelete;

  const DeliveryChallanDetailView({
    super.key,
    required this.challanId,
    required this.onLoad,
    required this.onEdit,
    required this.onDeliver,
    required this.onCancel,
    required this.onDelete,
  });

  static Future<void> show(
    BuildContext context, {
    required int challanId,
    required Future<DeliveryChallanModel> Function(int id) onLoad,
    required Future<void> Function(DeliveryChallanModel challan) onEdit,
    required Future<String?> Function(DeliveryChallanModel challan) onDeliver,
    required Future<String?> Function(DeliveryChallanModel challan) onCancel,
    required Future<String?> Function(DeliveryChallanModel challan) onDelete,
  }) async {
    final width = MediaQuery.of(context).size.width;
    final isMobile = AppBreakpoints.isMobile(width);

    if (isMobile) {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => DeliveryChallanDetailView(
          challanId: challanId,
          onLoad: onLoad,
          onEdit: onEdit,
          onDeliver: onDeliver,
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
          constraints: const BoxConstraints(maxWidth: 760, maxHeight: 840),
          child: DeliveryChallanDetailView(
            challanId: challanId,
            onLoad: onLoad,
            onEdit: onEdit,
            onDeliver: onDeliver,
            onCancel: onCancel,
            onDelete: onDelete,
          ),
        ),
      ),
    );
  }

  @override
  State<DeliveryChallanDetailView> createState() =>
      _DeliveryChallanDetailViewState();
}

class _DeliveryChallanDetailViewState extends State<DeliveryChallanDetailView> {
  DeliveryChallanModel? _challan;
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
      final result = await widget.onLoad(widget.challanId);
      if (!mounted) return;
      setState(() {
        _challan = result;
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
        _error = 'Failed to load challan details.';
        _isLoading = false;
      });
    }
  }

  Future<void> _handleDeliver(DeliveryChallanModel challan) async {
    final confirmed = await AppDialogs.warning(
      context,
      title: 'Deliver Challan',
      message:
          'Delivering "${challan.challanNumber}" will deduct the listed quantities from available inventory. This action cannot be undone through challan editing. Continue?',
      confirmLabel: 'Deliver',
    );
    if (!confirmed || !mounted) return;

    setState(() => _isActing = true);
    final err = await widget.onDeliver(challan);
    if (!mounted) return;
    setState(() => _isActing = false);

    if (err != null) {
      AppToast.error(context, err);
    } else {
      AppToast.success(context, 'Challan delivered and stock deducted.');
      await _load();
    }
  }

  Future<void> _handleCancel(DeliveryChallanModel challan) async {
    final confirmed = await AppDialogs.warning(
      context,
      title: 'Cancel Challan',
      message:
          'Are you sure you want to cancel draft challan "${challan.challanNumber}"?',
      confirmLabel: 'Cancel Challan',
    );
    if (!confirmed || !mounted) return;

    setState(() => _isActing = true);
    final err = await widget.onCancel(challan);
    if (!mounted) return;
    setState(() => _isActing = false);

    if (err != null) {
      AppToast.error(context, err);
    } else {
      AppToast.success(context, 'Challan cancelled.');
      await _load();
    }
  }

  Future<void> _handleDelete(DeliveryChallanModel challan) async {
    final confirmed = await ConfirmDeleteDialog.show(
      context,
      title: 'Delete Challan',
      message:
          'Are you sure you want to delete draft challan "${challan.challanNumber}"?',
    );
    if (!confirmed || !mounted) return;

    setState(() => _isActing = true);
    final err = await widget.onDelete(challan);
    if (!mounted) return;
    setState(() => _isActing = false);

    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Challan deleted.')),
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
                    _challan?.challanNumber ?? 'Challan Details',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                if (_challan != null) ...[
                  IconButton(
                    tooltip: 'Printable Challan',
                    onPressed: () => ChallanPrintPreviewView.show(
                      context,
                      challan: _challan!,
                    ),
                    icon: const Icon(Icons.print_outlined),
                  ),
                  _ChallanStatusChip(challan: _challan!),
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
            else if (_challan != null)
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: 16,
                        runSpacing: 6,
                        children: [
                          Text('Type: ${_challan!.recipientTypeLabel}'),
                          Text(
                            'Recipient: ${_challan!.displayRecipientName}',
                          ),
                          if (_challan!.displayRecipientPhone != '—')
                            Text('Phone: ${_challan!.displayRecipientPhone}'),
                          Text('Date: ${_challan!.challanDate}'),
                          if (_challan!.expectedDeliveryDate != null &&
                              _challan!.expectedDeliveryDate!.isNotEmpty)
                            Text(
                              'Expected: ${_challan!.expectedDeliveryDate}',
                            ),
                          if (_challan!.deliveredAt != null)
                            Text(
                              'Delivered: ${_challan!.deliveredAt!.toLocal().toString().split('.').first}',
                            ),
                        ],
                      ),
                      if (_challan!.recipientAddress != null &&
                          _challan!.recipientAddress!.isNotEmpty) ...[
                        verticalSpaceTiny,
                        Text('Address: ${_challan!.recipientAddress}'),
                      ],
                      if (_challan!.notes != null &&
                          _challan!.notes!.isNotEmpty) ...[
                        verticalSpaceTiny,
                        Text('Notes: ${_challan!.notes}'),
                      ],
                      if (_challan!.terms != null &&
                          _challan!.terms!.isNotEmpty) ...[
                        verticalSpaceTiny,
                        Text('Terms: ${_challan!.terms}'),
                      ],
                      verticalSpaceMedium,
                      Text('Items', style: theme.textTheme.titleMedium),
                      verticalSpaceSmall,
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _challan!.items.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, index) {
                          final item = _challan!.items[index];
                          final unit = item.unit?.shortName ?? '';
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              item.product?.name ??
                                  item.description ??
                                  'Product #${item.productId}',
                            ),
                            subtitle: item.description != null &&
                                    item.description!.isNotEmpty
                                ? Text(item.description!)
                                : null,
                            trailing: Text(
                              '${item.formattedQuantity} $unit',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          );
                        },
                      ),
                      if (_challan!.isDraft) ...[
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
                                      await widget.onEdit(_challan!);
                                      if (mounted) await _load();
                                    },
                              icon: const Icon(Icons.edit_outlined),
                              label: const Text('Edit'),
                            ),
                            FilledButton.icon(
                              onPressed: _isActing
                                  ? null
                                  : () => _handleDeliver(_challan!),
                              icon: const Icon(Icons.local_shipping_outlined),
                              label: const Text('Deliver'),
                            ),
                            OutlinedButton.icon(
                              onPressed: _isActing
                                  ? null
                                  : () => _handleCancel(_challan!),
                              icon: const Icon(Icons.cancel_outlined),
                              label: const Text('Cancel'),
                            ),
                            TextButton.icon(
                              onPressed: _isActing
                                  ? null
                                  : () => _handleDelete(_challan!),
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

class _ChallanStatusChip extends StatelessWidget {
  final DeliveryChallanModel challan;

  const _ChallanStatusChip({required this.challan});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final Color bg;
    final Color fg;

    if (challan.isDelivered) {
      bg = colorScheme.primaryContainer;
      fg = colorScheme.onPrimaryContainer;
    } else if (challan.isCancelled) {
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
        challan.statusLabel,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}
