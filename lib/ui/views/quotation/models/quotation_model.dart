import 'package:dockrent_app/ui/views/masters/models/tax_rate_model.dart';
import 'package:dockrent_app/ui/views/masters/models/unit_model.dart';

class QuotationCustomerSummary {
  final int id;
  final String customerCode;
  final String name;
  final String? phone;
  final String? email;
  final String? gstin;
  final String? billingAddress;
  final String? shippingAddress;

  const QuotationCustomerSummary({
    required this.id,
    this.customerCode = '',
    required this.name,
    this.phone,
    this.email,
    this.gstin,
    this.billingAddress,
    this.shippingAddress,
  });

  factory QuotationCustomerSummary.fromJson(Map<String, dynamic> json) {
    return QuotationCustomerSummary(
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

class QuotationProductSummary {
  final int id;
  final String productCode;
  final String name;
  final int? unitId;
  final String productType;

  const QuotationProductSummary({
    required this.id,
    this.productCode = '',
    required this.name,
    this.unitId,
    this.productType = 'product',
  });

  factory QuotationProductSummary.fromJson(Map<String, dynamic> json) {
    return QuotationProductSummary(
      id: (json['id'] as num?)?.toInt() ?? 0,
      productCode: (json['product_code'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      unitId: (json['unit_id'] as num?)?.toInt(),
      productType: (json['product_type'] as String?) ?? 'product',
    );
  }
}

class QuotationItemModel {
  final int id;
  final int quotationId;
  final int? productId;
  final String description;
  final double quantity;
  final int? unitId;
  final String? unitName;
  final double unitPrice;
  final double discountAmount;
  final int? taxRateId;
  final double taxPercentage;
  final double taxAmount;
  final double lineTotal;
  final QuotationProductSummary? product;
  final UnitModel? unit;
  final TaxRateModel? taxRate;

  const QuotationItemModel({
    required this.id,
    this.quotationId = 0,
    this.productId,
    this.description = '',
    this.quantity = 0.0,
    this.unitId,
    this.unitName,
    this.unitPrice = 0.0,
    this.discountAmount = 0.0,
    this.taxRateId,
    this.taxPercentage = 0.0,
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
  String get formattedTaxAmount => taxAmount.toStringAsFixed(2);
  String get formattedLineTotal => lineTotal.toStringAsFixed(2);

  static double _parseDouble(dynamic raw, [double fallback = 0.0]) {
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw?.toString() ?? '') ?? fallback;
  }

  factory QuotationItemModel.fromJson(Map<String, dynamic> json) {
    final rawProduct = json['product'];
    final rawUnit = json['unit'];
    final rawTaxRate = json['tax_rate'];

    return QuotationItemModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      quotationId: (json['quotation_id'] as num?)?.toInt() ?? 0,
      productId: (json['product_id'] as num?)?.toInt(),
      description: (json['description'] as String?) ?? '',
      quantity: _parseDouble(json['quantity']),
      unitId: (json['unit_id'] as num?)?.toInt(),
      unitName: json['unit_name'] as String?,
      unitPrice: _parseDouble(json['unit_price']),
      discountAmount: _parseDouble(json['discount_amount']),
      taxRateId: (json['tax_rate_id'] as num?)?.toInt(),
      taxPercentage: _parseDouble(json['tax_percentage']),
      taxAmount: _parseDouble(json['tax_amount']),
      lineTotal: _parseDouble(json['line_total']),
      product: rawProduct is Map<String, dynamic>
          ? QuotationProductSummary.fromJson(rawProduct)
          : null,
      unit:
          rawUnit is Map<String, dynamic> ? UnitModel.fromJson(rawUnit) : null,
      taxRate: rawTaxRate is Map<String, dynamic>
          ? TaxRateModel.fromJson(rawTaxRate)
          : null,
    );
  }
}

class QuotationModel {
  static const List<String> allowedStatuses = [
    'draft',
    'sent',
    'accepted',
    'rejected',
    'expired',
    'converted',
  ];

  static const List<String> allowedDiscountTypes = ['fixed', 'percentage'];

  final int id;
  final int? companyId;
  final String quotationNumber;
  final int? customerId;
  final String customerName;
  final String? customerPhone;
  final String? customerEmail;
  final String? billingAddress;
  final String? shippingAddress;
  final String quotationDate;
  final String? validUntil;
  final String status;
  final bool isExpired;
  final double subtotal;
  final String? discountType;
  final double discountValue;
  final double discountAmount;
  final double taxAmount;
  final double grandTotal;
  final String? notes;
  final String? termsAndConditions;
  final int itemsCount;
  final String? creatorName;
  final QuotationCustomerSummary? customer;
  final List<QuotationItemModel> items;
  final DateTime? sentAt;
  final DateTime? acceptedAt;
  final DateTime? rejectedAt;
  final DateTime? expiredAt;
  final DateTime? convertedAt;
  final DateTime? createdAt;

  const QuotationModel({
    required this.id,
    this.companyId,
    this.quotationNumber = '',
    this.customerId,
    this.customerName = '',
    this.customerPhone,
    this.customerEmail,
    this.billingAddress,
    this.shippingAddress,
    this.quotationDate = '',
    this.validUntil,
    this.status = 'draft',
    this.isExpired = false,
    this.subtotal = 0.0,
    this.discountType,
    this.discountValue = 0.0,
    this.discountAmount = 0.0,
    this.taxAmount = 0.0,
    this.grandTotal = 0.0,
    this.notes,
    this.termsAndConditions,
    this.itemsCount = 0,
    this.creatorName,
    this.customer,
    this.items = const [],
    this.sentAt,
    this.acceptedAt,
    this.rejectedAt,
    this.expiredAt,
    this.convertedAt,
    this.createdAt,
  });

  bool get isDraft => status == 'draft';
  bool get isSent => status == 'sent';
  bool get isAccepted => status == 'accepted';
  bool get isRejected => status == 'rejected';
  bool get isExpiredStatus => status == 'expired';
  bool get isConverted => status == 'converted';

  String get displayCustomerName =>
      customerName.isNotEmpty ? customerName : (customer?.name ?? '—');

  String get formattedSubtotal => subtotal.toStringAsFixed(2);
  String get formattedDiscountAmount => discountAmount.toStringAsFixed(2);
  String get formattedTaxAmount => taxAmount.toStringAsFixed(2);
  String get formattedGrandTotal => grandTotal.toStringAsFixed(2);

  String get statusLabel {
    switch (status) {
      case 'sent':
        return 'Sent';
      case 'accepted':
        return 'Accepted';
      case 'rejected':
        return 'Rejected';
      case 'expired':
        return 'Expired';
      case 'converted':
        return 'Converted';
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

  factory QuotationModel.fromJson(Map<String, dynamic> json) {
    final rawCustomer = json['customer'];
    final rawCreator = json['creator'];
    final rawItems = json['items'];
    final parsedItems = rawItems is List
        ? rawItems
            .whereType<Map<String, dynamic>>()
            .map(QuotationItemModel.fromJson)
            .toList()
        : const <QuotationItemModel>[];

    return QuotationModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['company_id'] as num?)?.toInt(),
      quotationNumber: (json['quotation_number'] as String?) ?? '',
      customerId: (json['customer_id'] as num?)?.toInt(),
      customerName: (json['customer_name'] as String?) ?? '',
      customerPhone: json['customer_phone'] as String?,
      customerEmail: json['customer_email'] as String?,
      billingAddress: json['billing_address'] as String?,
      shippingAddress: json['shipping_address'] as String?,
      quotationDate: (json['quotation_date'] as String?) ?? '',
      validUntil: json['valid_until'] as String?,
      status: (json['status'] as String?) ?? 'draft',
      isExpired: json['is_expired'] == true,
      subtotal: _parseDouble(json['subtotal']),
      discountType: json['discount_type'] as String?,
      discountValue: _parseDouble(json['discount_value']),
      discountAmount: _parseDouble(json['discount_amount']),
      taxAmount: _parseDouble(json['tax_amount']),
      grandTotal: _parseDouble(json['grand_total']),
      notes: json['notes'] as String?,
      termsAndConditions: json['terms_and_conditions'] as String?,
      itemsCount: (json['items_count'] as num?)?.toInt() ?? parsedItems.length,
      creatorName: rawCreator is Map<String, dynamic>
          ? rawCreator['name'] as String?
          : null,
      customer: rawCustomer is Map<String, dynamic>
          ? QuotationCustomerSummary.fromJson(rawCustomer)
          : null,
      items: parsedItems,
      sentAt: _parseDate(json['sent_at']),
      acceptedAt: _parseDate(json['accepted_at']),
      rejectedAt: _parseDate(json['rejected_at']),
      expiredAt: _parseDate(json['expired_at']),
      convertedAt: _parseDate(json['converted_at']),
      createdAt: _parseDate(json['created_at']),
    );
  }
}
