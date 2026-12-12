import 'dart:async';

import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/views/masters/models/tax_rate_model.dart';
import 'package:dockrent_app/ui/views/masters/services/masters_service.dart';
import 'package:stacked/stacked.dart';

class TaxRatesViewModel extends BaseViewModel {
  final MastersService _mastersService;

  TaxRatesViewModel({MastersService? mastersService})
      : _mastersService = mastersService ?? locator<MastersService>();

  List<TaxRateModel> _taxRates = const [];
  bool _isLoading = false;
  bool _isMutating = false;
  String? _errorMessage;
  String _searchQuery = '';
  bool? _activeFilter;
  int _currentPage = 1;
  int _lastPage = 1;
  int _total = 0;
  Timer? _searchDebounce;

  List<TaxRateModel> get taxRates => _taxRates;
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
    await loadTaxRates(page: 1);
  }

  Future<void> loadTaxRates({int? page}) async {
    if (_isLoading) {
      return;
    }

    final targetPage = page ?? _currentPage;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _mastersService.getTaxRates(
        search: _searchQuery,
        isActive: _activeFilter,
        page: targetPage,
      );

      _taxRates = result.items;
      _currentPage = result.meta.currentPage;
      _lastPage = result.meta.lastPage;
      _total = result.meta.total;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Failed to load tax rates.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void onSearchChanged(String value) {
    _searchQuery = value;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      loadTaxRates(page: 1);
    });
  }

  Future<void> setActiveFilter(bool? value) async {
    if (_activeFilter == value) {
      return;
    }
    _activeFilter = value;
    await loadTaxRates(page: 1);
  }

  Future<void> onCompanyChanged() async {
    _searchDebounce?.cancel();
    _taxRates = const [];
    _errorMessage = null;
    _currentPage = 1;
    _lastPage = 1;
    _total = 0;
    notifyListeners();
    await loadTaxRates(page: 1);
  }

  Future<TaxRateModel> saveTaxRate({
    int? id,
    required String name,
    required String code,
    required double rate,
    String taxType = 'gst',
    bool isDefault = false,
    bool isActive = true,
  }) async {
    _isMutating = true;
    notifyListeners();

    try {
      final saved = id == null
          ? await _mastersService.createTaxRate(
              name: name,
              code: code,
              rate: rate,
              taxType: taxType,
              isDefault: isDefault,
              isActive: isActive,
            )
          : await _mastersService.updateTaxRate(
              id,
              name: name,
              code: code,
              rate: rate,
              taxType: taxType,
              isDefault: isDefault,
              isActive: isActive,
            );

      await loadTaxRates(page: id == null ? 1 : _currentPage);
      return saved;
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> toggleStatus(TaxRateModel taxRate) async {
    _isMutating = true;
    notifyListeners();

    try {
      await _mastersService.updateTaxRateStatus(
        taxRate.id,
        isActive: !taxRate.isActive,
      );
      await loadTaxRates(page: _currentPage);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to update tax rate status.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> deleteTaxRate(TaxRateModel taxRate) async {
    _isMutating = true;
    notifyListeners();

    try {
      await _mastersService.deleteTaxRate(taxRate.id);
      final nextPage = _taxRates.length == 1 && _currentPage > 1
          ? _currentPage - 1
          : _currentPage;
      await loadTaxRates(page: nextPage);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to delete tax rate.';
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
