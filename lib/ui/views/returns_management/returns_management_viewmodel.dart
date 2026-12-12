import 'dart:async';

import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/views/billing_pos/models/invoice_model.dart';
import 'package:dockrent_app/ui/views/billing_pos/services/invoice_service.dart';
import 'package:dockrent_app/ui/views/purchase/models/purchase_model.dart';
import 'package:dockrent_app/ui/views/purchase/services/purchase_service.dart';
import 'package:dockrent_app/ui/views/returns_management/models/return_models.dart';
import 'package:dockrent_app/ui/views/returns_management/services/returns_service.dart';
import 'package:stacked/stacked.dart';

class ReturnsManagementViewModel extends BaseViewModel {
  final ReturnsService _returnsService;
  final InvoiceService _invoiceService;
  final PurchaseService _purchaseService;

  ReturnsManagementViewModel({
    ReturnsService? returnsService,
    InvoiceService? invoiceService,
    PurchaseService? purchaseService,
  })  : _returnsService = returnsService ?? locator<ReturnsService>(),
        _invoiceService = invoiceService ?? locator<InvoiceService>(),
        _purchaseService = purchaseService ?? locator<PurchaseService>();

  ReturnsSummaryModel _summary = const ReturnsSummaryModel();
  List<SalesReturnModel> _salesReturns = const [];
  List<PurchaseReturnModel> _purchaseReturns = const [];
  List<InvoiceModel> _eligibleInvoices = const [];
  List<PurchaseModel> _eligiblePurchases = const [];

  bool _isLoading = false;
  bool _isMutating = false;
  String? _errorMessage;

  // Sales filters
  String _salesSearch = '';
  String? _salesStatusFilter;
  String? _salesSettlementFilter;
  String? _salesDateFrom;
  String? _salesDateTo;
  bool _salesSortAsc = false;
  int _salesPage = 1;
  int _salesLastPage = 1;
  int _salesTotal = 0;

  // Purchase filters
  String _purchaseSearch = '';
  String? _purchaseStatusFilter;
  String? _purchaseSettlementFilter;
  String? _purchaseDateFrom;
  String? _purchaseDateTo;
  bool _purchaseSortAsc = false;
  int _purchasePage = 1;
  int _purchaseLastPage = 1;
  int _purchaseTotal = 0;

  Timer? _searchDebounce;
  int _epoch = 0;

  ReturnsSummaryModel get summary => _summary;
  List<SalesReturnModel> get salesReturns {
    var list = _salesReturns;
    if (_salesSettlementFilter != null && _salesSettlementFilter!.isNotEmpty) {
      list = list
          .where((r) => r.settlementStatus == _salesSettlementFilter)
          .toList();
    }
    if (_salesSortAsc) {
      list = list.reversed.toList();
    }
    return list;
  }

  List<PurchaseReturnModel> get purchaseReturns {
    var list = _purchaseReturns;
    if (_purchaseSettlementFilter != null &&
        _purchaseSettlementFilter!.isNotEmpty) {
      list = list
          .where((r) => r.settlementStatus == _purchaseSettlementFilter)
          .toList();
    }
    if (_purchaseSortAsc) {
      list = list.reversed.toList();
    }
    return list;
  }

  List<InvoiceModel> get eligibleInvoices => _eligibleInvoices;
  List<PurchaseModel> get eligiblePurchases => _eligiblePurchases;

  bool get isLoading => _isLoading;
  bool get isMutating => _isMutating;
  String? get errorMessage => _errorMessage;

  String? get salesStatusFilter => _salesStatusFilter;
  String? get salesSettlementFilter => _salesSettlementFilter;
  String? get salesDateFrom => _salesDateFrom;
  String? get salesDateTo => _salesDateTo;
  bool get salesSortAsc => _salesSortAsc;
  int get salesPage => _salesPage;
  int get salesLastPage => _salesLastPage;
  int get salesTotal => _salesTotal;

  String? get purchaseStatusFilter => _purchaseStatusFilter;
  String? get purchaseSettlementFilter => _purchaseSettlementFilter;
  String? get purchaseDateFrom => _purchaseDateFrom;
  String? get purchaseDateTo => _purchaseDateTo;
  bool get purchaseSortAsc => _purchaseSortAsc;
  int get purchasePage => _purchasePage;
  int get purchaseLastPage => _purchaseLastPage;
  int get purchaseTotal => _purchaseTotal;

  Future<void> initialize() async {
    await refreshAll();
  }

  Future<void> onCompanyChanged() async {
    _searchDebounce?.cancel();
    _epoch++;
    _summary = const ReturnsSummaryModel();
    _salesReturns = const [];
    _purchaseReturns = const [];
    _eligibleInvoices = const [];
    _eligiblePurchases = const [];
    _salesPage = 1;
    _purchasePage = 1;
    _errorMessage = null;
    notifyListeners();
    await refreshAll();
  }

  Future<void> refreshAll() async {
    final epoch = ++_epoch;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    String? firstError;

    Future<void> loadSummary() async {
      try {
        final summary = await _returnsService.getSummary();
        if (epoch != _epoch) return;
        _summary = summary;
      } on ApiException catch (e) {
        firstError ??= e.message;
      } catch (_) {
        firstError ??= 'Failed to load returns summary.';
      }
    }

    Future<void> loadSalesReturns() async {
      try {
        final srRes = await _returnsService.getSalesReturns(
          search: _salesSearch,
          status: _salesStatusFilter,
          dateFrom: _salesDateFrom,
          dateTo: _salesDateTo,
          page: _salesPage,
        );
        if (epoch != _epoch) return;
        _salesReturns = List<SalesReturnModel>.from(srRes.items);
        _salesPage = srRes.meta.currentPage;
        _salesLastPage = srRes.meta.lastPage;
        _salesTotal = srRes.meta.total;
      } on ApiException catch (e) {
        firstError ??= e.message;
      } catch (_) {
        firstError ??= 'Failed to load sales returns.';
      }
    }

    Future<void> loadPurchaseReturns() async {
      try {
        final prRes = await _returnsService.getPurchaseReturns(
          search: _purchaseSearch,
          status: _purchaseStatusFilter,
          dateFrom: _purchaseDateFrom,
          dateTo: _purchaseDateTo,
          page: _purchasePage,
        );
        if (epoch != _epoch) return;
        _purchaseReturns = List<PurchaseReturnModel>.from(prRes.items);
        _purchasePage = prRes.meta.currentPage;
        _purchaseLastPage = prRes.meta.lastPage;
        _purchaseTotal = prRes.meta.total;
      } on ApiException catch (e) {
        firstError ??= e.message;
      } catch (_) {
        firstError ??= 'Failed to load purchase returns.';
      }
    }

    await Future.wait([
      loadSummary(),
      loadSalesReturns(),
      loadPurchaseReturns(),
      _loadEligibleInvoices(epoch: epoch),
      _loadEligiblePurchases(epoch: epoch),
    ]);

    if (epoch != _epoch) return;
    _errorMessage = firstError;
    _isLoading = false;
    notifyListeners();
  }

  Future<void> _loadEligibleInvoices({int? epoch}) async {
    try {
      final invRes = await _invoiceService.getInvoices(page: 1, perPage: 100);
      if (epoch != null && epoch != _epoch) return;
      _eligibleInvoices = invRes.items
          .where((inv) =>
              inv.status == 'issued' ||
              inv.status == 'partially_paid' ||
              inv.status == 'paid')
          .toList();
    } catch (_) {
      // Non-fatal if user lacks invoice access or list is temporarily unavailable.
    }
  }

  Future<void> _loadEligiblePurchases({int? epoch}) async {
    try {
      final purRes = await _purchaseService.getPurchases(
        status: 'received',
        page: 1,
        perPage: 100,
      );
      if (epoch != null && epoch != _epoch) return;
      _eligiblePurchases = List<PurchaseModel>.from(purRes.items);
    } catch (_) {
      // Non-fatal if user lacks purchase access or list is temporarily unavailable.
    }
  }

  Future<void> ensureEligibleInvoicesLoaded() async {
    if (_eligibleInvoices.isEmpty) {
      await _loadEligibleInvoices();
      notifyListeners();
    }
  }

  Future<void> ensureEligiblePurchasesLoaded() async {
    if (_eligiblePurchases.isEmpty) {
      await _loadEligiblePurchases();
      notifyListeners();
    }
  }

  void setSalesSearch(String value) {
    _salesSearch = value;
    _salesPage = 1;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), refreshAll);
  }

  void setSalesFilters({
    String? status,
    String? settlementStatus,
    String? dateFrom,
    String? dateTo,
  }) {
    _salesStatusFilter = status;
    _salesSettlementFilter = settlementStatus;
    _salesDateFrom = dateFrom;
    _salesDateTo = dateTo;
    _salesPage = 1;
    refreshAll();
  }

  void toggleSalesSort() {
    _salesSortAsc = !_salesSortAsc;
    notifyListeners();
  }

  void goToSalesPage(int page) {
    if (page < 1 || page > _salesLastPage || page == _salesPage) return;
    _salesPage = page;
    refreshAll();
  }

  void setPurchaseSearch(String value) {
    _purchaseSearch = value;
    _purchasePage = 1;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), refreshAll);
  }

  void setPurchaseFilters({
    String? status,
    String? settlementStatus,
    String? dateFrom,
    String? dateTo,
  }) {
    _purchaseStatusFilter = status;
    _purchaseSettlementFilter = settlementStatus;
    _purchaseDateFrom = dateFrom;
    _purchaseDateTo = dateTo;
    _purchasePage = 1;
    refreshAll();
  }

  void togglePurchaseSort() {
    _purchaseSortAsc = !_purchaseSortAsc;
    notifyListeners();
  }

  void goToPurchasePage(int page) {
    if (page < 1 || page > _purchaseLastPage || page == _purchasePage) return;
    _purchasePage = page;
    refreshAll();
  }

  Future<List<EligibleReturnItemModel>> loadEligibleInvoiceItems(
    int invoiceId,
  ) =>
      _returnsService.getEligibleInvoiceItems(invoiceId);

  Future<List<EligibleReturnItemModel>> loadEligiblePurchaseItems(
    int purchaseId,
  ) =>
      _returnsService.getEligiblePurchaseItems(purchaseId);

  Future<SalesReturnModel> getSalesReturn(int id) =>
      _returnsService.getSalesReturn(id);

  Future<PurchaseReturnModel> getPurchaseReturn(int id) =>
      _returnsService.getPurchaseReturn(id);

  Future<SalesReturnModel> saveSalesReturn(
    Map<String, dynamic> payload, {
    int? editingId,
  }) async {
    _isMutating = true;
    notifyListeners();
    try {
      final saved = editingId == null
          ? await _returnsService.createSalesReturn(payload)
          : await _returnsService.updateSalesReturn(editingId, payload);
      await refreshAll();
      return saved;
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> deleteSalesReturn(int id) async {
    _isMutating = true;
    notifyListeners();
    try {
      await _returnsService.deleteSalesReturn(id);
      await refreshAll();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to delete sales return.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> processSalesReturn(int id) async {
    _isMutating = true;
    notifyListeners();
    try {
      await _returnsService.processSalesReturn(id);
      await refreshAll();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to process sales return.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> cancelSalesReturn(int id) async {
    _isMutating = true;
    notifyListeners();
    try {
      await _returnsService.cancelSalesReturn(id);
      await refreshAll();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to cancel sales return.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<PurchaseReturnModel> savePurchaseReturn(
    Map<String, dynamic> payload, {
    int? editingId,
  }) async {
    _isMutating = true;
    notifyListeners();
    try {
      final saved = editingId == null
          ? await _returnsService.createPurchaseReturn(payload)
          : await _returnsService.updatePurchaseReturn(editingId, payload);
      await refreshAll();
      return saved;
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> deletePurchaseReturn(int id) async {
    _isMutating = true;
    notifyListeners();
    try {
      await _returnsService.deletePurchaseReturn(id);
      await refreshAll();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to delete purchase return.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> processPurchaseReturn(int id) async {
    _isMutating = true;
    notifyListeners();
    try {
      await _returnsService.processPurchaseReturn(id);
      await refreshAll();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to process purchase return.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> cancelPurchaseReturn(int id) async {
    _isMutating = true;
    notifyListeners();
    try {
      await _returnsService.cancelPurchaseReturn(id);
      await refreshAll();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to cancel purchase return.';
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
