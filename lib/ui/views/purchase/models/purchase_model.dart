import 'package:dockrent_app/ui/views/masters/models/tax_rate_model.dart';
import 'package:dockrent_app/ui/views/masters/models/unit_model.dart';

class PurchaseVendorSummary {
  final int id;
  final String vendorCode;
  final String name;
  final String? phone;
  final String? gstin;

  const PurchaseVendorSummary({
    required this.id,
    this.vendorCode = '',
    required this.name,
    this.phone,
    this.gstin,
  });

  factory PurchaseVendorSummary.fromJson(Map<String, dynamic> json) {
    return PurchaseVendorSummary(
      id: (json['id'] as num?)?.toInt() ?? 0,
      vendorCode: (json['vendor_code'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      phone: json['phone'] as String?,
      gstin: json['gstin'] as String?,
    );
  }
}

class PurchaseItemProductSummary {
  final int id;
  final String productCode;
  final String name;
  final int? unitId;
  final UnitModel? unit;

  const PurchaseItemProductSummary({
    required this.id,
    this.productCode = '',
    required this.name,
    this.unitId,
    this.unit,
  });

  factory PurchaseItemProductSummary.fromJson(Map<String, dynamic> json) {
    final rawUnit = json['unit'];
    return PurchaseItemProductSummary(
      id: (json['id'] as num?)?.toInt() ?? 0,
      productCode: (json['product_code'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      unitId: (json['unit_id'] as num?)?.toInt(),
      unit:
          rawUnit is Map<String, dynamic> ? UnitModel.fromJson(rawUnit) : null,
    );
  }
}

class PurchaseItemModel {
  final int id;
  final int purchaseId;
  final int productId;
  final String? description;
  final double quantity;
  final double receivedQuantity;
  final double unitCost;
  final double discountAmount;
  final int? taxRateId;
  final double taxRate;
  final double taxAmount;
  final double lineTotal;
  final PurchaseItemProductSummary? product;
  final TaxRateModel? taxRateObj;

  const PurchaseItemModel({
    required this.id,
    this.purchaseId = 0,
    required this.productId,
    this.description,
    this.quantity = 0.0,
    this.receivedQuantity = 0.0,
    this.unitCost = 0.0,
    this.discountAmount = 0.0,
    this.taxRateId,
    this.taxRate = 0.0,
    this.taxAmount = 0.0,
    this.lineTotal = 0.0,
    this.product,
    this.taxRateObj,
  });

  String get formattedQuantity => quantity.toStringAsFixed(3);
  String get formattedUnitCost => unitCost.toStringAsFixed(2);
  String get formattedDiscountAmount => discountAmount.toStringAsFixed(2);
  String get formattedTaxRate => taxRate.toStringAsFixed(2);
  String get formattedTaxAmount => taxAmount.toStringAsFixed(2);
  String get formattedLineTotal => lineTotal.toStringAsFixed(2);

  static double _parseDouble(dynamic raw, [double fallback = 0.0]) {
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw?.toString() ?? '') ?? fallback;
  }

  factory PurchaseItemModel.fromJson(Map<String, dynamic> json) {
    final rawProduct = json['product'];
    final rawTaxRate = json['tax_rate_obj'] ?? json['tax_rate_relation'];
    final rawTaxRateMap = json['tax_rate'] is Map<String, dynamic>
        ? json['tax_rate']
        : rawTaxRate;

    return PurchaseItemModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      purchaseId: (json['purchase_id'] as num?)?.toInt() ?? 0,
      productId: (json['product_id'] as num?)?.toInt() ?? 0,
      description: json['description'] as String?,
      quantity: _parseDouble(json['quantity']),
      receivedQuantity: _parseDouble(json['received_quantity']),
      unitCost: _parseDouble(json['unit_cost']),
      discountAmount: _parseDouble(json['discount_amount']),
      taxRateId: (json['tax_rate_id'] as num?)?.toInt(),
      taxRate: _parseDouble(
        json['tax_rate'] is Map ? null : json['tax_rate'],
      ),
      taxAmount: _parseDouble(json['tax_amount']),
      lineTotal: _parseDouble(json['line_total']),
      product: rawProduct is Map<String, dynamic>
          ? PurchaseItemProductSummary.fromJson(rawProduct)
          : null,
      taxRateObj: rawTaxRateMap is Map<String, dynamic>
          ? TaxRateModel.fromJson(rawTaxRateMap)
          : null,
    );
  }
}

class PurchaseModel {
  static const List<String> allowedStatuses = [
    'draft',
    'received',
    'cancelled'
  ];
  static const List<String> allowedDiscountTypes = ['fixed', 'percentage'];

  final int id;
  final int? companyId;
  final int vendorId;
  final String purchaseNumber;
  final String? vendorInvoiceNumber;
  final String purchaseDate;
  final String? dueDate;
  final String status;
  final double subtotal;
  final String? discountType;
  final double discountValue;
  final double discountAmount;
  final double taxAmount;
  final double additionalCharges;
  final double roundOff;
  final double grandTotal;
  final String? notes;
  final int itemsCount;
  final String? creatorName;
  final PurchaseVendorSummary? vendor;
  final List<PurchaseItemModel> items;
  final DateTime? receivedAt;
  final DateTime? cancelledAt;
  final DateTime? createdAt;

  const PurchaseModel({
    required this.id,
    this.companyId,
    required this.vendorId,
    this.purchaseNumber = '',
    this.vendorInvoiceNumber,
    this.purchaseDate = '',
    this.dueDate,
    this.status = 'draft',
    this.subtotal = 0.0,
    this.discountType,
    this.discountValue = 0.0,
    this.discountAmount = 0.0,
    this.taxAmount = 0.0,
    this.additionalCharges = 0.0,
    this.roundOff = 0.0,
    this.grandTotal = 0.0,
    this.notes,
    this.itemsCount = 0,
    this.creatorName,
    this.vendor,
    this.items = const [],
    this.receivedAt,
    this.cancelledAt,
    this.createdAt,
  });

  bool get isDraft => status == 'draft';
  bool get isReceived => status == 'received';
  bool get isCancelled => status == 'cancelled';

  String get statusLabel {
    switch (status) {
      case 'received':
        return 'Received';
      case 'cancelled':
        return 'Cancelled';
      default:
        return 'Draft';
    }
  }

  String get formattedSubtotal => subtotal.toStringAsFixed(2);
  String get formattedDiscountValue => discountValue.toStringAsFixed(2);
  String get formattedDiscountAmount => discountAmount.toStringAsFixed(2);
  String get formattedTaxAmount => taxAmount.toStringAsFixed(2);
  String get formattedAdditionalCharges => additionalCharges.toStringAsFixed(2);
  String get formattedRoundOff => roundOff.toStringAsFixed(2);
  String get formattedGrandTotal => grandTotal.toStringAsFixed(2);

  static double _parseDouble(dynamic raw, [double fallback = 0.0]) {
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw?.toString() ?? '') ?? fallback;
  }

  factory PurchaseModel.fromJson(Map<String, dynamic> json) {
    final rawVendor = json['vendor'];
    final rawCreator = json['creator'];
    final rawItems = json['items'];
    final parsedItems = rawItems is List
        ? rawItems
            .whereType<Map<String, dynamic>>()
            .map(PurchaseItemModel.fromJson)
            .toList()
        : const <PurchaseItemModel>[];

    final rawReceivedAt = json['received_at'] as String?;
    final rawCancelledAt = json['cancelled_at'] as String?;
    final rawCreatedAt = json['created_at'] as String?;

    return PurchaseModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['company_id'] as num?)?.toInt(),
      vendorId: (json['vendor_id'] as num?)?.toInt() ?? 0,
      purchaseNumber: (json['purchase_number'] as String?) ?? '',
      vendorInvoiceNumber: json['vendor_invoice_number'] as String?,
      purchaseDate: (json['purchase_date'] as String?) ?? '',
      dueDate: json['due_date'] as String?,
      status: (json['status'] as String?) ?? 'draft',
      subtotal: _parseDouble(json['subtotal']),
      discountType: json['discount_type'] as String?,
      discountValue: _parseDouble(json['discount_value']),
      discountAmount: _parseDouble(json['discount_amount']),
      taxAmount: _parseDouble(json['tax_amount']),
      additionalCharges: _parseDouble(json['additional_charges']),
      roundOff: _parseDouble(json['round_off']),
      grandTotal: _parseDouble(json['grand_total']),
      notes: json['notes'] as String?,
      itemsCount: (json['items_count'] as num?)?.toInt() ?? parsedItems.length,
      creatorName: rawCreator is Map<String, dynamic>
          ? rawCreator['name'] as String?
          : null,
      vendor: rawVendor is Map<String, dynamic>
          ? PurchaseVendorSummary.fromJson(rawVendor)
          : null,
      items: parsedItems,
      receivedAt:
          rawReceivedAt != null ? DateTime.tryParse(rawReceivedAt) : null,
      cancelledAt:
          rawCancelledAt != null ? DateTime.tryParse(rawCancelledAt) : null,
      createdAt: rawCreatedAt != null ? DateTime.tryParse(rawCreatedAt) : null,
    );
  }
}
