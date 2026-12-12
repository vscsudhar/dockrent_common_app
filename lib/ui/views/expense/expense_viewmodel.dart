import 'dart:async';

import 'package:dio/dio.dart';
import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/views/cash_bank/models/financial_account_model.dart';
import 'package:dockrent_app/ui/views/cash_bank/services/cash_bank_service.dart';
import 'package:dockrent_app/ui/views/expense/models/expense_category_model.dart';
import 'package:dockrent_app/ui/views/expense/models/expense_model.dart';
import 'package:dockrent_app/ui/views/expense/services/expense_service.dart';
import 'package:dockrent_app/ui/views/masters/models/payment_method_model.dart';
import 'package:dockrent_app/ui/views/masters/services/masters_service.dart';
import 'package:dockrent_app/ui/views/vendors/models/vendor_model.dart';
import 'package:dockrent_app/ui/views/vendors/services/vendor_service.dart';
import 'package:stacked/stacked.dart';

class ExpenseViewModel extends BaseViewModel {
  final ExpenseService _expenseService;
  final MastersService _mastersService;
  final VendorService _vendorService;
  final CashBankService? _cashBankService;

  ExpenseViewModel({
    ExpenseService? expenseService,
    MastersService? mastersService,
    VendorService? vendorService,
    CashBankService? cashBankService,
  })  : _expenseService = expenseService ?? locator<ExpenseService>(),
        _mastersService = mastersService ?? locator<MastersService>(),
        _vendorService = vendorService ?? locator<VendorService>(),
        _cashBankService = cashBankService ??
            (locator.isRegistered<CashBankService>()
                ? locator<CashBankService>()
                : null);

  int _requestEpoch = 0;
  int _referenceOptionsEpoch = 0;
  int _categoriesRequestEpoch = 0;
  int _activeTabIndex = 0;
  bool _isMutating = false;

  // Summary
  ExpenseSummaryModel _summary = const ExpenseSummaryModel();
  bool _isLoadingSummary = false;
  String? _summaryError;

  // Expenses list
  List<ExpenseModel> _expenses = const [];
  bool _isLoadingExpenses = false;
  String? _expensesError;
  String _searchQuery = '';
  int? _categoryIdFilter;
  int? _paymentMethodIdFilter;
  int? _vendorIdFilter;
  String? _dateFromFilter;
  String? _dateToFilter;
  int _currentPage = 1;
  int _lastPage = 1;
  int _total = 0;
  Timer? _searchDebounce;

  // Categories
  List<ExpenseCategoryModel> _categories = const [];
  List<ExpenseCategoryModel> _activeCategories = const [];
  bool _isLoadingCategories = false;
  String? _categoriesError;
  String _categorySearchQuery = '';
  int _categoriesPage = 1;
  int _categoriesLastPage = 1;
  int _categoriesTotal = 0;
  Timer? _categorySearchDebounce;

  // Form options
  List<PaymentMethodModel> _paymentMethods = const [];
  List<FinancialAccountModel> _financialAccounts = const [];
  List<VendorModel> _vendors = const [];

  int get activeTabIndex => _activeTabIndex;
  bool get isMutating => _isMutating;

  ExpenseSummaryModel get summary => _summary;
  bool get isLoadingSummary => _isLoadingSummary;
  String? get summaryError => _summaryError;

  List<ExpenseModel> get expenses => _expenses;
  bool get isLoadingExpenses => _isLoadingExpenses;
  String? get expensesError => _expensesError;
  String get searchQuery => _searchQuery;
  int? get categoryIdFilter => _categoryIdFilter;
  int? get paymentMethodIdFilter => _paymentMethodIdFilter;
  int? get vendorIdFilter => _vendorIdFilter;
  String? get dateFromFilter => _dateFromFilter;
  String? get dateToFilter => _dateToFilter;
  int get currentPage => _currentPage;
  int get lastPage => _lastPage;
  int get total => _total;
  bool get hasActiveFilters =>
      _searchQuery.trim().isNotEmpty ||
      _categoryIdFilter != null ||
      _paymentMethodIdFilter != null ||
      _vendorIdFilter != null ||
      (_dateFromFilter != null && _dateFromFilter!.isNotEmpty) ||
      (_dateToFilter != null && _dateToFilter!.isNotEmpty);

  List<ExpenseCategoryModel> get categories => _categories;
  List<ExpenseCategoryModel> get activeCategories => _activeCategories;
  bool get isLoadingCategories => _isLoadingCategories;
  String? get categoriesError => _categoriesError;
  String get categorySearchQuery => _categorySearchQuery;
  int get categoriesPage => _categoriesPage;
  int get categoriesLastPage => _categoriesLastPage;
  int get categoriesTotal => _categoriesTotal;

  List<PaymentMethodModel> get paymentMethods => _paymentMethods;
  List<FinancialAccountModel> get financialAccounts => _financialAccounts;
  List<VendorModel> get vendors => _vendors;

  Future<void> init() async {
    await Future.wait([
      loadSummary(),
      loadReferenceOptions(),
      loadExpenses(page: 1),
      loadCategories(page: 1),
    ]);
  }

  void setActiveTab(int index) {
    if (_activeTabIndex == index) return;
    _activeTabIndex = index;
    notifyListeners();
  }

  Future<void> loadReferenceOptions() async {
    final epoch = ++_referenceOptionsEpoch;
    try {
      final results = await Future.wait([
        _expenseService.getCategories(isActive: true, perPage: 100),
        _mastersService.getPaymentMethods(isActive: true, perPage: 100),
        _vendorService.getVendors(isActive: true, perPage: 100),
      ]);
      if (epoch != _referenceOptionsEpoch) return;
      _activeCategories = results[0].items as List<ExpenseCategoryModel>;
      _paymentMethods = results[1].items as List<PaymentMethodModel>;
      _vendors = results[2].items as List<VendorModel>;

      final cb = _cashBankService;
      if (cb != null) {
        try {
          final accRes = await cb.getAccounts(
            isActive: true,
            perPage: 100,
          );
          if (epoch == _requestEpoch) {
            _financialAccounts = accRes.items;
          }
        } catch (_) {
          // Optional Cash & Bank integration.
        }
      }
      notifyListeners();
    } catch (_) {
      // Optional dropdown options fail gracefully.
    }
  }

  Future<void> loadSummary() async {
    final epoch = _requestEpoch;
    _isLoadingSummary = true;
    _summaryError = null;
    notifyListeners();

    try {
      final result = await _expenseService.getSummary(
        dateFrom: _dateFromFilter,
        dateTo: _dateToFilter,
      );
      if (epoch != _requestEpoch) return;
      _summary = result;
    } on ApiException catch (e) {
      if (epoch != _requestEpoch) return;
      _summaryError = e.message;
    } catch (_) {
      if (epoch != _requestEpoch) return;
      _summaryError = 'Failed to load expense summary.';
    } finally {
      if (epoch == _requestEpoch) {
        _isLoadingSummary = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadExpenses({int? page, bool force = false}) async {
    if (_isLoadingExpenses && !force) return;

    final targetPage = page ?? _currentPage;
    final epoch = _requestEpoch;

    _isLoadingExpenses = true;
    _expensesError = null;
    notifyListeners();

    try {
      final result = await _expenseService.getExpenses(
        search: _searchQuery,
        expenseCategoryId: _categoryIdFilter,
        paymentMethodId: _paymentMethodIdFilter,
        vendorId: _vendorIdFilter,
        dateFrom: _dateFromFilter,
        dateTo: _dateToFilter,
        page: targetPage,
      );
      if (epoch != _requestEpoch) return;

      _expenses = result.items;
      _currentPage = result.meta.currentPage;
      _lastPage = result.meta.lastPage;
      _total = result.meta.total;
    } on ApiException catch (e) {
      if (epoch != _requestEpoch) return;
      _expensesError = e.message;
    } catch (_) {
      if (epoch != _requestEpoch) return;
      _expensesError = 'Failed to load expenses.';
    } finally {
      if (epoch == _requestEpoch) {
        _isLoadingExpenses = false;
        notifyListeners();
      }
    }
  }

  void onSearchChanged(String value) {
    _searchQuery = value;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      loadExpenses(page: 1, force: true);
    });
  }

  Future<void> setCategoryIdFilter(int? value) async {
    if (_categoryIdFilter == value) return;
    _categoryIdFilter = value;
    await loadExpenses(page: 1, force: true);
  }

  Future<void> setPaymentMethodIdFilter(int? value) async {
    if (_paymentMethodIdFilter == value) return;
    _paymentMethodIdFilter = value;
    await loadExpenses(page: 1, force: true);
  }

  Future<void> setVendorIdFilter(int? value) async {
    if (_vendorIdFilter == value) return;
    _vendorIdFilter = value;
    await loadExpenses(page: 1, force: true);
  }

  Future<void> setDateRangeFilter({String? from, String? to}) async {
    _dateFromFilter =
        (from != null && from.trim().isNotEmpty) ? from.trim() : null;
    _dateToFilter = (to != null && to.trim().isNotEmpty) ? to.trim() : null;
    await Future.wait([
      loadSummary(),
      loadExpenses(page: 1, force: true),
    ]);
  }

  Future<void> clearFilters() async {
    _searchDebounce?.cancel();
    _searchQuery = '';
    _categoryIdFilter = null;
    _paymentMethodIdFilter = null;
    _vendorIdFilter = null;
    _dateFromFilter = null;
    _dateToFilter = null;
    await Future.wait([
      loadSummary(),
      loadExpenses(page: 1, force: true),
    ]);
  }

  Future<ExpenseModel> fetchExpenseDetail(int id) =>
      _expenseService.getExpense(id);

  Future<List<int>> downloadAttachment(int expenseId) =>
      _expenseService.downloadAttachment(expenseId);

  Future<ExpenseModel> saveExpense({
    int? id,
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
    if (_isMutating) {
      throw StateError('Another operation is in progress.');
    }

    _isMutating = true;
    notifyListeners();

    try {
      final saved = id == null
          ? await _expenseService.createExpense(
              expenseCategoryId: expenseCategoryId,
              expenseDate: expenseDate,
              amount: amount,
              taxAmount: taxAmount,
              paymentMethodId: paymentMethodId,
              financialAccountId: financialAccountId,
              vendorId: vendorId,
              referenceNumber: referenceNumber,
              notes: notes,
              attachment: attachment,
              onSendProgress: onSendProgress,
            )
          : await _expenseService.updateExpense(
              id,
              expenseCategoryId: expenseCategoryId,
              expenseDate: expenseDate,
              amount: amount,
              taxAmount: taxAmount,
              paymentMethodId: paymentMethodId,
              financialAccountId: financialAccountId,
              vendorId: vendorId,
              referenceNumber: referenceNumber,
              notes: notes,
              attachment: attachment,
              removeAttachment: removeAttachment,
              onSendProgress: onSendProgress,
            );

      await Future.wait([
        loadSummary(),
        loadExpenses(page: id == null ? 1 : _currentPage, force: true),
      ]);
      return saved;
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> deleteExpense(ExpenseModel expense) async {
    if (_isMutating) return 'Another operation is in progress.';
    _isMutating = true;
    notifyListeners();

    try {
      await _expenseService.deleteExpense(expense.id);
      final nextPage = _expenses.length == 1 && _currentPage > 1
          ? _currentPage - 1
          : _currentPage;
      await Future.wait([
        loadSummary(),
        loadExpenses(page: nextPage, force: true),
      ]);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to delete expense.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  // Categories
  Future<void> loadCategories({int? page, bool force = false}) async {
    if (_isLoadingCategories && !force) return;

    final targetPage = page ?? _categoriesPage;
    final epoch = ++_categoriesRequestEpoch;

    _isLoadingCategories = true;
    _categoriesError = null;
    notifyListeners();

    try {
      final result = await _expenseService.getCategories(
        search: _categorySearchQuery,
        page: targetPage,
      );
      if (epoch != _categoriesRequestEpoch) return;

      _categories = result.items;
      _categoriesPage = result.meta.currentPage;
      _categoriesLastPage = result.meta.lastPage;
      _categoriesTotal = result.meta.total;
    } on ApiException catch (e) {
      if (epoch != _categoriesRequestEpoch) return;
      _categoriesError = e.message;
    } catch (_) {
      if (epoch != _categoriesRequestEpoch) return;
      _categoriesError = 'Failed to load expense categories.';
    } finally {
      if (epoch == _categoriesRequestEpoch) {
        _isLoadingCategories = false;
        notifyListeners();
      }
    }
  }

  void onCategorySearchChanged(String value) {
    _categorySearchQuery = value;
    _categorySearchDebounce?.cancel();
    _categorySearchDebounce = Timer(const Duration(milliseconds: 350), () {
      loadCategories(page: 1, force: true);
    });
  }

  Future<ExpenseCategoryModel> saveCategory({
    int? id,
    required String name,
    String? description,
    bool isActive = true,
  }) async {
    if (_isMutating) {
      throw StateError('Another operation is in progress.');
    }

    _isMutating = true;
    notifyListeners();

    try {
      final saved = id == null
          ? await _expenseService.createCategory(
              name: name,
              description: description,
              isActive: isActive,
            )
          : await _expenseService.updateCategory(
              id,
              name: name,
              description: description,
              isActive: isActive,
            );

      await Future.wait([
        loadCategories(page: id == null ? 1 : _categoriesPage, force: true),
        loadReferenceOptions(),
      ]);
      return saved;
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> toggleCategoryStatus(ExpenseCategoryModel category) async {
    if (_isMutating) return 'Another operation is in progress.';
    _isMutating = true;
    notifyListeners();

    try {
      await _expenseService.updateCategoryStatus(
        category.id,
        !category.isActive,
      );
      await Future.wait([
        loadCategories(force: true),
        loadReferenceOptions(),
      ]);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to update category status.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> deleteCategory(ExpenseCategoryModel category) async {
    if (_isMutating) return 'Another operation is in progress.';
    _isMutating = true;
    notifyListeners();

    try {
      await _expenseService.deleteCategory(category.id);
      final nextPage = _categories.length == 1 && _categoriesPage > 1
          ? _categoriesPage - 1
          : _categoriesPage;
      await Future.wait([
        loadCategories(page: nextPage, force: true),
        loadReferenceOptions(),
      ]);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to delete expense category.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<void> onCompanyChanged() async {
    _searchDebounce?.cancel();
    _categorySearchDebounce?.cancel();
    _requestEpoch++;

    _summary = const ExpenseSummaryModel();
    _expenses = const [];
    _categories = const [];
    _activeCategories = const [];
    _paymentMethods = const [];
    _vendors = const [];
    _searchQuery = '';
    _categoryIdFilter = null;
    _paymentMethodIdFilter = null;
    _vendorIdFilter = null;
    _dateFromFilter = null;
    _dateToFilter = null;
    _categorySearchQuery = '';
    _summaryError = null;
    _expensesError = null;
    _categoriesError = null;
    _currentPage = 1;
    _lastPage = 1;
    _total = 0;
    _categoriesPage = 1;
    _categoriesLastPage = 1;
    _categoriesTotal = 0;
    _isLoadingSummary = false;
    _isLoadingExpenses = false;
    _isLoadingCategories = false;
    notifyListeners();

    await init();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _categorySearchDebounce?.cancel();
    super.dispose();
  }
}
