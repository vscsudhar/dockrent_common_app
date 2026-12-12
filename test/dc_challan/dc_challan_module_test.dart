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
import 'package:dockrent_app/ui/views/customer/models/customer_model.dart';
import 'package:dockrent_app/ui/views/customer/services/customer_service.dart';
import 'package:dockrent_app/ui/views/dc_challan/challan_print_preview_view.dart';
import 'package:dockrent_app/ui/views/dc_challan/delivery_challan_detail_view.dart';
import 'package:dockrent_app/ui/views/dc_challan/delivery_challan_form_view.dart';
import 'package:dockrent_app/ui/views/dc_challan/delivery_challan_view.dart';
import 'package:dockrent_app/ui/views/dc_challan/delivery_challan_viewmodel.dart';
import 'package:dockrent_app/ui/views/dc_challan/models/delivery_challan_model.dart';
import 'package:dockrent_app/ui/views/dc_challan/services/delivery_challan_service.dart';
import 'package:dockrent_app/ui/views/home/home_viewmodel.dart';
import 'package:dockrent_app/ui/views/masters/models/unit_model.dart';
import 'package:dockrent_app/ui/views/products/models/product_model.dart';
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

class _FakeDeliveryChallanService extends Mock
    implements DeliveryChallanService {
  Future<PaginatedResult<DeliveryChallanModel>> Function({
    String? search,
    String? recipientType,
    int? customerId,
    String? status,
    String? dateFrom,
    String? dateTo,
    int page,
    int perPage,
    String sortBy,
    String sortDirection,
  })? onGetChallans;

  Future<DeliveryChallanModel> Function(int id)? onDeliver;
  Future<DeliveryChallanModel> Function(int id)? onCancel;
  Future<void> Function(int id)? onDelete;

  @override
  Future<PaginatedResult<DeliveryChallanModel>> getChallans({
    String? search,
    String? recipientType,
    int? customerId,
    String? status,
    String? dateFrom,
    String? dateTo,
    int page = 1,
    int perPage = 15,
    String sortBy = 'challan_date',
    String sortDirection = 'desc',
  }) {
    if (onGetChallans != null) {
      return onGetChallans!(
        search: search,
        recipientType: recipientType,
        customerId: customerId,
        status: status,
        dateFrom: dateFrom,
        dateTo: dateTo,
        page: page,
        perPage: perPage,
        sortBy: sortBy,
        sortDirection: sortDirection,
      );
    }
    return Future.value(
      const PaginatedResult(
        items: [_sampleDraftChallan],
        meta: ApiMeta(
          currentPage: 1,
          lastPage: 1,
          perPage: 15,
          total: 1,
        ),
      ),
    );
  }

  @override
  Future<DeliveryChallanModel> deliverChallan(int id) {
    if (onDeliver != null) {
      return onDeliver!(id);
    }
    return Future.value(_sampleDeliveredChallan);
  }

  @override
  Future<DeliveryChallanModel> cancelChallan(int id) {
    if (onCancel != null) {
      return onCancel!(id);
    }
    return Future.value(_sampleCancelledChallan);
  }

  @override
  Future<void> deleteChallan(int id) {
    if (onDelete != null) {
      return onDelete!(id);
    }
    return Future.value();
  }
}

class _FakeCustomerService extends Mock implements CustomerService {
  @override
  Future<PaginatedResult<CustomerModel>> getCustomers({
    String? search,
    String? customerType,
    bool? isActive,
    int page = 1,
    int perPage = 15,
    String sortBy = 'created_at',
    String sortDirection = 'desc',
  }) async {
    return const PaginatedResult(
      items: [_sampleCustomer],
      meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 100, total: 1),
    );
  }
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
  }) async {
    return const PaginatedResult(
      items: [_samplePieceProduct, _sampleDecimalProduct],
      meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 100, total: 2),
    );
  }
}

const _sampleCustomer = CustomerModel(
  id: 10,
  customerCode: 'CUST-010',
  name: 'Harbor Marine Co',
  phone: '9876543210',
  shippingAddress: 'Pier 4, Kochi',
  isActive: true,
);

const _samplePieceUnit = UnitModel(
  id: 1,
  name: 'Pieces',
  shortName: 'PCS',
  allowDecimal: false,
);

const _sampleKgUnit = UnitModel(
  id: 2,
  name: 'Kilograms',
  shortName: 'KG',
  allowDecimal: true,
);

const _samplePieceProduct = ProductModel(
  id: 101,
  productCode: 'PRD-101',
  name: 'Life Jacket',
  unitId: 1,
  unit: _samplePieceUnit,
  trackInventory: true,
  isActive: true,
);

const _sampleDecimalProduct = ProductModel(
  id: 102,
  productCode: 'PRD-102',
  name: 'Marine Rope',
  unitId: 2,
  unit: _sampleKgUnit,
  trackInventory: true,
  isActive: true,
);

const _sampleDraftChallan = DeliveryChallanModel(
  id: 1,
  companyId: 1,
  challanNumber: 'DC-0001',
  recipientType: 'customer',
  customerId: 10,
  recipientName: 'Harbor Marine Co',
  recipientPhone: '9876543210',
  recipientAddress: 'Pier 4, Kochi',
  challanDate: '2026-11-30',
  expectedDeliveryDate: '2026-12-02',
  status: 'draft',
  notes: 'Handle with care',
  terms: 'Returnable within 7 days',
  itemsCount: 1,
  creatorName: 'Admin User',
  customer: DeliveryChallanCustomerSummary(
    id: 10,
    customerCode: 'CUST-010',
    name: 'Harbor Marine Co',
    phone: '9876543210',
    shippingAddress: 'Pier 4, Kochi',
  ),
  items: [
    DeliveryChallanItemModel(
      id: 11,
      deliveryChallanId: 1,
      productId: 101,
      description: 'Orange safety jacket',
      quantity: 3,
      deliveredQuantity: 0,
      unitId: 1,
      product: DeliveryChallanProductSummary(
        id: 101,
        productCode: 'PRD-101',
        name: 'Life Jacket',
        unitId: 1,
      ),
      unit: _samplePieceUnit,
    ),
  ],
);

const _sampleDeliveredChallan = DeliveryChallanModel(
  id: 1,
  companyId: 1,
  challanNumber: 'DC-0001',
  recipientType: 'customer',
  customerId: 10,
  recipientName: 'Harbor Marine Co',
  recipientPhone: '9876543210',
  recipientAddress: 'Pier 4, Kochi',
  challanDate: '2026-11-30',
  expectedDeliveryDate: '2026-12-02',
  status: 'delivered',
  itemsCount: 1,
  items: [
    DeliveryChallanItemModel(
      id: 11,
      deliveryChallanId: 1,
      productId: 101,
      description: 'Orange safety jacket',
      quantity: 3,
      deliveredQuantity: 3,
      unitId: 1,
      product: DeliveryChallanProductSummary(
        id: 101,
        productCode: 'PRD-101',
        name: 'Life Jacket',
        unitId: 1,
      ),
      unit: _samplePieceUnit,
    ),
  ],
);

final _sampleCancelledChallan = DeliveryChallanModel(
  id: 1,
  companyId: 1,
  challanNumber: 'DC-0001',
  recipientType: 'customer',
  customerId: 10,
  recipientName: 'Harbor Marine Co',
  challanDate: '2026-11-30',
  status: 'cancelled',
  itemsCount: 1,
  items: _sampleDraftChallan.items,
);

Map<String, dynamic> _challanJson({
  int id = 1,
  String challanNumber = 'DC-0001',
  String status = 'draft',
}) {
  return {
    'id': id,
    'company_id': 1,
    'challan_number': challanNumber,
    'recipient_type': 'customer',
    'customer_id': 10,
    'recipient_name': 'Harbor Marine Co',
    'recipient_phone': '9876543210',
    'recipient_address': 'Pier 4, Kochi',
    'challan_date': '2026-11-30',
    'expected_delivery_date': '2026-12-02',
    'status': status,
    'notes': 'Handle with care',
    'terms': 'Returnable within 7 days',
    'items_count': 1,
    'creator': {'id': 1, 'name': 'Admin User'},
    'customer': {
      'id': 10,
      'customer_code': 'CUST-010',
      'name': 'Harbor Marine Co',
      'phone': '9876543210',
      'shipping_address': 'Pier 4, Kochi',
    },
    'items': [
      {
        'id': 11,
        'delivery_challan_id': id,
        'product_id': 101,
        'description': 'Orange safety jacket',
        'quantity': '3.000',
        'delivered_quantity': status == 'delivered' ? '3.000' : '0.000',
        'unit_id': 1,
        'product': {
          'id': 101,
          'product_code': 'PRD-101',
          'name': 'Life Jacket',
          'unit_id': 1,
        },
        'unit': {
          'id': 1,
          'name': 'Pieces',
          'short_name': 'PCS',
          'allow_decimal': false,
        },
      },
    ],
  };
}

ResponseBody _jsonResponse(Map<String, dynamic> body, [int statusCode = 200]) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

class _FakeSessionService extends Mock implements SessionService {
  @override
  UserModel? get currentUser =>
      const UserModel(id: 1, name: 'Admin User', email: 'admin@dockrent.test');

  @override
  CompanyModel? get activeCompany => const CompanyModel(
        id: 1,
        name: 'DockRent Marine',
        slug: 'dockrent-marine',
        phone: '0484-222333',
        email: 'ops@dockrent.test',
        address: 'Willingdon Island, Kochi',
      );

  @override
  List<CompanyMembershipModel> get companies => const [
        CompanyMembershipModel(
          membershipId: 1,
          company: CompanyModel(
            id: 1,
            name: 'DockRent Marine',
            slug: 'dockrent-marine',
          ),
          role: RoleModel(
            id: 1,
            name: 'Owner',
            slug: 'owner',
            isSystem: true,
          ),
        ),
      ];
}

Future<void> _setupShellServices({
  DeliveryChallanService? challanService,
}) async {
  SharedPreferences.setMockInitialValues({});
  await locator.reset();
  registerServices();

  final prefs = PreferencesService();
  final themeService = ThemeService(preferencesService: prefs);
  await themeService.init();
  locator.registerSingleton<ThemeService>(themeService);

  if (locator.isRegistered<SessionService>()) {
    locator.unregister<SessionService>();
  }
  locator.registerSingleton<SessionService>(_FakeSessionService());

  final homeVm = HomeViewModel();
  locator.registerSingleton<HomeViewModel>(homeVm);
  locator.registerSingleton<DeliveryChallanService>(
    challanService ?? _FakeDeliveryChallanService(),
  );
  locator.registerSingleton<CustomerService>(_FakeCustomerService());
  locator.registerSingleton<ProductService>(_FakeProductService());
}

void main() {
  group('DeliveryChallanModel & DeliveryChallanItemModel', () {
    test('parses nested customer, creator, items, and status helpers', () {
      final challan = DeliveryChallanModel.fromJson(
        _challanJson(status: 'draft'),
      );

      expect(challan.id, 1);
      expect(challan.challanNumber, 'DC-0001');
      expect(challan.recipientType, 'customer');
      expect(challan.isDraft, isTrue);
      expect(challan.isDelivered, isFalse);
      expect(challan.displayRecipientName, 'Harbor Marine Co');
      expect(challan.displayRecipientPhone, '9876543210');
      expect(challan.creatorName, 'Admin User');
      expect(challan.items, hasLength(1));
      expect(challan.items.first.product?.name, 'Life Jacket');
      expect(challan.items.first.unit?.shortName, 'PCS');
      expect(challan.items.first.quantity, 3.0);
    });
  });

  group('DeliveryChallanService', () {
    test('CRUD, deliver, cancel, and delete hit expected endpoints', () async {
      final requests = <String>[];
      final apiClient = ApiClient(
        config: AppConfig(baseUrl: 'http://test.local/api/v1'),
        tokenProvider: () => 'token',
        companyIdProvider: () => 1,
      );
      apiClient.dio.httpClientAdapter = _StubHttpAdapter((options) async {
        requests.add('${options.method} ${options.path}');
        if (options.method == 'GET' && options.path == '/delivery-challans') {
          return _jsonResponse({
            'success': true,
            'message': 'OK',
            'data': [_challanJson()],
            'meta': {
              'current_page': 1,
              'last_page': 1,
              'per_page': 15,
              'total': 1,
            },
          });
        }
        if (options.method == 'POST' && options.path == '/delivery-challans') {
          return _jsonResponse({
            'success': true,
            'message': 'Created',
            'data': _challanJson(id: 2, challanNumber: 'DC-0002'),
          }, 201);
        }
        if (options.method == 'PUT' && options.path == '/delivery-challans/2') {
          return _jsonResponse({
            'success': true,
            'message': 'Updated',
            'data': _challanJson(id: 2, challanNumber: 'DC-0002'),
          });
        }
        if (options.method == 'POST' &&
            options.path == '/delivery-challans/2/deliver') {
          return _jsonResponse({
            'success': true,
            'message': 'Delivered',
            'data': _challanJson(
              id: 2,
              challanNumber: 'DC-0002',
              status: 'delivered',
            ),
          });
        }
        if (options.method == 'POST' &&
            options.path == '/delivery-challans/2/cancel') {
          return _jsonResponse({
            'success': true,
            'message': 'Cancelled',
            'data': _challanJson(
              id: 2,
              challanNumber: 'DC-0002',
              status: 'cancelled',
            ),
          });
        }
        if (options.method == 'DELETE' &&
            options.path == '/delivery-challans/2') {
          return _jsonResponse({
            'success': true,
            'message': 'Deleted',
            'data': null,
          });
        }
        return _jsonResponse({'success': false, 'message': 'Not found'}, 404);
      });

      final service = DeliveryChallanService(apiClient: apiClient);

      final list = await service.getChallans();
      expect(list.items, hasLength(1));

      final created = await service.createChallan(
        recipientType: 'customer',
        customerId: 10,
        challanDate: '2026-11-30',
        items: const [
          DeliveryChallanItemInput(productId: 101, quantity: 3),
        ],
      );
      expect(created.id, 2);

      final updated = await service.updateChallan(
        2,
        recipientType: 'customer',
        customerId: 10,
        challanDate: '2026-11-30',
        items: const [
          DeliveryChallanItemInput(productId: 101, quantity: 4),
        ],
      );
      expect(updated.challanNumber, 'DC-0002');

      final delivered = await service.deliverChallan(2);
      expect(delivered.isDelivered, isTrue);

      final cancelled = await service.cancelChallan(2);
      expect(cancelled.isCancelled, isTrue);

      await service.deleteChallan(2);

      expect(requests, [
        'GET /delivery-challans',
        'POST /delivery-challans',
        'PUT /delivery-challans/2',
        'POST /delivery-challans/2/deliver',
        'POST /delivery-challans/2/cancel',
        'DELETE /delivery-challans/2',
      ]);
    });

    test('surfaces 409 and 422 ApiException errors cleanly', () async {
      final apiClient = ApiClient(
        config: AppConfig(baseUrl: 'http://test.local/api/v1'),
        tokenProvider: () => 'token',
        companyIdProvider: () => 1,
      );
      apiClient.dio.httpClientAdapter = _StubHttpAdapter((options) async {
        if (options.path.endsWith('/deliver')) {
          return _jsonResponse({
            'success': false,
            'message': 'Only draft challans can be delivered.',
          }, 409);
        }
        return _jsonResponse({
          'success': false,
          'message': 'Validation failed.',
          'errors': {
            'recipient_name': ['Recipient name is required for other type.'],
          },
        }, 422);
      });

      final service = DeliveryChallanService(apiClient: apiClient);

      await expectLater(
        () => service.deliverChallan(1),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 409),
        ),
      );

      await expectLater(
        () => service.createChallan(
          recipientType: 'other',
          challanDate: '2026-11-30',
          items: const [DeliveryChallanItemInput(productId: 101, quantity: 1)],
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 422)
              .having(
                (e) => e.fieldError('recipient_name'),
                'recipient_name',
                'Recipient name is required for other type.',
              ),
        ),
      );
    });
  });

  group('DeliveryChallanViewModel', () {
    test('ignores stale list responses across onCompanyChanged()', () async {
      final firstCompleter = Completer<PaginatedResult<DeliveryChallanModel>>();
      final secondCompleter =
          Completer<PaginatedResult<DeliveryChallanModel>>();
      var callCount = 0;

      final fakeService = _FakeDeliveryChallanService()
        ..onGetChallans = ({
          String? search,
          String? recipientType,
          int? customerId,
          String? status,
          String? dateFrom,
          String? dateTo,
          int page = 1,
          int perPage = 15,
          String sortBy = 'challan_date',
          String sortDirection = 'desc',
        }) {
          callCount++;
          return callCount == 1
              ? firstCompleter.future
              : secondCompleter.future;
        };

      final vm = DeliveryChallanViewModel(
        challanService: fakeService,
        customerService: _FakeCustomerService(),
        productService: _FakeProductService(),
      );

      final initialFuture = vm.init();
      final refreshFuture = vm.onCompanyChanged();

      secondCompleter.complete(
        const PaginatedResult(
          items: [
            DeliveryChallanModel(
              id: 99,
              challanNumber: 'DC-NEW',
              recipientType: 'other',
              recipientName: 'Fresh Company Recipient',
              challanDate: '2026-11-30',
              status: 'draft',
            ),
          ],
          meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
        ),
      );
      await refreshFuture;

      firstCompleter.complete(
        const PaginatedResult(
          items: [_sampleDraftChallan],
          meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
        ),
      );
      await initialFuture;

      expect(vm.challans, hasLength(1));
      expect(vm.challans.first.challanNumber, 'DC-NEW');
    });

    test('deliverChallan, cancelChallan, and deleteChallan update state',
        () async {
      List<DeliveryChallanModel> stored = [_sampleDraftChallan];
      final fakeService = _FakeDeliveryChallanService()
        ..onGetChallans = ({
          String? search,
          String? recipientType,
          int? customerId,
          String? status,
          String? dateFrom,
          String? dateTo,
          int page = 1,
          int perPage = 15,
          String sortBy = 'challan_date',
          String sortDirection = 'desc',
        }) async {
          return PaginatedResult(
            items: stored,
            meta: ApiMeta(
              currentPage: 1,
              lastPage: 1,
              perPage: 15,
              total: stored.length,
            ),
          );
        }
        ..onDeliver = (id) async {
          stored = [_sampleDeliveredChallan];
          return _sampleDeliveredChallan;
        }
        ..onCancel = (id) async {
          stored = [_sampleCancelledChallan];
          return _sampleCancelledChallan;
        }
        ..onDelete = (id) async {
          stored = [];
        };

      final vm = DeliveryChallanViewModel(
        challanService: fakeService,
        customerService: _FakeCustomerService(),
        productService: _FakeProductService(),
      );

      await vm.init();
      expect(vm.challans.first.isDraft, isTrue);

      final deliverError = await vm.deliverChallan(_sampleDraftChallan);
      expect(deliverError, isNull);
      expect(vm.challans.first.isDelivered, isTrue);

      final cancelError = await vm.cancelChallan(_sampleDraftChallan);
      expect(cancelError, isNull);
      expect(vm.challans.first.isCancelled, isTrue);

      final deleteError = await vm.deleteChallan(_sampleDraftChallan);
      expect(deleteError, isNull);
      expect(vm.challans, isEmpty);
    });
  });

  group('DeliveryChallanFormView', () {
    testWidgets(
      'switches recipient type, enforces decimal unit rule, and displays 422 error',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: DeliveryChallanFormView(
                customers: const [_sampleCustomer],
                products: const [_samplePieceProduct, _sampleDecimalProduct],
                onSave: ({
                  int? id,
                  required String recipientType,
                  int? customerId,
                  String? recipientName,
                  String? recipientPhone,
                  String? recipientAddress,
                  required String challanDate,
                  String? expectedDeliveryDate,
                  String? notes,
                  String? terms,
                  required List<DeliveryChallanItemInput> items,
                }) async {
                  throw const ApiException(
                    message: 'Validation error',
                    statusCode: 422,
                    errors: {
                      'recipient_name': ['Recipient name is invalid.'],
                    },
                  );
                },
              ),
            ),
          ),
        );

        // Switch to Other recipient type
        await tester.tap(find.text('Other Recipient'));
        await tester.pumpAndSettle();
        expect(find.text('Recipient Name *'), findsOneWidget);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Recipient Name *'),
          'Dockyard Ops',
        );

        // Enter fractional quantity on non-decimal PCS product (Life Jacket)
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Quantity (PCS) *').first,
          '1.5',
        );
        await tester.tap(find.text('Create Draft'));
        await tester.pumpAndSettle();

        expect(
            find.text('Unit Pieces does not allow decimals.'), findsOneWidget);

        // Fix quantity to integer and trigger 422 backend error
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Quantity (PCS) *').first,
          '2',
        );
        await tester.tap(find.text('Create Draft'));
        await tester.pumpAndSettle();

        expect(find.text('Recipient name is invalid.'), findsOneWidget);
      },
    );
  });

  group('DeliveryChallanDetailView & ChallanPrintPreviewView', () {
    testWidgets(
      'shows Draft actions + Deliver warning and hides actions for Delivered',
      (tester) async {
        var current = _sampleDraftChallan;
        var deliveredCalled = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: DeliveryChallanDetailView(
                challanId: 1,
                onLoad: (id) async => current,
                onEdit: (_) async => true,
                onDeliver: (_) async {
                  deliveredCalled = true;
                  current = _sampleDeliveredChallan;
                  return null;
                },
                onCancel: (_) async {
                  current = _sampleCancelledChallan;
                  return null;
                },
                onDelete: (_) async => null,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Deliver'), findsOneWidget);
        expect(find.text('Edit'), findsOneWidget);
        expect(find.text('Cancel'), findsOneWidget);
        expect(find.text('Delete'), findsOneWidget);
        expect(find.byTooltip('Printable Challan'), findsOneWidget);

        await tester.tap(find.text('Deliver'));
        await tester.pumpAndSettle();

        expect(
          find.textContaining(
              'deduct the listed quantities from available inventory'),
          findsOneWidget,
        );
        await tester.tap(find.text('Deliver').last);
        await tester.pumpAndSettle();

        expect(deliveredCalled, isTrue);
        expect(find.text('Delivered'), findsWidgets);
        expect(find.text('Deliver'), findsNothing);
        expect(find.text('Edit'), findsNothing);
        expect(find.text('Delete'), findsNothing);
      },
    );

    testWidgets('ChallanPrintPreviewView renders A4 document layout',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: ChallanPrintPreviewView(
              challan: _sampleDraftChallan,
              company: CompanyModel(
                id: 1,
                name: 'DockRent Marine',
                slug: 'dockrent-marine',
                address: 'Willingdon Island, Kochi',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('DELIVERY CHALLAN'), findsOneWidget);
      expect(find.text('DockRent Marine'), findsOneWidget);
      expect(find.text('Challan #: DC-0001'), findsOneWidget);
      expect(find.text('Orange safety jacket'), findsOneWidget);
      expect(find.text('Received By (Signature)'), findsOneWidget);
      expect(find.text('Authorized Signatory'), findsOneWidget);
    });
  });

  group('DeliveryChallanView responsive breakpoints', () {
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
            home: const DeliveryChallanView(),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Delivery Challans'), findsWidgets);
        expect(find.text('DC-0001'), findsOneWidget);
      });
    }
  });
}
