import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/customer/models/customer_model.dart';
import 'package:dockrent_app/ui/views/dc_challan/models/delivery_challan_model.dart';
import 'package:dockrent_app/ui/views/dc_challan/services/delivery_challan_service.dart';
import 'package:dockrent_app/ui/views/products/models/product_model.dart';
import 'package:flutter/material.dart';

typedef SaveChallanCallback = Future<DeliveryChallanModel> Function({
  int? id,
  required String recipientType,
  int? customerId,
  String? recipientName,
  String? recipientPhone,
  String? recipientAddress,
  required String challanDate,
  String? expectedDeliveryDate,
  String? notes,
  String? terms,
  required List<DeliveryChallanItemInput> items,
});

class _ChallanItemDraft {
  int? productId;
  final TextEditingController descriptionController;
  final TextEditingController quantityController;

  _ChallanItemDraft({
    this.productId,
    String description = '',
    String quantity = '1',
  })  : descriptionController = TextEditingController(text: description),
        quantityController = TextEditingController(text: quantity);

  void dispose() {
    descriptionController.dispose();
    quantityController.dispose();
  }
}

class DeliveryChallanFormView extends StatefulWidget {
  final DeliveryChallanModel? challan;
  final List<CustomerModel> customers;
  final List<ProductModel> products;
  final SaveChallanCallback onSave;

  const DeliveryChallanFormView({
    super.key,
    this.challan,
    required this.customers,
    required this.products,
    required this.onSave,
  });

  static Future<bool> show(
    BuildContext context, {
    DeliveryChallanModel? challan,
    required List<CustomerModel> customers,
    required List<ProductModel> products,
    required SaveChallanCallback onSave,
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
          child: DeliveryChallanFormView(
            challan: challan,
            customers: customers,
            products: products,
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
          child: DeliveryChallanFormView(
            challan: challan,
            customers: customers,
            products: products,
            onSave: onSave,
          ),
        ),
      ),
    );
    return result == true;
  }

  @override
  State<DeliveryChallanFormView> createState() =>
      _DeliveryChallanFormViewState();
}

class _DeliveryChallanFormViewState extends State<DeliveryChallanFormView> {
  late final TextEditingController _recipientNameController;
  late final TextEditingController _recipientPhoneController;
  late final TextEditingController _recipientAddressController;
  late final TextEditingController _challanDateController;
  late final TextEditingController _expectedDateController;
  late final TextEditingController _notesController;
  late final TextEditingController _termsController;

  final List<_ChallanItemDraft> _rows = [];
  late String _recipientType;
  int? _customerId;
  bool _isSaving = false;
  String? _generalError;
  Map<String, String> _fieldErrors = const {};

  bool get _isEditing => widget.challan != null;

  @override
  void initState() {
    super.initState();
    final c = widget.challan;
    final now = DateTime.now();
    final today =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    _recipientType = c?.recipientType ?? 'customer';
    _customerId = c?.customerId ??
        (widget.customers.isNotEmpty ? widget.customers.first.id : null);

    final initialCustomer = _findCustomer(_customerId);
    _recipientNameController = TextEditingController(
      text: c?.recipientName ?? initialCustomer?.name ?? '',
    );
    _recipientPhoneController = TextEditingController(
      text: c?.recipientPhone ?? initialCustomer?.phone ?? '',
    );
    _recipientAddressController = TextEditingController(
      text: c?.recipientAddress ??
          initialCustomer?.shippingAddress ??
          initialCustomer?.billingAddress ??
          '',
    );
    _challanDateController =
        TextEditingController(text: c?.challanDate ?? today);
    _expectedDateController =
        TextEditingController(text: c?.expectedDeliveryDate ?? '');
    _notesController = TextEditingController(text: c?.notes ?? '');
    _termsController = TextEditingController(text: c?.terms ?? '');

    if (c != null && c.items.isNotEmpty) {
      for (final item in c.items) {
        _rows.add(
          _ChallanItemDraft(
            productId: item.productId,
            description: item.description ?? '',
            quantity: item.quantity.toString(),
          ),
        );
      }
    } else {
      final firstProduct =
          widget.products.isNotEmpty ? widget.products.first : null;
      _rows.add(
        _ChallanItemDraft(
          productId: firstProduct?.id,
          description: firstProduct?.name ?? '',
        ),
      );
    }
  }

  @override
  void dispose() {
    _recipientNameController.dispose();
    _recipientPhoneController.dispose();
    _recipientAddressController.dispose();
    _challanDateController.dispose();
    _expectedDateController.dispose();
    _notesController.dispose();
    _termsController.dispose();
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  CustomerModel? _findCustomer(int? id) {
    if (id == null) return null;
    for (final cust in widget.customers) {
      if (cust.id == id) return cust;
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

  void _addRow() {
    final usedIds = _rows.map((r) => r.productId).whereType<int>().toSet();
    final unused =
        widget.products.where((p) => !usedIds.contains(p.id)).toList();
    final next = unused.isNotEmpty ? unused.first : null;

    setState(() {
      _rows.add(
        _ChallanItemDraft(
          productId: next?.id,
          description: next?.name ?? '',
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
    if (_recipientType == 'customer' && _customerId == null) {
      clientErrors['customer_id'] = 'Customer is required.';
    }
    if (_recipientType == 'other' &&
        _recipientNameController.text.trim().isEmpty) {
      clientErrors['recipient_name'] = 'Recipient name is required.';
    }
    final challanDate = _challanDateController.text.trim();
    if (challanDate.isEmpty) {
      clientErrors['challan_date'] = 'Challan date is required.';
    }

    final seenProducts = <int>{};
    final items = <DeliveryChallanItemInput>[];

    for (var i = 0; i < _rows.length; i++) {
      final row = _rows[i];
      final product = _findProduct(row.productId);
      if (product == null) {
        clientErrors['items.$i.product_id'] = 'Select a tracked product.';
        continue;
      }
      if (product.productType != 'product' || !product.trackInventory) {
        clientErrors['items.$i.product_id'] =
            'Only stock-tracked products are allowed.';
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

      items.add(
        DeliveryChallanItemInput(
          productId: product.id,
          description: row.descriptionController.text,
          quantity: qty,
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
        id: widget.challan?.id,
        recipientType: _recipientType,
        customerId: _recipientType == 'customer' ? _customerId : null,
        recipientName: _recipientNameController.text,
        recipientPhone: _recipientPhoneController.text,
        recipientAddress: _recipientAddressController.text,
        challanDate: challanDate,
        expectedDeliveryDate: _expectedDateController.text,
        notes: _notesController.text,
        terms: _termsController.text,
        items: items,
      );
      if (mounted) Navigator.of(context).pop(true);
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
      setState(() => _generalError = 'Failed to save delivery challan.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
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
                        _isEditing
                            ? 'Edit Delivery Challan'
                            : 'New Delivery Challan',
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
                        Text('Recipient Details',
                            style: theme.textTheme.titleSmall),
                        verticalSpaceSmall,
                        SegmentedButton<String>(
                          segments: const [
                            ButtonSegment<String>(
                              value: 'customer',
                              label: Text('Customer'),
                              icon: Icon(Icons.people_outline),
                            ),
                            ButtonSegment<String>(
                              value: 'other',
                              label: Text('Other Recipient'),
                              icon: Icon(Icons.person_outline),
                            ),
                          ],
                          selected: {_recipientType},
                          onSelectionChanged: _isSaving
                              ? null
                              : (selection) {
                                  if (selection.isEmpty) return;
                                  setState(() {
                                    _recipientType = selection.first;
                                    if (_recipientType == 'other') {
                                      _recipientNameController.clear();
                                      _recipientPhoneController.clear();
                                      _recipientAddressController.clear();
                                    } else {
                                      final c = _findCustomer(_customerId);
                                      if (c != null) {
                                        _recipientNameController.text = c.name;
                                        _recipientPhoneController.text =
                                            c.phone ?? '';
                                        _recipientAddressController.text =
                                            c.shippingAddress ??
                                                c.billingAddress ??
                                                '';
                                      }
                                    }
                                  });
                                },
                        ),
                        verticalSpaceSmall,
                        if (_recipientType == 'customer') ...[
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
                                        _recipientNameController.text = c.name;
                                        _recipientPhoneController.text =
                                            c.phone ?? '';
                                        _recipientAddressController.text =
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
                            controller: _recipientNameController,
                            enabled: !_isSaving,
                            decoration: InputDecoration(
                              labelText: _recipientType == 'other'
                                  ? 'Recipient Name *'
                                  : 'Recipient Name',
                              errorText: _fieldErrors['recipient_name'],
                            ),
                          ),
                          TextFormField(
                            controller: _recipientPhoneController,
                            enabled: !_isSaving,
                            decoration: InputDecoration(
                              labelText: 'Recipient Phone',
                              errorText: _fieldErrors['recipient_phone'],
                            ),
                          ),
                        ),
                        verticalSpaceSmall,
                        TextFormField(
                          controller: _recipientAddressController,
                          enabled: !_isSaving,
                          maxLines: 2,
                          decoration: InputDecoration(
                            labelText: 'Delivery Address',
                            errorText: _fieldErrors['recipient_address'],
                          ),
                        ),
                        verticalSpaceMedium,
                        Text('Challan Information',
                            style: theme.textTheme.titleSmall),
                        verticalSpaceSmall,
                        _pair(
                          maxWidth,
                          TextFormField(
                            controller: _challanDateController,
                            enabled: !_isSaving,
                            decoration: InputDecoration(
                              labelText: 'Challan Date (YYYY-MM-DD) *',
                              errorText: _fieldErrors['challan_date'],
                            ),
                          ),
                          TextFormField(
                            controller: _expectedDateController,
                            enabled: !_isSaving,
                            decoration: InputDecoration(
                              labelText: 'Expected Delivery (YYYY-MM-DD)',
                              errorText: _fieldErrors['expected_delivery_date'],
                            ),
                          ),
                        ),
                        verticalSpaceSmall,
                        _pair(
                          maxWidth,
                          TextFormField(
                            controller: _notesController,
                            enabled: !_isSaving,
                            maxLines: 2,
                            decoration:
                                const InputDecoration(labelText: 'Notes'),
                          ),
                          TextFormField(
                            controller: _termsController,
                            enabled: !_isSaving,
                            maxLines: 2,
                            decoration:
                                const InputDecoration(labelText: 'Terms'),
                          ),
                        ),
                        verticalSpaceMedium,
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Product Items (${_rows.length})',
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
                                                    '${p.name} (${p.productCode}) - ${p.unit?.shortName ?? ''}',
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
                                    TextFormField(
                                      controller: row.quantityController,
                                      enabled: !_isSaving,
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
                          : Text(_isEditing ? 'Save Challan' : 'Create Draft'),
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
