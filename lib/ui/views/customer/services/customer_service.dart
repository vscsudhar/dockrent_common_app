import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_client.dart';
import 'package:dockrent_app/core/network/api_response.dart';
import 'package:dockrent_app/models/common/paginated_result.dart';
import 'package:dockrent_app/ui/views/customer/models/customer_model.dart';

class CustomerService {
  final ApiClient _apiClient;

  CustomerService({ApiClient? apiClient})
      : _apiClient = apiClient ?? locator<ApiClient>();

  Future<PaginatedResult<CustomerModel>> getCustomers({
    String? search,
    String? customerType,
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
      if (customerType != null && customerType.trim().isNotEmpty)
        'customer_type': customerType.trim(),
      if (isActive != null) 'is_active': isActive ? 'true' : 'false',
    };

    final response = await _apiClient.get<List<CustomerModel>>(
      '/customers',
      queryParameters: queryParams,
      dataParser: (raw) {
        if (raw is List) {
          return raw
              .whereType<Map<String, dynamic>>()
              .map(CustomerModel.fromJson)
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

  Future<CustomerModel> getCustomer(int id) async {
    final response = await _apiClient.get<CustomerModel>(
      '/customers/$id',
      dataParser: (raw) => CustomerModel.fromJson(raw as Map<String, dynamic>),
    );

    final customer = response.data;
    if (customer == null) {
      throw StateError('Customer response was empty.');
    }
    return customer;
  }

  Future<CustomerModel> createCustomer({
    required String customerType,
    required String name,
    String? customerCode,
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
    final response = await _apiClient.post<CustomerModel>(
      '/customers',
      data: _buildPayload(
        customerType: customerType,
        name: name,
        customerCode: customerCode,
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
      dataParser: (raw) => CustomerModel.fromJson(raw as Map<String, dynamic>),
    );

    final customer = response.data;
    if (customer == null) {
      throw StateError('Create customer response was empty.');
    }
    return customer;
  }

  Future<CustomerModel> updateCustomer(
    int id, {
    required String customerType,
    required String name,
    String? customerCode,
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
    final response = await _apiClient.put<CustomerModel>(
      '/customers/$id',
      data: _buildPayload(
        customerType: customerType,
        name: name,
        customerCode: customerCode,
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
      dataParser: (raw) => CustomerModel.fromJson(raw as Map<String, dynamic>),
    );

    final customer = response.data;
    if (customer == null) {
      throw StateError('Update customer response was empty.');
    }
    return customer;
  }

  Future<CustomerModel> updateCustomerStatus(
    int id, {
    required bool isActive,
  }) async {
    final response = await _apiClient.patch<CustomerModel>(
      '/customers/$id/status',
      data: {'is_active': isActive},
      dataParser: (raw) => CustomerModel.fromJson(raw as Map<String, dynamic>),
    );

    final customer = response.data;
    if (customer == null) {
      throw StateError('Update customer status response was empty.');
    }
    return customer;
  }

  Future<void> deleteCustomer(int id) async {
    await _apiClient.delete<dynamic>('/customers/$id');
  }

  Map<String, dynamic> _buildPayload({
    required String customerType,
    required String name,
    String? customerCode,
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
      'customer_type': customerType.trim(),
      'name': name.trim(),
      if (nullableTrim(customerCode) != null)
        'customer_code': nullableTrim(customerCode),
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
