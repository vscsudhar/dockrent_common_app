import 'dart:async';

import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/views/vendors/models/vendor_model.dart';
import 'package:dockrent_app/ui/views/vendors/services/vendor_service.dart';
import 'package:stacked/stacked.dart';

class VendorsViewModel extends BaseViewModel {
  final VendorService _vendorService;

  VendorsViewModel({VendorService? vendorService})
      : _vendorService = vendorService ?? locator<VendorService>();

  List<VendorModel> _vendors = const [];
  bool _isLoading = false;
  bool _isMutating = false;
  String? _errorMessage;
  String _searchQuery = '';
  String? _vendorTypeFilter;
  bool? _activeFilter;
  int _currentPage = 1;
  int _lastPage = 1;
  int _total = 0;
  int _requestEpoch = 0;
  Timer? _searchDebounce;

  List<VendorModel> get vendors => _vendors;
  bool get isLoading => _isLoading;
  bool get isMutating => _isMutating;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  String? get vendorTypeFilter => _vendorTypeFilter;
  bool? get activeFilter => _activeFilter;
  int get currentPage => _currentPage;
  int get lastPage => _lastPage;
  int get total => _total;
  bool get hasActiveFilters =>
      _searchQuery.trim().isNotEmpty ||
      _vendorTypeFilter != null ||
      _activeFilter != null;

  Future<void> init() async {
    await loadVendors(page: 1);
  }

  Future<void> loadVendors({int? page, bool force = false}) async {
    if (_isLoading && !force) {
      return;
    }

    final targetPage = page ?? _currentPage;
    final epoch = ++_requestEpoch;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _vendorService.getVendors(
        search: _searchQuery,
        vendorType: _vendorTypeFilter,
        isActive: _activeFilter,
        page: targetPage,
      );

      if (epoch != _requestEpoch) {
        return;
      }

      _vendors = result.items;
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
      _errorMessage = 'Failed to load vendors.';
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
      loadVendors(page: 1, force: true);
    });
  }

  Future<void> setVendorTypeFilter(String? value) async {
    if (_vendorTypeFilter == value) {
      return;
    }
    _vendorTypeFilter = value;
    await loadVendors(page: 1, force: true);
  }

  Future<void> setActiveFilter(bool? value) async {
    if (_activeFilter == value) {
      return;
    }
    _activeFilter = value;
    await loadVendors(page: 1, force: true);
  }

  Future<void> clearFilters() async {
    _searchDebounce?.cancel();
    _searchQuery = '';
    _vendorTypeFilter = null;
    _activeFilter = null;
    await loadVendors(page: 1, force: true);
  }

  Future<void> onCompanyChanged() async {
    _searchDebounce?.cancel();
    _requestEpoch++;
    _vendors = const [];
    _searchQuery = '';
    _vendorTypeFilter = null;
    _activeFilter = null;
    _errorMessage = null;
    _currentPage = 1;
    _lastPage = 1;
    _total = 0;
    _isLoading = false;
    notifyListeners();
    await loadVendors(page: 1, force: true);
  }

  Future<VendorModel> saveVendor({
    int? id,
    required String vendorType,
    required String name,
    String? vendorCode,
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
          ? await _vendorService.createVendor(
              vendorType: vendorType,
              name: name,
              vendorCode: vendorCode,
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
          : await _vendorService.updateVendor(
              id,
              vendorType: vendorType,
              name: name,
              vendorCode: vendorCode,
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

      await loadVendors(page: id == null ? 1 : _currentPage, force: true);
      return saved;
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> toggleStatus(VendorModel vendor) async {
    _isMutating = true;
    notifyListeners();

    try {
      await _vendorService.updateVendorStatus(
        vendor.id,
        isActive: !vendor.isActive,
      );
      await loadVendors(page: _currentPage, force: true);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to update vendor status.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> deleteVendor(VendorModel vendor) async {
    _isMutating = true;
    notifyListeners();

    try {
      await _vendorService.deleteVendor(vendor.id);
      final nextPage = _vendors.length == 1 && _currentPage > 1
          ? _currentPage - 1
          : _currentPage;
      await loadVendors(page: nextPage, force: true);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to delete vendor.';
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
