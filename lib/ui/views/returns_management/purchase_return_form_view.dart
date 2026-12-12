import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/purchase/models/purchase_model.dart';
import 'package:dockrent_app/ui/views/returns_management/models/return_models.dart';
import 'package:flutter/material.dart';

class PurchaseReturnFormView extends StatefulWidget {
  final PurchaseReturnModel? existing;
  final List<PurchaseModel> eligiblePurchases;
  final Future<List<EligibleReturnItemModel>> Function(int purchaseId)
      onLoadEligibleItems;
  final Future<PurchaseReturnModel> Function(Map<String, dynamic> payload)
      onSave;

  const PurchaseReturnFormView({
    super.key,
    this.existing,
    required this.eligiblePurchases,
    required this.onLoadEligibleItems,
    required this.onSave,
  });

  @override
  State<PurchaseReturnFormView> createState() => _PurchaseReturnFormViewState();
}

class _PurchaseReturnFormViewState extends State<PurchaseReturnFormView> {
  final _dateController = TextEditingController();
  final _reasonController = TextEditingController();
  final _notesController = TextEditingController();

  int? _purchaseId;
  List<_PurchaseReturnLineRow> _rows = const [];
  bool _loadingItems = false;
  bool _isSaving = false;
  String? _formError;
  Map<String, String> _fieldErrors = const {};

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _purchaseId = e.purchaseId;
      _dateController.text = e.returnDate;
      _reasonController.text = e.reason ?? '';
      _notesController.text = e.notes ?? '';
      _loadItemsForPurchase(e.purchaseId, existing: e);
    } else {
      _dateController.text = _todayString();
    }
  }

  @override
  void dispose() {
    _dateController.dispose();
    _reasonController.dispose();
    _notesController.dispose();
    for (final r in _rows) {
      r.qtyController.dispose();
    }
    super.dispose();
  }

  String _todayString() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> _loadItemsForPurchase(
    int purchaseId, {
    PurchaseReturnModel? existing,
  }) async {
    setState(() {
      _loadingItems = true;
      _formError = null;
    });

    try {
      final eligible = await widget.onLoadEligibleItems(purchaseId);
      if (!mounted) return;
      for (final r in _rows) {
        r.qtyController.dispose();
      }

      final existingQtyMap = <int, double>{
        if (existing != null)
          for (final item in existing.items)
            item.purchaseItemId: item.returnQuantity,
      };

      setState(() {
        _rows = eligible.map((item) {
          final initQty = existingQtyMap[item.sourceItemId];
          return _PurchaseReturnLineRow(
            item: item,
            initialQty: initQty != null ? initQty.toStringAsFixed(3) : '0',
          );
        }).toList();
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _formError = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _formError = 'Failed to load eligible purchase items.');
    } finally {
      if (mounted) setState(() => _loadingItems = false);
    }
  }

  Future<void> _pickDate() async {
    final initial = DateTime.tryParse(_dateController.text) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _dateController.text =
            '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      });
    }
  }

  double get _estimatedTotal {
    var total = 0.0;
    for (final r in _rows) {
      final qty = double.tryParse(r.qtyController.text.trim()) ?? 0.0;
      if (qty > 0 && r.item.originalQuantity > 0) {
        total += r.item.lineTotal * (qty / r.item.originalQuantity);
      }
    }
    return total;
  }

  Future<void> _submit() async {
    if (_isSaving) return;

    final errors = <String, String>{};
    if (_purchaseId == null) {
      errors['purchase_id'] = 'Select a received purchase.';
    }
    if (_dateController.text.trim().isEmpty) {
      errors['return_date'] = 'Return date is required.';
    }
    if (_reasonController.text.trim().isEmpty) {
      errors['reason'] = 'Return reason is required.';
    }

    final itemPayloads = <Map<String, dynamic>>[];
    for (var i = 0; i < _rows.length; i++) {
      final r = _rows[i];
      final raw = r.qtyController.text.trim();
      final qty = double.tryParse(raw);
      if (qty == null || qty < 0) {
        errors['row_${r.item.sourceItemId}'] = 'Invalid quantity';
        continue;
      }
      if (qty == 0) continue;

      if (!r.item.allowDecimal && (qty - qty.roundToDouble()).abs() > 0.0001) {
        errors['row_${r.item.sourceItemId}'] =
            'Whole numbers only for ${r.item.unitName ?? 'this unit'}.';
        continue;
      }
      if (qty > r.item.remainingQuantity + 0.0001) {
        errors['row_${r.item.sourceItemId}'] =
            'Exceeds remaining (${r.item.remainingQuantity.toStringAsFixed(3)})';
        continue;
      }
      itemPayloads.add({
        'purchase_item_id': r.item.sourceItemId,
        'return_quantity': qty,
      });
    }

    if (itemPayloads.isEmpty && !errors.keys.any((k) => k.startsWith('row_'))) {
      errors['items'] = 'Enter a return quantity for at least one item.';
    }

    if (errors.isNotEmpty) {
      setState(() {
        _fieldErrors = errors;
        _formError = errors['items'] ?? 'Please fix the highlighted fields.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _fieldErrors = const {};
      _formError = null;
    });

    final payload = <String, dynamic>{
      if (!_isEditing) 'purchase_id': _purchaseId,
      'return_date': _dateController.text.trim(),
      'reason': _reasonController.text.trim(),
      if (_notesController.text.trim().isNotEmpty)
        'notes': _notesController.text.trim(),
      'items': itemPayloads,
    };

    try {
      final saved = await widget.onSave(payload);
      if (mounted) Navigator.of(context).pop(saved);
    } on ApiException catch (e) {
      if (!mounted) return;
      final mapped = <String, String>{};
      e.errors.forEach((key, msgs) {
        if (msgs.isEmpty) return;
        mapped[key] = msgs.first;
        final m = RegExp(r'^items\.(\d+)\.').firstMatch(key);
        if (m != null) {
          final idx = int.tryParse(m.group(1) ?? '');
          if (idx != null && idx < itemPayloads.length) {
            mapped['row_${itemPayloads[idx]['purchase_item_id']}'] = msgs.first;
          }
        }
      });
      setState(() {
        _fieldErrors = mapped;
        _formError = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _formError = 'Failed to save purchase return.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 740, maxHeight: 780),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _isEditing ? 'Edit Purchase Return' : 'New Purchase Return',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  onPressed:
                      _isSaving ? null : () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            verticalSpaceSmall,
            if (_formError != null) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _formError!,
                  style: TextStyle(color: colorScheme.onErrorContainer),
                ),
              ),
              verticalSpaceSmall,
            ],
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!_isEditing)
                      DropdownButtonFormField<int?>(
                        initialValue: _purchaseId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Received Purchase *',
                          errorText: _fieldErrors['purchase_id'],
                        ),
                        items: widget.eligiblePurchases
                            .map(
                              (p) => DropdownMenuItem<int?>(
                                value: p.id,
                                child: Text(
                                  '${p.purchaseNumber} (${p.grandTotal.toStringAsFixed(2)})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: _isSaving
                            ? null
                            : (v) {
                                setState(() => _purchaseId = v);
                                if (v != null) _loadItemsForPurchase(v);
                              },
                      )
                    else
                      Text(
                        'Purchase: ${widget.existing!.purchaseNumber} • ${widget.existing!.vendorName}',
                        style: theme.textTheme.titleSmall,
                      ),
                    verticalSpaceSmall,
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _dateController,
                            readOnly: true,
                            onTap: _isSaving ? null : _pickDate,
                            decoration: InputDecoration(
                              labelText: 'Return Date *',
                              suffixIcon:
                                  const Icon(Icons.calendar_today_outlined),
                              errorText: _fieldErrors['return_date'],
                            ),
                          ),
                        ),
                        horizontalSpaceSmall,
                        Expanded(
                          child: TextFormField(
                            controller: _reasonController,
                            enabled: !_isSaving,
                            decoration: InputDecoration(
                              labelText: 'Return Reason *',
                              errorText: _fieldErrors['reason'],
                            ),
                          ),
                        ),
                      ],
                    ),
                    verticalSpaceSmall,
                    TextFormField(
                      controller: _notesController,
                      enabled: !_isSaving,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'Notes (Optional)',
                        errorText: _fieldErrors['notes'],
                      ),
                    ),
                    verticalSpaceMedium,
                    Text(
                      'Eligible Received Purchase Items',
                      style: theme.textTheme.titleSmall,
                    ),
                    verticalSpaceTiny,
                    if (_loadingItems)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_rows.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          'Select a received purchase to load returnable items.',
                        ),
                      )
                    else
                      ..._rows.map(
                        (r) => Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        r.item.description,
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        'Received: ${r.item.originalQuantity.toStringAsFixed(3)} • Returned: ${r.item.returnedQuantity.toStringAsFixed(3)} • Remaining: ${r.item.remainingQuantity.toStringAsFixed(3)}',
                                        style: theme.textTheme.bodySmall,
                                      ),
                                      Text(
                                        'Unit Cost: ${r.item.unitAmount.toStringAsFixed(2)} • Tax: ${r.item.taxPercentage.toStringAsFixed(2)}%',
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                horizontalSpaceSmall,
                                SizedBox(
                                  width: 130,
                                  child: TextFormField(
                                    controller: r.qtyController,
                                    enabled: !_isSaving &&
                                        r.item.remainingQuantity > 0,
                                    onChanged: (_) => setState(() {}),
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                    decoration: InputDecoration(
                                      labelText: 'Return Qty',
                                      isDense: true,
                                      errorText: _fieldErrors[
                                          'row_${r.item.sourceItemId}'],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    verticalSpaceSmall,
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Estimated Return Total: ${_estimatedTotal.toStringAsFixed(2)} (Final amounts calculated by server)',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            verticalSpaceMedium,
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed:
                      _isSaving ? null : () => Navigator.of(context).pop(),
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
                      : Text(
                          _isEditing ? 'Save Draft' : 'Create Draft Return',
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PurchaseReturnLineRow {
  final EligibleReturnItemModel item;
  final TextEditingController qtyController;

  _PurchaseReturnLineRow({required this.item, required String initialQty})
      : qtyController = TextEditingController(text: initialQty);
}
