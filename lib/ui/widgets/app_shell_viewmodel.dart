import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/app/app.router.dart';
import 'package:dockrent_app/core/navigation/app_navigation.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/models/auth/user_model.dart';
import 'package:dockrent_app/models/company/company_membership_model.dart';
import 'package:dockrent_app/models/company/company_model.dart';
import 'package:dockrent_app/models/company/role_model.dart';
import 'package:dockrent_app/services/company_settings_store.dart';
import 'package:dockrent_app/services/session_service.dart';
import 'package:dockrent_app/services/theme_service.dart';
import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';
import 'package:stacked_services/stacked_services.dart';

class AppShellViewModel extends ReactiveViewModel {
  final SessionService _sessionService;
  final ThemeService _themeService;
  final NavigationService _navigationService;
  final CompanySettingsStore? _settingsStore;

  AppShellViewModel({
    required String activeKey,
    bool initialCollapsed = false,
    SessionService? sessionService,
    ThemeService? themeService,
    NavigationService? navigationService,
    CompanySettingsStore? settingsStore,
  })  : _activeKey = activeKey,
        _isCollapsed = initialCollapsed,
        _isMastersExpanded = activeKey.startsWith('masters'),
        _sessionService = sessionService ?? locator<SessionService>(),
        _themeService = themeService ?? locator<ThemeService>(),
        _navigationService = navigationService ?? locator<NavigationService>(),
        _settingsStore = settingsStore ??
            (locator.isRegistered<CompanySettingsStore>()
                ? locator<CompanySettingsStore>()
                : null) {
    _sessionService.addListener(notifyListeners);
    _settingsStore?.addListener(notifyListeners);
  }

  @override
  void dispose() {
    _sessionService.removeListener(notifyListeners);
    _settingsStore?.removeListener(notifyListeners);
    super.dispose();
  }

  final String _activeKey;
  bool _isCollapsed;
  bool _isMastersExpanded;
  bool _isSwitchingCompany = false;
  String? _switchError;

  String get activeKey => _activeKey;
  bool get isCollapsed => _isCollapsed;
  bool get isMastersExpanded => _isMastersExpanded;
  bool get isSwitchingCompany => _isSwitchingCompany;
  String? get switchError => _switchError;

  UserModel? get currentUser => _sessionService.currentUser;
  List<CompanyMembershipModel> get companies => _sessionService.companies;
  CompanyModel? get activeCompany => _sessionService.activeCompany;
  String? get activeCompanyLogoUrl =>
      _settingsStore?.effectiveLogoUrl ?? _sessionService.activeCompany?.logo;
  RoleModel? get activeRole => _sessionService.activeRole;
  ThemeMode get themeMode => _themeService.themeMode;

  @override
  List<ListenableServiceMixin> get listenableServices => [];

  void toggleSidebarCollapse() {
    _isCollapsed = !_isCollapsed;
    notifyListeners();
  }

  void toggleMastersExpanded() {
    _isMastersExpanded = !_isMastersExpanded;
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await _themeService.setThemeMode(mode);
    notifyListeners();
  }

  Future<bool> switchCompany(
    int companyId, {
    Future<void> Function()? onCompanyChanged,
  }) async {
    if (_sessionService.activeCompany?.id == companyId) {
      return true;
    }

    _switchError = null;
    _isSwitchingCompany = true;
    notifyListeners();

    try {
      await _sessionService.selectAndVerifyCompany(companyId);
      if (onCompanyChanged != null) {
        await onCompanyChanged();
      }
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _switchError = e.message;
      notifyListeners();
      return false;
    } catch (_) {
      _switchError = 'Failed to switch company.';
      notifyListeners();
      return false;
    } finally {
      _isSwitchingCompany = false;
      notifyListeners();
    }
  }

  Future<void> navigateTo(AppNavItem item) async {
    if (item.key == _activeKey) {
      return;
    }

    if (item.key == 'dashboard') {
      await _navigationService.replaceWithDashboardView();
      return;
    }

    if (item.key == 'masters.categories') {
      await _navigationService.replaceWithCategoriesView();
      return;
    }

    if (item.key == 'masters.units') {
      await _navigationService.replaceWithUnitsView();
      return;
    }

    if (item.key == 'masters.brands') {
      await _navigationService.replaceWithBrandsView();
      return;
    }

    if (item.key == 'masters.tax_rates') {
      await _navigationService.replaceWithTaxRatesView();
      return;
    }

    if (item.key == 'masters.payment_methods') {
      await _navigationService.replaceWithPaymentMethodsView();
      return;
    }

    if (item.key == 'customer') {
      await _navigationService.replaceWithCustomersView();
      return;
    }

    if (item.key == 'vendor') {
      await _navigationService.replaceWithVendorsView();
      return;
    }

    if (item.key == 'products') {
      await _navigationService.replaceWithProductsView();
      return;
    }

    if (item.key == 'inventory_management') {
      await _navigationService.replaceWithInventoryView();
      return;
    }

    if (item.key == 'purchase') {
      await _navigationService.replaceWithPurchaseView();
      return;
    }

    if (item.key == 'expense') {
      await _navigationService.replaceWithExpenseView();
      return;
    }

    if (item.key == 'user_management') {
      await _navigationService.replaceWithUserManagementView();
      return;
    }

    if (item.key == 'dc_challan') {
      await _navigationService.replaceWithDeliveryChallanView();
      return;
    }

    if (item.key == 'quotation') {
      await _navigationService.replaceWithQuotationView();
      return;
    }

    if (item.key == 'billing_pos') {
      await _navigationService.replaceWithBillingPosView();
      return;
    }

    if (item.key == 'payment_management') {
      await _navigationService.replaceWithPaymentManagementView();
      return;
    }

    if (item.key == 'cash_bank') {
      await _navigationService.replaceWithCashBankView();
      return;
    }

    if (item.key == 'returns_management') {
      await _navigationService.replaceWithReturnsManagementView();
      return;
    }

    if (item.key == 'reports') {
      await _navigationService.replaceWithReportsView();
      return;
    }

    if (item.key == 'settings') {
      await _navigationService.replaceWithSettingsView();
      return;
    }

    await _navigationService.replaceWithModulePlaceholderView(
      title: item.label,
      moduleKey: item.key,
    );
  }

  Future<void> logout() async {
    await _sessionService.logout();
  }
}
