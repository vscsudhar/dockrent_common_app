import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_client.dart';
import 'package:dockrent_app/ui/views/cash_bank/models/financial_account_model.dart';
import 'package:dockrent_app/ui/views/cash_bank/models/financial_transaction_model.dart';
import 'package:dockrent_app/ui/views/reports/models/report_models.dart';

class ReportsService {
  final ApiClient _apiClient;

  ReportsService({ApiClient? apiClient})
      : _apiClient = apiClient ?? locator<ApiClient>();

  Map<String, dynamic> _asMap(dynamic raw) =>
      raw is Map<String, dynamic> ? raw : const {};

  Future<ReportsOverviewModel> getOverviewSummary([
    ReportFilterQuery filter = const ReportFilterQuery(),
  ]) async {
    final res = await _apiClient.get<ReportsOverviewModel>(
      '/reports/summary',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) => ReportsOverviewModel.fromJson(_asMap(raw)),
    );
    return res.data ?? const ReportsOverviewModel();
  }

  // --- Sales ---
  Future<SalesSummaryModel> getSalesSummary([
    ReportFilterQuery filter = const ReportFilterQuery(),
  ]) async {
    final res = await _apiClient.get<SalesSummaryModel>(
      '/reports/sales/summary',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) => SalesSummaryModel.fromJson(_asMap(raw)),
    );
    return res.data ?? const SalesSummaryModel();
  }

  Future<ReportPage<SalesRegisterRow>> getSalesRegister(
    ReportFilterQuery filter,
  ) async {
    final res = await _apiClient.get<ReportPage<SalesRegisterRow>>(
      '/reports/sales/register',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) =>
          ReportPage.fromJson(_asMap(raw), SalesRegisterRow.fromJson),
    );
    return res.data!;
  }

  Future<ReportPage<SalesByCustomerRow>> getSalesByCustomer(
    ReportFilterQuery filter,
  ) async {
    final res = await _apiClient.get<ReportPage<SalesByCustomerRow>>(
      '/reports/sales/by-customer',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) =>
          ReportPage.fromJson(_asMap(raw), SalesByCustomerRow.fromJson),
    );
    return res.data!;
  }

  Future<ReportPage<SalesByProductRow>> getSalesByProduct(
    ReportFilterQuery filter,
  ) async {
    final res = await _apiClient.get<ReportPage<SalesByProductRow>>(
      '/reports/sales/by-product',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) =>
          ReportPage.fromJson(_asMap(raw), SalesByProductRow.fromJson),
    );
    return res.data!;
  }

  Future<ReportPage<ReturnsRegisterRow>> getSalesReturns(
    ReportFilterQuery filter,
  ) async {
    final res = await _apiClient.get<ReportPage<ReturnsRegisterRow>>(
      '/reports/sales/returns',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) =>
          ReportPage.fromJson(_asMap(raw), ReturnsRegisterRow.fromJson),
    );
    return res.data!;
  }

  Future<SalesTaxSummaryModel> getSalesTaxSummary([
    ReportFilterQuery filter = const ReportFilterQuery(),
  ]) async {
    final res = await _apiClient.get<SalesTaxSummaryModel>(
      '/reports/sales/tax',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) => SalesTaxSummaryModel.fromJson(_asMap(raw)),
    );
    return res.data ?? const SalesTaxSummaryModel();
  }

  Future<SalesCollectionsModel> getSalesCollections([
    ReportFilterQuery filter = const ReportFilterQuery(),
  ]) async {
    final res = await _apiClient.get<SalesCollectionsModel>(
      '/reports/sales/collections',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) => SalesCollectionsModel.fromJson(_asMap(raw)),
    );
    return res.data ?? const SalesCollectionsModel();
  }

  // --- Purchases ---
  Future<PurchasesSummaryModel> getPurchasesSummary([
    ReportFilterQuery filter = const ReportFilterQuery(),
  ]) async {
    final res = await _apiClient.get<PurchasesSummaryModel>(
      '/reports/purchases/summary',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) => PurchasesSummaryModel.fromJson(_asMap(raw)),
    );
    return res.data ?? const PurchasesSummaryModel();
  }

  Future<ReportPage<PurchasesRegisterRow>> getPurchasesRegister(
    ReportFilterQuery filter,
  ) async {
    final res = await _apiClient.get<ReportPage<PurchasesRegisterRow>>(
      '/reports/purchases/register',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) =>
          ReportPage.fromJson(_asMap(raw), PurchasesRegisterRow.fromJson),
    );
    return res.data!;
  }

  Future<ReportPage<PurchasesByVendorRow>> getPurchasesByVendor(
    ReportFilterQuery filter,
  ) async {
    final res = await _apiClient.get<ReportPage<PurchasesByVendorRow>>(
      '/reports/purchases/by-vendor',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) =>
          ReportPage.fromJson(_asMap(raw), PurchasesByVendorRow.fromJson),
    );
    return res.data!;
  }

  Future<ReportPage<PurchasesByProductRow>> getPurchasesByProduct(
    ReportFilterQuery filter,
  ) async {
    final res = await _apiClient.get<ReportPage<PurchasesByProductRow>>(
      '/reports/purchases/by-product',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) =>
          ReportPage.fromJson(_asMap(raw), PurchasesByProductRow.fromJson),
    );
    return res.data!;
  }

  Future<ReportPage<ReturnsRegisterRow>> getPurchaseReturns(
    ReportFilterQuery filter,
  ) async {
    final res = await _apiClient.get<ReportPage<ReturnsRegisterRow>>(
      '/reports/purchases/returns',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) =>
          ReportPage.fromJson(_asMap(raw), ReturnsRegisterRow.fromJson),
    );
    return res.data!;
  }

  Future<PurchasesTaxSummaryModel> getPurchasesTaxSummary([
    ReportFilterQuery filter = const ReportFilterQuery(),
  ]) async {
    final res = await _apiClient.get<PurchasesTaxSummaryModel>(
      '/reports/purchases/tax',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) => PurchasesTaxSummaryModel.fromJson(_asMap(raw)),
    );
    return res.data ?? const PurchasesTaxSummaryModel();
  }

  // --- Inventory ---
  Future<InventorySummaryModel> getInventorySummary() async {
    final res = await _apiClient.get<InventorySummaryModel>(
      '/reports/inventory/summary',
      dataParser: (raw) => InventorySummaryModel.fromJson(_asMap(raw)),
    );
    return res.data ?? const InventorySummaryModel();
  }

  Future<ReportPage<InventoryStockRow>> getInventoryStock(
    ReportFilterQuery filter,
  ) async {
    final res = await _apiClient.get<ReportPage<InventoryStockRow>>(
      '/reports/inventory/stock',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) =>
          ReportPage.fromJson(_asMap(raw), InventoryStockRow.fromJson),
    );
    return res.data!;
  }

  Future<InventoryValuationModel> getInventoryValuation(
    ReportFilterQuery filter,
  ) async {
    final res = await _apiClient.get<InventoryValuationModel>(
      '/reports/inventory/valuation',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) => InventoryValuationModel.fromJson(_asMap(raw)),
    );
    return res.data ?? const InventoryValuationModel();
  }

  Future<ReportPage<StockMovementReportRow>> getInventoryMovements(
    ReportFilterQuery filter,
  ) async {
    final res = await _apiClient.get<ReportPage<StockMovementReportRow>>(
      '/reports/inventory/movements',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) =>
          ReportPage.fromJson(_asMap(raw), StockMovementReportRow.fromJson),
    );
    return res.data!;
  }

  Future<ReportPage<InventoryStockRow>> getInventoryLowStock(
    ReportFilterQuery filter,
  ) async {
    final res = await _apiClient.get<ReportPage<InventoryStockRow>>(
      '/reports/inventory/low-stock',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) =>
          ReportPage.fromJson(_asMap(raw), InventoryStockRow.fromJson),
    );
    return res.data!;
  }

  Future<ReportPage<InventoryAdjustmentReportRow>> getInventoryAdjustments(
    ReportFilterQuery filter,
  ) async {
    final res = await _apiClient.get<ReportPage<InventoryAdjustmentReportRow>>(
      '/reports/inventory/adjustments',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) => ReportPage.fromJson(
          _asMap(raw), InventoryAdjustmentReportRow.fromJson),
    );
    return res.data!;
  }

  // --- Payments & Outstanding ---
  Future<OutstandingReportModel> getCustomerOutstanding([
    ReportFilterQuery filter = const ReportFilterQuery(),
  ]) async {
    final res = await _apiClient.get<OutstandingReportModel>(
      '/reports/payments/customer-outstanding',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) => OutstandingReportModel.fromCustomerJson(_asMap(raw)),
    );
    return res.data ?? const OutstandingReportModel();
  }

  Future<OutstandingReportModel> getVendorOutstanding([
    ReportFilterQuery filter = const ReportFilterQuery(),
  ]) async {
    final res = await _apiClient.get<OutstandingReportModel>(
      '/reports/payments/vendor-outstanding',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) => OutstandingReportModel.fromVendorJson(_asMap(raw)),
    );
    return res.data ?? const OutstandingReportModel();
  }

  Future<ReportPage<PaymentRegisterRow>> getPaymentsRegister(
    ReportFilterQuery filter,
  ) async {
    final res = await _apiClient.get<ReportPage<PaymentRegisterRow>>(
      '/reports/payments/collections',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) =>
          ReportPage.fromJson(_asMap(raw), PaymentRegisterRow.fromJson),
    );
    return res.data!;
  }

  Future<ReportPage<PaymentAllocationReportRow>> getPaymentAllocations(
    ReportFilterQuery filter,
  ) async {
    final res = await _apiClient.get<ReportPage<PaymentAllocationReportRow>>(
      '/reports/payments/allocations',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) =>
          ReportPage.fromJson(_asMap(raw), PaymentAllocationReportRow.fromJson),
    );
    return res.data!;
  }

  Future<ReportPage<UnallocatedAdvanceRow>> getUnallocatedAdvances(
    ReportFilterQuery filter,
  ) async {
    final res = await _apiClient.get<ReportPage<UnallocatedAdvanceRow>>(
      '/reports/payments/unallocated',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) =>
          ReportPage.fromJson(_asMap(raw), UnallocatedAdvanceRow.fromJson),
    );
    return res.data!;
  }

  // --- Cash & Bank ---
  Future<CashBankSummaryModel> getCashBankSummary([
    ReportFilterQuery filter = const ReportFilterQuery(),
  ]) async {
    final res = await _apiClient.get<CashBankSummaryModel>(
      '/reports/cash-bank/summary',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) => CashBankSummaryModel.fromJson(_asMap(raw)),
    );
    return res.data ?? const CashBankSummaryModel();
  }

  Future<CashBankLedgerResult> getCashBankBook(ReportFilterQuery filter) async {
    final res = await _apiClient.get<CashBankLedgerResult>(
      '/reports/cash-bank/book',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) => CashBankLedgerResult.fromJson(_asMap(raw)),
    );
    return res.data!;
  }

  Future<CashBankLedgerResult> getCashBankLedger(
    ReportFilterQuery filter,
  ) async {
    final res = await _apiClient.get<CashBankLedgerResult>(
      '/reports/cash-bank/ledger',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) => CashBankLedgerResult.fromJson(_asMap(raw)),
    );
    return res.data!;
  }

  // --- Expenses ---
  Future<ExpenseSummaryReportModel> getExpensesSummary([
    ReportFilterQuery filter = const ReportFilterQuery(),
  ]) async {
    final res = await _apiClient.get<ExpenseSummaryReportModel>(
      '/reports/expenses/summary',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) => ExpenseSummaryReportModel.fromJson(_asMap(raw)),
    );
    return res.data ?? const ExpenseSummaryReportModel();
  }

  Future<ReportPage<ExpenseRegisterRow>> getExpensesRegister(
    ReportFilterQuery filter,
  ) async {
    final res = await _apiClient.get<ReportPage<ExpenseRegisterRow>>(
      '/reports/expenses/register',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) =>
          ReportPage.fromJson(_asMap(raw), ExpenseRegisterRow.fromJson),
    );
    return res.data!;
  }

  Future<ExpenseBreakdownModel> getExpensesByCategory([
    ReportFilterQuery filter = const ReportFilterQuery(),
  ]) async {
    final res = await _apiClient.get<ExpenseBreakdownModel>(
      '/reports/expenses/by-category',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) => ExpenseBreakdownModel.fromJson(_asMap(raw)),
    );
    return res.data ?? const ExpenseBreakdownModel();
  }

  // --- Documents & Returns ---
  Future<ReportPage<DeliveryChallanReportRow>> getDeliveryChallans(
    ReportFilterQuery filter,
  ) async {
    final res = await _apiClient.get<ReportPage<DeliveryChallanReportRow>>(
      '/reports/documents/challans',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) =>
          ReportPage.fromJson(_asMap(raw), DeliveryChallanReportRow.fromJson),
    );
    return res.data!;
  }

  Future<QuotationsReportModel> getQuotations(
    ReportFilterQuery filter,
  ) async {
    final res = await _apiClient.get<QuotationsReportModel>(
      '/reports/documents/quotations',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) => QuotationsReportModel.fromJson(_asMap(raw)),
    );
    return res.data ?? const QuotationsReportModel();
  }

  Future<ReturnsSummaryReportModel> getReturnsSummary([
    ReportFilterQuery filter = const ReportFilterQuery(),
  ]) async {
    final res = await _apiClient.get<ReturnsSummaryReportModel>(
      '/reports/returns/summary',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) => ReturnsSummaryReportModel.fromJson(_asMap(raw)),
    );
    return res.data ?? const ReturnsSummaryReportModel();
  }

  Future<ReportPage<ReturnsRegisterRow>> getReturnsRegister(
    ReportFilterQuery filter,
  ) async {
    final res = await _apiClient.get<ReportPage<ReturnsRegisterRow>>(
      '/reports/returns/register',
      queryParameters: filter.toQueryParameters(),
      dataParser: (raw) =>
          ReportPage.fromJson(_asMap(raw), ReturnsRegisterRow.fromJson),
    );
    return res.data!;
  }

  Future<Map<String, String>> getExportUrls({
    required String report,
    ReportFilterQuery filter = const ReportFilterQuery(),
  }) async {
    final params = <String, dynamic>{
      ...filter.toQueryParameters(),
      'report': report,
    }
      ..remove('page')
      ..remove('per_page');

    final res = await _apiClient.get<Map<String, dynamic>>(
      '/reports/export-url',
      queryParameters: params,
      dataParser: (raw) => _asMap(raw),
    );
    final data = res.data ?? const <String, dynamic>{};
    return {
      'csv_url': (data['csv_url'] ?? '').toString(),
      'html_url': (data['html_url'] ?? '').toString(),
      'print_url': (data['print_url'] ?? '').toString(),
    };
  }
}
