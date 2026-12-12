import 'dart:async';

import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/views/masters/models/brand_model.dart';
import 'package:dockrent_app/ui/views/masters/services/masters_service.dart';
import 'package:stacked/stacked.dart';

class BrandsViewModel extends BaseViewModel {
  final MastersService _mastersService;

  BrandsViewModel({MastersService? mastersService})
      : _mastersService = mastersService ?? locator<MastersService>();

  List<BrandModel> _brands = const [];
  bool _isLoading = false;
  bool _isMutating = false;
  String? _errorMessage;
  String _searchQuery = '';
  bool? _activeFilter;
  int _currentPage = 1;
  int _lastPage = 1;
  int _total = 0;
  Timer? _searchDebounce;

  List<BrandModel> get brands => _brands;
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
    await loadBrands(page: 1);
  }

  Future<void> loadBrands({int? page}) async {
    if (_isLoading) {
      return;
    }

    final targetPage = page ?? _currentPage;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _mastersService.getBrands(
        search: _searchQuery,
        isActive: _activeFilter,
        page: targetPage,
      );

      _brands = result.items;
      _currentPage = result.meta.currentPage;
      _lastPage = result.meta.lastPage;
      _total = result.meta.total;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Failed to load brands.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void onSearchChanged(String value) {
    _searchQuery = value;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      loadBrands(page: 1);
    });
  }

  Future<void> setActiveFilter(bool? value) async {
    if (_activeFilter == value) {
      return;
    }
    _activeFilter = value;
    await loadBrands(page: 1);
  }

  Future<void> onCompanyChanged() async {
    _searchDebounce?.cancel();
    _brands = const [];
    _errorMessage = null;
    _currentPage = 1;
    _lastPage = 1;
    _total = 0;
    notifyListeners();
    await loadBrands(page: 1);
  }

  Future<BrandModel> saveBrand({
    int? id,
    required String name,
    required String slug,
    String? description,
    bool isActive = true,
  }) async {
    _isMutating = true;
    notifyListeners();

    try {
      final saved = id == null
          ? await _mastersService.createBrand(
              name: name,
              slug: slug,
              description: description,
              isActive: isActive,
            )
          : await _mastersService.updateBrand(
              id,
              name: name,
              slug: slug,
              description: description,
              isActive: isActive,
            );

      await loadBrands(page: id == null ? 1 : _currentPage);
      return saved;
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> toggleStatus(BrandModel brand) async {
    _isMutating = true;
    notifyListeners();

    try {
      await _mastersService.updateBrandStatus(
        brand.id,
        isActive: !brand.isActive,
      );
      await loadBrands(page: _currentPage);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to update brand status.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> deleteBrand(BrandModel brand) async {
    _isMutating = true;
    notifyListeners();

    try {
      await _mastersService.deleteBrand(brand.id);
      final nextPage = _brands.length == 1 && _currentPage > 1
          ? _currentPage - 1
          : _currentPage;
      await loadBrands(page: nextPage);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to delete brand.';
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
