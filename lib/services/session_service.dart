import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/app/app.router.dart';
import 'package:dockrent_app/services/company_settings_store.dart';
import 'package:dockrent_app/services/theme_service.dart';
import 'package:dockrent_app/ui/views/settings/services/settings_service.dart';
import 'package:dockrent_app/core/network/api_client.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/core/storage/preferences_service.dart';
import 'package:dockrent_app/core/storage/secure_storage_service.dart';
import 'package:dockrent_app/models/auth/user_model.dart';
import 'package:dockrent_app/models/company/company_membership_model.dart';
import 'package:dockrent_app/models/company/company_model.dart';
import 'package:dockrent_app/models/company/role_model.dart';
import 'package:dockrent_app/services/auth_service.dart';
import 'package:flutter/foundation.dart';
import 'package:stacked_services/stacked_services.dart';

enum SessionRestoreOutcome {
  unauthenticated,
  ready,
  needsCompanySelection,
  noCompanies,
}

class SessionService extends ChangeNotifier {
  final AuthService _authService;
  final SecureStorageService _secureStorage;
  final PreferencesService _preferencesService;
  final NavigationService _navigationService;
  final ApiClient _apiClient;

  UserModel? _currentUser;
  List<CompanyMembershipModel> _companies = const [];
  CompanyModel? _activeCompany;
  RoleModel? _activeRole;
  int? _activeMembershipId;
  bool _isHandlingUnauthorized = false;
  bool _hasRedirectedForUnauthorized = false;

  SessionService({
    AuthService? authService,
    SecureStorageService? secureStorage,
    PreferencesService? preferencesService,
    NavigationService? navigationService,
    ApiClient? apiClient,
  })  : _authService = authService ?? locator<AuthService>(),
        _secureStorage = secureStorage ?? locator<SecureStorageService>(),
        _preferencesService =
            preferencesService ?? locator<PreferencesService>(),
        _navigationService = navigationService ?? locator<NavigationService>(),
        _apiClient = apiClient ?? locator<ApiClient>() {
    _apiClient.onUnauthorized = handleUnauthorized;
  }

  UserModel? get currentUser => _currentUser;
  List<CompanyMembershipModel> get companies => _companies;
  CompanyModel? get activeCompany => _activeCompany;
  RoleModel? get activeRole => _activeRole;
  int? get activeMembershipId => _activeMembershipId;
  bool get isAuthenticated => _currentUser != null;
  bool get hasActiveCompany => _activeCompany != null;

  Future<SessionRestoreOutcome> restoreSession() async {
    final token = await _secureStorage.readToken();
    if (token == null || token.trim().isEmpty) {
      await _clearInMemoryAndLocalState(clearToken: false);
      return SessionRestoreOutcome.unauthenticated;
    }

    try {
      final me = await _authService.fetchMe();
      final memberships = await _authService.fetchCompanies();

      _currentUser = me.user;
      _companies =
          memberships.where((m) => m.isActive && m.company.isActive).toList();

      return await _resolveInitialCompany();
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await _clearInMemoryAndLocalState(clearToken: true);
        return SessionRestoreOutcome.unauthenticated;
      }
      rethrow;
    }
  }

  Future<SessionRestoreOutcome> login({
    required String email,
    required String password,
    String? deviceName,
  }) async {
    final session = await _authService.login(
      email: email,
      password: password,
      deviceName: deviceName,
    );

    _currentUser = session.user;
    _hasRedirectedForUnauthorized = false;
    final memberships = await _authService.fetchCompanies();
    _companies =
        memberships.where((m) => m.isActive && m.company.isActive).toList();

    return await _resolveInitialCompany();
  }

  Future<List<CompanyMembershipModel>> refreshCompanies() async {
    final memberships = await _authService.fetchCompanies();
    _companies =
        memberships.where((m) => m.isActive && m.company.isActive).toList();
    notifyListeners();
    return _companies;
  }

  Future<void> selectAndVerifyCompany(int companyId) async {
    final verified = await _authService.verifyCurrentCompany(companyId);

    if (!verified.company.isActive || !verified.membershipIsActive) {
      throw const ApiException(
        statusCode: 403,
        message: 'Selected company or membership is inactive.',
      );
    }

    _activeCompany = verified.company;
    _activeRole = verified.role;
    _activeMembershipId = verified.membershipId;

    await _preferencesService.saveLastCompanyId(verified.company.id);
    notifyListeners();

    if (locator.isRegistered<CompanySettingsStore>()) {
      await locator<CompanySettingsStore>().loadForCompany(verified.company.id);
    } else if (locator.isRegistered<SettingsService>() &&
        locator.isRegistered<ThemeService>()) {
      try {
        final appearance = await locator<SettingsService>().getAppearance();
        await locator<ThemeService>().applyCompanyAppearance(appearance);
      } catch (_) {}
    }
  }

  Future<void> refreshActiveCompany() async {
    final currentId = _activeCompany?.id;
    if (currentId == null) return;
    await selectAndVerifyCompany(currentId);
  }

  void updateActiveCompanyProfile({
    String? name,
    String? logo,
    bool clearLogo = false,
  }) {
    final current = _activeCompany;
    if (current == null) return;
    _activeCompany = current.copyWith(
      name: name,
      logo: logo,
      clearLogo: clearLogo,
    );
    notifyListeners();
  }

  Future<void> logout() async {
    await _authService.logout();
    await _clearInMemoryAndLocalState(clearToken: false);
    await _navigationService.clearStackAndShow(Routes.loginView);
  }

  Future<void> handleUnauthorized() async {
    if (_isHandlingUnauthorized || _hasRedirectedForUnauthorized) {
      return;
    }

    _isHandlingUnauthorized = true;
    _hasRedirectedForUnauthorized = true;
    try {
      await _clearInMemoryAndLocalState(clearToken: true);
      await _navigationService.clearStackAndShow(Routes.loginView);
    } finally {
      _isHandlingUnauthorized = false;
    }
  }

  Future<SessionRestoreOutcome> _resolveInitialCompany() async {
    if (_companies.isEmpty) {
      _activeCompany = null;
      _activeRole = null;
      _activeMembershipId = null;
      await _preferencesService.clearLastCompanyId();
      notifyListeners();
      return SessionRestoreOutcome.noCompanies;
    }

    final savedCompanyId = await _preferencesService.readLastCompanyId();
    if (savedCompanyId != null &&
        _companies.any((m) => m.company.id == savedCompanyId)) {
      try {
        await selectAndVerifyCompany(savedCompanyId);
        return SessionRestoreOutcome.ready;
      } on ApiException {
        await _preferencesService.clearLastCompanyId();
      }
    }

    if (_companies.length == 1) {
      await selectAndVerifyCompany(_companies.first.company.id);
      return SessionRestoreOutcome.ready;
    }

    _activeCompany = null;
    _activeRole = null;
    _activeMembershipId = null;
    notifyListeners();
    return SessionRestoreOutcome.needsCompanySelection;
  }

  Future<void> _clearInMemoryAndLocalState({required bool clearToken}) async {
    _currentUser = null;
    _companies = const [];
    _activeCompany = null;
    _activeRole = null;
    _activeMembershipId = null;

    if (locator.isRegistered<CompanySettingsStore>()) {
      locator<CompanySettingsStore>().clear();
    }

    if (clearToken) {
      await _secureStorage.clearAuthData();
    }
    await _preferencesService.clearOnLogout();
    notifyListeners();
  }
}
