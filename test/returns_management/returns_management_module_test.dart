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
import 'package:dockrent_app/models/common/paginated_result.dart';
import 'package:dockrent_app/models/company/company_membership_model.dart';
import 'package:dockrent_app/models/company/company_model.dart';
import 'package:dockrent_app/models/company/role_model.dart';
import 'package:dockrent_app/services/session_service.dart';
import 'package:dockrent_app/services/theme_service.dart';
import 'package:dockrent_app/ui/common/app_theme.dart';
import 'package:dockrent_app/ui/views/billing_pos/models/invoice_model.dart';
import 'package:dockrent_app/ui/views/billing_pos/services/invoice_service.dart';
import 'package:dockrent_app/ui/views/home/home_viewmodel.dart';
import 'package:dockrent_app/ui/views/purchase/models/purchase_model.dart';
import 'package:dockrent_app/ui/views/purchase/services/purchase_service.dart';
import 'package:dockrent_app/ui/views/returns_management/models/return_models.dart';
import 'package:dockrent_app/ui/views/returns_management/purchase_return_form_view.dart';
import 'package:dockrent_app/ui/views/returns_management/return_detail_view.dart';
import 'package:dockrent_app/ui/views/returns_management/returns_management_view.dart';
import 'package:dockrent_app/ui/views/returns_management/returns_management_viewmodel.dart';
import 'package:dockrent_app/ui/views/returns_management/sales_return_form_view.dart';
import 'package:dockrent_app/ui/views/returns_management/services/returns_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stacked_services/stacked_services.dart';

class _MockNavigationService extends Mock implements NavigationService {}

class _FakePreferencesService extends Mock implements PreferencesService {}

class _FakeSessionService extends Mock implements SessionService {
  @override
  UserModel? get currentUser =>
      const UserModel(id: 1, name: 'Admin User', email: 'admin@test.com');

  @override
  CompanyModel? get activeCompany =>
      const CompanyModel(id: 1, name: 'DockRent A', slug: 'dockrent-a');

  @override
  List<CompanyMembershipModel> get companies => const [
        CompanyMembershipModel(
          membershipId: 1,
          company: CompanyModel(id: 1, name: 'DockRent A', slug: 'dockrent-a'),
          role: RoleModel(
              id: 1, name: 'Owner', slug: 'company_owner', isSystem: true),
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

class _FakeReturnsService extends ReturnsService {
  _FakeReturnsService({this.onGetSummary})
      : super(apiClient: ApiClient(config: AppConfig()));

  final Future<ReturnsSummaryModel> Function()? onGetSummary;

  @override
  Future<ReturnsSummaryModel> getSummary({
    String? dateFrom,
    String? dateTo,
  }) async {
    if (onGetSummary != null) return onGetSummary!();
    return _sampleSummary;
  }

  @override
  Future<PaginatedResult<SalesReturnModel>> getSalesReturns({
    String? search,
    String? status,
    int? customerId,
    int? invoiceId,
    String? dateFrom,
    String? dateTo,
    int page = 1,
    int perPage = 15,
  }) async =>
      const PaginatedResult(
        items: [_sampleSalesReturnDraft],
        meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
      );

  @override
  Future<PaginatedResult<PurchaseReturnModel>> getPurchaseReturns({
    String? search,
    String? status,
    int? vendorId,
    int? purchaseId,
    String? dateFrom,
    String? dateTo,
    int page = 1,
    int perPage = 15,
  }) async =>
      const PaginatedResult(
        items: [_samplePurchaseReturnProcessed],
        meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
      );
}

class _FakeInvoiceService extends InvoiceService {
  _FakeInvoiceService() : super(apiClient: ApiClient(config: AppConfig()));

  @override
  Future<PaginatedResult<InvoiceModel>> getInvoices({
    String? search,
    String? status,
    String? paymentStatus,
    int? customerId,
    String? dateFrom,
    String? dateTo,
    int page = 1,
    int perPage = 15,
    String sortBy = 'invoice_date',
    String sortDirection = 'desc',
  }) async =>
      const PaginatedResult(
        items: [_sampleInvoice],
        meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 100, total: 1),
      );
}

class _FakePurchaseService extends PurchaseService {
  _FakePurchaseService() : super(apiClient: ApiClient(config: AppConfig()));

  @override
  Future<PaginatedResult<PurchaseModel>> getPurchases({
    String? search,
    int? vendorId,
    String? status,
    String? dateFrom,
    String? dateTo,
    int page = 1,
    int perPage = 15,
    String sortBy = 'purchase_date',
    String sortDirection = 'desc',
  }) async =>
      const PaginatedResult(
        items: [_samplePurchase],
        meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 100, total: 1),
      );
}

const _sampleSummary = ReturnsSummaryModel(
  salesReturnsTotal: 550.0,
  salesReturnsCount: 1,
  salesReturnsDraftCount: 1,
  purchaseReturnsTotal: 400.0,
  purchaseReturnsCount: 1,
  purchaseReturnsDraftCount: 0,
);

const _sampleInvoice = InvoiceModel(
  id: 10,
  invoiceNumber: 'INV-0010',
  customerId: 5,
  customerName: 'Harbor Client',
  invoiceDate: '2026-11-25',
  status: 'paid',
  grandTotal: 1100.0,
);

const _samplePurchase = PurchaseModel(
  id: 20,
  vendorId: 6,
  purchaseNumber: 'PUR-0020',
  purchaseDate: '2026-11-24',
  status: 'received',
  grandTotal: 800.0,
);

const _sampleEligibleInvoiceItemWhole = EligibleReturnItemModel(
  sourceItemId: 101,
  productId: 1,
  description: 'Marine Winch',
  unitName: 'PCS',
  allowDecimal: false,
  trackInventory: true,
  originalQuantity: 5.0,
  returnedQuantity: 1.0,
  remainingQuantity: 4.0,
  unitAmount: 100.0,
  taxPercentage: 10.0,
  lineTotal: 550.0,
);

const _sampleEligiblePurchaseItemDecimal = EligibleReturnItemModel(
  sourceItemId: 201,
  productId: 2,
  description: 'Copper Cable',
  unitName: 'KG',
  allowDecimal: true,
  trackInventory: true,
  originalQuantity: 6.0,
  returnedQuantity: 2.0,
  remainingQuantity: 4.0,
  unitAmount: 100.0,
  taxPercentage: 0.0,
  lineTotal: 600.0,
);

const _sampleSalesReturnDraft = SalesReturnModel(
  id: 1,
  returnNumber: 'SR-0001',
  invoiceId: 10,
  invoiceNumber: 'INV-0010',
  customerId: 5,
  customerName: 'Harbor Client',
  returnDate: '2026-11-30',
  status: 'draft',
  settlementStatus: 'pending',
  reason: 'Damaged item',
  subtotal: 200.0,
  taxAmount: 20.0,
  totalAmount: 220.0,
  creatorName: 'Admin User',
  items: [
    SalesReturnItemModel(
      id: 11,
      salesReturnId: 1,
      invoiceItemId: 101,
      description: 'Marine Winch',
      originalQuantity: 5.0,
      returnQuantity: 2.0,
      unitPrice: 100.0,
      taxPercentage: 10.0,
      taxableAmount: 200.0,
      taxAmount: 20.0,
      lineTotal: 220.0,
    ),
  ],
);

const _samplePurchaseReturnProcessed = PurchaseReturnModel(
  id: 2,
  returnNumber: 'PR-0001',
  purchaseId: 20,
  purchaseNumber: 'PUR-0020',
  vendorId: 6,
  vendorName: 'Marine Supplier',
  returnDate: '2026-11-30',
  status: 'processed',
  settlementStatus: 'pending',
  reason: 'Defective batch',
  subtotal: 400.0,
  taxAmount: 0.0,
  totalAmount: 400.0,
  creatorName: 'Admin User',
  processorName: 'Admin User',
  processedAt: '2026-11-30 12:00:00',
  items: [
    PurchaseReturnItemModel(
      id: 21,
      purchaseReturnId: 2,
      purchaseItemId: 201,
      description: 'Copper Cable',
      originalQuantity: 6.0,
      returnQuantity: 4.0,
      unitCost: 100.0,
      taxRate: 0.0,
      taxableAmount: 400.0,
      taxAmount: 0.0,
      lineTotal: 400.0,
    ),
  ],
);

Future<void> _setupShellServices() async {
  SharedPreferences.setMockInitialValues({});
  await locator.reset();

  final config = AppConfig();
  final prefs = _FakePreferencesService();
  final apiClient = ApiClient(config: config);
  final sessionService = _FakeSessionService();

  locator.registerSingleton<AppConfig>(config);
  locator.registerSingleton<PreferencesService>(prefs);
  locator.registerSingleton<ApiClient>(apiClient);
  locator.registerSingleton<SessionService>(sessionService);
  locator.registerSingleton<ThemeService>(ThemeService());
  locator.registerSingleton<NavigationService>(_MockNavigationService());
  locator.registerSingleton<ReturnsService>(_FakeReturnsService());
  locator.registerSingleton<InvoiceService>(_FakeInvoiceService());
  locator.registerSingleton<PurchaseService>(_FakePurchaseService());
  locator.registerLazySingleton<HomeViewModel>(() => HomeViewModel());
}

void main() {
  group('Returns Models, Service & ViewModel', () {
    test('ReturnsService hits all sales & purchase return endpoints', () async {
      final visited = <String>[];
      final apiClient = ApiClient(
        config: AppConfig(baseUrl: 'http://test.local/api/v1'),
        tokenProvider: () => 'token',
        companyIdProvider: () => 1,
      );
      apiClient.dio.httpClientAdapter = _StubHttpAdapter((options) async {
        visited.add('${options.method} ${options.path}');
        if (options.path.endsWith('/summary')) {
          return _jsonResponse({'success': true, 'data': const {}});
        }
        if (options.path.contains('/eligible-')) {
          return _jsonResponse({'success': true, 'data': const []});
        }
        if ((options.path.endsWith('/sales') ||
                options.path.endsWith('/purchases')) &&
            options.method == 'GET') {
          return _jsonResponse({'success': true, 'data': const []});
        }
        if (options.method == 'DELETE') {
          return _jsonResponse({'success': true, 'data': null});
        }
        return _jsonResponse({
          'success': true,
          'data': {
            'id': 1,
            'return_number': 'SR-0001',
            'invoice_id': 10,
            'invoice_number': 'INV-0010',
            'customer_name': 'Harbor',
            'purchase_id': 20,
            'purchase_number': 'PUR-0020',
            'vendor_id': 6,
            'vendor_name': 'Supplier',
            'return_date': '2026-11-30',
            'status': 'draft',
            'settlement_status': 'pending',
            'items': [],
          },
        });
      });

      final service = ReturnsService(apiClient: apiClient);
      await service.getSummary();
      await service.getEligibleInvoiceItems(10);
      await service.getEligiblePurchaseItems(20);
      await service.getSalesReturns();
      await service.createSalesReturn({'invoice_id': 10});
      await service.updateSalesReturn(1, {'return_date': '2026-11-30'});
      await service.processSalesReturn(1);
      await service.cancelSalesReturn(1);
      await service.deleteSalesReturn(1);
      await service.getPurchaseReturns();
      await service.createPurchaseReturn({'purchase_id': 20});
      await service.updatePurchaseReturn(2, {'return_date': '2026-11-30'});
      await service.processPurchaseReturn(2);
      await service.cancelPurchaseReturn(2);
      await service.deletePurchaseReturn(2);

      expect(visited, contains('GET /returns/summary'));
      expect(visited, contains('GET /returns/eligible-invoices/10/items'));
      expect(visited, contains('GET /returns/eligible-purchases/20/items'));
      expect(visited, contains('POST /returns/sales'));
      expect(visited, contains('POST /returns/sales/1/process'));
      expect(visited, contains('POST /returns/sales/1/cancel'));
      expect(visited, contains('DELETE /returns/sales/1'));
      expect(visited, contains('POST /returns/purchases'));
      expect(visited, contains('POST /returns/purchases/2/process'));
      expect(visited, contains('POST /returns/purchases/2/cancel'));
      expect(visited, contains('DELETE /returns/purchases/2'));
    });

    test(
        'ReturnsManagementViewModel discards stale responses across onCompanyChanged()',
        () async {
      final firstCompleter = Completer<ReturnsSummaryModel>();
      var calls = 0;

      final service = _FakeReturnsService(
        onGetSummary: () {
          calls++;
          if (calls == 1) return firstCompleter.future;
          return Future.value(
            const ReturnsSummaryModel(
              salesReturnsTotal: 999.0,
              salesReturnsCount: 3,
            ),
          );
        },
      );

      final vm = ReturnsManagementViewModel(
        returnsService: service,
        invoiceService: _FakeInvoiceService(),
        purchaseService: _FakePurchaseService(),
      );

      final firstFuture = vm.initialize();
      await vm.onCompanyChanged();

      firstCompleter.complete(
        const ReturnsSummaryModel(
          salesReturnsTotal: 111.0,
          salesReturnsCount: 1,
        ),
      );
      await firstFuture;

      expect(vm.summary.salesReturnsTotal, 999.0);
    });
  });

  group('Return Forms & Detail Views', () {
    testWidgets(
        'SalesReturnFormView validates decimal unit, over-return, and maps 422 errors',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SalesReturnFormView(
              eligibleInvoices: const [_sampleInvoice],
              onLoadEligibleItems: (_) async =>
                  const [_sampleEligibleInvoiceItemWhole],
              onSave: (_) async {
                throw const ApiException(
                  message: 'Validation failed',
                  statusCode: 422,
                  errors: {
                    'items.0.return_quantity': [
                      'Return quantity exceeds remaining on server.'
                    ],
                  },
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.byType(DropdownButtonFormField<int?>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('INV-0010').last);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Return Reason *'),
        'Damaged',
      );

      // Decimal quantity on integer-only unit -> blocked client-side
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Return Qty').first,
        '1.5',
      );
      await tester.tap(find.text('Create Draft Return'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Whole numbers only'), findsOneWidget);

      // Over-return quantity (5 > 4 remaining) -> blocked client-side
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Return Qty').first,
        '5',
      );
      await tester.tap(find.text('Create Draft Return'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Exceeds remaining'), findsOneWidget);

      // Valid quantity -> hits backend 422 and displays server error without clearing
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Return Qty').first,
        '2',
      );
      await tester.tap(find.text('Create Draft Return'));
      await tester.pumpAndSettle();
      expect(
        find.text('Return quantity exceeds remaining on server.'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<TextFormField>(
              find.widgetWithText(TextFormField, 'Return Reason *'),
            )
            .controller
            ?.text,
        'Damaged',
      );
    });

    testWidgets(
        'PurchaseReturnFormView allows decimal unit quantity and saves draft',
        (tester) async {
      Map<String, dynamic>? capturedPayload;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: PurchaseReturnFormView(
              eligiblePurchases: const [_samplePurchase],
              onLoadEligibleItems: (_) async =>
                  const [_sampleEligiblePurchaseItemDecimal],
              onSave: (payload) async {
                capturedPayload = payload;
                return _samplePurchaseReturnProcessed;
              },
            ),
          ),
        ),
      );

      await tester.tap(find.byType(DropdownButtonFormField<int?>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('PUR-0020').last);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Return Reason *'),
        'Wrong gauge',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Return Qty').first,
        '1.25',
      );
      await tester.tap(find.text('Create Draft Return'));
      await tester.pumpAndSettle();

      expect(capturedPayload?['purchase_id'], 20);
      expect(
          (capturedPayload?['items'] as List).first['return_quantity'], 1.25);
    });

    testWidgets(
        'ReturnDetailView shows pending settlement notice and enforces draft/processed actions',
        (tester) async {
      var processed = false;
      var cancelled = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: ReturnDetailView(
              returnId: 1,
              isSalesReturn: true,
              onLoad: (_) async => _sampleSalesReturnDraft,
              onProcess: (_) async {
                processed = true;
                return null;
              },
              onCancel: (_) async => null,
              onDelete: (_) async => null,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Financial settlement is pending'),
        findsOneWidget,
      );
      expect(find.text('Process Return'), findsOneWidget);

      await tester.ensureVisible(find.text('Process Return'));
      await tester.tap(find.text('Process Return'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Process Return').last);
      await tester.pumpAndSettle();
      expect(processed, isTrue);

      // Processed return: no Edit Draft or Delete, only Cancel Return
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: ReturnDetailView(
              key: const ValueKey('pr-2'),
              returnId: 2,
              isSalesReturn: false,
              onLoad: (_) async => _samplePurchaseReturnProcessed,
              onProcess: (_) async => null,
              onCancel: (_) async {
                cancelled = true;
                return null;
              },
              onDelete: (_) async => null,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Edit Draft'), findsNothing);
      expect(find.text('Delete'), findsNothing);
      expect(find.text('Cancel Return'), findsOneWidget);

      await tester.ensureVisible(find.text('Cancel Return'));
      await tester.tap(find.text('Cancel Return'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm Cancel'));
      await tester.pumpAndSettle();
      expect(cancelled, isTrue);
    });
  });

  group('ReturnsManagementView responsive breakpoints', () {
    const widths = [320.0, 375.0, 430.0, 768.0, 1024.0, 1366.0, 1920.0];

    for (final width in widths) {
      testWidgets('renders cleanly without overflow at ${width.toInt()}px',
          (tester) async {
        addTearDown(() async {
          await tester.binding.setSurfaceSize(null);
          await locator.reset();
        });

        await tester.binding.setSurfaceSize(Size(width, 900));
        await _setupShellServices();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ReturnsManagementView(),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Returns Management'), findsWidgets);
        expect(find.text('Sales Returns'), findsWidgets);
      });
    }
  });
}
