import 'dart:async';

import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/views/cash_bank/models/financial_account_model.dart';
import 'package:dockrent_app/ui/views/cash_bank/models/financial_transaction_model.dart';
import 'package:dockrent_app/ui/views/cash_bank/services/cash_bank_service.dart';
import 'package:dockrent_app/ui/views/masters/models/payment_method_model.dart';
import 'package:dockrent_app/ui/views/masters/services/masters_service.dart';
import 'package:stacked/stacked.dart';

class CashBankViewModel extends BaseViewModel {
  final CashBankService _cashBankService;
  final MastersService _mastersService;

  CashBankViewModel({
    CashBankService? cashBankService,
    MastersService? mastersService,
  })  : _cashBankService = cashBankService ?? locator<CashBankService>(),
        _mastersService = mastersService ?? locator<MastersService>();

  CashBankSummaryModel _summary = const CashBankSummaryModel();
  List<FinancialAccountModel> _accounts = const [];
  List<FinancialAccountModel> _activeAccounts = const [];
  List<FinancialTransactionModel> _transactions = const [];
  List<PaymentMethodModel> _paymentMethods = const [];

  CashBankLedgerResult? _cashBook;
  CashBankLedgerResult? _bankBook;

  bool _isLoading = false;
  bool _isBooksLoading = false;
  bool _isMutating = false;
  String? _errorMessage;
  String? _booksErrorMessage;

  // Summary / Overview filters
  String _summaryDateFrom = '';
  String _summaryDateTo = '';

  // Accounts filters
  String _accountSearch = '';
  String? _accountTypeFilter;
  bool? _accountActiveFilter;
  int _accountPage = 1;
  int _accountLastPage = 1;
  int _accountTotal = 0;

  // Transactions filters
  String _txSearch = '';
  String? _txTypeFilter;
  String? _txStatusFilter;
  int? _txAccountIdFilter;
  String? _txDateFrom;
  String? _txDateTo;
  int _txPage = 1;
  int _txLastPage = 1;
  int _txTotal = 0;

  // Cash & Bank book filters
  String? _bookDateFrom;
  String? _bookDateTo;
  int? _cashBookAccountId;
  int? _bankBookAccountId;
  String _cashBookSearch = '';
  String _bankBookSearch = '';
  int _cashBookPage = 1;
  int _bankBookPage = 1;

  Timer? _searchDebounce;
  int _epoch = 0;
  int _bookEpoch = 0;

  CashBankSummaryModel get summary => _summary;
  List<FinancialAccountModel> get accounts => _accounts;
  List<FinancialAccountModel> get activeAccounts => _activeAccounts;
  List<FinancialTransactionModel> get transactions => _transactions;
  List<PaymentMethodModel> get paymentMethods => _paymentMethods;
  CashBankLedgerResult? get cashBook => _cashBook;
  CashBankLedgerResult? get bankBook => _bankBook;

  bool get isLoading => _isLoading;
  bool get isBooksLoading => _isBooksLoading;
  bool get isMutating => _isMutating;
  String? get errorMessage => _errorMessage;
  String? get booksErrorMessage => _booksErrorMessage;

  String get summaryDateFrom => _summaryDateFrom;
  String get summaryDateTo => _summaryDateTo;

  String get accountSearch => _accountSearch;
  String? get accountTypeFilter => _accountTypeFilter;
  bool? get accountActiveFilter => _accountActiveFilter;
  int get accountPage => _accountPage;
  int get accountLastPage => _accountLastPage;
  int get accountTotal => _accountTotal;

  String get txSearch => _txSearch;
  String? get txTypeFilter => _txTypeFilter;
  String? get txStatusFilter => _txStatusFilter;
  int? get txAccountIdFilter => _txAccountIdFilter;
  String? get txDateFrom => _txDateFrom;
  String? get txDateTo => _txDateTo;
  int get txPage => _txPage;
  int get txLastPage => _txLastPage;
  int get txTotal => _txTotal;

  String? get bookDateFrom => _bookDateFrom;
  String? get bookDateTo => _bookDateTo;
  int? get cashBookAccountId => _cashBookAccountId;
  int? get bankBookAccountId => _bankBookAccountId;
  String get cashBookSearch => _cashBookSearch;
  String get bankBookSearch => _bankBookSearch;

  Future<void> initialize() async {
    await refreshAll();
  }

  Future<void> onCompanyChanged() async {
    _searchDebounce?.cancel();
    _epoch++;
    _bookEpoch++;
    _summary = const CashBankSummaryModel();
    _accounts = const [];
    _activeAccounts = const [];
    _transactions = const [];
    _paymentMethods = const [];
    _cashBook = null;
    _bankBook = null;
    _accountPage = 1;
    _txPage = 1;
    _cashBookPage = 1;
    _bankBookPage = 1;
    _txAccountIdFilter = null;
    _cashBookAccountId = null;
    _bankBookAccountId = null;
    _errorMessage = null;
    _booksErrorMessage = null;
    notifyListeners();
    await refreshAll();
  }

  Future<void> refreshAll() async {
    final epoch = ++_epoch;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _cashBankService.getSummary(
          dateFrom: _summaryDateFrom.isEmpty ? null : _summaryDateFrom,
          dateTo: _summaryDateTo.isEmpty ? null : _summaryDateTo,
        ),
        _cashBankService.getAccounts(
          accountType: _accountTypeFilter,
          isActive: _accountActiveFilter,
          search: _accountSearch,
          page: _accountPage,
          perPage: 15,
        ),
        _cashBankService.getAccounts(isActive: true, page: 1, perPage: 100),
        _cashBankService.getTransactions(
          transactionType: _txTypeFilter,
          status: _txStatusFilter,
          financialAccountId: _txAccountIdFilter,
          dateFrom: _txDateFrom,
          dateTo: _txDateTo,
          search: _txSearch,
          page: _txPage,
          perPage: 15,
        ),
        _mastersService.getPaymentMethods(
          isActive: true,
          page: 1,
          perPage: 100,
        ),
      ]);

      if (epoch != _epoch) return;

      _summary = results[0] as CashBankSummaryModel;
      final accRes = results[1] as dynamic;
      _accounts = List<FinancialAccountModel>.from(accRes.items as List);
      _accountPage = accRes.meta.currentPage as int;
      _accountLastPage = accRes.meta.lastPage as int;
      _accountTotal = accRes.meta.total as int;

      final activeRes = results[2] as dynamic;
      _activeAccounts =
          List<FinancialAccountModel>.from(activeRes.items as List);

      final txRes = results[3] as dynamic;
      _transactions = List<FinancialTransactionModel>.from(txRes.items as List);
      _txPage = txRes.meta.currentPage as int;
      _txLastPage = txRes.meta.lastPage as int;
      _txTotal = txRes.meta.total as int;

      final pmRes = results[4] as dynamic;
      _paymentMethods = List<PaymentMethodModel>.from(pmRes.items as List);
    } on ApiException catch (e) {
      if (epoch != _epoch) return;
      _errorMessage = e.message;
    } catch (_) {
      if (epoch != _epoch) return;
      _errorMessage = 'Failed to load Cash & Bank data.';
    } finally {
      if (epoch == _epoch) {
        _isLoading = false;
        notifyListeners();
      }
    }

    await loadBooks();
  }

  Future<void> loadBooks() async {
    final epoch = ++_bookEpoch;
    _isBooksLoading = true;
    _booksErrorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _cashBankService.getCashBook(
          dateFrom: _bookDateFrom,
          dateTo: _bookDateTo,
          financialAccountId: _cashBookAccountId,
          search: _cashBookSearch,
          page: _cashBookPage,
          perPage: 15,
        ),
        _cashBankService.getBankBook(
          dateFrom: _bookDateFrom,
          dateTo: _bookDateTo,
          financialAccountId: _bankBookAccountId,
          search: _bankBookSearch,
          page: _bankBookPage,
          perPage: 15,
        ),
      ]);

      if (epoch != _bookEpoch) return;
      _cashBook = results[0];
      _bankBook = results[1];
    } on ApiException catch (e) {
      if (epoch != _bookEpoch) return;
      _booksErrorMessage = e.message;
    } catch (_) {
      if (epoch != _bookEpoch) return;
      _booksErrorMessage = 'Failed to load Cash & Bank books.';
    } finally {
      if (epoch == _bookEpoch) {
        _isBooksLoading = false;
        notifyListeners();
      }
    }
  }

  void setSummaryDates(String from, String to) {
    _summaryDateFrom = from;
    _summaryDateTo = to;
    refreshAll();
  }

  void setAccountSearch(String value) {
    _accountSearch = value;
    _accountPage = 1;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), refreshAll);
  }

  void setAccountFilters({String? accountType, bool? isActive}) {
    _accountTypeFilter = accountType;
    _accountActiveFilter = isActive;
    _accountPage = 1;
    refreshAll();
  }

  void goToAccountPage(int page) {
    if (page < 1 || page > _accountLastPage || page == _accountPage) return;
    _accountPage = page;
    refreshAll();
  }

  void setTxSearch(String value) {
    _txSearch = value;
    _txPage = 1;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), refreshAll);
  }

  void setTxFilters({
    String? transactionType,
    String? status,
    int? financialAccountId,
    String? dateFrom,
    String? dateTo,
  }) {
    _txTypeFilter = transactionType;
    _txStatusFilter = status;
    _txAccountIdFilter = financialAccountId;
    _txDateFrom = dateFrom;
    _txDateTo = dateTo;
    _txPage = 1;
    refreshAll();
  }

  void goToTxPage(int page) {
    if (page < 1 || page > _txLastPage || page == _txPage) return;
    _txPage = page;
    refreshAll();
  }

  void setBookDateRange(String? from, String? to) {
    _bookDateFrom = from;
    _bookDateTo = to;
    _cashBookPage = 1;
    _bankBookPage = 1;
    loadBooks();
  }

  void setCashBookFilters({int? accountId, String? search}) {
    _cashBookAccountId = accountId;
    if (search != null) _cashBookSearch = search;
    _cashBookPage = 1;
    loadBooks();
  }

  void setBankBookFilters({int? accountId, String? search}) {
    _bankBookAccountId = accountId;
    if (search != null) _bankBookSearch = search;
    _bankBookPage = 1;
    loadBooks();
  }

  void goToCashBookPage(int page) {
    _cashBookPage = page;
    loadBooks();
  }

  void goToBankBookPage(int page) {
    _bankBookPage = page;
    loadBooks();
  }

  Future<FinancialAccountModel> getAccount(int id) =>
      _cashBankService.getAccount(id);

  Future<CashBankLedgerResult> getAccountLedger(
    int accountId, {
    String? dateFrom,
    String? dateTo,
    String? transactionType,
    String? search,
    int page = 1,
  }) =>
      _cashBankService.getAccountLedger(
        accountId,
        dateFrom: dateFrom,
        dateTo: dateTo,
        transactionType: transactionType,
        search: search,
        page: page,
      );

  Future<FinancialTransactionModel> getTransaction(int id) =>
      _cashBankService.getTransaction(id);

  Future<FinancialAccountModel> saveAccount(
    Map<String, dynamic> payload, {
    int? editingId,
  }) async {
    _isMutating = true;
    notifyListeners();
    try {
      final result = editingId == null
          ? await _cashBankService.createAccount(payload)
          : await _cashBankService.updateAccount(editingId, payload);
      await refreshAll();
      return result;
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> toggleAccountStatus(FinancialAccountModel account) async {
    _isMutating = true;
    notifyListeners();
    try {
      await _cashBankService.updateAccountStatus(account.id, !account.isActive);
      await refreshAll();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to update account status.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<FinancialAccountModel> setOpeningBalance(
    int accountId, {
    required double openingBalance,
    required String openingBalanceDate,
    String? notes,
  }) async {
    _isMutating = true;
    notifyListeners();
    try {
      final updated = await _cashBankService.setOpeningBalance(
        accountId,
        openingBalance: openingBalance,
        openingBalanceDate: openingBalanceDate,
        notes: notes,
      );
      await refreshAll();
      return updated;
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<FinancialTransactionModel> recordReceipt(
    Map<String, dynamic> payload,
  ) async {
    _isMutating = true;
    notifyListeners();
    try {
      final tx = await _cashBankService.recordReceipt(payload);
      await refreshAll();
      return tx;
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<FinancialTransactionModel> recordPayment(
    Map<String, dynamic> payload,
  ) async {
    _isMutating = true;
    notifyListeners();
    try {
      final tx = await _cashBankService.recordPayment(payload);
      await refreshAll();
      return tx;
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<FinancialTransactionModel> recordTransfer(
    Map<String, dynamic> payload,
  ) async {
    _isMutating = true;
    notifyListeners();
    try {
      final tx = await _cashBankService.recordTransfer(payload);
      await refreshAll();
      return tx;
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<FinancialTransactionModel> recordAdjustment(
    Map<String, dynamic> payload,
  ) async {
    _isMutating = true;
    notifyListeners();
    try {
      final tx = await _cashBankService.recordAdjustment(payload);
      await refreshAll();
      return tx;
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> reverseTransaction(int txId, {String? reason}) async {
    _isMutating = true;
    notifyListeners();
    try {
      await _cashBankService.reverseTransaction(txId, reason: reason);
      await refreshAll();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to reverse transaction.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }
}
