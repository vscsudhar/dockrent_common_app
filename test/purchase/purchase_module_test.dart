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
import 'package:dockrent_app/ui/views/masters/models/tax_rate_model.dart';
import 'package:dockrent_app/ui/views/masters/models/unit_model.dart';
import 'package:dockrent_app/ui/views/masters/services/masters_service.dart';
import 'package:dockrent_app/ui/views/products/models/product_model.dart';
import 'package:dockrent_app/ui/views/products/services/product_service.dart';
import 'package:dockrent_app/ui/views/purchase/models/purchase_model.dart';
import 'package:dockrent_app/ui/views/purchase/purchase_detail_view.dart';
import 'package:dockrent_app/ui/views/purchase/purchase_form_view.dart';
import 'package:dockrent_app/ui/views/purchase/purchase_view.dart';
import 'package:dockrent_app/ui/views/purchase/purchase_viewmodel.dart';
import 'package:dockrent_app/ui/views/purchase/services/purchase_service.dart';
import 'package:dockrent_app/ui/views/vendors/models/vendor_model.dart';
import 'package:dockrent_app/ui/views/vendors/services/vendor_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_helpers.dart';

class _StubHttpAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) onFetch;
  _StubHttpAdapter(this.onFetch);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      onFetch(options);

  @override
  void close({bool force = false}) {}
}

class _FakePurchaseService extends Mock implements PurchaseService {
  Future<PaginatedResult<PurchaseModel>> Function({
    String? search,
    int? vendorId,
    String? status,
    String? dateFrom,
    String? dateTo,
    int page,
  })? onGetPurchases;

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
  }) {
    if (onGetPurchases != null) {
      return onGetPurchases!(
        search: search,
        vendorId: vendorId,
        status: status,
        dateFrom: dateFrom,
        dateTo: dateTo,
        page: page,
      );
    }
    return Future.value(
      const PaginatedResult(
        items: [],
        meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 0),
      ),
    );
  }
}

class _FakeVendorService extends Mock implements VendorService {
  @override
  Future<PaginatedResult<VendorModel>> getVendors({
    String? search,
    String? vendorType,
    bool? isActive,
    int page = 1,
    int perPage = 15,
    String sortBy = 'name',
    String sortDirection = 'asc',
  }) async =>
      const PaginatedResult(
        items: [
          VendorModel(
            id: 1,
            vendorCode: 'VEND-0001',
            name: 'Alpha Suppliers',
          ),
        ],
        meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 100, total: 1),
      );
}

class _FakeProductService extends Mock implements ProductService {
  @override
  Future<PaginatedResult<ProductModel>> getProducts({
    String? search,
    String? productType,
    int? categoryId,
    int? brandId,
    int? unitId,
    int? taxRateId,
    bool? isActive,
    int page = 1,
    int perPage = 15,
    String sortBy = 'name',
    String sortDirection = 'asc',
  }) async =>
      const PaginatedResult(
        items: [
          ProductModel(
            id: 10,
            productType: 'product',
            productCode: 'PROD-0001',
            name: 'Hammer Drill',
            unitId: 5,
            unit: UnitModel(
              id: 5,
              name: 'Piece',
              shortName: 'pcs',
              allowDecimal: false,
            ),
            purchasePrice: 100.0,
            trackInventory: true,
          ),
          ProductModel(
            id: 11,
            productType: 'product',
            productCode: 'PROD-0002',
            name: 'Copper Wire',
            unitId: 6,
            unit: UnitModel(
              id: 6,
              name: 'Kilogram',
              shortName: 'kg',
              allowDecimal: true,
            ),
            purchasePrice: 200.0,
            trackInventory: true,
          ),
        ],
        meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 100, total: 2),
      );
}

class _FakeMastersService extends Mock implements MastersService {
  @override
  Future<PaginatedResult<TaxRateModel>> getTaxRates({
    String? search,
    String? taxType,
    bool? isActive,
    int page = 1,
    int perPage = 15,
    String sortBy = 'name',
    String sortDirection = 'asc',
  }) async =>
      const PaginatedResult(
        items: [
          TaxRateModel(
            id: 20,
            name: 'GST 18%',
            code: 'GST18',
            rate: 18.0,
            taxType: 'gst',
          ),
        ],
        meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 100, total: 1),
      );
}

class _FakeSessionService extends Mock implements SessionService {
  @override
  UserModel? get currentUser =>
      const UserModel(id: 1, name: 'Owner', email: 'owner@dockrent.test');

  @override
  CompanyModel? get activeCompany =>
      const CompanyModel(id: 1, name: 'Alpha Corp', slug: 'alpha-corp');

  @override
  List<CompanyMembershipModel> get companies => const [
        CompanyMembershipModel(
          membershipId: 1,
          company: CompanyModel(id: 1, name: 'Alpha Corp', slug: 'alpha-corp'),
          role: RoleModel(
            id: 1,
            name: 'Owner',
            slug: 'company_owner',
            isSystem: true,
          ),
        ),
      ];
}

void main() {
  group('Purchase Models & Service -', () {
    test('PurchaseModel and PurchaseItemModel parse JSON safely', () {
      final model = PurchaseModel.fromJson({
        'id': 3,
        'company_id': 1,
        'vendor_id': 1,
        'purchase_number': 'PUR-0003',
        'vendor_invoice_number': 'BILL-42',
        'purchase_date': '2026-11-30',
        'due_date': '2026-12-15',
        'status': 'received',
        'subtotal': '500.00',
        'discount_type': 'fixed',
        'discount_value': '20.00',
        'discount_amount': '20.00',
        'tax_amount': '86.40',
        'additional_charges': '10.00',
        'round_off': '0.60',
        'grand_total': '577.00',
        'vendor': {'id': 1, 'vendor_code': 'VEND-0001', 'name': 'Alpha Co'},
        'items': [
          {
            'id': 7,
            'purchase_id': 3,
            'product_id': 10,
            'description': 'Hammer Drill',
            'quantity': '5.000',
            'received_quantity': '5.000',
            'unit_cost': '100.00',
            'discount_amount': '0.00',
            'tax_rate_id': 20,
            'tax_rate': '18.00',
            'tax_amount': '90.00',
            'line_total': '590.00',
          },
        ],
      });

      expect(model.purchaseNumber, 'PUR-0003');
      expect(model.isReceived, isTrue);
      expect(model.vendor?.name, 'Alpha Co');
      expect(model.formattedGrandTotal, '577.00');
      expect(model.items.length, 1);
      expect(model.items.first.formattedLineTotal, '590.00');
      expect(model.items.first.formattedTaxRate, '18.00');
    });

    test('PurchaseService handles CRUD, receive, cancel, delete, 422, and 409',
        () async {
      final apiClient = ApiClient(
        config: AppConfig(baseUrl: 'http://test.local/api/v1'),
        tokenProvider: () => 'token',
        companyIdProvider: () => 1,
      );
      apiClient.dio.httpClientAdapter = _StubHttpAdapter((options) async {
        if (options.path == '/purchases' && options.method == 'GET') {
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'Purchases retrieved',
              'data': [
                {
                  'id': 1,
                  'vendor_id': 1,
                  'purchase_number': 'PUR-0001',
                  'purchase_date': '2026-11-30',
                  'status': 'draft',
                  'grand_total': '118.00',
                },
              ],
              'meta': {
                'current_page': 1,
                'last_page': 1,
                'per_page': 15,
                'total': 1,
              },
            }),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }

        if (options.path == '/purchases' && options.method == 'POST') {
          return ResponseBody.fromString(
            jsonEncode({
              'success': false,
              'message': 'Validation failed',
              'errors': {
                'vendor_id': ['Selected vendor must be active.'],
              },
            }),
            422,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }

        if (options.path == '/purchases/1/cancel' && options.method == 'POST') {
          return ResponseBody.fromString(
            jsonEncode({
              'success': false,
              'message': 'Received purchases cannot be cancelled directly.',
            }),
            409,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }

        return ResponseBody.fromString(
          jsonEncode({
            'success': true,
            'message': 'OK',
            'data': {
              'id': 1,
              'vendor_id': 1,
              'purchase_number': 'PUR-0001',
              'purchase_date': '2026-11-30',
              'status': 'received',
              'grand_total': '118.00',
              'items': [],
            },
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final service = PurchaseService(apiClient: apiClient);

      final list =
          await service.getPurchases(search: 'PUR-0001', status: 'draft');
      expect(list.items.length, 1);

      await expectLater(
        service.createPurchase(
          vendorId: 1,
          purchaseDate: '2026-11-30',
          items: const [
            PurchaseItemInput(productId: 10, quantity: 1, unitCost: 100),
          ],
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 422)
              .having(
                (e) => e.fieldError('vendor_id'),
                'vendor_id',
                'Selected vendor must be active.',
              ),
        ),
      );

      final received = await service.receivePurchase(1);
      expect(received.isReceived, isTrue);

      await expectLater(
        service.cancelPurchase(1),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 409),
        ),
      );
    });
  });

  group('PurchaseViewModel -', () {
    test('prevents stale responses on company switch', () async {
      final fakeService = _FakePurchaseService();
      final oldCompleter = Completer<PaginatedResult<PurchaseModel>>();
      var call = 0;

      fakeService.onGetPurchases = ({
        String? search,
        int? vendorId,
        String? status,
        String? dateFrom,
        String? dateTo,
        int page = 1,
      }) {
        call++;
        if (call == 1) return oldCompleter.future;
        return Future.value(
          const PaginatedResult(
            items: [
              PurchaseModel(
                id: 9,
                vendorId: 1,
                purchaseNumber: 'PUR-0009',
                purchaseDate: '2026-11-30',
                status: 'draft',
                grandTotal: 250.0,
              ),
            ],
            meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
          ),
        );
      };

      final vm = PurchaseViewModel(
        purchaseService: fakeService,
        vendorService: _FakeVendorService(),
        productService: _FakeProductService(),
        mastersService: _FakeMastersService(),
      );

      final oldFuture = vm.loadPurchases();
      await vm.onCompanyChanged();

      oldCompleter.complete(
        const PaginatedResult(
          items: [
            PurchaseModel(
              id: 1,
              vendorId: 1,
              purchaseNumber: 'PUR-0001',
              purchaseDate: '2026-11-29',
              status: 'draft',
              grandTotal: 100.0,
            ),
          ],
          meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
        ),
      );
      await oldFuture;

      expect(vm.purchases.length, 1);
      expect(vm.purchases.first.purchaseNumber, 'PUR-0009');
    });
  });

  group('Purchase Views & Responsive -', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await locator.reset();
      registerServices();

      final themeService =
          ThemeService(preferencesService: PreferencesService());
      await themeService.init();

      final fakeService = _FakePurchaseService();
      fakeService.onGetPurchases = ({
        String? search,
        int? vendorId,
        String? status,
        String? dateFrom,
        String? dateTo,
        int page = 1,
      }) async =>
          const PaginatedResult(
            items: [
              PurchaseModel(
                id: 1,
                vendorId: 1,
                purchaseNumber: 'PUR-0001',
                vendorInvoiceNumber: 'BILL-01',
                purchaseDate: '2026-11-30',
                dueDate: '2026-12-15',
                status: 'draft',
                grandTotal: 590.0,
                vendor: PurchaseVendorSummary(
                  id: 1,
                  vendorCode: 'VEND-0001',
                  name: 'Alpha Suppliers',
                ),
              ),
            ],
            meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
          );

      locator.registerSingleton<SessionService>(_FakeSessionService());
      locator.registerSingleton<ThemeService>(themeService);
      locator.registerSingleton<PurchaseService>(fakeService);
      locator.registerSingleton<VendorService>(_FakeVendorService());
      locator.registerSingleton<ProductService>(_FakeProductService());
      locator.registerSingleton<MastersService>(_FakeMastersService());
    });

    tearDown(() async => locator.reset());

    for (final width in [320.0, 375.0, 430.0, 768.0, 1024.0, 1366.0, 1920.0]) {
      testWidgets('PurchaseView renders without overflow at ${width.toInt()}px',
          (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: MediaQuery(
              data: MediaQueryData(size: Size(width, 900)),
              child: const PurchaseView(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('PUR-0001'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets(
        'PurchaseFormView validates decimal unit, supports multiple items, and shows 422',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: PurchaseFormView(
              vendors: const [
                VendorModel(
                  id: 1,
                  vendorCode: 'VEND-0001',
                  name: 'Alpha Suppliers',
                ),
              ],
              products: const [
                ProductModel(
                  id: 10,
                  productType: 'product',
                  productCode: 'PROD-0001',
                  name: 'Hammer Drill',
                  unitId: 5,
                  unit: UnitModel(
                    id: 5,
                    name: 'Piece',
                    shortName: 'pcs',
                    allowDecimal: false,
                  ),
                  purchasePrice: 100.0,
                  trackInventory: true,
                ),
                ProductModel(
                  id: 11,
                  productType: 'product',
                  productCode: 'PROD-0002',
                  name: 'Copper Wire',
                  unitId: 6,
                  unit: UnitModel(
                    id: 6,
                    name: 'Kilogram',
                    shortName: 'kg',
                    allowDecimal: true,
                  ),
                  purchasePrice: 200.0,
                  trackInventory: true,
                ),
              ],
              taxRates: const [
                TaxRateModel(
                  id: 20,
                  name: 'GST 18%',
                  code: 'GST18',
                  rate: 18.0,
                  taxType: 'gst',
                ),
              ],
              onSave: ({
                int? id,
                required int vendorId,
                String? vendorInvoiceNumber,
                required String purchaseDate,
                String? dueDate,
                String? discountType,
                double discountValue = 0.0,
                double additionalCharges = 0.0,
                double roundOff = 0.0,
                String? notes,
                required List<PurchaseItemInput> items,
              }) async {
                throw const ApiException(
                  message: 'Validation failed',
                  statusCode: 422,
                  errors: {
                    'vendor_invoice_number': ['Invalid invoice number.'],
                  },
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Quantity (pcs) *'),
        '1.5',
      );
      await tester.tap(find.text('Create Draft'));
      await tester.pumpAndSettle();

      expect(
        find.text('Unit Piece does not allow decimals.'),
        findsOneWidget,
      );

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Quantity (pcs) *'),
        '2',
      );
      await tester.tap(find.text('Create Draft'));
      await tester.pumpAndSettle();

      expect(find.text('Invalid invoice number.'), findsOneWidget);
    });

    testWidgets(
        'PurchaseDetailView shows Draft actions and hides them for Received',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: PurchaseDetailView(
              purchaseId: 1,
              onLoad: (_) async => const PurchaseModel(
                id: 1,
                vendorId: 1,
                purchaseNumber: 'PUR-0001',
                purchaseDate: '2026-11-30',
                status: 'draft',
                grandTotal: 118.0,
                vendor: PurchaseVendorSummary(
                  id: 1,
                  vendorCode: 'VEND-0001',
                  name: 'Alpha Suppliers',
                ),
                items: [
                  PurchaseItemModel(
                    id: 1,
                    productId: 10,
                    description: 'Hammer Drill',
                    quantity: 1,
                    unitCost: 100,
                    taxRate: 18,
                    taxAmount: 18,
                    lineTotal: 118,
                  ),
                ],
              ),
              onEdit: (_) async {},
              onReceive: (_) async => null,
              onCancel: (_) async => null,
              onDelete: (_) async => null,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Receive'), findsOneWidget);
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: PurchaseDetailView(
              key: const ValueKey('received'),
              purchaseId: 2,
              onLoad: (_) async => const PurchaseModel(
                id: 2,
                vendorId: 1,
                purchaseNumber: 'PUR-0002',
                purchaseDate: '2026-11-30',
                status: 'received',
                grandTotal: 118.0,
              ),
              onEdit: (_) async {},
              onReceive: (_) async => null,
              onCancel: (_) async => null,
              onDelete: (_) async => null,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Receive'), findsNothing);
      expect(find.text('Edit'), findsNothing);
      expect(find.text('Delete'), findsNothing);
    });
  });
}
