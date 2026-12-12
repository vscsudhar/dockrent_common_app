import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/billing_pos/models/invoice_model.dart';
import 'package:dockrent_app/ui/views/billing_pos/services/invoice_service.dart';
import 'package:dockrent_app/ui/views/customer/models/customer_model.dart';
import 'package:dockrent_app/ui/views/masters/models/tax_rate_model.dart';
import 'package:dockrent_app/ui/views/masters/models/unit_model.dart';
import 'package:dockrent_app/ui/views/products/models/product_model.dart';
import 'package:flutter/material.dart';

typedef SaveInvoiceCallback = Future<InvoiceModel> Function({
  int? id,
  int? customerId,
  String? customerName,
  String? customerPhone,
  String? customerEmail,
  String? billingAddress,
  String? shippingAddress,
  required String invoiceDate,
  String? dueDate,
  String? invoiceDiscountType,
  double invoiceDiscountValue,
  double roundOff,
  String? notes,
  String? termsAndConditions,
  required List<InvoiceItemInput> items,
});

class _InvoiceItemDraft {
  int? productId;
  int? unitId;
  int? taxRateId;
  final TextEditingController descriptionController;
  final TextEditingController quantityController;
  final TextEditingController unitPriceController;
  final TextEditingController discountController;

  _InvoiceItemDraft({
    this.productId,
    this.unitId,
    this.taxRateId,
    String description = '',
    String quantity = '1',
    String unitPrice = '0.00',
    String discount = '0.00',
  })  : descriptionController = TextEditingController(text: description),
        quantityController = TextEditingController(text: quantity),
        unitPriceController = TextEditingController(text: unitPrice),
        discountController = TextEditingController(text: discount);

  void dispose() {
    descriptionController.dispose();
    quantityController.dispose();
    unitPriceController.dispose();
    discountController.dispose();
  }
}

class InvoiceFormView extends StatefulWidget {
  final InvoiceModel? invoice;
  final List<CustomerModel> customers;
  final List<ProductModel> products;
  final List<UnitModel> units;
  final List<TaxRateModel> taxRates;
  final SaveInvoiceCallback onSave;
  final SaveInvoiceCallback? onSaveAndIssue;

  const InvoiceFormView({
    super.key,
    this.invoice,
    required this.customers,
    required this.products,
    required this.units,
    required this.taxRates,
    required this.onSave,
    this.onSaveAndIssue,
  });

  static Future<bool> show(
    BuildContext context, {
    InvoiceModel? invoice,
    required List<CustomerModel> customers,
    required List<ProductModel> products,
    required List<UnitModel> units,
    required List<TaxRateModel> taxRates,
    required SaveInvoiceCallback onSave,
    SaveInvoiceCallback? onSaveAndIssue,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880, maxHeight: 780),
          child: InvoiceFormView(
            invoice: invoice,
            customers: customers,
            products: products,
            units: units,
            taxRates: taxRates,
            onSave: onSave,
            onSaveAndIssue: onSaveAndIssue,
          ),
        ),
      ),
    );
    return result ?? false;
  }

  @override
  State<InvoiceFormView> createState() => _InvoiceFormViewState();
}

class _InvoiceFormViewState extends State<InvoiceFormView> {
  final _formKey = GlobalKey<FormState>();

  late bool _useRegisteredCustomer;
  int? _customerId;
  String? _discountType;
  late final TextEditingController _customerNameController;
  late final TextEditingController _customerPhoneController;
  late final TextEditingController _customerEmailController;
  late final TextEditingController _billingAddressController;
  late final TextEditingController _shippingAddressController;
  late final TextEditingController _invoiceDateController;
  late final TextEditingController _dueDateController;
  late final TextEditingController _discountValueController;
  late final TextEditingController _roundOffController;
  late final TextEditingController _notesController;
  late final TextEditingController _termsController;

  final List<_InvoiceItemDraft> _rows = [];
  Map<String, String> _fieldErrors = const {};
  String? _formError;
  bool _isSaving = false;

  bool get _isEditing => widget.invoice != null;

  @override
  void initState() {
    super.initState();
    final inv = widget.invoice;
    final today = DateTime.now().toIso8601String().split('T').first;

    _useRegisteredCustomer =
        inv != null ? inv.customerId != null : widget.customers.isNotEmpty;
    _customerId = inv?.customerId;
    _discountType = inv?.invoiceDiscountType;

    _customerNameController = TextEditingController(
      text: inv?.customerName ?? '',
    );
    _customerPhoneController = TextEditingController(
      text: inv?.customerPhone ?? '',
    );
    _customerEmailController = TextEditingController(
      text: inv?.customerEmail ?? '',
    );
    _billingAddressController = TextEditingController(
      text: inv?.billingAddress ?? '',
    );
    _shippingAddressController = TextEditingController(
      text: inv?.shippingAddress ?? '',
    );
    _invoiceDateController = TextEditingController(
      text: inv?.invoiceDate.isNotEmpty == true ? inv!.invoiceDate : today,
    );
    _dueDateController = TextEditingController(text: inv?.dueDate ?? '');
    _discountValueController = TextEditingController(
      text: inv != null ? inv.invoiceDiscountValue.toStringAsFixed(2) : '0.00',
    );
    _roundOffController = TextEditingController(
      text: inv != null ? inv.roundOff.toStringAsFixed(2) : '0.00',
    );
    _notesController = TextEditingController(text: inv?.notes ?? '');
    _termsController = TextEditingController(
      text: inv?.termsAndConditions ?? '',
    );

    if (inv != null && inv.items.isNotEmpty) {
      for (final item in inv.items) {
        _rows.add(
          _InvoiceItemDraft(
            productId: item.productId,
            unitId: item.unitId,
            taxRateId: item.taxRateId,
            description: item.description,
            quantity: item.quantity.toString(),
            unitPrice: item.unitPrice.toStringAsFixed(2),
            discount: item.discountAmount.toStringAsFixed(2),
          ),
        );
      }
    } else {
      final firstProduct =
          widget.products.isNotEmpty ? widget.products.first : null;
      _rows.add(
        _InvoiceItemDraft(
          productId: firstProduct?.id,
          unitId: firstProduct?.unitId,
          taxRateId: firstProduct?.taxRateId,
          description: firstProduct?.name ?? '',
          unitPrice: firstProduct != null
              ? firstProduct.sellingPrice.toStringAsFixed(2)
              : '0.00',
        ),
      );
    }
  }

  @override
  void dispose() {
    _customerNameController.dispose();
    _customerPhoneController.dispose();
    _customerEmailController.dispose();
    _billingAddressController.dispose();
    _shippingAddressController.dispose();
    _invoiceDateController.dispose();
    _dueDateController.dispose();
    _discountValueController.dispose();
    _roundOffController.dispose();
    _notesController.dispose();
    _termsController.dispose();
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  CustomerModel? _findCustomer(int? id) {
    if (id == null) return null;
    for (final c in widget.customers) {
      if (c.id == id) return c;
    }
    return null;
  }

  ProductModel? _findProduct(int? id) {
    if (id == null) return null;
    for (final p in widget.products) {
      if (p.id == id) return p;
    }
    return null;
  }

  UnitModel? _findUnit(int? id) {
    if (id == null) return null;
    for (final u in widget.units) {
      if (u.id == id) return u;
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

  Future<void> _pickDate(TextEditingController controller) async {
    final initial = DateTime.tryParse(controller.text.trim()) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() {
        controller.text = picked.toIso8601String().split('T').first;
      });
    }
  }

  void _addRow() {
    setState(() => _rows.add(_InvoiceItemDraft()));
  }

  void _removeRow(int index) {
    if (_rows.length <= 1) return;
    setState(() {
      final removed = _rows.removeAt(index);
      removed.dispose();
    });
  }

  double _round2(double v) => (v * 100).roundToDouble() / 100;

  Map<String, double> _computeEstimate() {
    double subtotal = 0.0;
    double itemDiscountTotal = 0.0;
    double totalTax = 0.0;

    for (final row in _rows) {
      final qty = double.tryParse(row.quantityController.text.trim()) ?? 0.0;
      final price = double.tryParse(row.unitPriceController.text.trim()) ?? 0.0;
      final disc = double.tryParse(row.discountController.text.trim()) ?? 0.0;
      final gross = _round2(qty * price);
      final clampedDisc = disc.clamp(0.0, gross);
      final taxable = _round2(gross - clampedDisc);
      final taxRate = _findTaxRate(row.taxRateId)?.rate ?? 0.0;
      final lineTax = _round2(taxable * (taxRate / 100));

      subtotal = _round2(subtotal + gross);
      itemDiscountTotal = _round2(itemDiscountTotal + clampedDisc);
      totalTax = _round2(totalTax + lineTax);
    }

    final net = _round2(subtotal - itemDiscountTotal);
    final discValue =
        double.tryParse(_discountValueController.text.trim()) ?? 0.0;
    double invDiscount = 0.0;
    if (_discountType == 'percentage') {
      invDiscount = _round2(net * (discValue.clamp(0.0, 100.0) / 100));
    } else if (_discountType == 'fixed') {
      invDiscount = _round2(discValue.clamp(0.0, net));
    }
    final roundOff = double.tryParse(_roundOffController.text.trim()) ?? 0.0;

    final grandTotal = _round2(
      (net - invDiscount + totalTax + roundOff).clamp(0.0, double.infinity),
    );

    return {
      'subtotal': subtotal,
      'item_discount': itemDiscountTotal,
      'invoice_discount': invDiscount,
      'tax': totalTax,
      'grand_total': grandTotal,
    };
  }

  Future<void> _submit({bool issueImmediately = false}) async {
    final clientErrors = <String, String>{};

    if (_useRegisteredCustomer && _customerId == null) {
      clientErrors['customer_id'] = 'Customer is required.';
    }
    if (!_useRegisteredCustomer &&
        _customerNameController.text.trim().isEmpty) {
      clientErrors['customer_name'] = 'Customer or walk-in name is required.';
    }
    final invoiceDate = _invoiceDateController.text.trim();
    if (invoiceDate.isEmpty) {
      clientErrors['invoice_date'] = 'Invoice date is required.';
    }

    final dueDate = _dueDateController.text.trim();
    if (dueDate.isNotEmpty &&
        invoiceDate.isNotEmpty &&
        dueDate.compareTo(invoiceDate) < 0) {
      clientErrors['due_date'] = 'Due date must be on or after invoice date.';
    }

    final items = <InvoiceItemInput>[];
    double estimatedNet = 0.0;

    for (var i = 0; i < _rows.length; i++) {
      final row = _rows[i];
      final product = _findProduct(row.productId);
      final unit = _findUnit(row.unitId ?? product?.unitId) ?? product?.unit;
      final description = row.descriptionController.text.trim();

      if (product == null && description.isEmpty) {
        clientErrors['items.$i.description'] =
            'Description is required for custom items.';
      }

      final qty = double.tryParse(row.quantityController.text.trim());
      if (qty == null || qty <= 0) {
        clientErrors['items.$i.quantity'] = 'Quantity must be greater than 0.';
      } else if (unit != null &&
          !unit.allowDecimal &&
          (qty - qty.round()).abs() > 0.0001) {
        clientErrors['items.$i.quantity'] =
            'Unit ${unit.name} does not allow decimals.';
      }

      final unitPrice = double.tryParse(row.unitPriceController.text.trim());
      if (unitPrice == null || unitPrice < 0) {
        clientErrors['items.$i.unit_price'] =
            'Unit price must be 0 or greater.';
      }

      final lineDiscount =
          double.tryParse(row.discountController.text.trim()) ?? 0.0;
      if (lineDiscount < 0) {
        clientErrors['items.$i.discount_amount'] =
            'Discount cannot be negative.';
      } else if (qty != null &&
          unitPrice != null &&
          lineDiscount > _round2(qty * unitPrice)) {
        clientErrors['items.$i.discount_amount'] =
            'Discount cannot exceed line gross amount.';
      }

      if (qty != null && unitPrice != null) {
        estimatedNet =
            _round2(estimatedNet + _round2(qty * unitPrice) - lineDiscount);
      }

      items.add(
        InvoiceItemInput(
          productId: row.productId,
          description: description.isNotEmpty ? description : product?.name,
          quantity: qty ?? 0,
          unitId: row.unitId,
          unitPrice: unitPrice ?? 0,
          discountAmount: lineDiscount,
          taxRateId: row.taxRateId,
        ),
      );
    }

    final discountValue =
        double.tryParse(_discountValueController.text.trim()) ?? 0.0;
    if (_discountType != null) {
      if (discountValue < 0) {
        clientErrors['invoice_discount_value'] = 'Discount cannot be negative.';
      } else if (_discountType == 'percentage' && discountValue > 100) {
        clientErrors['invoice_discount_value'] =
            'Percentage discount cannot exceed 100.';
      } else if (_discountType == 'fixed' && discountValue > estimatedNet) {
        clientErrors['invoice_discount_value'] =
            'Fixed discount cannot exceed net subtotal.';
      }
    }

    final roundOff = double.tryParse(_roundOffController.text.trim()) ?? 0.0;

    if (clientErrors.isNotEmpty) {
      setState(() {
        _fieldErrors = clientErrors;
        _formError = 'Please fix the highlighted fields.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _fieldErrors = const {};
      _formError = null;
    });

    try {
      final callback = (issueImmediately && widget.onSaveAndIssue != null)
          ? widget.onSaveAndIssue!
          : widget.onSave;
      await callback(
        id: widget.invoice?.id,
        customerId: _useRegisteredCustomer ? _customerId : null,
        customerName: _customerNameController.text,
        customerPhone: _customerPhoneController.text,
        customerEmail: _customerEmailController.text,
        billingAddress: _billingAddressController.text,
        shippingAddress: _shippingAddressController.text,
        invoiceDate: invoiceDate,
        dueDate: dueDate.isEmpty ? null : dueDate,
        invoiceDiscountType: _discountType,
        invoiceDiscountValue: _discountType == null ? 0.0 : discountValue,
        roundOff: roundOff,
        notes: _notesController.text,
        termsAndConditions: _termsController.text,
        items: items,
      );
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      final mapped = <String, String>{};
      e.errors.forEach((key, messages) {
        if (messages.isNotEmpty) {
          mapped[key] = messages.first;
        }
      });
      setState(() {
        _fieldErrors = mapped;
        _formError = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _formError = 'Failed to save invoice draft.';
      });
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Widget _pair(double maxWidth, Widget first, Widget second) {
    if (AppBreakpoints.isMobile(maxWidth)) {
      return Column(
        children: [
          first,
          verticalSpaceSmall,
          second,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: first),
        horizontalSpaceSmall,
        Expanded(child: second),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final estimate = _computeEstimate();

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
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
                        _isEditing
                            ? 'Edit Invoice ${widget.invoice!.invoiceNumber}'
                            : 'New Invoice (Draft)',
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
                        Text('Customer Details',
                            style: theme.textTheme.titleSmall),
                        verticalSpaceSmall,
                        SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment<bool>(
                              value: true,
                              label: Text('Registered Customer'),
                            ),
                            ButtonSegment<bool>(
                              value: false,
                              label: Text('Walk-in Customer'),
                            ),
                          ],
                          selected: {_useRegisteredCustomer},
                          onSelectionChanged: _isSaving
                              ? null
                              : (selection) {
                                  setState(() {
                                    _useRegisteredCustomer = selection.first;
                                    if (!_useRegisteredCustomer) {
                                      _customerId = null;
                                    }
                                  });
                                },
                        ),
                        verticalSpaceSmall,
                        if (_useRegisteredCustomer) ...[
                          DropdownButtonFormField<int?>(
                            initialValue: _customerId,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: 'Customer *',
                              errorText: _fieldErrors['customer_id'],
                            ),
                            items: widget.customers
                                .map(
                                  (c) => DropdownMenuItem<int?>(
                                    value: c.id,
                                    child: Text(
                                      '${c.name} (${c.customerCode})',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: _isSaving
                                ? null
                                : (value) {
                                    setState(() {
                                      _customerId = value;
                                      final c = _findCustomer(value);
                                      if (c != null) {
                                        _customerNameController.text = c.name;
                                        _customerPhoneController.text =
                                            c.phone ?? '';
                                        _customerEmailController.text =
                                            c.email ?? '';
                                        _billingAddressController.text =
                                            c.billingAddress ?? '';
                                        _shippingAddressController.text =
                                            c.shippingAddress ??
                                                c.billingAddress ??
                                                '';
                                      }
                                    });
                                  },
                          ),
                          verticalSpaceSmall,
                        ],
                        _pair(
                          maxWidth,
                          TextFormField(
                            controller: _customerNameController,
                            enabled: !_isSaving,
                            decoration: InputDecoration(
                              labelText: _useRegisteredCustomer
                                  ? 'Customer Name (Snapshot)'
                                  : 'Customer / Walk-in Name *',
                              errorText: _fieldErrors['customer_name'],
                            ),
                          ),
                          TextFormField(
                            controller: _customerPhoneController,
                            enabled: !_isSaving,
                            decoration: InputDecoration(
                              labelText: 'Phone',
                              errorText: _fieldErrors['customer_phone'],
                            ),
                          ),
                        ),
                        verticalSpaceSmall,
                        TextFormField(
                          controller: _customerEmailController,
                          enabled: !_isSaving,
                          decoration: InputDecoration(
                            labelText: 'Email',
                            errorText: _fieldErrors['customer_email'],
                          ),
                        ),
                        verticalSpaceSmall,
                        _pair(
                          maxWidth,
                          TextFormField(
                            controller: _billingAddressController,
                            enabled: !_isSaving,
                            maxLines: 2,
                            decoration: InputDecoration(
                              labelText: 'Billing Address',
                              errorText: _fieldErrors['billing_address'],
                            ),
                          ),
                          TextFormField(
                            controller: _shippingAddressController,
                            enabled: !_isSaving,
                            maxLines: 2,
                            decoration: InputDecoration(
                              labelText: 'Shipping Address',
                              errorText: _fieldErrors['shipping_address'],
                            ),
                          ),
                        ),
                        verticalSpaceMedium,
                        Text('Invoice Dates',
                            style: theme.textTheme.titleSmall),
                        verticalSpaceSmall,
                        _pair(
                          maxWidth,
                          TextFormField(
                            controller: _invoiceDateController,
                            enabled: !_isSaving,
                            decoration: InputDecoration(
                              labelText: 'Invoice Date (YYYY-MM-DD) *',
                              errorText: _fieldErrors['invoice_date'],
                              suffixIcon: IconButton(
                                onPressed: _isSaving
                                    ? null
                                    : () => _pickDate(_invoiceDateController),
                                icon: const Icon(Icons.calendar_today),
                              ),
                            ),
                          ),
                          TextFormField(
                            controller: _dueDateController,
                            enabled: !_isSaving,
                            decoration: InputDecoration(
                              labelText: 'Due Date (YYYY-MM-DD)',
                              errorText: _fieldErrors['due_date'],
                              suffixIcon: IconButton(
                                onPressed: _isSaving
                                    ? null
                                    : () => _pickDate(_dueDateController),
                                icon: const Icon(Icons.calendar_today),
                              ),
                            ),
                          ),
                        ),
                        verticalSpaceMedium,
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Invoice Items',
                                style: theme.textTheme.titleSmall),
                            TextButton.icon(
                              onPressed: _isSaving ? null : _addRow,
                              icon: const Icon(Icons.add),
                              label: const Text('Add Item'),
                            ),
                          ],
                        ),
                        verticalSpaceSmall,
                        ...List.generate(_rows.length, (index) {
                          final row = _rows[index];
                          final product = _findProduct(row.productId);
                          final unit =
                              _findUnit(row.unitId ?? product?.unitId) ??
                                  product?.unit;
                          final unitLabel = unit?.shortName ?? '';

                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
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
                                            labelText: 'Product / Custom Item',
                                            errorText: _fieldErrors[
                                                'items.$index.product_id'],
                                          ),
                                          items: [
                                            const DropdownMenuItem<int?>(
                                              value: null,
                                              child: Text(
                                                  'Custom Item (No Product)'),
                                            ),
                                            ...widget.products.map(
                                              (p) => DropdownMenuItem<int?>(
                                                value: p.id,
                                                child: Text(
                                                  '${p.name} (${p.productCode})',
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ),
                                          ],
                                          onChanged: _isSaving
                                              ? null
                                              : (value) {
                                                  setState(() {
                                                    row.productId = value;
                                                    final p =
                                                        _findProduct(value);
                                                    if (p != null) {
                                                      row.unitId = p.unitId;
                                                      row.taxRateId =
                                                          p.taxRateId;
                                                      row.descriptionController
                                                          .text = p.name;
                                                      row.unitPriceController
                                                              .text =
                                                          p.sellingPrice
                                                              .toStringAsFixed(
                                                                  2);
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
                                      decoration: InputDecoration(
                                        labelText: row.productId == null
                                            ? 'Description *'
                                            : 'Description',
                                        errorText: _fieldErrors[
                                            'items.$index.description'],
                                      ),
                                    ),
                                    DropdownButtonFormField<int?>(
                                      initialValue: row.unitId,
                                      isExpanded: true,
                                      decoration: InputDecoration(
                                        labelText: 'Unit',
                                        errorText: _fieldErrors[
                                            'items.$index.unit_id'],
                                      ),
                                      items: [
                                        const DropdownMenuItem<int?>(
                                          value: null,
                                          child: Text('None / Default'),
                                        ),
                                        ...widget.units.map(
                                          (u) => DropdownMenuItem<int?>(
                                            value: u.id,
                                            child: Text(
                                              '${u.name} (${u.shortName})',
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ),
                                      ],
                                      onChanged: _isSaving
                                          ? null
                                          : (v) =>
                                              setState(() => row.unitId = v),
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
                                      controller: row.unitPriceController,
                                      enabled: !_isSaving,
                                      onChanged: (_) => setState(() {}),
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                      decoration: InputDecoration(
                                        labelText: 'Unit Price *',
                                        errorText: _fieldErrors[
                                            'items.$index.unit_price'],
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
                                        labelText: 'Item Discount',
                                        errorText: _fieldErrors[
                                            'items.$index.discount_amount'],
                                      ),
                                    ),
                                    DropdownButtonFormField<int?>(
                                      initialValue: row.taxRateId,
                                      isExpanded: true,
                                      decoration: InputDecoration(
                                        labelText: 'Tax Rate (GST)',
                                        errorText: _fieldErrors[
                                            'items.$index.tax_rate_id'],
                                      ),
                                      items: [
                                        const DropdownMenuItem<int?>(
                                          value: null,
                                          child: Text('No Tax (0%)'),
                                        ),
                                        ...widget.taxRates.map(
                                          (t) => DropdownMenuItem<int?>(
                                            value: t.id,
                                            child: Text(
                                              '${t.name} (${t.formattedRate})',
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
                                ],
                              ),
                            ),
                          );
                        }),
                        verticalSpaceSmall,
                        _pair(
                          maxWidth,
                          DropdownButtonFormField<String?>(
                            initialValue: _discountType,
                            decoration: const InputDecoration(
                              labelText: 'Invoice Discount Type',
                            ),
                            items: const [
                              DropdownMenuItem<String?>(
                                value: null,
                                child: Text('No Discount'),
                              ),
                              DropdownMenuItem<String?>(
                                value: 'fixed',
                                child: Text('Fixed Amount'),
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
                              labelText: _discountType == 'percentage'
                                  ? 'Invoice Discount (%)'
                                  : 'Invoice Discount Amount',
                              errorText: _fieldErrors['invoice_discount_value'],
                            ),
                          ),
                        ),
                        verticalSpaceSmall,
                        _pair(
                          maxWidth,
                          TextFormField(
                            controller: _roundOffController,
                            enabled: !_isSaving,
                            onChanged: (_) => setState(() {}),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                              signed: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Round Off',
                            ),
                          ),
                          TextFormField(
                            controller: _notesController,
                            enabled: !_isSaving,
                            decoration: const InputDecoration(
                              labelText: 'Notes',
                            ),
                          ),
                        ),
                        verticalSpaceSmall,
                        TextFormField(
                          controller: _termsController,
                          enabled: !_isSaving,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Terms & Conditions',
                          ),
                        ),
                        verticalSpaceMedium,
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Estimated Summary (Final totals calculated by backend)',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              verticalSpaceTiny,
                              Text(
                                'Subtotal: ${estimate['subtotal']!.toStringAsFixed(2)}  |  '
                                'Disc: ${(estimate['item_discount']! + estimate['invoice_discount']!).toStringAsFixed(2)}  |  '
                                'Tax: ${estimate['tax']!.toStringAsFixed(2)}  |  '
                                'Est. Total: ${estimate['grand_total']!.toStringAsFixed(2)}',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                verticalSpaceMedium,
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    TextButton(
                      onPressed: _isSaving
                          ? null
                          : () => Navigator.of(context).pop(false),
                      child: const Text('Cancel'),
                    ),
                    OutlinedButton(
                      onPressed: _isSaving
                          ? null
                          : () => _submit(issueImmediately: false),
                      child: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(_isEditing ? 'Save Draft' : 'Create Draft'),
                    ),
                    if (widget.onSaveAndIssue != null)
                      FilledButton.icon(
                        onPressed: _isSaving
                            ? null
                            : () => _submit(issueImmediately: true),
                        icon: const Icon(Icons.check_circle_outline, size: 18),
                        label: const Text('Save & Issue (Complete)'),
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
