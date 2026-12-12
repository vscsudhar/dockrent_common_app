import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_client.dart';
import 'package:dockrent_app/core/network/api_response.dart';
import 'package:dockrent_app/models/common/paginated_result.dart';
import 'package:dockrent_app/ui/views/dc_challan/models/delivery_challan_model.dart';

class DeliveryChallanItemInput {
  final int productId;
  final String? description;
  final double quantity;

  const DeliveryChallanItemInput({
    required this.productId,
    this.description,
    required this.quantity,
  });

  Map<String, dynamic> toJson() {
    final trimmed = description?.trim();
    return {
      'product_id': productId,
      'description': (trimmed != null && trimmed.isNotEmpty) ? trimmed : null,
      'quantity': quantity,
    };
  }
}

class DeliveryChallanService {
  final ApiClient _apiClient;

  DeliveryChallanService({ApiClient? apiClient})
      : _apiClient = apiClient ?? locator<ApiClient>();

  Future<PaginatedResult<DeliveryChallanModel>> getChallans({
    String? search,
    String? recipientType,
    int? customerId,
    String? status,
    String? dateFrom,
    String? dateTo,
    int page = 1,
    int perPage = 15,
    String sortBy = 'challan_date',
    String sortDirection = 'desc',
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'per_page': perPage,
      'sort_by': sortBy,
      'sort_direction': sortDirection,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (recipientType != null && recipientType.trim().isNotEmpty)
        'recipient_type': recipientType.trim(),
      if (customerId != null) 'customer_id': customerId,
      if (status != null && status.trim().isNotEmpty) 'status': status.trim(),
      if (dateFrom != null && dateFrom.trim().isNotEmpty)
        'date_from': dateFrom.trim(),
      if (dateTo != null && dateTo.trim().isNotEmpty) 'date_to': dateTo.trim(),
    };

    final response = await _apiClient.get<List<DeliveryChallanModel>>(
      '/delivery-challans',
      queryParameters: queryParams,
      dataParser: (raw) {
        if (raw is List) {
          return raw
              .whereType<Map<String, dynamic>>()
              .map(DeliveryChallanModel.fromJson)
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

  Future<DeliveryChallanModel> getChallan(int id) async {
    final response = await _apiClient.get<DeliveryChallanModel>(
      '/delivery-challans/$id',
      dataParser: (raw) =>
          DeliveryChallanModel.fromJson(raw as Map<String, dynamic>),
    );
    final challan = response.data;
    if (challan == null) {
      throw StateError('Delivery challan response was empty.');
    }
    return challan;
  }

  Future<DeliveryChallanModel> createChallan({
    required String recipientType,
    int? customerId,
    String? recipientName,
    String? recipientPhone,
    String? recipientAddress,
    required String challanDate,
    String? expectedDeliveryDate,
    String? notes,
    String? terms,
    required List<DeliveryChallanItemInput> items,
  }) async {
    final response = await _apiClient.post<DeliveryChallanModel>(
      '/delivery-challans',
      data: _buildPayload(
        recipientType: recipientType,
        customerId: customerId,
        recipientName: recipientName,
        recipientPhone: recipientPhone,
        recipientAddress: recipientAddress,
        challanDate: challanDate,
        expectedDeliveryDate: expectedDeliveryDate,
        notes: notes,
        terms: terms,
        items: items,
      ),
      dataParser: (raw) =>
          DeliveryChallanModel.fromJson(raw as Map<String, dynamic>),
    );
    final challan = response.data;
    if (challan == null) {
      throw StateError('Create delivery challan response was empty.');
    }
    return challan;
  }

  Future<DeliveryChallanModel> updateChallan(
    int id, {
    required String recipientType,
    int? customerId,
    String? recipientName,
    String? recipientPhone,
    String? recipientAddress,
    required String challanDate,
    String? expectedDeliveryDate,
    String? notes,
    String? terms,
    required List<DeliveryChallanItemInput> items,
  }) async {
    final response = await _apiClient.put<DeliveryChallanModel>(
      '/delivery-challans/$id',
      data: _buildPayload(
        recipientType: recipientType,
        customerId: customerId,
        recipientName: recipientName,
        recipientPhone: recipientPhone,
        recipientAddress: recipientAddress,
        challanDate: challanDate,
        expectedDeliveryDate: expectedDeliveryDate,
        notes: notes,
        terms: terms,
        items: items,
      ),
      dataParser: (raw) =>
          DeliveryChallanModel.fromJson(raw as Map<String, dynamic>),
    );
    final challan = response.data;
    if (challan == null) {
      throw StateError('Update delivery challan response was empty.');
    }
    return challan;
  }

  Future<DeliveryChallanModel> deliverChallan(int id) async {
    final response = await _apiClient.post<DeliveryChallanModel>(
      '/delivery-challans/$id/deliver',
      dataParser: (raw) =>
          DeliveryChallanModel.fromJson(raw as Map<String, dynamic>),
    );
    final challan = response.data;
    if (challan == null) {
      throw StateError('Deliver challan response was empty.');
    }
    return challan;
  }

  Future<DeliveryChallanModel> cancelChallan(int id) async {
    final response = await _apiClient.post<DeliveryChallanModel>(
      '/delivery-challans/$id/cancel',
      dataParser: (raw) =>
          DeliveryChallanModel.fromJson(raw as Map<String, dynamic>),
    );
    final challan = response.data;
    if (challan == null) {
      throw StateError('Cancel challan response was empty.');
    }
    return challan;
  }

  Future<void> deleteChallan(int id) async {
    await _apiClient.delete<dynamic>('/delivery-challans/$id');
  }

  Future<Map<String, String>> getPrintHtmlUrls(
    int id, {
    String format = 'a4',
    String paperWidth = '80mm',
  }) async {
    final res = await _apiClient.get<Map<String, dynamic>>(
      '/delivery-challans/$id/print-html',
      queryParameters: {'format': format, 'paper_width': paperWidth},
      dataParser: (raw) =>
          raw is Map<String, dynamic> ? raw : const <String, dynamic>{},
    );
    final data = res.data ?? const <String, dynamic>{};
    return {
      'html_url': data['html_url']?.toString() ?? '',
      'print_url': data['print_url']?.toString() ?? '',
    };
  }

  Future<Map<String, String>> getPdfDownloadUrl(
    int id, {
    String format = 'a4',
    String paperWidth = '80mm',
  }) async {
    final res = await _apiClient.get<Map<String, dynamic>>(
      '/delivery-challans/$id/download-pdf',
      queryParameters: {'format': format, 'paper_width': paperWidth},
      dataParser: (raw) =>
          raw is Map<String, dynamic> ? raw : const <String, dynamic>{},
    );
    final data = res.data ?? const <String, dynamic>{};
    return {
      'pdf_url': data['pdf_url']?.toString() ?? '',
      'filename': data['filename']?.toString() ?? '',
    };
  }

  Future<Map<String, String>> bulkPrintHtmlUrls(
    List<int> ids, {
    String format = 'a4',
    String paperWidth = '80mm',
  }) async {
    final res = await _apiClient.post<Map<String, dynamic>>(
      '/delivery-challans/bulk-print-html',
      data: {
        'ids': ids,
        'format': format,
        'paper_width': paperWidth,
      },
      dataParser: (raw) =>
          raw is Map<String, dynamic> ? raw : const <String, dynamic>{},
    );
    final data = res.data ?? const <String, dynamic>{};
    return {
      'html_url': data['html_url']?.toString() ?? '',
      'print_url': data['print_url']?.toString() ?? '',
    };
  }

  Future<Map<String, String>> bulkPdfDownloadUrl(
    List<int> ids, {
    String format = 'a4',
    String paperWidth = '80mm',
  }) async {
    final res = await _apiClient.post<Map<String, dynamic>>(
      '/delivery-challans/bulk-download-pdf',
      data: {
        'ids': ids,
        'format': format,
        'paper_width': paperWidth,
      },
      dataParser: (raw) =>
          raw is Map<String, dynamic> ? raw : const <String, dynamic>{},
    );
    final data = res.data ?? const <String, dynamic>{};
    return {
      'pdf_url': data['pdf_url']?.toString() ?? '',
      'filename': data['filename']?.toString() ?? '',
    };
  }

  Future<String> bulkDelete(List<int> ids) async {
    final res = await _apiClient.post<Map<String, dynamic>>(
      '/delivery-challans/bulk-delete',
      data: {'ids': ids},
      dataParser: (raw) =>
          raw is Map<String, dynamic> ? raw : const <String, dynamic>{},
    );
    final data = res.data ?? const <String, dynamic>{};
    final deleted = (data['deleted_count'] as num?)?.toInt() ?? 0;
    final skipped = (data['skipped'] as List?)?.length ?? 0;
    if (skipped > 0) {
      return '$deleted deleted, $skipped skipped (only draft challans can be deleted).';
    }
    return '$deleted delivery challan(s) deleted.';
  }

  Map<String, dynamic> _buildPayload({
    required String recipientType,
    int? customerId,
    String? recipientName,
    String? recipientPhone,
    String? recipientAddress,
    required String challanDate,
    String? expectedDeliveryDate,
    String? notes,
    String? terms,
    required List<DeliveryChallanItemInput> items,
  }) {
    String? normalize(String? value) {
      final trimmed = value?.trim();
      if (trimmed == null || trimmed.isEmpty) return null;
      return trimmed;
    }

    return {
      'recipient_type': recipientType,
      'customer_id': recipientType == 'customer' ? customerId : null,
      'recipient_name': normalize(recipientName),
      'recipient_phone': normalize(recipientPhone),
      'recipient_address': normalize(recipientAddress),
      'challan_date': challanDate.trim(),
      'expected_delivery_date': normalize(expectedDeliveryDate),
      'notes': normalize(notes),
      'terms': normalize(terms),
      'items': items.map((e) => e.toJson()).toList(),
    };
  }
}
