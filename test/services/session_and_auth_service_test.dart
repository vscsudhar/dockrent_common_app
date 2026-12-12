import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dockrent_app/app/app.router.dart';
import 'package:dockrent_app/core/config/app_config.dart';
import 'package:dockrent_app/core/network/api_client.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/core/storage/preferences_service.dart';
import 'package:dockrent_app/core/storage/secure_storage_service.dart';
import 'package:dockrent_app/models/auth/user_model.dart';
import 'package:dockrent_app/models/company/company_membership_model.dart';
import 'package:dockrent_app/models/company/company_model.dart';
import 'package:dockrent_app/models/company/role_model.dart';
import 'package:dockrent_app/services/auth_service.dart';
import 'package:dockrent_app/services/session_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_helpers.dart';
import '../helpers/test_helpers.mocks.dart';

class _InMemorySecureStorage extends Mock implements FlutterSecureStorage {
  final Map<String, String> _data = {};

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      _data.remove(key);
    } else {
      _data[key] = value;
    }
  }

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async =>
      _data[key];

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    _data.remove(key);
  }
}

class _FakeHttpAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;
  _FakeHttpAdapter(this.handler);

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

class _FakeAuthService extends Mock implements AuthService {
  Future<({UserModel user, List<CompanyMembershipModel> companies})> Function()?
      onFetchMe;
  Future<List<CompanyMembershipModel>> Function()? onFetchCompanies;
  Future<CurrentCompanyContextResult> Function(int companyId)? onVerifyCompany;
  int logoutCalls = 0;

  @override
  Future<({UserModel user, List<CompanyMembershipModel> companies})>
      fetchMe() => onFetchMe!();

  @override
  Future<List<CompanyMembershipModel>> fetchCompanies() => onFetchCompanies!();

  @override
  Future<CurrentCompanyContextResult> verifyCurrentCompany(int companyId) =>
      onVerifyCompany!(companyId);

  @override
  Future<void> logout() async {
    logoutCalls++;
  }
}

CompanyMembershipModel _membership(int companyId, String name) {
  return CompanyMembershipModel(
    membershipId: companyId * 10,
    company: CompanyModel(
      id: companyId,
      name: name,
      slug: name.toLowerCase().replaceAll(' ', '-'),
      isActive: true,
    ),
    role: const RoleModel(
      id: 1,
      name: 'Admin',
      slug: 'admin',
      isSystem: true,
    ),
    isActive: true,
  );
}

CurrentCompanyContextResult _verified(int companyId, String name) {
  return CurrentCompanyContextResult(
    company: CompanyModel(
      id: companyId,
      name: name,
      slug: name.toLowerCase().replaceAll(' ', '-'),
      isActive: true,
    ),
    membershipId: companyId * 10,
    membershipIsActive: true,
    role: const RoleModel(
      id: 1,
      name: 'Admin',
      slug: 'admin',
      isSystem: true,
    ),
  );
}

void main() {
  group('AuthService -', () {
    late SecureStorageService secureStorage;

    setUp(() {
      secureStorage = SecureStorageService(storage: _InMemorySecureStorage());
    });

    test('login saves Sanctum token and parses user', () async {
      final apiClient = ApiClient(
        config: AppConfig(baseUrl: 'http://127.0.0.1:8000/api/v1'),
        secureStorage: secureStorage,
      );
      apiClient.dio.httpClientAdapter = _FakeHttpAdapter((options) async {
        expect(options.path, '/auth/login');
        return ResponseBody.fromString(
          jsonEncode({
            'success': true,
            'message': 'Login successful',
            'data': {
              'token': '1|secret-token',
              'token_type': 'Bearer',
              'user': {
                'id': 1,
                'name': 'Owner',
                'email': 'owner@dockrent.test'
              },
            },
          }),
          200,
          headers: {
            Headers.contentTypeHeader: ['application/json']
          },
        );
      });

      final authService = AuthService(
        apiClient: apiClient,
        secureStorage: secureStorage,
      );

      final session = await authService.login(
        email: 'owner@dockrent.test',
        password: 'password',
      );

      expect(session.token, '1|secret-token');
      expect(session.user.email, 'owner@dockrent.test');
      expect(await secureStorage.readToken(), '1|secret-token');
    });

    test('invalid credentials throw ApiException 401 without saving token',
        () async {
      final apiClient = ApiClient(
        config: AppConfig(baseUrl: 'http://127.0.0.1:8000/api/v1'),
        secureStorage: secureStorage,
      );
      apiClient.dio.httpClientAdapter = _FakeHttpAdapter((options) async {
        return ResponseBody.fromString(
          jsonEncode({'success': false, 'message': 'Invalid credentials.'}),
          401,
          headers: {
            Headers.contentTypeHeader: ['application/json']
          },
        );
      });

      final authService = AuthService(
        apiClient: apiClient,
        secureStorage: secureStorage,
      );

      await expectLater(
        authService.login(email: 'a@b.com', password: 'wrong'),
        throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401)),
      );
      expect(await secureStorage.readToken(), isNull);
    });
  });

  group('SessionService -', () {
    late SecureStorageService secureStorage;
    late PreferencesService preferences;
    late _FakeAuthService fakeAuth;
    late MockNavigationService mockNav;
    late ApiClient apiClient;
    late SessionService sessionService;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      secureStorage = SecureStorageService(storage: _InMemorySecureStorage());
      preferences = PreferencesService();
      fakeAuth = _FakeAuthService();
      mockNav = getAndRegisterNavigationService();
      apiClient = ApiClient(
        config: AppConfig(baseUrl: 'http://127.0.0.1:8000/api/v1'),
        secureStorage: secureStorage,
        preferences: preferences,
      );
      sessionService = SessionService(
        authService: fakeAuth,
        secureStorage: secureStorage,
        preferencesService: preferences,
        navigationService: mockNav,
        apiClient: apiClient,
      );
    });

    test('restoreSession returns unauthenticated when no token saved',
        () async {
      final outcome = await sessionService.restoreSession();
      expect(outcome, SessionRestoreOutcome.unauthenticated);
    });

    test(
        'restoreSession clears expired token on 401 and returns unauthenticated',
        () async {
      await secureStorage.saveToken('expired-token');
      fakeAuth.onFetchMe = () async => throw const ApiException(
            statusCode: 401,
            message: 'Unauthenticated.',
          );

      final outcome = await sessionService.restoreSession();

      expect(outcome, SessionRestoreOutcome.unauthenticated);
      expect(await secureStorage.readToken(), isNull);
    });

    test('restoreSession auto-selects and verifies single company', () async {
      await secureStorage.saveToken('valid-token');
      fakeAuth.onFetchMe = () async => (
            user: const UserModel(id: 1, name: 'User', email: 'u@test.com'),
            companies: [_membership(5, 'Alpha')],
          );
      fakeAuth.onFetchCompanies = () async => [_membership(5, 'Alpha')];
      fakeAuth.onVerifyCompany = (id) async => _verified(id, 'Alpha');

      final outcome = await sessionService.restoreSession();

      expect(outcome, SessionRestoreOutcome.ready);
      expect(sessionService.activeCompany?.id, 5);
      expect(await preferences.readLastCompanyId(), 5);
    });

    test(
        'restoreSession returns needsCompanySelection when multiple companies and no saved ID',
        () async {
      await secureStorage.saveToken('valid-token');
      fakeAuth.onFetchMe = () async => (
            user: const UserModel(id: 1, name: 'User', email: 'u@test.com'),
            companies: [_membership(1, 'Alpha'), _membership(2, 'Beta')],
          );
      fakeAuth.onFetchCompanies =
          () async => [_membership(1, 'Alpha'), _membership(2, 'Beta')];

      final outcome = await sessionService.restoreSession();

      expect(outcome, SessionRestoreOutcome.needsCompanySelection);
      expect(sessionService.activeCompany, isNull);
    });

    test(
        'restoreSession ignores invalid saved company ID and falls back to selection',
        () async {
      await secureStorage.saveToken('valid-token');
      await preferences.saveLastCompanyId(999);
      fakeAuth.onFetchMe = () async => (
            user: const UserModel(id: 1, name: 'User', email: 'u@test.com'),
            companies: [_membership(1, 'Alpha'), _membership(2, 'Beta')],
          );
      fakeAuth.onFetchCompanies =
          () async => [_membership(1, 'Alpha'), _membership(2, 'Beta')];

      final outcome = await sessionService.restoreSession();

      expect(outcome, SessionRestoreOutcome.needsCompanySelection);
      expect(sessionService.activeCompany, isNull);
    });

    test('logout clears state, preferences, and navigates to LoginView',
        () async {
      await preferences.saveLastCompanyId(5);
      await sessionService.logout();

      expect(fakeAuth.logoutCalls, 1);
      expect(await preferences.readLastCompanyId(), isNull);
      expect(sessionService.isAuthenticated, isFalse);
      verify(mockNav.clearStackAndShow(Routes.loginView)).called(1);
    });

    test(
        'concurrent 401 responses trigger handleUnauthorized navigation only once',
        () async {
      await secureStorage.saveToken('token');
      apiClient.dio.httpClientAdapter = _FakeHttpAdapter((options) async {
        await Future.delayed(const Duration(milliseconds: 10));
        return ResponseBody.fromString(
          jsonEncode({'success': false, 'message': 'Unauthenticated.'}),
          401,
          headers: {
            Headers.contentTypeHeader: ['application/json']
          },
        );
      });

      await Future.wait([
        apiClient.get('/companies').then((_) {}, onError: (_) {}),
        apiClient.get('/auth/me').then((_) {}, onError: (_) {}),
      ]);

      expect(await secureStorage.readToken(), isNull);
      verify(mockNav.clearStackAndShow(Routes.loginView)).called(1);
    });
  });
}
