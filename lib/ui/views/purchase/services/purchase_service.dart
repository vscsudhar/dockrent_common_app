import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_client.dart';
import 'package:dockrent_app/core/network/api_response.dart';
import 'package:dockrent_app/models/common/paginated_result.dart';
import 'package:dockrent_app/ui/views/purchase/models/purchase_model.dart';

class PurchaseItemInput {
  final int productId;
  final String? description;
  final double quantity;
  final double unitCost;
  final double discountAmount;
  final int? taxRateId;

  const PurchaseItemInput({
    required this.productId,
    this.description,
    required this.quantity,
    required this.unitCost,
    this.discountAmount = 0.0,
    this.taxRateId,
  });

  Map<String, dynamic> toJson() {
    final trimmedDesc = description?.trim();
    return {
      'product_id': productId,
      'description':
          (trimmedDesc != null && trimmedDesc.isNotEmpty) ? trimmedDesc : null,
      'quantity': quantity,
      'unit_cost': unitCost,
      'discount_amount': discountAmount,
      'tax_rate_id': taxRateId,
    };
  }
}

class PurchaseService {
  final ApiClient _apiClient;

  PurchaseService({ApiClient? apiClient})
      : _apiClient = apiClient ?? locator<ApiClient>();

  Future<PaginatedResult<PurchaseModel>> getPurchases({
    String? search,
    int? vendorId,
    String? status,
    String? dateFrom,
    String? dateTo,
    int page = 1,
    int perPage = 15,
    String sortBy = 'purchase_date',
    String sortDirection = 'desc',
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'per_page': perPage,
      'sort_by': sortBy,
      'sort_direction': sortDirection,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (vendorId != null) 'vendor_id': vendorId,
      if (status != null && status.trim().isNotEmpty) 'status': status.trim(),
      if (dateFrom != null && dateFrom.trim().isNotEmpty)
        'date_from': dateFrom.trim(),
      if (dateTo != null && dateTo.trim().isNotEmpty) 'date_to': dateTo.trim(),
    };

    final response = await _apiClient.get<List<PurchaseModel>>(
      '/purchases',
      queryParameters: queryParams,
      dataParser: (raw) {
        if (raw is List) {
          return raw
              .whereType<Map<String, dynamic>>()
              .map(PurchaseModel.fromJson)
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

  Future<PurchaseModel> getPurchase(int id) async {
    final response = await _apiClient.get<PurchaseModel>(
      '/purchases/$id',
      dataParser: (raw) => PurchaseModel.fromJson(raw as Map<String, dynamic>),
    );

    final purchase = response.data;
    if (purchase == null) {
      throw StateError('Purchase response was empty.');
    }
    return purchase;
  }

  Future<PurchaseModel> createPurchase({
    required int vendorId,
    String? vendorInvoiceNumber,
    required String purchaseDate,
    String? dueDate,
    String? discountType,
    double discountValue = 0.0,
    double additionalCharges = 0.0,
    double roundOff = 0.0,
    String? notes,
    required List<PurchaseItemInput> items,
  }) async {
    final response = await _apiClient.post<PurchaseModel>(
      '/purchases',
      data: _buildPayload(
        vendorId: vendorId,
        vendorInvoiceNumber: vendorInvoiceNumber,
        purchaseDate: purchaseDate,
        dueDate: dueDate,
        discountType: discountType,
        discountValue: discountValue,
        additionalCharges: additionalCharges,
        roundOff: roundOff,
        notes: notes,
        items: items,
      ),
      dataParser: (raw) => PurchaseModel.fromJson(raw as Map<String, dynamic>),
    );

    final purchase = response.data;
    if (purchase == null) {
      throw StateError('Create purchase response was empty.');
    }
    return purchase;
  }

  Future<PurchaseModel> updatePurchase(
    int id, {
    required int vendorId,
    String? vendorInvoiceNumber,
    required String purchaseDate,
    String? dueDate,
    String? discountType,
    double discountValue = 0.0,
    double additionalCharges = 0.0,
    double roundOff = 0.0,
    String? notes,
    required List<PurchaseItemInput> items,
  }) async {
    final response = await _apiClient.put<PurchaseModel>(
      '/purchases/$id',
      data: _buildPayload(
        vendorId: vendorId,
        vendorInvoiceNumber: vendorInvoiceNumber,
        purchaseDate: purchaseDate,
        dueDate: dueDate,
        discountType: discountType,
        discountValue: discountValue,
        additionalCharges: additionalCharges,
        roundOff: roundOff,
        notes: notes,
        items: items,
      ),
      dataParser: (raw) => PurchaseModel.fromJson(raw as Map<String, dynamic>),
    );

    final purchase = response.data;
    if (purchase == null) {
      throw StateError('Update purchase response was empty.');
    }
    return purchase;
  }

  Future<PurchaseModel> receivePurchase(int id) async {
    final response = await _apiClient.post<PurchaseModel>(
      '/purchases/$id/receive',
      dataParser: (raw) => PurchaseModel.fromJson(raw as Map<String, dynamic>),
    );

    final purchase = response.data;
    if (purchase == null) {
      throw StateError('Receive purchase response was empty.');
    }
    return purchase;
  }

  Future<PurchaseModel> cancelPurchase(int id) async {
    final response = await _apiClient.post<PurchaseModel>(
      '/purchases/$id/cancel',
      dataParser: (raw) => PurchaseModel.fromJson(raw as Map<String, dynamic>),
    );

    final purchase = response.data;
    if (purchase == null) {
      throw StateError('Cancel purchase response was empty.');
    }
    return purchase;
  }

  Future<void> deletePurchase(int id) async {
    await _apiClient.delete<dynamic>('/purchases/$id');
  }

  Map<String, dynamic> _buildPayload({
    required int vendorId,
    String? vendorInvoiceNumber,
    required String purchaseDate,
    String? dueDate,
    String? discountType,
    required double discountValue,
    required double additionalCharges,
    required double roundOff,
    String? notes,
    required List<PurchaseItemInput> items,
  }) {
    String? normalize(String? value) {
      final trimmed = value?.trim();
      if (trimmed == null || trimmed.isEmpty) return null;
      return trimmed;
    }

    return {
      'vendor_id': vendorId,
      'vendor_invoice_number': normalize(vendorInvoiceNumber),
      'purchase_date': purchaseDate.trim(),
      'due_date': normalize(dueDate),
      'discount_type': discountType,
      'discount_value': discountType == null ? 0.0 : discountValue,
      'additional_charges': additionalCharges,
      'round_off': roundOff,
      'notes': normalize(notes),
      'items': items.map((e) => e.toJson()).toList(),
    };
  }
}
