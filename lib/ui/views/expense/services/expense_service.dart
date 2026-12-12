import 'package:dio/dio.dart';
import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_client.dart';
import 'package:dockrent_app/core/network/api_response.dart';
import 'package:dockrent_app/models/common/paginated_result.dart';
import 'package:dockrent_app/ui/views/expense/models/expense_category_model.dart';
import 'package:dockrent_app/ui/views/expense/models/expense_model.dart';

class ExpenseService {
  final ApiClient _apiClient;

  ExpenseService({ApiClient? apiClient})
      : _apiClient = apiClient ?? locator<ApiClient>();

  // Categories
  Future<PaginatedResult<ExpenseCategoryModel>> getCategories({
    String? search,
    bool? isActive,
    int page = 1,
    int perPage = 15,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'per_page': perPage,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (isActive != null) 'is_active': isActive ? 'true' : 'false',
    };

    final response = await _apiClient.get<List<ExpenseCategoryModel>>(
      '/expenses/categories',
      queryParameters: queryParams,
      dataParser: (raw) {
        if (raw is List) {
          return raw
              .whereType<Map<String, dynamic>>()
              .map(ExpenseCategoryModel.fromJson)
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

  Future<ExpenseCategoryModel> getCategory(int id) async {
    final response = await _apiClient.get<ExpenseCategoryModel>(
      '/expenses/categories/$id',
      dataParser: (raw) =>
          ExpenseCategoryModel.fromJson(raw as Map<String, dynamic>),
    );
    final category = response.data;
    if (category == null) {
      throw StateError('Expense category response was empty.');
    }
    return category;
  }

  Future<ExpenseCategoryModel> createCategory({
    required String name,
    String? description,
    bool isActive = true,
  }) async {
    final trimmedDesc = description?.trim();
    final response = await _apiClient.post<ExpenseCategoryModel>(
      '/expenses/categories',
      data: {
        'name': name.trim(),
        'description': (trimmedDesc != null && trimmedDesc.isNotEmpty)
            ? trimmedDesc
            : null,
        'is_active': isActive,
      },
      dataParser: (raw) =>
          ExpenseCategoryModel.fromJson(raw as Map<String, dynamic>),
    );
    final category = response.data;
    if (category == null) {
      throw StateError('Create expense category response was empty.');
    }
    return category;
  }

  Future<ExpenseCategoryModel> updateCategory(
    int id, {
    required String name,
    String? description,
    bool isActive = true,
  }) async {
    final trimmedDesc = description?.trim();
    final response = await _apiClient.put<ExpenseCategoryModel>(
      '/expenses/categories/$id',
      data: {
        'name': name.trim(),
        'description': (trimmedDesc != null && trimmedDesc.isNotEmpty)
            ? trimmedDesc
            : null,
        'is_active': isActive,
      },
      dataParser: (raw) =>
          ExpenseCategoryModel.fromJson(raw as Map<String, dynamic>),
    );
    final category = response.data;
    if (category == null) {
      throw StateError('Update expense category response was empty.');
    }
    return category;
  }

  Future<ExpenseCategoryModel> updateCategoryStatus(
    int id,
    bool isActive,
  ) async {
    final response = await _apiClient.patch<ExpenseCategoryModel>(
      '/expenses/categories/$id/status',
      data: {'is_active': isActive},
      dataParser: (raw) =>
          ExpenseCategoryModel.fromJson(raw as Map<String, dynamic>),
    );
    final category = response.data;
    if (category == null) {
      throw StateError('Update category status response was empty.');
    }
    return category;
  }

  Future<void> deleteCategory(int id) async {
    await _apiClient.delete<dynamic>('/expenses/categories/$id');
  }

  // Expenses
  Future<PaginatedResult<ExpenseModel>> getExpenses({
    String? search,
    int? expenseCategoryId,
    int? paymentMethodId,
    int? vendorId,
    String? dateFrom,
    String? dateTo,
    int page = 1,
    int perPage = 15,
    String sortBy = 'expense_date',
    String sortDirection = 'desc',
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'per_page': perPage,
      'sort_by': sortBy,
      'sort_direction': sortDirection,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (expenseCategoryId != null) 'expense_category_id': expenseCategoryId,
      if (paymentMethodId != null) 'payment_method_id': paymentMethodId,
      if (vendorId != null) 'vendor_id': vendorId,
      if (dateFrom != null && dateFrom.trim().isNotEmpty)
        'date_from': dateFrom.trim(),
      if (dateTo != null && dateTo.trim().isNotEmpty) 'date_to': dateTo.trim(),
    };

    final response = await _apiClient.get<List<ExpenseModel>>(
      '/expenses',
      queryParameters: queryParams,
      dataParser: (raw) {
        if (raw is List) {
          return raw
              .whereType<Map<String, dynamic>>()
              .map(ExpenseModel.fromJson)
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

  Future<ExpenseModel> getExpense(int id) async {
    final response = await _apiClient.get<ExpenseModel>(
      '/expenses/$id',
      dataParser: (raw) => ExpenseModel.fromJson(raw as Map<String, dynamic>),
    );
    final expense = response.data;
    if (expense == null) {
      throw StateError('Expense response was empty.');
    }
    return expense;
  }

  Future<ExpenseModel> createExpense({
    required int expenseCategoryId,
    required String expenseDate,
    required double amount,
    double taxAmount = 0.0,
    int? paymentMethodId,
    int? financialAccountId,
    int? vendorId,
    String? referenceNumber,
    String? notes,
    ExpenseAttachmentSelection? attachment,
    ProgressCallback? onSendProgress,
  }) async {
    final payload = _buildPayload(
      expenseCategoryId: expenseCategoryId,
      expenseDate: expenseDate,
      amount: amount,
      taxAmount: taxAmount,
      paymentMethodId: paymentMethodId,
      financialAccountId: financialAccountId,
      vendorId: vendorId,
      referenceNumber: referenceNumber,
      notes: notes,
    );

    final dynamic requestBody;
    if (attachment != null) {
      final formMap = Map<String, dynamic>.from(payload)
        ..removeWhere((_, v) => v == null);
      formMap['bill_attachment'] = MultipartFile.fromBytes(
        attachment.bytes,
        filename: attachment.fileName,
      );
      requestBody = FormData.fromMap(formMap);
    } else {
      requestBody = payload;
    }

    final response = await _apiClient.post<ExpenseModel>(
      '/expenses',
      data: requestBody,
      options: attachment != null
          ? Options(contentType: 'multipart/form-data')
          : null,
      onSendProgress: onSendProgress,
      dataParser: (raw) => ExpenseModel.fromJson(raw as Map<String, dynamic>),
    );

    final expense = response.data;
    if (expense == null) {
      throw StateError('Create expense response was empty.');
    }
    return expense;
  }

  Future<ExpenseModel> updateExpense(
    int id, {
    required int expenseCategoryId,
    required String expenseDate,
    required double amount,
    double taxAmount = 0.0,
    int? paymentMethodId,
    int? financialAccountId,
    int? vendorId,
    String? referenceNumber,
    String? notes,
    ExpenseAttachmentSelection? attachment,
    bool removeAttachment = false,
    ProgressCallback? onSendProgress,
  }) async {
    final payload = _buildPayload(
      expenseCategoryId: expenseCategoryId,
      expenseDate: expenseDate,
      amount: amount,
      taxAmount: taxAmount,
      paymentMethodId: paymentMethodId,
      financialAccountId: financialAccountId,
      vendorId: vendorId,
      referenceNumber: referenceNumber,
      notes: notes,
    );

    if (attachment != null) {
      final formMap = Map<String, dynamic>.from(payload)
        ..removeWhere((_, v) => v == null);
      formMap['_method'] = 'PUT';
      formMap['bill_attachment'] = MultipartFile.fromBytes(
        attachment.bytes,
        filename: attachment.fileName,
      );

      final response = await _apiClient.post<ExpenseModel>(
        '/expenses/$id',
        data: FormData.fromMap(formMap),
        options: Options(contentType: 'multipart/form-data'),
        onSendProgress: onSendProgress,
        dataParser: (raw) => ExpenseModel.fromJson(raw as Map<String, dynamic>),
      );
      final expense = response.data;
      if (expense == null) {
        throw StateError('Update expense response was empty.');
      }
      return expense;
    }

    final response = await _apiClient.put<ExpenseModel>(
      '/expenses/$id',
      data: {
        ...payload,
        if (removeAttachment) 'remove_attachment': true,
      },
      dataParser: (raw) => ExpenseModel.fromJson(raw as Map<String, dynamic>),
    );
    final expense = response.data;
    if (expense == null) {
      throw StateError('Update expense response was empty.');
    }
    return expense;
  }

  Future<void> deleteExpense(int id) async {
    await _apiClient.delete<dynamic>('/expenses/$id');
  }

  Future<List<int>> downloadAttachment(int expenseId) async {
    final response = await _apiClient.get<List<int>>(
      '/expenses/$expenseId/attachment',
      options: Options(responseType: ResponseType.bytes),
      dataParser: (raw) {
        if (raw is List<int>) return raw;
        if (raw is List) return raw.cast<int>();
        return const [];
      },
    );
    return response.data ?? const [];
  }

  // Summary & Report
  Future<ExpenseSummaryModel> getSummary({
    String? dateFrom,
    String? dateTo,
  }) async {
    final queryParams = <String, dynamic>{
      if (dateFrom != null && dateFrom.trim().isNotEmpty)
        'date_from': dateFrom.trim(),
      if (dateTo != null && dateTo.trim().isNotEmpty) 'date_to': dateTo.trim(),
    };

    final response = await _apiClient.get<ExpenseSummaryModel>(
      '/expenses/summary',
      queryParameters: queryParams,
      dataParser: (raw) =>
          ExpenseSummaryModel.fromJson(raw as Map<String, dynamic>),
    );
    final summary = response.data;
    if (summary == null) {
      throw StateError('Expense summary response was empty.');
    }
    return summary;
  }

  Future<ExpenseReportModel> getReport({
    String? dateFrom,
    String? dateTo,
    int? expenseCategoryId,
    int? paymentMethodId,
    int? vendorId,
    int page = 1,
    int perPage = 15,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'per_page': perPage,
      if (dateFrom != null && dateFrom.trim().isNotEmpty)
        'date_from': dateFrom.trim(),
      if (dateTo != null && dateTo.trim().isNotEmpty) 'date_to': dateTo.trim(),
      if (expenseCategoryId != null) 'expense_category_id': expenseCategoryId,
      if (paymentMethodId != null) 'payment_method_id': paymentMethodId,
      if (vendorId != null) 'vendor_id': vendorId,
    };

    final response = await _apiClient.get<Map<String, dynamic>>(
      '/expenses/report',
      queryParameters: queryParams,
      dataParser: (raw) => (raw as Map<String, dynamic>?) ?? const {},
    );

    return ExpenseReportModel.fromJson(
      response.data ?? const {},
      response.meta,
    );
  }

  Map<String, dynamic> _buildPayload({
    required int expenseCategoryId,
    required String expenseDate,
    required double amount,
    required double taxAmount,
    int? paymentMethodId,
    int? financialAccountId,
    int? vendorId,
    String? referenceNumber,
    String? notes,
  }) {
    String? normalize(String? value) {
      final trimmed = value?.trim();
      if (trimmed == null || trimmed.isEmpty) return null;
      return trimmed;
    }

    return {
      'expense_category_id': expenseCategoryId,
      'expense_date': expenseDate.trim(),
      'amount': amount,
      'tax_amount': taxAmount,
      'payment_method_id': paymentMethodId,
      'financial_account_id': financialAccountId,
      'vendor_id': vendorId,
      'reference_number': normalize(referenceNumber),
      'notes': normalize(notes),
    };
  }
}
