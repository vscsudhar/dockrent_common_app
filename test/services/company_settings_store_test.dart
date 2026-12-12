import 'package:dockrent_app/services/company_settings_store.dart';
import 'package:dockrent_app/services/theme_service.dart';
import 'package:dockrent_app/ui/views/settings/models/settings_models.dart';
import 'package:dockrent_app/ui/views/settings/services/settings_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeSettingsService extends Fake implements SettingsService {
  CompanyAllSettingsModel response = const CompanyAllSettingsModel(
    profile: CompanyProfileSettingsModel(
      id: 1,
      name: 'Alpha Marine',
      logo: 'http://192.168.0.174:8001/api/v1/public/company-logo/1?v=a.png',
    ),
    preferences: CompanyPreferencesModel(
      currencySymbol: r'$',
      decimalPlaces: 2,
    ),
    appearance: CompanyAppearanceModel(
      themeMode: 'dark',
      primaryColor: '#2563EB',
    ),
  );

  @override
  Future<CompanyAllSettingsModel> getAllSettings() async => response;

  @override
  Future<List<CompanyModuleSettingItem>> getModules() async => const [
        CompanyModuleSettingItem(
          moduleId: 1,
          slug: 'billing_pos',
          name: 'Billing / POS',
          isPlatformActive: true,
          isEnabled: true,
          canDisable: true,
        ),
      ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('loads company settings, notifies listeners, and busts logo cache',
      () async {
    final fakeService = _FakeSettingsService();
    final themeService = ThemeService();
    final store = CompanySettingsStore(
      settingsService: fakeService,
      themeService: themeService,
    );

    var notifications = 0;
    store.addListener(() => notifications++);

    await store.loadForCompany(1);

    expect(store.companyId, 1);
    expect(store.profile.name, 'Alpha Marine');
    expect(store.currencySymbol, r'$');
    expect(store.formatAmount(120), r'$120.00');
    expect(store.effectiveLogoUrl, contains('_lv='));
    expect(themeService.themeMode.name, 'dark');
    expect(notifications, greaterThanOrEqualTo(1));

    final initialVersion = store.logoVersion;
    store.applyProfile(
      const CompanyProfileSettingsModel(
        id: 1,
        name: 'Alpha Marine',
        logo: 'http://192.168.0.174:8001/api/v1/public/company-logo/1?v=b.png',
      ),
    );
    expect(store.logoVersion, greaterThan(initialVersion));
    expect(store.effectiveLogoUrl, contains('v=b.png'));

    store.clear();
    expect(store.companyId, isNull);
    expect(store.effectiveLogoUrl, isNull);
    expect(store.profile.name, isEmpty);
  });
}
