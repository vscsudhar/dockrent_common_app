import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_client.dart';
import 'package:dockrent_app/core/network/api_response.dart';
import 'package:dockrent_app/models/common/paginated_result.dart';
import 'package:dockrent_app/ui/views/quotation/models/quotation_model.dart';

class QuotationItemInput {
  final int? productId;
  final String? description;
  final double quantity;
  final int? unitId;
  final double unitPrice;
  final double discountAmount;
  final int? taxRateId;

  const QuotationItemInput({
    this.productId,
    this.description,
    required this.quantity,
    this.unitId,
    required this.unitPrice,
    this.discountAmount = 0.0,
    this.taxRateId,
  });

  Map<String, dynamic> toJson() {
    final trimmed = description?.trim();
    return {
      'product_id': productId,
      'description': (trimmed != null && trimmed.isNotEmpty) ? trimmed : null,
      'quantity': quantity,
      'unit_id': unitId,
      'unit_price': unitPrice,
      'discount_amount': discountAmount,
      'tax_rate_id': taxRateId,
    };
  }
}

class QuotationService {
  final ApiClient _apiClient;

  QuotationService({ApiClient? apiClient})
      : _apiClient = apiClient ?? locator<ApiClient>();

  Future<PaginatedResult<QuotationModel>> getQuotations({
    String? search,
    int? customerId,
    String? status,
    String? dateFrom,
    String? dateTo,
    int page = 1,
    int perPage = 15,
    String sortBy = 'quotation_date',
    String sortDirection = 'desc',
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'per_page': perPage,
      'sort_by': sortBy,
      'sort_direction': sortDirection,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (customerId != null) 'customer_id': customerId,
      if (status != null && status.trim().isNotEmpty) 'status': status.trim(),
      if (dateFrom != null && dateFrom.trim().isNotEmpty)
        'date_from': dateFrom.trim(),
      if (dateTo != null && dateTo.trim().isNotEmpty) 'date_to': dateTo.trim(),
    };

    final response = await _apiClient.get<List<QuotationModel>>(
      '/quotations',
      queryParameters: queryParams,
      dataParser: (raw) {
        if (raw is List) {
          return raw
              .whereType<Map<String, dynamic>>()
              .map(QuotationModel.fromJson)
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

  Future<QuotationModel> getQuotation(int id) async {
    final response = await _apiClient.get<QuotationModel>(
      '/quotations/$id',
      dataParser: (raw) => QuotationModel.fromJson(raw as Map<String, dynamic>),
    );
    final quotation = response.data;
    if (quotation == null) {
      throw StateError('Quotation response was empty.');
    }
    return quotation;
  }

  Future<QuotationModel> createQuotation({
    int? customerId,
    String? customerName,
    String? customerPhone,
    String? customerEmail,
    String? billingAddress,
    String? shippingAddress,
    required String quotationDate,
    String? validUntil,
    String? discountType,
    double discountValue = 0.0,
    String? notes,
    String? termsAndConditions,
    required List<QuotationItemInput> items,
  }) async {
    final response = await _apiClient.post<QuotationModel>(
      '/quotations',
      data: _buildPayload(
        customerId: customerId,
        customerName: customerName,
        customerPhone: customerPhone,
        customerEmail: customerEmail,
        billingAddress: billingAddress,
        shippingAddress: shippingAddress,
        quotationDate: quotationDate,
        validUntil: validUntil,
        discountType: discountType,
        discountValue: discountValue,
        notes: notes,
        termsAndConditions: termsAndConditions,
        items: items,
      ),
      dataParser: (raw) => QuotationModel.fromJson(raw as Map<String, dynamic>),
    );
    final quotation = response.data;
    if (quotation == null) {
      throw StateError('Create quotation response was empty.');
    }
    return quotation;
  }

  Future<QuotationModel> updateQuotation(
    int id, {
    int? customerId,
    String? customerName,
    String? customerPhone,
    String? customerEmail,
    String? billingAddress,
    String? shippingAddress,
    required String quotationDate,
    String? validUntil,
    String? discountType,
    double discountValue = 0.0,
    String? notes,
    String? termsAndConditions,
    required List<QuotationItemInput> items,
  }) async {
    final response = await _apiClient.put<QuotationModel>(
      '/quotations/$id',
      data: _buildPayload(
        customerId: customerId,
        customerName: customerName,
        customerPhone: customerPhone,
        customerEmail: customerEmail,
        billingAddress: billingAddress,
        shippingAddress: shippingAddress,
        quotationDate: quotationDate,
        validUntil: validUntil,
        discountType: discountType,
        discountValue: discountValue,
        notes: notes,
        termsAndConditions: termsAndConditions,
        items: items,
      ),
      dataParser: (raw) => QuotationModel.fromJson(raw as Map<String, dynamic>),
    );
    final quotation = response.data;
    if (quotation == null) {
      throw StateError('Update quotation response was empty.');
    }
    return quotation;
  }

  Future<QuotationModel> sendQuotation(int id) async {
    final response = await _apiClient.post<QuotationModel>(
      '/quotations/$id/send',
      dataParser: (raw) => QuotationModel.fromJson(raw as Map<String, dynamic>),
    );
    final quotation = response.data;
    if (quotation == null) {
      throw StateError('Send quotation response was empty.');
    }
    return quotation;
  }

  Future<QuotationModel> acceptQuotation(int id) async {
    final response = await _apiClient.post<QuotationModel>(
      '/quotations/$id/accept',
      dataParser: (raw) => QuotationModel.fromJson(raw as Map<String, dynamic>),
    );
    final quotation = response.data;
    if (quotation == null) {
      throw StateError('Accept quotation response was empty.');
    }
    return quotation;
  }

  Future<QuotationModel> rejectQuotation(int id) async {
    final response = await _apiClient.post<QuotationModel>(
      '/quotations/$id/reject',
      dataParser: (raw) => QuotationModel.fromJson(raw as Map<String, dynamic>),
    );
    final quotation = response.data;
    if (quotation == null) {
      throw StateError('Reject quotation response was empty.');
    }
    return quotation;
  }

  Future<void> deleteQuotation(int id) async {
    await _apiClient.delete<dynamic>('/quotations/$id');
  }

  Future<Map<String, String>> getPrintHtmlUrls(
    int id, {
    String format = 'a4',
    String paperWidth = '80mm',
  }) async {
    final res = await _apiClient.get<Map<String, dynamic>>(
      '/quotations/$id/print-html',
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
      '/quotations/$id/download-pdf',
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
      '/quotations/bulk-print-html',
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
      '/quotations/bulk-download-pdf',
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
      '/quotations/bulk-delete',
      data: {'ids': ids},
      dataParser: (raw) =>
          raw is Map<String, dynamic> ? raw : const <String, dynamic>{},
    );
    final data = res.data ?? const <String, dynamic>{};
    final deleted = (data['deleted_count'] as num?)?.toInt() ?? 0;
    final skipped = (data['skipped'] as List?)?.length ?? 0;
    if (skipped > 0) {
      return '$deleted deleted, $skipped skipped (converted quotations cannot be deleted).';
    }
    return '$deleted quotation(s) deleted.';
  }

  Map<String, dynamic> _buildPayload({
    int? customerId,
    String? customerName,
    String? customerPhone,
    String? customerEmail,
    String? billingAddress,
    String? shippingAddress,
    required String quotationDate,
    String? validUntil,
    String? discountType,
    required double discountValue,
    String? notes,
    String? termsAndConditions,
    required List<QuotationItemInput> items,
  }) {
    String? normalize(String? value) {
      final trimmed = value?.trim();
      if (trimmed == null || trimmed.isEmpty) return null;
      return trimmed;
    }

    return {
      'customer_id': customerId,
      'customer_name': normalize(customerName),
      'customer_phone': normalize(customerPhone),
      'customer_email': normalize(customerEmail),
      'billing_address': normalize(billingAddress),
      'shipping_address': normalize(shippingAddress),
      'quotation_date': quotationDate.trim(),
      'valid_until': normalize(validUntil),
      'discount_type': discountType,
      'discount_value': discountType == null ? 0.0 : discountValue,
      'notes': normalize(notes),
      'terms_and_conditions': normalize(termsAndConditions),
      'items': items.map((e) => e.toJson()).toList(),
    };
  }
}
