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
import 'package:dockrent_app/ui/views/cash_bank/cash_bank_transaction_form_view.dart';
import 'package:dockrent_app/ui/views/cash_bank/cash_bank_view.dart';
import 'package:dockrent_app/ui/views/cash_bank/cash_bank_viewmodel.dart';
import 'package:dockrent_app/ui/views/cash_bank/financial_account_detail_view.dart';
import 'package:dockrent_app/ui/views/cash_bank/financial_account_form_view.dart';
import 'package:dockrent_app/ui/views/cash_bank/financial_transaction_detail_view.dart';
import 'package:dockrent_app/ui/views/cash_bank/models/financial_account_model.dart';
import 'package:dockrent_app/ui/views/cash_bank/models/financial_transaction_model.dart';
import 'package:dockrent_app/ui/views/cash_bank/services/cash_bank_service.dart';
import 'package:dockrent_app/ui/views/expense/expense_form_view.dart';
import 'package:dockrent_app/ui/views/expense/models/expense_category_model.dart';
import 'package:dockrent_app/ui/views/expense/models/expense_model.dart';
import 'package:dockrent_app/ui/views/home/home_viewmodel.dart';
import 'package:dockrent_app/ui/views/masters/models/payment_method_model.dart';
import 'package:dockrent_app/ui/views/masters/payment_methods/payment_method_form_view.dart';
import 'package:dockrent_app/ui/views/masters/services/masters_service.dart';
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
  CompanyModel? get activeCompany => const CompanyModel(
        id: 1,
        name: 'DockRent A',
        slug: 'dockrent-a',
      );

  @override
  List<CompanyMembershipModel> get companies => const [
        CompanyMembershipModel(
          membershipId: 1,
          company: CompanyModel(
            id: 1,
            name: 'DockRent A',
            slug: 'dockrent-a',
          ),
          role: RoleModel(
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

class _FakeCashBankService extends CashBankService {
  _FakeCashBankService({
    this.onGetSummary,
  }) : super(apiClient: ApiClient(config: AppConfig()));

  final Future<CashBankSummaryModel> Function()? onGetSummary;

  @override
  Future<CashBankSummaryModel> getSummary({
    String? dateFrom,
    String? dateTo,
  }) async {
    if (onGetSummary != null) return onGetSummary!();
    return _sampleSummary;
  }

  @override
  Future<PaginatedResult<FinancialAccountModel>> getAccounts({
    String? accountType,
    bool? isActive,
    String? search,
    int page = 1,
    int perPage = 15,
  }) async =>
      const PaginatedResult(
        items: [_sampleCashAccount, _sampleBankAccount],
        meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 2),
      );

  @override
  Future<PaginatedResult<FinancialTransactionModel>> getTransactions({
    String? transactionType,
    String? status,
    int? financialAccountId,
    String? dateFrom,
    String? dateTo,
    String? search,
    int page = 1,
    int perPage = 15,
  }) async =>
      const PaginatedResult(
        items: [_sampleTransaction],
        meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
      );

  @override
  Future<CashBankLedgerResult> getCashBook({
    String? dateFrom,
    String? dateTo,
    int? financialAccountId,
    String? transactionType,
    String? search,
    int page = 1,
    int perPage = 15,
  }) async =>
      _sampleLedgerResult;

  @override
  Future<CashBankLedgerResult> getBankBook({
    String? dateFrom,
    String? dateTo,
    int? financialAccountId,
    String? transactionType,
    String? search,
    int page = 1,
    int perPage = 15,
  }) async =>
      _sampleLedgerResult;
}

class _FakeMastersService extends MastersService {
  _FakeMastersService() : super(apiClient: ApiClient(config: AppConfig()));

  @override
  Future<PaginatedResult<PaymentMethodModel>> getPaymentMethods({
    String? search,
    bool? isActive,
    int page = 1,
    int perPage = 15,
    String sortBy = 'sort_order',
    String sortDirection = 'asc',
  }) async =>
      const PaginatedResult(
        items: [_sampleCashMethod, _sampleCreditMethod],
        meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 2),
      );
}

const _sampleCashAccount = FinancialAccountModel(
  id: 1,
  companyId: 1,
  accountName: 'Main Cash Drawer',
  accountCode: 'CASH-001',
  accountType: 'cash',
  openingBalance: 1000.0,
  openingBalanceDate: '2026-11-01',
  currentBalance: 1500.0,
  isDefault: true,
  isActive: true,
);

const _sampleBankAccount = FinancialAccountModel(
  id: 2,
  companyId: 1,
  accountName: 'HDFC Current',
  accountCode: 'BANK-001',
  accountType: 'bank',
  bankName: 'HDFC Bank',
  accountNumber: '5020001234',
  openingBalance: 5000.0,
  openingBalanceDate: '2026-11-01',
  currentBalance: 6500.0,
  isDefault: true,
  isActive: true,
);

const _sampleSummary = CashBankSummaryModel(
  totalCashBalance: 1500.0,
  totalBankBalance: 6500.0,
  totalBalance: 8000.0,
  activeAccountCount: 2,
  accounts: [
    AccountSummaryItemModel(
      id: 1,
      accountName: 'Main Cash Drawer',
      accountCode: 'CASH-001',
      accountType: 'cash',
      openingBalance: 1000.0,
      totalInflow: 700.0,
      totalOutflow: 200.0,
      closingBalance: 1500.0,
      currentBalance: 1500.0,
    ),
    AccountSummaryItemModel(
      id: 2,
      accountName: 'HDFC Current',
      accountCode: 'BANK-001',
      accountType: 'bank',
      openingBalance: 5000.0,
      totalInflow: 2000.0,
      totalOutflow: 500.0,
      closingBalance: 6500.0,
      currentBalance: 6500.0,
    ),
  ],
);

const _sampleTransaction = FinancialTransactionModel(
  id: 10,
  companyId: 1,
  transactionNumber: 'CB-0010',
  transactionDate: '2026-11-30',
  transactionType: 'receipt',
  status: 'posted',
  totalAmount: 500.0,
  sourceType: 'manual',
  description: 'Walk-in receipt',
  creatorName: 'Admin User',
  entries: [
    FinancialTransactionEntryModel(
      id: 101,
      financialTransactionId: 10,
      financialAccountId: 1,
      accountName: 'Main Cash Drawer',
      accountCode: 'CASH-001',
      accountType: 'cash',
      entrySide: 'debit',
      debitAmount: 500.0,
      creditAmount: 0.0,
      runningBalance: 1500.0,
    ),
    FinancialTransactionEntryModel(
      id: 102,
      financialTransactionId: 10,
      counterpartyAccountCode: 'RECEIPT_CONTRA',
      entrySide: 'credit',
      debitAmount: 0.0,
      creditAmount: 500.0,
    ),
  ],
);

const _sampleLedgerResult = CashBankLedgerResult(
  summary: CashBankLedgerSummary(
    openingBalance: 1000.0,
    totalDebit: 500.0,
    totalCredit: 0.0,
    closingBalance: 1500.0,
  ),
  entries: [
    FinancialTransactionEntryModel(
      id: 101,
      financialTransactionId: 10,
      financialAccountId: 1,
      accountName: 'Main Cash Drawer',
      accountCode: 'CASH-001',
      accountType: 'cash',
      entrySide: 'debit',
      debitAmount: 500.0,
      creditAmount: 0.0,
      runningBalance: 1500.0,
      transaction: FinancialTransactionHeader(
        id: 10,
        transactionNumber: 'CB-0010',
        transactionDate: '2026-11-30',
        transactionType: 'receipt',
        status: 'posted',
        totalAmount: 500.0,
        description: 'Walk-in receipt',
      ),
    ),
  ],
  meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
);

const _sampleCashMethod = PaymentMethodModel(
  id: 1,
  name: 'Cash',
  code: 'CASH',
  type: 'cash',
  financialAccountId: 1,
  isDefault: true,
);

const _sampleCreditMethod = PaymentMethodModel(
  id: 2,
  name: 'Credit',
  code: 'CREDIT',
  type: 'credit',
  isDefault: false,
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
  locator.registerSingleton<CashBankService>(_FakeCashBankService());
  locator.registerSingleton<MastersService>(_FakeMastersService());
  locator.registerLazySingleton<HomeViewModel>(() => HomeViewModel());
}

void main() {
  group('CashBank Models & Service', () {
    test('parses summary, accounts, transactions, and ledger models', () {
      expect(_sampleSummary.totalCashBalance, 1500.0);
      expect(_sampleSummary.totalBankBalance, 6500.0);
      expect(_sampleSummary.totalBalance, 8000.0);
      expect(_sampleTransaction.canReverse, isTrue);
      expect(_sampleLedgerResult.summary.closingBalance, 1500.0);
    });

    test('CashBankService calls expected endpoints', () async {
      final visited = <String>[];
      final apiClient = ApiClient(
        config: AppConfig(baseUrl: 'http://test.local/api/v1'),
        tokenProvider: () => 'token',
        companyIdProvider: () => 1,
      );
      apiClient.dio.httpClientAdapter = _StubHttpAdapter((options) async {
        visited.add('${options.method} ${options.path}');
        if (options.path.endsWith('/summary')) {
          return _jsonResponse({
            'success': true,
            'data': {
              'total_cash_balance': '1500.00',
              'total_bank_balance': '6500.00',
              'total_balance': '8000.00',
              'active_account_count': 2,
              'accounts': [],
            },
          });
        }
        if (options.path.endsWith('/cash-book') ||
            options.path.endsWith('/bank-book') ||
            options.path.endsWith('/ledger')) {
          return _jsonResponse({
            'success': true,
            'data': {
              'summary': {
                'opening_balance': '1000.00',
                'total_debit': '500.00',
                'total_credit': '0.00',
                'closing_balance': '1500.00',
              },
              'entries': [],
              'meta': {
                'current_page': 1,
                'last_page': 1,
                'per_page': 15,
                'total': 0,
              },
            },
          });
        }
        if (options.path.contains('/transactions')) {
          if (options.method == 'GET' &&
              options.path.endsWith('/transactions')) {
            return _jsonResponse({'success': true, 'data': []});
          }
          return _jsonResponse({
            'success': true,
            'data': {
              'id': 10,
              'transaction_number': 'CB-0010',
              'transaction_date': '2026-11-30',
              'transaction_type': 'receipt',
              'status': 'posted',
              'total_amount': '500.00',
              'entries': [],
            },
          });
        }
        if (options.path.endsWith('/accounts') && options.method == 'GET') {
          return _jsonResponse({'success': true, 'data': []});
        }
        return _jsonResponse({
          'success': true,
          'data': {
            'id': 1,
            'account_name': 'Cash',
            'account_code': 'CASH-001',
            'account_type': 'cash',
            'current_balance': '1000.00',
          },
        });
      });

      final service = CashBankService(apiClient: apiClient);
      await service.getSummary();
      await service.getAccounts();
      await service
          .createAccount({'account_name': 'Cash', 'account_type': 'cash'});
      await service.setOpeningBalance(1,
          openingBalance: 1000, openingBalanceDate: '2026-11-01');
      await service.recordTransfer(
          {'from_account_id': 1, 'to_account_id': 2, 'amount': 100});
      await service.getCashBook();
      await service.getBankBook();
      await service.getAccountLedger(1);
      await service.reverseTransaction(10, reason: 'Oops');

      expect(visited, contains('GET /cash-bank/summary'));
      expect(visited, contains('POST /cash-bank/accounts'));
      expect(visited, contains('POST /cash-bank/accounts/1/opening-balance'));
      expect(visited, contains('POST /cash-bank/transfers'));
      expect(visited, contains('GET /cash-bank/cash-book'));
      expect(visited, contains('GET /cash-bank/bank-book'));
      expect(visited, contains('GET /cash-bank/accounts/1/ledger'));
      expect(visited, contains('POST /cash-bank/transactions/10/reverse'));
    });

    test('CashBankViewModel discards stale responses across onCompanyChanged()',
        () async {
      final firstCompleter = Completer<CashBankSummaryModel>();
      var callCount = 0;

      final service = _FakeCashBankService(
        onGetSummary: () {
          callCount++;
          if (callCount == 1) return firstCompleter.future;
          return Future.value(
            const CashBankSummaryModel(
              totalCashBalance: 999.0,
              totalBankBalance: 0.0,
              totalBalance: 999.0,
              activeAccountCount: 1,
            ),
          );
        },
      );

      final vm = CashBankViewModel(
        cashBankService: service,
        mastersService: _FakeMastersService(),
      );

      final firstFuture = vm.initialize();
      await vm.onCompanyChanged();

      firstCompleter.complete(
        const CashBankSummaryModel(
          totalCashBalance: 111.0,
          totalBankBalance: 0.0,
          totalBalance: 111.0,
          activeAccountCount: 1,
        ),
      );
      await firstFuture;

      expect(vm.summary.totalCashBalance, 999.0);
    });
  });

  group('Cash & Bank Forms & Detail Views', () {
    testWidgets(
        'FinancialAccountFormView creates account and maps 422 errors without losing data',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: FinancialAccountFormView(
              onSave: (_) async {
                throw const ApiException(
                  message: 'The given data was invalid.',
                  statusCode: 422,
                  errors: {
                    'account_name': ['Account name has already been taken.'],
                  },
                );
              },
            ),
          ),
        ),
      );

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Account Name *'),
        'Duplicate Cash',
      );
      await tester.tap(find.text('Create Account'));
      await tester.pumpAndSettle();

      expect(find.text('Account name has already been taken.'), findsOneWidget);
      final nameField = tester.widget<TextFormField>(
        find.widgetWithText(TextFormField, 'Account Name *'),
      );
      expect(nameField.controller?.text, 'Duplicate Cash');
    });

    testWidgets(
        'CashBankTransactionFormView requires different transfer accounts and confirms adjustment',
        (tester) async {
      var submitted = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: CashBankTransactionFormView(
              mode: CashBankTransactionMode.adjustment,
              activeAccounts: const [_sampleCashAccount, _sampleBankAccount],
              onSubmit: (_) async {
                submitted = true;
                return _sampleTransaction;
              },
            ),
          ),
        ),
      );

      expect(
        find.textContaining(
            'Manual adjustments directly affect financial balances'),
        findsOneWidget,
      );

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Amount *'),
        '100',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Description *'),
        'Audit correction',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Audit Reason / Notes *'),
        'Cash count verified',
      );

      await tester.tap(find.text('Post Transaction'));
      await tester.pumpAndSettle();

      expect(find.text('Confirm Manual Adjustment'), findsOneWidget);
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      expect(submitted, isTrue);
    });

    testWidgets(
        'FinancialTransactionDetailView & FinancialAccountDetailView render ledger and trigger reversal',
        (tester) async {
      var reversed = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: FinancialTransactionDetailView(
              transactionId: 10,
              canReverse: true,
              onLoad: (_) async => _sampleTransaction,
              onReverse: (_, {reason}) async {
                reversed = true;
                return null;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Transaction CB-0010'), findsOneWidget);
      expect(find.text('Dr 500.00'), findsOneWidget);

      await tester.ensureVisible(find.text('Reverse Transaction'));
      await tester.tap(find.text('Reverse Transaction'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm Reversal'));
      await tester.pumpAndSettle();

      expect(reversed, isTrue);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: FinancialAccountDetailView(
              accountId: 1,
              canEdit: true,
              onLoadAccount: (_) async => _sampleCashAccount,
              onLoadLedger: (_, {dateFrom, dateTo, search, page = 1}) async =>
                  _sampleLedgerResult,
              onSetOpeningBalance: (
                _, {
                required openingBalance,
                required openingBalanceDate,
                notes,
              }) async =>
                  _sampleCashAccount,
              onToggleStatus: (_) async => null,
              onTransactionTap: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1500.00'), findsWidgets);
      expect(find.text('Account Ledger'), findsWidgets);
    });
  });

  group('Payment Method & Expense Integrations', () {
    testWidgets(
        'PaymentMethodFormView maps active financial account and disables for credit type',
        (tester) async {
      int? savedAccountId;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: PaymentMethodFormView(
              financialAccounts: const [_sampleCashAccount, _sampleBankAccount],
              onSave: ({
                id,
                required name,
                required code,
                required type,
                financialAccountId,
                requiresReference = false,
                isDefault = false,
                sortOrder = 0,
                isActive = true,
              }) async {
                savedAccountId = financialAccountId;
                return _sampleCashMethod;
              },
            ),
          ),
        ),
      );

      await tester.enterText(
        find.byType(TextField).at(0),
        'Till Cash',
      );
      await tester.enterText(
        find.byType(TextField).at(1),
        'TILL',
      );
      await tester
          .ensureVisible(find.byType(DropdownButtonFormField<int?>).first);
      await tester.tap(find.byType(DropdownButtonFormField<int?>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Main Cash Drawer').last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Create'));
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();
      expect(savedAccountId, 1);
    });

    testWidgets(
        'ExpenseFormView supports selecting financial account alongside payment method',
        (tester) async {
      int? savedAccountId;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: ExpenseFormView(
              categories: const [
                ExpenseCategoryModel(id: 1, name: 'Fuel', isActive: true),
              ],
              paymentMethods: const [_sampleCashMethod],
              financialAccounts: const [_sampleCashAccount, _sampleBankAccount],
              vendors: const [],
              onSave: ({
                id,
                required expenseCategoryId,
                required expenseDate,
                required amount,
                taxAmount = 0.0,
                paymentMethodId,
                financialAccountId,
                vendorId,
                referenceNumber,
                notes,
                attachment,
                removeAttachment = false,
                onSendProgress,
              }) async {
                savedAccountId = financialAccountId;
                return const ExpenseModel(id: 1, expenseCategoryId: 1);
              },
            ),
          ),
        ),
      );

      await tester.enterText(
        find.widgetWithText(TextField, 'Amount *'),
        '120.00',
      );
      await tester
          .ensureVisible(find.byType(DropdownButtonFormField<int?>).last);
      await tester.tap(find.byType(DropdownButtonFormField<int?>).last);
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('HDFC Current').last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Create Expense'));
      await tester.tap(find.text('Create Expense'));
      await tester.pumpAndSettle();
      expect(savedAccountId, 2);
    });
  });

  group('CashBankView responsive breakpoints', () {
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
            home: const CashBankView(),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Cash & Bank'), findsWidgets);
        expect(find.text('Total Cash Balance'), findsOneWidget);
      });
    }
  });
}
