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
import 'package:dockrent_app/ui/views/inventory/inventory_adjustment_form_view.dart';
import 'package:dockrent_app/ui/views/inventory/inventory_product_detail_view.dart';
import 'package:dockrent_app/ui/views/inventory/inventory_view.dart';
import 'package:dockrent_app/ui/views/inventory/inventory_viewmodel.dart';
import 'package:dockrent_app/ui/views/inventory/models/inventory_adjustment_model.dart';
import 'package:dockrent_app/ui/views/inventory/models/inventory_stock_model.dart';
import 'package:dockrent_app/ui/views/inventory/models/inventory_summary_model.dart';
import 'package:dockrent_app/ui/views/inventory/models/stock_movement_model.dart';
import 'package:dockrent_app/ui/views/inventory/services/inventory_service.dart';
import 'package:dockrent_app/ui/views/masters/models/brand_model.dart';
import 'package:dockrent_app/ui/views/masters/models/category_model.dart';
import 'package:dockrent_app/ui/views/masters/models/unit_model.dart';
import 'package:dockrent_app/ui/views/masters/services/masters_service.dart';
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

class _FakeInventoryService extends Mock implements InventoryService {
  Future<InventorySummaryModel> Function()? onGetSummary;
  Future<PaginatedResult<InventoryStockModel>> Function({
    String? search,
    int? categoryId,
    int? brandId,
    bool lowStock,
    bool outOfStock,
    int page,
  })? onGetStock;
  Future<PaginatedResult<StockMovementModel>> Function({int page})?
      onGetMovements;
  Future<PaginatedResult<InventoryAdjustmentModel>> Function({int page})?
      onGetAdjustments;
  Future<InventoryAdjustmentModel> Function(int id)? onCancelAdjustment;

  @override
  Future<InventorySummaryModel> getSummary() {
    if (onGetSummary != null) return onGetSummary!();
    return Future.value(
      const InventorySummaryModel(
        totalTrackedProducts: 2,
        totalStockQuantity: 15.5,
        lowStockCount: 1,
        outOfStockCount: 0,
        inventoryValuation: 1250.0,
      ),
    );
  }

  @override
  Future<PaginatedResult<InventoryStockModel>> getStock({
    String? search,
    int? categoryId,
    int? brandId,
    bool lowStock = false,
    bool outOfStock = false,
    int page = 1,
    int perPage = 15,
    String sortBy = 'name',
    String sortDirection = 'asc',
  }) {
    if (onGetStock != null) {
      return onGetStock!(
        search: search,
        categoryId: categoryId,
        brandId: brandId,
        lowStock: lowStock,
        outOfStock: outOfStock,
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

  @override
  Future<InventoryProductDetailModel> getProductStock(int productId) async {
    return const InventoryProductDetailModel(
      product: InventoryStockModel(
        id: 1,
        productCode: 'PROD-0001',
        name: 'Hammer Drill',
        unitId: 10,
        unit: UnitModel(
          id: 10,
          name: 'Piece',
          shortName: 'pcs',
          allowDecimal: false,
        ),
        minimumStock: 5.0,
        currentStock: 10.0,
        purchasePrice: 100.0,
      ),
      currentStock: 10.0,
      recentMovements: [
        StockMovementModel(
          id: 1,
          productId: 1,
          movementType: 'opening',
          quantityIn: 10.0,
          balanceAfter: 10.0,
          notes: 'Opening stock',
        ),
      ],
    );
  }

  @override
  Future<PaginatedResult<StockMovementModel>> getMovements({
    int? productId,
    String? movementType,
    String? search,
    int page = 1,
    int perPage = 15,
  }) {
    if (onGetMovements != null) return onGetMovements!(page: page);
    return Future.value(
      const PaginatedResult(
        items: [],
        meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 0),
      ),
    );
  }

  @override
  Future<PaginatedResult<InventoryAdjustmentModel>> getAdjustments({
    String? adjustmentType,
    String? status,
    String? search,
    int page = 1,
    int perPage = 15,
  }) {
    if (onGetAdjustments != null) return onGetAdjustments!(page: page);
    return Future.value(
      const PaginatedResult(
        items: [],
        meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 0),
      ),
    );
  }

  @override
  Future<InventoryAdjustmentModel> cancelAdjustment(int id) {
    if (onCancelAdjustment != null) return onCancelAdjustment!(id);
    return Future.value(
      InventoryAdjustmentModel(
        id: id,
        adjustmentNumber: 'ADJ-0001',
        adjustmentDate: '2026-11-28',
        adjustmentType: 'increase',
        reason: 'Audit',
        status: 'cancelled',
      ),
    );
  }
}

class _FakeMastersService extends Mock implements MastersService {
  @override
  Future<PaginatedResult<CategoryModel>> getCategories({
    String? search,
    bool? isActive,
    int? parentId,
    int page = 1,
    int perPage = 15,
    String sortBy = 'sort_order',
    String sortDirection = 'asc',
  }) async =>
      const PaginatedResult(
        items: [CategoryModel(id: 1, name: 'Hardware', slug: 'hardware')],
        meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 100, total: 1),
      );

  @override
  Future<PaginatedResult<BrandModel>> getBrands({
    String? search,
    bool? isActive,
    int page = 1,
    int perPage = 15,
    String sortBy = 'name',
    String sortDirection = 'asc',
  }) async =>
      const PaginatedResult(
        items: [BrandModel(id: 2, name: 'Bosch', slug: 'bosch')],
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
  group('Inventory Models & Service -', () {
    test('parses summary, stock, movement, and adjustment models safely', () {
      final summary = InventorySummaryModel.fromJson({
        'total_tracked_products': 4,
        'total_stock_quantity': '25.500',
        'low_stock_count': 1,
        'out_of_stock_count': 1,
        'inventory_valuation': '2450.75',
      });
      expect(summary.totalTrackedProducts, 4);
      expect(summary.formattedTotalStockQuantity, '25.500');
      expect(summary.formattedInventoryValuation, '2450.75');

      final stock = InventoryStockModel.fromJson({
        'id': 1,
        'product_code': 'PROD-0001',
        'name': 'Steel Wire',
        'unit_id': 2,
        'unit': {
          'id': 2,
          'name': 'Kilogram',
          'short_name': 'kg',
          'allow_decimal': true,
        },
        'minimum_stock': '5.000',
        'current_stock': '3.500',
        'selling_price': '80.00',
      });
      expect(stock.isLowStock, isTrue);
      expect(stock.isOutOfStock, isFalse);
      expect(stock.stockStatusLabel, 'Low Stock');

      final movement = StockMovementModel.fromJson({
        'id': 9,
        'product_id': 1,
        'movement_type': 'adjustment_in',
        'quantity_in': '5.000',
        'quantity_out': '0.000',
        'balance_after': '15.000',
        'unit_cost': '100.00',
      });
      expect(movement.movementTypeLabel, 'Adjustment In');
      expect(movement.formattedBalanceAfter, '15.000');

      final adj = InventoryAdjustmentModel.fromJson({
        'id': 3,
        'adjustment_number': 'ADJ-0003',
        'adjustment_date': '2026-11-28',
        'adjustment_type': 'increase',
        'reason': 'Audit',
        'status': 'completed',
        'items': [
          {'id': 1, 'adjustment_id': 3, 'product_id': 1, 'quantity': '5.000'},
        ],
      });
      expect(adj.adjustmentNumber, 'ADJ-0003');
      expect(adj.isCompleted, isTrue);
      expect(adj.items.length, 1);
    });

    test('InventoryService integrates all endpoints and handles 422', () async {
      final apiClient = ApiClient(
        config: AppConfig(baseUrl: 'http://test.local/api/v1'),
        tokenProvider: () => 'token',
        companyIdProvider: () => 1,
      );
      apiClient.dio.httpClientAdapter = _StubHttpAdapter((options) async {
        if (options.path == '/inventory/summary') {
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'OK',
              'data': {
                'total_tracked_products': 2,
                'total_stock_quantity': '12.000',
                'low_stock_count': 0,
                'out_of_stock_count': 0,
                'inventory_valuation': '1200.00',
              },
            }),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }

        if (options.path == '/inventory/stock') {
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'OK',
              'data': [
                {
                  'id': 1,
                  'product_code': 'PROD-0001',
                  'name': 'Hammer Drill',
                  'unit_id': 10,
                  'current_stock': '12.000',
                  'minimum_stock': '2.000',
                  'selling_price': '150.00',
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

        if (options.path == '/inventory/adjustments' &&
            options.method == 'POST') {
          return ResponseBody.fromString(
            jsonEncode({
              'success': false,
              'message': 'Validation failed',
              'errors': {
                'items.0.quantity': ['Insufficient stock.'],
              },
            }),
            422,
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
              'adjustment_number': 'ADJ-0001',
              'adjustment_date': '2026-11-28',
              'adjustment_type': 'increase',
              'reason': 'Audit',
              'status': 'cancelled',
              'items': [],
            },
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final service = InventoryService(apiClient: apiClient);

      final summary = await service.getSummary();
      expect(summary.totalTrackedProducts, 2);

      final stock = await service.getStock(search: 'Hammer');
      expect(stock.items.length, 1);

      await expectLater(
        service.createAdjustment(
          adjustmentDate: '2026-11-28',
          adjustmentType: 'decrease',
          reason: 'Damaged',
          items: const [
            InventoryAdjustmentItemInput(productId: 1, quantity: 99)
          ],
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 422)
              .having(
                (e) => e.fieldError('items.0.quantity'),
                'items.0.quantity',
                'Insufficient stock.',
              ),
        ),
      );

      final cancelled = await service.cancelAdjustment(1);
      expect(cancelled.isCancelled, isTrue);
    });
  });

  group('InventoryViewModel -', () {
    test('prevents stale responses on company switch and cancels adjustments',
        () async {
      final fakeService = _FakeInventoryService();
      final oldCompleter = Completer<PaginatedResult<InventoryStockModel>>();
      var callCount = 0;

      fakeService.onGetStock = ({
        String? search,
        int? categoryId,
        int? brandId,
        bool lowStock = false,
        bool outOfStock = false,
        int page = 1,
      }) {
        callCount++;
        if (callCount == 1) return oldCompleter.future;
        return Future.value(
          const PaginatedResult(
            items: [
              InventoryStockModel(
                id: 9,
                productCode: 'PROD-0009',
                name: 'Company B Drill',
                unitId: 1,
                currentStock: 8.0,
              ),
            ],
            meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
          ),
        );
      };

      final vm = InventoryViewModel(
        inventoryService: fakeService,
        mastersService: _FakeMastersService(),
      );

      final initialFuture = vm.loadStock();
      await vm.onCompanyChanged();

      oldCompleter.complete(
        const PaginatedResult(
          items: [
            InventoryStockModel(
              id: 1,
              productCode: 'PROD-0001',
              name: 'Stale Company A Item',
              unitId: 1,
              currentStock: 5.0,
            ),
          ],
          meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
        ),
      );
      await initialFuture;

      expect(vm.stockItems.length, 1);
      expect(vm.stockItems.first.name, 'Company B Drill');

      final cancelErr = await vm.cancelAdjustment(
        const InventoryAdjustmentModel(
          id: 1,
          adjustmentNumber: 'ADJ-0001',
          adjustmentDate: '2026-11-28',
          adjustmentType: 'increase',
          reason: 'Audit',
          status: 'completed',
        ),
      );
      expect(cancelErr, isNull);
    });
  });

  group('InventoryView & Forms Responsive -', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await locator.reset();
      registerServices();

      final themeService =
          ThemeService(preferencesService: PreferencesService());
      await themeService.init();

      final fakeService = _FakeInventoryService();
      fakeService.onGetStock = ({
        String? search,
        int? categoryId,
        int? brandId,
        bool lowStock = false,
        bool outOfStock = false,
        int page = 1,
      }) async =>
          const PaginatedResult(
            items: [
              InventoryStockModel(
                id: 1,
                productCode: 'PROD-0001',
                name: 'Hammer Drill',
                unitId: 10,
                category: CategoryModel(
                  id: 1,
                  name: 'Hardware',
                  slug: 'hardware',
                ),
                brand: BrandModel(id: 2, name: 'Bosch', slug: 'bosch'),
                unit: UnitModel(
                  id: 10,
                  name: 'Piece',
                  shortName: 'pcs',
                  allowDecimal: false,
                ),
                minimumStock: 5.0,
                currentStock: 10.0,
                sellingPrice: 150.0,
                purchasePrice: 100.0,
              ),
            ],
            meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
          );

      locator.registerSingleton<SessionService>(_FakeSessionService());
      locator.registerSingleton<ThemeService>(themeService);
      locator.registerSingleton<InventoryService>(fakeService);
      locator.registerSingleton<MastersService>(_FakeMastersService());
    });

    tearDown(() async => locator.reset());

    for (final width in [320.0, 375.0, 430.0, 768.0, 1024.0, 1366.0, 1920.0]) {
      testWidgets(
          'InventoryView renders without overflow at ${width.toInt()}px',
          (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: MediaQuery(
              data: MediaQueryData(size: Size(width, 900)),
              child: const InventoryView(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Hammer Drill'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets(
        'InventoryAdjustmentFormView enforces decimal rules and shows 422',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: InventoryAdjustmentFormView(
              trackedProducts: const [
                InventoryStockModel(
                  id: 1,
                  productCode: 'PROD-0001',
                  name: 'Hammer Drill',
                  unitId: 10,
                  unit: UnitModel(
                    id: 10,
                    name: 'Piece',
                    shortName: 'pcs',
                    allowDecimal: false,
                  ),
                  currentStock: 10.0,
                  purchasePrice: 100.0,
                ),
              ],
              onSave: ({
                required String adjustmentDate,
                required String adjustmentType,
                required String reason,
                String? notes,
                required List<InventoryAdjustmentItemInput> items,
              }) async {
                throw const ApiException(
                  message: 'Validation failed',
                  statusCode: 422,
                  errors: {
                    'reason': ['The reason is invalid.'],
                  },
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Reason *'),
        'Audit',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Quantity *'),
        '1.5',
      );
      await tester.tap(find.text('Save Adjustment'));
      await tester.pumpAndSettle();

      expect(
        find.text('Unit Piece does not allow decimals.'),
        findsOneWidget,
      );

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Quantity *'),
        '2',
      );
      await tester.tap(find.text('Save Adjustment'));
      await tester.pumpAndSettle();

      expect(find.text('The reason is invalid.'), findsOneWidget);
    });

    testWidgets('InventoryProductDetailView loads product stock and movements',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: InventoryProductDetailView(
              productId: 1,
              onLoad: (id) => _FakeInventoryService().getProductStock(id),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Hammer Drill'), findsOneWidget);
      expect(find.text('Opening'), findsOneWidget);
      expect(find.text('+10.000'), findsOneWidget);
    });
  });
}
