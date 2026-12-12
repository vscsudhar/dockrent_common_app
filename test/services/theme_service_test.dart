import 'package:dockrent_app/core/storage/preferences_service.dart';
import 'package:dockrent_app/services/theme_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('ThemeService -', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('loads saved ThemeMode and persists dynamic changes', () async {
      final prefs = PreferencesService();
      await prefs.saveThemeMode(ThemeMode.dark);

      final themeService = ThemeService(preferencesService: prefs);
      await themeService.init();
      expect(themeService.themeMode, ThemeMode.dark);

      var notified = false;
      themeService.addListener(() => notified = true);

      await themeService.setThemeMode(ThemeMode.light);
      expect(notified, isTrue);
      expect(themeService.themeMode, ThemeMode.light);
      expect(await prefs.readThemeMode(), ThemeMode.light);
    });

    test('supports company-level theme preference extension point', () async {
      final themeService =
          ThemeService(preferencesService: PreferencesService());
      await themeService.init();

      await themeService.applyCompanyThemePreference('dark');
      expect(themeService.themeMode, ThemeMode.dark);

      await themeService.applyCompanyThemePreference('invalid');
      expect(themeService.themeMode, ThemeMode.dark);
    });
  });
}
