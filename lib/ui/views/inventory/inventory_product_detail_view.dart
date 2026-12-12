import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/inventory/models/inventory_stock_model.dart';
import 'package:flutter/material.dart';

class InventoryProductDetailView extends StatefulWidget {
  final int productId;
  final Future<InventoryProductDetailModel> Function(int productId) onLoad;

  const InventoryProductDetailView({
    super.key,
    required this.productId,
    required this.onLoad,
  });

  static Future<void> show(
    BuildContext context, {
    required int productId,
    required Future<InventoryProductDetailModel> Function(int productId) onLoad,
  }) async {
    final width = MediaQuery.of(context).size.width;
    final isMobile = AppBreakpoints.isMobile(width);

    if (isMobile) {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => InventoryProductDetailView(
          productId: productId,
          onLoad: onLoad,
        ),
      );
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760, maxHeight: 820),
          child: InventoryProductDetailView(
            productId: productId,
            onLoad: onLoad,
          ),
        ),
      ),
    );
  }

  @override
  State<InventoryProductDetailView> createState() =>
      _InventoryProductDetailViewState();
}

class _InventoryProductDetailViewState
    extends State<InventoryProductDetailView> {
  InventoryProductDetailModel? _detail;
  bool _isLoading = true;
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
      final result = await widget.onLoad(widget.productId);
      if (!mounted) return;
      setState(() {
        _detail = result;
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
        _error = 'Failed to load product stock details.';
        _isLoading = false;
      });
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
                    _detail?.product.name ?? 'Product Stock Details',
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
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Column(
                  children: [
                    Text(
                      _error!,
                      style: TextStyle(color: colorScheme.error),
                    ),
                    verticalSpaceSmall,
                    OutlinedButton(
                      onPressed: _load,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              )
            else if (_detail != null)
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          _DetailStat(
                            label: 'Code',
                            value: _detail!.product.productCode,
                          ),
                          _DetailStat(
                            label: 'Current Stock',
                            value:
                                '${_detail!.currentStock.toStringAsFixed(3)} ${_detail!.product.unit?.shortName ?? ''}',
                          ),
                          _DetailStat(
                            label: 'Minimum Stock',
                            value: _detail!.product.formattedMinimumStock,
                          ),
                          if (_detail!.product.stockValuation != null)
                            _DetailStat(
                              label: 'Valuation',
                              value: _detail!.product.stockValuation!
                                  .toStringAsFixed(2),
                            ),
                        ],
                      ),
                      verticalSpaceMedium,
                      Text(
                        'Recent Stock Movements',
                        style: theme.textTheme.titleMedium,
                      ),
                      verticalSpaceSmall,
                      if (_detail!.recentMovements.isEmpty)
                        const Text('No stock movements recorded yet.')
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _detail!.recentMovements.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final m = _detail!.recentMovements[index];
                            final dateText = m.createdAt != null
                                ? m.createdAt!
                                    .toLocal()
                                    .toString()
                                    .split('.')
                                    .first
                                : '—';
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(m.movementTypeLabel),
                              subtitle: Text(
                                '$dateText • Ref: ${m.referenceLabel}'
                                '${m.notes != null && m.notes!.isNotEmpty ? ' • ${m.notes}' : ''}',
                              ),
                              trailing: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    m.quantityIn > 0
                                        ? '+${m.formattedQuantityIn}'
                                        : '-${m.formattedQuantityOut}',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: m.quantityIn > 0
                                          ? colorScheme.primary
                                          : colorScheme.error,
                                    ),
                                  ),
                                  Text(
                                    'Bal: ${m.formattedBalanceAfter}',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            );
                          },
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

class _DetailStat extends StatelessWidget {
  final String label;
  final String value;

  const _DetailStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
