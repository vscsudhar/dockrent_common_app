import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_client.dart';
import 'package:dockrent_app/core/network/api_response.dart';
import 'package:dockrent_app/models/common/paginated_result.dart';
import 'package:dockrent_app/ui/views/payment_management/models/payment_model.dart';

class PaymentTransactionInput {
  final int paymentMethodId;
  final double amount;
  final String? referenceNumber;
  final String? transactionDate;
  final String? notes;

  const PaymentTransactionInput({
    required this.paymentMethodId,
    required this.amount,
    this.referenceNumber,
    this.transactionDate,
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
      if (normalize(transactionDate) != null)
        'transaction_date': normalize(transactionDate),
      if (normalize(notes) != null) 'notes': normalize(notes),
    };
  }
}

class PaymentAllocationInput {
  final String documentType;
  final int documentId;
  final double allocatedAmount;

  const PaymentAllocationInput({
    required this.documentType,
    required this.documentId,
    required this.allocatedAmount,
  });

  Map<String, dynamic> toJson() {
    return {
      'document_type': documentType,
      'document_id': documentId,
      'allocated_amount': allocatedAmount,
    };
  }
}

class PaymentService {
  final ApiClient _apiClient;

  PaymentService({ApiClient? apiClient})
      : _apiClient = apiClient ?? locator<ApiClient>();

  Future<PaginatedResult<PaymentModel>> getPayments({
    String? search,
    String? partyType,
    String? paymentType,
    int? customerId,
    int? vendorId,
    int? paymentMethodId,
    String? status,
    String? dateFrom,
    String? dateTo,
    int page = 1,
    int perPage = 15,
    String sortBy = 'payment_date',
    String sortDirection = 'desc',
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'per_page': perPage,
      'sort_by': sortBy,
      'sort_direction': sortDirection,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (partyType != null && partyType.trim().isNotEmpty)
        'party_type': partyType.trim(),
      if (paymentType != null && paymentType.trim().isNotEmpty)
        'payment_type': paymentType.trim(),
      if (customerId != null) 'customer_id': customerId,
      if (vendorId != null) 'vendor_id': vendorId,
      if (paymentMethodId != null) 'payment_method_id': paymentMethodId,
      if (status != null && status.trim().isNotEmpty) 'status': status.trim(),
      if (dateFrom != null && dateFrom.trim().isNotEmpty)
        'date_from': dateFrom.trim(),
      if (dateTo != null && dateTo.trim().isNotEmpty) 'date_to': dateTo.trim(),
    };

    final response = await _apiClient.get<List<PaymentModel>>(
      '/payments',
      queryParameters: queryParams,
      dataParser: (raw) {
        if (raw is List) {
          return raw
              .whereType<Map<String, dynamic>>()
              .map(PaymentModel.fromJson)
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

  Future<PaymentModel> getPayment(int id) async {
    final response = await _apiClient.get<PaymentModel>(
      '/payments/$id',
      dataParser: (raw) => PaymentModel.fromJson(raw as Map<String, dynamic>),
    );
    final payment = response.data;
    if (payment == null) {
      throw StateError('Payment response was empty.');
    }
    return payment;
  }

  Future<PaymentModel> createPayment({
    required String partyType,
    int? customerId,
    int? vendorId,
    required String paymentDate,
    String? notes,
    required List<PaymentTransactionInput> transactions,
    List<PaymentAllocationInput> allocations = const [],
  }) async {
    final trimmedNotes = notes?.trim();
    final response = await _apiClient.post<PaymentModel>(
      '/payments',
      data: {
        'party_type': partyType,
        'customer_id': partyType == 'customer' ? customerId : null,
        'vendor_id': partyType == 'vendor' ? vendorId : null,
        'payment_date': paymentDate.trim(),
        'notes': (trimmedNotes != null && trimmedNotes.isNotEmpty)
            ? trimmedNotes
            : null,
        'transactions': transactions.map((t) => t.toJson()).toList(),
        if (allocations.isNotEmpty)
          'allocations': allocations.map((a) => a.toJson()).toList(),
      },
      dataParser: (raw) => PaymentModel.fromJson(raw as Map<String, dynamic>),
    );
    final payment = response.data;
    if (payment == null) {
      throw StateError('Create payment response was empty.');
    }
    return payment;
  }

  Future<PaymentModel> addAllocations(
    int paymentId, {
    required List<PaymentAllocationInput> allocations,
  }) async {
    final response = await _apiClient.post<PaymentModel>(
      '/payments/$paymentId/allocations',
      data: {
        'allocations': allocations.map((a) => a.toJson()).toList(),
      },
      dataParser: (raw) => PaymentModel.fromJson(raw as Map<String, dynamic>),
    );
    final payment = response.data;
    if (payment == null) {
      throw StateError('Add allocations response was empty.');
    }
    return payment;
  }

  Future<PaymentModel> removeAllocation(int paymentId, int allocationId) async {
    final response = await _apiClient.delete<PaymentModel>(
      '/payments/$paymentId/allocations/$allocationId',
      dataParser: (raw) => PaymentModel.fromJson(raw as Map<String, dynamic>),
    );
    final payment = response.data;
    if (payment == null) {
      throw StateError('Remove allocation response was empty.');
    }
    return payment;
  }

  Future<PaymentModel> reversePayment(int paymentId) async {
    final response = await _apiClient.post<PaymentModel>(
      '/payments/$paymentId/reverse',
      dataParser: (raw) => PaymentModel.fromJson(raw as Map<String, dynamic>),
    );
    final payment = response.data;
    if (payment == null) {
      throw StateError('Reverse payment response was empty.');
    }
    return payment;
  }

  Future<PaymentSummaryModel> getSummary({
    String? dateFrom,
    String? dateTo,
  }) async {
    final queryParams = <String, dynamic>{
      if (dateFrom != null && dateFrom.trim().isNotEmpty)
        'date_from': dateFrom.trim(),
      if (dateTo != null && dateTo.trim().isNotEmpty) 'date_to': dateTo.trim(),
    };
    final response = await _apiClient.get<PaymentSummaryModel>(
      '/payments/summary',
      queryParameters: queryParams,
      dataParser: (raw) =>
          PaymentSummaryModel.fromJson(raw as Map<String, dynamic>),
    );
    return response.data ?? const PaymentSummaryModel();
  }

  Future<List<CustomerOutstandingModel>> getCustomerOutstanding({
    String? search,
  }) async {
    final response = await _apiClient.get<List<CustomerOutstandingModel>>(
      '/payments/customer-outstanding',
      queryParameters: {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
      dataParser: (raw) {
        if (raw is List) {
          return raw
              .whereType<Map<String, dynamic>>()
              .map(CustomerOutstandingModel.fromJson)
              .toList();
        }
        return const [];
      },
    );
    return response.data ?? const [];
  }

  Future<List<VendorOutstandingModel>> getVendorOutstanding({
    String? search,
  }) async {
    final response = await _apiClient.get<List<VendorOutstandingModel>>(
      '/payments/vendor-outstanding',
      queryParameters: {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
      dataParser: (raw) {
        if (raw is List) {
          return raw
              .whereType<Map<String, dynamic>>()
              .map(VendorOutstandingModel.fromJson)
              .toList();
        }
        return const [];
      },
    );
    return response.data ?? const [];
  }
}
