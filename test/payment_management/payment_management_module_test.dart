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
import 'package:dockrent_app/ui/views/customer/models/customer_model.dart';
import 'package:dockrent_app/ui/views/customer/services/customer_service.dart';
import 'package:dockrent_app/ui/views/home/home_viewmodel.dart';
import 'package:dockrent_app/ui/views/masters/models/payment_method_model.dart';
import 'package:dockrent_app/ui/views/masters/services/masters_service.dart';
import 'package:dockrent_app/ui/views/payment_management/models/payment_model.dart';
import 'package:dockrent_app/ui/views/payment_management/payment_detail_view.dart';
import 'package:dockrent_app/ui/views/payment_management/payment_form_view.dart';
import 'package:dockrent_app/ui/views/payment_management/payment_management_view.dart';
import 'package:dockrent_app/ui/views/payment_management/payment_management_viewmodel.dart';
import 'package:dockrent_app/ui/views/payment_management/services/payment_service.dart';
import 'package:dockrent_app/ui/views/purchase/models/purchase_model.dart';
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

class _FakePaymentService extends Mock implements PaymentService {
  Future<PaginatedResult<PaymentModel>> Function({
    String? search,
    String? partyType,
    String? paymentType,
    int? customerId,
    int? vendorId,
    int? paymentMethodId,
    String? status,
    String? dateFrom,
    String? dateTo,
    int page,
    int perPage,
    String sortBy,
    String sortDirection,
  })? onGetPayments;

  Future<PaymentModel> Function(int paymentId)? onReverse;
  Future<PaymentModel> Function(int paymentId, int allocationId)?
      onRemoveAllocation;

  @override
  Future<PaginatedResult<PaymentModel>> getPayments({
    String? search,
    String? partyType,
    String? paymentType,
    int? customerId,
    int? vendorId,
    int? paymentMethodId,
    String? status,
    String? dateFrom,
    String? dateTo,
    int page = 1,
    int perPage = 15,
    String sortBy = 'payment_date',
    String sortDirection = 'desc',
  }) {
    if (onGetPayments != null) {
      return onGetPayments!(
        search: search,
        partyType: partyType,
        paymentType: paymentType,
        customerId: customerId,
        vendorId: vendorId,
        paymentMethodId: paymentMethodId,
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
        items: [_sampleReceipt],
        meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
      ),
    );
  }

  @override
  Future<PaymentSummaryModel> getSummary({
    String? dateFrom,
    String? dateTo,
  }) async =>
      const PaymentSummaryModel(
        totalReceipts: 1000.0,
        totalPayments: 500.0,
        unallocatedReceipts: 200.0,
        unallocatedPayments: 100.0,
        receiptCount: 1,
        paymentCount: 1,
      );

  @override
  Future<List<CustomerOutstandingModel>> getCustomerOutstanding({
    String? search,
  }) async =>
      const [
        CustomerOutstandingModel(
          customerId: 10,
          customerCode: 'CUST-010',
          name: 'Harbor Marine Co',
          invoicedTotal: 1888.0,
          paidTotal: 800.0,
          outstandingBalance: 1088.0,
          unallocatedCredits: 200.0,
        ),
      ];

  @override
  Future<List<VendorOutstandingModel>> getVendorOutstanding({
    String? search,
  }) async =>
      const [
        VendorOutstandingModel(
          vendorId: 20,
          vendorCode: 'VEND-020',
          name: 'Alpha Marine Supply',
          purchasesTotal: 800.0,
          paidTotal: 500.0,
          payableBalance: 300.0,
          unallocatedAdvances: 100.0,
        ),
      ];

  @override
  Future<PaymentModel> reversePayment(int paymentId) {
    if (onReverse != null) return onReverse!(paymentId);
    return Future.value(_sampleReversedReceipt);
  }

  @override
  Future<PaymentModel> removeAllocation(int paymentId, int allocationId) {
    if (onRemoveAllocation != null) {
      return onRemoveAllocation!(paymentId, allocationId);
    }
    return Future.value(_sampleUnallocatedReceipt);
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
  }) async =>
      const PaginatedResult(
        items: [_sampleCustomer],
        meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 100, total: 1),
      );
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
        items: [_sampleVendor],
        meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 100, total: 1),
      );
}

class _FakeMastersService extends Mock implements MastersService {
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

class _FakeInvoiceService extends Mock implements InvoiceService {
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
  }) async =>
      const PaginatedResult(
        items: [_sampleIssuedInvoice],
        meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 100, total: 1),
      );
}

class _FakePurchaseService extends Mock implements PurchaseService {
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
        items: [_sampleReceivedPurchase],
        meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 100, total: 1),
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
  isActive: true,
);

const _sampleVendor = VendorModel(
  id: 20,
  vendorCode: 'VEND-020',
  name: 'Alpha Marine Supply',
  isActive: true,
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

const _sampleIssuedInvoice = InvoiceModel(
  id: 100,
  invoiceNumber: 'INV-0100',
  customerId: 10,
  customerName: 'Harbor Marine Co',
  invoiceDate: '2026-11-30',
  status: 'issued',
  grandTotal: 1000.0,
  balanceAmount: 1000.0,
);

const _sampleReceivedPurchase = PurchaseModel(
  id: 200,
  vendorId: 20,
  purchaseNumber: 'PUR-0200',
  purchaseDate: '2026-11-29',
  status: 'received',
  grandTotal: 800.0,
);

const _sampleReceipt = PaymentModel(
  id: 1,
  companyId: 1,
  paymentNumber: 'PAY-0001',
  partyType: 'customer',
  customerId: 10,
  partyName: 'Harbor Marine Co',
  paymentType: 'receipt',
  paymentDate: '2026-11-30',
  totalAmount: 1000.0,
  allocatedAmount: 800.0,
  unallocatedAmount: 200.0,
  status: 'partially_allocated',
  creatorName: 'Admin User',
  allocations: [
    PaymentAllocationModel(
      id: 11,
      paymentId: 1,
      documentType: 'invoice',
      documentId: 100,
      documentNumber: 'INV-0100',
      allocatedAmount: 800.0,
    ),
  ],
  transactions: [
    PaymentTransactionModel(
      id: 21,
      paymentId: 1,
      paymentMethodId: 1,
      paymentMethodName: 'Cash',
      paymentMode: 'cash',
      amount: 1000.0,
      transactionDate: '2026-11-30',
    ),
  ],
);

const _sampleUnallocatedReceipt = PaymentModel(
  id: 1,
  companyId: 1,
  paymentNumber: 'PAY-0001',
  partyType: 'customer',
  customerId: 10,
  partyName: 'Harbor Marine Co',
  paymentType: 'receipt',
  paymentDate: '2026-11-30',
  totalAmount: 1000.0,
  allocatedAmount: 0.0,
  unallocatedAmount: 1000.0,
  status: 'unallocated',
);

const _sampleReversedReceipt = PaymentModel(
  id: 1,
  companyId: 1,
  paymentNumber: 'PAY-0001',
  partyType: 'customer',
  customerId: 10,
  partyName: 'Harbor Marine Co',
  paymentType: 'receipt',
  paymentDate: '2026-11-30',
  totalAmount: 1000.0,
  allocatedAmount: 0.0,
  unallocatedAmount: 0.0,
  status: 'reversed',
);

Map<String, dynamic> _paymentJson({
  int id = 1,
  String paymentNumber = 'PAY-0001',
  String status = 'partially_allocated',
}) {
  return {
    'id': id,
    'company_id': 1,
    'payment_number': paymentNumber,
    'party_type': 'customer',
    'customer_id': 10,
    'party_name': 'Harbor Marine Co',
    'payment_type': 'receipt',
    'payment_date': '2026-11-30',
    'total_amount': '1000.00',
    'allocated_amount': '800.00',
    'unallocated_amount': '200.00',
    'status': status,
    'allocations': const [],
    'transactions': const [],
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

Future<void> _setupShellServices({PaymentService? paymentService}) async {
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
  locator.registerSingleton<PaymentService>(
    paymentService ?? _FakePaymentService(),
  );
  locator.registerSingleton<CustomerService>(_FakeCustomerService());
  locator.registerSingleton<VendorService>(_FakeVendorService());
  locator.registerSingleton<MastersService>(_FakeMastersService());
  locator.registerSingleton<InvoiceService>(_FakeInvoiceService());
  locator.registerSingleton<PurchaseService>(_FakePurchaseService());
}

void main() {
  group('PaymentModel & Summary parsing', () {
    test('parses payment, summary, customer & vendor outstanding safely', () {
      final p = PaymentModel.fromJson(_paymentJson());
      expect(p.paymentNumber, 'PAY-0001');
      expect(p.canAllocate, isTrue);
      expect(p.formattedTotalAmount, '1000.00');

      final summary = PaymentSummaryModel.fromJson(const {
        'total_receipts': '1000.00',
        'total_payments': '500.00',
        'unallocated_receipts': '200.00',
        'unallocated_payments': '100.00',
        'receipt_count': 1,
        'payment_count': 1,
      });
      expect(summary.totalAllocated, 1200.0);
      expect(summary.totalUnallocated, 300.0);
    });
  });

  group('PaymentService', () {
    test('hits all payment endpoints and returns parsed responses', () async {
      final requests = <String>[];
      final apiClient = ApiClient(
        config: AppConfig(baseUrl: 'http://test.local/api/v1'),
        tokenProvider: () => 'token',
        companyIdProvider: () => 1,
      );
      apiClient.dio.httpClientAdapter = _StubHttpAdapter((options) async {
        requests.add('${options.method} ${options.path}');
        if (options.path == '/payments/summary') {
          return _jsonResponse({'success': true, 'data': const {}});
        }
        if (options.path == '/payments/customer-outstanding' ||
            options.path == '/payments/vendor-outstanding') {
          return _jsonResponse({'success': true, 'data': const []});
        }
        if (options.method == 'GET' && options.path == '/payments') {
          return _jsonResponse({
            'success': true,
            'data': [_paymentJson()],
            'meta': {
              'current_page': 1,
              'last_page': 1,
              'per_page': 15,
              'total': 1
            },
          });
        }
        return _jsonResponse({
          'success': true,
          'data': _paymentJson(id: 2, paymentNumber: 'PAY-0002'),
        });
      });

      final service = PaymentService(apiClient: apiClient);
      await service.getPayments();
      await service.createPayment(
        partyType: 'customer',
        customerId: 10,
        paymentDate: '2026-11-30',
        transactions: const [
          PaymentTransactionInput(paymentMethodId: 1, amount: 500),
        ],
      );
      await service.addAllocations(
        2,
        allocations: const [
          PaymentAllocationInput(
            documentType: 'invoice',
            documentId: 100,
            allocatedAmount: 200,
          ),
        ],
      );
      await service.removeAllocation(2, 11);
      await service.reversePayment(2);
      await service.getSummary();
      await service.getCustomerOutstanding();
      await service.getVendorOutstanding();

      expect(requests, [
        'GET /payments',
        'POST /payments',
        'POST /payments/2/allocations',
        'DELETE /payments/2/allocations/11',
        'POST /payments/2/reverse',
        'GET /payments/summary',
        'GET /payments/customer-outstanding',
        'GET /payments/vendor-outstanding',
      ]);
    });
  });

  group('PaymentManagementViewModel', () {
    test('ignores stale list responses across onCompanyChanged()', () async {
      final firstCompleter = Completer<PaginatedResult<PaymentModel>>();
      final secondCompleter = Completer<PaginatedResult<PaymentModel>>();
      var callCount = 0;

      final fakeService = _FakePaymentService()
        ..onGetPayments = ({
          String? search,
          String? partyType,
          String? paymentType,
          int? customerId,
          int? vendorId,
          int? paymentMethodId,
          String? status,
          String? dateFrom,
          String? dateTo,
          int page = 1,
          int perPage = 15,
          String sortBy = 'payment_date',
          String sortDirection = 'desc',
        }) {
          callCount++;
          return callCount == 1
              ? firstCompleter.future
              : secondCompleter.future;
        };

      final vm = PaymentManagementViewModel(
        paymentService: fakeService,
        customerService: _FakeCustomerService(),
        vendorService: _FakeVendorService(),
        mastersService: _FakeMastersService(),
        invoiceService: _FakeInvoiceService(),
        purchaseService: _FakePurchaseService(),
      );

      final initialFuture = vm.init();
      final refreshFuture = vm.onCompanyChanged();

      secondCompleter.complete(
        const PaginatedResult(
          items: [
            PaymentModel(
              id: 99,
              paymentNumber: 'PAY-NEW',
              partyName: 'New Co Party',
              paymentDate: '2026-11-30',
              status: 'completed',
            ),
          ],
          meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
        ),
      );
      await refreshFuture;

      firstCompleter.complete(
        const PaginatedResult(
          items: [_sampleReceipt],
          meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
        ),
      );
      await initialFuture;

      expect(vm.payments, hasLength(1));
      expect(vm.payments.first.paymentNumber, 'PAY-NEW');
    });
  });

  group('PaymentFormView & PaymentDetailView', () {
    testWidgets(
        'PaymentFormView switches Customer/Vendor and validates UPI reference',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: PaymentFormView(
              customers: const [_sampleCustomer],
              vendors: const [_sampleVendor],
              paymentMethods: const [_sampleCashMethod, _sampleUpiMethod],
              onLoadEligibleInvoices: (_) async => [_sampleIssuedInvoice],
              onLoadEligiblePurchases: (_) async => [_sampleReceivedPurchase],
              onSave: ({
                required partyType,
                customerId,
                vendorId,
                required paymentDate,
                notes,
                required transactions,
                allocations = const [],
              }) async =>
                  _sampleReceipt,
            ),
          ),
        ),
      );

      // Switch to Vendor Payment
      await tester.tap(find.text('Vendor Payment'));
      await tester.pumpAndSettle();
      expect(find.text('Record Payment'), findsOneWidget);

      // Select UPI method without reference -> validation error
      await tester.tap(find.text('Cash (Cash)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('UPI (UPI)').last);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Amount *').first,
        '500',
      );
      await tester.tap(find.text('Record Payment'));
      await tester.pumpAndSettle();

      expect(
          find.text('Reference number is required for UPI.'), findsOneWidget);
    });

    testWidgets(
        'PaymentFormView labels purchase total without due claim and preserves data on 422 allocation error',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: PaymentFormView(
              customers: const [_sampleCustomer],
              vendors: const [_sampleVendor],
              paymentMethods: const [_sampleCashMethod, _sampleUpiMethod],
              onLoadEligibleInvoices: (_) async => [_sampleIssuedInvoice],
              onLoadEligiblePurchases: (_) async => [_sampleReceivedPurchase],
              onSave: ({
                required partyType,
                customerId,
                vendorId,
                required paymentDate,
                notes,
                required transactions,
                allocations = const [],
              }) async {
                throw const ApiException(
                  message: 'The given data was invalid.',
                  statusCode: 422,
                  errors: {
                    'allocations.0.allocated_amount': [
                      'Allocated amount exceeds remaining purchase payable (500.00).'
                    ],
                  },
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('Vendor Payment'));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DropdownButtonFormField<int?>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Alpha Marine Supply').last);
      await tester.pumpAndSettle();

      expect(
        find.text('Purchase Total: 800.00 (Balance verified by server)'),
        findsOneWidget,
      );
      expect(find.textContaining('Due: 800.00'), findsNothing);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Amount *').first,
        '600',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Allocate').first,
        '600',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Record Payment'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining(
          'Allocated amount exceeds remaining purchase payable (500.00).',
        ),
        findsWidgets,
      );
      final amountField = tester.widget<TextFormField>(
        find.widgetWithText(TextFormField, 'Amount *').first,
      );
      final allocField = tester.widget<TextFormField>(
        find.widgetWithText(TextFormField, 'Allocate').first,
      );
      expect(amountField.controller?.text, '600');
      expect(allocField.controller?.text, '600');
    });

    testWidgets('PaymentDetailView reverses payment and becomes read-only',
        (tester) async {
      PaymentModel current = _sampleReceipt;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: PaymentDetailView(
              paymentId: 1,
              onLoad: (_) async => current,
              onLoadEligibleInvoices: (_) async => [_sampleIssuedInvoice],
              onLoadEligiblePurchases: (_) async => [_sampleReceivedPurchase],
              onAddAllocations: (_, __) async => null,
              onRemoveAllocation: (_, __) async => null,
              onReverse: (_) async {
                current = _sampleReversedReceipt;
                return null;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Allocate Advance'), findsOneWidget);
      expect(find.text('Reverse Payment'), findsOneWidget);

      await tester.ensureVisible(find.text('Reverse Payment'));
      await tester.tap(find.text('Reverse Payment'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reverse Payment').last);
      await tester.pumpAndSettle();

      expect(find.text('Reversed'), findsWidgets);
      expect(find.text('Allocate Advance'), findsNothing);
      expect(find.text('Reverse Payment'), findsNothing);
    });
  });

  group('PaymentManagementView responsive breakpoints', () {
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
            home: const PaymentManagementView(),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Payment Management'), findsWidgets);
        expect(find.text('Total Receipts'), findsOneWidget);
      });
    }
  });
}
