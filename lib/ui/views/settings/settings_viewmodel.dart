import 'dart:typed_data';

import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/services/company_settings_store.dart';
import 'package:dockrent_app/services/session_service.dart';
import 'package:dockrent_app/services/theme_service.dart';
import 'package:dockrent_app/ui/views/masters/models/payment_method_model.dart';
import 'package:dockrent_app/ui/views/masters/models/tax_rate_model.dart';
import 'package:dockrent_app/ui/views/masters/services/masters_service.dart';
import 'package:dockrent_app/ui/views/settings/models/settings_models.dart';
import 'package:dockrent_app/ui/views/settings/services/settings_service.dart';
import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';

enum SettingsSection {
  profile('Company Profile', Icons.business_outlined),
  preferences('Preferences', Icons.tune_outlined),
  appearance('Appearance', Icons.palette_outlined),
  documents('Invoice & Documents', Icons.receipt_long_outlined),
  modules('Modules & Features', Icons.extension_outlined);

  final String label;
  final IconData icon;

  const SettingsSection(this.label, this.icon);
}

class SettingsViewModel extends BaseViewModel {
  final SettingsService _settingsService;
  final ThemeService _themeService;
  final SessionService _sessionService;
  final CompanySettingsStore? _settingsStore;
  final MastersService? _mastersService;
  final bool? _canEditOverride;

  SettingsViewModel({
    SettingsService? settingsService,
    ThemeService? themeService,
    SessionService? sessionService,
    CompanySettingsStore? settingsStore,
    MastersService? mastersService,
    bool? canEditOverride,
  })  : _settingsService = settingsService ?? locator<SettingsService>(),
        _themeService = themeService ?? locator<ThemeService>(),
        _sessionService = sessionService ?? locator<SessionService>(),
        _settingsStore = settingsStore ??
            (locator.isRegistered<CompanySettingsStore>()
                ? locator<CompanySettingsStore>()
                : null),
        _mastersService = mastersService ??
            (locator.isRegistered<MastersService>()
                ? locator<MastersService>()
                : null),
        _canEditOverride = canEditOverride;

  SettingsSection _section = SettingsSection.profile;
  bool _isLoading = false;
  bool _isSaving = false;
  bool _appearanceOnlyMode = false;
  String? _errorMessage;
  String? _successMessage;
  Map<String, List<String>> _fieldErrors = const {};
  int _loadEpoch = 0;

  CompanyProfileSettingsModel _savedProfile =
      const CompanyProfileSettingsModel();
  CompanyAppearanceModel _savedAppearance = const CompanyAppearanceModel();
  List<CompanyModuleSettingItem> _savedModules = const [];

  CompanyPreferencesModel _draftPreferences = const CompanyPreferencesModel();
  CompanyAppearanceModel _draftAppearance = const CompanyAppearanceModel();
  CompanyDocumentSettingsModel _draftDocuments =
      const CompanyDocumentSettingsModel();
  List<CompanyModuleSettingItem> _draftModules = const [];

  List<TaxRateModel> taxRates = const [];
  List<PaymentMethodModel> paymentMethods = const [];

  SettingsSection get section => _section;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get appearanceOnlyMode => _appearanceOnlyMode;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;
  Map<String, List<String>> get fieldErrors => _fieldErrors;

  bool get canEdit {
    final override = _canEditOverride;
    if (override != null) return override;
    if (_appearanceOnlyMode) return false;
    final slug = _sessionService.activeRole?.slug;
    if (slug == null || slug.isEmpty) return true;
    return const {
      'company_owner',
      'owner',
      'admin',
      'company_admin',
      'super_admin',
      'manager',
    }.contains(slug);
  }

  CompanyProfileSettingsModel get profile => _savedProfile;
  CompanyPreferencesModel get preferences => _draftPreferences;
  CompanyAppearanceModel get appearance => _draftAppearance;
  CompanyDocumentSettingsModel get documents => _draftDocuments;
  List<CompanyModuleSettingItem> get modules => _draftModules;

  bool get isPreviewingAppearance => _themeService.isPreviewing;

  String? fieldError(String field) {
    final list = _fieldErrors[field];
    return (list == null || list.isEmpty) ? null : list.first;
  }

  Future<void> init() async {
    await loadAll();
  }

  Future<void> onCompanyChanged() async {
    _loadEpoch++;
    _themeService.cancelPreview();
    await loadAll();
  }

  void selectSection(SettingsSection next) {
    if (_section == next) return;
    if (_section == SettingsSection.appearance && _themeService.isPreviewing) {
      cancelAppearancePreview();
    }
    _section = next;
    _fieldErrors = const {};
    _successMessage = null;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> loadAll() async {
    final epoch = ++_loadEpoch;
    final companyId = _sessionService.activeCompany?.id;
    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;
    _fieldErrors = const {};
    _appearanceOnlyMode = false;
    notifyListeners();

    try {
      final all = await _settingsService.getAllSettings();
      if (_isStale(epoch, companyId)) return;

      _savedProfile = all.profile;
      _savedAppearance = all.appearance;

      _draftPreferences = all.preferences;
      _draftAppearance = all.appearance;
      _draftDocuments = all.documents;

      await _themeService.applyCompanyAppearance(all.appearance);

      await Future.wait([
        _loadModules(epoch, companyId),
        _loadMasters(epoch, companyId),
      ]);
    } on ApiException catch (e) {
      if (_isStale(epoch, companyId)) return;
      if (e.statusCode == 403) {
        // Cashier/Staff can still read company-wide appearance
        await _loadAppearanceOnlyFallback(epoch, companyId);
      } else {
        _errorMessage = e.message;
      }
    } catch (_) {
      if (_isStale(epoch, companyId)) return;
      _errorMessage = 'Failed to load settings. Please try again.';
    } finally {
      if (!_isStale(epoch, companyId)) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> _loadAppearanceOnlyFallback(int epoch, int? companyId) async {
    try {
      final app = await _settingsService.getAppearance();
      if (_isStale(epoch, companyId)) return;
      _appearanceOnlyMode = true;
      _section = SettingsSection.appearance;
      _savedAppearance = app;
      _draftAppearance = app;
      await _themeService.applyCompanyAppearance(app);
    } on ApiException catch (e) {
      if (_isStale(epoch, companyId)) return;
      _errorMessage = e.message;
    } catch (_) {
      if (_isStale(epoch, companyId)) return;
      _errorMessage = 'You do not have permission to view settings.';
    }
  }

  Future<void> _loadModules(int epoch, int? companyId) async {
    try {
      final mods = await _settingsService.getModules();
      if (_isStale(epoch, companyId)) return;
      _savedModules = mods;
      _draftModules = mods;
    } catch (_) {}
  }

  Future<void> _loadMasters(int epoch, int? companyId) async {
    final ms = _mastersService;
    if (ms == null) return;
    try {
      final rates = await ms.getTaxRates(perPage: 100);
      final methods = await ms.getPaymentMethods(perPage: 100);
      if (_isStale(epoch, companyId)) return;
      taxRates = rates.items;
      paymentMethods = methods.items;
    } catch (_) {}
  }

  bool _isStale(int epoch, int? companyId) =>
      epoch != _loadEpoch || _sessionService.activeCompany?.id != companyId;

  Future<bool> saveProfile(Map<String, dynamic> payload) async {
    if (!canEdit || _isSaving) return false;
    _beginSave();
    try {
      final updated = await _settingsService.updateProfile(payload);
      _savedProfile = updated;
      _settingsStore?.applyProfile(updated);
      _sessionService.updateActiveCompanyProfile(
        name: updated.name,
        logo: _settingsStore?.effectiveLogoUrl ?? updated.logo,
      );
      await _sessionService.refreshActiveCompany();
      _finishSave('Company profile saved.');
      return true;
    } on ApiException catch (e) {
      _failSave(e);
      return false;
    } catch (_) {
      _errorMessage = 'Failed to save company profile.';
      _isSaving = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> uploadLogo(Uint8List bytes, String filename) async {
    if (!canEdit || _isSaving) return false;
    _beginSave();
    try {
      final updated = await _settingsService.uploadLogo(
        bytes: bytes,
        filename: filename,
      );
      _savedProfile = updated;
      _settingsStore?.applyProfile(updated);
      _sessionService.updateActiveCompanyProfile(
        name: updated.name,
        logo: _settingsStore?.effectiveLogoUrl ?? updated.logo,
      );
      await _sessionService.refreshActiveCompany();
      _finishSave('Company logo uploaded.');
      return true;
    } on ApiException catch (e) {
      _failSave(e);
      return false;
    } catch (_) {
      _errorMessage = 'Failed to upload company logo.';
      _isSaving = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteLogo() async {
    if (!canEdit || _isSaving) return false;
    _beginSave();
    try {
      final updated = await _settingsService.deleteLogo();
      _savedProfile = updated;
      _settingsStore?.applyProfile(updated);
      _sessionService.updateActiveCompanyProfile(
        name: updated.name,
        clearLogo: true,
      );
      await _sessionService.refreshActiveCompany();
      _finishSave('Company logo removed.');
      return true;
    } on ApiException catch (e) {
      _failSave(e);
      return false;
    } catch (_) {
      _errorMessage = 'Failed to remove company logo.';
      _isSaving = false;
      notifyListeners();
      return false;
    }
  }

  void updateDraftPreferences(CompanyPreferencesModel next) {
    _draftPreferences = next;
    _successMessage = null;
    notifyListeners();
  }

  Future<bool> savePreferences() async {
    if (!canEdit || _isSaving) return false;
    _beginSave();
    try {
      final updated =
          await _settingsService.updatePreferences(_draftPreferences);
      _draftPreferences = updated;
      _settingsStore?.applyPreferences(updated);
      _finishSave('Preferences saved.');
      return true;
    } on ApiException catch (e) {
      _failSave(e);
      return false;
    } catch (_) {
      _errorMessage = 'Failed to save preferences.';
      _isSaving = false;
      notifyListeners();
      return false;
    }
  }

  void updateDraftAppearance(
    CompanyAppearanceModel next, {
    bool preview = true,
  }) {
    _draftAppearance = next;
    _successMessage = null;
    if (preview) {
      _themeService.previewAppearance(next);
    }
    notifyListeners();
  }

  void cancelAppearancePreview() {
    _draftAppearance = _savedAppearance;
    _themeService.cancelPreview();
    notifyListeners();
  }

  Future<bool> saveAppearance() async {
    if (!canEdit || _isSaving) return false;
    _beginSave();
    try {
      final updated = await _settingsService.updateAppearance(_draftAppearance);
      _savedAppearance = updated;
      _draftAppearance = updated;
      if (_settingsStore != null) {
        await _settingsStore!.applyAppearance(updated);
      } else {
        await _themeService.applyCompanyAppearance(updated);
      }
      _finishSave('Appearance settings saved.');
      return true;
    } on ApiException catch (e) {
      _failSave(e);
      return false;
    } catch (_) {
      _errorMessage = 'Failed to save appearance settings.';
      _isSaving = false;
      notifyListeners();
      return false;
    }
  }

  void updateDraftDocuments(CompanyDocumentSettingsModel next) {
    _draftDocuments = next;
    _successMessage = null;
    notifyListeners();
  }

  Future<bool> saveDocuments() async {
    if (!canEdit || _isSaving) return false;
    _beginSave();
    try {
      final updated = await _settingsService.updateDocuments(_draftDocuments);
      _draftDocuments = updated;
      _settingsStore?.applyDocuments(updated);
      _finishSave('Invoice & document settings saved.');
      return true;
    } on ApiException catch (e) {
      _failSave(e);
      return false;
    } catch (_) {
      _errorMessage = 'Failed to save document settings.';
      _isSaving = false;
      notifyListeners();
      return false;
    }
  }

  void toggleModule(String slug, bool enabled) {
    if (!canEdit) return;
    _draftModules = _draftModules.map((m) {
      if (m.slug != slug) return m;
      if (!m.canDisable && !enabled) return m;
      if (!m.isPlatformActive && enabled) return m;
      return m.copyWith(isEnabled: enabled);
    }).toList();
    _successMessage = null;
    notifyListeners();
  }

  Future<bool> saveModules() async {
    if (!canEdit || _isSaving) return false;
    _beginSave();
    try {
      final updated = await _settingsService.updateModules(_draftModules);
      _savedModules = updated;
      _draftModules = updated;
      _settingsStore?.applyModules(updated);
      _finishSave('Module settings saved.');
      return true;
    } on ApiException catch (e) {
      _draftModules = _savedModules;
      _failSave(e);
      return false;
    } catch (_) {
      _draftModules = _savedModules;
      _errorMessage = 'Failed to save module settings.';
      _isSaving = false;
      notifyListeners();
      return false;
    }
  }

  void _beginSave() {
    _isSaving = true;
    _errorMessage = null;
    _successMessage = null;
    _fieldErrors = const {};
    notifyListeners();
  }

  void _finishSave(String message) {
    _isSaving = false;
    _successMessage = message;
    notifyListeners();
  }

  void _failSave(ApiException e) {
    _isSaving = false;
    _errorMessage = e.message;
    _fieldErrors = e.errors;
    notifyListeners();
  }

  @override
  void dispose() {
    _themeService.cancelPreview();
    super.dispose();
  }
}
