import 'package:dockrent_app/core/config/app_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppConfig -', () {
    test('uses local IPv4 development default when API_BASE_URL is not set',
        () {
      expect(AppConfig.apiBaseUrl, 'http://192.168.0.174:8000/api/v1');
      expect(AppConfig().baseUrl, 'http://192.168.0.174:8000/api/v1');
    });

    test('normalizes custom base URL by trimming whitespace and trailing slash',
        () {
      final config = AppConfig(baseUrl: '  https://api.dockrent.io/api/v1/  ');
      expect(config.baseUrl, 'https://api.dockrent.io/api/v1');
    });

    test('falls back to environment default when blank URL is passed', () {
      final config = AppConfig(baseUrl: '   ');
      expect(config.baseUrl, AppConfig.apiBaseUrl);
    });
  });
}
