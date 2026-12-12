import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_client.dart';
import 'package:dockrent_app/core/network/api_response.dart';
import 'package:dockrent_app/models/common/paginated_result.dart';
import 'package:dockrent_app/ui/views/cash_bank/models/financial_account_model.dart';
import 'package:dockrent_app/ui/views/cash_bank/models/financial_transaction_model.dart';

class CashBankService {
  final ApiClient _apiClient;

  CashBankService({ApiClient? apiClient})
      : _apiClient = apiClient ?? locator<ApiClient>();

  Future<CashBankSummaryModel> getSummary({
    String? dateFrom,
    String? dateTo,
  }) async {
    final response = await _apiClient.get<CashBankSummaryModel>(
      '/cash-bank/summary',
      queryParameters: {
        if (dateFrom != null && dateFrom.isNotEmpty) 'date_from': dateFrom,
        if (dateTo != null && dateTo.isNotEmpty) 'date_to': dateTo,
      },
      dataParser: (raw) => CashBankSummaryModel.fromJson(
        raw is Map<String, dynamic> ? raw : const {},
      ),
    );

    return response.data ?? const CashBankSummaryModel();
  }

  Future<PaginatedResult<FinancialAccountModel>> getAccounts({
    String? accountType,
    bool? isActive,
    String? search,
    int page = 1,
    int perPage = 15,
  }) async {
    final response = await _apiClient.get<List<FinancialAccountModel>>(
      '/cash-bank/accounts',
      queryParameters: {
        'page': page,
        'per_page': perPage,
        if (accountType != null && accountType.isNotEmpty)
          'account_type': accountType,
        if (isActive != null) 'is_active': isActive ? 'true' : 'false',
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
      dataParser: (raw) => raw is List
          ? raw
              .whereType<Map<String, dynamic>>()
              .map(FinancialAccountModel.fromJson)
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

  Future<FinancialAccountModel> getAccount(int id) async {
    final response = await _apiClient.get<FinancialAccountModel>(
      '/cash-bank/accounts/$id',
      dataParser: (raw) => FinancialAccountModel.fromJson(
        raw is Map<String, dynamic> ? raw : const {},
      ),
    );
    return response.data!;
  }

  Future<FinancialAccountModel> createAccount(
    Map<String, dynamic> payload,
  ) async {
    final response = await _apiClient.post<FinancialAccountModel>(
      '/cash-bank/accounts',
      data: payload,
      dataParser: (raw) => FinancialAccountModel.fromJson(
        raw is Map<String, dynamic> ? raw : const {},
      ),
    );
    return response.data!;
  }

  Future<FinancialAccountModel> updateAccount(
    int id,
    Map<String, dynamic> payload,
  ) async {
    final response = await _apiClient.put<FinancialAccountModel>(
      '/cash-bank/accounts/$id',
      data: payload,
      dataParser: (raw) => FinancialAccountModel.fromJson(
        raw is Map<String, dynamic> ? raw : const {},
      ),
    );
    return response.data!;
  }

  Future<FinancialAccountModel> updateAccountStatus(
    int id,
    bool isActive,
  ) async {
    final response = await _apiClient.patch<FinancialAccountModel>(
      '/cash-bank/accounts/$id/status',
      data: {'is_active': isActive},
      dataParser: (raw) => FinancialAccountModel.fromJson(
        raw is Map<String, dynamic> ? raw : const {},
      ),
    );
    return response.data!;
  }

  Future<FinancialAccountModel> setOpeningBalance(
    int accountId, {
    required double openingBalance,
    required String openingBalanceDate,
    String? notes,
  }) async {
    final response = await _apiClient.post<FinancialAccountModel>(
      '/cash-bank/accounts/$accountId/opening-balance',
      data: {
        'opening_balance': openingBalance,
        'opening_balance_date': openingBalanceDate,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
      dataParser: (raw) => FinancialAccountModel.fromJson(
        raw is Map<String, dynamic> ? raw : const {},
      ),
    );
    return response.data!;
  }

  Future<CashBankLedgerResult> getAccountLedger(
    int accountId, {
    String? dateFrom,
    String? dateTo,
    String? transactionType,
    String? search,
    int page = 1,
    int perPage = 15,
  }) async {
    final response = await _apiClient.get<CashBankLedgerResult>(
      '/cash-bank/accounts/$accountId/ledger',
      queryParameters: {
        'page': page,
        'per_page': perPage,
        if (dateFrom != null && dateFrom.isNotEmpty) 'date_from': dateFrom,
        if (dateTo != null && dateTo.isNotEmpty) 'date_to': dateTo,
        if (transactionType != null && transactionType.isNotEmpty)
          'transaction_type': transactionType,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
      dataParser: (raw) => CashBankLedgerResult.fromJson(
        raw is Map<String, dynamic> ? raw : const {},
      ),
    );
    return response.data!;
  }

  Future<CashBankLedgerResult> getCashBook({
    String? dateFrom,
    String? dateTo,
    int? financialAccountId,
    String? transactionType,
    String? search,
    int page = 1,
    int perPage = 15,
  }) {
    return _getBook(
      '/cash-bank/cash-book',
      dateFrom: dateFrom,
      dateTo: dateTo,
      financialAccountId: financialAccountId,
      transactionType: transactionType,
      search: search,
      page: page,
      perPage: perPage,
    );
  }

  Future<CashBankLedgerResult> getBankBook({
    String? dateFrom,
    String? dateTo,
    int? financialAccountId,
    String? transactionType,
    String? search,
    int page = 1,
    int perPage = 15,
  }) {
    return _getBook(
      '/cash-bank/bank-book',
      dateFrom: dateFrom,
      dateTo: dateTo,
      financialAccountId: financialAccountId,
      transactionType: transactionType,
      search: search,
      page: page,
      perPage: perPage,
    );
  }

  Future<CashBankLedgerResult> _getBook(
    String path, {
    String? dateFrom,
    String? dateTo,
    int? financialAccountId,
    String? transactionType,
    String? search,
    int page = 1,
    int perPage = 15,
  }) async {
    final response = await _apiClient.get<CashBankLedgerResult>(
      path,
      queryParameters: {
        'page': page,
        'per_page': perPage,
        if (dateFrom != null && dateFrom.isNotEmpty) 'date_from': dateFrom,
        if (dateTo != null && dateTo.isNotEmpty) 'date_to': dateTo,
        if (financialAccountId != null)
          'financial_account_id': financialAccountId,
        if (transactionType != null && transactionType.isNotEmpty)
          'transaction_type': transactionType,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
      dataParser: (raw) => CashBankLedgerResult.fromJson(
        raw is Map<String, dynamic> ? raw : const {},
      ),
    );
    return response.data!;
  }

  Future<PaginatedResult<FinancialTransactionModel>> getTransactions({
    String? transactionType,
    String? status,
    int? financialAccountId,
    String? dateFrom,
    String? dateTo,
    String? search,
    int page = 1,
    int perPage = 15,
  }) async {
    final response = await _apiClient.get<List<FinancialTransactionModel>>(
      '/cash-bank/transactions',
      queryParameters: {
        'page': page,
        'per_page': perPage,
        if (transactionType != null && transactionType.isNotEmpty)
          'transaction_type': transactionType,
        if (status != null && status.isNotEmpty) 'status': status,
        if (financialAccountId != null)
          'financial_account_id': financialAccountId,
        if (dateFrom != null && dateFrom.isNotEmpty) 'date_from': dateFrom,
        if (dateTo != null && dateTo.isNotEmpty) 'date_to': dateTo,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
      dataParser: (raw) => raw is List
          ? raw
              .whereType<Map<String, dynamic>>()
              .map(FinancialTransactionModel.fromJson)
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

  Future<FinancialTransactionModel> getTransaction(int id) async {
    final response = await _apiClient.get<FinancialTransactionModel>(
      '/cash-bank/transactions/$id',
      dataParser: (raw) => FinancialTransactionModel.fromJson(
        raw is Map<String, dynamic> ? raw : const {},
      ),
    );
    return response.data!;
  }

  Future<FinancialTransactionModel> recordReceipt(
    Map<String, dynamic> payload,
  ) async {
    final response = await _apiClient.post<FinancialTransactionModel>(
      '/cash-bank/receipts',
      data: payload,
      dataParser: (raw) => FinancialTransactionModel.fromJson(
        raw is Map<String, dynamic> ? raw : const {},
      ),
    );
    return response.data!;
  }

  Future<FinancialTransactionModel> recordPayment(
    Map<String, dynamic> payload,
  ) async {
    final response = await _apiClient.post<FinancialTransactionModel>(
      '/cash-bank/payments',
      data: payload,
      dataParser: (raw) => FinancialTransactionModel.fromJson(
        raw is Map<String, dynamic> ? raw : const {},
      ),
    );
    return response.data!;
  }

  Future<FinancialTransactionModel> recordTransfer(
    Map<String, dynamic> payload,
  ) async {
    final response = await _apiClient.post<FinancialTransactionModel>(
      '/cash-bank/transfers',
      data: payload,
      dataParser: (raw) => FinancialTransactionModel.fromJson(
        raw is Map<String, dynamic> ? raw : const {},
      ),
    );
    return response.data!;
  }

  Future<FinancialTransactionModel> recordAdjustment(
    Map<String, dynamic> payload,
  ) async {
    final response = await _apiClient.post<FinancialTransactionModel>(
      '/cash-bank/adjustments',
      data: payload,
      dataParser: (raw) => FinancialTransactionModel.fromJson(
        raw is Map<String, dynamic> ? raw : const {},
      ),
    );
    return response.data!;
  }

  Future<FinancialTransactionModel> reverseTransaction(
    int transactionId, {
    String? reason,
  }) async {
    final response = await _apiClient.post<FinancialTransactionModel>(
      '/cash-bank/transactions/$transactionId/reverse',
      data: {
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
      dataParser: (raw) => FinancialTransactionModel.fromJson(
        raw is Map<String, dynamic> ? raw : const {},
      ),
    );
    return response.data!;
  }
}
