import 'package:dockrent_app/ui/views/masters/models/brand_model.dart';
import 'package:dockrent_app/ui/views/masters/models/category_model.dart';
import 'package:dockrent_app/ui/views/masters/models/tax_rate_model.dart';
import 'package:dockrent_app/ui/views/masters/models/unit_model.dart';

class ProductModel {
  static const List<String> allowedTypes = ['product', 'service'];

  final int id;
  final int? companyId;
  final String productType;
  final String productCode;
  final String? barcode;
  final String name;
  final String? description;
  final int? categoryId;
  final int? brandId;
  final int unitId;
  final int? taxRateId;
  final CategoryModel? category;
  final BrandModel? brand;
  final UnitModel? unit;
  final TaxRateModel? taxRate;
  final double purchasePrice;
  final double sellingPrice;
  final double mrp;
  final bool taxInclusive;
  final bool trackInventory;
  final double minimumStock;
  final double openingStock;
  final String? imagePath;
  final String? notes;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ProductModel({
    required this.id,
    this.companyId,
    this.productType = 'product',
    this.productCode = '',
    this.barcode,
    required this.name,
    this.description,
    this.categoryId,
    this.brandId,
    required this.unitId,
    this.taxRateId,
    this.category,
    this.brand,
    this.unit,
    this.taxRate,
    this.purchasePrice = 0.0,
    this.sellingPrice = 0.0,
    this.mrp = 0.0,
    this.taxInclusive = false,
    this.trackInventory = true,
    this.minimumStock = 0.0,
    this.openingStock = 0.0,
    this.imagePath,
    this.notes,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  String get productTypeLabel =>
      productType == 'service' ? 'Service' : 'Product';

  String get formattedPurchasePrice => purchasePrice.toStringAsFixed(2);
  String get formattedSellingPrice => sellingPrice.toStringAsFixed(2);
  String get formattedMrp => mrp.toStringAsFixed(2);
  String get formattedMinimumStock => minimumStock.toStringAsFixed(3);
  String get formattedOpeningStock => openingStock.toStringAsFixed(3);

  static double _parseDouble(dynamic raw, [double fallback = 0.0]) {
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw?.toString() ?? '') ?? fallback;
  }

  static bool _parseBool(dynamic raw, bool fallback) {
    if (raw is bool) return raw;
    if (raw is num) return raw != 0;
    if (raw is String) {
      final lower = raw.toLowerCase().trim();
      if (lower == 'true' || lower == '1') return true;
      if (lower == 'false' || lower == '0') return false;
    }
    return fallback;
  }

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final rawCategory = json['category'];
    final rawBrand = json['brand'];
    final rawUnit = json['unit'];
    final rawTaxRate = json['tax_rate'];
    final rawCreatedAt = json['created_at'] as String?;
    final rawUpdatedAt = json['updated_at'] as String?;

    return ProductModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['company_id'] as num?)?.toInt(),
      productType: (json['product_type'] as String?) ?? 'product',
      productCode: (json['product_code'] as String?) ?? '',
      barcode: json['barcode'] as String?,
      name: (json['name'] as String?) ?? '',
      description: json['description'] as String?,
      categoryId: (json['category_id'] as num?)?.toInt(),
      brandId: (json['brand_id'] as num?)?.toInt(),
      unitId: (json['unit_id'] as num?)?.toInt() ?? 0,
      taxRateId: (json['tax_rate_id'] as num?)?.toInt(),
      category: rawCategory is Map<String, dynamic>
          ? CategoryModel.fromJson(rawCategory)
          : null,
      brand: rawBrand is Map<String, dynamic>
          ? BrandModel.fromJson(rawBrand)
          : null,
      unit:
          rawUnit is Map<String, dynamic> ? UnitModel.fromJson(rawUnit) : null,
      taxRate: rawTaxRate is Map<String, dynamic>
          ? TaxRateModel.fromJson(rawTaxRate)
          : null,
      purchasePrice: _parseDouble(json['purchase_price']),
      sellingPrice: _parseDouble(json['selling_price']),
      mrp: _parseDouble(json['mrp']),
      taxInclusive: _parseBool(json['tax_inclusive'], false),
      trackInventory: _parseBool(json['track_inventory'], true),
      minimumStock: _parseDouble(json['minimum_stock']),
      openingStock: _parseDouble(json['opening_stock']),
      imagePath: json['image_path'] as String?,
      notes: json['notes'] as String?,
      isActive: _parseBool(json['is_active'], true),
      createdAt: rawCreatedAt != null ? DateTime.tryParse(rawCreatedAt) : null,
      updatedAt: rawUpdatedAt != null ? DateTime.tryParse(rawUpdatedAt) : null,
    );
  }
}
