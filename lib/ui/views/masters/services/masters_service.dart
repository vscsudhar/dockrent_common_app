import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_client.dart';
import 'package:dockrent_app/core/network/api_response.dart';
import 'package:dockrent_app/models/common/paginated_result.dart';
import 'package:dockrent_app/ui/views/masters/models/brand_model.dart';
import 'package:dockrent_app/ui/views/masters/models/category_model.dart';
import 'package:dockrent_app/ui/views/masters/models/payment_method_model.dart';
import 'package:dockrent_app/ui/views/masters/models/tax_rate_model.dart';
import 'package:dockrent_app/ui/views/masters/models/unit_model.dart';

class MastersService {
  final ApiClient _apiClient;

  MastersService({ApiClient? apiClient})
      : _apiClient = apiClient ?? locator<ApiClient>();

  Future<PaginatedResult<CategoryModel>> getCategories({
    String? search,
    bool? isActive,
    int? parentId,
    int page = 1,
    int perPage = 15,
    String sortBy = 'sort_order',
    String sortDirection = 'asc',
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'per_page': perPage,
      'sort_by': sortBy,
      'sort_direction': sortDirection,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (isActive != null) 'is_active': isActive ? 'true' : 'false',
      if (parentId != null) 'parent_id': parentId,
    };

    final response = await _apiClient.get<List<CategoryModel>>(
      '/masters/categories',
      queryParameters: queryParams,
      dataParser: (raw) {
        if (raw is List) {
          return raw
              .whereType<Map<String, dynamic>>()
              .map(CategoryModel.fromJson)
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

  Future<CategoryModel> getCategory(int id) async {
    final response = await _apiClient.get<CategoryModel>(
      '/masters/categories/$id',
      dataParser: (raw) => CategoryModel.fromJson(raw as Map<String, dynamic>),
    );

    final category = response.data;
    if (category == null) {
      throw StateError('Category response was empty.');
    }
    return category;
  }

  Future<CategoryModel> createCategory({
    required String name,
    required String slug,
    String? description,
    int? parentId,
    int sortOrder = 0,
    bool isActive = true,
  }) async {
    final response = await _apiClient.post<CategoryModel>(
      '/masters/categories',
      data: {
        'name': name.trim(),
        'slug': slug.trim(),
        'description':
            description?.trim().isEmpty == true ? null : description?.trim(),
        'parent_id': parentId,
        'sort_order': sortOrder,
        'is_active': isActive,
      },
      dataParser: (raw) => CategoryModel.fromJson(raw as Map<String, dynamic>),
    );

    final category = response.data;
    if (category == null) {
      throw StateError('Create category response was empty.');
    }
    return category;
  }

  Future<CategoryModel> updateCategory(
    int id, {
    required String name,
    required String slug,
    String? description,
    int? parentId,
    int sortOrder = 0,
    bool isActive = true,
  }) async {
    final response = await _apiClient.put<CategoryModel>(
      '/masters/categories/$id',
      data: {
        'name': name.trim(),
        'slug': slug.trim(),
        'description':
            description?.trim().isEmpty == true ? null : description?.trim(),
        'parent_id': parentId,
        'sort_order': sortOrder,
        'is_active': isActive,
      },
      dataParser: (raw) => CategoryModel.fromJson(raw as Map<String, dynamic>),
    );

    final category = response.data;
    if (category == null) {
      throw StateError('Update category response was empty.');
    }
    return category;
  }

  Future<CategoryModel> updateCategoryStatus(
    int id, {
    required bool isActive,
  }) async {
    final response = await _apiClient.patch<CategoryModel>(
      '/masters/categories/$id/status',
      data: {'is_active': isActive},
      dataParser: (raw) => CategoryModel.fromJson(raw as Map<String, dynamic>),
    );

    final category = response.data;
    if (category == null) {
      throw StateError('Update category status response was empty.');
    }
    return category;
  }

  Future<void> deleteCategory(int id) async {
    await _apiClient.delete<dynamic>('/masters/categories/$id');
  }

  // ---------------------------------------------------------------------------
  // Units
  // ---------------------------------------------------------------------------

  Future<PaginatedResult<UnitModel>> getUnits({
    String? search,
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
      if (isActive != null) 'is_active': isActive ? 'true' : 'false',
    };

    final response = await _apiClient.get<List<UnitModel>>(
      '/masters/units',
      queryParameters: queryParams,
      dataParser: (raw) {
        if (raw is List) {
          return raw
              .whereType<Map<String, dynamic>>()
              .map(UnitModel.fromJson)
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

  Future<UnitModel> getUnit(int id) async {
    final response = await _apiClient.get<UnitModel>(
      '/masters/units/$id',
      dataParser: (raw) => UnitModel.fromJson(raw as Map<String, dynamic>),
    );

    final unit = response.data;
    if (unit == null) {
      throw StateError('Unit response was empty.');
    }
    return unit;
  }

  Future<UnitModel> createUnit({
    required String name,
    required String shortName,
    bool allowDecimal = false,
    bool isActive = true,
  }) async {
    final response = await _apiClient.post<UnitModel>(
      '/masters/units',
      data: {
        'name': name.trim(),
        'short_name': shortName.trim(),
        'allow_decimal': allowDecimal,
        'is_active': isActive,
      },
      dataParser: (raw) => UnitModel.fromJson(raw as Map<String, dynamic>),
    );

    final unit = response.data;
    if (unit == null) {
      throw StateError('Create unit response was empty.');
    }
    return unit;
  }

  Future<UnitModel> updateUnit(
    int id, {
    required String name,
    required String shortName,
    bool allowDecimal = false,
    bool isActive = true,
  }) async {
    final response = await _apiClient.put<UnitModel>(
      '/masters/units/$id',
      data: {
        'name': name.trim(),
        'short_name': shortName.trim(),
        'allow_decimal': allowDecimal,
        'is_active': isActive,
      },
      dataParser: (raw) => UnitModel.fromJson(raw as Map<String, dynamic>),
    );

    final unit = response.data;
    if (unit == null) {
      throw StateError('Update unit response was empty.');
    }
    return unit;
  }

  Future<UnitModel> updateUnitStatus(
    int id, {
    required bool isActive,
  }) async {
    final response = await _apiClient.patch<UnitModel>(
      '/masters/units/$id/status',
      data: {'is_active': isActive},
      dataParser: (raw) => UnitModel.fromJson(raw as Map<String, dynamic>),
    );

    final unit = response.data;
    if (unit == null) {
      throw StateError('Update unit status response was empty.');
    }
    return unit;
  }

  Future<void> deleteUnit(int id) async {
    await _apiClient.delete<dynamic>('/masters/units/$id');
  }

  // ---------------------------------------------------------------------------
  // Brands
  // ---------------------------------------------------------------------------

  Future<PaginatedResult<BrandModel>> getBrands({
    String? search,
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
      if (isActive != null) 'is_active': isActive ? 'true' : 'false',
    };

    final response = await _apiClient.get<List<BrandModel>>(
      '/masters/brands',
      queryParameters: queryParams,
      dataParser: (raw) {
        if (raw is List) {
          return raw
              .whereType<Map<String, dynamic>>()
              .map(BrandModel.fromJson)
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

  Future<BrandModel> getBrand(int id) async {
    final response = await _apiClient.get<BrandModel>(
      '/masters/brands/$id',
      dataParser: (raw) => BrandModel.fromJson(raw as Map<String, dynamic>),
    );

    final brand = response.data;
    if (brand == null) {
      throw StateError('Brand response was empty.');
    }
    return brand;
  }

  Future<BrandModel> createBrand({
    required String name,
    required String slug,
    String? description,
    bool isActive = true,
  }) async {
    final response = await _apiClient.post<BrandModel>(
      '/masters/brands',
      data: {
        'name': name.trim(),
        'slug': slug.trim(),
        'description':
            description?.trim().isEmpty == true ? null : description?.trim(),
        'is_active': isActive,
      },
      dataParser: (raw) => BrandModel.fromJson(raw as Map<String, dynamic>),
    );

    final brand = response.data;
    if (brand == null) {
      throw StateError('Create brand response was empty.');
    }
    return brand;
  }

  Future<BrandModel> updateBrand(
    int id, {
    required String name,
    required String slug,
    String? description,
    bool isActive = true,
  }) async {
    final response = await _apiClient.put<BrandModel>(
      '/masters/brands/$id',
      data: {
        'name': name.trim(),
        'slug': slug.trim(),
        'description':
            description?.trim().isEmpty == true ? null : description?.trim(),
        'is_active': isActive,
      },
      dataParser: (raw) => BrandModel.fromJson(raw as Map<String, dynamic>),
    );

    final brand = response.data;
    if (brand == null) {
      throw StateError('Update brand response was empty.');
    }
    return brand;
  }

  Future<BrandModel> updateBrandStatus(
    int id, {
    required bool isActive,
  }) async {
    final response = await _apiClient.patch<BrandModel>(
      '/masters/brands/$id/status',
      data: {'is_active': isActive},
      dataParser: (raw) => BrandModel.fromJson(raw as Map<String, dynamic>),
    );

    final brand = response.data;
    if (brand == null) {
      throw StateError('Update brand status response was empty.');
    }
    return brand;
  }

  Future<void> deleteBrand(int id) async {
    await _apiClient.delete<dynamic>('/masters/brands/$id');
  }

  // ---------------------------------------------------------------------------
  // Tax Rates
  // ---------------------------------------------------------------------------

  Future<PaginatedResult<TaxRateModel>> getTaxRates({
    String? search,
    bool? isActive,
    int page = 1,
    int perPage = 15,
    String sortBy = 'rate',
    String sortDirection = 'asc',
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'per_page': perPage,
      'sort_by': sortBy,
      'sort_direction': sortDirection,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (isActive != null) 'is_active': isActive ? 'true' : 'false',
    };

    final response = await _apiClient.get<List<TaxRateModel>>(
      '/masters/tax-rates',
      queryParameters: queryParams,
      dataParser: (raw) {
        if (raw is List) {
          return raw
              .whereType<Map<String, dynamic>>()
              .map(TaxRateModel.fromJson)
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

  Future<TaxRateModel> getTaxRate(int id) async {
    final response = await _apiClient.get<TaxRateModel>(
      '/masters/tax-rates/$id',
      dataParser: (raw) => TaxRateModel.fromJson(raw as Map<String, dynamic>),
    );

    final taxRate = response.data;
    if (taxRate == null) {
      throw StateError('Tax rate response was empty.');
    }
    return taxRate;
  }

  Future<TaxRateModel> createTaxRate({
    required String name,
    required String code,
    required double rate,
    String taxType = 'gst',
    bool isDefault = false,
    bool isActive = true,
  }) async {
    final effectiveActive = isDefault ? true : isActive;

    final response = await _apiClient.post<TaxRateModel>(
      '/masters/tax-rates',
      data: {
        'name': name.trim(),
        'code': code.trim(),
        'rate': rate,
        'tax_type': taxType.trim(),
        'is_default': isDefault,
        'is_active': effectiveActive,
      },
      dataParser: (raw) => TaxRateModel.fromJson(raw as Map<String, dynamic>),
    );

    final taxRate = response.data;
    if (taxRate == null) {
      throw StateError('Create tax rate response was empty.');
    }
    return taxRate;
  }

  Future<TaxRateModel> updateTaxRate(
    int id, {
    required String name,
    required String code,
    required double rate,
    String taxType = 'gst',
    bool isDefault = false,
    bool isActive = true,
  }) async {
    final effectiveActive = isDefault ? true : isActive;

    final response = await _apiClient.put<TaxRateModel>(
      '/masters/tax-rates/$id',
      data: {
        'name': name.trim(),
        'code': code.trim(),
        'rate': rate,
        'tax_type': taxType.trim(),
        'is_default': isDefault,
        'is_active': effectiveActive,
      },
      dataParser: (raw) => TaxRateModel.fromJson(raw as Map<String, dynamic>),
    );

    final taxRate = response.data;
    if (taxRate == null) {
      throw StateError('Update tax rate response was empty.');
    }
    return taxRate;
  }

  Future<TaxRateModel> updateTaxRateStatus(
    int id, {
    required bool isActive,
  }) async {
    final response = await _apiClient.patch<TaxRateModel>(
      '/masters/tax-rates/$id/status',
      data: {'is_active': isActive},
      dataParser: (raw) => TaxRateModel.fromJson(raw as Map<String, dynamic>),
    );

    final taxRate = response.data;
    if (taxRate == null) {
      throw StateError('Update tax rate status response was empty.');
    }
    return taxRate;
  }

  Future<void> deleteTaxRate(int id) async {
    await _apiClient.delete<dynamic>('/masters/tax-rates/$id');
  }

  // ---------------------------------------------------------------------------
  // Payment Methods
  // ---------------------------------------------------------------------------

  Future<PaginatedResult<PaymentMethodModel>> getPaymentMethods({
    String? search,
    bool? isActive,
    int page = 1,
    int perPage = 15,
    String sortBy = 'sort_order',
    String sortDirection = 'asc',
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'per_page': perPage,
      'sort_by': sortBy,
      'sort_direction': sortDirection,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (isActive != null) 'is_active': isActive ? 'true' : 'false',
    };

    final response = await _apiClient.get<List<PaymentMethodModel>>(
      '/masters/payment-methods',
      queryParameters: queryParams,
      dataParser: (raw) {
        if (raw is List) {
          return raw
              .whereType<Map<String, dynamic>>()
              .map(PaymentMethodModel.fromJson)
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

  Future<PaymentMethodModel> getPaymentMethod(int id) async {
    final response = await _apiClient.get<PaymentMethodModel>(
      '/masters/payment-methods/$id',
      dataParser: (raw) =>
          PaymentMethodModel.fromJson(raw as Map<String, dynamic>),
    );

    final method = response.data;
    if (method == null) {
      throw StateError('Payment method response was empty.');
    }
    return method;
  }

  Future<PaymentMethodModel> createPaymentMethod({
    required String name,
    required String code,
    required String type,
    int? financialAccountId,
    bool requiresReference = false,
    bool isDefault = false,
    int sortOrder = 0,
    bool isActive = true,
  }) async {
    final effectiveActive = isDefault ? true : isActive;

    final response = await _apiClient.post<PaymentMethodModel>(
      '/masters/payment-methods',
      data: {
        'name': name.trim(),
        'code': code.trim(),
        'type': type.trim(),
        'financial_account_id':
            type.trim() == 'credit' ? null : financialAccountId,
        'requires_reference': requiresReference,
        'is_default': isDefault,
        'sort_order': sortOrder,
        'is_active': effectiveActive,
      },
      dataParser: (raw) =>
          PaymentMethodModel.fromJson(raw as Map<String, dynamic>),
    );

    final method = response.data;
    if (method == null) {
      throw StateError('Create payment method response was empty.');
    }
    return method;
  }

  Future<PaymentMethodModel> updatePaymentMethod(
    int id, {
    required String name,
    required String code,
    required String type,
    int? financialAccountId,
    bool requiresReference = false,
    bool isDefault = false,
    int sortOrder = 0,
    bool isActive = true,
  }) async {
    final effectiveActive = isDefault ? true : isActive;

    final response = await _apiClient.put<PaymentMethodModel>(
      '/masters/payment-methods/$id',
      data: {
        'name': name.trim(),
        'code': code.trim(),
        'type': type.trim(),
        'financial_account_id':
            type.trim() == 'credit' ? null : financialAccountId,
        'requires_reference': requiresReference,
        'is_default': isDefault,
        'sort_order': sortOrder,
        'is_active': effectiveActive,
      },
      dataParser: (raw) =>
          PaymentMethodModel.fromJson(raw as Map<String, dynamic>),
    );

    final method = response.data;
    if (method == null) {
      throw StateError('Update payment method response was empty.');
    }
    return method;
  }

  Future<PaymentMethodModel> updatePaymentMethodStatus(
    int id, {
    required bool isActive,
  }) async {
    final response = await _apiClient.patch<PaymentMethodModel>(
      '/masters/payment-methods/$id/status',
      data: {'is_active': isActive},
      dataParser: (raw) =>
          PaymentMethodModel.fromJson(raw as Map<String, dynamic>),
    );

    final method = response.data;
    if (method == null) {
      throw StateError('Update payment method status response was empty.');
    }
    return method;
  }

  Future<void> deletePaymentMethod(int id) async {
    await _apiClient.delete<dynamic>('/masters/payment-methods/$id');
  }
}
