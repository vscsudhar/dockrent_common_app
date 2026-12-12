import 'dart:async';

import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/views/customer/models/customer_model.dart';
import 'package:dockrent_app/ui/views/customer/services/customer_service.dart';
import 'package:dockrent_app/ui/views/masters/models/tax_rate_model.dart';
import 'package:dockrent_app/ui/views/masters/models/unit_model.dart';
import 'package:dockrent_app/ui/views/masters/services/masters_service.dart';
import 'package:dockrent_app/ui/views/products/models/product_model.dart';
import 'package:dockrent_app/ui/views/products/services/product_service.dart';
import 'package:dockrent_app/ui/views/quotation/models/quotation_model.dart';
import 'package:dockrent_app/ui/views/quotation/services/quotation_service.dart';
import 'package:stacked/stacked.dart';

class QuotationViewModel extends BaseViewModel {
  final QuotationService _quotationService;
  final CustomerService _customerService;
  final ProductService _productService;
  final MastersService _mastersService;

  QuotationViewModel({
    QuotationService? quotationService,
    CustomerService? customerService,
    ProductService? productService,
    MastersService? mastersService,
  })  : _quotationService = quotationService ?? locator<QuotationService>(),
        _customerService = customerService ?? locator<CustomerService>(),
        _productService = productService ?? locator<ProductService>(),
        _mastersService = mastersService ?? locator<MastersService>();

  List<QuotationModel> _quotations = const [];
  List<CustomerModel> _customers = const [];
  List<ProductModel> _products = const [];
  List<UnitModel> _units = const [];
  List<TaxRateModel> _taxRates = const [];

  bool _isLoading = false;
  bool _isMutating = false;
  String? _errorMessage;
  String _searchQuery = '';
  int? _customerIdFilter;
  String? _statusFilter;
  String? _dateFromFilter;
  String? _dateToFilter;
  String _sortBy = 'quotation_date';
  String _sortDirection = 'desc';
  final Set<int> _selectedIds = <int>{};

  Set<int> get selectedIds => _selectedIds;
  int get selectedCount => _selectedIds.length;
  bool isSelected(int id) => _selectedIds.contains(id);
  bool get allPageSelected =>
      _quotations.isNotEmpty &&
      _quotations.every((q) => _selectedIds.contains(q.id));

  void toggleSelection(int id) {
    if (_selectedIds.contains(id)) {
      _selectedIds.remove(id);
    } else {
      _selectedIds.add(id);
    }
    notifyListeners();
  }

  void toggleSelectAllPage() {
    if (_quotations.isEmpty) return;
    if (allPageSelected) {
      for (final q in _quotations) {
        _selectedIds.remove(q.id);
      }
    } else {
      for (final q in _quotations) {
        _selectedIds.add(q.id);
      }
    }
    notifyListeners();
  }

  void clearSelection() {
    if (_selectedIds.isEmpty) return;
    _selectedIds.clear();
    notifyListeners();
  }

  int _currentPage = 1;
  int _lastPage = 1;
  int _total = 0;

  Timer? _searchDebounce;
  int _requestEpoch = 0;
  int _referenceRequestEpoch = 0;

  List<QuotationModel> get quotations => _quotations;
  List<CustomerModel> get customers => _customers;
  List<ProductModel> get products => _products;
  List<UnitModel> get units => _units;
  List<TaxRateModel> get taxRates => _taxRates;
  bool get isLoading => _isLoading;
  bool get isMutating => _isMutating;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  int? get customerIdFilter => _customerIdFilter;
  String? get statusFilter => _statusFilter;
  String? get dateFromFilter => _dateFromFilter;
  String? get dateToFilter => _dateToFilter;
  String get sortBy => _sortBy;
  String get sortDirection => _sortDirection;
  int get currentPage => _currentPage;
  int get lastPage => _lastPage;
  int get total => _total;
  bool get canGoPrevious => _currentPage > 1 && !_isLoading;
  bool get canGoNext => _currentPage < _lastPage && !_isLoading;

  Future<void> init() async {
    await Future.wait([
      loadReferenceData(),
      loadQuotations(page: 1, force: true),
    ]);
  }

  Future<void> loadReferenceData() async {
    final epoch = ++_referenceRequestEpoch;
    try {
      final results = await Future.wait([
        _customerService.getCustomers(isActive: true, perPage: 100),
        _productService.getProducts(isActive: true, perPage: 100),
        _mastersService.getUnits(isActive: true, perPage: 100),
        _mastersService.getTaxRates(isActive: true, perPage: 100),
      ]);
      if (epoch != _referenceRequestEpoch) return;

      _customers = (results[0].items as List<CustomerModel>);
      _products = (results[1].items as List<ProductModel>);
      _units = (results[2].items as List<UnitModel>);
      _taxRates = (results[3].items as List<TaxRateModel>);
      notifyListeners();
    } catch (_) {
      // Reference loading errors surface cleanly during form interaction.
    }
  }

  Future<void> loadQuotations({int? page, bool force = false}) async {
    if (_isLoading && !force) return;

    final targetPage = page ?? _currentPage;
    final epoch = ++_requestEpoch;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _quotationService.getQuotations(
        search: _searchQuery,
        customerId: _customerIdFilter,
        status: _statusFilter,
        dateFrom: _dateFromFilter,
        dateTo: _dateToFilter,
        page: targetPage,
        sortBy: _sortBy,
        sortDirection: _sortDirection,
      );
      if (epoch != _requestEpoch) return;

      _quotations = result.items;
      _currentPage = result.meta.currentPage;
      _lastPage = result.meta.lastPage;
      _total = result.meta.total;
    } on ApiException catch (e) {
      if (epoch != _requestEpoch) return;
      _errorMessage = e.message;
    } catch (_) {
      if (epoch != _requestEpoch) return;
      _errorMessage = 'Failed to load quotations.';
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
      loadQuotations(page: 1, force: true);
    });
  }

  Future<void> setCustomerIdFilter(int? value) async {
    if (_customerIdFilter == value) return;
    _customerIdFilter = value;
    await loadQuotations(page: 1, force: true);
  }

  Future<void> setStatusFilter(String? value) async {
    if (_statusFilter == value) return;
    _statusFilter = value;
    await loadQuotations(page: 1, force: true);
  }

  Future<void> setDateRangeFilter({String? from, String? to}) async {
    final normalizedFrom = from?.trim().isEmpty == true ? null : from?.trim();
    final normalizedTo = to?.trim().isEmpty == true ? null : to?.trim();
    if (_dateFromFilter == normalizedFrom && _dateToFilter == normalizedTo) {
      return;
    }
    _dateFromFilter = normalizedFrom;
    _dateToFilter = normalizedTo;
    await loadQuotations(page: 1, force: true);
  }

  Future<void> setSort(String sortBy, String sortDirection) async {
    if (_sortBy == sortBy && _sortDirection == sortDirection) return;
    _sortBy = sortBy;
    _sortDirection = sortDirection;
    await loadQuotations(page: 1, force: true);
  }

  Future<void> clearFilters() async {
    _searchDebounce?.cancel();
    _searchQuery = '';
    _customerIdFilter = null;
    _statusFilter = null;
    _dateFromFilter = null;
    _dateToFilter = null;
    _sortBy = 'quotation_date';
    _sortDirection = 'desc';
    await loadQuotations(page: 1, force: true);
  }

  Future<void> nextPage() async {
    if (!canGoNext) return;
    await loadQuotations(page: _currentPage + 1);
  }

  Future<void> previousPage() async {
    if (!canGoPrevious) return;
    await loadQuotations(page: _currentPage - 1);
  }

  Future<QuotationModel> getQuotationDetails(int id) {
    return _quotationService.getQuotation(id);
  }

  Future<QuotationModel> saveQuotation({
    int? id,
    int? customerId,
    String? customerName,
    String? customerPhone,
    String? customerEmail,
    String? billingAddress,
    String? shippingAddress,
    required String quotationDate,
    String? validUntil,
    String? discountType,
    double discountValue = 0.0,
    String? notes,
    String? termsAndConditions,
    required List<QuotationItemInput> items,
  }) async {
    _isMutating = true;
    notifyListeners();

    try {
      final saved = id == null
          ? await _quotationService.createQuotation(
              customerId: customerId,
              customerName: customerName,
              customerPhone: customerPhone,
              customerEmail: customerEmail,
              billingAddress: billingAddress,
              shippingAddress: shippingAddress,
              quotationDate: quotationDate,
              validUntil: validUntil,
              discountType: discountType,
              discountValue: discountValue,
              notes: notes,
              termsAndConditions: termsAndConditions,
              items: items,
            )
          : await _quotationService.updateQuotation(
              id,
              customerId: customerId,
              customerName: customerName,
              customerPhone: customerPhone,
              customerEmail: customerEmail,
              billingAddress: billingAddress,
              shippingAddress: shippingAddress,
              quotationDate: quotationDate,
              validUntil: validUntil,
              discountType: discountType,
              discountValue: discountValue,
              notes: notes,
              termsAndConditions: termsAndConditions,
              items: items,
            );
      await loadQuotations(page: id == null ? 1 : _currentPage, force: true);
      return saved;
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> sendQuotation(QuotationModel quotation) async {
    return _runTransition(() => _quotationService.sendQuotation(quotation.id));
  }

  Future<String?> acceptQuotation(QuotationModel quotation) async {
    return _runTransition(
      () => _quotationService.acceptQuotation(quotation.id),
    );
  }

  Future<String?> rejectQuotation(QuotationModel quotation) async {
    return _runTransition(
      () => _quotationService.rejectQuotation(quotation.id),
    );
  }

  Future<String?> deleteQuotation(QuotationModel quotation) async {
    if (_isMutating) return 'Another operation is in progress.';
    _isMutating = true;
    notifyListeners();

    try {
      await _quotationService.deleteQuotation(quotation.id);
      final nextPage = _quotations.length == 1 && _currentPage > 1
          ? _currentPage - 1
          : _currentPage;
      await loadQuotations(page: nextPage, force: true);
      return null;
    } on ApiException catch (e) {
      if (e.statusCode == 409) {
        await loadQuotations(force: true);
      }
      return e.message;
    } catch (_) {
      return 'Failed to delete quotation.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> _runTransition(
      Future<QuotationModel> Function() action) async {
    if (_isMutating) return 'Another operation is in progress.';
    _isMutating = true;
    notifyListeners();

    try {
      await action();
      await loadQuotations(force: true);
      return null;
    } on ApiException catch (e) {
      if (e.statusCode == 409) {
        await loadQuotations(force: true);
      }
      return e.message;
    } catch (_) {
      return 'Failed to update quotation status.';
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
      _quotationService.getPrintHtmlUrls(
        id,
        format: format,
        paperWidth: paperWidth,
      );

  Future<Map<String, String>> getSinglePdfUrl(
    int id, {
    required String format,
    required String paperWidth,
  }) =>
      _quotationService.getPdfDownloadUrl(
        id,
        format: format,
        paperWidth: paperWidth,
      );

  Future<Map<String, String>> getBulkPrintHtmlUrls({
    required String format,
    required String paperWidth,
  }) =>
      _quotationService.bulkPrintHtmlUrls(
        _selectedIds.toList(),
        format: format,
        paperWidth: paperWidth,
      );

  Future<Map<String, String>> getBulkPdfUrl({
    required String format,
    required String paperWidth,
  }) =>
      _quotationService.bulkPdfDownloadUrl(
        _selectedIds.toList(),
        format: format,
        paperWidth: paperWidth,
      );

  Future<(bool ok, String message)> bulkDeleteSelected() async {
    if (_isMutating || _selectedIds.isEmpty) {
      return (false, 'No quotations selected.');
    }
    _isMutating = true;
    notifyListeners();

    try {
      final msg = await _quotationService.bulkDelete(_selectedIds.toList());
      _selectedIds.clear();
      await loadQuotations(page: 1, force: true);
      return (true, msg);
    } on ApiException catch (e) {
      return (false, e.message);
    } catch (_) {
      return (false, 'Failed to delete selected quotations.');
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<void> onCompanyChanged() async {
    _searchDebounce?.cancel();
    _requestEpoch++;
    _selectedIds.clear();
    _quotations = const [];
    _customers = const [];
    _products = const [];
    _units = const [];
    _taxRates = const [];
    _searchQuery = '';
    _customerIdFilter = null;
    _statusFilter = null;
    _dateFromFilter = null;
    _dateToFilter = null;
    _sortBy = 'quotation_date';
    _sortDirection = 'desc';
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
