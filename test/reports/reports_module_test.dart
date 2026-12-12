import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/config/app_config.dart';
import 'package:dockrent_app/core/network/api_client.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/core/network/api_response.dart';
import 'package:dockrent_app/core/storage/preferences_service.dart';
import 'package:dockrent_app/models/auth/user_model.dart';
import 'package:dockrent_app/models/company/company_membership_model.dart';
import 'package:dockrent_app/models/company/company_model.dart';
import 'package:dockrent_app/models/company/role_model.dart';
import 'package:dockrent_app/services/session_service.dart';
import 'package:dockrent_app/services/theme_service.dart';
import 'package:dockrent_app/ui/common/app_theme.dart';
import 'package:dockrent_app/ui/views/cash_bank/models/financial_account_model.dart';
import 'package:dockrent_app/ui/views/cash_bank/models/financial_transaction_model.dart';
import 'package:dockrent_app/ui/views/reports/models/report_models.dart';
import 'package:dockrent_app/ui/views/reports/reports_view.dart';
import 'package:dockrent_app/ui/views/reports/reports_viewmodel.dart';
import 'package:dockrent_app/ui/views/reports/services/reports_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stacked_services/stacked_services.dart';

class _MockNavigationService extends Mock implements NavigationService {}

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

class _StubReportsService extends ReportsService {
  _StubReportsService()
      : super(
          apiClient: ApiClient(
            tokenProvider: () async => 'test-token',
            companyIdProvider: () async => 1,
          ),
        );

  Future<ReportsOverviewModel> Function(ReportFilterQuery)? onOverview;
  Future<InventoryValuationModel> Function(ReportFilterQuery)? onValuation;
  Future<OutstandingReportModel> Function(ReportFilterQuery)?
      onCustomerOutstanding;
  Future<ReportPage<PaymentRegisterRow>> Function(ReportFilterQuery)?
      onPaymentsRegister;
  Future<ReportPage<ReturnsRegisterRow>> Function(ReportFilterQuery)?
      onReturnsRegister;
  Future<ReportPage<SalesRegisterRow>> Function(ReportFilterQuery)?
      onSalesRegister;

  @override
  Future<ReportsOverviewModel> getOverviewSummary([
    ReportFilterQuery filter = const ReportFilterQuery(),
  ]) async {
    if (onOverview != null) return onOverview!(filter);
    return const ReportsOverviewModel(
      sales: SalesSummaryModel(
        invoiceCount: 3,
        grossSales: '1500.00',
        netSales: '1400.00',
      ),
      purchases: PurchasesSummaryModel(
        purchaseCount: 2,
        grossPurchases: '800.00',
        netPurchases: '750.00',
      ),
      inventory: InventorySummaryModel(
        totalTrackedProducts: 5,
        lowStockCount: 1,
        inventoryValuation: '2400.00',
      ),
      expenseTotal: '300.00',
      expenseCount: 2,
      cashBalance: '500.00',
      bankBalance: '1200.00',
      totalCashBankBalance: '1700.00',
      returns: ReturnsSummaryReportModel(
        salesReturnTotal: '100.00',
        purchaseReturnTotal: '50.00',
      ),
    );
  }

  @override
  Future<ReportPage<SalesRegisterRow>> getSalesRegister(
    ReportFilterQuery filter,
  ) async {
    if (onSalesRegister != null) return onSalesRegister!(filter);
    return const ReportPage(records: [], meta: ApiMetaPlaceholder.empty);
  }

  @override
  Future<InventoryValuationModel> getInventoryValuation(
    ReportFilterQuery filter,
  ) async {
    if (onValuation != null) return onValuation!(filter);
    return const InventoryValuationModel(
      totalValuation: '300.00',
      productsWithoutCostBasisCount: 1,
      records: [
        InventoryStockRow(
          productId: 1,
          productCode: 'P-001',
          name: 'Costed Item',
          currentStock: '3.000',
          minimumStock: '1.000',
          stockStatus: 'in_stock',
          purchasePrice: '100.00',
          hasCostBasis: true,
          stockValue: '300.00',
        ),
        InventoryStockRow(
          productId: 2,
          productCode: 'P-002',
          name: 'Missing Cost Item',
          currentStock: '4.000',
          minimumStock: '0.000',
          stockStatus: 'in_stock',
          purchasePrice: null,
          hasCostBasis: false,
          stockValue: null,
        ),
      ],
    );
  }

  @override
  Future<OutstandingReportModel> getCustomerOutstanding([
    ReportFilterQuery filter = const ReportFilterQuery(),
  ]) async {
    if (onCustomerOutstanding != null) return onCustomerOutstanding!(filter);
    return const OutstandingReportModel(
      balanceBasis: 'current',
      dateFiltersApplied: false,
      note:
          'Outstanding balances reflect current live balances across all posted documents and active payments, not historical point-in-time balances.',
      totalBalance: '1012.50',
      totalUnallocated: '0.00',
      rows: [
        OutstandingPartyRow(
          partyId: 10,
          partyCode: 'CUST-10',
          name: 'Harbor Client',
          billedTotal: '1012.50',
          paidTotal: '0.00',
          balance: '1012.50',
          unallocated: '0.00',
        ),
      ],
    );
  }

  @override
  Future<ReportPage<PaymentRegisterRow>> getPaymentsRegister(
    ReportFilterQuery filter,
  ) async {
    if (onPaymentsRegister != null) return onPaymentsRegister!(filter);
    return const ReportPage(
      records: [
        PaymentRegisterRow(
          id: 5,
          paymentNumber: 'PAY-0005',
          partyType: 'customer',
          partyName: 'Harbor Client',
          paymentType: 'receipt',
          paymentDate: '2026-11-12',
          totalAmount: '200.00',
          allocatedAmount: '0.00',
          unallocatedAmount: '0.00',
          status: 'reversed',
          reversedAt: '2026-11-12T10:00:00Z',
        ),
      ],
      meta: ApiMetaPlaceholder.single,
    );
  }

  @override
  Future<ReportPage<ReturnsRegisterRow>> getReturnsRegister(
    ReportFilterQuery filter,
  ) async {
    if (onReturnsRegister != null) return onReturnsRegister!(filter);
    return const ReportPage(
      records: [
        ReturnsRegisterRow(
          id: 9,
          returnType: 'sales',
          returnNumber: 'SR-0009',
          sourceNumber: 'INV-0001',
          partyName: 'Harbor Client',
          returnDate: '2026-11-15',
          status: 'processed',
          settlementStatus: 'pending',
          subtotal: '100.00',
          taxAmount: '18.00',
          totalAmount: '118.00',
        ),
      ],
      meta: ApiMetaPlaceholder.single,
    );
  }

  @override
  Future<CashBankSummaryModel> getCashBankSummary([
    ReportFilterQuery filter = const ReportFilterQuery(),
  ]) async =>
      const CashBankSummaryModel();

  @override
  Future<CashBankLedgerResult> getCashBankBook(
          ReportFilterQuery filter) async =>
      const CashBankLedgerResult(
        summary: CashBankLedgerSummary(),
        entries: [],
        meta: ApiMetaPlaceholder.empty,
      );
}

class ApiMetaPlaceholder {
  static const empty =
      ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 0);
  static const single =
      ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeSessionService sessionService;
  late ThemeService themeService;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await locator.reset();
    sessionService = _FakeSessionService();
    final prefs = PreferencesService();
    themeService = ThemeService(preferencesService: prefs);
    locator.registerSingleton<SessionService>(sessionService);
    locator.registerSingleton<ThemeService>(themeService);
    locator.registerSingleton<NavigationService>(_MockNavigationService());
  });

  tearDown(() async {
    await locator.reset();
  });

  group('ReportsService API contract', () {
    test('calls all report endpoints and parses responses accurately',
        () async {
      final calledPaths = <String>[];
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost/api/v1'));
      dio.httpClientAdapter = _StubHttpAdapter((options) async {
        calledPaths.add(options.path);
        final p = options.path;
        if (p == '/reports/summary') {
          return _jsonResponse({
            'success': true,
            'data': {
              'sales': {
                'invoice_count': 2,
                'gross_sales': '500.00',
                'net_sales': '450.00'
              },
              'purchases': {
                'purchase_count': 1,
                'gross_purchases': '200.00',
                'net_purchases': '200.00'
              },
              'inventory': {
                'total_tracked_products': 3,
                'inventory_valuation': '600.00'
              },
              'expenses': {
                'total_amount': '50.00',
                'tax_amount': '0.00',
                'expense_count': 1
              },
              'cash_bank': {
                'total_cash_balance': '100.00',
                'total_bank_balance': '200.00',
                'total_balance': '300.00',
                'active_account_count': 2
              },
              'returns': {
                'sales_returns': {
                  'processed_count': 1,
                  'processed_total': '50.00'
                },
                'purchase_returns': {
                  'processed_count': 0,
                  'processed_total': '0.00'
                }
              },
            },
          });
        }
        if (p == '/reports/inventory/valuation') {
          return _jsonResponse({
            'success': true,
            'data': {
              'cost_basis': 'product_purchase_price',
              'total_valuation': '300.00',
              'products_without_cost_basis_count': 1,
              'records': [
                {
                  'product_id': 1,
                  'product_code': 'P1',
                  'name': 'Zero Cost',
                  'current_stock': '5.000',
                  'minimum_stock': '0.000',
                  'stock_status': 'in_stock',
                  'purchase_price': null,
                  'has_cost_basis': false,
                  'stock_value': null,
                },
              ],
              'meta': {
                'current_page': 1,
                'last_page': 1,
                'per_page': 15,
                'total': 1
              },
            },
          });
        }
        if (p == '/reports/payments/customer-outstanding') {
          return _jsonResponse({
            'success': true,
            'data': {
              'balance_basis': 'current',
              'date_filters_applied': false,
              'note': 'Current balance note',
              'total_outstanding': '120.00',
              'total_unallocated_credits': '10.00',
              'rows': [],
            },
          });
        }
        if (p == '/reports/cash-bank/book') {
          return _jsonResponse({
            'success': true,
            'data': {
              'summary': {
                'opening_balance': '0.00',
                'total_debit': '100.00',
                'total_credit': '20.00',
                'closing_balance': '80.00'
              },
              'entries': [],
              'meta': {
                'current_page': 1,
                'last_page': 1,
                'per_page': 15,
                'total': 0
              },
            },
          });
        }
        return _jsonResponse({
          'success': true,
          'data': {
            'records': [],
            'meta': {
              'current_page': 1,
              'last_page': 1,
              'per_page': 15,
              'total': 0
            },
          },
        });
      });

      final api = ApiClient(
        config: AppConfig(),
        tokenProvider: () async => 'test-token',
        companyIdProvider: () async => 1,
        dio: dio,
      );
      final service = ReportsService(apiClient: api);

      final overview = await service.getOverviewSummary(
        const ReportFilterQuery(dateFrom: '2026-11-01', dateTo: '2026-11-30'),
      );
      expect(overview.sales.netSales, '450.00');
      expect(overview.totalCashBankBalance, '300.00');

      final val =
          await service.getInventoryValuation(const ReportFilterQuery());
      expect(val.productsWithoutCostBasisCount, 1);
      expect(val.records.first.hasCostBasis, isFalse);
      expect(val.records.first.stockValue, isNull);

      final out = await service.getCustomerOutstanding();
      expect(out.balanceBasis, 'current');
      expect(out.dateFiltersApplied, isFalse);
      expect(out.totalBalance, '120.00');

      await service.getSalesRegister(const ReportFilterQuery(customerId: 4));
      await service.getPurchasesRegister(const ReportFilterQuery(vendorId: 2));
      await service
          .getCashBankBook(const ReportFilterQuery(accountType: 'cash'));
      await service.getExpensesRegister(const ReportFilterQuery());
      await service.getDeliveryChallans(const ReportFilterQuery());
      await service
          .getReturnsRegister(const ReportFilterQuery(returnType: 'sales'));

      expect(
          calledPaths,
          containsAll([
            '/reports/summary',
            '/reports/inventory/valuation',
            '/reports/payments/customer-outstanding',
            '/reports/sales/register',
            '/reports/purchases/register',
            '/reports/cash-bank/book',
            '/reports/expenses/register',
            '/reports/documents/challans',
            '/reports/returns/register',
          ]));
    });
  });

  group('ReportsViewModel behavior', () {
    test('handles filters, clear filters, errors, and stale company switch',
        () async {
      final stub = _StubReportsService();
      final vm = ReportsViewModel(
        reportsService: stub,
        sessionService: sessionService,
      );

      // 1. Apply and clear filters
      await vm.init();
      expect(vm.overview.sales.netSales, '1400.00');

      vm.selectCategory(ReportsCategory.sales);
      vm.selectSubTab(1);
      ReportFilterQuery? captured;
      stub.onSalesRegister = (f) async {
        captured = f;
        return const ReportPage(records: [], meta: ApiMetaPlaceholder.empty);
      };

      vm.applyFilter(const ReportFilterQuery(
        dateFrom: '2026-11-01',
        dateTo: '2026-11-30',
        customerId: 7,
        sortBy: 'grand_total',
        sortDirection: 'asc',
        page: 2,
      ));
      await Future<void>.delayed(Duration.zero);
      expect(captured?.customerId, 7);
      expect(captured?.sortBy, 'grand_total');
      expect(captured?.page, 2);

      vm.clearFilter();
      await Future<void>.delayed(Duration.zero);
      expect(captured?.customerId, isNull);
      expect(captured?.dateFrom, isNull);
      expect(captured?.page, 1);

      // 2. Stale response after company switch is ignored
      final staleCompleter = Completer<ReportsOverviewModel>();
      stub.onOverview = (_) => staleCompleter.future;
      vm.selectCategory(ReportsCategory.overview);

      sessionService.companyId = 2;
      stub.onOverview = (_) async => const ReportsOverviewModel(
            sales: SalesSummaryModel(netSales: '9999.00'),
          );
      await vm.onCompanyChanged();
      expect(vm.overview.sales.netSales, '9999.00');

      staleCompleter.complete(const ReportsOverviewModel(
        sales: SalesSummaryModel(netSales: '1111.00'),
      ));
      await Future<void>.delayed(Duration.zero);
      expect(vm.overview.sales.netSales, '9999.00');

      // 3. 403 error handling
      stub.onOverview = (_) async => throw const ApiException(
            message: 'Forbidden',
            statusCode: 403,
          );
      await vm.loadCurrentReport();
      expect(
        vm.errorMessage,
        'You do not have permission to view Reports for this company.',
      );
    });
  });

  group('ReportsView UI & Responsive Layout', () {
    Widget buildTestApp(ReportsViewModel vm, Size size) {
      return MaterialApp(
        theme: AppTheme.lightTheme,
        home: MediaQuery(
          data: MediaQueryData(size: size),
          child: ReportsView(viewModel: vm),
        ),
      );
    }

    testWidgets(
      'displays missing cost basis, outstanding basis, reversed status, and pending return settlement',
      (tester) async {
        tester.view.physicalSize = const Size(1366, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final vm = ReportsViewModel(
          reportsService: _StubReportsService(),
          sessionService: sessionService,
        );

        await tester.pumpWidget(buildTestApp(vm, const Size(1366, 900)));
        await tester.pumpAndSettle();

        expect(find.text('Reports'), findsAtLeastNWidgets(1));
        expect(find.text('₹1400.00'), findsOneWidget);

        // Inventory -> Valuation: Cost unavailable
        await tester.tap(find.text('Inventory').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Valuation'));
        await tester.pumpAndSettle();
        expect(find.text('Cost unavailable'), findsAtLeastNWidgets(2));

        // Payments -> Customer Outstanding: current balance basis
        await tester.tap(find.text('Payments & Outstanding').first);
        await tester.pumpAndSettle();
        expect(find.textContaining('Balance basis: current'), findsOneWidget);

        // Payments -> Collections / Register: reversed badge
        await tester.tap(find.text('Collections / Register'));
        await tester.pumpAndSettle();
        expect(find.text('PAY-0005'), findsOneWidget);
        expect(find.text('reversed'), findsOneWidget);

        // Returns -> Pending Settlement: Financial settlement pending
        await tester.tap(find.text('Returns').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Pending Settlement'));
        await tester.pumpAndSettle();
        expect(find.text('Financial settlement pending'), findsOneWidget);

        // Export limitation dialog
        await tester.tap(find.text('Export'));
        await tester.pumpAndSettle();
        expect(find.text('Export Not Yet Available'), findsOneWidget);
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
      },
    );

    for (final width in [320.0, 375.0, 430.0, 768.0, 1024.0, 1366.0, 1920.0]) {
      testWidgets(
        'renders without overflow at ${width.toInt()}px width',
        (tester) async {
          tester.view.physicalSize = Size(width, 900);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          final vm = ReportsViewModel(
            reportsService: _StubReportsService(),
            sessionService: sessionService,
          );

          await tester.pumpWidget(buildTestApp(vm, Size(width, 900)));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
