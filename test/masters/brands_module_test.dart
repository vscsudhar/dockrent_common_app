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
import 'package:dockrent_app/ui/views/masters/models/brand_model.dart';
import 'package:dockrent_app/ui/views/masters/services/masters_service.dart';
import 'package:dockrent_app/services/session_service.dart';
import 'package:dockrent_app/services/theme_service.dart';
import 'package:dockrent_app/ui/common/app_theme.dart';
import 'package:dockrent_app/ui/views/masters/brands/brands_form_view.dart';
import 'package:dockrent_app/ui/views/masters/brands/brands_view.dart';
import 'package:dockrent_app/ui/views/masters/brands/brands_viewmodel.dart';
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
  Future<PaginatedResult<BrandModel>> Function({
    String? search,
    bool? isActive,
    int page,
  })? onGetBrands;
  Future<BrandModel> Function(int id, bool isActive)? onUpdateStatus;
  Future<void> Function(int id)? onDelete;

  @override
  Future<PaginatedResult<BrandModel>> getBrands({
    String? search,
    bool? isActive,
    int page = 1,
    int perPage = 15,
    String sortBy = 'name',
    String sortDirection = 'asc',
  }) {
    if (onGetBrands != null) {
      return onGetBrands!(search: search, isActive: isActive, page: page);
    }
    return Future.value(
      const PaginatedResult(
        items: [],
        meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 0),
      ),
    );
  }

  @override
  Future<BrandModel> updateBrandStatus(int id, {required bool isActive}) =>
      onUpdateStatus!(id, isActive);

  @override
  Future<void> deleteBrand(int id) => onDelete!(id);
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
  group('BrandModel & MastersService -', () {
    test('BrandModel parses JSON safely', () {
      final model = BrandModel.fromJson({
        'id': 3,
        'company_id': 1,
        'name': 'Acme Tools',
        'slug': 'acme-tools',
        'description': 'Industrial hardware',
        'is_active': true,
      });

      expect(model.id, 3);
      expect(model.name, 'Acme Tools');
      expect(model.slug, 'acme-tools');
      expect(model.description, 'Industrial hardware');
      expect(model.isActive, isTrue);
    });

    test('MastersService handles Brands CRUD, filters, 422, and 409 errors',
        () async {
      final apiClient = ApiClient(
        config: AppConfig(baseUrl: 'http://127.0.0.1:8000/api/v1'),
        tokenProvider: () => 'token',
        companyIdProvider: () => 1,
      );

      apiClient.dio.httpClientAdapter = _StubHttpAdapter((options) async {
        if (options.method == 'GET' && options.path == '/masters/brands') {
          expect(options.headers['X-Company-Id'], '1');
          expect(options.queryParameters['search'], 'Acme');
          expect(options.queryParameters['is_active'], 'true');
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'Brands retrieved',
              'data': [
                {
                  'id': 1,
                  'name': 'Acme',
                  'slug': 'acme',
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

        if (options.method == 'POST' && options.path == '/masters/brands') {
          return ResponseBody.fromString(
            jsonEncode({
              'success': false,
              'message': 'Validation failed',
              'errors': {
                'slug': ['The slug has already been taken.'],
              },
            }),
            422,
            headers: {
              Headers.contentTypeHeader: ['application/json']
            },
          );
        }

        if (options.method == 'PATCH') {
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'Brand status updated',
              'data': {
                'id': 1,
                'name': 'Acme',
                'slug': 'acme',
                'is_active': false,
              },
            }),
            200,
            headers: {
              Headers.contentTypeHeader: ['application/json']
            },
          );
        }

        return ResponseBody.fromString(
          jsonEncode({'success': false, 'message': 'Brand is in use.'}),
          409,
          headers: {
            Headers.contentTypeHeader: ['application/json']
          },
        );
      });

      final service = MastersService(apiClient: apiClient);

      final result = await service.getBrands(search: 'Acme', isActive: true);
      expect(result.items.length, 1);
      expect(result.items.first.slug, 'acme');

      await expectLater(
        service.createBrand(name: 'Acme', slug: 'acme'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 422)
              .having((e) => e.fieldError('slug'), 'slug',
                  'The slug has already been taken.'),
        ),
      );

      final toggled = await service.updateBrandStatus(1, isActive: false);
      expect(toggled.isActive, isFalse);

      await expectLater(
        service.deleteBrand(1),
        throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'statusCode', 409)),
      );
    });
  });

  group('BrandsViewModel -', () {
    late _FakeMastersService fakeService;
    late BrandsViewModel viewModel;

    setUp(() {
      fakeService = _FakeMastersService();
      viewModel = BrandsViewModel(mastersService: fakeService);
    });

    tearDown(() => viewModel.dispose());

    test('handles error state and company switch clearing old data', () async {
      fakeService.onGetBrands = ({search, isActive, page = 1}) async =>
          throw const ApiException(statusCode: 500, message: 'Server error.');

      await viewModel.loadBrands();
      expect(viewModel.errorMessage, 'Server error.');
      expect(viewModel.brands, isEmpty);

      var call = 0;
      fakeService.onGetBrands = ({search, isActive, page = 1}) async {
        call++;
        return PaginatedResult(
          items: [
            BrandModel(
              id: call,
              name: call == 1 ? 'Alpha Brand' : 'Beta Brand',
              slug: call == 1 ? 'alpha-brand' : 'beta-brand',
            ),
          ],
          meta:
              const ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
        );
      };

      await viewModel.loadBrands();
      expect(viewModel.brands.first.name, 'Alpha Brand');

      await viewModel.onCompanyChanged();
      expect(viewModel.brands.first.name, 'Beta Brand');
    });
  });

  group('BrandsView & BrandsFormView Responsive -', () {
    late _FakeMastersService fakeService;
    late ThemeService themeService;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await locator.reset();
      registerServices();

      fakeService = _FakeMastersService();
      fakeService.onGetBrands = ({search, isActive, page = 1}) async =>
          const PaginatedResult(
            items: [
              BrandModel(
                id: 1,
                name: 'Acme',
                slug: 'acme',
                description: 'Hardware',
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
      testWidgets('BrandsView renders without overflow at ${width.toInt()}px',
          (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: MediaQuery(
              data: MediaQueryData(size: Size(width, 900)),
              child: const BrandsView(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Acme'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('BrandsFormView auto-generates slug and displays 422 errors',
        (tester) async {
      String? capturedSlug;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: BrandsFormView(
              onSave: ({
                id,
                required name,
                required slug,
                description,
                isActive = true,
              }) async {
                capturedSlug = slug;
                throw const ApiException(
                  statusCode: 422,
                  message: 'Validation failed',
                  errors: {
                    'slug': ['The slug has already been taken.'],
                  },
                );
              },
            ),
          ),
        ),
      );

      await tester.enterText(
        find.widgetWithText(TextField, 'Brand Name *'),
        'Acme Tools',
      );
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();

      expect(capturedSlug, 'acme-tools');
      expect(find.text('The slug has already been taken.'), findsOneWidget);
    });
  });
}
