import 'package:dockrent_app/ui/views/masters/models/unit_model.dart';

class DeliveryChallanCustomerSummary {
  final int id;
  final String customerCode;
  final String name;
  final String? phone;
  final String? shippingAddress;

  const DeliveryChallanCustomerSummary({
    required this.id,
    this.customerCode = '',
    required this.name,
    this.phone,
    this.shippingAddress,
  });

  factory DeliveryChallanCustomerSummary.fromJson(Map<String, dynamic> json) {
    return DeliveryChallanCustomerSummary(
      id: (json['id'] as num?)?.toInt() ?? 0,
      customerCode: (json['customer_code'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      phone: json['phone'] as String?,
      shippingAddress: json['shipping_address'] as String?,
    );
  }
}

class DeliveryChallanProductSummary {
  final int id;
  final String productCode;
  final String name;
  final int? unitId;

  const DeliveryChallanProductSummary({
    required this.id,
    this.productCode = '',
    required this.name,
    this.unitId,
  });

  factory DeliveryChallanProductSummary.fromJson(Map<String, dynamic> json) {
    return DeliveryChallanProductSummary(
      id: (json['id'] as num?)?.toInt() ?? 0,
      productCode: (json['product_code'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      unitId: (json['unit_id'] as num?)?.toInt(),
    );
  }
}

class DeliveryChallanItemModel {
  final int id;
  final int deliveryChallanId;
  final int productId;
  final String? description;
  final double quantity;
  final double deliveredQuantity;
  final int? unitId;
  final DeliveryChallanProductSummary? product;
  final UnitModel? unit;

  const DeliveryChallanItemModel({
    required this.id,
    this.deliveryChallanId = 0,
    required this.productId,
    this.description,
    this.quantity = 0.0,
    this.deliveredQuantity = 0.0,
    this.unitId,
    this.product,
    this.unit,
  });

  String get formattedQuantity => quantity.toStringAsFixed(3);
  String get formattedDeliveredQuantity => deliveredQuantity.toStringAsFixed(3);

  static double _parseDouble(dynamic raw, [double fallback = 0.0]) {
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw?.toString() ?? '') ?? fallback;
  }

  factory DeliveryChallanItemModel.fromJson(Map<String, dynamic> json) {
    final rawProduct = json['product'];
    final rawUnit = json['unit'];
    return DeliveryChallanItemModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      deliveryChallanId: (json['delivery_challan_id'] as num?)?.toInt() ?? 0,
      productId: (json['product_id'] as num?)?.toInt() ?? 0,
      description: json['description'] as String?,
      quantity: _parseDouble(json['quantity']),
      deliveredQuantity: _parseDouble(json['delivered_quantity']),
      unitId: (json['unit_id'] as num?)?.toInt(),
      product: rawProduct is Map<String, dynamic>
          ? DeliveryChallanProductSummary.fromJson(rawProduct)
          : null,
      unit:
          rawUnit is Map<String, dynamic> ? UnitModel.fromJson(rawUnit) : null,
    );
  }
}

class DeliveryChallanModel {
  static const List<String> allowedRecipientTypes = ['customer', 'other'];
  static const List<String> allowedStatuses = [
    'draft',
    'delivered',
    'cancelled',
  ];

  final int id;
  final int? companyId;
  final String challanNumber;
  final String recipientType;
  final int? customerId;
  final String? recipientName;
  final String? recipientPhone;
  final String? recipientAddress;
  final String challanDate;
  final String? expectedDeliveryDate;
  final String status;
  final String? notes;
  final String? terms;
  final int itemsCount;
  final String? creatorName;
  final DeliveryChallanCustomerSummary? customer;
  final List<DeliveryChallanItemModel> items;
  final DateTime? deliveredAt;
  final DateTime? cancelledAt;
  final DateTime? createdAt;

  const DeliveryChallanModel({
    required this.id,
    this.companyId,
    this.challanNumber = '',
    this.recipientType = 'customer',
    this.customerId,
    this.recipientName,
    this.recipientPhone,
    this.recipientAddress,
    this.challanDate = '',
    this.expectedDeliveryDate,
    this.status = 'draft',
    this.notes,
    this.terms,
    this.itemsCount = 0,
    this.creatorName,
    this.customer,
    this.items = const [],
    this.deliveredAt,
    this.cancelledAt,
    this.createdAt,
  });

  bool get isDraft => status == 'draft';
  bool get isDelivered => status == 'delivered';
  bool get isCancelled => status == 'cancelled';
  bool get isCustomerRecipient => recipientType == 'customer';

  String get recipientTypeLabel =>
      recipientType == 'other' ? 'Other' : 'Customer';

  String get displayRecipientName =>
      recipientName ??
      customer?.name ??
      (customerId != null ? 'Customer #$customerId' : '—');

  String get displayRecipientPhone => recipientPhone ?? customer?.phone ?? '—';

  String get statusLabel {
    switch (status) {
      case 'delivered':
        return 'Delivered';
      case 'cancelled':
        return 'Cancelled';
      default:
        return 'Draft';
    }
  }

  factory DeliveryChallanModel.fromJson(Map<String, dynamic> json) {
    final rawCustomer = json['customer'];
    final rawCreator = json['creator'];
    final rawItems = json['items'];
    final parsedItems = rawItems is List
        ? rawItems
            .whereType<Map<String, dynamic>>()
            .map(DeliveryChallanItemModel.fromJson)
            .toList()
        : const <DeliveryChallanItemModel>[];

    final rawDeliveredAt = json['delivered_at'] as String?;
    final rawCancelledAt = json['cancelled_at'] as String?;
    final rawCreatedAt = json['created_at'] as String?;

    return DeliveryChallanModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['company_id'] as num?)?.toInt(),
      challanNumber: (json['challan_number'] as String?) ?? '',
      recipientType: (json['recipient_type'] as String?) ?? 'customer',
      customerId: (json['customer_id'] as num?)?.toInt(),
      recipientName: json['recipient_name'] as String?,
      recipientPhone: json['recipient_phone'] as String?,
      recipientAddress: json['recipient_address'] as String?,
      challanDate: (json['challan_date'] as String?) ?? '',
      expectedDeliveryDate: json['expected_delivery_date'] as String?,
      status: (json['status'] as String?) ?? 'draft',
      notes: json['notes'] as String?,
      terms: json['terms'] as String?,
      itemsCount: (json['items_count'] as num?)?.toInt() ?? parsedItems.length,
      creatorName: rawCreator is Map<String, dynamic>
          ? rawCreator['name'] as String?
          : null,
      customer: rawCustomer is Map<String, dynamic>
          ? DeliveryChallanCustomerSummary.fromJson(rawCustomer)
          : null,
      items: parsedItems,
      deliveredAt:
          rawDeliveredAt != null ? DateTime.tryParse(rawDeliveredAt) : null,
      cancelledAt:
          rawCancelledAt != null ? DateTime.tryParse(rawCancelledAt) : null,
      createdAt: rawCreatedAt != null ? DateTime.tryParse(rawCreatedAt) : null,
    );
  }
}
