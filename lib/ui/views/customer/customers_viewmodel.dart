import 'dart:async';

import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/views/customer/models/customer_model.dart';
import 'package:dockrent_app/ui/views/customer/services/customer_service.dart';
import 'package:stacked/stacked.dart';

class CustomersViewModel extends BaseViewModel {
  final CustomerService _customerService;

  CustomersViewModel({CustomerService? customerService})
      : _customerService = customerService ?? locator<CustomerService>();

  List<CustomerModel> _customers = const [];
  bool _isLoading = false;
  bool _isMutating = false;
  String? _errorMessage;
  String _searchQuery = '';
  String? _customerTypeFilter;
  bool? _activeFilter;
  int _currentPage = 1;
  int _lastPage = 1;
  int _total = 0;
  int _requestEpoch = 0;
  Timer? _searchDebounce;

  List<CustomerModel> get customers => _customers;
  bool get isLoading => _isLoading;
  bool get isMutating => _isMutating;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  String? get customerTypeFilter => _customerTypeFilter;
  bool? get activeFilter => _activeFilter;
  int get currentPage => _currentPage;
  int get lastPage => _lastPage;
  int get total => _total;
  bool get hasActiveFilters =>
      _searchQuery.trim().isNotEmpty ||
      _customerTypeFilter != null ||
      _activeFilter != null;

  Future<void> init() async {
    await loadCustomers(page: 1);
  }

  Future<void> loadCustomers({int? page, bool force = false}) async {
    if (_isLoading && !force) {
      return;
    }

    final targetPage = page ?? _currentPage;
    final epoch = ++_requestEpoch;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _customerService.getCustomers(
        search: _searchQuery,
        customerType: _customerTypeFilter,
        isActive: _activeFilter,
        page: targetPage,
      );

      if (epoch != _requestEpoch) {
        return;
      }

      _customers = result.items;
      _currentPage = result.meta.currentPage;
      _lastPage = result.meta.lastPage;
      _total = result.meta.total;
    } on ApiException catch (e) {
      if (epoch != _requestEpoch) {
        return;
      }
      _errorMessage = e.message;
    } catch (_) {
      if (epoch != _requestEpoch) {
        return;
      }
      _errorMessage = 'Failed to load customers.';
    } finally {
      if (epoch == _requestEpoch) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  void onSearchChanged(String value) {
    _searchQuery = value;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      loadCustomers(page: 1, force: true);
    });
  }

  Future<void> setCustomerTypeFilter(String? value) async {
    if (_customerTypeFilter == value) {
      return;
    }
    _customerTypeFilter = value;
    await loadCustomers(page: 1, force: true);
  }

  Future<void> setActiveFilter(bool? value) async {
    if (_activeFilter == value) {
      return;
    }
    _activeFilter = value;
    await loadCustomers(page: 1, force: true);
  }

  Future<void> clearFilters() async {
    _searchDebounce?.cancel();
    _searchQuery = '';
    _customerTypeFilter = null;
    _activeFilter = null;
    await loadCustomers(page: 1, force: true);
  }

  Future<void> onCompanyChanged() async {
    _searchDebounce?.cancel();
    _requestEpoch++;
    _customers = const [];
    _searchQuery = '';
    _customerTypeFilter = null;
    _activeFilter = null;
    _errorMessage = null;
    _currentPage = 1;
    _lastPage = 1;
    _total = 0;
    _isLoading = false;
    notifyListeners();
    await loadCustomers(page: 1, force: true);
  }

  Future<CustomerModel> saveCustomer({
    int? id,
    required String customerType,
    required String name,
    String? customerCode,
    String? phone,
    String? alternatePhone,
    String? email,
    String? gstin,
    String? billingAddress,
    String? billingCity,
    String? billingState,
    String? billingPincode,
    String? billingCountry,
    bool shippingSameAsBilling = true,
    String? shippingAddress,
    String? shippingCity,
    String? shippingState,
    String? shippingPincode,
    String? shippingCountry,
    double openingBalance = 0.0,
    String openingBalanceType = 'none',
    String? notes,
    bool isActive = true,
  }) async {
    _isMutating = true;
    notifyListeners();

    try {
      final saved = id == null
          ? await _customerService.createCustomer(
              customerType: customerType,
              name: name,
              customerCode: customerCode,
              phone: phone,
              alternatePhone: alternatePhone,
              email: email,
              gstin: gstin,
              billingAddress: billingAddress,
              billingCity: billingCity,
              billingState: billingState,
              billingPincode: billingPincode,
              billingCountry: billingCountry,
              shippingSameAsBilling: shippingSameAsBilling,
              shippingAddress: shippingAddress,
              shippingCity: shippingCity,
              shippingState: shippingState,
              shippingPincode: shippingPincode,
              shippingCountry: shippingCountry,
              openingBalance: openingBalance,
              openingBalanceType: openingBalanceType,
              notes: notes,
              isActive: isActive,
            )
          : await _customerService.updateCustomer(
              id,
              customerType: customerType,
              name: name,
              customerCode: customerCode,
              phone: phone,
              alternatePhone: alternatePhone,
              email: email,
              gstin: gstin,
              billingAddress: billingAddress,
              billingCity: billingCity,
              billingState: billingState,
              billingPincode: billingPincode,
              billingCountry: billingCountry,
              shippingSameAsBilling: shippingSameAsBilling,
              shippingAddress: shippingAddress,
              shippingCity: shippingCity,
              shippingState: shippingState,
              shippingPincode: shippingPincode,
              shippingCountry: shippingCountry,
              openingBalance: openingBalance,
              openingBalanceType: openingBalanceType,
              notes: notes,
              isActive: isActive,
            );

      await loadCustomers(page: id == null ? 1 : _currentPage, force: true);
      return saved;
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> toggleStatus(CustomerModel customer) async {
    _isMutating = true;
    notifyListeners();

    try {
      await _customerService.updateCustomerStatus(
        customer.id,
        isActive: !customer.isActive,
      );
      await loadCustomers(page: _currentPage, force: true);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to update customer status.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> deleteCustomer(CustomerModel customer) async {
    _isMutating = true;
    notifyListeners();

    try {
      await _customerService.deleteCustomer(customer.id);
      final nextPage = _customers.length == 1 && _currentPage > 1
          ? _currentPage - 1
          : _currentPage;
      await loadCustomers(page: nextPage, force: true);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to delete customer.';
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
