import 'dart:async';

import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/views/masters/models/brand_model.dart';
import 'package:dockrent_app/ui/views/masters/models/category_model.dart';
import 'package:dockrent_app/ui/views/masters/models/tax_rate_model.dart';
import 'package:dockrent_app/ui/views/masters/models/unit_model.dart';
import 'package:dockrent_app/ui/views/masters/services/masters_service.dart';
import 'package:dockrent_app/ui/views/products/models/product_model.dart';
import 'package:dockrent_app/ui/views/products/services/product_service.dart';
import 'package:stacked/stacked.dart';

class ProductsViewModel extends BaseViewModel {
  final ProductService _productService;
  final MastersService _mastersService;

  ProductsViewModel({
    ProductService? productService,
    MastersService? mastersService,
  })  : _productService = productService ?? locator<ProductService>(),
        _mastersService = mastersService ?? locator<MastersService>();

  List<ProductModel> _products = const [];
  List<CategoryModel> _categories = const [];
  List<BrandModel> _brands = const [];
  List<UnitModel> _units = const [];
  List<TaxRateModel> _taxRates = const [];

  bool _isLoading = false;
  bool _isLoadingMasters = false;
  bool _isMutating = false;
  String? _errorMessage;
  String? _mastersErrorMessage;

  String _searchQuery = '';
  String? _productTypeFilter;
  int? _categoryIdFilter;
  int? _brandIdFilter;
  bool? _activeFilter;

  int _currentPage = 1;
  int _lastPage = 1;
  int _total = 0;
  int _requestEpoch = 0;
  int _mastersRequestEpoch = 0;
  Timer? _searchDebounce;

  List<ProductModel> get products => _products;
  List<CategoryModel> get categories => _categories;
  List<BrandModel> get brands => _brands;
  List<UnitModel> get units => _units;
  List<TaxRateModel> get taxRates => _taxRates;

  bool get isLoading => _isLoading;
  bool get isLoadingMasters => _isLoadingMasters;
  bool get isMutating => _isMutating;
  String? get errorMessage => _errorMessage;
  String? get mastersErrorMessage => _mastersErrorMessage;

  String get searchQuery => _searchQuery;
  String? get productTypeFilter => _productTypeFilter;
  int? get categoryIdFilter => _categoryIdFilter;
  int? get brandIdFilter => _brandIdFilter;
  bool? get activeFilter => _activeFilter;

  int get currentPage => _currentPage;
  int get lastPage => _lastPage;
  int get total => _total;

  bool get hasActiveFilters =>
      _searchQuery.trim().isNotEmpty ||
      _productTypeFilter != null ||
      _categoryIdFilter != null ||
      _brandIdFilter != null ||
      _activeFilter != null;

  Future<void> init() async {
    await Future.wait([
      loadMasterOptions(),
      loadProducts(page: 1),
    ]);
  }

  Future<void> loadMasterOptions() async {
    final epoch = ++_mastersRequestEpoch;
    _isLoadingMasters = true;
    _mastersErrorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _mastersService.getCategories(isActive: true, perPage: 100),
        _mastersService.getBrands(isActive: true, perPage: 100),
        _mastersService.getUnits(isActive: true, perPage: 100),
        _mastersService.getTaxRates(isActive: true, perPage: 100),
      ]);

      if (epoch != _mastersRequestEpoch) return;

      _categories = (results[0].items as List<CategoryModel>);
      _brands = (results[1].items as List<BrandModel>);
      _units = (results[2].items as List<UnitModel>);
      _taxRates = (results[3].items as List<TaxRateModel>);
    } on ApiException catch (e) {
      if (epoch != _mastersRequestEpoch) return;
      _mastersErrorMessage = e.message;
    } catch (_) {
      if (epoch != _mastersRequestEpoch) return;
      _mastersErrorMessage = 'Failed to load master options.';
    } finally {
      if (epoch == _mastersRequestEpoch) {
        _isLoadingMasters = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadProducts({int? page, bool force = false}) async {
    if (_isLoading && !force) {
      return;
    }

    final targetPage = page ?? _currentPage;
    final epoch = ++_requestEpoch;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _productService.getProducts(
        search: _searchQuery,
        productType: _productTypeFilter,
        categoryId: _categoryIdFilter,
        brandId: _brandIdFilter,
        isActive: _activeFilter,
        page: targetPage,
      );

      if (epoch != _requestEpoch) {
        return;
      }

      _products = result.items;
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
      _errorMessage = 'Failed to load products.';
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
      loadProducts(page: 1, force: true);
    });
  }

  Future<void> setProductTypeFilter(String? value) async {
    if (_productTypeFilter == value) return;
    _productTypeFilter = value;
    await loadProducts(page: 1, force: true);
  }

  Future<void> setCategoryIdFilter(int? value) async {
    if (_categoryIdFilter == value) return;
    _categoryIdFilter = value;
    await loadProducts(page: 1, force: true);
  }

  Future<void> setBrandIdFilter(int? value) async {
    if (_brandIdFilter == value) return;
    _brandIdFilter = value;
    await loadProducts(page: 1, force: true);
  }

  Future<void> setActiveFilter(bool? value) async {
    if (_activeFilter == value) return;
    _activeFilter = value;
    await loadProducts(page: 1, force: true);
  }

  Future<void> clearFilters() async {
    _searchDebounce?.cancel();
    _searchQuery = '';
    _productTypeFilter = null;
    _categoryIdFilter = null;
    _brandIdFilter = null;
    _activeFilter = null;
    await loadProducts(page: 1, force: true);
  }

  Future<void> onCompanyChanged() async {
    _searchDebounce?.cancel();
    _requestEpoch++;
    _products = const [];
    _categories = const [];
    _brands = const [];
    _units = const [];
    _taxRates = const [];
    _searchQuery = '';
    _productTypeFilter = null;
    _categoryIdFilter = null;
    _brandIdFilter = null;
    _activeFilter = null;
    _errorMessage = null;
    _mastersErrorMessage = null;
    _currentPage = 1;
    _lastPage = 1;
    _total = 0;
    _isLoading = false;
    notifyListeners();
    await Future.wait([
      loadMasterOptions(),
      loadProducts(page: 1, force: true),
    ]);
  }

  Future<ProductModel> saveProduct({
    int? id,
    required String productType,
    required String name,
    String? productCode,
    String? barcode,
    String? description,
    int? categoryId,
    int? brandId,
    required int unitId,
    int? taxRateId,
    double purchasePrice = 0.0,
    double sellingPrice = 0.0,
    double mrp = 0.0,
    bool taxInclusive = false,
    bool trackInventory = true,
    double minimumStock = 0.0,
    double openingStock = 0.0,
    String? notes,
    bool isActive = true,
  }) async {
    if (_isMutating) {
      throw StateError('Another operation is in progress.');
    }

    _isMutating = true;
    notifyListeners();

    try {
      final saved = id == null
          ? await _productService.createProduct(
              productType: productType,
              name: name,
              productCode: productCode,
              barcode: barcode,
              description: description,
              categoryId: categoryId,
              brandId: brandId,
              unitId: unitId,
              taxRateId: taxRateId,
              purchasePrice: purchasePrice,
              sellingPrice: sellingPrice,
              mrp: mrp,
              taxInclusive: taxInclusive,
              trackInventory: trackInventory,
              minimumStock: minimumStock,
              openingStock: openingStock,
              notes: notes,
              isActive: isActive,
            )
          : await _productService.updateProduct(
              id,
              productType: productType,
              name: name,
              productCode: productCode,
              barcode: barcode,
              description: description,
              categoryId: categoryId,
              brandId: brandId,
              unitId: unitId,
              taxRateId: taxRateId,
              purchasePrice: purchasePrice,
              sellingPrice: sellingPrice,
              mrp: mrp,
              taxInclusive: taxInclusive,
              trackInventory: trackInventory,
              minimumStock: minimumStock,
              openingStock: openingStock,
              notes: notes,
              isActive: isActive,
            );

      await loadProducts(page: id == null ? 1 : _currentPage, force: true);
      return saved;
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> toggleStatus(ProductModel product) async {
    if (_isMutating) {
      return 'Another operation is in progress.';
    }

    _isMutating = true;
    notifyListeners();

    try {
      await _productService.updateProductStatus(product.id, !product.isActive);
      await loadProducts(force: true);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to update product status.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> deleteProduct(ProductModel product) async {
    if (_isMutating) {
      return 'Another operation is in progress.';
    }

    _isMutating = true;
    notifyListeners();

    try {
      await _productService.deleteProduct(product.id);
      final nextPage = _products.length == 1 && _currentPage > 1
          ? _currentPage - 1
          : _currentPage;
      await loadProducts(page: nextPage, force: true);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to delete product.';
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
