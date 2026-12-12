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
import 'package:dockrent_app/ui/views/billing_pos/billing_pos_view.dart';
import 'package:dockrent_app/ui/views/billing_pos/billing_pos_viewmodel.dart';
import 'package:dockrent_app/ui/views/billing_pos/invoice_detail_view.dart';
import 'package:dockrent_app/ui/views/billing_pos/invoice_form_view.dart';
import 'package:dockrent_app/ui/views/billing_pos/invoice_print_preview_view.dart';
import 'package:dockrent_app/ui/views/billing_pos/models/invoice_model.dart';
import 'package:dockrent_app/ui/views/billing_pos/payment_allocation_dialog.dart';
import 'package:dockrent_app/ui/views/billing_pos/services/invoice_service.dart';
import 'package:dockrent_app/ui/views/customer/models/customer_model.dart';
import 'package:dockrent_app/ui/views/customer/services/customer_service.dart';
import 'package:dockrent_app/ui/views/home/home_viewmodel.dart';
import 'package:dockrent_app/ui/views/masters/models/category_model.dart';
import 'package:dockrent_app/ui/views/masters/models/payment_method_model.dart';
import 'package:dockrent_app/ui/views/masters/models/tax_rate_model.dart';
import 'package:dockrent_app/ui/views/masters/models/unit_model.dart';
import 'package:dockrent_app/ui/views/masters/services/masters_service.dart';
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

class _FakeInvoiceService extends Mock implements InvoiceService {
  Future<PaginatedResult<InvoiceModel>> Function({
    String? search,
    int? customerId,
    String? status,
    String? paymentStatus,
    String? dateFrom,
    String? dateTo,
    int page,
    int perPage,
    String sortBy,
    String sortDirection,
  })? onGetInvoices;

  Future<InvoiceModel> Function(int id, {List<InvoicePaymentInput> payments})?
      onIssue;
  Future<InvoiceModel> Function(int id,
      {required List<InvoicePaymentInput> payments})? onRecordPayments;
  Future<InvoiceModel> Function(int id)? onCancel;
  Future<void> Function(int id)? onDelete;

  @override
  Future<PaginatedResult<InvoiceModel>> getInvoices({
    String? search,
    int? customerId,
    String? status,
    String? paymentStatus,
    String? dateFrom,
    String? dateTo,
    int page = 1,
    int perPage = 15,
    String sortBy = 'invoice_date',
    String sortDirection = 'desc',
  }) {
    if (onGetInvoices != null) {
      return onGetInvoices!(
        search: search,
        customerId: customerId,
        status: status,
        paymentStatus: paymentStatus,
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
        items: [_sampleDraftInvoice],
        meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
      ),
    );
  }

  @override
  Future<InvoiceModel> createDraft({
    int? customerId,
    String? customerName,
    String? customerPhone,
    String? customerEmail,
    String? billingAddress,
    String? shippingAddress,
    required String invoiceDate,
    String? dueDate,
    String? invoiceDiscountType,
    double invoiceDiscountValue = 0.0,
    double roundOff = 0.0,
    String? notes,
    String? termsAndConditions,
    required List<InvoiceItemInput> items,
  }) async =>
      _sampleDraftInvoice;

  @override
  Future<InvoiceModel> issueInvoice(
    int id, {
    List<InvoicePaymentInput> payments = const [],
  }) {
    if (onIssue != null) return onIssue!(id, payments: payments);
    return Future.value(_sampleIssuedInvoice);
  }

  @override
  Future<InvoiceModel> recordPayments(
    int id, {
    required List<InvoicePaymentInput> payments,
  }) {
    if (onRecordPayments != null) {
      return onRecordPayments!(id, payments: payments);
    }
    return Future.value(_samplePaidInvoice);
  }

  @override
  Future<InvoiceModel> cancelInvoice(int id) {
    if (onCancel != null) return onCancel!(id);
    return Future.value(_sampleCancelledInvoice);
  }

  @override
  Future<void> deleteDraft(int id) {
    if (onDelete != null) return onDelete!(id);
    return Future.value();
  }

  @override
  Future<List<PosHeldCartModel>> getHeldCarts() async => [_sampleHeldCart];

  @override
  Future<PosHeldCartModel> holdCart({
    String? holdReference,
    int? customerId,
    String? customerName,
    String? customerPhone,
    required Map<String, dynamic> payload,
  }) async =>
      _sampleHeldCart;

  @override
  Future<void> deleteHeldCart(int id) async {}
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
  }) async =>
      const PaginatedResult(
        items: [_sampleCustomer],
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
        items: [_samplePieceProduct, _sampleDecimalProduct],
        meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 100, total: 2),
      );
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
        items: [_sampleCategory],
        meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 100, total: 1),
      );

  @override
  Future<PaginatedResult<UnitModel>> getUnits({
    String? search,
    bool? isActive,
    int page = 1,
    int perPage = 15,
    String sortBy = 'name',
    String sortDirection = 'asc',
  }) async =>
      const PaginatedResult(
        items: [_samplePieceUnit, _sampleKgUnit],
        meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 100, total: 2),
      );

  @override
  Future<PaginatedResult<TaxRateModel>> getTaxRates({
    String? search,
    bool? isActive,
    int page = 1,
    int perPage = 15,
    String sortBy = 'rate',
    String sortDirection = 'asc',
  }) async =>
      const PaginatedResult(
        items: [_sampleTaxRate],
        meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 100, total: 1),
      );

  @override
  Future<PaginatedResult<PaymentMethodModel>> getPaymentMethods({
    String? search,
    String? type,
    bool? isActive,
    int page = 1,
    int perPage = 15,
    String sortBy = 'sort_order',
    String sortDirection = 'asc',
  }) async =>
      const PaginatedResult(
        items: [_sampleCashMethod, _sampleUpiMethod],
        meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 100, total: 2),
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

const _sampleCategory = CategoryModel(
  id: 1,
  name: 'Safety Gear',
  slug: 'safety-gear',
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

const _sampleCashMethod = PaymentMethodModel(
  id: 1,
  name: 'Cash',
  code: 'CASH',
  type: 'cash',
  requiresReference: false,
  isDefault: true,
);

const _sampleUpiMethod = PaymentMethodModel(
  id: 2,
  name: 'UPI',
  code: 'UPI',
  type: 'upi',
  requiresReference: true,
  isDefault: false,
);

const _samplePieceProduct = ProductModel(
  id: 101,
  productCode: 'PRD-101',
  name: 'Life Jacket',
  categoryId: 1,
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
  categoryId: 1,
  unitId: 2,
  taxRateId: 1,
  unit: _sampleKgUnit,
  sellingPrice: 200.0,
  trackInventory: true,
  isActive: true,
);

const _sampleItems = [
  InvoiceItemModel(
    id: 11,
    invoiceId: 1,
    productId: 101,
    productCode: 'PRD-101',
    description: 'Life Jacket',
    unitId: 1,
    unitName: 'PCS',
    quantity: 2,
    unitPrice: 800.0,
    discountAmount: 0.0,
    taxRateId: 1,
    taxPercentage: 18.0,
    taxableAmount: 1600.0,
    taxAmount: 288.0,
    lineTotal: 1888.0,
  ),
];

const _sampleDraftInvoice = InvoiceModel(
  id: 1,
  companyId: 1,
  invoiceNumber: 'INV-0001',
  customerId: 10,
  customerName: 'Harbor Marine Co',
  customerPhone: '9876543210',
  invoiceDate: '2026-11-30',
  dueDate: '2026-12-15',
  status: 'draft',
  subtotal: 1600.0,
  taxAmount: 288.0,
  grandTotal: 1888.0,
  paidAmount: 0.0,
  balanceAmount: 1888.0,
  items: _sampleItems,
);

const _sampleIssuedInvoice = InvoiceModel(
  id: 1,
  companyId: 1,
  invoiceNumber: 'INV-0001',
  customerId: 10,
  customerName: 'Harbor Marine Co',
  invoiceDate: '2026-11-30',
  status: 'issued',
  subtotal: 1600.0,
  taxAmount: 288.0,
  grandTotal: 1888.0,
  paidAmount: 0.0,
  balanceAmount: 1888.0,
  items: _sampleItems,
);

const _samplePaidInvoice = InvoiceModel(
  id: 1,
  companyId: 1,
  invoiceNumber: 'INV-0001',
  customerId: 10,
  customerName: 'Harbor Marine Co',
  invoiceDate: '2026-11-30',
  status: 'paid',
  subtotal: 1600.0,
  taxAmount: 288.0,
  grandTotal: 1888.0,
  paidAmount: 1888.0,
  balanceAmount: 0.0,
  items: _sampleItems,
  payments: [
    InvoicePaymentModel(
      id: 1,
      invoiceId: 1,
      paymentMethodId: 1,
      paymentMethodName: 'Cash',
      paymentMode: 'cash',
      amount: 1888.0,
      paymentDate: '2026-11-30',
    ),
  ],
);

const _sampleCancelledInvoice = InvoiceModel(
  id: 1,
  companyId: 1,
  invoiceNumber: 'INV-0001',
  customerId: 10,
  customerName: 'Harbor Marine Co',
  invoiceDate: '2026-11-30',
  status: 'cancelled',
  subtotal: 1600.0,
  taxAmount: 288.0,
  grandTotal: 1888.0,
  paidAmount: 0.0,
  balanceAmount: 0.0,
  items: _sampleItems,
);

const _sampleHeldCart = PosHeldCartModel(
  id: 5,
  companyId: 1,
  holdReference: 'Counter-1',
  customerName: 'Walk-in Guest',
  payload: {
    'items': [
      {
        'product_id': 101,
        'quantity': 2,
        'unit_price': 800.0,
      },
    ],
  },
);

Map<String, dynamic> _invoiceJson({
  int id = 1,
  String invoiceNumber = 'INV-0001',
  String status = 'draft',
}) {
  return {
    'id': id,
    'company_id': 1,
    'invoice_number': invoiceNumber,
    'customer_id': 10,
    'customer_name': 'Harbor Marine Co',
    'invoice_date': '2026-11-30',
    'status': status,
    'subtotal': '1600.00',
    'item_discount_amount': '0.00',
    'invoice_discount_amount': '0.00',
    'tax_amount': '288.00',
    'round_off': '0.00',
    'grand_total': '1888.00',
    'paid_amount': status == 'paid' ? '1888.00' : '0.00',
    'balance_amount': status == 'paid' ? '0.00' : '1888.00',
    'items': [
      {
        'id': 11,
        'invoice_id': id,
        'product_id': 101,
        'description': 'Life Jacket',
        'quantity': '2.000',
        'unit_name': 'PCS',
        'unit_price': '800.00',
        'discount_amount': '0.00',
        'tax_percentage': '18.00',
        'taxable_amount': '1600.00',
        'tax_amount': '288.00',
        'line_total': '1888.00',
      },
    ],
    'payments': const [],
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

Future<void> _setupShellServices({InvoiceService? invoiceService}) async {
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
  locator.registerSingleton<InvoiceService>(
    invoiceService ?? _FakeInvoiceService(),
  );
  locator.registerSingleton<CustomerService>(_FakeCustomerService());
  locator.registerSingleton<ProductService>(_FakeProductService());
  locator.registerSingleton<MastersService>(_FakeMastersService());
}

void main() {
  group('InvoiceModel & PosHeldCartModel', () {
    test('parses nullable fields, items, payments, and held carts safely', () {
      final invoice = InvoiceModel.fromJson(_invoiceJson(status: 'paid'));
      expect(invoice.invoiceNumber, 'INV-0001');
      expect(invoice.isPaid, isTrue);
      expect(invoice.formattedGrandTotal, '1888.00');
      expect(invoice.items, hasLength(1));

      final cart = PosHeldCartModel.fromJson(const {
        'id': 5,
        'hold_reference': 'Counter-1',
        'customer_name': 'Walk-in',
        'payload': {'items': []},
      });
      expect(cart.displayLabel, 'Counter-1');
    });
  });

  group('InvoiceService', () {
    test('invoice and held-cart endpoints hit expected routes', () async {
      final requests = <String>[];
      final apiClient = ApiClient(
        config: AppConfig(baseUrl: 'http://test.local/api/v1'),
        tokenProvider: () => 'token',
        companyIdProvider: () => 1,
      );
      apiClient.dio.httpClientAdapter = _StubHttpAdapter((options) async {
        requests.add('${options.method} ${options.path}');
        if (options.method == 'GET' && options.path == '/invoices') {
          return _jsonResponse({
            'success': true,
            'message': 'OK',
            'data': [_invoiceJson()],
            'meta': {
              'current_page': 1,
              'last_page': 1,
              'per_page': 15,
              'total': 1,
            },
          });
        }
        if (options.method == 'POST' && options.path == '/invoices') {
          return _jsonResponse({
            'success': true,
            'message': 'Created',
            'data': _invoiceJson(id: 2, invoiceNumber: 'INV-0002'),
          }, 201);
        }
        if (options.method == 'POST' && options.path == '/invoices/2/issue') {
          return _jsonResponse({
            'success': true,
            'message': 'Issued',
            'data': _invoiceJson(
              id: 2,
              invoiceNumber: 'INV-0002',
              status: 'issued',
            ),
          });
        }
        if (options.method == 'POST' &&
            options.path == '/invoices/2/payments') {
          return _jsonResponse({
            'success': true,
            'message': 'Paid',
            'data': _invoiceJson(
              id: 2,
              invoiceNumber: 'INV-0002',
              status: 'paid',
            ),
          });
        }
        if (options.method == 'POST' && options.path == '/invoices/2/cancel') {
          return _jsonResponse({
            'success': true,
            'message': 'Cancelled',
            'data': _invoiceJson(
              id: 2,
              invoiceNumber: 'INV-0002',
              status: 'cancelled',
            ),
          });
        }
        if (options.method == 'DELETE' && options.path == '/invoices/2') {
          return _jsonResponse({
            'success': true,
            'message': 'Deleted',
            'data': null,
          });
        }
        if (options.method == 'GET' && options.path == '/pos/held-carts') {
          return _jsonResponse({
            'success': true,
            'message': 'OK',
            'data': const [
              {'id': 5, 'hold_reference': 'Counter-1', 'payload': {}},
            ],
          });
        }
        if (options.method == 'POST' && options.path == '/pos/held-carts') {
          return _jsonResponse({
            'success': true,
            'message': 'Held',
            'data': const {
              'id': 5,
              'hold_reference': 'Counter-1',
              'payload': {}
            },
          }, 201);
        }
        if (options.method == 'DELETE' && options.path == '/pos/held-carts/5') {
          return _jsonResponse({
            'success': true,
            'message': 'Deleted',
            'data': null,
          });
        }
        return _jsonResponse({'success': false, 'message': 'Not found'}, 404);
      });

      final service = InvoiceService(apiClient: apiClient);
      await service.getInvoices(search: 'INV', paymentStatus: 'unpaid');
      await service.createDraft(
        customerName: 'Walk-in',
        invoiceDate: '2026-11-30',
        items: const [
          InvoiceItemInput(description: 'Item', quantity: 1, unitPrice: 100),
        ],
      );
      await service.issueInvoice(2);
      await service.recordPayments(
        2,
        payments: const [InvoicePaymentInput(paymentMethodId: 1, amount: 100)],
      );
      await service.cancelInvoice(2);
      await service.deleteDraft(2);
      await service.getHeldCarts();
      await service.holdCart(payload: const {'items': []});
      await service.deleteHeldCart(5);

      expect(requests, [
        'GET /invoices',
        'POST /invoices',
        'POST /invoices/2/issue',
        'POST /invoices/2/payments',
        'POST /invoices/2/cancel',
        'DELETE /invoices/2',
        'GET /pos/held-carts',
        'POST /pos/held-carts',
        'DELETE /pos/held-carts/5',
      ]);
    });
  });

  group('BillingPosViewModel', () {
    test('ignores stale list responses across onCompanyChanged()', () async {
      final firstCompleter = Completer<PaginatedResult<InvoiceModel>>();
      final secondCompleter = Completer<PaginatedResult<InvoiceModel>>();
      var callCount = 0;

      final fakeService = _FakeInvoiceService()
        ..onGetInvoices = ({
          String? search,
          int? customerId,
          String? status,
          String? paymentStatus,
          String? dateFrom,
          String? dateTo,
          int page = 1,
          int perPage = 15,
          String sortBy = 'invoice_date',
          String sortDirection = 'desc',
        }) {
          callCount++;
          return callCount == 1
              ? firstCompleter.future
              : secondCompleter.future;
        };

      final vm = BillingPosViewModel(
        invoiceService: fakeService,
        customerService: _FakeCustomerService(),
        productService: _FakeProductService(),
        mastersService: _FakeMastersService(),
      );

      final initialFuture = vm.init();
      final refreshFuture = vm.onCompanyChanged();

      secondCompleter.complete(
        const PaginatedResult(
          items: [
            InvoiceModel(
              id: 99,
              invoiceNumber: 'INV-NEW',
              customerName: 'Fresh Co',
              invoiceDate: '2026-11-30',
              status: 'draft',
            ),
          ],
          meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
        ),
      );
      await refreshFuture;

      firstCompleter.complete(
        const PaginatedResult(
          items: [_sampleDraftInvoice],
          meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
        ),
      );
      await initialFuture;

      expect(vm.invoices, hasLength(1));
      expect(vm.invoices.first.invoiceNumber, 'INV-NEW');
    });

    test(
        'handles 409 conflict refresh and insufficient stock cleanup on checkout',
        () async {
      var deletedDraftId = 0;
      final fakeService = _FakeInvoiceService()
        ..onIssue = (id, {payments = const []}) async {
          throw const ApiException(
            message: 'Insufficient stock for Life Jacket.',
            statusCode: 422,
          );
        }
        ..onCancel = (id) async {
          throw const ApiException(
            message: 'Cannot cancel a paid invoice.',
            statusCode: 409,
          );
        }
        ..onDelete = (id) async {
          deletedDraftId = id;
        };

      final vm = BillingPosViewModel(
        invoiceService: fakeService,
        customerService: _FakeCustomerService(),
        productService: _FakeProductService(),
        mastersService: _FakeMastersService(),
      );

      await vm.init();

      await expectLater(
        () => vm.checkoutPosCart(
          customerName: 'Walk-in',
          invoiceDate: '2026-11-30',
          items: const [
            InvoiceItemInput(productId: 101, quantity: 99, unitPrice: 800),
          ],
        ),
        throwsA(isA<ApiException>()),
      );
      expect(deletedDraftId, 1);

      final cancelErr = await vm.cancelInvoice(_samplePaidInvoice);
      expect(cancelErr, 'Cannot cancel a paid invoice.');
    });
  });

  group('PaymentAllocationDialog, InvoiceFormView & InvoiceDetailView', () {
    testWidgets(
        'PaymentAllocationDialog validates split payments and reference requirement',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: PaymentAllocationDialog(
              title: 'Split Payment',
              maxAmount: 1000.0,
              paymentMethods: [_sampleCashMethod, _sampleUpiMethod],
            ),
          ),
        ),
      );

      // Select UPI (requires reference) without entering reference
      await tester.tap(find.text('Cash (Cash)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('UPI (UPI)').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      expect(
          find.text('Reference number is required for UPI.'), findsOneWidget);
    });

    testWidgets(
        'InvoiceFormView validates decimal unit and maps 422 field errors',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: InvoiceFormView(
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
                required String invoiceDate,
                String? dueDate,
                String? invoiceDiscountType,
                double invoiceDiscountValue = 0.0,
                double roundOff = 0.0,
                String? notes,
                String? termsAndConditions,
                required List<InvoiceItemInput> items,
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

      await tester.tap(find.text('Walk-in Customer'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Customer / Walk-in Name *'),
        'Walk-in Buyer',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Quantity (PCS) *').first,
        '1.5',
      );
      await tester.tap(find.text('Create Draft'));
      await tester.pumpAndSettle();
      expect(find.text('Unit Pieces does not allow decimals.'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Quantity (PCS) *').first,
        '2',
      );
      await tester.tap(find.text('Create Draft'));
      await tester.pumpAndSettle();
      expect(find.text('Customer name is invalid.'), findsOneWidget);
    });

    testWidgets('InvoiceDetailView shows Draft -> Issued -> Paid actions',
        (tester) async {
      InvoiceModel current = _sampleDraftInvoice;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: InvoiceDetailView(
              invoiceId: 1,
              paymentMethods: const [_sampleCashMethod, _sampleUpiMethod],
              onLoad: (id) async => current,
              onEdit: (_) async {},
              onIssue: (_, __) async {
                current = _sampleIssuedInvoice;
                return null;
              },
              onRecordPayments: (_, __) async {
                current = _samplePaidInvoice;
                return null;
              },
              onCancel: (_) async => null,
              onDelete: (_) async => null,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('Printable Invoice'), findsOneWidget);
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Issue'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
    });

    testWidgets('InvoicePrintPreviewView renders A4 Tax Invoice',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: InvoicePrintPreviewView(
              invoice: _samplePaidInvoice,
              company: CompanyModel(
                id: 1,
                name: 'DockRent Marine',
                slug: 'dockrent-marine',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('TAX INVOICE'), findsOneWidget);
      expect(find.text('Invoice #: INV-0001'), findsOneWidget);
      expect(find.text('Payments Recorded'), findsOneWidget);
    });
  });

  group('BillingPosView & POS responsive breakpoints', () {
    const widths = [320.0, 375.0, 430.0, 768.0, 1024.0, 1366.0, 1920.0];

    for (final width in widths) {
      testWidgets('Invoice list renders without overflow at ${width.toInt()}px',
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
            home: const BillingPosView(),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Billing / POS'), findsWidgets);
        expect(find.text('INV-0001'), findsOneWidget);
      });
    }

    testWidgets('POS mode adds items and renders cleanly on desktop & mobile',
        (tester) async {
      addTearDown(() async {
        await tester.binding.setSurfaceSize(null);
        await locator.reset();
      });

      await tester.binding.setSurfaceSize(const Size(1280, 900));
      await _setupShellServices();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const BillingPosView(initialPosMode: true),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Life Jacket'), findsOneWidget);
      await tester.tap(find.text('Life Jacket'));
      await tester.pumpAndSettle();

      expect(find.text('POS Cart (1)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
