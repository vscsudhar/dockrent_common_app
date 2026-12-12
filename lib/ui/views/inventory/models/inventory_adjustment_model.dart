import 'package:dockrent_app/ui/views/inventory/models/stock_movement_model.dart';

class InventoryAdjustmentItemModel {
  final int id;
  final int adjustmentId;
  final int productId;
  final double quantity;
  final double unitCost;
  final String? notes;
  final StockMovementProductSummary? product;

  const InventoryAdjustmentItemModel({
    required this.id,
    required this.adjustmentId,
    required this.productId,
    this.quantity = 0.0,
    this.unitCost = 0.0,
    this.notes,
    this.product,
  });

  String get formattedQuantity => quantity.toStringAsFixed(3);
  String get formattedUnitCost => unitCost.toStringAsFixed(2);

  static double _parseDouble(dynamic raw, [double fallback = 0.0]) {
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw?.toString() ?? '') ?? fallback;
  }

  factory InventoryAdjustmentItemModel.fromJson(Map<String, dynamic> json) {
    final rawProduct = json['product'];
    return InventoryAdjustmentItemModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      adjustmentId: (json['adjustment_id'] as num?)?.toInt() ?? 0,
      productId: (json['product_id'] as num?)?.toInt() ?? 0,
      quantity: _parseDouble(json['quantity']),
      unitCost: _parseDouble(json['unit_cost']),
      notes: json['notes'] as String?,
      product: rawProduct is Map<String, dynamic>
          ? StockMovementProductSummary.fromJson(rawProduct)
          : null,
    );
  }
}

class InventoryAdjustmentModel {
  static const List<String> allowedTypes = ['increase', 'decrease'];
  static const List<String> allowedStatuses = ['completed', 'cancelled'];

  final int id;
  final String adjustmentNumber;
  final String adjustmentDate;
  final String adjustmentType;
  final String reason;
  final String? notes;
  final String status;
  final String? creatorName;
  final List<InventoryAdjustmentItemModel> items;
  final DateTime? createdAt;

  const InventoryAdjustmentModel({
    required this.id,
    this.adjustmentNumber = '',
    this.adjustmentDate = '',
    this.adjustmentType = 'increase',
    this.reason = '',
    this.notes,
    this.status = 'completed',
    this.creatorName,
    this.items = const [],
    this.createdAt,
  });

  bool get isCompleted => status == 'completed';
  bool get isCancelled => status == 'cancelled';
  String get adjustmentTypeLabel =>
      adjustmentType == 'decrease' ? 'Decrease' : 'Increase';
  String get statusLabel => isCancelled ? 'Cancelled' : 'Completed';

  factory InventoryAdjustmentModel.fromJson(Map<String, dynamic> json) {
    final rawCreator = json['creator'];
    final rawItems = json['items'];
    final rawCreatedAt = json['created_at'] as String?;

    return InventoryAdjustmentModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      adjustmentNumber: (json['adjustment_number'] as String?) ?? '',
      adjustmentDate: (json['adjustment_date'] as String?) ?? '',
      adjustmentType: (json['adjustment_type'] as String?) ?? 'increase',
      reason: (json['reason'] as String?) ?? '',
      notes: json['notes'] as String?,
      status: (json['status'] as String?) ?? 'completed',
      creatorName: rawCreator is Map<String, dynamic>
          ? rawCreator['name'] as String?
          : null,
      items: rawItems is List
          ? rawItems
              .whereType<Map<String, dynamic>>()
              .map(InventoryAdjustmentItemModel.fromJson)
              .toList()
          : const [],
      createdAt: rawCreatedAt != null ? DateTime.tryParse(rawCreatedAt) : null,
    );
  }
}
