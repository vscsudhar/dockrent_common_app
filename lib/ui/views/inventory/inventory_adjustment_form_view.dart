import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/inventory/models/inventory_adjustment_model.dart';
import 'package:dockrent_app/ui/views/inventory/models/inventory_stock_model.dart';
import 'package:dockrent_app/ui/views/inventory/services/inventory_service.dart';
import 'package:flutter/material.dart';

typedef CreateAdjustmentCallback = Future<InventoryAdjustmentModel> Function({
  required String adjustmentDate,
  required String adjustmentType,
  required String reason,
  String? notes,
  required List<InventoryAdjustmentItemInput> items,
});

class _AdjustmentRowDraft {
  int? productId;
  final TextEditingController quantityController;
  final TextEditingController unitCostController;
  final TextEditingController notesController;

  _AdjustmentRowDraft({
    this.productId,
    String quantity = '',
    String unitCost = '0.00',
  })  : quantityController = TextEditingController(text: quantity),
        unitCostController = TextEditingController(text: unitCost),
        notesController = TextEditingController();

  void dispose() {
    quantityController.dispose();
    unitCostController.dispose();
    notesController.dispose();
  }
}

class InventoryAdjustmentFormView extends StatefulWidget {
  final List<InventoryStockModel> trackedProducts;
  final CreateAdjustmentCallback onSave;

  const InventoryAdjustmentFormView({
    super.key,
    required this.trackedProducts,
    required this.onSave,
  });

  static Future<bool> show(
    BuildContext context, {
    required List<InventoryStockModel> trackedProducts,
    required CreateAdjustmentCallback onSave,
  }) async {
    final width = MediaQuery.of(context).size.width;
    final isMobile = AppBreakpoints.isMobile(width);

    if (isMobile) {
      final result = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (ctx) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: InventoryAdjustmentFormView(
            trackedProducts: trackedProducts,
            onSave: onSave,
          ),
        ),
      );
      return result == true;
    }

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780, maxHeight: 840),
          child: InventoryAdjustmentFormView(
            trackedProducts: trackedProducts,
            onSave: onSave,
          ),
        ),
      ),
    );
    return result == true;
  }

  @override
  State<InventoryAdjustmentFormView> createState() =>
      _InventoryAdjustmentFormViewState();
}

class _InventoryAdjustmentFormViewState
    extends State<InventoryAdjustmentFormView> {
  late final TextEditingController _dateController;
  late final TextEditingController _reasonController;
  late final TextEditingController _notesController;
  final List<_AdjustmentRowDraft> _rows = [];

  String _adjustmentType = 'increase';
  bool _isSaving = false;
  String? _generalError;
  Map<String, String> _fieldErrors = const {};

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final formatted =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    _dateController = TextEditingController(text: formatted);
    _reasonController = TextEditingController();
    _notesController = TextEditingController();

    final defaultProduct =
        widget.trackedProducts.isNotEmpty ? widget.trackedProducts.first : null;
    _rows.add(
      _AdjustmentRowDraft(
        productId: defaultProduct?.id,
        unitCost: defaultProduct?.formattedPurchasePrice ?? '0.00',
      ),
    );
  }

  @override
  void dispose() {
    _dateController.dispose();
    _reasonController.dispose();
    _notesController.dispose();
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  InventoryStockModel? _findProduct(int? id) {
    if (id == null) return null;
    for (final p in widget.trackedProducts) {
      if (p.id == id) return p;
    }
    return null;
  }

  void _addRow() {
    final usedIds = _rows.map((r) => r.productId).whereType<int>().toSet();
    final unused =
        widget.trackedProducts.where((p) => !usedIds.contains(p.id)).toList();
    final next = unused.isNotEmpty ? unused.first : null;

    setState(() {
      _rows.add(
        _AdjustmentRowDraft(
          productId: next?.id,
          unitCost: next?.formattedPurchasePrice ?? '0.00',
        ),
      );
    });
  }

  void _removeRow(int index) {
    if (_rows.length <= 1) return;
    setState(() {
      final removed = _rows.removeAt(index);
      removed.dispose();
    });
  }

  Future<void> _submit() async {
    if (_isSaving) return;

    final clientErrors = <String, String>{};
    final date = _dateController.text.trim();
    if (date.isEmpty) {
      clientErrors['adjustment_date'] = 'Adjustment date is required.';
    }
    final reason = _reasonController.text.trim();
    if (reason.isEmpty) {
      clientErrors['reason'] = 'Reason is required.';
    }

    final seenProductIds = <int>{};
    final itemInputs = <InventoryAdjustmentItemInput>[];

    for (var i = 0; i < _rows.length; i++) {
      final row = _rows[i];
      final product = _findProduct(row.productId);
      if (product == null) {
        clientErrors['items.$i.product_id'] = 'Select a tracked product.';
        continue;
      }

      if (!seenProductIds.add(product.id)) {
        clientErrors['items.$i.product_id'] = 'Duplicate product row.';
        continue;
      }

      final qty = double.tryParse(row.quantityController.text.trim());
      if (qty == null || qty <= 0) {
        clientErrors['items.$i.quantity'] = 'Quantity must be greater than 0.';
        continue;
      }

      final allowDecimal = product.unit?.allowDecimal ?? true;
      if (!allowDecimal && (qty - qty.round()).abs() > 0.0001) {
        clientErrors['items.$i.quantity'] =
            'Unit ${product.unit?.name ?? ''} does not allow decimals.';
        continue;
      }

      if (_adjustmentType == 'decrease' && qty > product.currentStock) {
        clientErrors['items.$i.quantity'] =
            'Exceeds available stock (${product.formattedCurrentStock}).';
        continue;
      }

      final unitCostRaw = row.unitCostController.text.trim();
      final unitCost = unitCostRaw.isEmpty ? 0.0 : double.tryParse(unitCostRaw);
      if (unitCost == null || unitCost < 0) {
        clientErrors['items.$i.unit_cost'] = 'Unit cost must be 0 or greater.';
        continue;
      }

      itemInputs.add(
        InventoryAdjustmentItemInput(
          productId: product.id,
          quantity: qty,
          unitCost: unitCost,
          notes: row.notesController.text,
        ),
      );
    }

    if (clientErrors.isNotEmpty) {
      setState(() {
        _fieldErrors = clientErrors;
        _generalError = null;
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _generalError = null;
      _fieldErrors = const {};
    });

    try {
      await widget.onSave(
        adjustmentDate: date,
        adjustmentType: _adjustmentType,
        reason: reason,
        notes: _notesController.text,
        items: itemInputs,
      );
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      final mapped = <String, String>{};
      for (final entry in e.errors.entries) {
        if (entry.value.isNotEmpty) {
          mapped[entry.key] = entry.value.first;
        }
      }
      setState(() {
        _fieldErrors = mapped;
        if (mapped.isEmpty || e.statusCode != 422) {
          _generalError = e.message;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _generalError = 'Failed to create inventory adjustment.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isMobile = AppBreakpoints.isMobile(constraints.maxWidth);
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'New Stock Adjustment',
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      onPressed: _isSaving
                          ? null
                          : () => Navigator.of(context).pop(false),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                verticalSpaceSmall,
                if (_generalError != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _generalError!,
                      style: TextStyle(color: colorScheme.onErrorContainer),
                    ),
                  ),
                  verticalSpaceSmall,
                ],
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (isMobile) ...[
                          TextFormField(
                            controller: _dateController,
                            enabled: !_isSaving,
                            decoration: InputDecoration(
                              labelText: 'Adjustment Date (YYYY-MM-DD) *',
                              errorText: _fieldErrors['adjustment_date'],
                            ),
                          ),
                          verticalSpaceSmall,
                          DropdownButtonFormField<String>(
                            initialValue: _adjustmentType,
                            decoration: InputDecoration(
                              labelText: 'Adjustment Type *',
                              errorText: _fieldErrors['adjustment_type'],
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'increase',
                                child: Text('Increase'),
                              ),
                              DropdownMenuItem(
                                value: 'decrease',
                                child: Text('Decrease'),
                              ),
                            ],
                            onChanged: _isSaving
                                ? null
                                : (v) {
                                    if (v != null) {
                                      setState(() => _adjustmentType = v);
                                    }
                                  },
                          ),
                        ] else
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _dateController,
                                  enabled: !_isSaving,
                                  decoration: InputDecoration(
                                    labelText: 'Adjustment Date (YYYY-MM-DD) *',
                                    errorText: _fieldErrors['adjustment_date'],
                                  ),
                                ),
                              ),
                              horizontalSpaceSmall,
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: _adjustmentType,
                                  decoration: InputDecoration(
                                    labelText: 'Adjustment Type *',
                                    errorText: _fieldErrors['adjustment_type'],
                                  ),
                                  items: const [
                                    DropdownMenuItem(
                                      value: 'increase',
                                      child: Text('Increase'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'decrease',
                                      child: Text('Decrease'),
                                    ),
                                  ],
                                  onChanged: _isSaving
                                      ? null
                                      : (v) {
                                          if (v != null) {
                                            setState(() => _adjustmentType = v);
                                          }
                                        },
                                ),
                              ),
                            ],
                          ),
                        verticalSpaceSmall,
                        TextFormField(
                          controller: _reasonController,
                          enabled: !_isSaving,
                          decoration: InputDecoration(
                            labelText: 'Reason *',
                            errorText: _fieldErrors['reason'],
                          ),
                        ),
                        verticalSpaceSmall,
                        TextFormField(
                          controller: _notesController,
                          enabled: !_isSaving,
                          maxLines: 2,
                          decoration: InputDecoration(
                            labelText: 'Notes',
                            errorText: _fieldErrors['notes'],
                          ),
                        ),
                        verticalSpaceMedium,
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Products',
                                style: theme.textTheme.titleSmall,
                              ),
                            ),
                            TextButton.icon(
                              onPressed: _isSaving ? null : _addRow,
                              icon: const Icon(Icons.add, size: 18),
                              label: const Text('Add Item'),
                            ),
                          ],
                        ),
                        verticalSpaceSmall,
                        ...List.generate(_rows.length, (index) {
                          final row = _rows[index];
                          final selectedProduct = _findProduct(row.productId);
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: DropdownButtonFormField<int?>(
                                          initialValue: row.productId,
                                          isExpanded: true,
                                          decoration: InputDecoration(
                                            labelText: 'Product *',
                                            errorText: _fieldErrors[
                                                'items.$index.product_id'],
                                          ),
                                          items: widget.trackedProducts
                                              .map(
                                                (p) => DropdownMenuItem<int?>(
                                                  value: p.id,
                                                  child: Text(
                                                    '${p.name} (${p.productCode}) - Stock: ${p.formattedCurrentStock}',
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              )
                                              .toList(),
                                          onChanged: _isSaving
                                              ? null
                                              : (value) {
                                                  setState(() {
                                                    row.productId = value;
                                                    final p =
                                                        _findProduct(value);
                                                    if (p != null) {
                                                      row.unitCostController
                                                              .text =
                                                          p.formattedPurchasePrice;
                                                    }
                                                  });
                                                },
                                        ),
                                      ),
                                      if (_rows.length > 1)
                                        IconButton(
                                          tooltip: 'Remove Item',
                                          onPressed: _isSaving
                                              ? null
                                              : () => _removeRow(index),
                                          icon: Icon(
                                            Icons.delete_outline,
                                            color: colorScheme.error,
                                          ),
                                        ),
                                    ],
                                  ),
                                  if (selectedProduct != null) ...[
                                    verticalSpaceTiny,
                                    Text(
                                      'Available: ${selectedProduct.formattedCurrentStock} ${selectedProduct.unit?.shortName ?? ''}'
                                      '${(selectedProduct.unit?.allowDecimal ?? true) ? '' : ' (Whole numbers only)'}',
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                  verticalSpaceSmall,
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: TextFormField(
                                          controller: row.quantityController,
                                          enabled: !_isSaving,
                                          keyboardType: const TextInputType
                                              .numberWithOptions(
                                            decimal: true,
                                          ),
                                          decoration: InputDecoration(
                                            labelText: 'Quantity *',
                                            errorText: _fieldErrors[
                                                'items.$index.quantity'],
                                          ),
                                        ),
                                      ),
                                      horizontalSpaceSmall,
                                      Expanded(
                                        child: TextFormField(
                                          controller: row.unitCostController,
                                          enabled: !_isSaving,
                                          keyboardType: const TextInputType
                                              .numberWithOptions(
                                            decimal: true,
                                          ),
                                          decoration: InputDecoration(
                                            labelText: 'Unit Cost',
                                            errorText: _fieldErrors[
                                                'items.$index.unit_cost'],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  verticalSpaceSmall,
                                  TextFormField(
                                    controller: row.notesController,
                                    enabled: !_isSaving,
                                    decoration: const InputDecoration(
                                      labelText: 'Item Notes',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
                verticalSpaceMedium,
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _isSaving
                          ? null
                          : () => Navigator.of(context).pop(false),
                      child: const Text('Cancel'),
                    ),
                    horizontalSpaceSmall,
                    FilledButton(
                      onPressed: _isSaving ? null : _submit,
                      child: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Save Adjustment'),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
