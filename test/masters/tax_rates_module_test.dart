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
import 'package:dockrent_app/ui/views/masters/models/tax_rate_model.dart';
import 'package:dockrent_app/ui/views/masters/services/masters_service.dart';
import 'package:dockrent_app/services/session_service.dart';
import 'package:dockrent_app/services/theme_service.dart';
import 'package:dockrent_app/ui/common/app_theme.dart';
import 'package:dockrent_app/ui/views/masters/tax_rates/tax_rate_form_view.dart';
import 'package:dockrent_app/ui/views/masters/tax_rates/tax_rates_view.dart';
import 'package:dockrent_app/ui/views/masters/tax_rates/tax_rates_viewmodel.dart';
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
  Future<PaginatedResult<TaxRateModel>> Function({
    String? search,
    bool? isActive,
    int page,
  })? onGetTaxRates;

  Future<TaxRateModel> Function(
    String name,
    String code,
    double rate,
    String taxType,
    bool isDefault,
    bool isActive,
  )? onCreateTaxRate;

  @override
  Future<PaginatedResult<TaxRateModel>> getTaxRates({
    String? search,
    bool? isActive,
    int page = 1,
    int perPage = 15,
    String sortBy = 'rate',
    String sortDirection = 'asc',
  }) {
    if (onGetTaxRates != null) {
      return onGetTaxRates!(search: search, isActive: isActive, page: page);
    }
    return Future.value(
      const PaginatedResult(
        items: [],
        meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 0),
      ),
    );
  }

  @override
  Future<TaxRateModel> createTaxRate({
    required String name,
    required String code,
    required double rate,
    String taxType = 'gst',
    bool isDefault = false,
    bool isActive = true,
  }) {
    return onCreateTaxRate!(name, code, rate, taxType, isDefault, isActive);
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
  group('TaxRateModel & MastersService -', () {
    test('TaxRateModel parses string/numeric rate and formats cleanly', () {
      final whole = TaxRateModel.fromJson({
        'id': 1,
        'company_id': 1,
        'name': 'GST 18%',
        'code': 'GST18',
        'rate': '18.00',
        'tax_type': 'gst',
        'is_default': true,
        'is_active': true,
      });

      expect(whole.rate, 18.0);
      expect(whole.formattedRate, '18%');
      expect(whole.isDefault, isTrue);

      final fractional = TaxRateModel.fromJson({
        'id': 2,
        'name': 'Custom 2.5%',
        'code': 'C25',
        'rate': 2.5,
        'tax_type': 'vat',
      });
      expect(fractional.formattedRate, '2.5%');
      expect(fractional.taxType, 'vat');
    });

    test('MastersService handles Tax Rates CRUD, filters, 422, and 409',
        () async {
      final apiClient = ApiClient(
        config: AppConfig(baseUrl: 'http://127.0.0.1:8000/api/v1'),
        tokenProvider: () => 'token',
        companyIdProvider: () => 1,
      );

      apiClient.dio.httpClientAdapter = _StubHttpAdapter((options) async {
        if (options.method == 'GET' && options.path == '/masters/tax-rates') {
          expect(options.headers['X-Company-Id'], '1');
          expect(options.queryParameters['search'], 'GST');
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'Tax rates retrieved',
              'data': [
                {
                  'id': 1,
                  'name': 'GST 18%',
                  'code': 'GST18',
                  'rate': '18.00',
                  'tax_type': 'gst',
                  'is_default': true,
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

        if (options.method == 'POST' && options.path == '/masters/tax-rates') {
          return ResponseBody.fromString(
            jsonEncode({
              'success': false,
              'message': 'Validation failed',
              'errors': {
                'code': ['The code has already been taken.'],
              },
            }),
            422,
            headers: {
              Headers.contentTypeHeader: ['application/json']
            },
          );
        }

        return ResponseBody.fromString(
          jsonEncode({'success': false, 'message': 'Tax rate is in use.'}),
          409,
          headers: {
            Headers.contentTypeHeader: ['application/json']
          },
        );
      });

      final service = MastersService(apiClient: apiClient);

      final result = await service.getTaxRates(search: 'GST');
      expect(result.items.length, 1);
      expect(result.items.first.formattedRate, '18%');

      await expectLater(
        service.createTaxRate(name: 'GST 18%', code: 'GST18', rate: 18),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 422)
              .having((e) => e.fieldError('code'), 'code',
                  'The code has already been taken.'),
        ),
      );

      await expectLater(
        service.deleteTaxRate(1),
        throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'statusCode', 409)),
      );
    });
  });

  group('TaxRatesViewModel -', () {
    late _FakeMastersService fakeService;
    late TaxRatesViewModel viewModel;

    setUp(() {
      fakeService = _FakeMastersService();
      viewModel = TaxRatesViewModel(mastersService: fakeService);
    });

    tearDown(() => viewModel.dispose());

    test('default switching refreshes list and company switch clears old data',
        () async {
      var listCall = 0;
      fakeService.onGetTaxRates = ({search, isActive, page = 1}) async {
        listCall++;
        if (listCall == 1) {
          return const PaginatedResult(
            items: [
              TaxRateModel(
                id: 1,
                name: 'GST 18%',
                code: 'GST18',
                rate: 18,
                isDefault: true,
              ),
              TaxRateModel(
                id: 2,
                name: 'GST 5%',
                code: 'GST5',
                rate: 5,
                isDefault: false,
              ),
            ],
            meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 2),
          );
        }

        // After creating/updating default, backend returns refreshed state
        return const PaginatedResult(
          items: [
            TaxRateModel(
              id: 1,
              name: 'GST 18%',
              code: 'GST18',
              rate: 18,
              isDefault: false,
            ),
            TaxRateModel(
              id: 2,
              name: 'GST 5%',
              code: 'GST5',
              rate: 5,
              isDefault: true,
            ),
          ],
          meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 2),
        );
      };

      fakeService.onCreateTaxRate =
          (name, code, rate, taxType, isDefault, isActive) async =>
              TaxRateModel(
                id: 2,
                name: name,
                code: code,
                rate: rate,
                taxType: taxType,
                isDefault: isDefault,
                isActive: isActive,
              );

      await viewModel.loadTaxRates();
      expect(viewModel.taxRates.first.isDefault, isTrue);

      await viewModel.saveTaxRate(
        name: 'GST 5%',
        code: 'GST5',
        rate: 5,
        isDefault: true,
      );
      expect(viewModel.taxRates.first.isDefault, isFalse);
      expect(viewModel.taxRates.last.isDefault, isTrue);

      await viewModel.onCompanyChanged();
      expect(listCall, 3);
    });
  });

  group('TaxRatesView & TaxRateFormView Responsive -', () {
    late _FakeMastersService fakeService;
    late ThemeService themeService;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await locator.reset();
      registerServices();

      fakeService = _FakeMastersService();
      fakeService.onGetTaxRates = ({search, isActive, page = 1}) async =>
          const PaginatedResult(
            items: [
              TaxRateModel(
                id: 1,
                name: 'GST 18%',
                code: 'GST18',
                rate: 18,
                taxType: 'gst',
                isDefault: true,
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
      testWidgets('TaxRatesView renders without overflow at ${width.toInt()}px',
          (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: MediaQuery(
              data: MediaQueryData(size: Size(width, 900)),
              child: const TaxRatesView(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('GST 18%'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('TaxRateFormView validates rate and enforces default->active',
        (tester) async {
      bool? capturedActive;
      bool? capturedDefault;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: TaxRateFormView(
              onSave: ({
                id,
                required name,
                required code,
                required rate,
                taxType = 'gst',
                isDefault = false,
                isActive = true,
              }) async {
                capturedActive = isActive;
                capturedDefault = isDefault;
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
        find.widgetWithText(TextField, 'Tax Rate Name *'),
        'GST 18%',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Code *'),
        'GST18',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Rate (%) *'),
        '18',
      );
      await tester.tap(find.text('Default Tax Rate'));
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();

      expect(capturedDefault, isTrue);
      expect(capturedActive, isTrue);
      expect(find.text('The code has already been taken.'), findsOneWidget);
    });
  });
}
