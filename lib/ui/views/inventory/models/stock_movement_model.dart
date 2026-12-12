import 'package:dockrent_app/ui/views/masters/models/unit_model.dart';

class StockMovementProductSummary {
  final int id;
  final String name;
  final String productCode;
  final UnitModel? unit;

  const StockMovementProductSummary({
    required this.id,
    required this.name,
    this.productCode = '',
    this.unit,
  });

  factory StockMovementProductSummary.fromJson(Map<String, dynamic> json) {
    final rawUnit = json['unit'];
    return StockMovementProductSummary(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      productCode: (json['product_code'] as String?) ?? '',
      unit:
          rawUnit is Map<String, dynamic> ? UnitModel.fromJson(rawUnit) : null,
    );
  }
}

class StockMovementModel {
  static const List<String> allowedTypes = [
    'opening',
    'purchase',
    'sale',
    'sale_return',
    'purchase_return',
    'adjustment_in',
    'adjustment_out',
    'transfer_in',
    'transfer_out',
  ];

  final int id;
  final int productId;
  final String movementType;
  final String? referenceType;
  final int? referenceId;
  final double quantityIn;
  final double quantityOut;
  final double balanceAfter;
  final double unitCost;
  final String? notes;
  final String? creatorName;
  final StockMovementProductSummary? product;
  final DateTime? createdAt;

  const StockMovementModel({
    required this.id,
    required this.productId,
    required this.movementType,
    this.referenceType,
    this.referenceId,
    this.quantityIn = 0.0,
    this.quantityOut = 0.0,
    this.balanceAfter = 0.0,
    this.unitCost = 0.0,
    this.notes,
    this.creatorName,
    this.product,
    this.createdAt,
  });

  String get movementTypeLabel {
    switch (movementType) {
      case 'opening':
        return 'Opening';
      case 'purchase':
        return 'Purchase';
      case 'sale':
        return 'Sale';
      case 'sale_return':
        return 'Sale Return';
      case 'purchase_return':
        return 'Purchase Return';
      case 'adjustment_in':
        return 'Adjustment In';
      case 'adjustment_out':
        return 'Adjustment Out';
      case 'transfer_in':
        return 'Transfer In';
      case 'transfer_out':
        return 'Transfer Out';
      default:
        return movementType;
    }
  }

  String get referenceLabel {
    if (referenceType == null || referenceType!.isEmpty) return '—';
    if (referenceId != null) return '$referenceType #$referenceId';
    return referenceType!;
  }

  String get formattedQuantityIn => quantityIn.toStringAsFixed(3);
  String get formattedQuantityOut => quantityOut.toStringAsFixed(3);
  String get formattedBalanceAfter => balanceAfter.toStringAsFixed(3);
  String get formattedUnitCost => unitCost.toStringAsFixed(2);

  static double _parseDouble(dynamic raw, [double fallback = 0.0]) {
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw?.toString() ?? '') ?? fallback;
  }

  factory StockMovementModel.fromJson(Map<String, dynamic> json) {
    final rawProduct = json['product'];
    final rawCreator = json['creator'];
    final rawCreatedAt = json['created_at'] as String?;

    return StockMovementModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      productId: (json['product_id'] as num?)?.toInt() ?? 0,
      movementType: (json['movement_type'] as String?) ?? '',
      referenceType: json['reference_type'] as String?,
      referenceId: (json['reference_id'] as num?)?.toInt(),
      quantityIn: _parseDouble(json['quantity_in']),
      quantityOut: _parseDouble(json['quantity_out']),
      balanceAfter: _parseDouble(json['balance_after']),
      unitCost: _parseDouble(json['unit_cost']),
      notes: json['notes'] as String?,
      creatorName: rawCreator is Map<String, dynamic>
          ? rawCreator['name'] as String?
          : null,
      product: rawProduct is Map<String, dynamic>
          ? StockMovementProductSummary.fromJson(rawProduct)
          : null,
      createdAt: rawCreatedAt != null ? DateTime.tryParse(rawCreatedAt) : null,
    );
  }
}
