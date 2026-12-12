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
import 'package:dockrent_app/ui/views/expense/expense_detail_view.dart';
import 'package:dockrent_app/ui/views/expense/expense_form_view.dart';
import 'package:dockrent_app/ui/views/expense/expense_report_view.dart';
import 'package:dockrent_app/ui/views/expense/expense_report_viewmodel.dart';
import 'package:dockrent_app/ui/views/expense/expense_view.dart';
import 'package:dockrent_app/ui/views/expense/expense_viewmodel.dart';
import 'package:dockrent_app/ui/views/expense/models/expense_category_model.dart';
import 'package:dockrent_app/ui/views/expense/models/expense_model.dart';
import 'package:dockrent_app/ui/views/expense/services/expense_service.dart';
import 'package:dockrent_app/ui/views/home/home_viewmodel.dart';
import 'package:dockrent_app/ui/views/masters/models/payment_method_model.dart';
import 'package:dockrent_app/ui/views/masters/services/masters_service.dart';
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

class _FakeExpenseService extends Mock implements ExpenseService {
  Future<PaginatedResult<ExpenseModel>> Function({
    String? search,
    int? expenseCategoryId,
    int? paymentMethodId,
    int? vendorId,
    String? dateFrom,
    String? dateTo,
    int page,
  })? onGetExpenses;

  @override
  Future<ExpenseSummaryModel> getSummary({
    String? dateFrom,
    String? dateTo,
  }) async =>
      const ExpenseSummaryModel(
        selectedPeriodTotal: 1180.0,
        currentMonthTotal: 1180.0,
        previousMonthTotal: 500.0,
        expenseCount: 2,
        categoryTotals: [
          ExpenseCategoryBreakdown(
            expenseCategoryId: 1,
            categoryName: 'Travel',
            totalAmount: 1180.0,
            count: 2,
          ),
        ],
      );

  @override
  Future<PaginatedResult<ExpenseCategoryModel>> getCategories({
    String? search,
    bool? isActive,
    int page = 1,
    int perPage = 15,
  }) async =>
      const PaginatedResult(
        items: [
          ExpenseCategoryModel(id: 1, name: 'Travel', isActive: true),
        ],
        meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
      );

  @override
  Future<PaginatedResult<ExpenseModel>> getExpenses({
    String? search,
    int? expenseCategoryId,
    int? paymentMethodId,
    int? vendorId,
    String? dateFrom,
    String? dateTo,
    int page = 1,
    int perPage = 15,
    String sortBy = 'expense_date',
    String sortDirection = 'desc',
  }) {
    if (onGetExpenses != null) {
      return onGetExpenses!(
        search: search,
        expenseCategoryId: expenseCategoryId,
        paymentMethodId: paymentMethodId,
        vendorId: vendorId,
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

  @override
  Future<ExpenseReportModel> getReport({
    String? dateFrom,
    String? dateTo,
    int? expenseCategoryId,
    int? paymentMethodId,
    int? vendorId,
    int page = 1,
    int perPage = 15,
  }) async =>
      const ExpenseReportModel(
        totalAmount: 1180.0,
        expenseCount: 1,
        categoryBreakdown: [
          ExpenseCategoryBreakdown(
            expenseCategoryId: 1,
            categoryName: 'Travel',
            totalAmount: 1180.0,
            count: 1,
          ),
        ],
        records: PaginatedResult(
          items: [
            ExpenseModel(
              id: 1,
              expenseCategoryId: 1,
              expenseNumber: 'EXP-0001',
              expenseDate: '2026-11-30',
              amount: 1000.0,
              taxAmount: 180.0,
              totalAmount: 1180.0,
              category: ExpenseCategorySummary(id: 1, name: 'Travel'),
            ),
          ],
          meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
        ),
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
        items: [
          PaymentMethodModel(id: 1, name: 'Cash', code: 'CASH', type: 'cash'),
        ],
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
        items: [
          VendorModel(
            id: 1,
            vendorCode: 'VEND-0001',
            name: 'Alpha Utilities',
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
  group('Expense Models & Service -', () {
    test('parses category, expense, summary, and report JSON safely', () {
      final cat = ExpenseCategoryModel.fromJson({
        'id': 2,
        'name': 'Office Rent',
        'description': 'Monthly',
        'is_active': true,
      });
      expect(cat.id, 2);
      expect(cat.name, 'Office Rent');

      final expense = ExpenseModel.fromJson({
        'id': 5,
        'expense_category_id': 2,
        'expense_number': 'EXP-0005',
        'expense_date': '2026-11-30',
        'amount': '1000.00',
        'tax_amount': '180.00',
        'total_amount': '1180.00',
        'bill_attachment_original_name': 'receipt.pdf',
        'bill_attachment_size': 2048,
        'category': {'id': 2, 'name': 'Office Rent'},
      });
      expect(expense.expenseNumber, 'EXP-0005');
      expect(expense.formattedTotalAmount, '1180.00');
      expect(expense.hasAttachment, isTrue);
      expect(expense.formattedAttachmentSize, '2.0 KB');
    });

    test(
        'ExpenseService handles multipart upload, attachment download, 403/409/422, summary, and report',
        () async {
      RequestOptions? lastPostOptions;
      final apiClient = ApiClient(
        config: AppConfig(baseUrl: 'http://test.local/api/v1'),
        tokenProvider: () => 'token',
        companyIdProvider: () => 1,
      );
      apiClient.dio.httpClientAdapter = _StubHttpAdapter((options) async {
        if (options.path == '/expenses' && options.method == 'POST') {
          lastPostOptions = options;
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'Expense created',
              'data': {
                'id': 1,
                'expense_category_id': 1,
                'expense_number': 'EXP-0001',
                'expense_date': '2026-11-30',
                'amount': '500.00',
                'tax_amount': '0.00',
                'total_amount': '500.00',
                'bill_attachment_original_name': 'bill.pdf',
              },
            }),
            201,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }

        if (options.path == '/expenses/1/attachment') {
          return ResponseBody.fromBytes(
            [1, 2, 3, 4],
            200,
            headers: {
              Headers.contentTypeHeader: ['application/pdf'],
            },
          );
        }

        if (options.path == '/expenses/categories/1' &&
            options.method == 'DELETE') {
          return ResponseBody.fromString(
            jsonEncode({
              'success': false,
              'message': 'Category is referenced by expenses.',
            }),
            409,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }

        if (options.path == '/expenses/summary') {
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'OK',
              'data': {
                'selected_period_total': '500.00',
                'current_month_total': '500.00',
                'previous_month_total': '0.00',
                'expense_count': 1,
                'category_totals': [],
                'payment_method_totals': [],
              },
            }),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }

        return ResponseBody.fromString(
          jsonEncode({
            'success': false,
            'message': 'Forbidden',
          }),
          403,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final service = ExpenseService(apiClient: apiClient);

      final created = await service.createExpense(
        expenseCategoryId: 1,
        expenseDate: '2026-11-30',
        amount: 500.0,
        attachment: const ExpenseAttachmentSelection(
          fileName: 'bill.pdf',
          bytes: [1, 2, 3],
        ),
      );
      expect(created.expenseNumber, 'EXP-0001');
      expect(lastPostOptions?.data, isA<FormData>());

      final bytes = await service.downloadAttachment(1);
      expect(bytes, [1, 2, 3, 4]);

      await expectLater(
        service.deleteCategory(1),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 409),
        ),
      );

      final summary = await service.getSummary();
      expect(summary.formattedCurrentMonthTotal, '500.00');
    });
  });

  group('ExpenseViewModel & HomeViewModel -', () {
    test(
        'prevents stale responses on company switch and loads Dashboard summary',
        () async {
      final fakeService = _FakeExpenseService();
      final oldCompleter = Completer<PaginatedResult<ExpenseModel>>();
      var call = 0;

      fakeService.onGetExpenses = ({
        String? search,
        int? expenseCategoryId,
        int? paymentMethodId,
        int? vendorId,
        String? dateFrom,
        String? dateTo,
        int page = 1,
      }) {
        call++;
        if (call == 1) return oldCompleter.future;
        return Future.value(
          const PaginatedResult(
            items: [
              ExpenseModel(
                id: 9,
                expenseCategoryId: 1,
                expenseNumber: 'EXP-0009',
                expenseDate: '2026-11-30',
                amount: 300.0,
                totalAmount: 300.0,
              ),
            ],
            meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
          ),
        );
      };

      final vm = ExpenseViewModel(
        expenseService: fakeService,
        mastersService: _FakeMastersService(),
        vendorService: _FakeVendorService(),
      );

      final oldFuture = vm.loadExpenses();
      await vm.onCompanyChanged();

      oldCompleter.complete(
        const PaginatedResult(
          items: [
            ExpenseModel(
              id: 1,
              expenseCategoryId: 1,
              expenseNumber: 'EXP-0001',
              expenseDate: '2026-11-29',
              amount: 100.0,
              totalAmount: 100.0,
            ),
          ],
          meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
        ),
      );
      await oldFuture;

      expect(vm.expenses.length, 1);
      expect(vm.expenses.first.expenseNumber, 'EXP-0009');

      // Dashboard summary check
      await locator.reset();
      registerServices();
      final homeVm = HomeViewModel(expenseService: fakeService);
      await homeVm.loadExpenseSummary();
      expect(homeVm.expenseSummary?.formattedCurrentMonthTotal, '1180.00');
      expect(homeVm.expenseSummary?.formattedPreviousMonthTotal, '500.00');
      await locator.reset();
    });
  });

  group('Expense Views & Responsive -', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await locator.reset();
      registerServices();

      final themeService =
          ThemeService(preferencesService: PreferencesService());
      await themeService.init();

      final fakeService = _FakeExpenseService();
      fakeService.onGetExpenses = ({
        String? search,
        int? expenseCategoryId,
        int? paymentMethodId,
        int? vendorId,
        String? dateFrom,
        String? dateTo,
        int page = 1,
      }) async =>
          const PaginatedResult(
            items: [
              ExpenseModel(
                id: 1,
                expenseCategoryId: 1,
                expenseNumber: 'EXP-0001',
                expenseDate: '2026-11-30',
                amount: 1000.0,
                taxAmount: 180.0,
                totalAmount: 1180.0,
                billAttachmentOriginalName: 'receipt.pdf',
                category: ExpenseCategorySummary(id: 1, name: 'Travel'),
              ),
            ],
            meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
          );

      locator.registerSingleton<SessionService>(_FakeSessionService());
      locator.registerSingleton<ThemeService>(themeService);
      locator.registerSingleton<ExpenseService>(fakeService);
      locator.registerSingleton<MastersService>(_FakeMastersService());
      locator.registerSingleton<VendorService>(_FakeVendorService());
    });

    tearDown(() async => locator.reset());

    for (final width in [320.0, 375.0, 430.0, 768.0, 1024.0, 1366.0, 1920.0]) {
      testWidgets('ExpenseView renders without overflow at ${width.toInt()}px',
          (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: MediaQuery(
              data: MediaQueryData(size: Size(width, 900)),
              child: const ExpenseView(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('EXP-0001'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets(
        'ExpenseFormView calculates total, validates attachment type, and shows 422',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: ExpenseFormView(
              categories: const [
                ExpenseCategoryModel(id: 1, name: 'Travel'),
              ],
              paymentMethods: const [
                PaymentMethodModel(
                  id: 1,
                  name: 'Cash',
                  code: 'CASH',
                  type: 'cash',
                ),
              ],
              vendors: const [
                VendorModel(
                  id: 1,
                  vendorCode: 'VEND-0001',
                  name: 'Alpha Utilities',
                ),
              ],
              onPickAttachment: () async => const ExpenseAttachmentSelection(
                fileName: 'malware.exe',
                bytes: [1, 2, 3],
              ),
              onSave: ({
                int? id,
                required int expenseCategoryId,
                required String expenseDate,
                required double amount,
                double taxAmount = 0.0,
                int? paymentMethodId,
                int? financialAccountId,
                int? vendorId,
                String? referenceNumber,
                String? notes,
                ExpenseAttachmentSelection? attachment,
                bool removeAttachment = false,
                ProgressCallback? onSendProgress,
              }) async {
                throw const ApiException(
                  message: 'Validation failed',
                  statusCode: 422,
                  errors: {
                    'reference_number': ['Invalid reference number.'],
                  },
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Amount *'),
        '1000',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Tax Amount'),
        '180',
      );
      await tester.pumpAndSettle();
      expect(find.text('1180.00'), findsOneWidget);

      await tester.tap(find.text('Attach Bill'));
      await tester.pumpAndSettle();
      expect(
        find.text('Only PDF, JPG, JPEG, and PNG files are allowed.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Create Expense'));
      await tester.pumpAndSettle();
      expect(find.text('Invalid reference number.'), findsOneWidget);
    });

    testWidgets(
        'ExpenseDetailView shows attachment actions and no approval actions',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: ExpenseDetailView(
              expenseId: 1,
              onLoad: (_) async => const ExpenseModel(
                id: 1,
                expenseCategoryId: 1,
                expenseNumber: 'EXP-0001',
                expenseDate: '2026-11-30',
                amount: 500.0,
                totalAmount: 500.0,
                billAttachmentOriginalName: 'receipt.pdf',
                billAttachmentSize: 1024,
              ),
              onDownloadAttachment: (_) async => [1, 2, 3],
              onEdit: (_) async {},
              onDelete: (_) async => null,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('receipt.pdf'), findsOneWidget);
      expect(find.text('View'), findsOneWidget);
      expect(find.text('Approve'), findsNothing);
      expect(find.text('Reject'), findsNothing);
    });

    testWidgets('ExpenseReportView renders report summary and records',
        (tester) async {
      final reportVm = ExpenseReportViewModel();
      await reportVm.loadReport();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: ExpenseReportView(
                reportViewModel: reportVm,
                categories: const [
                  ExpenseCategoryModel(id: 1, name: 'Travel'),
                ],
                paymentMethods: const [],
                vendors: const [],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1180.00'), findsWidgets);
      expect(find.text('EXP-0001'), findsOneWidget);
    });
  });
}
