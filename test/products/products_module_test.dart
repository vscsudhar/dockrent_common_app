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
import 'package:dockrent_app/ui/views/masters/models/brand_model.dart';
import 'package:dockrent_app/ui/views/masters/models/category_model.dart';
import 'package:dockrent_app/ui/views/masters/models/tax_rate_model.dart';
import 'package:dockrent_app/ui/views/masters/models/unit_model.dart';
import 'package:dockrent_app/ui/views/masters/services/masters_service.dart';
import 'package:dockrent_app/ui/views/products/models/product_model.dart';
import 'package:dockrent_app/ui/views/products/product_form_view.dart';
import 'package:dockrent_app/ui/views/products/products_view.dart';
import 'package:dockrent_app/ui/views/products/products_viewmodel.dart';
import 'package:dockrent_app/ui/views/products/services/product_service.dart';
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

class _FakeProductService extends Mock implements ProductService {
  Future<PaginatedResult<ProductModel>> Function({
    String? search,
    String? productType,
    int? categoryId,
    int? brandId,
    bool? isActive,
    int page,
  })? onGetProducts;

  Future<ProductModel> Function(int id, bool isActive)? onUpdateStatus;
  Future<void> Function(int id)? onDelete;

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
  }) {
    if (onGetProducts != null) {
      return onGetProducts!(
        search: search,
        productType: productType,
        categoryId: categoryId,
        brandId: brandId,
        isActive: isActive,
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
  Future<ProductModel> updateProductStatus(int id, bool isActive) {
    if (onUpdateStatus != null) {
      return onUpdateStatus!(id, isActive);
    }
    return Future.value(
      ProductModel(id: id, name: 'Test', unitId: 1, isActive: isActive),
    );
  }

  @override
  Future<void> deleteProduct(int id) {
    if (onDelete != null) {
      return onDelete!(id);
    }
    return Future.value();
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
  }) async {
    return const PaginatedResult(
      items: [
        CategoryModel(id: 10, name: 'Power Tools', slug: 'power-tools'),
      ],
      meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 100, total: 1),
    );
  }

  @override
  Future<PaginatedResult<BrandModel>> getBrands({
    String? search,
    bool? isActive,
    int page = 1,
    int perPage = 15,
    String sortBy = 'name',
    String sortDirection = 'asc',
  }) async {
    return const PaginatedResult(
      items: [
        BrandModel(id: 20, name: 'Bosch', slug: 'bosch'),
      ],
      meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 100, total: 1),
    );
  }

  @override
  Future<PaginatedResult<UnitModel>> getUnits({
    String? search,
    bool? isActive,
    int page = 1,
    int perPage = 15,
    String sortBy = 'name',
    String sortDirection = 'asc',
  }) async {
    return const PaginatedResult(
      items: [
        UnitModel(id: 30, name: 'Piece', shortName: 'pcs'),
      ],
      meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 100, total: 1),
    );
  }

  @override
  Future<PaginatedResult<TaxRateModel>> getTaxRates({
    String? search,
    String? taxType,
    bool? isActive,
    int page = 1,
    int perPage = 15,
    String sortBy = 'name',
    String sortDirection = 'asc',
  }) async {
    return const PaginatedResult(
      items: [
        TaxRateModel(
          id: 40,
          name: 'GST 18%',
          code: 'GST18',
          rate: 18.0,
          taxType: 'gst',
        ),
      ],
      meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 100, total: 1),
    );
  }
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
  group('ProductModel & ProductService -', () {
    test('ProductModel parses nullable fields, relations, and decimals safely',
        () {
      final model = ProductModel.fromJson({
        'id': 5,
        'company_id': 1,
        'product_type': 'product',
        'product_code': 'PROD-0001',
        'barcode': '89012345',
        'name': 'Cordless Drill',
        'description': null,
        'category_id': 10,
        'brand_id': 20,
        'unit_id': 30,
        'tax_rate_id': 40,
        'category': {'id': 10, 'name': 'Power Tools', 'slug': 'power-tools'},
        'brand': {'id': 20, 'name': 'Bosch', 'slug': 'bosch'},
        'unit': {'id': 30, 'name': 'Piece', 'short_name': 'pcs'},
        'tax_rate': {
          'id': 40,
          'name': 'GST 18%',
          'code': 'GST18',
          'rate': '18.00',
          'tax_type': 'gst',
        },
        'purchase_price': '3500.50',
        'selling_price': 4500,
        'mrp': '4999.00',
        'tax_inclusive': true,
        'track_inventory': true,
        'minimum_stock': '2.500',
        'opening_stock': '10.250',
        'is_active': true,
      });

      expect(model.id, 5);
      expect(model.productCode, 'PROD-0001');
      expect(model.barcode, '89012345');
      expect(model.category?.name, 'Power Tools');
      expect(model.brand?.name, 'Bosch');
      expect(model.unit?.shortName, 'pcs');
      expect(model.taxRate?.code, 'GST18');
      expect(model.purchasePrice, 3500.50);
      expect(model.sellingPrice, 4500.0);
      expect(model.formattedOpeningStock, '10.250');
      expect(model.taxInclusive, isTrue);
      expect(model.trackInventory, isTrue);
    });

    test('ProductService handles CRUD, filters, 422, and 409', () async {
      RequestOptions? lastRequest;

      final apiClient = ApiClient(
        config: AppConfig(baseUrl: 'http://test.local/api/v1'),
        tokenProvider: () => 'token',
        companyIdProvider: () => 1,
      );
      apiClient.dio.httpClientAdapter = _StubHttpAdapter((options) async {
        lastRequest = options;
        if (options.method == 'GET' && options.path == '/products') {
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'Products retrieved',
              'data': [
                {
                  'id': 1,
                  'product_type': 'product',
                  'product_code': 'PROD-0001',
                  'name': 'Hammer Drill',
                  'unit_id': 30,
                  'selling_price': '2500.00',
                },
              ],
              'meta': {
                'current_page': 1,
                'last_page': 2,
                'per_page': 15,
                'total': 16,
              },
            }),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }

        if (options.method == 'POST' && options.path == '/products') {
          return ResponseBody.fromString(
            jsonEncode({
              'success': false,
              'message': 'Validation failed',
              'errors': {
                'name': ['The name field is required.'],
              },
            }),
            422,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }

        if (options.method == 'DELETE' && options.path == '/products/1') {
          return ResponseBody.fromString(
            jsonEncode({
              'success': false,
              'message': 'Cannot delete a product referenced by transactions.',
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
              'product_type': 'product',
              'product_code': 'PROD-0001',
              'name': 'Hammer Drill',
              'unit_id': 30,
              'is_active': false,
            },
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final service = ProductService(apiClient: apiClient);

      final list = await service.getProducts(
        search: 'Drill',
        productType: 'product',
        categoryId: 10,
        brandId: 20,
        isActive: true,
        page: 1,
      );
      expect(list.items.length, 1);
      expect(list.meta.total, 16);
      expect(lastRequest?.queryParameters['category_id'], 10);
      expect(lastRequest?.queryParameters['brand_id'], 20);
      expect(lastRequest?.queryParameters['product_type'], 'product');

      await expectLater(
        service.createProduct(
          productType: 'product',
          name: '',
          unitId: 30,
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 422)
              .having((e) => e.fieldError('name'), 'name',
                  'The name field is required.'),
        ),
      );

      final toggled = await service.updateProductStatus(1, false);
      expect(toggled.isActive, isFalse);

      await expectLater(
        service.deleteProduct(1),
        throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'statusCode', 409)),
      );
    });
  });

  group('ProductsViewModel -', () {
    test(
        'loads masters, prevents stale responses on company switch, and toggles/deletes',
        () async {
      final fakeService = _FakeProductService();
      final fakeMasters = _FakeMastersService();
      final completerOld = Completer<PaginatedResult<ProductModel>>();
      var callCount = 0;

      fakeService.onGetProducts = ({
        String? search,
        String? productType,
        int? categoryId,
        int? brandId,
        bool? isActive,
        int page = 1,
      }) {
        callCount++;
        if (callCount == 1) {
          return completerOld.future;
        }
        return Future.value(
          const PaginatedResult(
            items: [
              ProductModel(
                id: 99,
                productCode: 'PROD-0099',
                name: 'New Company Product',
                unitId: 30,
              ),
            ],
            meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
          ),
        );
      };

      final vm = ProductsViewModel(
        productService: fakeService,
        mastersService: fakeMasters,
      );

      final initialFuture = vm.loadProducts();
      await vm.loadMasterOptions();
      expect(vm.categories.length, 1);
      expect(vm.brands.length, 1);
      expect(vm.units.length, 1);
      expect(vm.taxRates.length, 1);

      await vm.onCompanyChanged();
      completerOld.complete(
        const PaginatedResult(
          items: [
            ProductModel(
              id: 1,
              productCode: 'PROD-0001',
              name: 'Old Company Product',
              unitId: 30,
            ),
          ],
          meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
        ),
      );
      await initialFuture;

      expect(vm.products.length, 1);
      expect(vm.products.first.name, 'New Company Product');

      final toggleErr = await vm.toggleStatus(vm.products.first);
      expect(toggleErr, isNull);

      final deleteErr = await vm.deleteProduct(vm.products.first);
      expect(deleteErr, isNull);
    });
  });

  group('ProductsView & ProductFormView Responsive -', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await locator.reset();
      registerServices();

      final themeService =
          ThemeService(preferencesService: PreferencesService());
      await themeService.init();

      locator.registerSingleton<SessionService>(_FakeSessionService());
      locator.registerSingleton<ThemeService>(themeService);

      final fakeService = _FakeProductService();
      fakeService.onGetProducts = ({
        String? search,
        String? productType,
        int? categoryId,
        int? brandId,
        bool? isActive,
        int page = 1,
      }) async =>
          const PaginatedResult(
            items: [
              ProductModel(
                id: 1,
                productType: 'product',
                productCode: 'PROD-0001',
                barcode: '890123456',
                name: 'Cordless Drill',
                categoryId: 10,
                brandId: 20,
                unitId: 30,
                taxRateId: 40,
                category: CategoryModel(
                  id: 10,
                  name: 'Power Tools',
                  slug: 'power-tools',
                ),
                brand: BrandModel(id: 20, name: 'Bosch', slug: 'bosch'),
                unit: UnitModel(id: 30, name: 'Piece', shortName: 'pcs'),
                sellingPrice: 4500.0,
                trackInventory: true,
                isActive: true,
              ),
            ],
            meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
          );

      locator.registerSingleton<ProductService>(fakeService);
      locator.registerSingleton<MastersService>(_FakeMastersService());
    });

    tearDown(() async {
      await locator.reset();
    });

    for (final width in [320.0, 375.0, 430.0, 768.0, 1024.0, 1366.0, 1920.0]) {
      testWidgets('ProductsView renders without overflow at ${width.toInt()}px',
          (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ProductsView(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Cordless Drill'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('ProductFormView handles service toggle and 422 errors',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: ProductFormView(
              categories: const [
                CategoryModel(id: 10, name: 'Power Tools', slug: 'power-tools'),
              ],
              brands: const [
                BrandModel(id: 20, name: 'Bosch', slug: 'bosch'),
              ],
              units: const [
                UnitModel(id: 30, name: 'Piece', shortName: 'pcs'),
              ],
              taxRates: const [
                TaxRateModel(
                  id: 40,
                  name: 'GST 18%',
                  code: 'GST18',
                  rate: 18.0,
                  taxType: 'gst',
                ),
              ],
              onSave: ({
                int? id,
                required String productType,
                required String name,
                String? productCode,
                String? barcode,
                String? description,
                int? categoryId,
                int? brandId,
                required int unitId,
                int? taxRateId,
                double purchasePrice = 0.0,
                double sellingPrice = 0.0,
                double mrp = 0.0,
                bool taxInclusive = false,
                bool trackInventory = true,
                double minimumStock = 0.0,
                double openingStock = 0.0,
                String? notes,
                bool isActive = true,
              }) async {
                throw const ApiException(
                  message: 'Validation failed',
                  statusCode: 422,
                  errors: {
                    'barcode': ['The barcode has already been taken.'],
                  },
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Product Name *'),
        'New Drill',
      );
      await tester.tap(find.text('Create Product'));
      await tester.pumpAndSettle();

      expect(
        find.text('The barcode has already been taken.'),
        findsOneWidget,
      );
    });
  });
}
