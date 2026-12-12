class InventorySummaryModel {
  final int totalTrackedProducts;
  final double totalStockQuantity;
  final int lowStockCount;
  final int outOfStockCount;
  final double? inventoryValuation;

  const InventorySummaryModel({
    this.totalTrackedProducts = 0,
    this.totalStockQuantity = 0.0,
    this.lowStockCount = 0,
    this.outOfStockCount = 0,
    this.inventoryValuation,
  });

  String get formattedTotalStockQuantity =>
      totalStockQuantity.toStringAsFixed(3);

  String? get formattedInventoryValuation =>
      inventoryValuation?.toStringAsFixed(2);

  static double _parseDouble(dynamic raw, [double fallback = 0.0]) {
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw?.toString() ?? '') ?? fallback;
  }

  factory InventorySummaryModel.fromJson(Map<String, dynamic> json) {
    final rawVal = json['inventory_valuation'];
    final parsedVal = rawVal == null
        ? null
        : (rawVal is num
            ? rawVal.toDouble()
            : double.tryParse(rawVal.toString()));

    return InventorySummaryModel(
      totalTrackedProducts:
          (json['total_tracked_products'] as num?)?.toInt() ?? 0,
      totalStockQuantity: _parseDouble(json['total_stock_quantity']),
      lowStockCount: (json['low_stock_count'] as num?)?.toInt() ?? 0,
      outOfStockCount: (json['out_of_stock_count'] as num?)?.toInt() ?? 0,
      inventoryValuation: parsedVal,
    );
  }
}
