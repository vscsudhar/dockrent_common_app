import 'dart:async';

import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/views/customer/models/customer_model.dart';
import 'package:dockrent_app/ui/views/customer/services/customer_service.dart';
import 'package:dockrent_app/ui/views/dc_challan/models/delivery_challan_model.dart';
import 'package:dockrent_app/ui/views/dc_challan/services/delivery_challan_service.dart';
import 'package:dockrent_app/ui/views/products/models/product_model.dart';
import 'package:dockrent_app/ui/views/products/services/product_service.dart';
import 'package:stacked/stacked.dart';

class DeliveryChallanViewModel extends BaseViewModel {
  final DeliveryChallanService _challanService;
  final CustomerService _customerService;
  final ProductService _productService;

  DeliveryChallanViewModel({
    DeliveryChallanService? challanService,
    CustomerService? customerService,
    ProductService? productService,
  })  : _challanService = challanService ?? locator<DeliveryChallanService>(),
        _customerService = customerService ?? locator<CustomerService>(),
        _productService = productService ?? locator<ProductService>();

  List<DeliveryChallanModel> _challans = const [];
  List<CustomerModel> _customers = const [];
  List<ProductModel> _products = const [];

  bool _isLoading = false;
  bool _isMutating = false;
  String? _errorMessage;

  String _searchQuery = '';
  String? _recipientTypeFilter;
  int? _customerIdFilter;
  String? _statusFilter;
  String? _dateFromFilter;
  String? _dateToFilter;

  int _currentPage = 1;
  int _lastPage = 1;
  int _total = 0;
  int _requestEpoch = 0;
  int _optionsRequestEpoch = 0;
  Timer? _searchDebounce;
  final Set<int> _selectedIds = <int>{};

  Set<int> get selectedIds => _selectedIds;
  int get selectedCount => _selectedIds.length;
  bool isSelected(int id) => _selectedIds.contains(id);
  bool get allPageSelected =>
      _challans.isNotEmpty &&
      _challans.every((c) => _selectedIds.contains(c.id));

  void toggleSelection(int id) {
    if (_selectedIds.contains(id)) {
      _selectedIds.remove(id);
    } else {
      _selectedIds.add(id);
    }
    notifyListeners();
  }

  void toggleSelectAllPage() {
    if (_challans.isEmpty) return;
    if (allPageSelected) {
      for (final c in _challans) {
        _selectedIds.remove(c.id);
      }
    } else {
      for (final c in _challans) {
        _selectedIds.add(c.id);
      }
    }
    notifyListeners();
  }

  void clearSelection() {
    if (_selectedIds.isEmpty) return;
    _selectedIds.clear();
    notifyListeners();
  }

  List<DeliveryChallanModel> get challans => _challans;
  List<CustomerModel> get customers => _customers;
  List<ProductModel> get products => _products;

  bool get isLoading => _isLoading;
  bool get isMutating => _isMutating;
  String? get errorMessage => _errorMessage;

  String get searchQuery => _searchQuery;
  String? get recipientTypeFilter => _recipientTypeFilter;
  int? get customerIdFilter => _customerIdFilter;
  String? get statusFilter => _statusFilter;
  String? get dateFromFilter => _dateFromFilter;
  String? get dateToFilter => _dateToFilter;

  int get currentPage => _currentPage;
  int get lastPage => _lastPage;
  int get total => _total;

  bool get hasActiveFilters =>
      _searchQuery.trim().isNotEmpty ||
      _recipientTypeFilter != null ||
      _customerIdFilter != null ||
      _statusFilter != null ||
      (_dateFromFilter != null && _dateFromFilter!.isNotEmpty) ||
      (_dateToFilter != null && _dateToFilter!.isNotEmpty);

  Future<void> init() async {
    await Future.wait([
      loadFormOptions(),
      loadChallans(page: 1),
    ]);
  }

  Future<void> loadFormOptions() async {
    final epoch = ++_optionsRequestEpoch;
    try {
      final results = await Future.wait([
        _customerService.getCustomers(isActive: true, perPage: 100),
        _productService.getProducts(
          isActive: true,
          productType: 'product',
          perPage: 100,
        ),
      ]);
      if (epoch != _optionsRequestEpoch) return;

      _customers = results[0].items as List<CustomerModel>;
      _products = (results[1].items as List<ProductModel>)
          .where((p) => p.productType == 'product' && p.trackInventory)
          .toList();
      notifyListeners();
    } catch (_) {
      // Handled gracefully if options cannot be preloaded.
    }
  }

  Future<void> loadChallans({int? page, bool force = false}) async {
    if (_isLoading && !force) return;

    final targetPage = page ?? _currentPage;
    final epoch = ++_requestEpoch;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _challanService.getChallans(
        search: _searchQuery,
        recipientType: _recipientTypeFilter,
        customerId: _customerIdFilter,
        status: _statusFilter,
        dateFrom: _dateFromFilter,
        dateTo: _dateToFilter,
        page: targetPage,
      );
      if (epoch != _requestEpoch) return;

      _challans = result.items;
      _currentPage = result.meta.currentPage;
      _lastPage = result.meta.lastPage;
      _total = result.meta.total;
    } on ApiException catch (e) {
      if (epoch != _requestEpoch) return;
      _errorMessage = e.message;
    } catch (_) {
      if (epoch != _requestEpoch) return;
      _errorMessage = 'Failed to load delivery challans.';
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
      loadChallans(page: 1, force: true);
    });
  }

  Future<void> setRecipientTypeFilter(String? value) async {
    if (_recipientTypeFilter == value) return;
    _recipientTypeFilter = value;
    await loadChallans(page: 1, force: true);
  }

  Future<void> setCustomerIdFilter(int? value) async {
    if (_customerIdFilter == value) return;
    _customerIdFilter = value;
    await loadChallans(page: 1, force: true);
  }

  Future<void> setStatusFilter(String? value) async {
    if (_statusFilter == value) return;
    _statusFilter = value;
    await loadChallans(page: 1, force: true);
  }

  Future<void> setDateRangeFilter({String? from, String? to}) async {
    _dateFromFilter =
        (from != null && from.trim().isNotEmpty) ? from.trim() : null;
    _dateToFilter = (to != null && to.trim().isNotEmpty) ? to.trim() : null;
    await loadChallans(page: 1, force: true);
  }

  Future<void> clearFilters() async {
    _searchDebounce?.cancel();
    _searchQuery = '';
    _recipientTypeFilter = null;
    _customerIdFilter = null;
    _statusFilter = null;
    _dateFromFilter = null;
    _dateToFilter = null;
    await loadChallans(page: 1, force: true);
  }

  Future<DeliveryChallanModel> fetchChallanDetail(int id) =>
      _challanService.getChallan(id);

  Future<DeliveryChallanModel> saveChallan({
    int? id,
    required String recipientType,
    int? customerId,
    String? recipientName,
    String? recipientPhone,
    String? recipientAddress,
    required String challanDate,
    String? expectedDeliveryDate,
    String? notes,
    String? terms,
    required List<DeliveryChallanItemInput> items,
  }) async {
    if (_isMutating) {
      throw StateError('Another operation is in progress.');
    }
    _isMutating = true;
    notifyListeners();

    try {
      final saved = id == null
          ? await _challanService.createChallan(
              recipientType: recipientType,
              customerId: customerId,
              recipientName: recipientName,
              recipientPhone: recipientPhone,
              recipientAddress: recipientAddress,
              challanDate: challanDate,
              expectedDeliveryDate: expectedDeliveryDate,
              notes: notes,
              terms: terms,
              items: items,
            )
          : await _challanService.updateChallan(
              id,
              recipientType: recipientType,
              customerId: customerId,
              recipientName: recipientName,
              recipientPhone: recipientPhone,
              recipientAddress: recipientAddress,
              challanDate: challanDate,
              expectedDeliveryDate: expectedDeliveryDate,
              notes: notes,
              terms: terms,
              items: items,
            );
      await loadChallans(page: id == null ? 1 : _currentPage, force: true);
      return saved;
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> deliverChallan(DeliveryChallanModel challan) async {
    if (_isMutating) return 'Another operation is in progress.';
    _isMutating = true;
    notifyListeners();

    try {
      await _challanService.deliverChallan(challan.id);
      await loadChallans(force: true);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to deliver challan.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> cancelChallan(DeliveryChallanModel challan) async {
    if (_isMutating) return 'Another operation is in progress.';
    _isMutating = true;
    notifyListeners();

    try {
      await _challanService.cancelChallan(challan.id);
      await loadChallans(force: true);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to cancel challan.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> deleteChallan(DeliveryChallanModel challan) async {
    if (_isMutating) return 'Another operation is in progress.';
    _isMutating = true;
    notifyListeners();

    try {
      await _challanService.deleteChallan(challan.id);
      final nextPage = _challans.length == 1 && _currentPage > 1
          ? _currentPage - 1
          : _currentPage;
      await loadChallans(page: nextPage, force: true);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to delete challan.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<Map<String, String>> getSinglePrintHtmlUrls(
    int id, {
    required String format,
    required String paperWidth,
  }) =>
      _challanService.getPrintHtmlUrls(
        id,
        format: format,
        paperWidth: paperWidth,
      );

  Future<Map<String, String>> getSinglePdfUrl(
    int id, {
    required String format,
    required String paperWidth,
  }) =>
      _challanService.getPdfDownloadUrl(
        id,
        format: format,
        paperWidth: paperWidth,
      );

  Future<Map<String, String>> getBulkPrintHtmlUrls({
    required String format,
    required String paperWidth,
  }) =>
      _challanService.bulkPrintHtmlUrls(
        _selectedIds.toList(),
        format: format,
        paperWidth: paperWidth,
      );

  Future<Map<String, String>> getBulkPdfUrl({
    required String format,
    required String paperWidth,
  }) =>
      _challanService.bulkPdfDownloadUrl(
        _selectedIds.toList(),
        format: format,
        paperWidth: paperWidth,
      );

  Future<(bool ok, String message)> bulkDeleteSelected() async {
    if (_isMutating || _selectedIds.isEmpty) {
      return (false, 'No challans selected.');
    }
    _isMutating = true;
    notifyListeners();

    try {
      final msg = await _challanService.bulkDelete(_selectedIds.toList());
      _selectedIds.clear();
      await loadChallans(page: 1, force: true);
      return (true, msg);
    } on ApiException catch (e) {
      return (false, e.message);
    } catch (_) {
      return (false, 'Failed to delete selected delivery challans.');
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<void> onCompanyChanged() async {
    _searchDebounce?.cancel();
    _requestEpoch++;
    _selectedIds.clear();
    _challans = const [];
    _customers = const [];
    _products = const [];
    _searchQuery = '';
    _recipientTypeFilter = null;
    _customerIdFilter = null;
    _statusFilter = null;
    _dateFromFilter = null;
    _dateToFilter = null;
    _errorMessage = null;
    _currentPage = 1;
    _lastPage = 1;
    _total = 0;
    _isLoading = false;
    notifyListeners();

    await init();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }
}
