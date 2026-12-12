import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_client.dart';
import 'package:dockrent_app/ui/views/dashboard/models/dashboard_models.dart';

class DashboardService {
  final ApiClient _apiClient;

  DashboardService({ApiClient? apiClient})
      : _apiClient = apiClient ?? locator<ApiClient>();

  Map<String, dynamic> _asMap(dynamic raw) =>
      raw is Map<String, dynamic> ? raw : const {};

  List<T> _parseRecords<T>(
    dynamic raw,
    T Function(Map<String, dynamic>) mapper,
  ) {
    final map = _asMap(raw);
    final list = map['records'] as List? ?? const [];
    return list.whereType<Map<String, dynamic>>().map(mapper).toList();
  }

  Map<String, dynamic> _rangeParams({
    String? period,
    String? dateFrom,
    String? dateTo,
    int? limit,
    int? perPage,
  }) {
    return <String, dynamic>{
      if (period != null && period.isNotEmpty) 'period': period,
      if (dateFrom != null && dateFrom.isNotEmpty) 'date_from': dateFrom,
      if (dateTo != null && dateTo.isNotEmpty) 'date_to': dateTo,
      if (limit != null) 'limit': limit,
      if (perPage != null) 'per_page': perPage,
    };
  }

  Future<DashboardOverviewModel> getOverview() async {
    final res = await _apiClient.get<DashboardOverviewModel>(
      '/dashboard/overview',
      dataParser: (raw) => DashboardOverviewModel.fromJson(_asMap(raw)),
    );
    return res.data ?? const DashboardOverviewModel();
  }

  Future<DashboardTrendChartModel> getSalesChart({
    String? period,
    String? dateFrom,
    String? dateTo,
  }) async {
    final res = await _apiClient.get<DashboardTrendChartModel>(
      '/dashboard/sales-chart',
      queryParameters: _rangeParams(
        period: period,
        dateFrom: dateFrom,
        dateTo: dateTo,
      ),
      dataParser: (raw) => DashboardTrendChartModel.fromSalesJson(_asMap(raw)),
    );
    return res.data ?? const DashboardTrendChartModel();
  }

  Future<DashboardTrendChartModel> getPurchaseChart({
    String? period,
    String? dateFrom,
    String? dateTo,
  }) async {
    final res = await _apiClient.get<DashboardTrendChartModel>(
      '/dashboard/purchase-chart',
      queryParameters: _rangeParams(
        period: period,
        dateFrom: dateFrom,
        dateTo: dateTo,
      ),
      dataParser: (raw) =>
          DashboardTrendChartModel.fromPurchaseJson(_asMap(raw)),
    );
    return res.data ?? const DashboardTrendChartModel();
  }

  Future<CashFlowChartModel> getCashFlowChart({
    String? period,
    String? dateFrom,
    String? dateTo,
  }) async {
    final res = await _apiClient.get<CashFlowChartModel>(
      '/dashboard/cash-flow-chart',
      queryParameters: _rangeParams(
        period: period,
        dateFrom: dateFrom,
        dateTo: dateTo,
      ),
      dataParser: (raw) => CashFlowChartModel.fromJson(_asMap(raw)),
    );
    return res.data ?? const CashFlowChartModel();
  }

  Future<List<TopProductItem>> getTopSellingProducts({
    String? period,
    String? dateFrom,
    String? dateTo,
    int limit = 5,
  }) async {
    final res = await _apiClient.get<List<TopProductItem>>(
      '/dashboard/top-selling-products',
      queryParameters: _rangeParams(
        period: period,
        dateFrom: dateFrom,
        dateTo: dateTo,
        limit: limit,
      ),
      dataParser: (raw) => _parseRecords(raw, TopProductItem.fromJson),
    );
    return res.data ?? const [];
  }

  Future<List<TopCustomerItem>> getTopCustomers({
    String? period,
    String? dateFrom,
    String? dateTo,
    int limit = 5,
  }) async {
    final res = await _apiClient.get<List<TopCustomerItem>>(
      '/dashboard/top-customers',
      queryParameters: _rangeParams(
        period: period,
        dateFrom: dateFrom,
        dateTo: dateTo,
        limit: limit,
      ),
      dataParser: (raw) => _parseRecords(raw, TopCustomerItem.fromJson),
    );
    return res.data ?? const [];
  }

  Future<List<TopVendorItem>> getTopVendors({
    String? period,
    String? dateFrom,
    String? dateTo,
    int limit = 5,
  }) async {
    final res = await _apiClient.get<List<TopVendorItem>>(
      '/dashboard/top-vendors',
      queryParameters: _rangeParams(
        period: period,
        dateFrom: dateFrom,
        dateTo: dateTo,
        limit: limit,
      ),
      dataParser: (raw) => _parseRecords(raw, TopVendorItem.fromJson),
    );
    return res.data ?? const [];
  }

  Future<List<LowStockItem>> getLowStock({int perPage = 5}) async {
    final res = await _apiClient.get<List<LowStockItem>>(
      '/dashboard/low-stock',
      queryParameters: {'per_page': perPage},
      dataParser: (raw) => _parseRecords(raw, LowStockItem.fromJson),
    );
    return res.data ?? const [];
  }

  Future<List<RecentInvoiceItem>> getRecentInvoices({int perPage = 5}) async {
    final res = await _apiClient.get<List<RecentInvoiceItem>>(
      '/dashboard/recent-invoices',
      queryParameters: {'per_page': perPage},
      dataParser: (raw) => _parseRecords(raw, RecentInvoiceItem.fromJson),
    );
    return res.data ?? const [];
  }

  Future<List<RecentPurchaseItem>> getRecentPurchases({int perPage = 5}) async {
    final res = await _apiClient.get<List<RecentPurchaseItem>>(
      '/dashboard/recent-purchases',
      queryParameters: {'per_page': perPage},
      dataParser: (raw) => _parseRecords(raw, RecentPurchaseItem.fromJson),
    );
    return res.data ?? const [];
  }

  Future<List<RecentPaymentItem>> getRecentPayments({int perPage = 5}) async {
    final res = await _apiClient.get<List<RecentPaymentItem>>(
      '/dashboard/recent-payments',
      queryParameters: {'per_page': perPage},
      dataParser: (raw) => _parseRecords(raw, RecentPaymentItem.fromJson),
    );
    return res.data ?? const [];
  }

  Future<List<RecentExpenseItem>> getRecentExpenses({int perPage = 5}) async {
    final res = await _apiClient.get<List<RecentExpenseItem>>(
      '/dashboard/recent-expenses',
      queryParameters: {'per_page': perPage},
      dataParser: (raw) => _parseRecords(raw, RecentExpenseItem.fromJson),
    );
    return res.data ?? const [];
  }

  Future<PendingActionsModel> getPendingActions() async {
    final res = await _apiClient.get<PendingActionsModel>(
      '/dashboard/pending-actions',
      dataParser: (raw) => PendingActionsModel.fromJson(_asMap(raw)),
    );
    return res.data ?? const PendingActionsModel();
  }
}
