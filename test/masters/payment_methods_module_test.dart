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
import 'package:dockrent_app/ui/views/masters/models/payment_method_model.dart';
import 'package:dockrent_app/ui/views/masters/services/masters_service.dart';
import 'package:dockrent_app/services/session_service.dart';
import 'package:dockrent_app/services/theme_service.dart';
import 'package:dockrent_app/ui/common/app_theme.dart';
import 'package:dockrent_app/ui/views/masters/payment_methods/payment_method_form_view.dart';
import 'package:dockrent_app/ui/views/masters/payment_methods/payment_methods_view.dart';
import 'package:dockrent_app/ui/views/masters/payment_methods/payment_methods_viewmodel.dart';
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

class _FakeMastersService extends Mock implements MastersService {
  Future<PaginatedResult<PaymentMethodModel>> Function({
    String? search,
    bool? isActive,
    int page,
  })? onGetPaymentMethods;

  Future<PaymentMethodModel> Function(
    String name,
    String code,
    String type,
    bool requiresReference,
    bool isDefault,
    int sortOrder,
    bool isActive,
  )? onCreatePaymentMethod;

  @override
  Future<PaginatedResult<PaymentMethodModel>> getPaymentMethods({
    String? search,
    bool? isActive,
    int page = 1,
    int perPage = 15,
    String sortBy = 'sort_order',
    String sortDirection = 'asc',
  }) {
    if (onGetPaymentMethods != null) {
      return onGetPaymentMethods!(
        search: search,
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
  Future<PaymentMethodModel> createPaymentMethod({
    required String name,
    required String code,
    required String type,
    int? financialAccountId,
    bool requiresReference = false,
    bool isDefault = false,
    int sortOrder = 0,
    bool isActive = true,
  }) {
    return onCreatePaymentMethod!(
      name,
      code,
      type,
      requiresReference,
      isDefault,
      sortOrder,
      isActive,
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
  group('PaymentMethodModel & MastersService -', () {
    test('PaymentMethodModel parses JSON safely and exposes allowed types', () {
      final model = PaymentMethodModel.fromJson({
        'id': 1,
        'company_id': 1,
        'name': 'UPI QR',
        'code': 'UPI',
        'type': 'upi',
        'requires_reference': true,
        'is_default': true,
        'sort_order': 2,
        'is_active': true,
      });

      expect(model.id, 1);
      expect(model.type, 'upi');
      expect(model.typeLabel, 'UPI');
      expect(model.requiresReference, isTrue);
      expect(model.isDefault, isTrue);
      expect(model.sortOrder, 2);
      expect(
        PaymentMethodModel.allowedTypes,
        ['cash', 'upi', 'card', 'bank', 'cheque', 'credit', 'other'],
      );
    });

    test('MastersService handles Payment Methods CRUD, filters, 422, and 409',
        () async {
      final apiClient = ApiClient(
        config: AppConfig(baseUrl: 'http://127.0.0.1:8000/api/v1'),
        tokenProvider: () => 'token',
        companyIdProvider: () => 1,
      );

      apiClient.dio.httpClientAdapter = _StubHttpAdapter((options) async {
        if (options.method == 'GET' &&
            options.path == '/masters/payment-methods') {
          expect(options.headers['X-Company-Id'], '1');
          expect(options.queryParameters['search'], 'UPI');
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'Payment methods retrieved',
              'data': [
                {
                  'id': 1,
                  'name': 'UPI',
                  'code': 'UPI',
                  'type': 'upi',
                  'requires_reference': true,
                  'is_default': true,
                  'sort_order': 1,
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

        if (options.method == 'POST' &&
            options.path == '/masters/payment-methods') {
          return ResponseBody.fromString(
            jsonEncode({
              'success': false,
              'message': 'Validation failed',
              'errors': {
                'type': ['The selected type is invalid.'],
              },
            }),
            422,
            headers: {
              Headers.contentTypeHeader: ['application/json']
            },
          );
        }

        return ResponseBody.fromString(
          jsonEncode({'success': false, 'message': 'Method is in use.'}),
          409,
          headers: {
            Headers.contentTypeHeader: ['application/json']
          },
        );
      });

      final service = MastersService(apiClient: apiClient);

      final result = await service.getPaymentMethods(search: 'UPI');
      expect(result.items.length, 1);
      expect(result.items.first.requiresReference, isTrue);

      await expectLater(
        service.createPaymentMethod(
          name: 'Invalid',
          code: 'INV',
          type: 'crypto',
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 422)
              .having((e) => e.fieldError('type'), 'type',
                  'The selected type is invalid.'),
        ),
      );

      await expectLater(
        service.deletePaymentMethod(1),
        throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'statusCode', 409)),
      );
    });
  });

  group('PaymentMethodsViewModel -', () {
    late _FakeMastersService fakeService;
    late PaymentMethodsViewModel viewModel;

    setUp(() {
      fakeService = _FakeMastersService();
      viewModel = PaymentMethodsViewModel(mastersService: fakeService);
    });

    tearDown(() => viewModel.dispose());

    test('default switching refreshes list and company switch clears old data',
        () async {
      var listCall = 0;
      fakeService.onGetPaymentMethods = ({search, isActive, page = 1}) async {
        listCall++;
        if (listCall == 1) {
          return const PaginatedResult(
            items: [
              PaymentMethodModel(
                id: 1,
                name: 'Cash',
                code: 'CASH',
                type: 'cash',
                isDefault: true,
              ),
              PaymentMethodModel(
                id: 2,
                name: 'UPI',
                code: 'UPI',
                type: 'upi',
                isDefault: false,
              ),
            ],
            meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 2),
          );
        }

        return const PaginatedResult(
          items: [
            PaymentMethodModel(
              id: 1,
              name: 'Cash',
              code: 'CASH',
              type: 'cash',
              isDefault: false,
            ),
            PaymentMethodModel(
              id: 2,
              name: 'UPI',
              code: 'UPI',
              type: 'upi',
              isDefault: true,
            ),
          ],
          meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 2),
        );
      };

      fakeService.onCreatePaymentMethod = (
        name,
        code,
        type,
        requiresReference,
        isDefault,
        sortOrder,
        isActive,
      ) async =>
          PaymentMethodModel(
            id: 2,
            name: name,
            code: code,
            type: type,
            requiresReference: requiresReference,
            isDefault: isDefault,
            sortOrder: sortOrder,
            isActive: isActive,
          );

      await viewModel.loadPaymentMethods();
      expect(viewModel.paymentMethods.first.isDefault, isTrue);

      await viewModel.savePaymentMethod(
        name: 'UPI',
        code: 'UPI',
        type: 'upi',
        isDefault: true,
      );
      expect(viewModel.paymentMethods.first.isDefault, isFalse);
      expect(viewModel.paymentMethods.last.isDefault, isTrue);

      await viewModel.onCompanyChanged();
      expect(listCall, 3);
    });
  });

  group('PaymentMethodsView & PaymentMethodFormView Responsive -', () {
    late _FakeMastersService fakeService;
    late ThemeService themeService;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await locator.reset();
      registerServices();

      fakeService = _FakeMastersService();
      fakeService.onGetPaymentMethods = ({search, isActive, page = 1}) async =>
          const PaginatedResult(
            items: [
              PaymentMethodModel(
                id: 1,
                name: 'UPI QR',
                code: 'UPI',
                type: 'upi',
                requiresReference: true,
                isDefault: true,
                sortOrder: 1,
                isActive: true,
              ),
            ],
            meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
          );

      themeService = ThemeService(preferencesService: PreferencesService());
      await themeService.init();

      locator.registerSingleton<MastersService>(fakeService);
      locator.registerSingleton<SessionService>(_FakeSessionService());
      locator.registerSingleton<ThemeService>(themeService);
    });

    tearDown(() async => locator.reset());

    for (final width in [320.0, 375.0, 430.0, 768.0, 1024.0, 1366.0, 1920.0]) {
      testWidgets(
          'PaymentMethodsView renders without overflow at ${width.toInt()}px',
          (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: MediaQuery(
              data: MediaQueryData(size: Size(width, 900)),
              child: const PaymentMethodsView(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('UPI QR'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets(
        'PaymentMethodFormView enforces requires_reference, default->active, and 422 errors',
        (tester) async {
      bool? capturedRef;
      bool? capturedDefault;
      bool? capturedActive;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: PaymentMethodFormView(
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
                capturedRef = requiresReference;
                capturedDefault = isDefault;
                capturedActive = isActive;
                throw const ApiException(
                  statusCode: 422,
                  message: 'Validation failed',
                  errors: {
                    'code': ['The code has already been taken.'],
                  },
                );
              },
            ),
          ),
        ),
      );

      await tester.enterText(
        find.widgetWithText(TextField, 'Payment Method Name *'),
        'UPI QR',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Code *'),
        'UPI',
      );
      await tester.tap(find.text('Requires Reference Number'));
      await tester.tap(find.text('Default Payment Method'));
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();

      expect(capturedRef, isTrue);
      expect(capturedDefault, isTrue);
      expect(capturedActive, isTrue);
      expect(find.text('The code has already been taken.'), findsOneWidget);
    });
  });
}
