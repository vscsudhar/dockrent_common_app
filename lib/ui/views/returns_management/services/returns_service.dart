import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_client.dart';
import 'package:dockrent_app/core/network/api_response.dart';
import 'package:dockrent_app/models/common/paginated_result.dart';
import 'package:dockrent_app/ui/views/returns_management/models/return_models.dart';

class ReturnsService {
  final ApiClient _apiClient;

  ReturnsService({ApiClient? apiClient})
      : _apiClient = apiClient ?? locator<ApiClient>();

  Future<ReturnsSummaryModel> getSummary({
    String? dateFrom,
    String? dateTo,
  }) async {
    final response = await _apiClient.get<ReturnsSummaryModel>(
      '/returns/summary',
      queryParameters: {
        if (dateFrom != null && dateFrom.isNotEmpty) 'date_from': dateFrom,
        if (dateTo != null && dateTo.isNotEmpty) 'date_to': dateTo,
      },
      dataParser: (raw) => ReturnsSummaryModel.fromJson(
        raw is Map<String, dynamic> ? raw : const {},
      ),
    );
    return response.data ?? const ReturnsSummaryModel();
  }

  Future<List<EligibleReturnItemModel>> getEligibleInvoiceItems(
    int invoiceId,
  ) async {
    final response = await _apiClient.get<List<EligibleReturnItemModel>>(
      '/returns/eligible-invoices/$invoiceId/items',
      dataParser: (raw) => raw is List
          ? raw
              .whereType<Map<String, dynamic>>()
              .map(EligibleReturnItemModel.fromInvoiceJson)
              .toList()
          : const [],
    );
    return response.data ?? const [];
  }

  Future<List<EligibleReturnItemModel>> getEligiblePurchaseItems(
    int purchaseId,
  ) async {
    final response = await _apiClient.get<List<EligibleReturnItemModel>>(
      '/returns/eligible-purchases/$purchaseId/items',
      dataParser: (raw) => raw is List
          ? raw
              .whereType<Map<String, dynamic>>()
              .map(EligibleReturnItemModel.fromPurchaseJson)
              .toList()
          : const [],
    );
    return response.data ?? const [];
  }

  Future<PaginatedResult<SalesReturnModel>> getSalesReturns({
    String? search,
    String? status,
    int? customerId,
    int? invoiceId,
    String? dateFrom,
    String? dateTo,
    int page = 1,
    int perPage = 15,
  }) async {
    final response = await _apiClient.get<List<SalesReturnModel>>(
      '/returns/sales',
      queryParameters: {
        'page': page,
        'per_page': perPage,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (status != null && status.isNotEmpty) 'status': status,
        if (customerId != null) 'customer_id': customerId,
        if (invoiceId != null) 'invoice_id': invoiceId,
        if (dateFrom != null && dateFrom.isNotEmpty) 'date_from': dateFrom,
        if (dateTo != null && dateTo.isNotEmpty) 'date_to': dateTo,
      },
      dataParser: (raw) => raw is List
          ? raw
              .whereType<Map<String, dynamic>>()
              .map(SalesReturnModel.fromJson)
              .toList()
          : const [],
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

  Future<SalesReturnModel> getSalesReturn(int id) async {
    final response = await _apiClient.get<SalesReturnModel>(
      '/returns/sales/$id',
      dataParser: (raw) => SalesReturnModel.fromJson(
        raw is Map<String, dynamic> ? raw : const {},
      ),
    );
    return response.data!;
  }

  Future<SalesReturnModel> createSalesReturn(
    Map<String, dynamic> payload,
  ) async {
    final response = await _apiClient.post<SalesReturnModel>(
      '/returns/sales',
      data: payload,
      dataParser: (raw) => SalesReturnModel.fromJson(
        raw is Map<String, dynamic> ? raw : const {},
      ),
    );
    return response.data!;
  }

  Future<SalesReturnModel> updateSalesReturn(
    int id,
    Map<String, dynamic> payload,
  ) async {
    final response = await _apiClient.put<SalesReturnModel>(
      '/returns/sales/$id',
      data: payload,
      dataParser: (raw) => SalesReturnModel.fromJson(
        raw is Map<String, dynamic> ? raw : const {},
      ),
    );
    return response.data!;
  }

  Future<void> deleteSalesReturn(int id) async {
    await _apiClient.delete<dynamic>('/returns/sales/$id');
  }

  Future<SalesReturnModel> processSalesReturn(int id) async {
    final response = await _apiClient.post<SalesReturnModel>(
      '/returns/sales/$id/process',
      dataParser: (raw) => SalesReturnModel.fromJson(
        raw is Map<String, dynamic> ? raw : const {},
      ),
    );
    return response.data!;
  }

  Future<SalesReturnModel> cancelSalesReturn(int id) async {
    final response = await _apiClient.post<SalesReturnModel>(
      '/returns/sales/$id/cancel',
      dataParser: (raw) => SalesReturnModel.fromJson(
        raw is Map<String, dynamic> ? raw : const {},
      ),
    );
    return response.data!;
  }

  Future<PaginatedResult<PurchaseReturnModel>> getPurchaseReturns({
    String? search,
    String? status,
    int? vendorId,
    int? purchaseId,
    String? dateFrom,
    String? dateTo,
    int page = 1,
    int perPage = 15,
  }) async {
    final response = await _apiClient.get<List<PurchaseReturnModel>>(
      '/returns/purchases',
      queryParameters: {
        'page': page,
        'per_page': perPage,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (status != null && status.isNotEmpty) 'status': status,
        if (vendorId != null) 'vendor_id': vendorId,
        if (purchaseId != null) 'purchase_id': purchaseId,
        if (dateFrom != null && dateFrom.isNotEmpty) 'date_from': dateFrom,
        if (dateTo != null && dateTo.isNotEmpty) 'date_to': dateTo,
      },
      dataParser: (raw) => raw is List
          ? raw
              .whereType<Map<String, dynamic>>()
              .map(PurchaseReturnModel.fromJson)
              .toList()
          : const [],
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

  Future<PurchaseReturnModel> getPurchaseReturn(int id) async {
    final response = await _apiClient.get<PurchaseReturnModel>(
      '/returns/purchases/$id',
      dataParser: (raw) => PurchaseReturnModel.fromJson(
        raw is Map<String, dynamic> ? raw : const {},
      ),
    );
    return response.data!;
  }

  Future<PurchaseReturnModel> createPurchaseReturn(
    Map<String, dynamic> payload,
  ) async {
    final response = await _apiClient.post<PurchaseReturnModel>(
      '/returns/purchases',
      data: payload,
      dataParser: (raw) => PurchaseReturnModel.fromJson(
        raw is Map<String, dynamic> ? raw : const {},
      ),
    );
    return response.data!;
  }

  Future<PurchaseReturnModel> updatePurchaseReturn(
    int id,
    Map<String, dynamic> payload,
  ) async {
    final response = await _apiClient.put<PurchaseReturnModel>(
      '/returns/purchases/$id',
      data: payload,
      dataParser: (raw) => PurchaseReturnModel.fromJson(
        raw is Map<String, dynamic> ? raw : const {},
      ),
    );
    return response.data!;
  }

  Future<void> deletePurchaseReturn(int id) async {
    await _apiClient.delete<dynamic>('/returns/purchases/$id');
  }

  Future<PurchaseReturnModel> processPurchaseReturn(int id) async {
    final response = await _apiClient.post<PurchaseReturnModel>(
      '/returns/purchases/$id/process',
      dataParser: (raw) => PurchaseReturnModel.fromJson(
        raw is Map<String, dynamic> ? raw : const {},
      ),
    );
    return response.data!;
  }

  Future<PurchaseReturnModel> cancelPurchaseReturn(int id) async {
    final response = await _apiClient.post<PurchaseReturnModel>(
      '/returns/purchases/$id/cancel',
      dataParser: (raw) => PurchaseReturnModel.fromJson(
        raw is Map<String, dynamic> ? raw : const {},
      ),
    );
    return response.data!;
  }
}
