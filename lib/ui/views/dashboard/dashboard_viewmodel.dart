import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/app/app.router.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/models/company/company_model.dart';
import 'package:dockrent_app/services/session_service.dart';
import 'package:dockrent_app/ui/views/dashboard/models/dashboard_models.dart';
import 'package:dockrent_app/ui/views/dashboard/services/dashboard_service.dart';
import 'package:stacked/stacked.dart';
import 'package:stacked_services/stacked_services.dart';

class DashboardViewModel extends BaseViewModel {
  final DashboardService _dashboardService;
  final SessionService _sessionService;
  final NavigationService _navigationService;

  DashboardViewModel({
    DashboardService? dashboardService,
    SessionService? sessionService,
    NavigationService? navigationService,
  })  : _dashboardService = dashboardService ?? locator<DashboardService>(),
        _sessionService = sessionService ?? locator<SessionService>(),
        _navigationService = navigationService ?? locator<NavigationService>();

  DashboardDatePreset _preset = DashboardDatePreset.month;
  String? _customDateFrom;
  String? _customDateTo;
  int _loadEpoch = 0;

  bool _isLoading = false;
  String? _overviewError;
  String? _chartsError;
  String? _insightsError;
  String? _recentError;
  String? _pendingError;

  DashboardOverviewModel overview = const DashboardOverviewModel();
  DashboardTrendChartModel salesChart = const DashboardTrendChartModel();
  DashboardTrendChartModel purchaseChart = const DashboardTrendChartModel();
  CashFlowChartModel cashFlowChart = const CashFlowChartModel();
  List<TopProductItem> topProducts = const [];
  List<TopCustomerItem> topCustomers = const [];
  List<TopVendorItem> topVendors = const [];
  List<LowStockItem> lowStock = const [];
  List<RecentInvoiceItem> recentInvoices = const [];
  List<RecentPurchaseItem> recentPurchases = const [];
  List<RecentPaymentItem> recentPayments = const [];
  List<RecentExpenseItem> recentExpenses = const [];
  PendingActionsModel pendingActions = const PendingActionsModel();

  DashboardDatePreset get preset => _preset;
  String? get customDateFrom => _customDateFrom;
  String? get customDateTo => _customDateTo;
  bool get isLoading => _isLoading;
  String? get overviewError => _overviewError;
  String? get chartsError => _chartsError;
  String? get insightsError => _insightsError;
  String? get recentError => _recentError;
  String? get pendingError => _pendingError;

  CompanyModel? get activeCompany => _sessionService.activeCompany;
  String get activeCompanyName =>
      _sessionService.activeCompany?.name ?? 'Active Company';
  String get userName => _sessionService.currentUser?.name ?? 'User';

  Future<void> init() async {
    await loadAll();
  }

  Future<void> onCompanyChanged() async {
    _loadEpoch++;
    await loadAll();
  }

  Future<void> selectPreset(DashboardDatePreset next) async {
    if (_preset == next && next != DashboardDatePreset.custom) return;
    _preset = next;
    if (next != DashboardDatePreset.custom) {
      _customDateFrom = null;
      _customDateTo = null;
    }
    await loadAll();
  }

  Future<void> setCustomDateRange(String from, String to) async {
    _preset = DashboardDatePreset.custom;
    _customDateFrom = from;
    _customDateTo = to;
    await loadAll();
  }

  (String?, String?, String?) _resolvedRangeParams() {
    final now = DateTime.now();
    switch (_preset) {
      case DashboardDatePreset.today:
        return ('today', null, null);
      case DashboardDatePreset.yesterday:
        final y = now.subtract(const Duration(days: 1));
        final d =
            '${y.year.toString().padLeft(4, '0')}-${y.month.toString().padLeft(2, '0')}-${y.day.toString().padLeft(2, '0')}';
        return ('custom', d, d);
      case DashboardDatePreset.week:
        return ('week', null, null);
      case DashboardDatePreset.month:
        return ('month', null, null);
      case DashboardDatePreset.custom:
        return ('custom', _customDateFrom, _customDateTo);
    }
  }

  bool _isStale(int epoch, int? companyId) =>
      epoch != _loadEpoch || _sessionService.activeCompany?.id != companyId;

  Future<void> loadAll() async {
    final epoch = ++_loadEpoch;
    final companyId = _sessionService.activeCompany?.id;
    _isLoading = true;
    _overviewError = null;
    _chartsError = null;
    _insightsError = null;
    _recentError = null;
    _pendingError = null;
    notifyListeners();

    final (period, dateFrom, dateTo) = _resolvedRangeParams();

    await Future.wait([
      _loadOverview(epoch, companyId),
      _loadCharts(epoch, companyId, period, dateFrom, dateTo),
      _loadInsights(epoch, companyId, period, dateFrom, dateTo),
      _loadRecent(epoch, companyId),
      _loadPending(epoch, companyId),
    ]);

    if (!_isStale(epoch, companyId)) {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadOverview(int epoch, int? companyId) async {
    try {
      final res = await _dashboardService.getOverview();
      if (_isStale(epoch, companyId)) return;
      overview = res;
    } on ApiException catch (e) {
      if (_isStale(epoch, companyId)) return;
      _overviewError = e.statusCode == 403
          ? 'You do not have permission to view Dashboard for this company.'
          : e.message;
    } catch (_) {
      if (_isStale(epoch, companyId)) return;
      _overviewError = 'Failed to load dashboard overview.';
    }
  }

  Future<void> _loadCharts(
    int epoch,
    int? companyId,
    String? period,
    String? dateFrom,
    String? dateTo,
  ) async {
    try {
      final results = await Future.wait([
        _dashboardService.getSalesChart(
          period: period,
          dateFrom: dateFrom,
          dateTo: dateTo,
        ),
        _dashboardService.getPurchaseChart(
          period: period,
          dateFrom: dateFrom,
          dateTo: dateTo,
        ),
        _dashboardService.getCashFlowChart(
          period: period,
          dateFrom: dateFrom,
          dateTo: dateTo,
        ),
      ]);
      if (_isStale(epoch, companyId)) return;
      salesChart = results[0] as DashboardTrendChartModel;
      purchaseChart = results[1] as DashboardTrendChartModel;
      cashFlowChart = results[2] as CashFlowChartModel;
    } on ApiException catch (e) {
      if (_isStale(epoch, companyId)) return;
      _chartsError = e.message;
    } catch (_) {
      if (_isStale(epoch, companyId)) return;
      _chartsError = 'Failed to load dashboard charts.';
    }
  }

  Future<void> _loadInsights(
    int epoch,
    int? companyId,
    String? period,
    String? dateFrom,
    String? dateTo,
  ) async {
    try {
      final results = await Future.wait([
        _dashboardService.getTopSellingProducts(
          period: period,
          dateFrom: dateFrom,
          dateTo: dateTo,
        ),
        _dashboardService.getTopCustomers(
          period: period,
          dateFrom: dateFrom,
          dateTo: dateTo,
        ),
        _dashboardService.getTopVendors(
          period: period,
          dateFrom: dateFrom,
          dateTo: dateTo,
        ),
        _dashboardService.getLowStock(),
      ]);
      if (_isStale(epoch, companyId)) return;
      topProducts = results[0] as List<TopProductItem>;
      topCustomers = results[1] as List<TopCustomerItem>;
      topVendors = results[2] as List<TopVendorItem>;
      lowStock = results[3] as List<LowStockItem>;
    } on ApiException catch (e) {
      if (_isStale(epoch, companyId)) return;
      _insightsError = e.message;
    } catch (_) {
      if (_isStale(epoch, companyId)) return;
      _insightsError = 'Failed to load business insights.';
    }
  }

  Future<void> _loadRecent(int epoch, int? companyId) async {
    try {
      final results = await Future.wait([
        _dashboardService.getRecentInvoices(),
        _dashboardService.getRecentPurchases(),
        _dashboardService.getRecentPayments(),
        _dashboardService.getRecentExpenses(),
      ]);
      if (_isStale(epoch, companyId)) return;
      recentInvoices = results[0] as List<RecentInvoiceItem>;
      recentPurchases = results[1] as List<RecentPurchaseItem>;
      recentPayments = results[2] as List<RecentPaymentItem>;
      recentExpenses = results[3] as List<RecentExpenseItem>;
    } on ApiException catch (e) {
      if (_isStale(epoch, companyId)) return;
      _recentError = e.message;
    } catch (_) {
      if (_isStale(epoch, companyId)) return;
      _recentError = 'Failed to load recent activity.';
    }
  }

  Future<void> _loadPending(int epoch, int? companyId) async {
    try {
      final res = await _dashboardService.getPendingActions();
      if (_isStale(epoch, companyId)) return;
      pendingActions = res;
    } on ApiException catch (e) {
      if (_isStale(epoch, companyId)) return;
      _pendingError = e.message;
    } catch (_) {
      if (_isStale(epoch, companyId)) return;
      _pendingError = 'Failed to load pending actions.';
    }
  }

  Future<void> openModule(String key) async {
    switch (key) {
      case 'billing_pos':
        await _navigationService.replaceWithBillingPosView();
      case 'purchase':
        await _navigationService.replaceWithPurchaseView();
      case 'payment_management':
        await _navigationService.replaceWithPaymentManagementView();
      case 'expense':
        await _navigationService.replaceWithExpenseView();
      case 'quotation':
        await _navigationService.replaceWithQuotationView();
      case 'inventory_management':
        await _navigationService.replaceWithInventoryView();
      case 'returns_management':
        await _navigationService.replaceWithReturnsManagementView();
      case 'customer':
        await _navigationService.replaceWithCustomersView();
      case 'vendor':
        await _navigationService.replaceWithVendorsView();
      case 'products':
        await _navigationService.replaceWithProductsView();
      case 'reports':
        await _navigationService.replaceWithReportsView();
    }
  }
}
