import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PreferencesService {
  static const String _themeModeKey = 'dockrent_theme_mode';
  static const String _lastCompanyIdKey = 'dockrent_last_company_id';

  final SharedPreferences? _injectedPrefs;

  PreferencesService({SharedPreferences? preferences})
      : _injectedPrefs = preferences;

  Future<SharedPreferences> get _prefs async =>
      _injectedPrefs ?? await SharedPreferences.getInstance();

  Future<void> saveThemeMode(ThemeMode mode) async {
    final prefs = await _prefs;
    await prefs.setString(_themeModeKey, mode.name);
  }

  Future<ThemeMode> readThemeMode() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_themeModeKey);

    return ThemeMode.values.firstWhere(
      (mode) => mode.name == raw,
      orElse: () => ThemeMode.system,
    );
  }

  Future<void> saveLastCompanyId(int companyId) async {
    final prefs = await _prefs;
    await prefs.setInt(_lastCompanyIdKey, companyId);
  }

  Future<int?> readLastCompanyId() async {
    final prefs = await _prefs;
    return prefs.getInt(_lastCompanyIdKey);
  }

  Future<void> clearLastCompanyId() async {
    final prefs = await _prefs;
    await prefs.remove(_lastCompanyIdKey);
  }

  Future<void> clearOnLogout({bool clearTheme = false}) async {
    final prefs = await _prefs;
    await prefs.remove(_lastCompanyIdKey);
    if (clearTheme) {
      await prefs.remove(_themeModeKey);
    }
  }
}
