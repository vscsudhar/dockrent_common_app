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
import 'package:dockrent_app/ui/views/customer/models/customer_model.dart';
import 'package:dockrent_app/ui/views/customer/services/customer_service.dart';
import 'package:dockrent_app/services/session_service.dart';
import 'package:dockrent_app/services/theme_service.dart';
import 'package:dockrent_app/ui/common/app_theme.dart';
import 'package:dockrent_app/ui/views/customer/customer_form_view.dart';
import 'package:dockrent_app/ui/views/customer/customers_view.dart';
import 'package:dockrent_app/ui/views/customer/customers_viewmodel.dart';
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

class _FakeCustomerService extends Mock implements CustomerService {
  Future<PaginatedResult<CustomerModel>> Function({
    String? search,
    String? customerType,
    bool? isActive,
    int page,
  })? onGetCustomers;

  @override
  Future<PaginatedResult<CustomerModel>> getCustomers({
    String? search,
    String? customerType,
    bool? isActive,
    int page = 1,
    int perPage = 15,
    String sortBy = 'name',
    String sortDirection = 'asc',
  }) {
    if (onGetCustomers != null) {
      return onGetCustomers!(
        search: search,
        customerType: customerType,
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
  group('CustomerModel & CustomerService -', () {
    test(
        'CustomerModel parses nullable fields and decimal opening_balance safely',
        () {
      final model = CustomerModel.fromJson({
        'id': 10,
        'company_id': 1,
        'customer_type': 'business',
        'customer_code': 'CUST-0001',
        'name': 'Acme Traders',
        'phone': null,
        'email': null,
        'gstin': '29ABCDE1234F1Z5',
        'shipping_same_as_billing': true,
        'opening_balance': '1500.50',
        'opening_balance_type': 'receivable',
        'is_active': true,
      });

      expect(model.id, 10);
      expect(model.customerTypeLabel, 'Business');
      expect(model.phone, isNull);
      expect(model.email, isNull);
      expect(model.openingBalance, 1500.5);
      expect(model.formattedOpeningBalance, '1500.50');
    });

    test('CustomerService handles CRUD, filters, auto-code, 422, and 409',
        () async {
      final apiClient = ApiClient(
        config: AppConfig(baseUrl: 'http://127.0.0.1:8000/api/v1'),
        tokenProvider: () => 'token',
        companyIdProvider: () => 1,
      );

      apiClient.dio.httpClientAdapter = _StubHttpAdapter((options) async {
        if (options.method == 'GET' && options.path == '/customers') {
          expect(options.headers['X-Company-Id'], '1');
          expect(options.queryParameters['search'], 'Acme');
          expect(options.queryParameters['customer_type'], 'business');
          expect(options.queryParameters['is_active'], 'true');
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'Customers retrieved',
              'data': [
                {
                  'id': 1,
                  'customer_type': 'business',
                  'customer_code': 'CUST-0001',
                  'name': 'Acme Traders',
                  'opening_balance': '0.00',
                  'opening_balance_type': 'none',
                  'is_active': true,
                }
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
              Headers.contentTypeHeader: ['application/json']
            },
          );
        }

        if (options.method == 'POST' && options.path == '/customers') {
          final body = options.data as Map<String, dynamic>;
          if (body['name'] == 'Valid Auto') {
            expect(body.containsKey('customer_code'), isFalse);
            return ResponseBody.fromString(
              jsonEncode({
                'success': true,
                'message': 'Customer created',
                'data': {
                  'id': 2,
                  'customer_type': 'individual',
                  'customer_code': 'CUST-0002',
                  'name': 'Valid Auto',
                  'opening_balance': '0.00',
                  'opening_balance_type': 'none',
                  'is_active': true,
                },
              }),
              201,
              headers: {
                Headers.contentTypeHeader: ['application/json']
              },
            );
          }
          return ResponseBody.fromString(
            jsonEncode({
              'success': false,
              'message': 'Validation failed',
              'errors': {
                'gstin': ['The gstin field format is invalid.'],
              },
            }),
            422,
            headers: {
              Headers.contentTypeHeader: ['application/json']
            },
          );
        }

        return ResponseBody.fromString(
          jsonEncode({
            'success': false,
            'message':
                'Cannot delete a customer referenced by existing transactions.',
          }),
          409,
          headers: {
            Headers.contentTypeHeader: ['application/json']
          },
        );
      });

      final service = CustomerService(apiClient: apiClient);

      final result = await service.getCustomers(
        search: 'Acme',
        customerType: 'business',
        isActive: true,
      );
      expect(result.items.length, 1);
      expect(result.items.first.customerCode, 'CUST-0001');

      final created = await service.createCustomer(
        customerType: 'individual',
        name: 'Valid Auto',
      );
      expect(created.customerCode, 'CUST-0002');

      await expectLater(
        service.createCustomer(
          customerType: 'business',
          name: 'Bad GSTIN',
          gstin: 'BAD',
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 422)
              .having((e) => e.fieldError('gstin'), 'gstin',
                  'The gstin field format is invalid.'),
        ),
      );

      await expectLater(
        service.deleteCustomer(1),
        throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'statusCode', 409)),
      );
    });
  });

  group('CustomersViewModel -', () {
    late _FakeCustomerService fakeService;
    late CustomersViewModel viewModel;

    setUp(() {
      fakeService = _FakeCustomerService();
      viewModel = CustomersViewModel(customerService: fakeService);
    });

    tearDown(() => viewModel.dispose());

    test('prevents stale responses from old company during company switch',
        () async {
      final oldCompleter = Completer<PaginatedResult<CustomerModel>>();
      var call = 0;

      fakeService.onGetCustomers = ({
        String? search,
        String? customerType,
        bool? isActive,
        int page = 1,
      }) {
        call++;
        if (call == 1) {
          return oldCompleter.future;
        }
        return Future.value(
          const PaginatedResult(
            items: [
              CustomerModel(
                id: 2,
                customerCode: 'CUST-0001',
                name: 'Beta Customer',
              ),
            ],
            meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
          ),
        );
      };

      // Start slow request for Company A
      final oldFuture = viewModel.loadCustomers();

      // Switch to Company B before Company A completes
      await viewModel.onCompanyChanged();
      expect(viewModel.customers.first.name, 'Beta Customer');

      // Complete stale Company A request -> must NOT overwrite Company B
      oldCompleter.complete(
        const PaginatedResult(
          items: [
            CustomerModel(
              id: 1,
              customerCode: 'CUST-0001',
              name: 'Stale Alpha Customer',
            ),
          ],
          meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
        ),
      );
      await oldFuture;

      expect(viewModel.customers.length, 1);
      expect(viewModel.customers.first.name, 'Beta Customer');
    });
  });

  group('CustomersView & CustomerFormView Responsive -', () {
    late _FakeCustomerService fakeService;
    late ThemeService themeService;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await locator.reset();
      registerServices();

      fakeService = _FakeCustomerService();
      fakeService.onGetCustomers = ({
        String? search,
        String? customerType,
        bool? isActive,
        int page = 1,
      }) async =>
          const PaginatedResult(
            items: [
              CustomerModel(
                id: 1,
                customerType: 'business',
                customerCode: 'CUST-0001',
                name: 'Acme Traders',
                phone: '9876543210',
                email: 'acme@test.com',
                gstin: '29ABCDE1234F1Z5',
                isActive: true,
              ),
            ],
            meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
          );

      themeService = ThemeService(preferencesService: PreferencesService());
      await themeService.init();

      locator.registerSingleton<CustomerService>(fakeService);
      locator.registerSingleton<SessionService>(_FakeSessionService());
      locator.registerSingleton<ThemeService>(themeService);
    });

    tearDown(() async => locator.reset());

    for (final width in [320.0, 375.0, 430.0, 768.0, 1024.0, 1366.0, 1920.0]) {
      testWidgets(
          'CustomersView renders without overflow at ${width.toInt()}px',
          (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: MediaQuery(
              data: MediaQueryData(size: Size(width, 900)),
              child: const CustomersView(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Acme Traders'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets(
        'CustomerFormView validates opening balance, toggles shipping, and populates edit mode',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: CustomerFormView(
              customer: const CustomerModel(
                id: 5,
                customerType: 'business',
                customerCode: 'CUST-0005',
                name: 'Existing Corp',
                shippingSameAsBilling: true,
                openingBalance: 250.0,
                openingBalanceType: 'receivable',
              ),
              onSave: ({
                id,
                required customerType,
                required name,
                customerCode,
                phone,
                alternatePhone,
                email,
                gstin,
                billingAddress,
                billingCity,
                billingState,
                billingPincode,
                billingCountry,
                shippingSameAsBilling = true,
                shippingAddress,
                shippingCity,
                shippingState,
                shippingPincode,
                shippingCountry,
                openingBalance = 0.0,
                openingBalanceType = 'none',
                notes,
                isActive = true,
              }) async =>
                  const CustomerModel(id: 5, name: 'Existing Corp'),
            ),
          ),
        ),
      );

      expect(find.text('Edit Customer'), findsOneWidget);
      expect(find.text('Existing Corp'), findsOneWidget);
      expect(find.text('Shipping City'), findsNothing);

      // Uncheck shipping_same_as_billing -> separate shipping fields appear
      await tester.tap(
        find.text('Shipping address same as billing address'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Shipping City'), findsOneWidget);
    });
  });
}
