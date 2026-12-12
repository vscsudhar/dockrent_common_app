import 'package:dockrent_app/ui/views/masters/models/payment_method_model.dart';
import 'package:dockrent_app/ui/views/masters/models/tax_rate_model.dart';
import 'package:dockrent_app/ui/views/masters/models/unit_model.dart';

class InvoiceCustomerSummary {
  final int id;
  final String customerCode;
  final String name;
  final String? phone;
  final String? email;
  final String? gstin;
  final String? billingAddress;
  final String? shippingAddress;

  const InvoiceCustomerSummary({
    required this.id,
    this.customerCode = '',
    required this.name,
    this.phone,
    this.email,
    this.gstin,
    this.billingAddress,
    this.shippingAddress,
  });

  factory InvoiceCustomerSummary.fromJson(Map<String, dynamic> json) {
    return InvoiceCustomerSummary(
      id: (json['id'] as num?)?.toInt() ?? 0,
      customerCode: (json['customer_code'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      phone: json['phone'] as String?,
      email: json['email'] as String?,
      gstin: json['gstin'] as String?,
      billingAddress: json['billing_address'] as String?,
      shippingAddress: json['shipping_address'] as String?,
    );
  }
}

class InvoiceProductSummary {
  final int id;
  final String productCode;
  final String name;
  final int? unitId;
  final String productType;
  final bool trackInventory;

  const InvoiceProductSummary({
    required this.id,
    this.productCode = '',
    required this.name,
    this.unitId,
    this.productType = 'product',
    this.trackInventory = true,
  });

  factory InvoiceProductSummary.fromJson(Map<String, dynamic> json) {
    return InvoiceProductSummary(
      id: (json['id'] as num?)?.toInt() ?? 0,
      productCode: (json['product_code'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      unitId: (json['unit_id'] as num?)?.toInt(),
      productType: (json['product_type'] as String?) ?? 'product',
      trackInventory: json['track_inventory'] is bool
          ? json['track_inventory'] as bool
          : true,
    );
  }
}

class InvoiceItemModel {
  final int id;
  final int invoiceId;
  final int? productId;
  final String? productCode;
  final String description;
  final int? unitId;
  final String? unitName;
  final double quantity;
  final double unitPrice;
  final double discountAmount;
  final int? taxRateId;
  final double taxPercentage;
  final double taxableAmount;
  final double taxAmount;
  final double lineTotal;
  final InvoiceProductSummary? product;
  final UnitModel? unit;
  final TaxRateModel? taxRate;

  const InvoiceItemModel({
    required this.id,
    this.invoiceId = 0,
    this.productId,
    this.productCode,
    this.description = '',
    this.unitId,
    this.unitName,
    this.quantity = 0.0,
    this.unitPrice = 0.0,
    this.discountAmount = 0.0,
    this.taxRateId,
    this.taxPercentage = 0.0,
    this.taxableAmount = 0.0,
    this.taxAmount = 0.0,
    this.lineTotal = 0.0,
    this.product,
    this.unit,
    this.taxRate,
  });

  String get displayUnit => unitName ?? unit?.shortName ?? '—';
  String get formattedQuantity => quantity.toStringAsFixed(3);
  String get formattedUnitPrice => unitPrice.toStringAsFixed(2);
  String get formattedDiscountAmount => discountAmount.toStringAsFixed(2);
  String get formattedTaxableAmount => taxableAmount.toStringAsFixed(2);
  String get formattedTaxAmount => taxAmount.toStringAsFixed(2);
  String get formattedLineTotal => lineTotal.toStringAsFixed(2);

  static double _parseDouble(dynamic raw, [double fallback = 0.0]) {
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw?.toString() ?? '') ?? fallback;
  }

  factory InvoiceItemModel.fromJson(Map<String, dynamic> json) {
    final rawProduct = json['product'];
    final rawUnit = json['unit'];
    final rawTaxRate = json['tax_rate'];

    return InvoiceItemModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      invoiceId: (json['invoice_id'] as num?)?.toInt() ?? 0,
      productId: (json['product_id'] as num?)?.toInt(),
      productCode: json['product_code'] as String?,
      description: (json['description'] as String?) ?? '',
      unitId: (json['unit_id'] as num?)?.toInt(),
      unitName: json['unit_name'] as String?,
      quantity: _parseDouble(json['quantity']),
      unitPrice: _parseDouble(json['unit_price']),
      discountAmount: _parseDouble(json['discount_amount']),
      taxRateId: (json['tax_rate_id'] as num?)?.toInt(),
      taxPercentage: _parseDouble(json['tax_percentage']),
      taxableAmount: _parseDouble(json['taxable_amount']),
      taxAmount: _parseDouble(json['tax_amount']),
      lineTotal: _parseDouble(json['line_total']),
      product: rawProduct is Map<String, dynamic>
          ? InvoiceProductSummary.fromJson(rawProduct)
          : null,
      unit:
          rawUnit is Map<String, dynamic> ? UnitModel.fromJson(rawUnit) : null,
      taxRate: rawTaxRate is Map<String, dynamic>
          ? TaxRateModel.fromJson(rawTaxRate)
          : null,
    );
  }
}

class InvoicePaymentModel {
  final int id;
  final int? companyId;
  final int invoiceId;
  final int? paymentMethodId;
  final String paymentMethodName;
  final String paymentMode;
  final double amount;
  final String? referenceNumber;
  final String paymentDate;
  final String? notes;
  final String? creatorName;
  final PaymentMethodModel? paymentMethod;
  final DateTime? createdAt;

  const InvoicePaymentModel({
    required this.id,
    this.companyId,
    this.invoiceId = 0,
    this.paymentMethodId,
    this.paymentMethodName = '',
    this.paymentMode = 'cash',
    this.amount = 0.0,
    this.referenceNumber,
    this.paymentDate = '',
    this.notes,
    this.creatorName,
    this.paymentMethod,
    this.createdAt,
  });

  String get formattedAmount => amount.toStringAsFixed(2);

  static double _parseDouble(dynamic raw, [double fallback = 0.0]) {
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw?.toString() ?? '') ?? fallback;
  }

  factory InvoicePaymentModel.fromJson(Map<String, dynamic> json) {
    final rawMethod = json['payment_method'];
    final rawCreator = json['creator'];
    final rawCreatedAt = json['created_at'] as String?;

    return InvoicePaymentModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['company_id'] as num?)?.toInt(),
      invoiceId: (json['invoice_id'] as num?)?.toInt() ?? 0,
      paymentMethodId: (json['payment_method_id'] as num?)?.toInt(),
      paymentMethodName: (json['payment_method_name'] as String?) ?? '',
      paymentMode: (json['payment_mode'] as String?) ?? 'cash',
      amount: _parseDouble(json['amount']),
      referenceNumber: json['reference_number'] as String?,
      paymentDate: (json['payment_date'] as String?) ?? '',
      notes: json['notes'] as String?,
      creatorName: rawCreator is Map<String, dynamic>
          ? rawCreator['name'] as String?
          : null,
      paymentMethod: rawMethod is Map<String, dynamic>
          ? PaymentMethodModel.fromJson(rawMethod)
          : null,
      createdAt: rawCreatedAt != null ? DateTime.tryParse(rawCreatedAt) : null,
    );
  }
}

class InvoiceModel {
  static const List<String> allowedStatuses = [
    'draft',
    'issued',
    'partially_paid',
    'paid',
    'cancelled',
  ];

  static const List<String> allowedDiscountTypes = ['fixed', 'percentage'];

  final int id;
  final int? companyId;
  final String invoiceNumber;
  final int? customerId;
  final String customerName;
  final String? customerPhone;
  final String? customerEmail;
  final String? billingAddress;
  final String? shippingAddress;
  final String invoiceDate;
  final String? dueDate;
  final String status;
  final double subtotal;
  final double itemDiscountAmount;
  final String? invoiceDiscountType;
  final double invoiceDiscountValue;
  final double invoiceDiscountAmount;
  final double taxAmount;
  final double roundOff;
  final double grandTotal;
  final double paidAmount;
  final double balanceAmount;
  final String? notes;
  final String? termsAndConditions;
  final int itemsCount;
  final String? creatorName;
  final InvoiceCustomerSummary? customer;
  final List<InvoiceItemModel> items;
  final List<InvoicePaymentModel> payments;
  final DateTime? issuedAt;
  final DateTime? cancelledAt;
  final DateTime? createdAt;

  const InvoiceModel({
    required this.id,
    this.companyId,
    this.invoiceNumber = '',
    this.customerId,
    this.customerName = '',
    this.customerPhone,
    this.customerEmail,
    this.billingAddress,
    this.shippingAddress,
    this.invoiceDate = '',
    this.dueDate,
    this.status = 'draft',
    this.subtotal = 0.0,
    this.itemDiscountAmount = 0.0,
    this.invoiceDiscountType,
    this.invoiceDiscountValue = 0.0,
    this.invoiceDiscountAmount = 0.0,
    this.taxAmount = 0.0,
    this.roundOff = 0.0,
    this.grandTotal = 0.0,
    this.paidAmount = 0.0,
    this.balanceAmount = 0.0,
    this.notes,
    this.termsAndConditions,
    this.itemsCount = 0,
    this.creatorName,
    this.customer,
    this.items = const [],
    this.payments = const [],
    this.issuedAt,
    this.cancelledAt,
    this.createdAt,
  });

  bool get isDraft => status == 'draft';
  bool get isIssued => status == 'issued';
  bool get isPartiallyPaid => status == 'partially_paid';
  bool get isPaid => status == 'paid';
  bool get isCancelled => status == 'cancelled';
  bool get canAcceptPayment => isIssued || isPartiallyPaid;
  bool get canCancel => isIssued && paidAmount <= 0;

  String get displayCustomerName =>
      customerName.isNotEmpty ? customerName : (customer?.name ?? 'Walk-in');

  String get formattedSubtotal => subtotal.toStringAsFixed(2);
  String get formattedItemDiscountAmount =>
      itemDiscountAmount.toStringAsFixed(2);
  String get formattedInvoiceDiscountAmount =>
      invoiceDiscountAmount.toStringAsFixed(2);
  String get formattedTaxAmount => taxAmount.toStringAsFixed(2);
  String get formattedRoundOff => roundOff.toStringAsFixed(2);
  String get formattedGrandTotal => grandTotal.toStringAsFixed(2);
  String get formattedPaidAmount => paidAmount.toStringAsFixed(2);
  String get formattedBalanceAmount => balanceAmount.toStringAsFixed(2);

  String get statusLabel {
    switch (status) {
      case 'issued':
        return 'Issued';
      case 'partially_paid':
        return 'Partially Paid';
      case 'paid':
        return 'Paid';
      case 'cancelled':
        return 'Cancelled';
      default:
        return 'Draft';
    }
  }

  static double _parseDouble(dynamic raw, [double fallback = 0.0]) {
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw?.toString() ?? '') ?? fallback;
  }

  static DateTime? _parseDate(dynamic raw) {
    if (raw is String && raw.isNotEmpty) {
      return DateTime.tryParse(raw);
    }
    return null;
  }

  factory InvoiceModel.fromJson(Map<String, dynamic> json) {
    final rawCustomer = json['customer'];
    final rawCreator = json['creator'];
    final rawItems = json['items'];
    final rawPayments = json['payments'];

    final parsedItems = rawItems is List
        ? rawItems
            .whereType<Map<String, dynamic>>()
            .map(InvoiceItemModel.fromJson)
            .toList()
        : const <InvoiceItemModel>[];

    final parsedPayments = rawPayments is List
        ? rawPayments
            .whereType<Map<String, dynamic>>()
            .map(InvoicePaymentModel.fromJson)
            .toList()
        : const <InvoicePaymentModel>[];

    return InvoiceModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['company_id'] as num?)?.toInt(),
      invoiceNumber: (json['invoice_number'] as String?) ?? '',
      customerId: (json['customer_id'] as num?)?.toInt(),
      customerName: (json['customer_name'] as String?) ?? '',
      customerPhone: json['customer_phone'] as String?,
      customerEmail: json['customer_email'] as String?,
      billingAddress: json['billing_address'] as String?,
      shippingAddress: json['shipping_address'] as String?,
      invoiceDate: (json['invoice_date'] as String?) ?? '',
      dueDate: json['due_date'] as String?,
      status: (json['status'] as String?) ?? 'draft',
      subtotal: _parseDouble(json['subtotal']),
      itemDiscountAmount: _parseDouble(json['item_discount_amount']),
      invoiceDiscountType: json['invoice_discount_type'] as String?,
      invoiceDiscountValue: _parseDouble(json['invoice_discount_value']),
      invoiceDiscountAmount: _parseDouble(json['invoice_discount_amount']),
      taxAmount: _parseDouble(json['tax_amount']),
      roundOff: _parseDouble(json['round_off']),
      grandTotal: _parseDouble(json['grand_total']),
      paidAmount: _parseDouble(json['paid_amount']),
      balanceAmount: _parseDouble(json['balance_amount']),
      notes: json['notes'] as String?,
      termsAndConditions: json['terms_and_conditions'] as String?,
      itemsCount: (json['items_count'] as num?)?.toInt() ?? parsedItems.length,
      creatorName: rawCreator is Map<String, dynamic>
          ? rawCreator['name'] as String?
          : null,
      customer: rawCustomer is Map<String, dynamic>
          ? InvoiceCustomerSummary.fromJson(rawCustomer)
          : null,
      items: parsedItems,
      payments: parsedPayments,
      issuedAt: _parseDate(json['issued_at']),
      cancelledAt: _parseDate(json['cancelled_at']),
      createdAt: _parseDate(json['created_at']),
    );
  }
}

class PosHeldCartModel {
  final int id;
  final int? companyId;
  final String? holdReference;
  final int? customerId;
  final String? customerName;
  final String? customerPhone;
  final Map<String, dynamic> payload;
  final String? creatorName;
  final DateTime? createdAt;

  const PosHeldCartModel({
    required this.id,
    this.companyId,
    this.holdReference,
    this.customerId,
    this.customerName,
    this.customerPhone,
    this.payload = const {},
    this.creatorName,
    this.createdAt,
  });

  String get displayLabel {
    final ref = holdReference?.trim();
    if (ref != null && ref.isNotEmpty) return ref;
    final cust = customerName?.trim();
    if (cust != null && cust.isNotEmpty) return cust;
    return 'Cart #$id';
  }

  factory PosHeldCartModel.fromJson(Map<String, dynamic> json) {
    final rawCreator = json['creator'];
    final rawPayload = json['payload'];
    final rawCreatedAt = json['created_at'] as String?;

    return PosHeldCartModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['company_id'] as num?)?.toInt(),
      holdReference: json['hold_reference'] as String?,
      customerId: (json['customer_id'] as num?)?.toInt(),
      customerName: json['customer_name'] as String?,
      customerPhone: json['customer_phone'] as String?,
      payload: rawPayload is Map<String, dynamic>
          ? rawPayload
          : const <String, dynamic>{},
      creatorName: rawCreator is Map<String, dynamic>
          ? rawCreator['name'] as String?
          : null,
      createdAt: rawCreatedAt != null ? DateTime.tryParse(rawCreatedAt) : null,
    );
  }
}
