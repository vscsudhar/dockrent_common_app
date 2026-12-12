import 'package:dockrent_app/core/storage/preferences_service.dart';
import 'package:dockrent_app/ui/common/app_colors.dart';
import 'package:dockrent_app/ui/common/app_theme.dart';
import 'package:dockrent_app/ui/views/settings/models/settings_models.dart';
import 'package:flutter/material.dart';

class ThemeService extends ChangeNotifier {
  final PreferencesService _preferencesService;
  ThemeMode _themeMode = ThemeMode.system;
  CompanyAppearanceModel _persistedAppearance = const CompanyAppearanceModel();
  CompanyAppearanceModel? _previewAppearance;

  ThemeService({PreferencesService? preferencesService})
      : _preferencesService = preferencesService ?? PreferencesService();

  ThemeMode get themeMode => _resolveThemeMode(effectiveAppearance.themeMode);
  CompanyAppearanceModel get persistedAppearance => _persistedAppearance;
  CompanyAppearanceModel get effectiveAppearance =>
      _previewAppearance ?? _persistedAppearance;
  bool get isPreviewing => _previewAppearance != null;

  Color get primaryColor => AppTheme.parseHexColor(
        effectiveAppearance.primaryColor,
        fallback: kcPrimaryColor,
      );

  Color get secondaryColor => AppTheme.parseHexColor(
        effectiveAppearance.secondaryColor,
        fallback: kcPrimaryColor,
      );

  double get borderRadius => effectiveAppearance.borderRadius.toDouble();

  ThemeMode _resolveThemeMode(String name) {
    final matched = ThemeMode.values.where((m) => m.name == name);
    return matched.isNotEmpty ? matched.first : _themeMode;
  }

  Future<void> init() async {
    _themeMode = await _preferencesService.readThemeMode();
    _persistedAppearance =
        _persistedAppearance.copyWith(themeMode: _themeMode.name);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    _persistedAppearance = _persistedAppearance.copyWith(themeMode: mode.name);
    notifyListeners();
    await _preferencesService.saveThemeMode(mode);
  }

  void previewAppearance(CompanyAppearanceModel preview) {
    _previewAppearance = preview;
    notifyListeners();
  }

  void cancelPreview() {
    if (_previewAppearance == null) return;
    _previewAppearance = null;
    notifyListeners();
  }

  Future<void> applyCompanyAppearance(CompanyAppearanceModel appearance) async {
    _previewAppearance = null;
    _persistedAppearance = appearance;
    final matched =
        ThemeMode.values.where((m) => m.name == appearance.themeMode);
    if (matched.isNotEmpty) {
      _themeMode = matched.first;
      await _preferencesService.saveThemeMode(_themeMode);
    }
    notifyListeners();
  }

  /// Extension point for applying a company-level theme preference
  /// once company settings API integration is added.
  Future<void> applyCompanyThemePreference(String? themeModeName) async {
    if (themeModeName == null || themeModeName.trim().isEmpty) {
      return;
    }

    final matched = ThemeMode.values.where((m) => m.name == themeModeName);
    if (matched.isNotEmpty) {
      await setThemeMode(matched.first);
    }
  }
}
