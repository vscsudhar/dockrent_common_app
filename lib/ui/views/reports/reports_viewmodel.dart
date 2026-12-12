import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/services/session_service.dart';
import 'package:dockrent_app/ui/views/cash_bank/models/financial_account_model.dart';
import 'package:dockrent_app/ui/views/cash_bank/models/financial_transaction_model.dart';
import 'package:dockrent_app/ui/views/cash_bank/services/cash_bank_service.dart';
import 'package:dockrent_app/ui/views/customer/services/customer_service.dart';
import 'package:dockrent_app/ui/views/masters/services/masters_service.dart';
import 'package:dockrent_app/ui/views/products/services/product_service.dart';
import 'package:dockrent_app/ui/views/reports/models/report_models.dart';
import 'package:dockrent_app/ui/views/reports/services/reports_service.dart';
import 'package:dockrent_app/ui/views/reports/widgets/report_common_widgets.dart';
import 'package:dockrent_app/ui/views/vendors/services/vendor_service.dart';
import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';

enum ReportsCategory {
  overview('Overview', Icons.analytics_outlined),
  sales('Sales', Icons.trending_up_outlined),
  purchases('Purchases', Icons.shopping_bag_outlined),
  inventory('Inventory', Icons.inventory_2_outlined),
  payments('Payments & Outstanding', Icons.account_balance_wallet_outlined),
  cashBank('Cash & Bank', Icons.account_balance_outlined),
  expenses('Expenses', Icons.receipt_long_outlined),
  documents('Documents', Icons.description_outlined),
  returns('Returns', Icons.assignment_return_outlined);

  final String label;
  final IconData icon;

  const ReportsCategory(this.label, this.icon);
}

class ReportsViewModel extends BaseViewModel {
  final ReportsService _reportsService;
  final SessionService _sessionService;
  final CustomerService? _customerService;
  final VendorService? _vendorService;
  final ProductService? _productService;
  final MastersService? _mastersService;
  final CashBankService? _cashBankService;

  ReportsViewModel({
    ReportsService? reportsService,
    SessionService? sessionService,
    CustomerService? customerService,
    VendorService? vendorService,
    ProductService? productService,
    MastersService? mastersService,
    CashBankService? cashBankService,
  })  : _reportsService = reportsService ?? locator<ReportsService>(),
        _sessionService = sessionService ?? locator<SessionService>(),
        _customerService = customerService ??
            (locator.isRegistered<CustomerService>()
                ? locator<CustomerService>()
                : null),
        _vendorService = vendorService ??
            (locator.isRegistered<VendorService>()
                ? locator<VendorService>()
                : null),
        _productService = productService ??
            (locator.isRegistered<ProductService>()
                ? locator<ProductService>()
                : null),
        _mastersService = mastersService ??
            (locator.isRegistered<MastersService>()
                ? locator<MastersService>()
                : null),
        _cashBankService = cashBankService ??
            (locator.isRegistered<CashBankService>()
                ? locator<CashBankService>()
                : null);

  ReportsCategory _category = ReportsCategory.overview;
  int _subTabIndex = 0;
  ReportFilterQuery _filter = const ReportFilterQuery();
  bool _isLoading = false;
  String? _errorMessage;
  int _loadEpoch = 0;
  bool _lookupsLoaded = false;

  // Lookup options for filters
  List<ReportOptionItem<int>> customerOptions = const [];
  List<ReportOptionItem<int>> vendorOptions = const [];
  List<ReportOptionItem<int>> productOptions = const [];
  List<ReportOptionItem<int>> categoryOptions = const [];
  List<ReportOptionItem<int>> paymentMethodOptions = const [];
  List<ReportOptionItem<int>> financialAccountOptions = const [];

  // Overview
  ReportsOverviewModel overview = const ReportsOverviewModel();

  // Sales
  SalesSummaryModel salesSummary = const SalesSummaryModel();
  ReportPage<SalesRegisterRow>? salesRegister;
  ReportPage<SalesByCustomerRow>? salesByCustomer;
  ReportPage<SalesByProductRow>? salesByProduct;
  ReportPage<ReturnsRegisterRow>? salesReturns;
  SalesTaxSummaryModel salesTax = const SalesTaxSummaryModel();
  SalesCollectionsModel salesCollections = const SalesCollectionsModel();

  // Purchases
  PurchasesSummaryModel purchasesSummary = const PurchasesSummaryModel();
  ReportPage<PurchasesRegisterRow>? purchasesRegister;
  ReportPage<PurchasesByVendorRow>? purchasesByVendor;
  ReportPage<PurchasesByProductRow>? purchasesByProduct;
  ReportPage<ReturnsRegisterRow>? purchaseReturns;
  PurchasesTaxSummaryModel purchasesTax = const PurchasesTaxSummaryModel();

  // Inventory
  InventorySummaryModel inventorySummary = const InventorySummaryModel();
  ReportPage<InventoryStockRow>? inventoryStock;
  InventoryValuationModel inventoryValuation = const InventoryValuationModel();
  ReportPage<StockMovementReportRow>? inventoryMovements;
  ReportPage<InventoryStockRow>? inventoryLowStock;
  ReportPage<InventoryAdjustmentReportRow>? inventoryAdjustments;

  // Payments & Outstanding
  OutstandingReportModel customerOutstanding = const OutstandingReportModel();
  OutstandingReportModel vendorOutstanding = const OutstandingReportModel();
  ReportPage<PaymentRegisterRow>? paymentsRegister;
  ReportPage<PaymentAllocationReportRow>? paymentAllocations;
  ReportPage<UnallocatedAdvanceRow>? unallocatedAdvances;

  // Cash & Bank
  CashBankSummaryModel cashBankSummary = const CashBankSummaryModel();
  CashBankLedgerResult? cashBankBook;
  CashBankLedgerResult? cashBankLedger;

  // Expenses
  ExpenseSummaryReportModel expenseSummary = const ExpenseSummaryReportModel();
  ReportPage<ExpenseRegisterRow>? expenseRegister;
  ExpenseBreakdownModel expenseBreakdown = const ExpenseBreakdownModel();

  // Documents & Returns
  ReportPage<DeliveryChallanReportRow>? deliveryChallans;
  QuotationsReportModel quotationsReport = const QuotationsReportModel();
  ReturnsSummaryReportModel returnsSummary = const ReturnsSummaryReportModel();
  ReportPage<ReturnsRegisterRow>? returnsRegister;

  ReportsCategory get category => _category;
  int get subTabIndex => _subTabIndex;
  ReportFilterQuery get filter => _filter;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> init() async {
    await Future.wait([
      _loadLookups(),
      loadCurrentReport(),
    ]);
  }

  Future<void> onCompanyChanged() async {
    _loadEpoch++;
    _lookupsLoaded = false;
    customerOptions = const [];
    vendorOptions = const [];
    productOptions = const [];
    categoryOptions = const [];
    paymentMethodOptions = const [];
    financialAccountOptions = const [];
    _filter = const ReportFilterQuery();
    await Future.wait([
      _loadLookups(),
      loadCurrentReport(),
    ]);
  }

  void selectCategory(ReportsCategory next) {
    if (_category == next) return;
    _category = next;
    _subTabIndex = 0;
    _filter = ReportFilterQuery(
      dateFrom: _filter.dateFrom,
      dateTo: _filter.dateTo,
    );
    loadCurrentReport();
  }

  void selectSubTab(int index) {
    if (_subTabIndex == index) return;
    _subTabIndex = index;
    _filter = ReportFilterQuery(
      dateFrom: _filter.dateFrom,
      dateTo: _filter.dateTo,
      accountType: _category == ReportsCategory.cashBank
          ? (index == 2 ? 'bank' : 'cash')
          : null,
      returnType: _category == ReportsCategory.returns
          ? (index == 2 ? 'purchase' : 'sales')
          : null,
      settlementStatus:
          _category == ReportsCategory.returns && index == 3 ? 'pending' : null,
    );
    loadCurrentReport();
  }

  void applyFilter(ReportFilterQuery next) {
    _filter = next;
    loadCurrentReport();
  }

  void clearFilter() {
    _filter = ReportFilterQuery(
      accountType: _category == ReportsCategory.cashBank
          ? (_subTabIndex == 2 ? 'bank' : 'cash')
          : null,
      returnType: _category == ReportsCategory.returns
          ? (_subTabIndex == 2 ? 'purchase' : 'sales')
          : null,
      settlementStatus:
          _category == ReportsCategory.returns && _subTabIndex == 3
              ? 'pending'
              : null,
    );
    loadCurrentReport();
  }

  void changePage(int page) {
    _filter = _filter.copyWith(page: page);
    loadCurrentReport();
  }

  Future<void> _loadLookups() async {
    if (_lookupsLoaded) return;
    _lookupsLoaded = true;
    final companyId = _sessionService.activeCompany?.id;

    try {
      final cs = _customerService;
      if (cs != null) {
        final res = await cs.getCustomers(perPage: 100);
        if (_sessionService.activeCompany?.id != companyId) return;
        customerOptions = res.items
            .map((c) => ReportOptionItem(value: c.id, label: c.name))
            .toList();
      }
    } catch (_) {}

    try {
      final vs = _vendorService;
      if (vs != null) {
        final res = await vs.getVendors(perPage: 100);
        if (_sessionService.activeCompany?.id != companyId) return;
        vendorOptions = res.items
            .map((v) => ReportOptionItem(value: v.id, label: v.name))
            .toList();
      }
    } catch (_) {}

    try {
      final ps = _productService;
      if (ps != null) {
        final res = await ps.getProducts(perPage: 100);
        if (_sessionService.activeCompany?.id != companyId) return;
        productOptions = res.items
            .map((p) => ReportOptionItem(value: p.id, label: p.name))
            .toList();
      }
    } catch (_) {}

    try {
      final ms = _mastersService;
      if (ms != null) {
        final pms = await ms.getPaymentMethods(perPage: 100);
        final cats = await ms.getCategories(perPage: 100);
        if (_sessionService.activeCompany?.id != companyId) return;
        paymentMethodOptions = pms.items
            .map((m) => ReportOptionItem(value: m.id, label: m.name))
            .toList();
        categoryOptions = cats.items
            .map((c) => ReportOptionItem(value: c.id, label: c.name))
            .toList();
      }
    } catch (_) {}

    try {
      final cbs = _cashBankService;
      if (cbs != null) {
        final accs = await cbs.getAccounts(perPage: 100);
        if (_sessionService.activeCompany?.id != companyId) return;
        financialAccountOptions = accs.items
            .map((a) => ReportOptionItem(value: a.id, label: a.displayLabel))
            .toList();
      }
    } catch (_) {}

    notifyListeners();
  }

  Future<void> loadCurrentReport() async {
    final epoch = ++_loadEpoch;
    final companyId = _sessionService.activeCompany?.id;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      switch (_category) {
        case ReportsCategory.overview:
          final res = await _reportsService.getOverviewSummary(_filter);
          if (_isStale(epoch, companyId)) return;
          overview = res;
        case ReportsCategory.sales:
          await _loadSalesTab(epoch, companyId);
        case ReportsCategory.purchases:
          await _loadPurchasesTab(epoch, companyId);
        case ReportsCategory.inventory:
          await _loadInventoryTab(epoch, companyId);
        case ReportsCategory.payments:
          await _loadPaymentsTab(epoch, companyId);
        case ReportsCategory.cashBank:
          await _loadCashBankTab(epoch, companyId);
        case ReportsCategory.expenses:
          await _loadExpensesTab(epoch, companyId);
        case ReportsCategory.documents:
          await _loadDocumentsTab(epoch, companyId);
        case ReportsCategory.returns:
          await _loadReturnsTab(epoch, companyId);
      }
    } on ApiException catch (e) {
      if (_isStale(epoch, companyId)) return;
      _errorMessage = e.statusCode == 403
          ? 'You do not have permission to view Reports for this company.'
          : e.message;
    } catch (_) {
      if (_isStale(epoch, companyId)) return;
      _errorMessage = 'Failed to load report data. Please try again.';
    } finally {
      if (!_isStale(epoch, companyId)) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  bool _isStale(int epoch, int? companyId) =>
      epoch != _loadEpoch || _sessionService.activeCompany?.id != companyId;

  Future<void> _loadSalesTab(int epoch, int? companyId) async {
    switch (_subTabIndex) {
      case 0:
        final res = await _reportsService.getSalesSummary(_filter);
        if (_isStale(epoch, companyId)) return;
        salesSummary = res;
      case 1:
        final res = await _reportsService.getSalesRegister(_filter);
        if (_isStale(epoch, companyId)) return;
        salesRegister = res;
      case 2:
        final res = await _reportsService.getSalesByCustomer(_filter);
        if (_isStale(epoch, companyId)) return;
        salesByCustomer = res;
      case 3:
        final res = await _reportsService.getSalesByProduct(_filter);
        if (_isStale(epoch, companyId)) return;
        salesByProduct = res;
      case 4:
        final res = await _reportsService.getSalesReturns(_filter);
        if (_isStale(epoch, companyId)) return;
        salesReturns = res;
      case 5:
        final res = await _reportsService.getSalesTaxSummary(_filter);
        if (_isStale(epoch, companyId)) return;
        salesTax = res;
      case 6:
        final res = await _reportsService.getSalesCollections(_filter);
        if (_isStale(epoch, companyId)) return;
        salesCollections = res;
    }
  }

  Future<void> _loadPurchasesTab(int epoch, int? companyId) async {
    switch (_subTabIndex) {
      case 0:
        final res = await _reportsService.getPurchasesSummary(_filter);
        if (_isStale(epoch, companyId)) return;
        purchasesSummary = res;
      case 1:
        final res = await _reportsService.getPurchasesRegister(_filter);
        if (_isStale(epoch, companyId)) return;
        purchasesRegister = res;
      case 2:
        final res = await _reportsService.getPurchasesByVendor(_filter);
        if (_isStale(epoch, companyId)) return;
        purchasesByVendor = res;
      case 3:
        final res = await _reportsService.getPurchasesByProduct(_filter);
        if (_isStale(epoch, companyId)) return;
        purchasesByProduct = res;
      case 4:
        final res = await _reportsService.getPurchaseReturns(_filter);
        if (_isStale(epoch, companyId)) return;
        purchaseReturns = res;
      case 5:
        final res = await _reportsService.getPurchasesTaxSummary(_filter);
        if (_isStale(epoch, companyId)) return;
        purchasesTax = res;
    }
  }

  Future<void> _loadInventoryTab(int epoch, int? companyId) async {
    switch (_subTabIndex) {
      case 0:
        final res = await _reportsService.getInventorySummary();
        if (_isStale(epoch, companyId)) return;
        inventorySummary = res;
      case 1:
        final res = await _reportsService.getInventoryStock(_filter);
        if (_isStale(epoch, companyId)) return;
        inventoryStock = res;
      case 2:
        final res = await _reportsService.getInventoryValuation(_filter);
        if (_isStale(epoch, companyId)) return;
        inventoryValuation = res;
      case 3:
        final res = await _reportsService.getInventoryMovements(_filter);
        if (_isStale(epoch, companyId)) return;
        inventoryMovements = res;
      case 4:
        final res = await _reportsService.getInventoryLowStock(_filter);
        if (_isStale(epoch, companyId)) return;
        inventoryLowStock = res;
      case 5:
        final res = await _reportsService.getInventoryAdjustments(_filter);
        if (_isStale(epoch, companyId)) return;
        inventoryAdjustments = res;
    }
  }

  Future<void> _loadPaymentsTab(int epoch, int? companyId) async {
    switch (_subTabIndex) {
      case 0:
        final res = await _reportsService.getCustomerOutstanding(_filter);
        if (_isStale(epoch, companyId)) return;
        customerOutstanding = res;
      case 1:
        final res = await _reportsService.getVendorOutstanding(_filter);
        if (_isStale(epoch, companyId)) return;
        vendorOutstanding = res;
      case 2:
        final res = await _reportsService.getPaymentsRegister(_filter);
        if (_isStale(epoch, companyId)) return;
        paymentsRegister = res;
      case 3:
        final res = await _reportsService.getPaymentAllocations(_filter);
        if (_isStale(epoch, companyId)) return;
        paymentAllocations = res;
      case 4:
        final res = await _reportsService.getUnallocatedAdvances(_filter);
        if (_isStale(epoch, companyId)) return;
        unallocatedAdvances = res;
    }
  }

  Future<void> _loadCashBankTab(int epoch, int? companyId) async {
    switch (_subTabIndex) {
      case 0:
        final res = await _reportsService.getCashBankSummary(_filter);
        if (_isStale(epoch, companyId)) return;
        cashBankSummary = res;
      case 1:
        final res = await _reportsService.getCashBankBook(
          _filter.copyWith(accountType: 'cash'),
        );
        if (_isStale(epoch, companyId)) return;
        cashBankBook = res;
      case 2:
        final res = await _reportsService.getCashBankBook(
          _filter.copyWith(accountType: 'bank'),
        );
        if (_isStale(epoch, companyId)) return;
        cashBankBook = res;
      case 3:
        final selectedId = _filter.financialAccountId ??
            (financialAccountOptions.isNotEmpty
                ? financialAccountOptions.first.value
                : null);
        if (selectedId == null) {
          cashBankLedger = null;
          return;
        }
        final q = _filter.copyWith(financialAccountId: selectedId);
        _filter = q;
        final res = await _reportsService.getCashBankLedger(q);
        if (_isStale(epoch, companyId)) return;
        cashBankLedger = res;
    }
  }

  Future<void> _loadExpensesTab(int epoch, int? companyId) async {
    switch (_subTabIndex) {
      case 0:
        final res = await _reportsService.getExpensesSummary(_filter);
        if (_isStale(epoch, companyId)) return;
        expenseSummary = res;
      case 1:
        final res = await _reportsService.getExpensesRegister(_filter);
        if (_isStale(epoch, companyId)) return;
        expenseRegister = res;
      case 2:
        final res = await _reportsService.getExpensesByCategory(_filter);
        if (_isStale(epoch, companyId)) return;
        expenseBreakdown = res;
    }
  }

  Future<void> _loadDocumentsTab(int epoch, int? companyId) async {
    switch (_subTabIndex) {
      case 0:
        final res = await _reportsService.getDeliveryChallans(_filter);
        if (_isStale(epoch, companyId)) return;
        deliveryChallans = res;
      case 1:
        final res = await _reportsService.getQuotations(_filter);
        if (_isStale(epoch, companyId)) return;
        quotationsReport = res;
    }
  }

  Future<void> _loadReturnsTab(int epoch, int? companyId) async {
    switch (_subTabIndex) {
      case 0:
        final res = await _reportsService.getReturnsSummary(_filter);
        if (_isStale(epoch, companyId)) return;
        returnsSummary = res;
      case 1:
        final res = await _reportsService.getReturnsRegister(
          _filter.copyWith(returnType: 'sales'),
        );
        if (_isStale(epoch, companyId)) return;
        returnsRegister = res;
      case 2:
        final res = await _reportsService.getReturnsRegister(
          _filter.copyWith(returnType: 'purchase'),
        );
        if (_isStale(epoch, companyId)) return;
        returnsRegister = res;
      case 3:
        final res = await _reportsService.getReturnsRegister(
          _filter.copyWith(settlementStatus: 'pending'),
        );
        if (_isStale(epoch, companyId)) return;
        returnsRegister = res;
    }
  }

  String get currentReportKey {
    switch (_category) {
      case ReportsCategory.overview:
        return 'overview';
      case ReportsCategory.sales:
        const keys = [
          'sales.summary',
          'sales.register',
          'sales.by-customer',
          'sales.by-product',
          'sales.returns',
          'sales.tax',
          'sales.collections',
        ];
        return keys[_subTabIndex.clamp(0, keys.length - 1)];
      case ReportsCategory.purchases:
        const keys = [
          'purchases.summary',
          'purchases.register',
          'purchases.by-vendor',
          'purchases.by-product',
          'purchases.returns',
          'purchases.tax',
        ];
        return keys[_subTabIndex.clamp(0, keys.length - 1)];
      case ReportsCategory.inventory:
        const keys = [
          'inventory.summary',
          'inventory.stock',
          'inventory.valuation',
          'inventory.movements',
          'inventory.low-stock',
          'inventory.adjustments',
        ];
        return keys[_subTabIndex.clamp(0, keys.length - 1)];
      case ReportsCategory.payments:
        const keys = [
          'payments.customer-outstanding',
          'payments.vendor-outstanding',
          'payments.collections',
          'payments.allocations',
          'payments.unallocated',
        ];
        return keys[_subTabIndex.clamp(0, keys.length - 1)];
      case ReportsCategory.cashBank:
        const keys = [
          'cash-bank.summary',
          'cash-bank.cash-book',
          'cash-bank.bank-book',
          'cash-bank.ledger',
        ];
        return keys[_subTabIndex.clamp(0, keys.length - 1)];
      case ReportsCategory.expenses:
        const keys = [
          'expenses.summary',
          'expenses.register',
          'expenses.by-category',
        ];
        return keys[_subTabIndex.clamp(0, keys.length - 1)];
      case ReportsCategory.documents:
        const keys = [
          'documents.challans',
          'documents.quotations',
        ];
        return keys[_subTabIndex.clamp(0, keys.length - 1)];
      case ReportsCategory.returns:
        const keys = [
          'returns.summary',
          'returns.register',
          'returns.register',
          'returns.register',
        ];
        return keys[_subTabIndex.clamp(0, keys.length - 1)];
    }
  }

  ReportFilterQuery get _effectiveExportFilter {
    if (_category == ReportsCategory.cashBank) {
      if (_subTabIndex == 1) return _filter.copyWith(accountType: 'cash');
      if (_subTabIndex == 2) return _filter.copyWith(accountType: 'bank');
    }
    if (_category == ReportsCategory.returns) {
      if (_subTabIndex == 1) return _filter.copyWith(returnType: 'sales');
      if (_subTabIndex == 2) return _filter.copyWith(returnType: 'purchase');
      if (_subTabIndex == 3) {
        return _filter.copyWith(settlementStatus: 'pending');
      }
    }
    return _filter;
  }

  Future<Map<String, String>> getExportUrls() {
    return _reportsService.getExportUrls(
      report: currentReportKey,
      filter: _effectiveExportFilter,
    );
  }
}
