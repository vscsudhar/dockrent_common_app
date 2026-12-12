import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_client.dart';
import 'package:dockrent_app/core/network/api_response.dart';
import 'package:dockrent_app/models/common/paginated_result.dart';
import 'package:dockrent_app/ui/views/inventory/models/inventory_adjustment_model.dart';
import 'package:dockrent_app/ui/views/inventory/models/inventory_stock_model.dart';
import 'package:dockrent_app/ui/views/inventory/models/inventory_summary_model.dart';
import 'package:dockrent_app/ui/views/inventory/models/stock_movement_model.dart';

class InventoryAdjustmentItemInput {
  final int productId;
  final double quantity;
  final double unitCost;
  final String? notes;

  const InventoryAdjustmentItemInput({
    required this.productId,
    required this.quantity,
    this.unitCost = 0.0,
    this.notes,
  });

  Map<String, dynamic> toJson() {
    final trimmedNotes = notes?.trim();
    return {
      'product_id': productId,
      'quantity': quantity,
      'unit_cost': unitCost,
      'notes': (trimmedNotes != null && trimmedNotes.isNotEmpty)
          ? trimmedNotes
          : null,
    };
  }
}

class InventoryService {
  final ApiClient _apiClient;

  InventoryService({ApiClient? apiClient})
      : _apiClient = apiClient ?? locator<ApiClient>();

  Future<InventorySummaryModel> getSummary() async {
    final response = await _apiClient.get<InventorySummaryModel>(
      '/inventory/summary',
      dataParser: (raw) =>
          InventorySummaryModel.fromJson(raw as Map<String, dynamic>),
    );

    final summary = response.data;
    if (summary == null) {
      throw StateError('Inventory summary response was empty.');
    }
    return summary;
  }

  Future<PaginatedResult<InventoryStockModel>> getStock({
    String? search,
    int? categoryId,
    int? brandId,
    bool lowStock = false,
    bool outOfStock = false,
    int page = 1,
    int perPage = 15,
    String sortBy = 'name',
    String sortDirection = 'asc',
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'per_page': perPage,
      'sort_by': sortBy,
      'sort_direction': sortDirection,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (categoryId != null) 'category_id': categoryId,
      if (brandId != null) 'brand_id': brandId,
      if (lowStock) 'low_stock': 'true',
      if (outOfStock) 'out_of_stock': 'true',
    };

    final response = await _apiClient.get<List<InventoryStockModel>>(
      '/inventory/stock',
      queryParameters: queryParams,
      dataParser: (raw) {
        if (raw is List) {
          return raw
              .whereType<Map<String, dynamic>>()
              .map(InventoryStockModel.fromJson)
              .toList();
        }
        return const [];
      },
    );

    final items = response.data ?? const [];
    final meta = response.meta ??
        ApiMeta(
          currentPage: page,
          lastPage: 1,
          perPage: perPage,
          total: items.length,
        );

    return PaginatedResult(items: items, meta: meta);
  }

  Future<InventoryProductDetailModel> getProductStock(int productId) async {
    final response = await _apiClient.get<InventoryProductDetailModel>(
      '/inventory/stock/$productId',
      dataParser: (raw) =>
          InventoryProductDetailModel.fromJson(raw as Map<String, dynamic>),
    );

    final detail = response.data;
    if (detail == null) {
      throw StateError('Product stock detail response was empty.');
    }
    return detail;
  }

  Future<PaginatedResult<StockMovementModel>> getMovements({
    int? productId,
    String? movementType,
    String? search,
    int page = 1,
    int perPage = 15,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'per_page': perPage,
      if (productId != null) 'product_id': productId,
      if (movementType != null && movementType.trim().isNotEmpty)
        'movement_type': movementType.trim(),
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
    };

    final response = await _apiClient.get<List<StockMovementModel>>(
      '/inventory/movements',
      queryParameters: queryParams,
      dataParser: (raw) {
        if (raw is List) {
          return raw
              .whereType<Map<String, dynamic>>()
              .map(StockMovementModel.fromJson)
              .toList();
        }
        return const [];
      },
    );

    final items = response.data ?? const [];
    final meta = response.meta ??
        ApiMeta(
          currentPage: page,
          lastPage: 1,
          perPage: perPage,
          total: items.length,
        );

    return PaginatedResult(items: items, meta: meta);
  }

  Future<PaginatedResult<InventoryAdjustmentModel>> getAdjustments({
    String? adjustmentType,
    String? status,
    String? search,
    int page = 1,
    int perPage = 15,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'per_page': perPage,
      if (adjustmentType != null && adjustmentType.trim().isNotEmpty)
        'adjustment_type': adjustmentType.trim(),
      if (status != null && status.trim().isNotEmpty) 'status': status.trim(),
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
    };

    final response = await _apiClient.get<List<InventoryAdjustmentModel>>(
      '/inventory/adjustments',
      queryParameters: queryParams,
      dataParser: (raw) {
        if (raw is List) {
          return raw
              .whereType<Map<String, dynamic>>()
              .map(InventoryAdjustmentModel.fromJson)
              .toList();
        }
        return const [];
      },
    );

    final items = response.data ?? const [];
    final meta = response.meta ??
        ApiMeta(
          currentPage: page,
          lastPage: 1,
          perPage: perPage,
          total: items.length,
        );

    return PaginatedResult(items: items, meta: meta);
  }

  Future<InventoryAdjustmentModel> getAdjustment(int id) async {
    final response = await _apiClient.get<InventoryAdjustmentModel>(
      '/inventory/adjustments/$id',
      dataParser: (raw) =>
          InventoryAdjustmentModel.fromJson(raw as Map<String, dynamic>),
    );

    final adjustment = response.data;
    if (adjustment == null) {
      throw StateError('Adjustment response was empty.');
    }
    return adjustment;
  }

  Future<InventoryAdjustmentModel> createAdjustment({
    required String adjustmentDate,
    required String adjustmentType,
    required String reason,
    String? notes,
    required List<InventoryAdjustmentItemInput> items,
  }) async {
    final trimmedNotes = notes?.trim();
    final response = await _apiClient.post<InventoryAdjustmentModel>(
      '/inventory/adjustments',
      data: {
        'adjustment_date': adjustmentDate,
        'adjustment_type': adjustmentType,
        'reason': reason.trim(),
        'notes': (trimmedNotes != null && trimmedNotes.isNotEmpty)
            ? trimmedNotes
            : null,
        'items': items.map((item) => item.toJson()).toList(),
      },
      dataParser: (raw) =>
          InventoryAdjustmentModel.fromJson(raw as Map<String, dynamic>),
    );

    final adjustment = response.data;
    if (adjustment == null) {
      throw StateError('Create adjustment response was empty.');
    }
    return adjustment;
  }

  Future<InventoryAdjustmentModel> cancelAdjustment(int id) async {
    final response = await _apiClient.post<InventoryAdjustmentModel>(
      '/inventory/adjustments/$id/cancel',
      dataParser: (raw) =>
          InventoryAdjustmentModel.fromJson(raw as Map<String, dynamic>),
    );

    final adjustment = response.data;
    if (adjustment == null) {
      throw StateError('Cancel adjustment response was empty.');
    }
    return adjustment;
  }
}
