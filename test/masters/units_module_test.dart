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
import 'package:dockrent_app/ui/views/masters/models/unit_model.dart';
import 'package:dockrent_app/ui/views/masters/services/masters_service.dart';
import 'package:dockrent_app/services/session_service.dart';
import 'package:dockrent_app/services/theme_service.dart';
import 'package:dockrent_app/ui/common/app_theme.dart';
import 'package:dockrent_app/ui/views/masters/units/units_form_view.dart';
import 'package:dockrent_app/ui/views/masters/units/units_view.dart';
import 'package:dockrent_app/ui/views/masters/units/units_viewmodel.dart';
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
  Future<PaginatedResult<UnitModel>> Function({
    String? search,
    bool? isActive,
    int page,
  })? onGetUnits;
  Future<UnitModel> Function(int id, bool isActive)? onUpdateStatus;
  Future<void> Function(int id)? onDelete;

  @override
  Future<PaginatedResult<UnitModel>> getUnits({
    String? search,
    bool? isActive,
    int page = 1,
    int perPage = 15,
    String sortBy = 'name',
    String sortDirection = 'asc',
  }) {
    if (onGetUnits != null) {
      return onGetUnits!(search: search, isActive: isActive, page: page);
    }
    return Future.value(
      const PaginatedResult(
        items: [],
        meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 0),
      ),
    );
  }

  @override
  Future<UnitModel> updateUnitStatus(int id, {required bool isActive}) =>
      onUpdateStatus!(id, isActive);

  @override
  Future<void> deleteUnit(int id) => onDelete!(id);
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
  group('UnitModel & MastersService -', () {
    test('UnitModel parses JSON safely', () {
      final model = UnitModel.fromJson({
        'id': 5,
        'company_id': 1,
        'name': 'Kilogram',
        'short_name': 'KG',
        'allow_decimal': true,
        'is_active': true,
      });

      expect(model.id, 5);
      expect(model.name, 'Kilogram');
      expect(model.shortName, 'KG');
      expect(model.allowDecimal, isTrue);
      expect(model.isActive, isTrue);
    });

    test('MastersService handles Units CRUD, filters, 422, and 409 errors',
        () async {
      final apiClient = ApiClient(
        config: AppConfig(baseUrl: 'http://127.0.0.1:8000/api/v1'),
        tokenProvider: () => 'token',
        companyIdProvider: () => 1,
      );

      apiClient.dio.httpClientAdapter = _StubHttpAdapter((options) async {
        if (options.method == 'GET' && options.path == '/masters/units') {
          expect(options.headers['X-Company-Id'], '1');
          expect(options.queryParameters['search'], 'KG');
          expect(options.queryParameters['is_active'], 'true');
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'Units retrieved',
              'data': [
                {
                  'id': 1,
                  'name': 'Kilogram',
                  'short_name': 'KG',
                  'allow_decimal': true,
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

        if (options.method == 'POST' && options.path == '/masters/units') {
          return ResponseBody.fromString(
            jsonEncode({
              'success': false,
              'message': 'Validation failed',
              'errors': {
                'short_name': ['The short name has already been taken.'],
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
              'message': 'Unit status updated',
              'data': {
                'id': 1,
                'name': 'Kilogram',
                'short_name': 'KG',
                'allow_decimal': true,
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
          jsonEncode({
            'success': false,
            'message': 'Unit is in use.',
          }),
          409,
          headers: {
            Headers.contentTypeHeader: ['application/json']
          },
        );
      });

      final service = MastersService(apiClient: apiClient);

      final result = await service.getUnits(search: 'KG', isActive: true);
      expect(result.items.length, 1);
      expect(result.items.first.allowDecimal, isTrue);

      await expectLater(
        service.createUnit(name: 'Kilogram', shortName: 'KG'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 422)
              .having((e) => e.fieldError('short_name'), 'short_name',
                  'The short name has already been taken.'),
        ),
      );

      final toggled = await service.updateUnitStatus(1, isActive: false);
      expect(toggled.isActive, isFalse);

      await expectLater(
        service.deleteUnit(1),
        throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'statusCode', 409)),
      );
    });
  });

  group('UnitsViewModel -', () {
    late _FakeMastersService fakeService;
    late UnitsViewModel viewModel;

    setUp(() {
      fakeService = _FakeMastersService();
      viewModel = UnitsViewModel(mastersService: fakeService);
    });

    tearDown(() => viewModel.dispose());

    test('handles loading, empty, error, and company switch data clearing',
        () async {
      fakeService.onGetUnits =
          ({search, isActive, page = 1}) async => throw const ApiException(
                statusCode: 500,
                message: 'Server error occurred.',
              );

      await viewModel.loadUnits();
      expect(viewModel.errorMessage, 'Server error occurred.');
      expect(viewModel.units, isEmpty);

      var call = 0;
      fakeService.onGetUnits = ({search, isActive, page = 1}) async {
        call++;
        return PaginatedResult(
          items: [
            UnitModel(
              id: call,
              name: call == 1 ? 'Alpha Unit' : 'Beta Unit',
              shortName: call == 1 ? 'AU' : 'BU',
            ),
          ],
          meta:
              const ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
        );
      };

      await viewModel.loadUnits();
      expect(viewModel.units.first.name, 'Alpha Unit');

      await viewModel.onCompanyChanged();
      expect(viewModel.units.first.name, 'Beta Unit');
    });
  });

  group('UnitsView & UnitsFormView Responsive -', () {
    late _FakeMastersService fakeService;
    late ThemeService themeService;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await locator.reset();
      registerServices();

      fakeService = _FakeMastersService();
      fakeService.onGetUnits = ({search, isActive, page = 1}) async =>
          const PaginatedResult(
            items: [
              UnitModel(
                id: 1,
                name: 'Kilogram',
                shortName: 'KG',
                allowDecimal: true,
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
      testWidgets('UnitsView renders without overflow at ${width.toInt()}px',
          (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: MediaQuery(
              data: MediaQueryData(size: Size(width, 900)),
              child: const UnitsView(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('Kilogram'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('UnitsFormView shows 422 errors and allow_decimal toggle',
        (tester) async {
      bool? capturedAllowDecimal;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: UnitsFormView(
              onSave: ({
                id,
                required name,
                required shortName,
                allowDecimal = false,
                isActive = true,
              }) async {
                capturedAllowDecimal = allowDecimal;
                throw const ApiException(
                  statusCode: 422,
                  message: 'Validation failed',
                  errors: {
                    'short_name': ['The short name has already been taken.'],
                  },
                );
              },
            ),
          ),
        ),
      );

      await tester.enterText(
        find.widgetWithText(TextField, 'Unit Name *'),
        'Kilogram',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Short Name *'),
        'KG',
      );
      await tester.tap(find.text('Allow Decimal Quantities'));
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();

      expect(capturedAllowDecimal, isTrue);
      expect(
          find.text('The short name has already been taken.'), findsOneWidget);
    });
  });
}
