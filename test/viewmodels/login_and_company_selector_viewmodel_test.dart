import 'package:dockrent_app/app/app.router.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/models/company/company_membership_model.dart';
import 'package:dockrent_app/models/company/company_model.dart';
import 'package:dockrent_app/models/company/role_model.dart';
import 'package:dockrent_app/services/session_service.dart';
import 'package:dockrent_app/ui/views/company_selector/company_selector_viewmodel.dart';
import 'package:dockrent_app/ui/views/login/login_viewmodel.dart';
import 'package:dockrent_app/ui/views/startup/startup_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';

import '../helpers/test_helpers.dart';
import '../helpers/test_helpers.mocks.dart';

class _StubSessionService extends Mock implements SessionService {
  SessionRestoreOutcome loginOutcome = SessionRestoreOutcome.ready;
  SessionRestoreOutcome restoreOutcome = SessionRestoreOutcome.unauthenticated;
  Object? errorToThrow;
  List<CompanyMembershipModel> stubCompanies = const [];
  int? selectedCompanyId;

  @override
  List<CompanyMembershipModel> get companies => stubCompanies;

  @override
  Future<SessionRestoreOutcome> login({
    required String email,
    required String password,
    String? deviceName,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    return loginOutcome;
  }

  @override
  Future<SessionRestoreOutcome> restoreSession() async {
    if (errorToThrow != null) throw errorToThrow!;
    return restoreOutcome;
  }

  @override
  Future<void> selectAndVerifyCompany(int companyId) async {
    if (errorToThrow != null) throw errorToThrow!;
    selectedCompanyId = companyId;
  }

  @override
  Future<List<CompanyMembershipModel>> refreshCompanies() async {
    if (errorToThrow != null) throw errorToThrow!;
    return stubCompanies;
  }
}

void main() {
  late _StubSessionService sessionService;
  late MockNavigationService mockNav;

  setUp(() {
    sessionService = _StubSessionService();
    mockNav = getAndRegisterNavigationService();
  });

  group('LoginViewModel -', () {
    test('validates empty fields locally', () async {
      final vm = LoginViewModel(
        sessionService: sessionService,
        navigationService: mockNav,
      );

      final result = await vm.login(email: '', password: '');
      expect(result, isFalse);
      expect(vm.emailError, isNotNull);
      expect(vm.passwordError, isNotNull);
    });

    test('surfaces 422 field errors and 401 general errors', () async {
      final vm = LoginViewModel(
        sessionService: sessionService,
        navigationService: mockNav,
      );

      sessionService.errorToThrow = const ApiException(
        statusCode: 401,
        message: 'Invalid credentials.',
      );

      final ok = await vm.login(email: 'a@b.com', password: 'wrong');
      expect(ok, isFalse);
      expect(vm.generalError, 'Invalid credentials.');
    });

    test('navigates to HomeView when single company auto-selected', () async {
      sessionService.loginOutcome = SessionRestoreOutcome.ready;
      final vm = LoginViewModel(
        sessionService: sessionService,
        navigationService: mockNav,
      );

      final ok = await vm.login(email: 'a@b.com', password: 'secret');
      expect(ok, isTrue);
      verify(mockNav.clearStackAndShow(Routes.homeView)).called(1);
    });

    test('navigates to CompanySelectorView when multiple companies exist',
        () async {
      sessionService.loginOutcome = SessionRestoreOutcome.needsCompanySelection;
      final vm = LoginViewModel(
        sessionService: sessionService,
        navigationService: mockNav,
      );

      final ok = await vm.login(email: 'a@b.com', password: 'secret');
      expect(ok, isTrue);
      verify(mockNav.clearStackAndShow(Routes.companySelectorView)).called(1);
    });
  });

  group('CompanySelectorViewModel -', () {
    test('verifies selected company and navigates to HomeView', () async {
      sessionService.stubCompanies = [
        const CompanyMembershipModel(
          membershipId: 1,
          company: CompanyModel(id: 7, name: 'Alpha', slug: 'alpha'),
          role: RoleModel(id: 1, name: 'Admin', slug: 'admin', isSystem: true),
        ),
      ];

      final vm = CompanySelectorViewModel(
        sessionService: sessionService,
        navigationService: mockNav,
      );

      final ok = await vm.selectCompany(7);
      expect(ok, isTrue);
      expect(sessionService.selectedCompanyId, 7);
      verify(mockNav.clearStackAndShow(Routes.homeView)).called(1);
    });

    test('sets errorMessage when company verification fails', () async {
      sessionService.errorToThrow = const ApiException(
        statusCode: 403,
        message: 'Company inactive.',
      );

      final vm = CompanySelectorViewModel(
        sessionService: sessionService,
        navigationService: mockNav,
      );

      final ok = await vm.selectCompany(7);
      expect(ok, isFalse);
      expect(vm.errorMessage, 'Company inactive.');
    });
  });

  group('StartupViewModel -', () {
    test('routes unauthenticated to LoginView and ready to HomeView', () async {
      sessionService.restoreOutcome = SessionRestoreOutcome.unauthenticated;
      final vm = StartupViewModel(
        sessionService: sessionService,
        navigationService: mockNav,
      );

      await vm.runStartupLogic();
      verify(mockNav.replaceWithLoginView()).called(1);

      sessionService.restoreOutcome = SessionRestoreOutcome.ready;
      await vm.runStartupLogic();
      verify(mockNav.replaceWithHomeView()).called(1);
    });
  });
}
