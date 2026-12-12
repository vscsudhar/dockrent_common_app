import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/masters/models/brand_model.dart';
import 'package:dockrent_app/ui/views/masters/models/category_model.dart';
import 'package:dockrent_app/ui/views/masters/models/tax_rate_model.dart';
import 'package:dockrent_app/ui/views/masters/models/unit_model.dart';
import 'package:dockrent_app/ui/views/products/models/product_model.dart';
import 'package:flutter/material.dart';

typedef SaveProductCallback = Future<ProductModel> Function({
  int? id,
  required String productType,
  required String name,
  String? productCode,
  String? barcode,
  String? description,
  int? categoryId,
  int? brandId,
  required int unitId,
  int? taxRateId,
  double purchasePrice,
  double sellingPrice,
  double mrp,
  bool taxInclusive,
  bool trackInventory,
  double minimumStock,
  double openingStock,
  String? notes,
  bool isActive,
});

class ProductFormView extends StatefulWidget {
  final ProductModel? product;
  final List<CategoryModel> categories;
  final List<BrandModel> brands;
  final List<UnitModel> units;
  final List<TaxRateModel> taxRates;
  final SaveProductCallback onSave;

  const ProductFormView({
    super.key,
    required this.categories,
    required this.brands,
    required this.units,
    required this.taxRates,
    required this.onSave,
    this.product,
  });

  static Future<bool> show(
    BuildContext context, {
    ProductModel? product,
    required List<CategoryModel> categories,
    required List<BrandModel> brands,
    required List<UnitModel> units,
    required List<TaxRateModel> taxRates,
    required SaveProductCallback onSave,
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
          child: ProductFormView(
            product: product,
            categories: categories,
            brands: brands,
            units: units,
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
          constraints: const BoxConstraints(maxWidth: 720, maxHeight: 840),
          child: ProductFormView(
            product: product,
            categories: categories,
            brands: brands,
            units: units,
            taxRates: taxRates,
            onSave: onSave,
          ),
        ),
      ),
    );
    return result == true;
  }

  @override
  State<ProductFormView> createState() => _ProductFormViewState();
}

class _ProductFormViewState extends State<ProductFormView> {
  late final TextEditingController _nameController;
  late final TextEditingController _codeController;
  late final TextEditingController _barcodeController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _purchasePriceController;
  late final TextEditingController _sellingPriceController;
  late final TextEditingController _mrpController;
  late final TextEditingController _minimumStockController;
  late final TextEditingController _openingStockController;
  late final TextEditingController _notesController;

  late String _productType;
  int? _categoryId;
  int? _brandId;
  int? _unitId;
  int? _taxRateId;
  late bool _taxInclusive;
  late bool _trackInventory;
  late bool _isActive;
  bool _isSaving = false;

  String? _generalError;
  Map<String, String> _fieldErrors = const {};

  bool get _isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _nameController = TextEditingController(text: p?.name ?? '');
    _codeController = TextEditingController(text: p?.productCode ?? '');
    _barcodeController = TextEditingController(text: p?.barcode ?? '');
    _descriptionController = TextEditingController(text: p?.description ?? '');
    _purchasePriceController = TextEditingController(
      text: p != null ? p.formattedPurchasePrice : '0.00',
    );
    _sellingPriceController = TextEditingController(
      text: p != null ? p.formattedSellingPrice : '0.00',
    );
    _mrpController = TextEditingController(
      text: p != null ? p.formattedMrp : '0.00',
    );
    _minimumStockController = TextEditingController(
      text: p != null ? p.formattedMinimumStock : '0.000',
    );
    _openingStockController = TextEditingController(
      text: p != null ? p.formattedOpeningStock : '0.000',
    );
    _notesController = TextEditingController(text: p?.notes ?? '');

    _productType = p?.productType ?? 'product';
    _categoryId = p?.categoryId;
    _brandId = p?.brandId;
    _unitId =
        p?.unitId ?? (widget.units.isNotEmpty ? widget.units.first.id : null);
    _taxRateId = p?.taxRateId;
    _taxInclusive = p?.taxInclusive ?? false;
    _trackInventory = p?.trackInventory ?? (_productType == 'product');
    _isActive = p?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _barcodeController.dispose();
    _descriptionController.dispose();
    _purchasePriceController.dispose();
    _sellingPriceController.dispose();
    _mrpController.dispose();
    _minimumStockController.dispose();
    _openingStockController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  List<CategoryModel> get _categoryOptions {
    final list = List<CategoryModel>.from(widget.categories);
    final current = widget.product?.category;
    if (current != null && !list.any((c) => c.id == current.id)) {
      list.insert(0, current);
    }
    return list;
  }

  List<BrandModel> get _brandOptions {
    final list = List<BrandModel>.from(widget.brands);
    final current = widget.product?.brand;
    if (current != null && !list.any((b) => b.id == current.id)) {
      list.insert(0, current);
    }
    return list;
  }

  List<UnitModel> get _unitOptions {
    final list = List<UnitModel>.from(widget.units);
    final current = widget.product?.unit;
    if (current != null && !list.any((u) => u.id == current.id)) {
      list.insert(0, current);
    }
    return list;
  }

  List<TaxRateModel> get _taxRateOptions {
    final list = List<TaxRateModel>.from(widget.taxRates);
    final current = widget.product?.taxRate;
    if (current != null && !list.any((t) => t.id == current.id)) {
      list.insert(0, current);
    }
    return list;
  }

  double? _parseNonNegative(String raw, String fieldKey, String label) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 0.0;
    final parsed = double.tryParse(trimmed);
    if (parsed == null || parsed < 0) {
      return null;
    }
    return parsed;
  }

  Future<void> _submit() async {
    if (_isSaving) return;

    final clientErrors = <String, String>{};
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      clientErrors['name'] = 'Product name is required.';
    }

    if (_unitId == null) {
      clientErrors['unit_id'] = 'Unit is required.';
    }

    final purchasePrice = _parseNonNegative(
      _purchasePriceController.text,
      'purchase_price',
      'Purchase price',
    );
    if (purchasePrice == null) {
      clientErrors['purchase_price'] = 'Must be 0 or greater.';
    }

    final sellingPrice = _parseNonNegative(
      _sellingPriceController.text,
      'selling_price',
      'Selling price',
    );
    if (sellingPrice == null) {
      clientErrors['selling_price'] = 'Must be 0 or greater.';
    }

    final mrp = _parseNonNegative(_mrpController.text, 'mrp', 'MRP');
    if (mrp == null) {
      clientErrors['mrp'] = 'Must be 0 or greater.';
    }

    if (sellingPrice != null && mrp != null && mrp > 0 && sellingPrice > mrp) {
      clientErrors['selling_price'] =
          'Selling price cannot exceed MRP when MRP is greater than 0.';
    }

    final minimumStock = _trackInventory
        ? _parseNonNegative(
            _minimumStockController.text,
            'minimum_stock',
            'Minimum stock',
          )
        : 0.0;
    if (minimumStock == null) {
      clientErrors['minimum_stock'] = 'Must be 0 or greater.';
    }

    final openingStock = _trackInventory
        ? _parseNonNegative(
            _openingStockController.text,
            'opening_stock',
            'Opening stock',
          )
        : 0.0;
    if (openingStock == null) {
      clientErrors['opening_stock'] = 'Must be 0 or greater.';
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
        id: widget.product?.id,
        productType: _productType,
        name: name,
        productCode: _isEditing ? null : null,
        barcode: _barcodeController.text,
        description: _descriptionController.text,
        categoryId: _categoryId,
        brandId: _brandId,
        unitId: _unitId!,
        taxRateId: _taxRateId,
        purchasePrice: purchasePrice!,
        sellingPrice: sellingPrice!,
        mrp: mrp!,
        taxInclusive: _taxInclusive,
        trackInventory: _productType == 'service' ? false : _trackInventory,
        minimumStock: _productType == 'service' ? 0.0 : minimumStock!,
        openingStock: _productType == 'service' ? 0.0 : openingStock!,
        notes: _notesController.text,
        isActive: _isActive,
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
        _generalError = 'Failed to save product.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Widget _responsivePair({
    required double maxWidth,
    required Widget left,
    required Widget right,
  }) {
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
      children: [
        left,
        verticalSpaceSmall,
        right,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isService = _productType == 'service';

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
                        _isEditing ? 'Edit Product' : 'Add Product',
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
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                  verticalSpaceSmall,
                ],
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Basic Details',
                            style: theme.textTheme.titleSmall),
                        verticalSpaceSmall,
                        _responsivePair(
                          maxWidth: maxWidth,
                          left: DropdownButtonFormField<String>(
                            initialValue: _productType,
                            decoration: InputDecoration(
                              labelText: 'Product Type *',
                              errorText: _fieldErrors['product_type'],
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'product',
                                child: Text('Product'),
                              ),
                              DropdownMenuItem(
                                value: 'service',
                                child: Text('Service'),
                              ),
                            ],
                            onChanged: _isSaving
                                ? null
                                : (value) {
                                    if (value == null) return;
                                    setState(() {
                                      _productType = value;
                                      if (value == 'service') {
                                        _trackInventory = false;
                                      } else if (!_isEditing) {
                                        _trackInventory = true;
                                      }
                                    });
                                  },
                          ),
                          right: _isEditing
                              ? TextFormField(
                                  controller: _codeController,
                                  readOnly: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Product Code',
                                  ),
                                )
                              : TextFormField(
                                  controller: _barcodeController,
                                  enabled: !_isSaving,
                                  decoration: InputDecoration(
                                    labelText: 'Barcode',
                                    errorText: _fieldErrors['barcode'],
                                  ),
                                ),
                        ),
                        verticalSpaceSmall,
                        TextFormField(
                          controller: _nameController,
                          enabled: !_isSaving,
                          decoration: InputDecoration(
                            labelText: 'Product Name *',
                            errorText: _fieldErrors['name'],
                          ),
                        ),
                        if (_isEditing) ...[
                          verticalSpaceSmall,
                          TextFormField(
                            controller: _barcodeController,
                            enabled: !_isSaving,
                            decoration: InputDecoration(
                              labelText: 'Barcode',
                              errorText: _fieldErrors['barcode'],
                            ),
                          ),
                        ],
                        verticalSpaceSmall,
                        TextFormField(
                          controller: _descriptionController,
                          enabled: !_isSaving,
                          maxLines: 2,
                          decoration: InputDecoration(
                            labelText: 'Description',
                            errorText: _fieldErrors['description'],
                          ),
                        ),
                        verticalSpaceMedium,
                        Text('Classification',
                            style: theme.textTheme.titleSmall),
                        verticalSpaceSmall,
                        _responsivePair(
                          maxWidth: maxWidth,
                          left: DropdownButtonFormField<int?>(
                            initialValue: _categoryId,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: 'Category',
                              errorText: _fieldErrors['category_id'],
                            ),
                            items: [
                              const DropdownMenuItem<int?>(
                                value: null,
                                child: Text('None'),
                              ),
                              ..._categoryOptions.map(
                                (c) => DropdownMenuItem<int?>(
                                  value: c.id,
                                  child: Text(
                                    c.name,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                            onChanged: _isSaving
                                ? null
                                : (value) =>
                                    setState(() => _categoryId = value),
                          ),
                          right: DropdownButtonFormField<int?>(
                            initialValue: _brandId,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: 'Brand',
                              errorText: _fieldErrors['brand_id'],
                            ),
                            items: [
                              const DropdownMenuItem<int?>(
                                value: null,
                                child: Text('None'),
                              ),
                              ..._brandOptions.map(
                                (b) => DropdownMenuItem<int?>(
                                  value: b.id,
                                  child: Text(
                                    b.name,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                            onChanged: _isSaving
                                ? null
                                : (value) => setState(() => _brandId = value),
                          ),
                        ),
                        verticalSpaceSmall,
                        _responsivePair(
                          maxWidth: maxWidth,
                          left: DropdownButtonFormField<int?>(
                            initialValue: _unitId,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: 'Unit *',
                              errorText: _fieldErrors['unit_id'],
                            ),
                            items: _unitOptions
                                .map(
                                  (u) => DropdownMenuItem<int?>(
                                    value: u.id,
                                    child: Text(
                                      '${u.name} (${u.shortName})',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: _isSaving
                                ? null
                                : (value) => setState(() => _unitId = value),
                          ),
                          right: DropdownButtonFormField<int?>(
                            initialValue: _taxRateId,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: 'Tax Rate',
                              errorText: _fieldErrors['tax_rate_id'],
                            ),
                            items: [
                              const DropdownMenuItem<int?>(
                                value: null,
                                child: Text('None'),
                              ),
                              ..._taxRateOptions.map(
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
                                : (value) => setState(() => _taxRateId = value),
                          ),
                        ),
                        verticalSpaceMedium,
                        Text('Pricing', style: theme.textTheme.titleSmall),
                        verticalSpaceSmall,
                        _responsivePair(
                          maxWidth: maxWidth,
                          left: TextFormField(
                            controller: _purchasePriceController,
                            enabled: !_isSaving,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Purchase Price',
                              errorText: _fieldErrors['purchase_price'],
                            ),
                          ),
                          right: TextFormField(
                            controller: _sellingPriceController,
                            enabled: !_isSaving,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Selling Price',
                              errorText: _fieldErrors['selling_price'],
                            ),
                          ),
                        ),
                        verticalSpaceSmall,
                        _responsivePair(
                          maxWidth: maxWidth,
                          left: TextFormField(
                            controller: _mrpController,
                            enabled: !_isSaving,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: 'MRP',
                              errorText: _fieldErrors['mrp'],
                            ),
                          ),
                          right: CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            title: const Text('Tax Inclusive'),
                            value: _taxInclusive,
                            onChanged: _isSaving
                                ? null
                                : (value) => setState(
                                      () => _taxInclusive = value ?? false,
                                    ),
                          ),
                        ),
                        verticalSpaceMedium,
                        Text(
                          'Inventory Configuration',
                          style: theme.textTheme.titleSmall,
                        ),
                        verticalSpaceTiny,
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          title: const Text('Track Inventory'),
                          subtitle: isService
                              ? const Text(
                                  'Inventory tracking is disabled for services.',
                                )
                              : null,
                          value: isService ? false : _trackInventory,
                          onChanged: (_isSaving || isService)
                              ? null
                              : (value) => setState(
                                    () => _trackInventory = value ?? true,
                                  ),
                        ),
                        if (!isService && _trackInventory) ...[
                          verticalSpaceSmall,
                          _responsivePair(
                            maxWidth: maxWidth,
                            left: TextFormField(
                              controller: _minimumStockController,
                              enabled: !_isSaving,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: InputDecoration(
                                labelText: 'Minimum Stock',
                                errorText: _fieldErrors['minimum_stock'],
                              ),
                            ),
                            right: TextFormField(
                              controller: _openingStockController,
                              enabled: !_isSaving,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: InputDecoration(
                                labelText: 'Opening Stock',
                                errorText: _fieldErrors['opening_stock'],
                              ),
                            ),
                          ),
                        ],
                        verticalSpaceMedium,
                        Text('Additional', style: theme.textTheme.titleSmall),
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
                        if (_isEditing) ...[
                          verticalSpaceSmall,
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Active'),
                            value: _isActive,
                            onChanged: _isSaving
                                ? null
                                : (value) => setState(() => _isActive = value),
                          ),
                        ],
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
                              _isEditing ? 'Save Changes' : 'Create Product'),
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
