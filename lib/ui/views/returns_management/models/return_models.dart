class ReturnsSummaryModel {
  final double salesReturnsTotal;
  final int salesReturnsCount;
  final int salesReturnsDraftCount;
  final double purchaseReturnsTotal;
  final int purchaseReturnsCount;
  final int purchaseReturnsDraftCount;

  const ReturnsSummaryModel({
    this.salesReturnsTotal = 0.0,
    this.salesReturnsCount = 0,
    this.salesReturnsDraftCount = 0,
    this.purchaseReturnsTotal = 0.0,
    this.purchaseReturnsCount = 0,
    this.purchaseReturnsDraftCount = 0,
  });

  factory ReturnsSummaryModel.fromJson(Map<String, dynamic> json) {
    return ReturnsSummaryModel(
      salesReturnsTotal: _toDouble(json['sales_returns_total']),
      salesReturnsCount: (json['sales_returns_count'] as num?)?.toInt() ?? 0,
      salesReturnsDraftCount:
          (json['sales_returns_draft_count'] as num?)?.toInt() ?? 0,
      purchaseReturnsTotal: _toDouble(json['purchase_returns_total']),
      purchaseReturnsCount:
          (json['purchase_returns_count'] as num?)?.toInt() ?? 0,
      purchaseReturnsDraftCount:
          (json['purchase_returns_draft_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class EligibleReturnItemModel {
  final int sourceItemId;
  final int? productId;
  final String? productCode;
  final String description;
  final String? unitName;
  final bool allowDecimal;
  final bool trackInventory;
  final double originalQuantity;
  final double returnedQuantity;
  final double remainingQuantity;
  final double unitAmount;
  final double taxPercentage;
  final double lineTotal;

  const EligibleReturnItemModel({
    required this.sourceItemId,
    this.productId,
    this.productCode,
    required this.description,
    this.unitName,
    this.allowDecimal = false,
    this.trackInventory = false,
    this.originalQuantity = 0.0,
    this.returnedQuantity = 0.0,
    this.remainingQuantity = 0.0,
    this.unitAmount = 0.0,
    this.taxPercentage = 0.0,
    this.lineTotal = 0.0,
  });

  factory EligibleReturnItemModel.fromInvoiceJson(Map<String, dynamic> json) {
    return EligibleReturnItemModel(
      sourceItemId: (json['invoice_item_id'] as num?)?.toInt() ?? 0,
      productId: (json['product_id'] as num?)?.toInt(),
      productCode: json['product_code'] as String?,
      description: (json['description'] as String?) ?? '',
      unitName: json['unit_name'] as String?,
      allowDecimal: json['allow_decimal'] == true,
      trackInventory: json['track_inventory'] == true,
      originalQuantity: _toDouble(json['original_quantity']),
      returnedQuantity: _toDouble(json['returned_quantity']),
      remainingQuantity: _toDouble(json['remaining_quantity']),
      unitAmount: _toDouble(json['unit_price']),
      taxPercentage: _toDouble(json['tax_percentage']),
      lineTotal: _toDouble(json['line_total']),
    );
  }

  factory EligibleReturnItemModel.fromPurchaseJson(Map<String, dynamic> json) {
    return EligibleReturnItemModel(
      sourceItemId: (json['purchase_item_id'] as num?)?.toInt() ?? 0,
      productId: (json['product_id'] as num?)?.toInt(),
      description: (json['description'] as String?) ?? '',
      allowDecimal: json['allow_decimal'] == true,
      trackInventory: json['track_inventory'] == true,
      originalQuantity: _toDouble(json['original_quantity']),
      returnedQuantity: _toDouble(json['returned_quantity']),
      remainingQuantity: _toDouble(json['remaining_quantity']),
      unitAmount: _toDouble(json['unit_cost']),
      taxPercentage: _toDouble(json['tax_rate']),
      lineTotal: _toDouble(json['line_total']),
    );
  }
}

class SalesReturnItemModel {
  final int id;
  final int salesReturnId;
  final int invoiceItemId;
  final int? productId;
  final String? productCode;
  final String description;
  final String? unitName;
  final bool allowDecimal;
  final double originalQuantity;
  final double returnQuantity;
  final double unitPrice;
  final double taxPercentage;
  final double taxableAmount;
  final double taxAmount;
  final double lineTotal;

  const SalesReturnItemModel({
    required this.id,
    required this.salesReturnId,
    required this.invoiceItemId,
    this.productId,
    this.productCode,
    required this.description,
    this.unitName,
    this.allowDecimal = false,
    this.originalQuantity = 0.0,
    this.returnQuantity = 0.0,
    this.unitPrice = 0.0,
    this.taxPercentage = 0.0,
    this.taxableAmount = 0.0,
    this.taxAmount = 0.0,
    this.lineTotal = 0.0,
  });

  factory SalesReturnItemModel.fromJson(Map<String, dynamic> json) {
    final unit = json['unit'];
    return SalesReturnItemModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      salesReturnId: (json['sales_return_id'] as num?)?.toInt() ?? 0,
      invoiceItemId: (json['invoice_item_id'] as num?)?.toInt() ?? 0,
      productId: (json['product_id'] as num?)?.toInt(),
      productCode: json['product_code'] as String?,
      description: (json['description'] as String?) ?? '',
      unitName: json['unit_name'] as String?,
      allowDecimal:
          unit is Map<String, dynamic> && unit['allow_decimal'] == true,
      originalQuantity: _toDouble(json['original_quantity']),
      returnQuantity: _toDouble(json['return_quantity']),
      unitPrice: _toDouble(json['unit_price']),
      taxPercentage: _toDouble(json['tax_percentage']),
      taxableAmount: _toDouble(json['taxable_amount']),
      taxAmount: _toDouble(json['tax_amount']),
      lineTotal: _toDouble(json['line_total']),
    );
  }
}

class SalesReturnModel {
  final int id;
  final int? companyId;
  final String returnNumber;
  final int invoiceId;
  final String invoiceNumber;
  final int? customerId;
  final String customerName;
  final String returnDate;
  final String status;
  final String settlementStatus;
  final String? reason;
  final String? notes;
  final double subtotal;
  final double taxAmount;
  final double totalAmount;
  final String? creatorName;
  final String? processorName;
  final String? processedAt;
  final String? cancellerName;
  final String? cancelledAt;
  final List<SalesReturnItemModel> items;

  const SalesReturnModel({
    required this.id,
    this.companyId,
    required this.returnNumber,
    required this.invoiceId,
    required this.invoiceNumber,
    this.customerId,
    required this.customerName,
    required this.returnDate,
    required this.status,
    required this.settlementStatus,
    this.reason,
    this.notes,
    this.subtotal = 0.0,
    this.taxAmount = 0.0,
    this.totalAmount = 0.0,
    this.creatorName,
    this.processorName,
    this.processedAt,
    this.cancellerName,
    this.cancelledAt,
    this.items = const [],
  });

  bool get isDraft => status == 'draft';
  bool get isProcessed => status == 'processed';
  bool get isCancelled => status == 'cancelled';
  bool get canEdit => isDraft;
  bool get canDelete => isDraft;
  bool get canProcess => isDraft;
  bool get canCancel => isDraft || isProcessed;

  factory SalesReturnModel.fromJson(Map<String, dynamic> json) {
    final creator = json['creator'];
    final processor = json['processor'];
    final canceller = json['canceller'];
    final rawItems = json['items'];

    return SalesReturnModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['company_id'] as num?)?.toInt(),
      returnNumber: (json['return_number'] as String?) ?? '',
      invoiceId: (json['invoice_id'] as num?)?.toInt() ?? 0,
      invoiceNumber: (json['invoice_number'] as String?) ?? '',
      customerId: (json['customer_id'] as num?)?.toInt(),
      customerName: (json['customer_name'] as String?) ?? '',
      returnDate: (json['return_date'] as String?) ?? '',
      status: (json['status'] as String?) ?? 'draft',
      settlementStatus: (json['settlement_status'] as String?) ?? 'pending',
      reason: json['reason'] as String?,
      notes: json['notes'] as String?,
      subtotal: _toDouble(json['subtotal']),
      taxAmount: _toDouble(json['tax_amount']),
      totalAmount: _toDouble(json['total_amount']),
      creatorName:
          creator is Map<String, dynamic> ? creator['name'] as String? : null,
      processorName: processor is Map<String, dynamic>
          ? processor['name'] as String?
          : null,
      processedAt: json['processed_at'] as String?,
      cancellerName: canceller is Map<String, dynamic>
          ? canceller['name'] as String?
          : null,
      cancelledAt: json['cancelled_at'] as String?,
      items: rawItems is List
          ? rawItems
              .whereType<Map<String, dynamic>>()
              .map(SalesReturnItemModel.fromJson)
              .toList()
          : const [],
    );
  }
}

class PurchaseReturnItemModel {
  final int id;
  final int purchaseReturnId;
  final int purchaseItemId;
  final int? productId;
  final String description;
  final double originalQuantity;
  final double returnQuantity;
  final double unitCost;
  final double taxRate;
  final double taxableAmount;
  final double taxAmount;
  final double lineTotal;

  const PurchaseReturnItemModel({
    required this.id,
    required this.purchaseReturnId,
    required this.purchaseItemId,
    this.productId,
    required this.description,
    this.originalQuantity = 0.0,
    this.returnQuantity = 0.0,
    this.unitCost = 0.0,
    this.taxRate = 0.0,
    this.taxableAmount = 0.0,
    this.taxAmount = 0.0,
    this.lineTotal = 0.0,
  });

  factory PurchaseReturnItemModel.fromJson(Map<String, dynamic> json) {
    return PurchaseReturnItemModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      purchaseReturnId: (json['purchase_return_id'] as num?)?.toInt() ?? 0,
      purchaseItemId: (json['purchase_item_id'] as num?)?.toInt() ?? 0,
      productId: (json['product_id'] as num?)?.toInt(),
      description: (json['description'] as String?) ?? '',
      originalQuantity: _toDouble(json['original_quantity']),
      returnQuantity: _toDouble(json['return_quantity']),
      unitCost: _toDouble(json['unit_cost']),
      taxRate: _toDouble(json['tax_rate']),
      taxableAmount: _toDouble(json['taxable_amount']),
      taxAmount: _toDouble(json['tax_amount']),
      lineTotal: _toDouble(json['line_total']),
    );
  }
}

class PurchaseReturnModel {
  final int id;
  final int? companyId;
  final String returnNumber;
  final int purchaseId;
  final String purchaseNumber;
  final int vendorId;
  final String vendorName;
  final String returnDate;
  final String status;
  final String settlementStatus;
  final String? reason;
  final String? notes;
  final double subtotal;
  final double taxAmount;
  final double totalAmount;
  final String? creatorName;
  final String? processorName;
  final String? processedAt;
  final String? cancellerName;
  final String? cancelledAt;
  final List<PurchaseReturnItemModel> items;

  const PurchaseReturnModel({
    required this.id,
    this.companyId,
    required this.returnNumber,
    required this.purchaseId,
    required this.purchaseNumber,
    required this.vendorId,
    required this.vendorName,
    required this.returnDate,
    required this.status,
    required this.settlementStatus,
    this.reason,
    this.notes,
    this.subtotal = 0.0,
    this.taxAmount = 0.0,
    this.totalAmount = 0.0,
    this.creatorName,
    this.processorName,
    this.processedAt,
    this.cancellerName,
    this.cancelledAt,
    this.items = const [],
  });

  bool get isDraft => status == 'draft';
  bool get isProcessed => status == 'processed';
  bool get isCancelled => status == 'cancelled';
  bool get canEdit => isDraft;
  bool get canDelete => isDraft;
  bool get canProcess => isDraft;
  bool get canCancel => isDraft || isProcessed;

  factory PurchaseReturnModel.fromJson(Map<String, dynamic> json) {
    final creator = json['creator'];
    final processor = json['processor'];
    final canceller = json['canceller'];
    final rawItems = json['items'];

    return PurchaseReturnModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['company_id'] as num?)?.toInt(),
      returnNumber: (json['return_number'] as String?) ?? '',
      purchaseId: (json['purchase_id'] as num?)?.toInt() ?? 0,
      purchaseNumber: (json['purchase_number'] as String?) ?? '',
      vendorId: (json['vendor_id'] as num?)?.toInt() ?? 0,
      vendorName: (json['vendor_name'] as String?) ?? '',
      returnDate: (json['return_date'] as String?) ?? '',
      status: (json['status'] as String?) ?? 'draft',
      settlementStatus: (json['settlement_status'] as String?) ?? 'pending',
      reason: json['reason'] as String?,
      notes: json['notes'] as String?,
      subtotal: _toDouble(json['subtotal']),
      taxAmount: _toDouble(json['tax_amount']),
      totalAmount: _toDouble(json['total_amount']),
      creatorName:
          creator is Map<String, dynamic> ? creator['name'] as String? : null,
      processorName: processor is Map<String, dynamic>
          ? processor['name'] as String?
          : null,
      processedAt: json['processed_at'] as String?,
      cancellerName: canceller is Map<String, dynamic>
          ? canceller['name'] as String?
          : null,
      cancelledAt: json['cancelled_at'] as String?,
      items: rawItems is List
          ? rawItems
              .whereType<Map<String, dynamic>>()
              .map(PurchaseReturnItemModel.fromJson)
              .toList()
          : const [],
    );
  }
}

double _toDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0.0;
  return 0.0;
}
