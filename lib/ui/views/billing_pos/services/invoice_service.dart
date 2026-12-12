import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_client.dart';
import 'package:dockrent_app/core/network/api_response.dart';
import 'package:dockrent_app/models/common/paginated_result.dart';
import 'package:dockrent_app/ui/views/billing_pos/models/invoice_model.dart';

class InvoiceItemInput {
  final int? productId;
  final String? description;
  final double quantity;
  final int? unitId;
  final double unitPrice;
  final double discountAmount;
  final int? taxRateId;

  const InvoiceItemInput({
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

class InvoicePaymentInput {
  final int paymentMethodId;
  final double amount;
  final String? referenceNumber;
  final String? paymentDate;
  final String? notes;

  const InvoicePaymentInput({
    required this.paymentMethodId,
    required this.amount,
    this.referenceNumber,
    this.paymentDate,
    this.notes,
  });

  Map<String, dynamic> toJson() {
    String? normalize(String? value) {
      final trimmed = value?.trim();
      if (trimmed == null || trimmed.isEmpty) return null;
      return trimmed;
    }

    return {
      'payment_method_id': paymentMethodId,
      'amount': amount,
      if (normalize(referenceNumber) != null)
        'reference_number': normalize(referenceNumber),
      if (normalize(paymentDate) != null)
        'payment_date': normalize(paymentDate),
      if (normalize(notes) != null) 'notes': normalize(notes),
    };
  }
}

class InvoiceService {
  final ApiClient _apiClient;

  InvoiceService({ApiClient? apiClient})
      : _apiClient = apiClient ?? locator<ApiClient>();

  Future<PaginatedResult<InvoiceModel>> getInvoices({
    String? search,
    int? customerId,
    String? status,
    String? paymentStatus,
    String? dateFrom,
    String? dateTo,
    int page = 1,
    int perPage = 15,
    String sortBy = 'invoice_date',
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
      if (paymentStatus != null && paymentStatus.trim().isNotEmpty)
        'payment_status': paymentStatus.trim(),
      if (dateFrom != null && dateFrom.trim().isNotEmpty)
        'date_from': dateFrom.trim(),
      if (dateTo != null && dateTo.trim().isNotEmpty) 'date_to': dateTo.trim(),
    };

    final response = await _apiClient.get<List<InvoiceModel>>(
      '/invoices',
      queryParameters: queryParams,
      dataParser: (raw) {
        if (raw is List) {
          return raw
              .whereType<Map<String, dynamic>>()
              .map(InvoiceModel.fromJson)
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

  Future<InvoiceModel> getInvoice(int id) async {
    final response = await _apiClient.get<InvoiceModel>(
      '/invoices/$id',
      dataParser: (raw) => InvoiceModel.fromJson(raw as Map<String, dynamic>),
    );
    final invoice = response.data;
    if (invoice == null) {
      throw StateError('Invoice response was empty.');
    }
    return invoice;
  }

  Future<InvoiceModel> createDraft({
    int? customerId,
    String? customerName,
    String? customerPhone,
    String? customerEmail,
    String? billingAddress,
    String? shippingAddress,
    required String invoiceDate,
    String? dueDate,
    String? invoiceDiscountType,
    double invoiceDiscountValue = 0.0,
    double roundOff = 0.0,
    String? notes,
    String? termsAndConditions,
    required List<InvoiceItemInput> items,
  }) async {
    final response = await _apiClient.post<InvoiceModel>(
      '/invoices',
      data: _buildPayload(
        customerId: customerId,
        customerName: customerName,
        customerPhone: customerPhone,
        customerEmail: customerEmail,
        billingAddress: billingAddress,
        shippingAddress: shippingAddress,
        invoiceDate: invoiceDate,
        dueDate: dueDate,
        invoiceDiscountType: invoiceDiscountType,
        invoiceDiscountValue: invoiceDiscountValue,
        roundOff: roundOff,
        notes: notes,
        termsAndConditions: termsAndConditions,
        items: items,
      ),
      dataParser: (raw) => InvoiceModel.fromJson(raw as Map<String, dynamic>),
    );
    final invoice = response.data;
    if (invoice == null) {
      throw StateError('Create invoice response was empty.');
    }
    return invoice;
  }

  Future<InvoiceModel> updateDraft(
    int id, {
    int? customerId,
    String? customerName,
    String? customerPhone,
    String? customerEmail,
    String? billingAddress,
    String? shippingAddress,
    required String invoiceDate,
    String? dueDate,
    String? invoiceDiscountType,
    double invoiceDiscountValue = 0.0,
    double roundOff = 0.0,
    String? notes,
    String? termsAndConditions,
    required List<InvoiceItemInput> items,
  }) async {
    final response = await _apiClient.put<InvoiceModel>(
      '/invoices/$id',
      data: _buildPayload(
        customerId: customerId,
        customerName: customerName,
        customerPhone: customerPhone,
        customerEmail: customerEmail,
        billingAddress: billingAddress,
        shippingAddress: shippingAddress,
        invoiceDate: invoiceDate,
        dueDate: dueDate,
        invoiceDiscountType: invoiceDiscountType,
        invoiceDiscountValue: invoiceDiscountValue,
        roundOff: roundOff,
        notes: notes,
        termsAndConditions: termsAndConditions,
        items: items,
      ),
      dataParser: (raw) => InvoiceModel.fromJson(raw as Map<String, dynamic>),
    );
    final invoice = response.data;
    if (invoice == null) {
      throw StateError('Update invoice response was empty.');
    }
    return invoice;
  }

  Future<InvoiceModel> issueInvoice(
    int id, {
    List<InvoicePaymentInput> payments = const [],
  }) async {
    final response = await _apiClient.post<InvoiceModel>(
      '/invoices/$id/issue',
      data: payments.isNotEmpty
          ? {'payments': payments.map((p) => p.toJson()).toList()}
          : const <String, dynamic>{},
      dataParser: (raw) => InvoiceModel.fromJson(raw as Map<String, dynamic>),
    );
    final invoice = response.data;
    if (invoice == null) {
      throw StateError('Issue invoice response was empty.');
    }
    return invoice;
  }

  Future<InvoiceModel> recordPayments(
    int id, {
    required List<InvoicePaymentInput> payments,
  }) async {
    final response = await _apiClient.post<InvoiceModel>(
      '/invoices/$id/payments',
      data: {'payments': payments.map((p) => p.toJson()).toList()},
      dataParser: (raw) => InvoiceModel.fromJson(raw as Map<String, dynamic>),
    );
    final invoice = response.data;
    if (invoice == null) {
      throw StateError('Record payment response was empty.');
    }
    return invoice;
  }

  Future<InvoiceModel> cancelInvoice(int id) async {
    final response = await _apiClient.post<InvoiceModel>(
      '/invoices/$id/cancel',
      dataParser: (raw) => InvoiceModel.fromJson(raw as Map<String, dynamic>),
    );
    final invoice = response.data;
    if (invoice == null) {
      throw StateError('Cancel invoice response was empty.');
    }
    return invoice;
  }

  Future<void> deleteDraft(int id) async {
    await _apiClient.delete<dynamic>('/invoices/$id');
  }

  // POS Held Carts
  Future<List<PosHeldCartModel>> getHeldCarts() async {
    final response = await _apiClient.get<List<PosHeldCartModel>>(
      '/pos/held-carts',
      dataParser: (raw) {
        if (raw is List) {
          return raw
              .whereType<Map<String, dynamic>>()
              .map(PosHeldCartModel.fromJson)
              .toList();
        }
        return const [];
      },
    );
    return response.data ?? const [];
  }

  Future<PosHeldCartModel> holdCart({
    String? holdReference,
    int? customerId,
    String? customerName,
    String? customerPhone,
    required Map<String, dynamic> payload,
  }) async {
    String? normalize(String? value) {
      final trimmed = value?.trim();
      if (trimmed == null || trimmed.isEmpty) return null;
      return trimmed;
    }

    final response = await _apiClient.post<PosHeldCartModel>(
      '/pos/held-carts',
      data: {
        'hold_reference': normalize(holdReference),
        'customer_id': customerId,
        'customer_name': normalize(customerName),
        'customer_phone': normalize(customerPhone),
        'payload': payload,
      },
      dataParser: (raw) =>
          PosHeldCartModel.fromJson(raw as Map<String, dynamic>),
    );
    final cart = response.data;
    if (cart == null) {
      throw StateError('Hold cart response was empty.');
    }
    return cart;
  }

  Future<PosHeldCartModel> getHeldCart(int id) async {
    final response = await _apiClient.get<PosHeldCartModel>(
      '/pos/held-carts/$id',
      dataParser: (raw) =>
          PosHeldCartModel.fromJson(raw as Map<String, dynamic>),
    );
    final cart = response.data;
    if (cart == null) {
      throw StateError('Held cart response was empty.');
    }
    return cart;
  }

  Future<void> deleteHeldCart(int id) async {
    await _apiClient.delete<dynamic>('/pos/held-carts/$id');
  }

  Map<String, dynamic> _buildPayload({
    int? customerId,
    String? customerName,
    String? customerPhone,
    String? customerEmail,
    String? billingAddress,
    String? shippingAddress,
    required String invoiceDate,
    String? dueDate,
    String? invoiceDiscountType,
    required double invoiceDiscountValue,
    required double roundOff,
    String? notes,
    String? termsAndConditions,
    required List<InvoiceItemInput> items,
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
      'invoice_date': invoiceDate.trim(),
      'due_date': normalize(dueDate),
      'invoice_discount_type': invoiceDiscountType,
      'invoice_discount_value':
          invoiceDiscountType == null ? 0.0 : invoiceDiscountValue,
      'round_off': roundOff,
      'notes': normalize(notes),
      'terms_and_conditions': normalize(termsAndConditions),
      'items': items.map((e) => e.toJson()).toList(),
    };
  }

  Future<Map<String, String>> getPrintUrls(
    int invoiceId, {
    String format = 'a4',
  }) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '/invoices/$invoiceId/print-url',
      queryParameters: {'format': format},
      dataParser: (raw) =>
          raw is Map<String, dynamic> ? raw : const <String, dynamic>{},
    );
    final data = response.data ?? const <String, dynamic>{};
    return {
      'format': data['format']?.toString() ?? format,
      'html_url': data['html_url']?.toString() ?? '',
      'print_url': data['print_url']?.toString() ?? '',
      'download_url': data['download_url']?.toString() ?? '',
    };
  }

  Future<Map<String, String>> getPosPrintHtmlUrls(
    int invoiceId, {
    String format = 'a4',
    String paperWidth = '80mm',
  }) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '/pos/$invoiceId/print-html',
      queryParameters: {
        'format': format,
        'paper_width': paperWidth,
      },
      dataParser: (raw) =>
          raw is Map<String, dynamic> ? raw : const <String, dynamic>{},
    );
    final data = response.data ?? const <String, dynamic>{};
    return {
      'format': data['format']?.toString() ?? format,
      'paper_width': data['paper_width']?.toString() ?? paperWidth,
      'html_url': data['html_url']?.toString() ?? '',
      'print_url': data['print_url']?.toString() ?? '',
    };
  }

  Future<Map<String, String>> getPosPdfDownloadUrl(
    int invoiceId, {
    String format = 'a4',
    String paperWidth = '80mm',
  }) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '/pos/$invoiceId/download-pdf',
      queryParameters: {
        'format': format,
        'paper_width': paperWidth,
      },
      dataParser: (raw) =>
          raw is Map<String, dynamic> ? raw : const <String, dynamic>{},
    );
    final data = response.data ?? const <String, dynamic>{};
    return {
      'format': data['format']?.toString() ?? format,
      'paper_width': data['paper_width']?.toString() ?? paperWidth,
      'pdf_url': data['pdf_url']?.toString() ?? '',
      'filename': data['filename']?.toString() ?? '',
    };
  }
}
