import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/billing_pos/billing_pos_viewmodel.dart';
import 'package:dockrent_app/ui/views/billing_pos/models/invoice_model.dart';
import 'package:dockrent_app/ui/views/billing_pos/payment_allocation_dialog.dart';
import 'package:dockrent_app/ui/views/billing_pos/services/invoice_service.dart';
import 'package:dockrent_app/ui/views/products/models/product_model.dart';
import 'package:dockrent_app/ui/widgets/app_dialogs.dart';
import 'package:dockrent_app/ui/widgets/app_toast.dart';
import 'package:dockrent_app/ui/widgets/confirm_delete_dialog.dart';
import 'package:flutter/material.dart';

class _PosCartLine {
  final ProductModel product;
  double quantity;
  double unitPrice;
  double discountAmount;
  int? taxRateId;

  _PosCartLine({
    required this.product,
    this.quantity = 1.0,
    required this.unitPrice,
    this.discountAmount = 0.0,
    this.taxRateId,
  });

  Map<String, dynamic> toPayload() => {
        'product_id': product.id,
        'quantity': quantity,
        'unit_price': unitPrice,
        'discount_amount': discountAmount,
        'tax_rate_id': taxRateId,
      };
}

class PosWorkspaceView extends StatefulWidget {
  final BillingPosViewModel viewModel;
  final void Function(InvoiceModel issued) onInvoiceIssued;

  const PosWorkspaceView({
    super.key,
    required this.viewModel,
    required this.onInvoiceIssued,
  });

  @override
  State<PosWorkspaceView> createState() => _PosWorkspaceViewState();
}

class _PosWorkspaceViewState extends State<PosWorkspaceView> {
  final _productSearchController = TextEditingController();
  final _walkInNameController = TextEditingController(text: 'Walk-in Customer');
  final _walkInPhoneController = TextEditingController();
  final _invoiceDiscountController = TextEditingController(text: '0.00');

  int? _selectedCategoryId;
  bool _useRegisteredCustomer = false;
  int? _selectedCustomerId;
  String? _invoiceDiscountType;
  final List<_PosCartLine> _cart = [];
  String? _posError;

  @override
  void dispose() {
    _productSearchController.dispose();
    _walkInNameController.dispose();
    _walkInPhoneController.dispose();
    _invoiceDiscountController.dispose();
    super.dispose();
  }

  List<ProductModel> get _filteredProducts {
    final q = _productSearchController.text.trim().toLowerCase();
    return widget.viewModel.products.where((p) {
      if (_selectedCategoryId != null && p.categoryId != _selectedCategoryId) {
        return false;
      }
      if (q.isEmpty) return true;
      return p.name.toLowerCase().contains(q) ||
          p.productCode.toLowerCase().contains(q) ||
          (p.barcode?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  double _round2(double v) => (v * 100).roundToDouble() / 100;

  double _taxRatePercent(int? taxRateId) {
    if (taxRateId == null) return 0.0;
    for (final t in widget.viewModel.taxRates) {
      if (t.id == taxRateId) return t.rate;
    }
    return 0.0;
  }

  Map<String, double> _estimateTotals() {
    double subtotal = 0.0;
    double itemDiscount = 0.0;
    double tax = 0.0;

    for (final line in _cart) {
      final gross = _round2(line.quantity * line.unitPrice);
      final disc = line.discountAmount.clamp(0.0, gross);
      final taxable = _round2(gross - disc);
      final lineTax =
          _round2(taxable * (_taxRatePercent(line.taxRateId) / 100));

      subtotal = _round2(subtotal + gross);
      itemDiscount = _round2(itemDiscount + disc);
      tax = _round2(tax + lineTax);
    }

    final net = _round2(subtotal - itemDiscount);
    final discVal =
        double.tryParse(_invoiceDiscountController.text.trim()) ?? 0.0;
    double invDiscount = 0.0;
    if (_invoiceDiscountType == 'percentage') {
      invDiscount = _round2(net * (discVal.clamp(0.0, 100.0) / 100));
    } else if (_invoiceDiscountType == 'fixed') {
      invDiscount = _round2(discVal.clamp(0.0, net));
    }

    final grandTotal = _round2(
      (net - invDiscount + tax).clamp(0.0, double.infinity),
    );

    return {
      'subtotal': subtotal,
      'discount': _round2(itemDiscount + invDiscount),
      'tax': tax,
      'grand_total': grandTotal,
    };
  }

  void _addToCart(ProductModel product) {
    setState(() {
      _posError = null;
      final existingIndex = _cart.indexWhere((c) => c.product.id == product.id);
      if (existingIndex >= 0) {
        _cart[existingIndex].quantity =
            ((_cart[existingIndex].quantity + 1) * 1000).roundToDouble() / 1000;
      } else {
        _cart.add(
          _PosCartLine(
            product: product,
            quantity: 1,
            unitPrice: product.sellingPrice,
            taxRateId: product.taxRateId,
          ),
        );
      }
    });
  }

  void _updateQuantity(int index, double nextQty) {
    setState(() {
      _posError = null;
      if (nextQty <= 0) {
        _cart.removeAt(index);
      } else {
        final allowDecimal = _cart[index].product.unit?.allowDecimal ?? true;
        _cart[index].quantity = allowDecimal
            ? (nextQty * 1000).roundToDouble() / 1000
            : nextQty.roundToDouble();
      }
    });
  }

  Future<void> _holdCurrentCart() async {
    if (_cart.isEmpty) {
      setState(() => _posError = 'Add at least one item before holding.');
      return;
    }

    final refController = TextEditingController();
    final ref = await showDialog<String>(
      context: context,
      builder: (ctx) => AppFormDialog(
        title: 'Hold POS Cart',
        subtitle: 'Save current cart items to resume later',
        icon: Icons.pause_circle_outline_rounded,
        maxWidth: 440,
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(ctx).pop(refController.text.trim()),
            child: const Text('Hold Cart'),
          ),
        ],
        child: TextField(
          controller: refController,
          decoration: const InputDecoration(
            labelText: 'Hold Reference (e.g. Counter 1)',
          ),
        ),
      ),
    );
    refController.dispose();
    if (ref == null || !mounted) return;

    try {
      await widget.viewModel.holdCart(
        holdReference: ref.isEmpty ? null : ref,
        customerId: _useRegisteredCustomer ? _selectedCustomerId : null,
        customerName:
            _useRegisteredCustomer ? null : _walkInNameController.text.trim(),
        customerPhone:
            _useRegisteredCustomer ? null : _walkInPhoneController.text.trim(),
        payload: {
          'items': _cart.map((c) => c.toPayload()).toList(),
          'invoice_discount_type': _invoiceDiscountType,
          'invoice_discount_value':
              double.tryParse(_invoiceDiscountController.text.trim()) ?? 0.0,
        },
      );
      if (!mounted) return;
      setState(() {
        _cart.clear();
        _posError = null;
      });
      AppToast.success(context, 'Cart held successfully.');
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _posError = e.message);
    }
  }

  Future<void> _showHeldCartsDialog() async {
    await widget.viewModel.loadHeldCarts();
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AppFormDialog(
        title: 'Held POS Carts',
        subtitle: 'Resume or discard saved carts',
        icon: Icons.shopping_cart_checkout_rounded,
        maxWidth: 480,
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
        child: widget.viewModel.heldCarts.isEmpty
            ? const Text('No held carts.')
            : ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: widget.viewModel.heldCarts.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (_, index) {
                  final cart = widget.viewModel.heldCarts[index];
                  return ListTile(
                    title: Text(cart.displayLabel),
                    subtitle: Text(cart.customerName ?? 'Walk-in'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton(
                          onPressed: () {
                            _resumeCart(cart);
                            Navigator.of(dialogContext).pop();
                          },
                          child: const Text('Resume'),
                        ),
                          IconButton(
                            tooltip: 'Delete Held Cart',
                            onPressed: () async {
                              final confirmed = await ConfirmDeleteDialog.show(
                                dialogContext,
                                title: 'Remove Held Cart',
                                message:
                                    'Discard held cart "${cart.displayLabel}"?',
                              );
                              if (!confirmed) return;
                              await widget.viewModel.deleteHeldCart(cart.id);
                              if (dialogContext.mounted) {
                                Navigator.of(dialogContext).pop();
                              }
                            },
                            icon: Icon(
                              Icons.delete_outline,
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
      ),
    );
  }

  void _resumeCart(PosHeldCartModel cart) {
    final rawItems = cart.payload['items'];
    final restored = <_PosCartLine>[];
    if (rawItems is List) {
      for (final raw in rawItems.whereType<Map<String, dynamic>>()) {
        final pid = (raw['product_id'] as num?)?.toInt();
        ProductModel? match;
        for (final p in widget.viewModel.products) {
          if (p.id == pid) {
            match = p;
            break;
          }
        }
        if (match == null) continue;
        restored.add(
          _PosCartLine(
            product: match,
            quantity: (raw['quantity'] as num?)?.toDouble() ?? 1.0,
            unitPrice:
                (raw['unit_price'] as num?)?.toDouble() ?? match.sellingPrice,
            discountAmount: (raw['discount_amount'] as num?)?.toDouble() ?? 0.0,
            taxRateId: (raw['tax_rate_id'] as num?)?.toInt() ?? match.taxRateId,
          ),
        );
      }
    }

    setState(() {
      _cart
        ..clear()
        ..addAll(restored);
      _useRegisteredCustomer = cart.customerId != null;
      _selectedCustomerId = cart.customerId;
      if (cart.customerName != null) {
        _walkInNameController.text = cart.customerName!;
      }
      _walkInPhoneController.text = cart.customerPhone ?? '';
      _invoiceDiscountType = cart.payload['invoice_discount_type'] as String?;
      final discVal =
          (cart.payload['invoice_discount_value'] as num?)?.toDouble() ?? 0.0;
      _invoiceDiscountController.text = discVal.toStringAsFixed(2);
      _posError = null;
    });
  }

  Future<void> _checkout() async {
    if (_cart.isEmpty) {
      setState(() => _posError = 'Cart is empty.');
      return;
    }
    if (_useRegisteredCustomer && _selectedCustomerId == null) {
      setState(() => _posError = 'Select a registered customer.');
      return;
    }
    if (!_useRegisteredCustomer && _walkInNameController.text.trim().isEmpty) {
      setState(() => _posError = 'Walk-in customer name is required.');
      return;
    }

    final estimate = _estimateTotals();
    final payments = await PaymentAllocationDialog.show(
      context,
      title: 'POS Checkout',
      maxAmount: estimate['grand_total']!,
      allowZeroPayment: true,
      paymentMethods: widget.viewModel.paymentMethods,
    );
    if (payments == null || !mounted) return;

    final today = DateTime.now().toIso8601String().split('T').first;
    final discVal =
        double.tryParse(_invoiceDiscountController.text.trim()) ?? 0.0;

    try {
      final issued = await widget.viewModel.checkoutPosCart(
        customerId: _useRegisteredCustomer ? _selectedCustomerId : null,
        customerName:
            _useRegisteredCustomer ? null : _walkInNameController.text.trim(),
        customerPhone:
            _useRegisteredCustomer ? null : _walkInPhoneController.text.trim(),
        invoiceDate: today,
        invoiceDiscountType: _invoiceDiscountType,
        invoiceDiscountValue: _invoiceDiscountType == null ? 0.0 : discVal,
        items: _cart
            .map(
              (c) => InvoiceItemInput(
                productId: c.product.id,
                description: c.product.name,
                quantity: c.quantity,
                unitId: c.product.unitId,
                unitPrice: c.unitPrice,
                discountAmount: c.discountAmount,
                taxRateId: c.taxRateId,
              ),
            )
            .toList(),
        payments: payments,
      );
      if (!mounted) return;

      setState(() {
        _cart.clear();
        _posError = null;
        _invoiceDiscountType = null;
        _invoiceDiscountController.text = '0.00';
      });
      widget.onInvoiceIssued(issued);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _posError = e.message);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _posError = 'Checkout failed.');
    }
  }

  Widget _buildCartPanel({bool isSheet = false}) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final estimate = _estimateTotals();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'POS Cart (${_cart.length})',
                style: theme.textTheme.titleMedium,
              ),
            ),
            TextButton.icon(
              onPressed: _showHeldCartsDialog,
              icon: const Icon(Icons.pause_circle_outline, size: 18),
              label: Text('Held (${widget.viewModel.heldCarts.length})'),
            ),
          ],
        ),
        if (_posError != null) ...[
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: colorScheme.errorContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              _posError!,
              style: TextStyle(color: colorScheme.onErrorContainer),
            ),
          ),
          verticalSpaceTiny,
        ],
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment<bool>(value: false, label: Text('Walk-in')),
            ButtonSegment<bool>(value: true, label: Text('Registered')),
          ],
          selected: {_useRegisteredCustomer},
          onSelectionChanged: (s) {
            setState(() => _useRegisteredCustomer = s.first);
          },
        ),
        verticalSpaceTiny,
        if (_useRegisteredCustomer)
          DropdownButtonFormField<int?>(
            initialValue: _selectedCustomerId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Customer *',
              isDense: true,
            ),
            items: widget.viewModel.customers
                .map(
                  (c) => DropdownMenuItem<int?>(
                    value: c.id,
                    child: Text(c.name, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => _selectedCustomerId = v),
          )
        else
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _walkInNameController,
                  decoration: const InputDecoration(
                    labelText: 'Customer Name *',
                    isDense: true,
                  ),
                ),
              ),
              horizontalSpaceSmall,
              Expanded(
                child: TextField(
                  controller: _walkInPhoneController,
                  decoration: const InputDecoration(
                    labelText: 'Phone',
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
        verticalSpaceSmall,
        Expanded(
          child: _cart.isEmpty
              ? const Center(child: Text('Tap products to add to cart'))
              : ListView.separated(
                  itemCount: _cart.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, index) {
                    final line = _cart[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  line.product.name,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '${line.unitPrice.toStringAsFixed(2)} / ${line.product.unit?.shortName ?? 'unit'}',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Decrease Qty',
                            onPressed: () =>
                                _updateQuantity(index, line.quantity - 1),
                            icon: const Icon(Icons.remove_circle_outline),
                          ),
                          Text(
                            line.product.unit?.allowDecimal == true
                                ? line.quantity.toStringAsFixed(2)
                                : line.quantity.toInt().toString(),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Increase Qty',
                            onPressed: () =>
                                _updateQuantity(index, line.quantity + 1),
                            icon: const Icon(Icons.add_circle_outline),
                          ),
                          IconButton(
                            tooltip: 'Remove Line',
                            onPressed: () => _updateQuantity(index, 0),
                            icon: Icon(
                              Icons.delete_outline,
                              color: colorScheme.error,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        const Divider(),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String?>(
                initialValue: _invoiceDiscountType,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Discount Type',
                  isDense: true,
                ),
                items: const [
                  DropdownMenuItem<String?>(value: null, child: Text('None')),
                  DropdownMenuItem<String?>(
                    value: 'fixed',
                    child: Text('Fixed'),
                  ),
                  DropdownMenuItem<String?>(
                    value: 'percentage',
                    child: Text('Percent (%)'),
                  ),
                ],
                onChanged: (v) => setState(() => _invoiceDiscountType = v),
              ),
            ),
            horizontalSpaceSmall,
            Expanded(
              child: TextField(
                controller: _invoiceDiscountController,
                enabled: _invoiceDiscountType != null,
                onChanged: (_) => setState(() {}),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Discount Value',
                  isDense: true,
                ),
              ),
            ),
          ],
        ),
        verticalSpaceSmall,
        Text(
          'Est. Subtotal: ${estimate['subtotal']!.toStringAsFixed(2)}  •  Tax: ${estimate['tax']!.toStringAsFixed(2)}',
          style: theme.textTheme.bodySmall,
        ),
        Text(
          'Est. Total: ${estimate['grand_total']!.toStringAsFixed(2)}',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        verticalSpaceSmall,
        Row(
          children: [
            OutlinedButton(
              onPressed: widget.viewModel.isMutating || _cart.isEmpty
                  ? null
                  : _holdCurrentCart,
              child: const Text('Hold'),
            ),
            horizontalSpaceSmall,
            Expanded(
              child: FilledButton.icon(
                onPressed: widget.viewModel.isMutating || _cart.isEmpty
                    ? null
                    : () async {
                        if (isSheet && mounted) {
                          Navigator.of(context).pop();
                        }
                        await _checkout();
                      },
                icon: const Icon(Icons.point_of_sale),
                label: const Text('Checkout & Issue'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final products = _filteredProducts;
    final estimate = _estimateTotals();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = AppBreakpoints.isMobile(constraints.maxWidth);

        final productBrowser = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _productSearchController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Search product name, code, barcode...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _productSearchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _productSearchController.clear();
                                setState(() {});
                              },
                            )
                          : null,
                    ),
                  ),
                ),
                if (isMobile) ...[
                  horizontalSpaceSmall,
                  IconButton(
                    tooltip: 'Held Carts',
                    onPressed: _showHeldCartsDialog,
                    icon: const Icon(Icons.pause_circle_outline),
                  ),
                ],
              ],
            ),
            if (widget.viewModel.categories.isNotEmpty) ...[
              verticalSpaceSmall,
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    FilterChip(
                      label: const Text('All'),
                      selected: _selectedCategoryId == null,
                      onSelected: (_) =>
                          setState(() => _selectedCategoryId = null),
                    ),
                    ...widget.viewModel.categories.map(
                      (cat) => Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: FilterChip(
                          label: Text(cat.name),
                          selected: _selectedCategoryId == cat.id,
                          onSelected: (_) =>
                              setState(() => _selectedCategoryId = cat.id),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            verticalSpaceSmall,
            Expanded(
              child: products.isEmpty
                  ? const Center(child: Text('No matching active products.'))
                  : GridView.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: isMobile
                            ? 1
                            : (constraints.maxWidth >= 1200 ? 3 : 2),
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        childAspectRatio: isMobile ? 3.4 : 2.1,
                      ),
                      itemCount: products.length,
                      itemBuilder: (_, index) {
                        final p = products[index];
                        return Card(
                          child: InkWell(
                            onTap: () => _addToCart(p),
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    p.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    '${p.productCode} • ${p.unit?.shortName ?? ''}',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  const Spacer(),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        p.sellingPrice.toStringAsFixed(2),
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                          color: colorScheme.primary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const Icon(
                                        Icons.add_shopping_cart_outlined,
                                        size: 18,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
            if (isMobile) ...[
              verticalSpaceSmall,
              Card(
                color: colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${_cart.length} item(s) • Est. ${estimate['grand_total']!.toStringAsFixed(2)}',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: colorScheme.onPrimaryContainer,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      FilledButton(
                        onPressed: () {
                          showModalBottomSheet<void>(
                            context: context,
                            isScrollControlled: true,
                            builder: (_) => SizedBox(
                              height: MediaQuery.of(context).size.height * 0.85,
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: _buildCartPanel(isSheet: true),
                              ),
                            ),
                          );
                        },
                        child: const Text('View Cart'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        );

        if (isMobile) {
          return productBrowser;
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(flex: 3, child: productBrowser),
            horizontalSpaceMedium,
            Expanded(
              flex: 2,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: _buildCartPanel(),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
