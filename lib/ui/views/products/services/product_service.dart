import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_client.dart';
import 'package:dockrent_app/core/network/api_response.dart';
import 'package:dockrent_app/models/common/paginated_result.dart';
import 'package:dockrent_app/ui/views/products/models/product_model.dart';

class ProductService {
  final ApiClient _apiClient;

  ProductService({ApiClient? apiClient})
      : _apiClient = apiClient ?? locator<ApiClient>();

  Future<PaginatedResult<ProductModel>> getProducts({
    String? search,
    String? productType,
    int? categoryId,
    int? brandId,
    int? unitId,
    int? taxRateId,
    bool? isActive,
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
      if (productType != null && productType.trim().isNotEmpty)
        'product_type': productType.trim(),
      if (categoryId != null) 'category_id': categoryId,
      if (brandId != null) 'brand_id': brandId,
      if (unitId != null) 'unit_id': unitId,
      if (taxRateId != null) 'tax_rate_id': taxRateId,
      if (isActive != null) 'is_active': isActive ? 'true' : 'false',
    };

    final response = await _apiClient.get<List<ProductModel>>(
      '/products',
      queryParameters: queryParams,
      dataParser: (raw) {
        if (raw is List) {
          return raw
              .whereType<Map<String, dynamic>>()
              .map(ProductModel.fromJson)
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

  Future<ProductModel> getProduct(int id) async {
    final response = await _apiClient.get<ProductModel>(
      '/products/$id',
      dataParser: (raw) => ProductModel.fromJson(raw as Map<String, dynamic>),
    );

    final product = response.data;
    if (product == null) {
      throw StateError('Product response was empty.');
    }
    return product;
  }

  Future<ProductModel> createProduct({
    required String productType,
    required String name,
    String? productCode,
    String? barcode,
    String? description,
    int? categoryId,
    int? brandId,
    required int unitId,
    int? taxRateId,
    double purchasePrice = 0.0,
    double sellingPrice = 0.0,
    double mrp = 0.0,
    bool taxInclusive = false,
    bool trackInventory = true,
    double minimumStock = 0.0,
    double openingStock = 0.0,
    String? notes,
    bool isActive = true,
  }) async {
    final response = await _apiClient.post<ProductModel>(
      '/products',
      data: _buildPayload(
        productType: productType,
        name: name,
        productCode: productCode,
        barcode: barcode,
        description: description,
        categoryId: categoryId,
        brandId: brandId,
        unitId: unitId,
        taxRateId: taxRateId,
        purchasePrice: purchasePrice,
        sellingPrice: sellingPrice,
        mrp: mrp,
        taxInclusive: taxInclusive,
        trackInventory: trackInventory,
        minimumStock: minimumStock,
        openingStock: openingStock,
        notes: notes,
        isActive: isActive,
      ),
      dataParser: (raw) => ProductModel.fromJson(raw as Map<String, dynamic>),
    );

    final product = response.data;
    if (product == null) {
      throw StateError('Create product response was empty.');
    }
    return product;
  }

  Future<ProductModel> updateProduct(
    int id, {
    required String productType,
    required String name,
    String? productCode,
    String? barcode,
    String? description,
    int? categoryId,
    int? brandId,
    required int unitId,
    int? taxRateId,
    double purchasePrice = 0.0,
    double sellingPrice = 0.0,
    double mrp = 0.0,
    bool taxInclusive = false,
    bool trackInventory = true,
    double minimumStock = 0.0,
    double openingStock = 0.0,
    String? notes,
    bool isActive = true,
  }) async {
    final response = await _apiClient.put<ProductModel>(
      '/products/$id',
      data: _buildPayload(
        productType: productType,
        name: name,
        productCode: productCode,
        barcode: barcode,
        description: description,
        categoryId: categoryId,
        brandId: brandId,
        unitId: unitId,
        taxRateId: taxRateId,
        purchasePrice: purchasePrice,
        sellingPrice: sellingPrice,
        mrp: mrp,
        taxInclusive: taxInclusive,
        trackInventory: trackInventory,
        minimumStock: minimumStock,
        openingStock: openingStock,
        notes: notes,
        isActive: isActive,
      ),
      dataParser: (raw) => ProductModel.fromJson(raw as Map<String, dynamic>),
    );

    final product = response.data;
    if (product == null) {
      throw StateError('Update product response was empty.');
    }
    return product;
  }

  Future<ProductModel> updateProductStatus(int id, bool isActive) async {
    final response = await _apiClient.patch<ProductModel>(
      '/products/$id/status',
      data: {'is_active': isActive},
      dataParser: (raw) => ProductModel.fromJson(raw as Map<String, dynamic>),
    );

    final product = response.data;
    if (product == null) {
      throw StateError('Update product status response was empty.');
    }
    return product;
  }

  Future<void> deleteProduct(int id) async {
    await _apiClient.delete<dynamic>('/products/$id');
  }

  Map<String, dynamic> _buildPayload({
    required String productType,
    required String name,
    String? productCode,
    String? barcode,
    String? description,
    int? categoryId,
    int? brandId,
    required int unitId,
    int? taxRateId,
    required double purchasePrice,
    required double sellingPrice,
    required double mrp,
    required bool taxInclusive,
    required bool trackInventory,
    required double minimumStock,
    required double openingStock,
    String? notes,
    required bool isActive,
  }) {
    String? normalize(String? value) {
      final trimmed = value?.trim();
      if (trimmed == null || trimmed.isEmpty) return null;
      return trimmed;
    }

    final normalizedCode = normalize(productCode);

    return <String, dynamic>{
      'product_type': productType,
      if (normalizedCode != null) 'product_code': normalizedCode,
      'barcode': normalize(barcode),
      'name': name.trim(),
      'description': normalize(description),
      'category_id': categoryId,
      'brand_id': brandId,
      'unit_id': unitId,
      'tax_rate_id': taxRateId,
      'purchase_price': purchasePrice,
      'selling_price': sellingPrice,
      'mrp': mrp,
      'tax_inclusive': taxInclusive,
      'track_inventory': trackInventory,
      'minimum_stock': minimumStock,
      'opening_stock': openingStock,
      'notes': normalize(notes),
      'is_active': isActive,
    };
  }
}
