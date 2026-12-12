import 'dart:async';

import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/views/inventory/models/inventory_adjustment_model.dart';
import 'package:dockrent_app/ui/views/inventory/models/inventory_stock_model.dart';
import 'package:dockrent_app/ui/views/inventory/models/inventory_summary_model.dart';
import 'package:dockrent_app/ui/views/inventory/models/stock_movement_model.dart';
import 'package:dockrent_app/ui/views/inventory/services/inventory_service.dart';
import 'package:dockrent_app/ui/views/masters/models/brand_model.dart';
import 'package:dockrent_app/ui/views/masters/models/category_model.dart';
import 'package:dockrent_app/ui/views/masters/services/masters_service.dart';
import 'package:stacked/stacked.dart';

class InventoryViewModel extends BaseViewModel {
  final InventoryService _inventoryService;
  final MastersService _mastersService;

  InventoryViewModel({
    InventoryService? inventoryService,
    MastersService? mastersService,
  })  : _inventoryService = inventoryService ?? locator<InventoryService>(),
        _mastersService = mastersService ?? locator<MastersService>();

  int _requestEpoch = 0;
  int _activeTabIndex = 0;
  bool _isMutating = false;

  // Summary
  InventorySummaryModel _summary = const InventorySummaryModel();
  bool _isLoadingSummary = false;
  String? _summaryError;

  // Masters for filters
  List<CategoryModel> _categories = const [];
  List<BrandModel> _brands = const [];

  // Stock tab
  List<InventoryStockModel> _stockItems = const [];
  bool _isLoadingStock = false;
  String? _stockError;
  String _stockSearchQuery = '';
  int? _categoryIdFilter;
  int? _brandIdFilter;
  bool _lowStockOnly = false;
  bool _outOfStockOnly = false;
  int _stockPage = 1;
  int _stockLastPage = 1;
  int _stockTotal = 0;
  Timer? _stockSearchDebounce;

  // Movements tab
  List<StockMovementModel> _movements = const [];
  bool _isLoadingMovements = false;
  String? _movementsError;
  String? _movementTypeFilter;
  String _movementSearchQuery = '';
  int _movementsPage = 1;
  int _movementsLastPage = 1;
  int _movementsTotal = 0;
  Timer? _movementSearchDebounce;

  // Adjustments tab
  List<InventoryAdjustmentModel> _adjustments = const [];
  bool _isLoadingAdjustments = false;
  String? _adjustmentsError;
  String? _adjustmentTypeFilter;
  String? _adjustmentStatusFilter;
  String _adjustmentSearchQuery = '';
  int _adjustmentsPage = 1;
  int _adjustmentsLastPage = 1;
  int _adjustmentsTotal = 0;
  Timer? _adjustmentSearchDebounce;

  int get activeTabIndex => _activeTabIndex;
  bool get isMutating => _isMutating;

  InventorySummaryModel get summary => _summary;
  bool get isLoadingSummary => _isLoadingSummary;
  String? get summaryError => _summaryError;

  List<CategoryModel> get categories => _categories;
  List<BrandModel> get brands => _brands;

  List<InventoryStockModel> get stockItems => _stockItems;
  bool get isLoadingStock => _isLoadingStock;
  String? get stockError => _stockError;
  String get stockSearchQuery => _stockSearchQuery;
  int? get categoryIdFilter => _categoryIdFilter;
  int? get brandIdFilter => _brandIdFilter;
  bool get lowStockOnly => _lowStockOnly;
  bool get outOfStockOnly => _outOfStockOnly;
  int get stockPage => _stockPage;
  int get stockLastPage => _stockLastPage;
  int get stockTotal => _stockTotal;
  bool get hasStockFilters =>
      _stockSearchQuery.trim().isNotEmpty ||
      _categoryIdFilter != null ||
      _brandIdFilter != null ||
      _lowStockOnly ||
      _outOfStockOnly;

  List<StockMovementModel> get movements => _movements;
  bool get isLoadingMovements => _isLoadingMovements;
  String? get movementsError => _movementsError;
  String? get movementTypeFilter => _movementTypeFilter;
  String get movementSearchQuery => _movementSearchQuery;
  int get movementsPage => _movementsPage;
  int get movementsLastPage => _movementsLastPage;
  int get movementsTotal => _movementsTotal;
  bool get hasMovementFilters =>
      _movementSearchQuery.trim().isNotEmpty || _movementTypeFilter != null;

  List<InventoryAdjustmentModel> get adjustments => _adjustments;
  bool get isLoadingAdjustments => _isLoadingAdjustments;
  String? get adjustmentsError => _adjustmentsError;
  String? get adjustmentTypeFilter => _adjustmentTypeFilter;
  String? get adjustmentStatusFilter => _adjustmentStatusFilter;
  String get adjustmentSearchQuery => _adjustmentSearchQuery;
  int get adjustmentsPage => _adjustmentsPage;
  int get adjustmentsLastPage => _adjustmentsLastPage;
  int get adjustmentsTotal => _adjustmentsTotal;
  bool get hasAdjustmentFilters =>
      _adjustmentSearchQuery.trim().isNotEmpty ||
      _adjustmentTypeFilter != null ||
      _adjustmentStatusFilter != null;

  Future<void> init() async {
    await Future.wait([
      loadSummary(),
      loadMasterFilters(),
      loadStock(page: 1),
      loadMovements(page: 1),
      loadAdjustments(page: 1),
    ]);
  }

  void setActiveTab(int index) {
    if (_activeTabIndex == index) return;
    _activeTabIndex = index;
    notifyListeners();
  }

  Future<void> loadMasterFilters() async {
    final epoch = _requestEpoch;
    try {
      final results = await Future.wait([
        _mastersService.getCategories(isActive: true, perPage: 100),
        _mastersService.getBrands(isActive: true, perPage: 100),
      ]);
      if (epoch != _requestEpoch) return;
      _categories = results[0].items as List<CategoryModel>;
      _brands = results[1].items as List<BrandModel>;
      notifyListeners();
    } catch (_) {
      // Master filter options are optional; stock listing remains functional.
    }
  }

  Future<void> loadSummary() async {
    final epoch = _requestEpoch;
    _isLoadingSummary = true;
    _summaryError = null;
    notifyListeners();

    try {
      final result = await _inventoryService.getSummary();
      if (epoch != _requestEpoch) return;
      _summary = result;
    } on ApiException catch (e) {
      if (epoch != _requestEpoch) return;
      _summaryError = e.message;
    } catch (_) {
      if (epoch != _requestEpoch) return;
      _summaryError = 'Failed to load inventory summary.';
    } finally {
      if (epoch == _requestEpoch) {
        _isLoadingSummary = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadStock({int? page, bool force = false}) async {
    if (_isLoadingStock && !force) return;

    final targetPage = page ?? _stockPage;
    final epoch = _requestEpoch;
    _isLoadingStock = true;
    _stockError = null;
    notifyListeners();

    try {
      final result = await _inventoryService.getStock(
        search: _stockSearchQuery,
        categoryId: _categoryIdFilter,
        brandId: _brandIdFilter,
        lowStock: _lowStockOnly,
        outOfStock: _outOfStockOnly,
        page: targetPage,
      );
      if (epoch != _requestEpoch) return;

      _stockItems = result.items;
      _stockPage = result.meta.currentPage;
      _stockLastPage = result.meta.lastPage;
      _stockTotal = result.meta.total;
    } on ApiException catch (e) {
      if (epoch != _requestEpoch) return;
      _stockError = e.message;
    } catch (_) {
      if (epoch != _requestEpoch) return;
      _stockError = 'Failed to load inventory stock.';
    } finally {
      if (epoch == _requestEpoch) {
        _isLoadingStock = false;
        notifyListeners();
      }
    }
  }

  void onStockSearchChanged(String value) {
    _stockSearchQuery = value;
    _stockSearchDebounce?.cancel();
    _stockSearchDebounce = Timer(const Duration(milliseconds: 350), () {
      loadStock(page: 1, force: true);
    });
  }

  Future<void> setCategoryIdFilter(int? value) async {
    if (_categoryIdFilter == value) return;
    _categoryIdFilter = value;
    await loadStock(page: 1, force: true);
  }

  Future<void> setBrandIdFilter(int? value) async {
    if (_brandIdFilter == value) return;
    _brandIdFilter = value;
    await loadStock(page: 1, force: true);
  }

  Future<void> setLowStockOnly(bool value) async {
    if (_lowStockOnly == value) return;
    _lowStockOnly = value;
    if (value) _outOfStockOnly = false;
    await loadStock(page: 1, force: true);
  }

  Future<void> setOutOfStockOnly(bool value) async {
    if (_outOfStockOnly == value) return;
    _outOfStockOnly = value;
    if (value) _lowStockOnly = false;
    await loadStock(page: 1, force: true);
  }

  Future<void> clearStockFilters() async {
    _stockSearchDebounce?.cancel();
    _stockSearchQuery = '';
    _categoryIdFilter = null;
    _brandIdFilter = null;
    _lowStockOnly = false;
    _outOfStockOnly = false;
    await loadStock(page: 1, force: true);
  }

  Future<void> loadMovements({int? page, bool force = false}) async {
    if (_isLoadingMovements && !force) return;

    final targetPage = page ?? _movementsPage;
    final epoch = _requestEpoch;
    _isLoadingMovements = true;
    _movementsError = null;
    notifyListeners();

    try {
      final result = await _inventoryService.getMovements(
        movementType: _movementTypeFilter,
        search: _movementSearchQuery,
        page: targetPage,
      );
      if (epoch != _requestEpoch) return;

      _movements = result.items;
      _movementsPage = result.meta.currentPage;
      _movementsLastPage = result.meta.lastPage;
      _movementsTotal = result.meta.total;
    } on ApiException catch (e) {
      if (epoch != _requestEpoch) return;
      _movementsError = e.message;
    } catch (_) {
      if (epoch != _requestEpoch) return;
      _movementsError = 'Failed to load stock movements.';
    } finally {
      if (epoch == _requestEpoch) {
        _isLoadingMovements = false;
        notifyListeners();
      }
    }
  }

  void onMovementSearchChanged(String value) {
    _movementSearchQuery = value;
    _movementSearchDebounce?.cancel();
    _movementSearchDebounce = Timer(const Duration(milliseconds: 350), () {
      loadMovements(page: 1, force: true);
    });
  }

  Future<void> setMovementTypeFilter(String? value) async {
    if (_movementTypeFilter == value) return;
    _movementTypeFilter = value;
    await loadMovements(page: 1, force: true);
  }

  Future<void> clearMovementFilters() async {
    _movementSearchDebounce?.cancel();
    _movementSearchQuery = '';
    _movementTypeFilter = null;
    await loadMovements(page: 1, force: true);
  }

  Future<void> loadAdjustments({int? page, bool force = false}) async {
    if (_isLoadingAdjustments && !force) return;

    final targetPage = page ?? _adjustmentsPage;
    final epoch = _requestEpoch;
    _isLoadingAdjustments = true;
    _adjustmentsError = null;
    notifyListeners();

    try {
      final result = await _inventoryService.getAdjustments(
        adjustmentType: _adjustmentTypeFilter,
        status: _adjustmentStatusFilter,
        search: _adjustmentSearchQuery,
        page: targetPage,
      );
      if (epoch != _requestEpoch) return;

      _adjustments = result.items;
      _adjustmentsPage = result.meta.currentPage;
      _adjustmentsLastPage = result.meta.lastPage;
      _adjustmentsTotal = result.meta.total;
    } on ApiException catch (e) {
      if (epoch != _requestEpoch) return;
      _adjustmentsError = e.message;
    } catch (_) {
      if (epoch != _requestEpoch) return;
      _adjustmentsError = 'Failed to load inventory adjustments.';
    } finally {
      if (epoch == _requestEpoch) {
        _isLoadingAdjustments = false;
        notifyListeners();
      }
    }
  }

  void onAdjustmentSearchChanged(String value) {
    _adjustmentSearchQuery = value;
    _adjustmentSearchDebounce?.cancel();
    _adjustmentSearchDebounce = Timer(const Duration(milliseconds: 350), () {
      loadAdjustments(page: 1, force: true);
    });
  }

  Future<void> setAdjustmentTypeFilter(String? value) async {
    if (_adjustmentTypeFilter == value) return;
    _adjustmentTypeFilter = value;
    await loadAdjustments(page: 1, force: true);
  }

  Future<void> setAdjustmentStatusFilter(String? value) async {
    if (_adjustmentStatusFilter == value) return;
    _adjustmentStatusFilter = value;
    await loadAdjustments(page: 1, force: true);
  }

  Future<void> clearAdjustmentFilters() async {
    _adjustmentSearchDebounce?.cancel();
    _adjustmentSearchQuery = '';
    _adjustmentTypeFilter = null;
    _adjustmentStatusFilter = null;
    await loadAdjustments(page: 1, force: true);
  }

  Future<InventoryProductDetailModel> fetchProductDetail(int productId) {
    return _inventoryService.getProductStock(productId);
  }

  Future<List<InventoryStockModel>> fetchTrackedProductsForAdjustment() async {
    final result = await _inventoryService.getStock(perPage: 100);
    return result.items;
  }

  Future<InventoryAdjustmentModel> fetchAdjustmentDetail(int id) {
    return _inventoryService.getAdjustment(id);
  }

  Future<InventoryAdjustmentModel> createAdjustment({
    required String adjustmentDate,
    required String adjustmentType,
    required String reason,
    String? notes,
    required List<InventoryAdjustmentItemInput> items,
  }) async {
    if (_isMutating) {
      throw StateError('Another operation is in progress.');
    }

    _isMutating = true;
    notifyListeners();

    try {
      final created = await _inventoryService.createAdjustment(
        adjustmentDate: adjustmentDate,
        adjustmentType: adjustmentType,
        reason: reason,
        notes: notes,
        items: items,
      );

      await Future.wait([
        loadSummary(),
        loadStock(force: true),
        loadMovements(page: 1, force: true),
        loadAdjustments(page: 1, force: true),
      ]);

      return created;
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> cancelAdjustment(InventoryAdjustmentModel adjustment) async {
    if (_isMutating) {
      return 'Another operation is in progress.';
    }

    _isMutating = true;
    notifyListeners();

    try {
      await _inventoryService.cancelAdjustment(adjustment.id);
      await Future.wait([
        loadSummary(),
        loadStock(force: true),
        loadMovements(page: 1, force: true),
        loadAdjustments(force: true),
      ]);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to cancel adjustment.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<void> onCompanyChanged() async {
    _stockSearchDebounce?.cancel();
    _movementSearchDebounce?.cancel();
    _adjustmentSearchDebounce?.cancel();
    _requestEpoch++;

    _summary = const InventorySummaryModel();
    _categories = const [];
    _brands = const [];
    _stockItems = const [];
    _movements = const [];
    _adjustments = const [];
    _stockSearchQuery = '';
    _categoryIdFilter = null;
    _brandIdFilter = null;
    _lowStockOnly = false;
    _outOfStockOnly = false;
    _movementTypeFilter = null;
    _movementSearchQuery = '';
    _adjustmentTypeFilter = null;
    _adjustmentStatusFilter = null;
    _adjustmentSearchQuery = '';
    _summaryError = null;
    _stockError = null;
    _movementsError = null;
    _adjustmentsError = null;
    _stockPage = 1;
    _stockLastPage = 1;
    _stockTotal = 0;
    _movementsPage = 1;
    _movementsLastPage = 1;
    _movementsTotal = 0;
    _adjustmentsPage = 1;
    _adjustmentsLastPage = 1;
    _adjustmentsTotal = 0;
    _isLoadingSummary = false;
    _isLoadingStock = false;
    _isLoadingMovements = false;
    _isLoadingAdjustments = false;
    notifyListeners();

    await init();
  }

  @override
  void dispose() {
    _stockSearchDebounce?.cancel();
    _movementSearchDebounce?.cancel();
    _adjustmentSearchDebounce?.cancel();
    super.dispose();
  }
}
