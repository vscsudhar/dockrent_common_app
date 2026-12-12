import 'dart:async';

import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/views/cash_bank/models/financial_account_model.dart';
import 'package:dockrent_app/ui/views/cash_bank/services/cash_bank_service.dart';
import 'package:dockrent_app/ui/views/masters/models/payment_method_model.dart';
import 'package:dockrent_app/ui/views/masters/services/masters_service.dart';
import 'package:stacked/stacked.dart';

class PaymentMethodsViewModel extends BaseViewModel {
  final MastersService _mastersService;
  final CashBankService? _cashBankService;

  PaymentMethodsViewModel({
    MastersService? mastersService,
    CashBankService? cashBankService,
  })  : _mastersService = mastersService ?? locator<MastersService>(),
        _cashBankService = cashBankService ??
            (locator.isRegistered<CashBankService>()
                ? locator<CashBankService>()
                : null);

  List<PaymentMethodModel> _paymentMethods = const [];
  List<FinancialAccountModel> _financialAccounts = const [];
  bool _isLoading = false;
  bool _isMutating = false;
  String? _errorMessage;
  String _searchQuery = '';
  bool? _activeFilter;
  int _currentPage = 1;
  int _lastPage = 1;
  int _total = 0;
  Timer? _searchDebounce;

  List<PaymentMethodModel> get paymentMethods => _paymentMethods;
  List<FinancialAccountModel> get financialAccounts => _financialAccounts;
  bool get isLoading => _isLoading;
  bool get isMutating => _isMutating;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  bool? get activeFilter => _activeFilter;
  int get currentPage => _currentPage;
  int get lastPage => _lastPage;
  int get total => _total;
  bool get hasActiveFilters =>
      _searchQuery.trim().isNotEmpty || _activeFilter != null;

  Future<void> init() async {
    await Future.wait([
      loadPaymentMethods(page: 1),
      loadFinancialAccounts(),
    ]);
  }

  Future<void> loadFinancialAccounts() async {
    final cb = _cashBankService;
    if (cb == null) return;
    try {
      final res = await cb.getAccounts(
        isActive: true,
        page: 1,
        perPage: 100,
      );
      _financialAccounts = res.items;
      notifyListeners();
    } catch (_) {
      // Optional integration: ignore if Cash & Bank module is disabled/unavailable.
    }
  }

  Future<void> loadPaymentMethods({int? page}) async {
    if (_isLoading) {
      return;
    }

    final targetPage = page ?? _currentPage;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _mastersService.getPaymentMethods(
        search: _searchQuery,
        isActive: _activeFilter,
        page: targetPage,
      );

      _paymentMethods = result.items;
      _currentPage = result.meta.currentPage;
      _lastPage = result.meta.lastPage;
      _total = result.meta.total;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Failed to load payment methods.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void onSearchChanged(String value) {
    _searchQuery = value;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      loadPaymentMethods(page: 1);
    });
  }

  Future<void> setActiveFilter(bool? value) async {
    if (_activeFilter == value) {
      return;
    }
    _activeFilter = value;
    await loadPaymentMethods(page: 1);
  }

  Future<void> onCompanyChanged() async {
    _searchDebounce?.cancel();
    _paymentMethods = const [];
    _financialAccounts = const [];
    _errorMessage = null;
    _currentPage = 1;
    _lastPage = 1;
    _total = 0;
    notifyListeners();
    await Future.wait([
      loadPaymentMethods(page: 1),
      loadFinancialAccounts(),
    ]);
  }

  Future<PaymentMethodModel> savePaymentMethod({
    int? id,
    required String name,
    required String code,
    required String type,
    int? financialAccountId,
    bool requiresReference = false,
    bool isDefault = false,
    int sortOrder = 0,
    bool isActive = true,
  }) async {
    _isMutating = true;
    notifyListeners();

    try {
      final saved = id == null
          ? await _mastersService.createPaymentMethod(
              name: name,
              code: code,
              type: type,
              financialAccountId: financialAccountId,
              requiresReference: requiresReference,
              isDefault: isDefault,
              sortOrder: sortOrder,
              isActive: isActive,
            )
          : await _mastersService.updatePaymentMethod(
              id,
              name: name,
              code: code,
              type: type,
              financialAccountId: financialAccountId,
              requiresReference: requiresReference,
              isDefault: isDefault,
              sortOrder: sortOrder,
              isActive: isActive,
            );

      await loadPaymentMethods(page: id == null ? 1 : _currentPage);
      return saved;
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> toggleStatus(PaymentMethodModel method) async {
    _isMutating = true;
    notifyListeners();

    try {
      await _mastersService.updatePaymentMethodStatus(
        method.id,
        isActive: !method.isActive,
      );
      await loadPaymentMethods(page: _currentPage);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to update payment method status.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> deletePaymentMethod(PaymentMethodModel method) async {
    _isMutating = true;
    notifyListeners();

    try {
      await _mastersService.deletePaymentMethod(method.id);
      final nextPage = _paymentMethods.length == 1 && _currentPage > 1
          ? _currentPage - 1
          : _currentPage;
      await loadPaymentMethods(page: nextPage);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to delete payment method.';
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
