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
import 'package:dockrent_app/ui/views/masters/models/category_model.dart';
import 'package:dockrent_app/ui/views/masters/services/masters_service.dart';
import 'package:dockrent_app/services/session_service.dart';
import 'package:dockrent_app/services/theme_service.dart';
import 'package:dockrent_app/ui/common/app_theme.dart';
import 'package:dockrent_app/ui/views/masters/categories/categories_view.dart';
import 'package:dockrent_app/ui/views/masters/categories/categories_viewmodel.dart';
import 'package:dockrent_app/ui/views/masters/categories/category_form_view.dart';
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
  Future<PaginatedResult<CategoryModel>> Function({
    String? search,
    bool? isActive,
    int? parentId,
    int page,
  })? onGetCategories;

  Future<CategoryModel> Function(
    String name,
    String slug,
    int? parentId,
  )? onCreateCategory;

  Future<CategoryModel> Function(int id, bool isActive)? onUpdateStatus;
  Future<void> Function(int id)? onDelete;

  @override
  Future<PaginatedResult<CategoryModel>> getCategories({
    String? search,
    bool? isActive,
    int? parentId,
    int page = 1,
    int perPage = 15,
    String sortBy = 'sort_order',
    String sortDirection = 'asc',
  }) {
    if (onGetCategories != null) {
      return onGetCategories!(
        search: search,
        isActive: isActive,
        parentId: parentId,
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
  Future<CategoryModel> createCategory({
    required String name,
    required String slug,
    String? description,
    int? parentId,
    int sortOrder = 0,
    bool isActive = true,
  }) {
    return onCreateCategory!(name, slug, parentId);
  }

  @override
  Future<CategoryModel> updateCategoryStatus(
    int id, {
    required bool isActive,
  }) {
    return onUpdateStatus!(id, isActive);
  }

  @override
  Future<void> deleteCategory(int id) {
    return onDelete!(id);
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
  group('CategoryModel & MastersService -', () {
    test('CategoryModel parses full JSON with parent and children safely', () {
      final model = CategoryModel.fromJson({
        'id': 10,
        'company_id': 1,
        'parent_id': 2,
        'name': 'Laptops',
        'slug': 'laptops',
        'description': 'Portable PCs',
        'sort_order': 3,
        'is_active': true,
        'parent': {'id': 2, 'name': 'Electronics', 'slug': 'electronics'},
        'children': [
          {
            'id': 11,
            'parent_id': 10,
            'name': 'Ultrabooks',
            'slug': 'ultrabooks'
          },
        ],
      });

      expect(model.id, 10);
      expect(model.parent?.name, 'Electronics');
      expect(model.children.length, 1);
      expect(model.children.first.name, 'Ultrabooks');
    });

    test(
        'MastersService parses paginated categories and propagates 409/422 errors',
        () async {
      final apiClient = ApiClient(
        config: AppConfig(baseUrl: 'http://127.0.0.1:8000/api/v1'),
        tokenProvider: () => 'token',
        companyIdProvider: () => 1,
      );

      apiClient.dio.httpClientAdapter = _StubHttpAdapter((options) async {
        if (options.method == 'GET' && options.path == '/masters/categories') {
          expect(options.headers['X-Company-Id'], '1');
          expect(options.queryParameters['search'], 'Elec');
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'Categories retrieved',
              'data': [
                {
                  'id': 1,
                  'name': 'Electronics',
                  'slug': 'electronics',
                  'sort_order': 1,
                  'is_active': true,
                }
              ],
              'meta': {
                'current_page': 1,
                'last_page': 2,
                'per_page': 15,
                'total': 16,
              },
            }),
            200,
            headers: {
              Headers.contentTypeHeader: ['application/json']
            },
          );
        }

        if (options.method == 'DELETE') {
          return ResponseBody.fromString(
            jsonEncode({
              'success': false,
              'message': 'Cannot delete a category that has child categories.',
            }),
            409,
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
              'name': ['The name has already been taken.'],
            },
          }),
          422,
          headers: {
            Headers.contentTypeHeader: ['application/json']
          },
        );
      });

      final service = MastersService(apiClient: apiClient);

      final result = await service.getCategories(search: 'Elec', page: 1);
      expect(result.items.length, 1);
      expect(result.items.first.name, 'Electronics');
      expect(result.meta.lastPage, 2);
      expect(result.meta.total, 16);

      await expectLater(
        service.deleteCategory(1),
        throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'statusCode', 409)),
      );

      await expectLater(
        service.createCategory(name: 'Electronics', slug: 'electronics'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 422)
              .having((e) => e.fieldError('name'), 'name error',
                  'The name has already been taken.'),
        ),
      );
    });
  });

  group('CategoriesViewModel -', () {
    late _FakeMastersService fakeService;
    late CategoriesViewModel viewModel;

    setUp(() {
      fakeService = _FakeMastersService();
      viewModel = CategoriesViewModel(mastersService: fakeService);
    });

    tearDown(() => viewModel.dispose());

    test(
        'eligibleParentsFor excludes self and descendants to prevent circular hierarchy',
        () async {
      const root = CategoryModel(id: 1, name: 'Root', slug: 'root');
      const child =
          CategoryModel(id: 2, parentId: 1, name: 'Child', slug: 'child');
      const grandchild = CategoryModel(
          id: 3, parentId: 2, name: 'Grandchild', slug: 'grandchild');
      const other = CategoryModel(id: 4, name: 'Other', slug: 'other');

      fakeService.onGetCategories = (
              {search, isActive, parentId, page = 1}) async =>
          const PaginatedResult(
            items: [root, child, grandchild, other],
            meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 4),
          );

      await viewModel.loadCategories();

      final eligible = viewModel.eligibleParentsFor(root);
      expect(eligible.map((c) => c.id).toList(), [4]);
    });

    test('onCompanyChanged clears previous data and reloads', () async {
      var callCount = 0;
      fakeService.onGetCategories =
          ({search, isActive, parentId, page = 1}) async {
        callCount++;
        return PaginatedResult(
          items: [
            CategoryModel(
              id: callCount,
              name: callCount == 1 ? 'Alpha Cat' : 'Beta Cat',
              slug: callCount == 1 ? 'alpha-cat' : 'beta-cat',
            ),
          ],
          meta:
              const ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
        );
      };

      await viewModel.loadCategories();
      expect(viewModel.categories.first.name, 'Alpha Cat');

      await viewModel.onCompanyChanged();
      expect(viewModel.categories.first.name, 'Beta Cat');
    });

    test('toggleStatus and deleteCategory handle success and 409 conflict',
        () async {
      const cat =
          CategoryModel(id: 1, name: 'Electronics', slug: 'electronics');
      fakeService.onGetCategories = (
              {search, isActive, parentId, page = 1}) async =>
          const PaginatedResult(
            items: [cat],
            meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
          );
      fakeService.onUpdateStatus = (id, isActive) async => CategoryModel(
          id: id, name: 'Electronics', slug: 'electronics', isActive: isActive);
      fakeService.onDelete = (id) async => throw const ApiException(
            statusCode: 409,
            message: 'Cannot delete a category that has child categories.',
          );

      await viewModel.loadCategories();
      expect(await viewModel.toggleStatus(cat), isNull);

      final deleteErr = await viewModel.deleteCategory(cat);
      expect(deleteErr, 'Cannot delete a category that has child categories.');
    });
  });

  group('CategoriesView & CategoryFormView Responsive -', () {
    late _FakeMastersService fakeService;
    late ThemeService themeService;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await locator.reset();
      registerServices();

      fakeService = _FakeMastersService();
      fakeService.onGetCategories = (
              {search, isActive, parentId, page = 1}) async =>
          const PaginatedResult(
            items: [
              CategoryModel(
                id: 1,
                name: 'Electronics',
                slug: 'electronics',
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
          'CategoriesView renders without overflow at ${width.toInt()}px',
          (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: MediaQuery(
              data: MediaQueryData(size: Size(width, 900)),
              child: const CategoriesView(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Electronics'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('CategoryFormView displays 422 field validation errors',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: CategoryFormView(
              parentOptions: const [],
              onSave: ({
                id,
                required name,
                required slug,
                description,
                parentId,
                sortOrder = 0,
                isActive = true,
              }) async {
                throw const ApiException(
                  statusCode: 422,
                  message: 'Validation failed',
                  errors: {
                    'name': ['The name has already been taken.'],
                  },
                );
              },
            ),
          ),
        ),
      );

      await tester.enterText(
        find.widgetWithText(TextField, 'Category Name *'),
        'Electronics',
      );
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();

      expect(find.text('The name has already been taken.'), findsOneWidget);
    });
  });
}
