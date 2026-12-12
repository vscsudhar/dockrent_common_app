import 'package:dockrent_app/ui/views/masters/models/brand_model.dart';
import 'package:dockrent_app/ui/views/masters/models/category_model.dart';
import 'package:dockrent_app/ui/views/masters/models/unit_model.dart';
import 'package:dockrent_app/ui/views/inventory/models/stock_movement_model.dart';

class InventoryStockModel {
  final int id;
  final String productCode;
  final String? barcode;
  final String name;
  final int? categoryId;
  final int? brandId;
  final int unitId;
  final CategoryModel? category;
  final BrandModel? brand;
  final UnitModel? unit;
  final double purchasePrice;
  final double sellingPrice;
  final double minimumStock;
  final double currentStock;
  final bool isActive;

  const InventoryStockModel({
    required this.id,
    this.productCode = '',
    this.barcode,
    required this.name,
    this.categoryId,
    this.brandId,
    required this.unitId,
    this.category,
    this.brand,
    this.unit,
    this.purchasePrice = 0.0,
    this.sellingPrice = 0.0,
    this.minimumStock = 0.0,
    this.currentStock = 0.0,
    this.isActive = true,
  });

  bool get isOutOfStock => currentStock <= 0;
  bool get isLowStock =>
      !isOutOfStock && minimumStock > 0 && currentStock <= minimumStock;

  String get stockStatusLabel {
    if (isOutOfStock) return 'Out of Stock';
    if (isLowStock) return 'Low Stock';
    return 'In Stock';
  }

  String get formattedCurrentStock => currentStock.toStringAsFixed(3);
  String get formattedMinimumStock => minimumStock.toStringAsFixed(3);
  String get formattedSellingPrice => sellingPrice.toStringAsFixed(2);
  String get formattedPurchasePrice => purchasePrice.toStringAsFixed(2);
  double? get stockValuation =>
      purchasePrice > 0 ? currentStock * purchasePrice : null;

  static double _parseDouble(dynamic raw, [double fallback = 0.0]) {
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw?.toString() ?? '') ?? fallback;
  }

  factory InventoryStockModel.fromJson(Map<String, dynamic> json) {
    final rawCategory = json['category'];
    final rawBrand = json['brand'];
    final rawUnit = json['unit'];

    return InventoryStockModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      productCode: (json['product_code'] as String?) ?? '',
      barcode: json['barcode'] as String?,
      name: (json['name'] as String?) ?? '',
      categoryId: (json['category_id'] as num?)?.toInt(),
      brandId: (json['brand_id'] as num?)?.toInt(),
      unitId: (json['unit_id'] as num?)?.toInt() ?? 0,
      category: rawCategory is Map<String, dynamic>
          ? CategoryModel.fromJson(rawCategory)
          : null,
      brand: rawBrand is Map<String, dynamic>
          ? BrandModel.fromJson(rawBrand)
          : null,
      unit:
          rawUnit is Map<String, dynamic> ? UnitModel.fromJson(rawUnit) : null,
      purchasePrice: _parseDouble(json['purchase_price']),
      sellingPrice: _parseDouble(json['selling_price']),
      minimumStock: _parseDouble(json['minimum_stock']),
      currentStock: _parseDouble(json['current_stock']),
      isActive: json['is_active'] is bool ? json['is_active'] as bool : true,
    );
  }
}

class InventoryProductDetailModel {
  final InventoryStockModel product;
  final double currentStock;
  final List<StockMovementModel> recentMovements;

  const InventoryProductDetailModel({
    required this.product,
    required this.currentStock,
    this.recentMovements = const [],
  });

  factory InventoryProductDetailModel.fromJson(Map<String, dynamic> json) {
    final productJson = (json['product'] as Map<String, dynamic>?) ?? const {};
    final rawCurrentStock = json['current_stock'];
    final parsedStock = rawCurrentStock is num
        ? rawCurrentStock.toDouble()
        : double.tryParse(rawCurrentStock?.toString() ?? '') ?? 0.0;

    final mergedProductJson = Map<String, dynamic>.from(productJson);
    mergedProductJson['current_stock'] ??= parsedStock;

    final rawMovements = json['recent_movements'];
    final movements = rawMovements is List
        ? rawMovements
            .whereType<Map<String, dynamic>>()
            .map(StockMovementModel.fromJson)
            .toList()
        : const <StockMovementModel>[];

    return InventoryProductDetailModel(
      product: InventoryStockModel.fromJson(mergedProductJson),
      currentStock: parsedStock,
      recentMovements: movements,
    );
  }
}
