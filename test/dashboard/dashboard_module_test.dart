import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/app/app.router.dart';
import 'package:dockrent_app/core/config/app_config.dart';
import 'package:dockrent_app/core/network/api_client.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/core/storage/preferences_service.dart';
import 'package:dockrent_app/models/auth/user_model.dart';
import 'package:dockrent_app/models/company/company_membership_model.dart';
import 'package:dockrent_app/models/company/company_model.dart';
import 'package:dockrent_app/models/company/role_model.dart';
import 'package:dockrent_app/services/session_service.dart';
import 'package:dockrent_app/services/theme_service.dart';
import 'package:dockrent_app/ui/common/app_theme.dart';
import 'package:dockrent_app/ui/views/dashboard/dashboard_view.dart';
import 'package:dockrent_app/ui/views/dashboard/dashboard_viewmodel.dart';
import 'package:dockrent_app/ui/views/dashboard/models/dashboard_models.dart';
import 'package:dockrent_app/ui/views/dashboard/services/dashboard_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stacked_services/stacked_services.dart';

class _SpyNavigationService extends Mock implements NavigationService {
  String? lastReplacedRoute;

  @override
  Future<T?>? replaceWith<T>(
    String routeName, {
    dynamic arguments,
    int? id,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    RouteTransitionsBuilder? transition,
  }) {
    lastReplacedRoute = routeName;
    return Future<T?>.value(null);
  }
}

class _FakeSessionService extends Mock implements SessionService {
  int companyId = 1;

  @override
  UserModel? get currentUser =>
      const UserModel(id: 1, name: 'Admin User', email: 'admin@test.com');

  @override
  CompanyModel? get activeCompany => CompanyModel(
        id: companyId,
        name: 'DockRent $companyId',
        slug: 'dockrent-$companyId',
      );

  @override
  List<CompanyMembershipModel> get companies => [
        CompanyMembershipModel(
          membershipId: 1,
          company: activeCompany!,
          role: const RoleModel(
            id: 1,
            name: 'Owner',
            slug: 'company_owner',
            isSystem: true,
          ),
        ),
      ];
}

class _StubHttpAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;

  _StubHttpAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Map<String, dynamic> body, {int status = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

class _StubDashboardService extends DashboardService {
  _StubDashboardService()
      : super(
          apiClient: ApiClient(
            tokenProvider: () async => 'test-token',
            companyIdProvider: () async => 1,
          ),
        );

  Future<DashboardOverviewModel> Function()? onOverview;
  Future<DashboardTrendChartModel> Function(String?, String?, String?)?
      onSalesChart;

  @override
  Future<DashboardOverviewModel> getOverview() async {
    if (onOverview != null) return onOverview!();
    return const DashboardOverviewModel(
      todayDate: '2026-11-30',
      todaySales: '800.00',
      todayGrossSales: '1000.00',
      todayPurchase: '500.00',
      todayGrossPurchase: '600.00',
      todayCollections: '400.00',
      todayExpenses: '120.00',
      currentCustomerOutstanding: '600.00',
      currentVendorOutstanding: '600.00',
      outstandingBasis: 'current',
      totalActiveCustomers: 12,
      totalActiveVendors: 8,
      totalActiveProducts: 35,
      lowStockProductCount: 2,
      outOfStockProductCount: 1,
      pendingQuotations: 3,
      draftInvoices: 1,
      draftPurchases: 2,
      pendingSalesReturnSettlements: 1,
      pendingPurchaseReturnSettlements: 0,
    );
  }

  @override
  Future<DashboardTrendChartModel> getSalesChart({
    String? period,
    String? dateFrom,
    String? dateTo,
  }) async {
    if (onSalesChart != null) {
      return onSalesChart!(period, dateFrom, dateTo);
    }
    return const DashboardTrendChartModel(
      period: 'month',
      groupBy: 'day',
      dateFrom: '2026-11-29',
      dateTo: '2026-11-30',
      dateConvention: 'Gross sales by invoice_date; returns by return_date.',
      series: [
        DashboardTrendPoint(
          bucket: '2026-11-29',
          label: 'Nov 29',
          count: 1,
          returnCount: 0,
          grossValue: 400,
          returnsTotal: 0,
          netValue: 400,
        ),
        DashboardTrendPoint(
          bucket: '2026-11-30',
          label: 'Nov 30',
          count: 2,
          returnCount: 1,
          grossValue: 1000,
          returnsTotal: 200,
          netValue: 800,
        ),
      ],
    );
  }

  @override
  Future<DashboardTrendChartModel> getPurchaseChart({
    String? period,
    String? dateFrom,
    String? dateTo,
  }) async {
    return const DashboardTrendChartModel(
      period: 'month',
      groupBy: 'day',
      dateFrom: '2026-11-29',
      dateTo: '2026-11-30',
      series: [
        DashboardTrendPoint(
          bucket: '2026-11-30',
          label: 'Nov 30',
          count: 1,
          returnCount: 1,
          grossValue: 600,
          returnsTotal: 100,
          netValue: 500,
        ),
      ],
    );
  }

  @override
  Future<CashFlowChartModel> getCashFlowChart({
    String? period,
    String? dateFrom,
    String? dateTo,
  }) async {
    return const CashFlowChartModel(
      period: 'month',
      groupBy: 'day',
      dateFrom: '2026-11-29',
      dateTo: '2026-11-30',
      basisNote: 'Sourced from Cash & Bank ledger; transfers excluded.',
      series: [
        CashFlowPoint(
          bucket: '2026-11-30',
          label: 'Nov 30',
          receipts: 400,
          payments: 120,
          netCashFlow: 280,
        ),
      ],
    );
  }

  @override
  Future<List<TopProductItem>> getTopSellingProducts({
    String? period,
    String? dateFrom,
    String? dateTo,
    int limit = 5,
  }) async =>
      const [
        TopProductItem(
          productId: 1,
          productCode: 'PRD-A',
          description: 'Anchor Rope',
          netQuantity: '4.000',
          netSales: '800.00',
        ),
      ];

  @override
  Future<List<TopCustomerItem>> getTopCustomers({
    String? period,
    String? dateFrom,
    String? dateTo,
    int limit = 5,
  }) async =>
      const [
        TopCustomerItem(
          customerId: 1,
          customerName: 'Harbor Client',
          invoiceCount: 2,
          netSales: '800.00',
        ),
      ];

  @override
  Future<List<TopVendorItem>> getTopVendors({
    String? period,
    String? dateFrom,
    String? dateTo,
    int limit = 5,
  }) async =>
      const [
        TopVendorItem(
          vendorId: 1,
          vendorCode: 'VEND-1',
          vendorName: 'Marine Supplier',
          purchaseCount: 1,
          netPurchases: '500.00',
        ),
      ];

  @override
  Future<List<LowStockItem>> getLowStock({int perPage = 5}) async => const [
        LowStockItem(
          productId: 1,
          productCode: 'PRD-A',
          name: 'Anchor Rope',
          currentStock: '3.000',
          minimumStock: '5.000',
          stockStatus: 'low_stock',
          hasCostBasis: true,
        ),
      ];

  @override
  Future<List<RecentInvoiceItem>> getRecentInvoices({int perPage = 5}) async =>
      const [
        RecentInvoiceItem(
          id: 1,
          invoiceNumber: 'INV-001',
          customerName: 'Harbor Client',
          invoiceDate: '2026-11-30',
          status: 'issued',
          grandTotal: '1000.00',
          balanceAmount: '600.00',
        ),
      ];

  @override
  Future<List<RecentPurchaseItem>> getRecentPurchases(
          {int perPage = 5}) async =>
      const [];

  @override
  Future<List<RecentPaymentItem>> getRecentPayments({int perPage = 5}) async =>
      const [];

  @override
  Future<List<RecentExpenseItem>> getRecentExpenses({int perPage = 5}) async =>
      const [];

  @override
  Future<PendingActionsModel> getPendingActions() async =>
      const PendingActionsModel(
        counts: PendingActionCounts(
          draftInvoices: 1,
          draftPurchases: 2,
          pendingQuotations: 3,
        ),
        draftInvoices: [
          RecentInvoiceItem(
            id: 2,
            invoiceNumber: 'INV-DRAFT',
            customerName: 'Harbor Client',
            invoiceDate: '2026-11-30',
            status: 'draft',
            grandTotal: '500.00',
            balanceAmount: '500.00',
          ),
        ],
      );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeSessionService sessionService;
  late ThemeService themeService;
  late _SpyNavigationService navService;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await locator.reset();
    sessionService = _FakeSessionService();
    final prefs = PreferencesService();
    themeService = ThemeService(preferencesService: prefs);
    navService = _SpyNavigationService();
    locator.registerSingleton<SessionService>(sessionService);
    locator.registerSingleton<ThemeService>(themeService);
    locator.registerSingleton<NavigationService>(navService);
  });

  tearDown(() async {
    await locator.reset();
  });

  group('DashboardService API integration', () {
    test('calls all 13 dashboard endpoints and parses responses', () async {
      final called = <String>[];
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost/api/v1'));
      dio.httpClientAdapter = _StubHttpAdapter((options) async {
        called.add(options.path);
        final p = options.path;
        if (p == '/dashboard/overview') {
          return _jsonResponse({
            'success': true,
            'data': {
              'today_date': '2026-11-30',
              'today_sales': '800.00',
              'today_gross_sales': '1000.00',
              'today_purchase': '500.00',
              'today_gross_purchase': '600.00',
              'today_collections': '400.00',
              'today_expenses': '120.00',
              'current_customer_outstanding': '600.00',
              'current_vendor_outstanding': '300.00',
              'outstanding_basis': 'current',
            },
          });
        }
        if (p == '/dashboard/sales-chart') {
          return _jsonResponse({
            'success': true,
            'data': {
              'period': 'month',
              'group_by': 'day',
              'date_from': '2026-11-01',
              'date_to': '2026-11-30',
              'series': [
                {
                  'bucket': '2026-11-30',
                  'label': 'Nov 30',
                  'invoice_count': 1,
                  'return_count': 0,
                  'gross_sales': '1000.00',
                  'returns_total': '200.00',
                  'net_sales': '800.00',
                },
              ],
            },
          });
        }
        if (p == '/dashboard/purchase-chart') {
          return _jsonResponse({
            'success': true,
            'data': {
              'period': 'month',
              'group_by': 'day',
              'date_from': '2026-11-01',
              'date_to': '2026-11-30',
              'series': [],
            },
          });
        }
        if (p == '/dashboard/cash-flow-chart') {
          return _jsonResponse({
            'success': true,
            'data': {
              'period': 'month',
              'group_by': 'day',
              'date_from': '2026-11-01',
              'date_to': '2026-11-30',
              'basis_note': 'Cash & Bank ledger',
              'series': [
                {
                  'bucket': '2026-11-30',
                  'label': 'Nov 30',
                  'receipts': '400.00',
                  'payments': '120.00',
                  'net_cash_flow': '280.00',
                },
              ],
            },
          });
        }
        if (p == '/dashboard/pending-actions') {
          return _jsonResponse({
            'success': true,
            'data': {
              'counts': {'draft_invoices': 2},
              'draft_invoices': [],
              'draft_purchases': [],
              'pending_quotations': [],
              'low_stock_products': [],
            },
          });
        }
        return _jsonResponse({
          'success': true,
          'data': {'records': []},
        });
      });

      final api = ApiClient(
        config: AppConfig(),
        tokenProvider: () async => 'tok',
        companyIdProvider: () async => 1,
        dio: dio,
      );
      final svc = DashboardService(apiClient: api);

      final overview = await svc.getOverview();
      expect(overview.todaySales, '800.00');
      expect(overview.outstandingBasis, 'current');

      final sc = await svc.getSalesChart(period: 'month');
      expect(sc.series.first.netValue, 800.0);

      await svc.getPurchaseChart(period: 'month');
      final cf = await svc.getCashFlowChart(period: 'month');
      expect(cf.series.first.netCashFlow, 280.0);

      await svc.getTopSellingProducts();
      await svc.getTopCustomers();
      await svc.getTopVendors();
      await svc.getLowStock();
      await svc.getRecentInvoices();
      await svc.getRecentPurchases();
      await svc.getRecentPayments();
      await svc.getRecentExpenses();
      final pending = await svc.getPendingActions();
      expect(pending.counts.draftInvoices, 2);

      expect(called, hasLength(13));
    });
  });

  group('DashboardViewModel behavior', () {
    test(
        'handles date presets, stale company switch, 403 error, and navigation',
        () async {
      final stub = _StubDashboardService();
      final vm = DashboardViewModel(
        dashboardService: stub,
        sessionService: sessionService,
        navigationService: navService,
      );

      await vm.init();
      expect(vm.overview.todaySales, '800.00');

      String? capturedPeriod;
      stub.onSalesChart = (period, from, to) async {
        capturedPeriod = period;
        return const DashboardTrendChartModel();
      };
      await vm.selectPreset(DashboardDatePreset.week);
      expect(capturedPeriod, 'week');

      // Stale response after company switch is ignored
      final stale = Completer<DashboardOverviewModel>();
      stub.onOverview = () => stale.future;
      final loadFuture = vm.loadAll();

      sessionService.companyId = 2;
      stub.onOverview = () async => const DashboardOverviewModel(
            todaySales: '9999.00',
          );
      await vm.onCompanyChanged();
      expect(vm.overview.todaySales, '9999.00');

      stale.complete(const DashboardOverviewModel(todaySales: '1111.00'));
      await loadFuture;
      expect(vm.overview.todaySales, '9999.00');

      // 403 permission error
      stub.onOverview = () async => throw const ApiException(
            message: 'Forbidden',
            statusCode: 403,
          );
      await vm.loadAll();
      expect(
        vm.overviewError,
        'You do not have permission to view Dashboard for this company.',
      );

      // Navigation
      await vm.openModule('billing_pos');
      expect(navService.lastReplacedRoute, Routes.billingPosView);
      await vm.openModule('reports');
      expect(navService.lastReplacedRoute, Routes.reportsView);
    });
  });

  group('DashboardView UI & Responsive Layout', () {
    Widget buildApp(DashboardViewModel vm, Size size) {
      return MaterialApp(
        theme: AppTheme.lightTheme,
        home: MediaQuery(
          data: MediaQueryData(size: size),
          child: DashboardView(viewModel: vm),
        ),
      );
    }

    testWidgets(
        'renders KPIs, charts, insights, recent activity, and pending actions',
        (tester) async {
      tester.view.physicalSize = const Size(1366, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final vm = DashboardViewModel(
        dashboardService: _StubDashboardService(),
        sessionService: sessionService,
        navigationService: navService,
      );

      await tester.pumpWidget(buildApp(vm, const Size(1366, 900)));
      await tester.pumpAndSettle();

      expect(find.text("Today's Sales"), findsOneWidget);
      expect(find.text('₹800.00'), findsAtLeastNWidgets(1));
      expect(find.text('Sales Trend (Net vs Gross)'), findsOneWidget);
      expect(find.text('Purchase Trend (Net vs Gross)'), findsOneWidget);
      expect(find.text('Cash Flow (Receipts vs Payments)'), findsOneWidget);
      expect(find.text('Anchor Rope'), findsAtLeastNWidgets(1));
      expect(find.text('INV-001 • Harbor Client'), findsOneWidget);
      expect(find.text('Draft Invoices (1)'), findsOneWidget);

      await tester.tap(find.text('This Week'));
      await tester.pumpAndSettle();
      expect(vm.preset, DashboardDatePreset.week);
    });

    for (final width in [320.0, 375.0, 430.0, 768.0, 1024.0, 1366.0, 1920.0]) {
      testWidgets(
        'renders cleanly without overflow at ${width.toInt()}px width',
        (tester) async {
          tester.view.physicalSize = Size(width, 900);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          final vm = DashboardViewModel(
            dashboardService: _StubDashboardService(),
            sessionService: sessionService,
            navigationService: navService,
          );

          await tester.pumpWidget(buildApp(vm, Size(width, 900)));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
