import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/masters/models/tax_rate_model.dart';
import 'package:dockrent_app/ui/views/products/models/product_model.dart';
import 'package:dockrent_app/ui/views/purchase/models/purchase_model.dart';
import 'package:dockrent_app/ui/views/purchase/services/purchase_service.dart';
import 'package:dockrent_app/ui/views/vendors/models/vendor_model.dart';
import 'package:flutter/material.dart';

typedef SavePurchaseCallback = Future<PurchaseModel> Function({
  int? id,
  required int vendorId,
  String? vendorInvoiceNumber,
  required String purchaseDate,
  String? dueDate,
  String? discountType,
  double discountValue,
  double additionalCharges,
  double roundOff,
  String? notes,
  required List<PurchaseItemInput> items,
});

class _PurchaseItemDraft {
  int? productId;
  int? taxRateId;
  final TextEditingController descriptionController;
  final TextEditingController quantityController;
  final TextEditingController unitCostController;
  final TextEditingController discountController;

  _PurchaseItemDraft({
    this.productId,
    this.taxRateId,
    String description = '',
    String quantity = '1',
    String unitCost = '0.00',
    String discount = '0.00',
  })  : descriptionController = TextEditingController(text: description),
        quantityController = TextEditingController(text: quantity),
        unitCostController = TextEditingController(text: unitCost),
        discountController = TextEditingController(text: discount);

  void dispose() {
    descriptionController.dispose();
    quantityController.dispose();
    unitCostController.dispose();
    discountController.dispose();
  }
}

class PurchaseFormView extends StatefulWidget {
  final PurchaseModel? purchase;
  final List<VendorModel> vendors;
  final List<ProductModel> products;
  final List<TaxRateModel> taxRates;
  final SavePurchaseCallback onSave;

  const PurchaseFormView({
    super.key,
    this.purchase,
    required this.vendors,
    required this.products,
    required this.taxRates,
    required this.onSave,
  });

  static Future<bool> show(
    BuildContext context, {
    PurchaseModel? purchase,
    required List<VendorModel> vendors,
    required List<ProductModel> products,
    required List<TaxRateModel> taxRates,
    required SavePurchaseCallback onSave,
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
          child: PurchaseFormView(
            purchase: purchase,
            vendors: vendors,
            products: products,
            taxRates: taxRates,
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
          constraints: const BoxConstraints(maxWidth: 880, maxHeight: 860),
          child: PurchaseFormView(
            purchase: purchase,
            vendors: vendors,
            products: products,
            taxRates: taxRates,
            onSave: onSave,
          ),
        ),
      ),
    );
    return result == true;
  }

  @override
  State<PurchaseFormView> createState() => _PurchaseFormViewState();
}

class _PurchaseFormViewState extends State<PurchaseFormView> {
  late final TextEditingController _invoiceController;
  late final TextEditingController _purchaseDateController;
  late final TextEditingController _dueDateController;
  late final TextEditingController _discountValueController;
  late final TextEditingController _additionalChargesController;
  late final TextEditingController _roundOffController;
  late final TextEditingController _notesController;

  final List<_PurchaseItemDraft> _rows = [];
  int? _vendorId;
  String? _discountType;
  bool _isSaving = false;
  String? _generalError;
  Map<String, String> _fieldErrors = const {};

  bool get _isEditing => widget.purchase != null;

  @override
  void initState() {
    super.initState();
    final p = widget.purchase;
    final now = DateTime.now();
    final today =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    _vendorId = p?.vendorId ??
        (widget.vendors.isNotEmpty ? widget.vendors.first.id : null);
    _invoiceController =
        TextEditingController(text: p?.vendorInvoiceNumber ?? '');
    _purchaseDateController =
        TextEditingController(text: p?.purchaseDate ?? today);
    _dueDateController = TextEditingController(text: p?.dueDate ?? '');
    _discountType = p?.discountType;
    _discountValueController = TextEditingController(
      text: p != null ? p.formattedDiscountValue : '0.00',
    );
    _additionalChargesController = TextEditingController(
      text: p != null ? p.formattedAdditionalCharges : '0.00',
    );
    _roundOffController = TextEditingController(
      text: p != null ? p.formattedRoundOff : '0.00',
    );
    _notesController = TextEditingController(text: p?.notes ?? '');

    if (p != null && p.items.isNotEmpty) {
      for (final item in p.items) {
        _rows.add(
          _PurchaseItemDraft(
            productId: item.productId,
            taxRateId: item.taxRateId,
            description: item.description ?? '',
            quantity: item.quantity.toString(),
            unitCost: item.formattedUnitCost,
            discount: item.formattedDiscountAmount,
          ),
        );
      }
    } else {
      final firstProduct =
          widget.products.isNotEmpty ? widget.products.first : null;
      _rows.add(
        _PurchaseItemDraft(
          productId: firstProduct?.id,
          taxRateId: firstProduct?.taxRateId,
          description: firstProduct?.name ?? '',
          unitCost: firstProduct?.formattedPurchasePrice ?? '0.00',
        ),
      );
    }
  }

  @override
  void dispose() {
    _invoiceController.dispose();
    _purchaseDateController.dispose();
    _dueDateController.dispose();
    _discountValueController.dispose();
    _additionalChargesController.dispose();
    _roundOffController.dispose();
    _notesController.dispose();
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  ProductModel? _findProduct(int? id) {
    if (id == null) return null;
    for (final p in widget.products) {
      if (p.id == id) return p;
    }
    return null;
  }

  TaxRateModel? _findTaxRate(int? id) {
    if (id == null) return null;
    for (final t in widget.taxRates) {
      if (t.id == id) return t;
    }
    return null;
  }

  double _parseDouble(String raw, [double fallback = 0.0]) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return fallback;
    return double.tryParse(trimmed) ?? fallback;
  }

  double _lineTaxable(_PurchaseItemDraft row) {
    final qty = _parseDouble(row.quantityController.text);
    final cost = _parseDouble(row.unitCostController.text);
    final disc = _parseDouble(row.discountController.text);
    final gross = qty * cost;
    return gross > disc ? gross - disc : 0.0;
  }

  double _lineTax(_PurchaseItemDraft row) {
    final rate = _findTaxRate(row.taxRateId)?.rate ?? 0.0;
    return _lineTaxable(row) * (rate / 100.0);
  }

  double _lineTotal(_PurchaseItemDraft row) =>
      _lineTaxable(row) + _lineTax(row);

  double get _estimatedSubtotal {
    var sum = 0.0;
    for (final row in _rows) {
      sum += _lineTaxable(row);
    }
    return sum;
  }

  double get _estimatedTax {
    var sum = 0.0;
    for (final row in _rows) {
      sum += _lineTax(row);
    }
    return sum;
  }

  double get _estimatedDiscountAmount {
    final sub = _estimatedSubtotal;
    final val = _parseDouble(_discountValueController.text);
    if (_discountType == 'percentage') {
      return sub * (val / 100.0);
    }
    if (_discountType == 'fixed') {
      return val;
    }
    return 0.0;
  }

  double get _estimatedGrandTotal {
    final total = _estimatedSubtotal -
        _estimatedDiscountAmount +
        _estimatedTax +
        _parseDouble(_additionalChargesController.text) +
        _parseDouble(_roundOffController.text);
    return total < 0 ? 0.0 : total;
  }

  void _addRow() {
    final usedIds = _rows.map((r) => r.productId).whereType<int>().toSet();
    final unused =
        widget.products.where((p) => !usedIds.contains(p.id)).toList();
    final next = unused.isNotEmpty ? unused.first : null;
    setState(() {
      _rows.add(
        _PurchaseItemDraft(
          productId: next?.id,
          taxRateId: next?.taxRateId,
          description: next?.name ?? '',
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
    if (_vendorId == null) {
      clientErrors['vendor_id'] = 'Vendor is required.';
    }
    final purchaseDate = _purchaseDateController.text.trim();
    if (purchaseDate.isEmpty) {
      clientErrors['purchase_date'] = 'Purchase date is required.';
    }

    final seenProducts = <int>{};
    final items = <PurchaseItemInput>[];

    for (var i = 0; i < _rows.length; i++) {
      final row = _rows[i];
      final product = _findProduct(row.productId);
      if (product == null) {
        clientErrors['items.$i.product_id'] = 'Select a tracked product.';
        continue;
      }
      if (!product.trackInventory || product.productType != 'product') {
        clientErrors['items.$i.product_id'] =
            'Only inventory-tracked products are allowed.';
        continue;
      }
      if (!seenProducts.add(product.id)) {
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

      final unitCost = double.tryParse(row.unitCostController.text.trim());
      if (unitCost == null || unitCost < 0) {
        clientErrors['items.$i.unit_cost'] = 'Unit cost must be 0 or greater.';
        continue;
      }

      final discountRaw = row.discountController.text.trim();
      final discount = discountRaw.isEmpty ? 0.0 : double.tryParse(discountRaw);
      if (discount == null || discount < 0) {
        clientErrors['items.$i.discount_amount'] =
            'Discount must be 0 or greater.';
        continue;
      }
      if (discount > qty * unitCost) {
        clientErrors['items.$i.discount_amount'] =
            'Discount cannot exceed line gross.';
        continue;
      }

      items.add(
        PurchaseItemInput(
          productId: product.id,
          description: row.descriptionController.text,
          quantity: qty,
          unitCost: unitCost,
          discountAmount: discount,
          taxRateId: row.taxRateId,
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
        id: widget.purchase?.id,
        vendorId: _vendorId!,
        vendorInvoiceNumber: _invoiceController.text,
        purchaseDate: purchaseDate,
        dueDate: _dueDateController.text,
        discountType: _discountType,
        discountValue: _parseDouble(_discountValueController.text),
        additionalCharges: _parseDouble(_additionalChargesController.text),
        roundOff: _parseDouble(_roundOffController.text),
        notes: _notesController.text,
        items: items,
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
        _generalError = 'Failed to save purchase.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Widget _pair(double maxWidth, Widget left, Widget right) {
    if (maxWidth >= 520) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: left),
          horizontalSpaceSmall,
          Expanded(child: right),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [left, verticalSpaceSmall, right],
    );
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
            final maxWidth = constraints.maxWidth;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _isEditing ? 'Edit Purchase' : 'New Purchase',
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
                        Text(
                          'Purchase Information',
                          style: theme.textTheme.titleSmall,
                        ),
                        verticalSpaceSmall,
                        _pair(
                          maxWidth,
                          DropdownButtonFormField<int?>(
                            initialValue: _vendorId,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: 'Vendor *',
                              errorText: _fieldErrors['vendor_id'],
                            ),
                            items: widget.vendors
                                .map(
                                  (v) => DropdownMenuItem<int?>(
                                    value: v.id,
                                    child: Text(
                                      '${v.name} (${v.vendorCode})',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: _isSaving
                                ? null
                                : (v) => setState(() => _vendorId = v),
                          ),
                          TextFormField(
                            controller: _invoiceController,
                            enabled: !_isSaving,
                            decoration: InputDecoration(
                              labelText: 'Vendor Invoice Number',
                              errorText: _fieldErrors['vendor_invoice_number'],
                            ),
                          ),
                        ),
                        verticalSpaceSmall,
                        _pair(
                          maxWidth,
                          TextFormField(
                            controller: _purchaseDateController,
                            enabled: !_isSaving,
                            decoration: InputDecoration(
                              labelText: 'Purchase Date (YYYY-MM-DD) *',
                              errorText: _fieldErrors['purchase_date'],
                            ),
                          ),
                          TextFormField(
                            controller: _dueDateController,
                            enabled: !_isSaving,
                            decoration: InputDecoration(
                              labelText: 'Due Date (YYYY-MM-DD)',
                              errorText: _fieldErrors['due_date'],
                            ),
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
                                'Purchase Items',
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
                          final product = _findProduct(row.productId);
                          final unitLabel = product?.unit?.shortName ?? '';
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
                                          items: widget.products
                                              .map(
                                                (p) => DropdownMenuItem<int?>(
                                                  value: p.id,
                                                  child: Text(
                                                    '${p.name} (${p.productCode})',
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
                                                      row.descriptionController
                                                          .text = p.name;
                                                      row.unitCostController
                                                              .text =
                                                          p.formattedPurchasePrice;
                                                      row.taxRateId =
                                                          p.taxRateId;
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
                                  verticalSpaceSmall,
                                  _pair(
                                    maxWidth,
                                    TextFormField(
                                      controller: row.descriptionController,
                                      enabled: !_isSaving,
                                      decoration: const InputDecoration(
                                        labelText: 'Description',
                                      ),
                                    ),
                                    DropdownButtonFormField<int?>(
                                      initialValue: row.taxRateId,
                                      isExpanded: true,
                                      decoration: InputDecoration(
                                        labelText: 'Tax Rate',
                                        errorText: _fieldErrors[
                                            'items.$index.tax_rate_id'],
                                      ),
                                      items: [
                                        const DropdownMenuItem<int?>(
                                          value: null,
                                          child: Text('No Tax'),
                                        ),
                                        ...widget.taxRates.map(
                                          (t) => DropdownMenuItem<int?>(
                                            value: t.id,
                                            child: Text(
                                              '${t.name} (${t.rate.toStringAsFixed(2)}%)',
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ),
                                      ],
                                      onChanged: _isSaving
                                          ? null
                                          : (v) =>
                                              setState(() => row.taxRateId = v),
                                    ),
                                  ),
                                  verticalSpaceSmall,
                                  _pair(
                                    maxWidth,
                                    TextFormField(
                                      controller: row.quantityController,
                                      enabled: !_isSaving,
                                      onChanged: (_) => setState(() {}),
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                      decoration: InputDecoration(
                                        labelText: unitLabel.isNotEmpty
                                            ? 'Quantity ($unitLabel) *'
                                            : 'Quantity *',
                                        errorText: _fieldErrors[
                                            'items.$index.quantity'],
                                      ),
                                    ),
                                    TextFormField(
                                      controller: row.unitCostController,
                                      enabled: !_isSaving,
                                      onChanged: (_) => setState(() {}),
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                      decoration: InputDecoration(
                                        labelText: 'Unit Cost *',
                                        errorText: _fieldErrors[
                                            'items.$index.unit_cost'],
                                      ),
                                    ),
                                  ),
                                  verticalSpaceSmall,
                                  _pair(
                                    maxWidth,
                                    TextFormField(
                                      controller: row.discountController,
                                      enabled: !_isSaving,
                                      onChanged: (_) => setState(() {}),
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                      decoration: InputDecoration(
                                        labelText: 'Line Discount',
                                        errorText: _fieldErrors[
                                            'items.$index.discount_amount'],
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.only(top: 12),
                                      child: Text(
                                        'Tax: ${_lineTax(row).toStringAsFixed(2)}  •  Line Total: ${_lineTotal(row).toStringAsFixed(2)}',
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                        verticalSpaceSmall,
                        Text(
                          'Charges & Discounts',
                          style: theme.textTheme.titleSmall,
                        ),
                        verticalSpaceSmall,
                        _pair(
                          maxWidth,
                          DropdownButtonFormField<String?>(
                            initialValue: _discountType,
                            decoration: const InputDecoration(
                              labelText: 'Discount Type',
                            ),
                            items: const [
                              DropdownMenuItem<String?>(
                                value: null,
                                child: Text('None'),
                              ),
                              DropdownMenuItem<String?>(
                                value: 'fixed',
                                child: Text('Fixed'),
                              ),
                              DropdownMenuItem<String?>(
                                value: 'percentage',
                                child: Text('Percentage (%)'),
                              ),
                            ],
                            onChanged: _isSaving
                                ? null
                                : (v) => setState(() => _discountType = v),
                          ),
                          TextFormField(
                            controller: _discountValueController,
                            enabled: !_isSaving && _discountType != null,
                            onChanged: (_) => setState(() {}),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Discount Value',
                              errorText: _fieldErrors['discount_value'],
                            ),
                          ),
                        ),
                        verticalSpaceSmall,
                        _pair(
                          maxWidth,
                          TextFormField(
                            controller: _additionalChargesController,
                            enabled: !_isSaving,
                            onChanged: (_) => setState(() {}),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Additional Charges',
                              errorText: _fieldErrors['additional_charges'],
                            ),
                          ),
                          TextFormField(
                            controller: _roundOffController,
                            enabled: !_isSaving,
                            onChanged: (_) => setState(() {}),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                              signed: true,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Round Off',
                              errorText: _fieldErrors['round_off'],
                            ),
                          ),
                        ),
                        verticalSpaceMedium,
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _SummaryRow(
                                  label: 'Estimated Subtotal',
                                  value: _estimatedSubtotal.toStringAsFixed(2),
                                ),
                                _SummaryRow(
                                  label: 'Estimated Discount',
                                  value:
                                      '-${_estimatedDiscountAmount.toStringAsFixed(2)}',
                                ),
                                _SummaryRow(
                                  label: 'Estimated Tax',
                                  value: _estimatedTax.toStringAsFixed(2),
                                ),
                                _SummaryRow(
                                  label: 'Additional Charges',
                                  value: _parseDouble(
                                    _additionalChargesController.text,
                                  ).toStringAsFixed(2),
                                ),
                                _SummaryRow(
                                  label: 'Round Off',
                                  value: _parseDouble(_roundOffController.text)
                                      .toStringAsFixed(2),
                                ),
                                const Divider(),
                                _SummaryRow(
                                  label: 'Estimated Grand Total',
                                  value:
                                      _estimatedGrandTotal.toStringAsFixed(2),
                                  isBold: true,
                                ),
                              ],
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
                          : Text(
                              _isEditing ? 'Save Purchase' : 'Create Draft',
                            ),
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

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;

  const _SummaryRow({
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
