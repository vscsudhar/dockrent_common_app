import 'dart:convert';

import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/services/theme_service.dart';
import 'package:dockrent_app/ui/views/settings/models/settings_models.dart';
import 'package:dockrent_app/ui/views/settings/services/settings_service.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Centralized reactive store for the active company's settings & logo state.
///
/// Scoped strictly by [_companyId] so switching companies never leaks settings.
class CompanySettingsStore extends ChangeNotifier {
  final SettingsService? _settingsServiceOverride;
  final ThemeService? _themeServiceOverride;

  CompanySettingsStore({
    SettingsService? settingsService,
    ThemeService? themeService,
  })  : _settingsServiceOverride = settingsService,
        _themeServiceOverride = themeService;

  SettingsService? get _settingsService =>
      _settingsServiceOverride ??
      (locator.isRegistered<SettingsService>()
          ? locator<SettingsService>()
          : null);

  ThemeService? get _themeService =>
      _themeServiceOverride ??
      (locator.isRegistered<ThemeService>() ? locator<ThemeService>() : null);

  int? _companyId;
  int _epoch = 0;
  int _logoVersion = 0;
  bool _appearanceOnlyMode = false;

  CompanyProfileSettingsModel _profile = const CompanyProfileSettingsModel();
  CompanyPreferencesModel _preferences = const CompanyPreferencesModel();
  CompanyAppearanceModel _appearance = const CompanyAppearanceModel();
  CompanyDocumentSettingsModel _documents =
      const CompanyDocumentSettingsModel();
  List<CompanyModuleSettingItem> _modules = const [];

  int? get companyId => _companyId;
  int get logoVersion => _logoVersion;
  bool get appearanceOnlyMode => _appearanceOnlyMode;
  CompanyProfileSettingsModel get profile => _profile;
  CompanyPreferencesModel get preferences => _preferences;
  CompanyAppearanceModel get appearance => _appearance;
  CompanyDocumentSettingsModel get documents => _documents;
  List<CompanyModuleSettingItem> get modules => _modules;

  String get currencySymbol => _preferences.currencySymbol;
  int get decimalPlaces => _preferences.decimalPlaces;

  String formatAmount(num value) =>
      '$currencySymbol${value.toStringAsFixed(decimalPlaces)}';

  String? get effectiveLogoUrl {
    final raw = _profile.logo?.trim();
    if (raw == null || raw.isEmpty || !raw.startsWith('http')) return null;
    final sep = raw.contains('?') ? '&' : '?';
    return '$raw${sep}_lv=$_logoVersion';
  }

  Future<void> loadForCompany(int companyId) async {
    final epoch = ++_epoch;
    if (_companyId != companyId) {
      _resetInMemory(companyId);
      await _hydrateCache(companyId);
      if (epoch != _epoch) return;
      await _themeService?.applyCompanyAppearance(_appearance);
      notifyListeners();
    }

    final service = _settingsService;
    if (service == null) return;

    try {
      final all = await service.getAllSettings();
      if (epoch != _epoch) return;

      _evictIfLogoChanged(_profile.logo, all.profile.logo);
      _profile = all.profile;
      _preferences = all.preferences;
      _appearance = all.appearance;
      _documents = all.documents;
      _appearanceOnlyMode = false;

      try {
        final mods = await service.getModules();
        if (epoch == _epoch) _modules = mods;
      } catch (_) {}

      await _themeService?.applyCompanyAppearance(_appearance);
      await _persistCache(companyId);
      notifyListeners();
    } on ApiException catch (e) {
      if (epoch != _epoch) return;
      if (e.statusCode == 403) {
        _appearanceOnlyMode = true;
        try {
          final app = await service.getAppearance();
          if (epoch != _epoch) return;
          _appearance = app;
          await _themeService?.applyCompanyAppearance(app);
          await _persistCache(companyId);
          notifyListeners();
        } catch (_) {}
      }
    } catch (_) {
      // Keep hydrated cache on transient network errors.
    }
  }

  void applyProfile(CompanyProfileSettingsModel next) {
    _evictIfLogoChanged(_profile.logo, next.logo);
    _profile = next;
    _logoVersion++;
    if (_companyId != null) _persistCache(_companyId!);
    notifyListeners();
  }

  void applyPreferences(CompanyPreferencesModel next) {
    _preferences = next;
    if (_companyId != null) _persistCache(_companyId!);
    notifyListeners();
  }

  Future<void> applyAppearance(CompanyAppearanceModel next) async {
    _appearance = next;
    await _themeService?.applyCompanyAppearance(next);
    if (_companyId != null) await _persistCache(_companyId!);
    notifyListeners();
  }

  void applyDocuments(CompanyDocumentSettingsModel next) {
    _documents = next;
    if (_companyId != null) _persistCache(_companyId!);
    notifyListeners();
  }

  void applyModules(List<CompanyModuleSettingItem> next) {
    _modules = next;
    notifyListeners();
  }

  void clear() {
    _epoch++;
    _resetInMemory(null);
    notifyListeners();
  }

  void _resetInMemory(int? nextCompanyId) {
    _companyId = nextCompanyId;
    _appearanceOnlyMode = false;
    _profile = const CompanyProfileSettingsModel();
    _preferences = const CompanyPreferencesModel();
    _appearance = const CompanyAppearanceModel();
    _documents = const CompanyDocumentSettingsModel();
    _modules = const [];
  }

  void _evictIfLogoChanged(String? oldUrl, String? newUrl) {
    if (oldUrl != null &&
        oldUrl.isNotEmpty &&
        oldUrl != newUrl &&
        oldUrl.startsWith('http')) {
      PaintingBinding.instance.imageCache.evict(NetworkImage(oldUrl));
      _logoVersion++;
    }
  }

  String _cacheKey(int companyId) => 'company_settings_v1_$companyId';

  Future<void> _hydrateCache(int companyId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey(companyId));
      if (raw == null || raw.isEmpty) return;
      final map = jsonDecode(raw);
      if (map is! Map<String, dynamic>) return;
      if (map['preferences'] is Map<String, dynamic>) {
        _preferences = CompanyPreferencesModel.fromJson(
          map['preferences'] as Map<String, dynamic>,
        );
      }
      if (map['appearance'] is Map<String, dynamic>) {
        _appearance = CompanyAppearanceModel.fromJson(
          map['appearance'] as Map<String, dynamic>,
        );
      }
    } catch (_) {}
  }

  Future<void> _persistCache(int companyId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _cacheKey(companyId),
        jsonEncode({
          'preferences': _preferences.toJson(),
          'appearance': _appearance.toJson(),
        }),
      );
    } catch (_) {}
  }
}
