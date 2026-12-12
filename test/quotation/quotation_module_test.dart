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
import 'package:dockrent_app/ui/views/home/home_viewmodel.dart';
import 'package:dockrent_app/ui/views/masters/models/tax_rate_model.dart';
import 'package:dockrent_app/ui/views/masters/models/unit_model.dart';
import 'package:dockrent_app/ui/views/masters/services/masters_service.dart';
import 'package:dockrent_app/ui/views/products/models/product_model.dart';
import 'package:dockrent_app/ui/views/products/services/product_service.dart';
import 'package:dockrent_app/ui/views/quotation/models/quotation_model.dart';
import 'package:dockrent_app/ui/views/quotation/quotation_detail_view.dart';
import 'package:dockrent_app/ui/views/quotation/quotation_form_view.dart';
import 'package:dockrent_app/ui/views/quotation/quotation_print_preview_view.dart';
import 'package:dockrent_app/ui/views/quotation/quotation_view.dart';
import 'package:dockrent_app/ui/views/quotation/quotation_viewmodel.dart';
import 'package:dockrent_app/ui/views/quotation/services/quotation_service.dart';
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

class _FakeQuotationService extends Mock implements QuotationService {
  Future<PaginatedResult<QuotationModel>> Function({
    String? search,
    int? customerId,
    String? status,
    String? dateFrom,
    String? dateTo,
    int page,
    int perPage,
    String sortBy,
    String sortDirection,
  })? onGetQuotations;

  Future<QuotationModel> Function(int id)? onSend;
  Future<QuotationModel> Function(int id)? onAccept;
  Future<QuotationModel> Function(int id)? onReject;
  Future<void> Function(int id)? onDelete;

  @override
  Future<PaginatedResult<QuotationModel>> getQuotations({
    String? search,
    int? customerId,
    String? status,
    String? dateFrom,
    String? dateTo,
    int page = 1,
    int perPage = 15,
    String sortBy = 'quotation_date',
    String sortDirection = 'desc',
  }) {
    if (onGetQuotations != null) {
      return onGetQuotations!(
        search: search,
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
        items: [_sampleDraftQuotation],
        meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
      ),
    );
  }

  @override
  Future<QuotationModel> sendQuotation(int id) {
    if (onSend != null) return onSend!(id);
    return Future.value(_sampleSentQuotation);
  }

  @override
  Future<QuotationModel> acceptQuotation(int id) {
    if (onAccept != null) return onAccept!(id);
    return Future.value(_sampleAcceptedQuotation);
  }

  @override
  Future<QuotationModel> rejectQuotation(int id) {
    if (onReject != null) return onReject!(id);
    return Future.value(_sampleRejectedQuotation);
  }

  @override
  Future<void> deleteQuotation(int id) {
    if (onDelete != null) return onDelete!(id);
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

class _FakeMastersService extends Mock implements MastersService {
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
      items: [_samplePieceUnit, _sampleKgUnit],
      meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 100, total: 2),
    );
  }

  @override
  Future<PaginatedResult<TaxRateModel>> getTaxRates({
    String? search,
    bool? isActive,
    int page = 1,
    int perPage = 15,
    String sortBy = 'rate',
    String sortDirection = 'asc',
  }) async {
    return const PaginatedResult(
      items: [_sampleTaxRate],
      meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 100, total: 1),
    );
  }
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

const _sampleCustomer = CustomerModel(
  id: 10,
  customerCode: 'CUST-010',
  name: 'Harbor Marine Co',
  phone: '9876543210',
  email: 'harbor@example.com',
  billingAddress: 'Pier 1, Kochi',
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

const _sampleTaxRate = TaxRateModel(
  id: 1,
  name: 'GST 18%',
  code: 'GST18',
  rate: 18.0,
);

const _samplePieceProduct = ProductModel(
  id: 101,
  productCode: 'PRD-101',
  name: 'Life Jacket',
  unitId: 1,
  taxRateId: 1,
  unit: _samplePieceUnit,
  sellingPrice: 800.0,
  trackInventory: true,
  isActive: true,
);

const _sampleDecimalProduct = ProductModel(
  id: 102,
  productCode: 'PRD-102',
  name: 'Marine Rope',
  unitId: 2,
  taxRateId: 1,
  unit: _sampleKgUnit,
  sellingPrice: 150.0,
  trackInventory: true,
  isActive: true,
);

const _sampleDraftQuotation = QuotationModel(
  id: 1,
  companyId: 1,
  quotationNumber: 'QUO-0001',
  customerId: 10,
  customerName: 'Harbor Marine Co',
  customerPhone: '9876543210',
  customerEmail: 'harbor@example.com',
  billingAddress: 'Pier 1, Kochi',
  shippingAddress: 'Pier 4, Kochi',
  quotationDate: '2026-11-30',
  validUntil: '2026-12-15',
  status: 'draft',
  isExpired: false,
  subtotal: 1600.0,
  discountType: 'fixed',
  discountValue: 100.0,
  discountAmount: 100.0,
  taxAmount: 288.0,
  grandTotal: 1788.0,
  notes: 'Handle carefully',
  termsAndConditions: 'Valid for 15 days',
  itemsCount: 1,
  creatorName: 'Admin User',
  items: [
    QuotationItemModel(
      id: 11,
      quotationId: 1,
      productId: 101,
      description: 'Life Jacket',
      quantity: 2,
      unitId: 1,
      unitName: 'PCS',
      unitPrice: 800.0,
      discountAmount: 0.0,
      taxRateId: 1,
      taxPercentage: 18.0,
      taxAmount: 288.0,
      lineTotal: 1888.0,
    ),
  ],
);

final _sampleSentQuotation = QuotationModel(
  id: 1,
  companyId: 1,
  quotationNumber: 'QUO-0001',
  customerId: 10,
  customerName: 'Harbor Marine Co',
  quotationDate: '2026-11-30',
  validUntil: '2026-12-15',
  status: 'sent',
  subtotal: 1600.0,
  taxAmount: 288.0,
  grandTotal: 1888.0,
  items: _sampleDraftQuotation.items,
);

final _sampleAcceptedQuotation = QuotationModel(
  id: 1,
  companyId: 1,
  quotationNumber: 'QUO-0001',
  customerId: 10,
  customerName: 'Harbor Marine Co',
  quotationDate: '2026-11-30',
  validUntil: '2026-12-15',
  status: 'accepted',
  subtotal: 1600.0,
  taxAmount: 288.0,
  grandTotal: 1888.0,
  items: _sampleDraftQuotation.items,
);

final _sampleRejectedQuotation = QuotationModel(
  id: 1,
  companyId: 1,
  quotationNumber: 'QUO-0001',
  customerId: 10,
  customerName: 'Harbor Marine Co',
  quotationDate: '2026-11-30',
  validUntil: '2026-12-15',
  status: 'rejected',
  subtotal: 1600.0,
  taxAmount: 288.0,
  grandTotal: 1888.0,
  items: _sampleDraftQuotation.items,
);

Map<String, dynamic> _quotationJson({
  int id = 1,
  String quotationNumber = 'QUO-0001',
  String status = 'draft',
  bool isExpired = false,
}) {
  return {
    'id': id,
    'company_id': 1,
    'quotation_number': quotationNumber,
    'customer_id': 10,
    'customer_name': 'Harbor Marine Co',
    'customer_phone': '9876543210',
    'customer_email': 'harbor@example.com',
    'billing_address': 'Pier 1, Kochi',
    'shipping_address': 'Pier 4, Kochi',
    'quotation_date': '2026-11-30',
    'valid_until': '2026-12-15',
    'status': status,
    'is_expired': isExpired,
    'subtotal': '1600.00',
    'discount_type': 'fixed',
    'discount_value': '100.00',
    'discount_amount': '100.00',
    'tax_amount': '288.00',
    'grand_total': '1788.00',
    'items_count': 1,
    'creator': {'id': 1, 'name': 'Admin User'},
    'items': [
      {
        'id': 11,
        'quotation_id': id,
        'product_id': 101,
        'description': 'Life Jacket',
        'quantity': '2.000',
        'unit_id': 1,
        'unit_name': 'PCS',
        'unit_price': '800.00',
        'discount_amount': '0.00',
        'tax_rate_id': 1,
        'tax_percentage': '18.00',
        'tax_amount': '288.00',
        'line_total': '1888.00',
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

Future<void> _setupShellServices({QuotationService? quotationService}) async {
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
  locator.registerSingleton<HomeViewModel>(HomeViewModel());
  locator.registerSingleton<QuotationService>(
    quotationService ?? _FakeQuotationService(),
  );
  locator.registerSingleton<CustomerService>(_FakeCustomerService());
  locator.registerSingleton<ProductService>(_FakeProductService());
  locator.registerSingleton<MastersService>(_FakeMastersService());
}

void main() {
  group('QuotationModel & QuotationItemModel', () {
    test('parses nullable fields, decimals, creator, and is_expired safely',
        () {
      final quotation = QuotationModel.fromJson(
        _quotationJson(status: 'sent', isExpired: true),
      );

      expect(quotation.id, 1);
      expect(quotation.quotationNumber, 'QUO-0001');
      expect(quotation.isSent, isTrue);
      expect(quotation.isExpired, isTrue);
      expect(quotation.displayCustomerName, 'Harbor Marine Co');
      expect(quotation.creatorName, 'Admin User');
      expect(quotation.formattedGrandTotal, '1788.00');
      expect(quotation.items, hasLength(1));
      expect(quotation.items.first.unitName, 'PCS');
      expect(quotation.items.first.taxPercentage, 18.0);
    });
  });

  group('QuotationService', () {
    test('CRUD, send, accept, reject, delete hit expected endpoints', () async {
      final requests = <String>[];
      final apiClient = ApiClient(
        config: AppConfig(baseUrl: 'http://test.local/api/v1'),
        tokenProvider: () => 'token',
        companyIdProvider: () => 1,
      );
      apiClient.dio.httpClientAdapter = _StubHttpAdapter((options) async {
        requests.add('${options.method} ${options.path}');
        if (options.method == 'GET' && options.path == '/quotations') {
          return _jsonResponse({
            'success': true,
            'message': 'OK',
            'data': [_quotationJson()],
            'meta': {
              'current_page': 1,
              'last_page': 1,
              'per_page': 15,
              'total': 1,
            },
          });
        }
        if (options.method == 'POST' && options.path == '/quotations') {
          return _jsonResponse({
            'success': true,
            'message': 'Created',
            'data': _quotationJson(id: 2, quotationNumber: 'QUO-0002'),
          }, 201);
        }
        if (options.method == 'PUT' && options.path == '/quotations/2') {
          return _jsonResponse({
            'success': true,
            'message': 'Updated',
            'data': _quotationJson(id: 2, quotationNumber: 'QUO-0002'),
          });
        }
        if (options.method == 'POST' && options.path == '/quotations/2/send') {
          return _jsonResponse({
            'success': true,
            'message': 'Sent',
            'data': _quotationJson(
              id: 2,
              quotationNumber: 'QUO-0002',
              status: 'sent',
            ),
          });
        }
        if (options.method == 'POST' &&
            options.path == '/quotations/2/accept') {
          return _jsonResponse({
            'success': true,
            'message': 'Accepted',
            'data': _quotationJson(
              id: 2,
              quotationNumber: 'QUO-0002',
              status: 'accepted',
            ),
          });
        }
        if (options.method == 'POST' &&
            options.path == '/quotations/2/reject') {
          return _jsonResponse({
            'success': true,
            'message': 'Rejected',
            'data': _quotationJson(
              id: 2,
              quotationNumber: 'QUO-0002',
              status: 'rejected',
            ),
          });
        }
        if (options.method == 'DELETE' && options.path == '/quotations/2') {
          return _jsonResponse({
            'success': true,
            'message': 'Deleted',
            'data': null,
          });
        }
        return _jsonResponse({'success': false, 'message': 'Not found'}, 404);
      });

      final service = QuotationService(apiClient: apiClient);

      final list = await service.getQuotations(search: 'QUO');
      expect(list.items, hasLength(1));

      final created = await service.createQuotation(
        customerName: 'Walk-in',
        quotationDate: '2026-11-30',
        items: const [
          QuotationItemInput(
              description: 'Custom', quantity: 1, unitPrice: 100),
        ],
      );
      expect(created.id, 2);

      await service.updateQuotation(
        2,
        customerName: 'Walk-in',
        quotationDate: '2026-11-30',
        items: const [
          QuotationItemInput(
              description: 'Custom', quantity: 2, unitPrice: 100),
        ],
      );
      final sent = await service.sendQuotation(2);
      expect(sent.isSent, isTrue);

      final accepted = await service.acceptQuotation(2);
      expect(accepted.isAccepted, isTrue);

      final rejected = await service.rejectQuotation(2);
      expect(rejected.isRejected, isTrue);

      await service.deleteQuotation(2);

      expect(requests, [
        'GET /quotations',
        'POST /quotations',
        'PUT /quotations/2',
        'POST /quotations/2/send',
        'POST /quotations/2/accept',
        'POST /quotations/2/reject',
        'DELETE /quotations/2',
      ]);
    });

    test('maps 409 and 422 ApiException errors cleanly', () async {
      final apiClient = ApiClient(
        config: AppConfig(baseUrl: 'http://test.local/api/v1'),
        tokenProvider: () => 'token',
        companyIdProvider: () => 1,
      );
      apiClient.dio.httpClientAdapter = _StubHttpAdapter((options) async {
        if (options.path.endsWith('/send')) {
          return _jsonResponse({
            'success': false,
            'message': 'Quotation has expired.',
          }, 409);
        }
        return _jsonResponse({
          'success': false,
          'message': 'Validation failed.',
          'errors': {
            'customer_name': ['Customer or recipient name is required.'],
          },
        }, 422);
      });

      final service = QuotationService(apiClient: apiClient);

      await expectLater(
        () => service.sendQuotation(1),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 409),
        ),
      );

      await expectLater(
        () => service.createQuotation(
          quotationDate: '2026-11-30',
          items: const [
            QuotationItemInput(description: 'X', quantity: 1, unitPrice: 10),
          ],
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 422)
              .having(
                (e) => e.fieldError('customer_name'),
                'customer_name',
                'Customer or recipient name is required.',
              ),
        ),
      );
    });
  });

  group('QuotationViewModel', () {
    test('ignores stale list responses across onCompanyChanged()', () async {
      final firstCompleter = Completer<PaginatedResult<QuotationModel>>();
      final secondCompleter = Completer<PaginatedResult<QuotationModel>>();
      var callCount = 0;

      final fakeService = _FakeQuotationService()
        ..onGetQuotations = ({
          String? search,
          int? customerId,
          String? status,
          String? dateFrom,
          String? dateTo,
          int page = 1,
          int perPage = 15,
          String sortBy = 'quotation_date',
          String sortDirection = 'desc',
        }) {
          callCount++;
          return callCount == 1
              ? firstCompleter.future
              : secondCompleter.future;
        };

      final vm = QuotationViewModel(
        quotationService: fakeService,
        customerService: _FakeCustomerService(),
        productService: _FakeProductService(),
        mastersService: _FakeMastersService(),
      );

      final initialFuture = vm.init();
      final refreshFuture = vm.onCompanyChanged();

      secondCompleter.complete(
        const PaginatedResult(
          items: [
            QuotationModel(
              id: 99,
              quotationNumber: 'QUO-NEW',
              customerName: 'New Co Client',
              quotationDate: '2026-11-30',
              status: 'draft',
            ),
          ],
          meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
        ),
      );
      await refreshFuture;

      firstCompleter.complete(
        const PaginatedResult(
          items: [_sampleDraftQuotation],
          meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
        ),
      );
      await initialFuture;

      expect(vm.quotations, hasLength(1));
      expect(vm.quotations.first.quotationNumber, 'QUO-NEW');
    });

    test('send, accept, reject, delete, and 409 refresh update state',
        () async {
      List<QuotationModel> stored = [_sampleDraftQuotation];
      final fakeService = _FakeQuotationService()
        ..onGetQuotations = ({
          String? search,
          int? customerId,
          String? status,
          String? dateFrom,
          String? dateTo,
          int page = 1,
          int perPage = 15,
          String sortBy = 'quotation_date',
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
        ..onSend = (id) async {
          stored = [_sampleSentQuotation];
          return _sampleSentQuotation;
        }
        ..onAccept = (id) async {
          throw const ApiException(
            message: 'Quotation already accepted.',
            statusCode: 409,
          );
        }
        ..onReject = (id) async {
          stored = [_sampleRejectedQuotation];
          return _sampleRejectedQuotation;
        }
        ..onDelete = (id) async {
          stored = [];
        };

      final vm = QuotationViewModel(
        quotationService: fakeService,
        customerService: _FakeCustomerService(),
        productService: _FakeProductService(),
        mastersService: _FakeMastersService(),
      );

      await vm.init();
      expect(await vm.sendQuotation(_sampleDraftQuotation), isNull);
      expect(vm.quotations.first.isSent, isTrue);

      final conflictErr = await vm.acceptQuotation(_sampleSentQuotation);
      expect(conflictErr, 'Quotation already accepted.');

      expect(await vm.rejectQuotation(_sampleSentQuotation), isNull);
      expect(vm.quotations.first.isRejected, isTrue);

      expect(await vm.deleteQuotation(_sampleDraftQuotation), isNull);
      expect(vm.quotations, isEmpty);
    });
  });

  group('QuotationFormView', () {
    testWidgets(
      'supports unregistered mode, decimal validation, multiple items, and 422 error mapping',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: QuotationFormView(
                customers: const [_sampleCustomer],
                products: const [_samplePieceProduct, _sampleDecimalProduct],
                units: const [_samplePieceUnit, _sampleKgUnit],
                taxRates: const [_sampleTaxRate],
                onSave: ({
                  int? id,
                  int? customerId,
                  String? customerName,
                  String? customerPhone,
                  String? customerEmail,
                  String? billingAddress,
                  String? shippingAddress,
                  required String quotationDate,
                  String? validUntil,
                  String? discountType,
                  double discountValue = 0.0,
                  String? notes,
                  String? termsAndConditions,
                  required List<QuotationItemInput> items,
                }) async {
                  throw const ApiException(
                    message: 'Validation error',
                    statusCode: 422,
                    errors: {
                      'customer_name': ['Customer name is invalid.'],
                    },
                  );
                },
              ),
            ),
          ),
        );

        await tester.tap(find.text('Unregistered Customer'));
        await tester.pumpAndSettle();
        expect(find.text('Customer Name *'), findsOneWidget);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Customer Name *'),
          'Walk-in Client',
        );

        // Add second item row
        await tester.tap(find.text('Add Item'));
        await tester.pumpAndSettle();

        // Enter fractional quantity on non-decimal PCS product (Life Jacket)
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Quantity (PCS) *').first,
          '1.5',
        );
        await tester.tap(find.text('Create Draft'));
        await tester.pumpAndSettle();

        expect(
            find.text('Unit Pieces does not allow decimals.'), findsOneWidget);

        // Fix quantity & remove second empty custom row, then trigger 422
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Quantity (PCS) *').first,
          '2',
        );
        final removeFinder = find.byTooltip('Remove Item').last;
        await tester.ensureVisible(removeFinder);
        await tester.tap(removeFinder);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Create Draft'));
        await tester.pumpAndSettle();

        expect(find.text('Customer name is invalid.'), findsOneWidget);
      },
    );
  });

  group('QuotationDetailView & QuotationPrintPreviewView', () {
    testWidgets(
      'shows Draft actions -> Sent actions -> Accepted read-only',
      (tester) async {
        QuotationModel current = _sampleDraftQuotation;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: QuotationDetailView(
                quotationId: 1,
                onLoad: (id) async => current,
                onEdit: (_) async {},
                onSend: (_) async {
                  current = _sampleSentQuotation;
                  return null;
                },
                onAccept: (_) async {
                  current = _sampleAcceptedQuotation;
                  return null;
                },
                onReject: (_) async => null,
                onDelete: (_) async => null,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byTooltip('Printable Quotation'), findsOneWidget);
        expect(find.text('Edit'), findsOneWidget);
        expect(find.text('Send'), findsOneWidget);
        expect(find.text('Delete'), findsOneWidget);

        await tester.ensureVisible(find.text('Send'));
        await tester.tap(find.text('Send'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Send').last);
        await tester.pumpAndSettle();

        expect(find.text('Accept'), findsOneWidget);
        expect(find.text('Reject'), findsOneWidget);
        expect(find.text('Edit'), findsNothing);

        await tester.ensureVisible(find.text('Accept'));
        await tester.tap(find.text('Accept'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Accept').last);
        await tester.pumpAndSettle();

        expect(find.text('Accepted'), findsWidgets);
        expect(find.text('Accept'), findsNothing);
        expect(find.text('Reject'), findsNothing);
      },
    );

    testWidgets('QuotationPrintPreviewView renders A4 quotation layout',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: QuotationPrintPreviewView(
              quotation: _sampleDraftQuotation,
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

      expect(find.text('QUOTATION'), findsOneWidget);
      expect(find.text('DockRent Marine'), findsOneWidget);
      expect(find.text('Quotation #: QUO-0001'), findsOneWidget);
      expect(find.text('Life Jacket'), findsOneWidget);
      expect(find.text('Customer Acceptance'), findsOneWidget);
      expect(find.text('Authorized Signatory'), findsOneWidget);
    });
  });

  group('QuotationView responsive breakpoints', () {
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
            home: const QuotationView(),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Quotations'), findsWidgets);
        expect(find.text('QUO-0001'), findsOneWidget);
      });
    }
  });
}
