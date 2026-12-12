import 'dart:async';

import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/views/billing_pos/models/invoice_model.dart';
import 'package:dockrent_app/ui/views/billing_pos/services/invoice_service.dart';
import 'package:dockrent_app/ui/views/customer/models/customer_model.dart';
import 'package:dockrent_app/ui/views/customer/services/customer_service.dart';
import 'package:dockrent_app/ui/views/masters/models/payment_method_model.dart';
import 'package:dockrent_app/ui/views/masters/services/masters_service.dart';
import 'package:dockrent_app/ui/views/payment_management/models/payment_model.dart';
import 'package:dockrent_app/ui/views/payment_management/services/payment_service.dart';
import 'package:dockrent_app/ui/views/purchase/models/purchase_model.dart';
import 'package:dockrent_app/ui/views/purchase/services/purchase_service.dart';
import 'package:dockrent_app/ui/views/vendors/models/vendor_model.dart';
import 'package:dockrent_app/ui/views/vendors/services/vendor_service.dart';
import 'package:stacked/stacked.dart';

class PaymentManagementViewModel extends BaseViewModel {
  final PaymentService _paymentService;
  final CustomerService _customerService;
  final VendorService _vendorService;
  final MastersService _mastersService;
  final InvoiceService _invoiceService;
  final PurchaseService _purchaseService;

  PaymentManagementViewModel({
    PaymentService? paymentService,
    CustomerService? customerService,
    VendorService? vendorService,
    MastersService? mastersService,
    InvoiceService? invoiceService,
    PurchaseService? purchaseService,
  })  : _paymentService = paymentService ?? locator<PaymentService>(),
        _customerService = customerService ?? locator<CustomerService>(),
        _vendorService = vendorService ?? locator<VendorService>(),
        _mastersService = mastersService ?? locator<MastersService>(),
        _invoiceService = invoiceService ?? locator<InvoiceService>(),
        _purchaseService = purchaseService ?? locator<PurchaseService>();

  List<PaymentModel> _payments = const [];
  PaymentSummaryModel _summary = const PaymentSummaryModel();
  List<CustomerOutstandingModel> _customerOutstanding = const [];
  List<VendorOutstandingModel> _vendorOutstanding = const [];
  List<CustomerModel> _customers = const [];
  List<VendorModel> _vendors = const [];
  List<PaymentMethodModel> _paymentMethods = const [];

  bool _isLoading = false;
  bool _isMutating = false;
  String? _errorMessage;

  String _searchQuery = '';
  String? _partyTypeFilter;
  String? _paymentTypeFilter;
  int? _customerIdFilter;
  int? _vendorIdFilter;
  int? _paymentMethodIdFilter;
  String? _statusFilter;
  String? _dateFromFilter;
  String? _dateToFilter;
  String _summaryDateFrom = '';
  String _summaryDateTo = '';
  String _outstandingSearch = '';
  String _sortBy = 'payment_date';
  String _sortDirection = 'desc';
  int _currentPage = 1;
  int _lastPage = 1;
  int _total = 0;

  Timer? _searchDebounce;
  int _requestEpoch = 0;
  int _referenceEpoch = 0;

  List<PaymentModel> get payments => _payments;
  PaymentSummaryModel get summary => _summary;
  List<CustomerOutstandingModel> get customerOutstanding =>
      _customerOutstanding;
  List<VendorOutstandingModel> get vendorOutstanding => _vendorOutstanding;
  List<CustomerModel> get customers => _customers;
  List<VendorModel> get vendors => _vendors;
  List<PaymentMethodModel> get paymentMethods => _paymentMethods;

  bool get isLoading => _isLoading;
  bool get isMutating => _isMutating;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  String? get partyTypeFilter => _partyTypeFilter;
  String? get paymentTypeFilter => _paymentTypeFilter;
  int? get customerIdFilter => _customerIdFilter;
  int? get vendorIdFilter => _vendorIdFilter;
  int? get paymentMethodIdFilter => _paymentMethodIdFilter;
  String? get statusFilter => _statusFilter;
  String? get dateFromFilter => _dateFromFilter;
  String? get dateToFilter => _dateToFilter;
  String get summaryDateFrom => _summaryDateFrom;
  String get summaryDateTo => _summaryDateTo;
  String get sortBy => _sortBy;
  String get sortDirection => _sortDirection;
  int get currentPage => _currentPage;
  int get lastPage => _lastPage;
  int get total => _total;

  Future<void> init() async {
    await Future.wait([
      loadReferenceData(),
      loadSummary(),
      loadOutstanding(),
      loadPayments(page: 1, force: true),
    ]);
  }

  Future<void> loadReferenceData() async {
    final epoch = ++_referenceEpoch;
    try {
      final results = await Future.wait([
        _customerService.getCustomers(isActive: true, perPage: 100),
        _vendorService.getVendors(isActive: true, perPage: 100),
        _mastersService.getPaymentMethods(isActive: true, perPage: 100),
      ]);
      if (epoch != _referenceEpoch) return;

      _customers = results[0].items as List<CustomerModel>;
      _vendors = results[1].items as List<VendorModel>;
      _paymentMethods = results[2].items as List<PaymentMethodModel>;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> loadSummary() async {
    final epoch = _referenceEpoch;
    try {
      final result = await _paymentService.getSummary(
        dateFrom: _summaryDateFrom,
        dateTo: _summaryDateTo,
      );
      if (epoch != _referenceEpoch) return;
      _summary = result;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> loadOutstanding() async {
    final epoch = _referenceEpoch;
    try {
      final results = await Future.wait([
        _paymentService.getCustomerOutstanding(search: _outstandingSearch),
        _paymentService.getVendorOutstanding(search: _outstandingSearch),
      ]);
      if (epoch != _referenceEpoch) return;

      _customerOutstanding = results[0] as List<CustomerOutstandingModel>;
      _vendorOutstanding = results[1] as List<VendorOutstandingModel>;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> loadPayments({int? page, bool force = false}) async {
    if (_isLoading && !force) return;

    final targetPage = page ?? _currentPage;
    final epoch = ++_requestEpoch;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _paymentService.getPayments(
        search: _searchQuery,
        partyType: _partyTypeFilter,
        paymentType: _paymentTypeFilter,
        customerId: _customerIdFilter,
        vendorId: _vendorIdFilter,
        paymentMethodId: _paymentMethodIdFilter,
        status: _statusFilter,
        dateFrom: _dateFromFilter,
        dateTo: _dateToFilter,
        page: targetPage,
        sortBy: _sortBy,
        sortDirection: _sortDirection,
      );
      if (epoch != _requestEpoch) return;

      _payments = result.items;
      _currentPage = result.meta.currentPage;
      _lastPage = result.meta.lastPage;
      _total = result.meta.total;
    } on ApiException catch (e) {
      if (epoch != _requestEpoch) return;
      _errorMessage = e.message;
    } catch (_) {
      if (epoch != _requestEpoch) return;
      _errorMessage = 'Failed to load payments.';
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
      loadPayments(page: 1, force: true);
    });
  }

  Future<void> setPartyTypeFilter(String? value) async {
    if (_partyTypeFilter == value) return;
    _partyTypeFilter = value;
    await loadPayments(page: 1, force: true);
  }

  Future<void> setPaymentTypeFilter(String? value) async {
    if (_paymentTypeFilter == value) return;
    _paymentTypeFilter = value;
    await loadPayments(page: 1, force: true);
  }

  Future<void> setCustomerIdFilter(int? value) async {
    if (_customerIdFilter == value) return;
    _customerIdFilter = value;
    await loadPayments(page: 1, force: true);
  }

  Future<void> setVendorIdFilter(int? value) async {
    if (_vendorIdFilter == value) return;
    _vendorIdFilter = value;
    await loadPayments(page: 1, force: true);
  }

  Future<void> setPaymentMethodIdFilter(int? value) async {
    if (_paymentMethodIdFilter == value) return;
    _paymentMethodIdFilter = value;
    await loadPayments(page: 1, force: true);
  }

  Future<void> setStatusFilter(String? value) async {
    if (_statusFilter == value) return;
    _statusFilter = value;
    await loadPayments(page: 1, force: true);
  }

  Future<void> setDateRangeFilter({String? from, String? to}) async {
    final normalizedFrom = from?.trim().isEmpty == true ? null : from?.trim();
    final normalizedTo = to?.trim().isEmpty == true ? null : to?.trim();
    if (_dateFromFilter == normalizedFrom && _dateToFilter == normalizedTo) {
      return;
    }
    _dateFromFilter = normalizedFrom;
    _dateToFilter = normalizedTo;
    await loadPayments(page: 1, force: true);
  }

  Future<void> setSummaryDateRange({String from = '', String to = ''}) async {
    _summaryDateFrom = from.trim();
    _summaryDateTo = to.trim();
    await loadSummary();
  }

  Future<void> setOutstandingSearch(String value) async {
    _outstandingSearch = value;
    await loadOutstanding();
  }

  Future<void> setSort(String sortBy, String sortDirection) async {
    if (_sortBy == sortBy && _sortDirection == sortDirection) return;
    _sortBy = sortBy;
    _sortDirection = sortDirection;
    await loadPayments(page: 1, force: true);
  }

  Future<void> clearFilters() async {
    _searchDebounce?.cancel();
    _searchQuery = '';
    _partyTypeFilter = null;
    _paymentTypeFilter = null;
    _customerIdFilter = null;
    _vendorIdFilter = null;
    _paymentMethodIdFilter = null;
    _statusFilter = null;
    _dateFromFilter = null;
    _dateToFilter = null;
    _sortBy = 'payment_date';
    _sortDirection = 'desc';
    await loadPayments(page: 1, force: true);
  }

  Future<PaymentModel> getPaymentDetails(int id) {
    return _paymentService.getPayment(id);
  }

  Future<List<InvoiceModel>> loadEligibleInvoicesForCustomer(
    int customerId,
  ) async {
    final result = await _invoiceService.getInvoices(
      customerId: customerId,
      perPage: 100,
    );
    return result.items.where((inv) => inv.canAcceptPayment).toList();
  }

  Future<List<PurchaseModel>> loadEligiblePurchasesForVendor(
    int vendorId,
  ) async {
    final result = await _purchaseService.getPurchases(
      vendorId: vendorId,
      status: 'received',
      perPage: 100,
    );
    return result.items;
  }

  Future<PaymentModel> createPayment({
    required String partyType,
    int? customerId,
    int? vendorId,
    required String paymentDate,
    String? notes,
    required List<PaymentTransactionInput> transactions,
    List<PaymentAllocationInput> allocations = const [],
  }) async {
    if (_isMutating) {
      throw const ApiException(
        message: 'Another operation is in progress.',
        statusCode: 409,
      );
    }
    _isMutating = true;
    notifyListeners();

    try {
      final created = await _paymentService.createPayment(
        partyType: partyType,
        customerId: customerId,
        vendorId: vendorId,
        paymentDate: paymentDate,
        notes: notes,
        transactions: transactions,
        allocations: allocations,
      );
      await _refreshAllAfterMutation();
      return created;
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> addAllocations(
    int paymentId, {
    required List<PaymentAllocationInput> allocations,
  }) async {
    if (_isMutating) return 'Another operation is in progress.';
    _isMutating = true;
    notifyListeners();

    try {
      await _paymentService.addAllocations(paymentId, allocations: allocations);
      await _refreshAllAfterMutation();
      return null;
    } on ApiException catch (e) {
      if (e.statusCode == 409) {
        await _refreshAllAfterMutation();
      }
      return e.message;
    } catch (_) {
      return 'Failed to add allocations.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> removeAllocation(int paymentId, int allocationId) async {
    if (_isMutating) return 'Another operation is in progress.';
    _isMutating = true;
    notifyListeners();

    try {
      await _paymentService.removeAllocation(paymentId, allocationId);
      await _refreshAllAfterMutation();
      return null;
    } on ApiException catch (e) {
      if (e.statusCode == 409) {
        await _refreshAllAfterMutation();
      }
      return e.message;
    } catch (_) {
      return 'Failed to remove allocation.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> reversePayment(int paymentId) async {
    if (_isMutating) return 'Another operation is in progress.';
    _isMutating = true;
    notifyListeners();

    try {
      await _paymentService.reversePayment(paymentId);
      await _refreshAllAfterMutation();
      return null;
    } on ApiException catch (e) {
      if (e.statusCode == 409) {
        await _refreshAllAfterMutation();
      }
      return e.message;
    } catch (_) {
      return 'Failed to reverse payment.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<void> _refreshAllAfterMutation() async {
    await Future.wait([
      loadPayments(page: 1, force: true),
      loadSummary(),
      loadOutstanding(),
    ]);
  }

  Future<void> onCompanyChanged() async {
    _searchDebounce?.cancel();
    _requestEpoch++;
    _referenceEpoch++;
    _payments = const [];
    _summary = const PaymentSummaryModel();
    _customerOutstanding = const [];
    _vendorOutstanding = const [];
    _customers = const [];
    _vendors = const [];
    _paymentMethods = const [];
    _searchQuery = '';
    _partyTypeFilter = null;
    _paymentTypeFilter = null;
    _customerIdFilter = null;
    _vendorIdFilter = null;
    _paymentMethodIdFilter = null;
    _statusFilter = null;
    _dateFromFilter = null;
    _dateToFilter = null;
    _summaryDateFrom = '';
    _summaryDateTo = '';
    _outstandingSearch = '';
    _sortBy = 'payment_date';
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
