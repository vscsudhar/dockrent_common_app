import 'package:dockrent_app/core/storage/preferences_service.dart';
import 'package:dockrent_app/core/storage/secure_storage_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {
  final Map<String, String> _store = {};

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
      _store.remove(key);
    } else {
      _store[key] = value;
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
  }) async {
    return _store[key];
  }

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
    _store.remove(key);
  }
}

void main() {
  group('SecureStorageService -', () {
    late MockFlutterSecureStorage mockStorage;
    late SecureStorageService service;

    setUp(() {
      mockStorage = MockFlutterSecureStorage();
      service = SecureStorageService(storage: mockStorage);
    });

    test('saves, reads, deletes, and clears Sanctum token', () async {
      expect(await service.readToken(), isNull);

      await service.saveToken('sanctum-token-123');
      expect(await service.readToken(), 'sanctum-token-123');

      await service.deleteToken();
      expect(await service.readToken(), isNull);

      await service.saveToken('sanctum-token-456');
      await service.clearAuthData();
      expect(await service.readToken(), isNull);
    });
  });

  group('PreferencesService -', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('saves and reads ThemeMode and last company ID', () async {
      final prefs = PreferencesService();

      expect(await prefs.readThemeMode(), ThemeMode.system);
      expect(await prefs.readLastCompanyId(), isNull);

      await prefs.saveThemeMode(ThemeMode.dark);
      await prefs.saveLastCompanyId(7);

      expect(await prefs.readThemeMode(), ThemeMode.dark);
      expect(await prefs.readLastCompanyId(), 7);

      await prefs.clearOnLogout();
      expect(await prefs.readLastCompanyId(), isNull);
      expect(await prefs.readThemeMode(), ThemeMode.dark);
    });
  });
}
