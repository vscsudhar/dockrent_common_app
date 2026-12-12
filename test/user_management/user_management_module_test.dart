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
import 'package:dockrent_app/ui/views/user_management/company_user_viewmodel.dart';
import 'package:dockrent_app/ui/views/user_management/models/company_user_model.dart';
import 'package:dockrent_app/ui/views/user_management/models/company_user_role_model.dart';
import 'package:dockrent_app/ui/views/user_management/services/company_user_service.dart';
import 'package:dockrent_app/ui/views/user_management/user_detail_view.dart';
import 'package:dockrent_app/ui/views/user_management/user_form_view.dart';
import 'package:dockrent_app/ui/views/user_management/user_management_view.dart';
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

class _FakeCompanyUserService extends Mock implements CompanyUserService {
  Future<PaginatedResult<CompanyUserModel>> Function({
    String? search,
    int? roleId,
    bool? isActive,
    int page,
  })? onGetMembers;

  @override
  Future<List<CompanyUserRoleModel>> getRoles() async => const [
        CompanyUserRoleModel(
          id: 1,
          name: 'Company Owner',
          slug: 'company_owner',
          isSystem: true,
        ),
        CompanyUserRoleModel(
          id: 3,
          name: 'Manager',
          slug: 'manager',
          isSystem: true,
        ),
        CompanyUserRoleModel(
          id: 5,
          name: 'Staff',
          slug: 'staff',
          isSystem: true,
        ),
      ];

  @override
  Future<PaginatedResult<CompanyUserModel>> getMembers({
    String? search,
    int? roleId,
    bool? isActive,
    int page = 1,
    int perPage = 15,
    String sortBy = 'id',
    String sortDirection = 'asc',
  }) {
    if (onGetMembers != null) {
      return onGetMembers!(
        search: search,
        roleId: roleId,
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
  Future<CompanyUserModel> updateMember(
    int membershipId, {
    int? roleId,
    bool? isActive,
  }) async =>
      CompanyUserModel(
        id: membershipId,
        roleId: roleId ?? 3,
        isActive: isActive ?? true,
      );

  @override
  Future<void> removeMember(int membershipId) async {}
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
  group('User Management Models & Service -', () {
    test('parses CompanyUserRoleModel and CompanyUserModel safely', () {
      final role = CompanyUserRoleModel.fromJson({
        'id': 3,
        'company_id': null,
        'name': 'Manager',
        'slug': 'manager',
        'is_system': true,
      });
      expect(role.scopeLabel, 'System Role');
      expect(role.isCompanyOwner, isFalse);

      final member = CompanyUserModel.fromJson({
        'id': 10,
        'company_id': 1,
        'user_id': 20,
        'role_id': 3,
        'is_active': true,
        'joined_at': '2026-11-30T05:00:00Z',
        'user': {'id': 20, 'name': 'Jane Doe', 'email': 'jane@example.com'},
        'role': {
          'id': 3,
          'company_id': null,
          'name': 'Manager',
          'slug': 'manager',
          'is_system': true,
        },
      });
      expect(member.displayName, 'Jane Doe');
      expect(member.displayEmail, 'jane@example.com');
      expect(member.roleName, 'Manager');
      expect(member.formattedJoinedDate, isNot('—'));
    });

    test('CompanyUserService handles roles, CRUD, 403, 409, and 422', () async {
      final apiClient = ApiClient(
        config: AppConfig(baseUrl: 'http://test.local/api/v1'),
        tokenProvider: () => 'token',
        companyIdProvider: () => 1,
      );
      apiClient.dio.httpClientAdapter = _StubHttpAdapter((options) async {
        if (options.path == '/company-users/roles') {
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'OK',
              'data': [
                {
                  'id': 3,
                  'company_id': null,
                  'name': 'Manager',
                  'slug': 'manager',
                  'is_system': true,
                },
              ],
            }),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }

        if (options.path == '/company-users' && options.method == 'POST') {
          final body = options.data as Map<String, dynamic>;
          if (body['email'] == 'forbidden@example.com') {
            return ResponseBody.fromString(
              jsonEncode({
                'success': false,
                'message': 'Only a Company Owner can assign this role.',
              }),
              403,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          }
          return ResponseBody.fromString(
            jsonEncode({
              'success': false,
              'message': 'Validation failed',
              'errors': {
                'email': ['The email field must be a valid email address.'],
              },
            }),
            422,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }

        if (options.path == '/company-users/1' && options.method == 'DELETE') {
          return ResponseBody.fromString(
            jsonEncode({
              'success': false,
              'message':
                  'Cannot remove or deactivate the last active Company Owner.',
            }),
            409,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }

        return ResponseBody.fromString(
          jsonEncode({
            'success': true,
            'message': 'OK',
            'data': [
              {
                'id': 1,
                'company_id': 1,
                'user_id': 1,
                'role_id': 1,
                'is_active': true,
                'user': {'id': 1, 'name': 'Owner', 'email': 'owner@test.com'},
                'role': {
                  'id': 1,
                  'name': 'Company Owner',
                  'slug': 'company_owner',
                  'is_system': true,
                },
              },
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
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final service = CompanyUserService(apiClient: apiClient);

      final roles = await service.getRoles();
      expect(roles.length, 1);

      final members = await service.getMembers(search: 'Owner', isActive: true);
      expect(members.items.length, 1);

      await expectLater(
        service.addMember(email: 'forbidden@example.com', roleId: 1),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 403),
        ),
      );

      await expectLater(
        service.addMember(email: 'bad', roleId: 3),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 422),
        ),
      );

      await expectLater(
        service.removeMember(1),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 409),
        ),
      );
    });
  });

  group('CompanyUserViewModel -', () {
    test(
        'prevents stale responses on company switch and updates/removes member',
        () async {
      final fakeService = _FakeCompanyUserService();
      final oldCompleter = Completer<PaginatedResult<CompanyUserModel>>();
      var call = 0;

      fakeService.onGetMembers = ({
        String? search,
        int? roleId,
        bool? isActive,
        int page = 1,
      }) {
        call++;
        if (call == 1) return oldCompleter.future;
        return Future.value(
          const PaginatedResult(
            items: [
              CompanyUserModel(
                id: 9,
                roleId: 3,
                user: CompanyUserAccountSummary(
                  id: 99,
                  name: 'Company B Manager',
                  email: 'mgr@b.test',
                ),
              ),
            ],
            meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
          ),
        );
      };

      final vm = CompanyUserViewModel(service: fakeService);
      final oldFuture = vm.loadMembers();
      await vm.onCompanyChanged();

      oldCompleter.complete(
        const PaginatedResult(
          items: [
            CompanyUserModel(
              id: 1,
              roleId: 5,
              user: CompanyUserAccountSummary(
                id: 11,
                name: 'Stale Company A Staff',
                email: 'staff@a.test',
              ),
            ),
          ],
          meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
        ),
      );
      await oldFuture;

      expect(vm.members.length, 1);
      expect(vm.members.first.displayName, 'Company B Manager');

      expect(await vm.updateMemberRole(vm.members.first, 5), isNull);
      expect(await vm.toggleMemberStatus(vm.members.first), isNull);
      expect(await vm.removeMember(vm.members.first), isNull);
    });
  });

  group('User Management Views & Responsive -', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await locator.reset();
      registerServices();

      final themeService =
          ThemeService(preferencesService: PreferencesService());
      await themeService.init();

      final fakeService = _FakeCompanyUserService();
      fakeService.onGetMembers = ({
        String? search,
        int? roleId,
        bool? isActive,
        int page = 1,
      }) async =>
          const PaginatedResult(
            items: [
              CompanyUserModel(
                id: 1,
                companyId: 1,
                userId: 1,
                roleId: 1,
                isActive: true,
                user: CompanyUserAccountSummary(
                  id: 1,
                  name: 'Alice Owner',
                  email: 'alice@dockrent.test',
                ),
                role: CompanyUserRoleModel(
                  id: 1,
                  name: 'Company Owner',
                  slug: 'company_owner',
                  isSystem: true,
                ),
              ),
            ],
            meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
          );

      locator.registerSingleton<SessionService>(_FakeSessionService());
      locator.registerSingleton<ThemeService>(themeService);
      locator.registerSingleton<CompanyUserService>(fakeService);
    });

    tearDown(() async => locator.reset());

    for (final width in [320.0, 375.0, 430.0, 768.0, 1024.0, 1366.0, 1920.0]) {
      testWidgets(
          'UserManagementView renders without overflow at ${width.toInt()}px',
          (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: MediaQuery(
              data: MediaQueryData(size: Size(width, 900)),
              child: const UserManagementView(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Alice Owner'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets(
        'UserFormView supports Existing User and New User modes with 422 handling',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: UserFormView(
              roles: const [
                CompanyUserRoleModel(
                  id: 3,
                  name: 'Manager',
                  slug: 'manager',
                  isSystem: true,
                ),
                CompanyUserRoleModel(
                  id: 5,
                  name: 'Staff',
                  slug: 'staff',
                  isSystem: true,
                ),
              ],
              onSave: ({
                required String email,
                String? name,
                String? password,
                required int roleId,
                bool isActive = true,
              }) async {
                throw const ApiException(
                  message: 'Validation failed',
                  statusCode: 422,
                  errors: {
                    'email': ['User is already a member.'],
                  },
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Existing User mode has no password field
      expect(find.text('Initial Password *'), findsNothing);

      // Switch to New User mode
      await tester.tap(find.text('New User'));
      await tester.pumpAndSettle();
      expect(find.text('Initial Password *'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Full Name *'),
        'Bob Builder',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email Address *'),
        'bob@dockrent.test',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Initial Password *'),
        'Secret1234',
      );
      await tester.tap(find.text('Create & Add'));
      await tester.pumpAndSettle();

      expect(find.text('User is already a member.'), findsOneWidget);
    });

    testWidgets('UserDetailView displays details and remove confirmation',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: UserDetailView(
              membershipId: 1,
              roles: const [
                CompanyUserRoleModel(
                  id: 3,
                  name: 'Manager',
                  slug: 'manager',
                  isSystem: true,
                ),
              ],
              onLoad: (_) async => const CompanyUserModel(
                id: 1,
                roleId: 3,
                isActive: true,
                user: CompanyUserAccountSummary(
                  id: 2,
                  name: 'Jane Manager',
                  email: 'jane@dockrent.test',
                ),
                role: CompanyUserRoleModel(
                  id: 3,
                  name: 'Manager',
                  slug: 'manager',
                  isSystem: true,
                ),
              ),
              onChangeRole: (_, __) async => null,
              onToggleStatus: (_) async => null,
              onRemove: (_) async => null,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Jane Manager'), findsOneWidget);
      expect(find.text('jane@dockrent.test'), findsOneWidget);
      expect(find.text('Remove from Company'), findsOneWidget);

      await tester.tap(find.text('Remove from Company'));
      await tester.pumpAndSettle();
      expect(find.text('Remove User from Company'), findsOneWidget);
    });
  });
}
