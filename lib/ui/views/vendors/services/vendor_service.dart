import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_client.dart';
import 'package:dockrent_app/core/network/api_response.dart';
import 'package:dockrent_app/models/common/paginated_result.dart';
import 'package:dockrent_app/ui/views/vendors/models/vendor_model.dart';

class VendorService {
  final ApiClient _apiClient;

  VendorService({ApiClient? apiClient})
      : _apiClient = apiClient ?? locator<ApiClient>();

  Future<PaginatedResult<VendorModel>> getVendors({
    String? search,
    String? vendorType,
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
      if (vendorType != null && vendorType.trim().isNotEmpty)
        'vendor_type': vendorType.trim(),
      if (isActive != null) 'is_active': isActive ? 'true' : 'false',
    };

    final response = await _apiClient.get<List<VendorModel>>(
      '/vendors',
      queryParameters: queryParams,
      dataParser: (raw) {
        if (raw is List) {
          return raw
              .whereType<Map<String, dynamic>>()
              .map(VendorModel.fromJson)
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

  Future<VendorModel> getVendor(int id) async {
    final response = await _apiClient.get<VendorModel>(
      '/vendors/$id',
      dataParser: (raw) => VendorModel.fromJson(raw as Map<String, dynamic>),
    );

    final vendor = response.data;
    if (vendor == null) {
      throw StateError('Vendor response was empty.');
    }
    return vendor;
  }

  Future<VendorModel> createVendor({
    required String vendorType,
    required String name,
    String? vendorCode,
    String? phone,
    String? alternatePhone,
    String? email,
    String? gstin,
    String? billingAddress,
    String? billingCity,
    String? billingState,
    String? billingPincode,
    String? billingCountry,
    bool shippingSameAsBilling = true,
    String? shippingAddress,
    String? shippingCity,
    String? shippingState,
    String? shippingPincode,
    String? shippingCountry,
    double openingBalance = 0.0,
    String openingBalanceType = 'none',
    String? notes,
    bool isActive = true,
  }) async {
    final response = await _apiClient.post<VendorModel>(
      '/vendors',
      data: _buildPayload(
        vendorType: vendorType,
        name: name,
        vendorCode: vendorCode,
        phone: phone,
        alternatePhone: alternatePhone,
        email: email,
        gstin: gstin,
        billingAddress: billingAddress,
        billingCity: billingCity,
        billingState: billingState,
        billingPincode: billingPincode,
        billingCountry: billingCountry,
        shippingSameAsBilling: shippingSameAsBilling,
        shippingAddress: shippingAddress,
        shippingCity: shippingCity,
        shippingState: shippingState,
        shippingPincode: shippingPincode,
        shippingCountry: shippingCountry,
        openingBalance: openingBalance,
        openingBalanceType: openingBalanceType,
        notes: notes,
        isActive: isActive,
      ),
      dataParser: (raw) => VendorModel.fromJson(raw as Map<String, dynamic>),
    );

    final vendor = response.data;
    if (vendor == null) {
      throw StateError('Create vendor response was empty.');
    }
    return vendor;
  }

  Future<VendorModel> updateVendor(
    int id, {
    required String vendorType,
    required String name,
    String? vendorCode,
    String? phone,
    String? alternatePhone,
    String? email,
    String? gstin,
    String? billingAddress,
    String? billingCity,
    String? billingState,
    String? billingPincode,
    String? billingCountry,
    bool shippingSameAsBilling = true,
    String? shippingAddress,
    String? shippingCity,
    String? shippingState,
    String? shippingPincode,
    String? shippingCountry,
    double openingBalance = 0.0,
    String openingBalanceType = 'none',
    String? notes,
    bool isActive = true,
  }) async {
    final response = await _apiClient.put<VendorModel>(
      '/vendors/$id',
      data: _buildPayload(
        vendorType: vendorType,
        name: name,
        vendorCode: vendorCode,
        phone: phone,
        alternatePhone: alternatePhone,
        email: email,
        gstin: gstin,
        billingAddress: billingAddress,
        billingCity: billingCity,
        billingState: billingState,
        billingPincode: billingPincode,
        billingCountry: billingCountry,
        shippingSameAsBilling: shippingSameAsBilling,
        shippingAddress: shippingAddress,
        shippingCity: shippingCity,
        shippingState: shippingState,
        shippingPincode: shippingPincode,
        shippingCountry: shippingCountry,
        openingBalance: openingBalance,
        openingBalanceType: openingBalanceType,
        notes: notes,
        isActive: isActive,
      ),
      dataParser: (raw) => VendorModel.fromJson(raw as Map<String, dynamic>),
    );

    final vendor = response.data;
    if (vendor == null) {
      throw StateError('Update vendor response was empty.');
    }
    return vendor;
  }

  Future<VendorModel> updateVendorStatus(
    int id, {
    required bool isActive,
  }) async {
    final response = await _apiClient.patch<VendorModel>(
      '/vendors/$id/status',
      data: {'is_active': isActive},
      dataParser: (raw) => VendorModel.fromJson(raw as Map<String, dynamic>),
    );

    final vendor = response.data;
    if (vendor == null) {
      throw StateError('Update vendor status response was empty.');
    }
    return vendor;
  }

  Future<void> deleteVendor(int id) async {
    await _apiClient.delete<dynamic>('/vendors/$id');
  }

  Map<String, dynamic> _buildPayload({
    required String vendorType,
    required String name,
    String? vendorCode,
    String? phone,
    String? alternatePhone,
    String? email,
    String? gstin,
    String? billingAddress,
    String? billingCity,
    String? billingState,
    String? billingPincode,
    String? billingCountry,
    required bool shippingSameAsBilling,
    String? shippingAddress,
    String? shippingCity,
    String? shippingState,
    String? shippingPincode,
    String? shippingCountry,
    required double openingBalance,
    required String openingBalanceType,
    String? notes,
    required bool isActive,
  }) {
    String? nullableTrim(String? v) {
      final trimmed = v?.trim();
      return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
    }

    return {
      'vendor_type': vendorType.trim(),
      'name': name.trim(),
      if (nullableTrim(vendorCode) != null)
        'vendor_code': nullableTrim(vendorCode),
      'phone': nullableTrim(phone),
      'alternate_phone': nullableTrim(alternatePhone),
      'email': nullableTrim(email),
      'gstin': nullableTrim(gstin)?.toUpperCase(),
      'billing_address': nullableTrim(billingAddress),
      'billing_city': nullableTrim(billingCity),
      'billing_state': nullableTrim(billingState),
      'billing_pincode': nullableTrim(billingPincode),
      'billing_country': nullableTrim(billingCountry),
      'shipping_same_as_billing': shippingSameAsBilling,
      if (!shippingSameAsBilling) ...{
        'shipping_address': nullableTrim(shippingAddress),
        'shipping_city': nullableTrim(shippingCity),
        'shipping_state': nullableTrim(shippingState),
        'shipping_pincode': nullableTrim(shippingPincode),
        'shipping_country': nullableTrim(shippingCountry),
      },
      'opening_balance': openingBalance,
      'opening_balance_type': openingBalanceType,
      'notes': nullableTrim(notes),
      'is_active': isActive,
    };
  }
}
