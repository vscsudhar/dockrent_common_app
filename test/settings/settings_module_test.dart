import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/config/app_config.dart';
import 'package:dockrent_app/core/network/api_client.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/core/network/api_response.dart';
import 'package:dockrent_app/core/storage/preferences_service.dart';
import 'package:dockrent_app/models/auth/user_model.dart';
import 'package:dockrent_app/models/common/paginated_result.dart';
import 'package:dockrent_app/models/company/company_membership_model.dart';
import 'package:dockrent_app/models/company/company_model.dart';
import 'package:dockrent_app/models/company/role_model.dart';
import 'package:dockrent_app/services/session_service.dart';
import 'package:dockrent_app/services/theme_service.dart';
import 'package:dockrent_app/ui/common/app_theme.dart';
import 'package:dockrent_app/ui/views/masters/models/payment_method_model.dart';
import 'package:dockrent_app/ui/views/masters/models/tax_rate_model.dart';
import 'package:dockrent_app/ui/views/masters/services/masters_service.dart';
import 'package:dockrent_app/ui/views/settings/models/settings_models.dart';
import 'package:dockrent_app/ui/views/settings/services/settings_service.dart';
import 'package:dockrent_app/ui/views/settings/settings_view.dart';
import 'package:dockrent_app/ui/views/settings/settings_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stacked_services/stacked_services.dart';

class _MockNavigationService extends Mock implements NavigationService {}

class _FakeSessionService extends Mock implements SessionService {
  int companyId = 1;
  String roleSlug = 'company_owner';

  @override
  UserModel? get currentUser =>
      const UserModel(id: 1, name: 'Admin User', email: 'admin@test.com');

  @override
  CompanyModel? get activeCompany => CompanyModel(
        id: companyId,
        name: 'DockRent $companyId',
        slug: 'dockrent-$companyId',
      );

  @override
  RoleModel? get activeRole => RoleModel(
        id: 1,
        name: roleSlug,
        slug: roleSlug,
        isSystem: true,
      );

  @override
  List<CompanyMembershipModel> get companies => [
        CompanyMembershipModel(
          membershipId: 1,
          company: activeCompany!,
          role: activeRole!,
        ),
      ];
}

class _StubHttpAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;

  _StubHttpAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Map<String, dynamic> body, {int status = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

class _StubMastersService extends MastersService {
  _StubMastersService()
      : super(
          apiClient: ApiClient(
            tokenProvider: () async => 'tok',
            companyIdProvider: () async => 1,
          ),
        );

  @override
  Future<PaginatedResult<TaxRateModel>> getTaxRates({
    String? search,
    bool? isActive,
    int page = 1,
    int perPage = 15,
    String sortBy = 'name',
    String sortDirection = 'asc',
  }) async {
    return const PaginatedResult(
      items: [
        TaxRateModel(
          id: 1,
          companyId: 1,
          name: 'GST 18%',
          code: 'GST18',
          rate: 18.0,
          isActive: true,
        ),
      ],
      meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
    );
  }

  @override
  Future<PaginatedResult<PaymentMethodModel>> getPaymentMethods({
    String? search,
    String? type,
    bool? isActive,
    int page = 1,
    int perPage = 15,
    String sortBy = 'name',
    String sortDirection = 'asc',
  }) async {
    return const PaginatedResult(
      items: [
        PaymentMethodModel(
          id: 2,
          companyId: 1,
          name: 'Cash',
          code: 'CASH',
          type: 'cash',
          isActive: true,
        ),
      ],
      meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
    );
  }
}

class _StubSettingsService extends SettingsService {
  _StubSettingsService()
      : super(
          apiClient: ApiClient(
            tokenProvider: () async => 'tok',
            companyIdProvider: () async => 1,
          ),
        );

  Future<CompanyAllSettingsModel> Function()? onGetAll;
  Future<CompanyAppearanceModel> Function()? onGetAppearance;
  Future<CompanyProfileSettingsModel> Function(Map<String, dynamic>)?
      onUpdateProfile;

  @override
  Future<CompanyAllSettingsModel> getAllSettings() async {
    if (onGetAll != null) return onGetAll!();
    return const CompanyAllSettingsModel(
      profile: CompanyProfileSettingsModel(
        id: 1,
        name: 'DockRent A',
        slug: 'dockrent-a',
        email: 'info@dockrent.test',
      ),
      preferences: CompanyPreferencesModel(
        dateFormat: 'DD-MM-YYYY',
        timezone: 'Asia/Kolkata',
        currencyCode: 'INR',
        currencySymbol: '₹',
      ),
      appearance: CompanyAppearanceModel(
        themeMode: 'light',
        primaryColor: '#1E40AF',
        secondaryColor: '#0F766E',
      ),
      documents: CompanyDocumentSettingsModel(
        invoicePrefix: 'INV-',
        invoiceNumberPadding: 4,
        defaultTaxRateId: 1,
        defaultPaymentMethodId: 2,
      ),
    );
  }

  @override
  Future<CompanyAppearanceModel> getAppearance() async {
    if (onGetAppearance != null) return onGetAppearance!();
    return const CompanyAppearanceModel(
      themeMode: 'dark',
      primaryColor: '#7C3AED',
    );
  }

  @override
  Future<List<CompanyModuleSettingItem>> getModules() async => const [
        CompanyModuleSettingItem(
          moduleId: 1,
          slug: 'settings',
          name: 'Settings',
          isPlatformActive: true,
          isEnabled: true,
          canDisable: false,
        ),
        CompanyModuleSettingItem(
          moduleId: 2,
          slug: 'quotation',
          name: 'Quotation',
          isPlatformActive: true,
          isEnabled: true,
          canDisable: true,
        ),
        CompanyModuleSettingItem(
          moduleId: 3,
          slug: 'enterprise',
          name: 'Enterprise Addon',
          isPlatformActive: false,
          isEnabled: false,
          canDisable: true,
        ),
      ];

  @override
  Future<CompanyProfileSettingsModel> updateProfile(
    Map<String, dynamic> payload,
  ) async {
    if (onUpdateProfile != null) return onUpdateProfile!(payload);
    return CompanyProfileSettingsModel(
      id: 1,
      name: payload['name']?.toString() ?? 'DockRent A',
      slug: 'dockrent-a',
    );
  }

  @override
  Future<CompanyPreferencesModel> updatePreferences(
    CompanyPreferencesModel prefs,
  ) async =>
      prefs;

  @override
  Future<CompanyAppearanceModel> updateAppearance(
    CompanyAppearanceModel appearance,
  ) async =>
      appearance;

  @override
  Future<CompanyDocumentSettingsModel> updateDocuments(
    CompanyDocumentSettingsModel docs,
  ) async =>
      docs;

  @override
  Future<List<CompanyModuleSettingItem>> updateModules(
    List<CompanyModuleSettingItem> modules,
  ) async =>
      modules;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeSessionService sessionService;
  late ThemeService themeService;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await locator.reset();
    sessionService = _FakeSessionService();
    final prefs = PreferencesService();
    themeService = ThemeService(preferencesService: prefs);
    locator.registerSingleton<SessionService>(sessionService);
    locator.registerSingleton<ThemeService>(themeService);
    locator.registerSingleton<NavigationService>(_MockNavigationService());
  });

  tearDown(() async {
    await locator.reset();
  });

  group('SettingsService API contract', () {
    test('calls all 8 settings endpoints and parses responses', () async {
      final called = <String>[];
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost/api/v1'));
      dio.httpClientAdapter = _StubHttpAdapter((options) async {
        called.add('${options.method} ${options.path}');
        if (options.path == '/settings') {
          return _jsonResponse({
            'success': true,
            'data': {
              'profile': {'id': 1, 'name': 'DockRent A', 'slug': 'dockrent-a'},
              'preferences': {
                'currency_code': 'INR',
                'timezone': 'Asia/Kolkata'
              },
              'appearance': {'theme_mode': 'dark', 'primary_color': '#1E40AF'},
              'documents': {
                'invoice_prefix': 'FY26-',
                'invoice_number_padding': 5
              },
            },
          });
        }
        if (options.path == '/settings/appearance') {
          return _jsonResponse({
            'success': true,
            'data': {'theme_mode': 'dark', 'primary_color': '#0F766E'},
          });
        }
        if (options.path == '/settings/modules') {
          return _jsonResponse({
            'success': true,
            'data': {
              'modules': [
                {
                  'module_id': 1,
                  'slug': 'settings',
                  'name': 'Settings',
                  'is_platform_active': true,
                  'is_enabled': true,
                  'can_disable': false,
                }
              ],
            },
          });
        }
        return _jsonResponse({'success': true, 'data': {}});
      });

      final api = ApiClient(
        config: AppConfig(),
        tokenProvider: () async => 'tok',
        companyIdProvider: () async => 1,
        dio: dio,
      );
      final svc = SettingsService(apiClient: api);

      final all = await svc.getAllSettings();
      expect(all.profile.name, 'DockRent A');
      expect(all.documents.invoicePrefix, 'FY26-');

      final app = await svc.getAppearance();
      expect(app.themeMode, 'dark');

      final mods = await svc.getModules();
      expect(mods.single.slug, 'settings');

      await svc.updateProfile({'name': 'New Name'});
      await svc.updatePreferences(const CompanyPreferencesModel());
      await svc.updateAppearance(const CompanyAppearanceModel());
      await svc.updateDocuments(const CompanyDocumentSettingsModel());
      await svc.updateModules(mods);

      expect(
          called,
          containsAll([
            'GET /settings',
            'GET /settings/appearance',
            'GET /settings/modules',
            'PUT /settings/profile',
            'PUT /settings/preferences',
            'PUT /settings/appearance',
            'PUT /settings/documents',
            'PUT /settings/modules',
          ]));
    });
  });

  group('SettingsViewModel behavior', () {
    test(
        'handles 422 field errors, appearance preview/cancel/save, company switch, and cashier fallback',
        () async {
      final stub = _StubSettingsService();
      final vm = SettingsViewModel(
        settingsService: stub,
        themeService: themeService,
        sessionService: sessionService,
        mastersService: _StubMastersService(),
      );

      await vm.init();
      expect(vm.profile.name, 'DockRent A');
      expect(themeService.themeMode, ThemeMode.light);

      // 422 field error on profile
      stub.onUpdateProfile = (_) async => throw const ApiException(
            message: 'Validation failed',
            statusCode: 422,
            errors: {
              'email': ['Invalid email address.'],
            },
          );
      final savedOk = await vm.saveProfile({'name': 'X', 'email': 'bad'});
      expect(savedOk, isFalse);
      expect(vm.fieldError('email'), 'Invalid email address.');

      // Appearance preview -> cancel restores persisted
      vm.updateDraftAppearance(
        vm.appearance.copyWith(themeMode: 'dark', primaryColor: '#BE123C'),
      );
      expect(themeService.isPreviewing, isTrue);
      expect(themeService.themeMode, ThemeMode.dark);

      vm.cancelAppearancePreview();
      expect(themeService.isPreviewing, isFalse);
      expect(themeService.themeMode, ThemeMode.light);

      // Save appearance persists & applies
      vm.updateDraftAppearance(
        vm.appearance.copyWith(themeMode: 'dark'),
      );
      await vm.saveAppearance();
      expect(themeService.isPreviewing, isFalse);
      expect(themeService.themeMode, ThemeMode.dark);

      // Module protection: cannot disable settings, cannot enable inactive
      vm.toggleModule('settings', false);
      expect(
        vm.modules.firstWhere((m) => m.slug == 'settings').isEnabled,
        isTrue,
      );
      vm.toggleModule('enterprise', true);
      expect(
        vm.modules.firstWhere((m) => m.slug == 'enterprise').isEnabled,
        isFalse,
      );

      // Company switch refreshes theme
      sessionService.companyId = 2;
      stub.onGetAll = () async => const CompanyAllSettingsModel(
            profile: CompanyProfileSettingsModel(id: 2, name: 'DockRent B'),
            appearance: CompanyAppearanceModel(themeMode: 'light'),
          );
      await vm.onCompanyChanged();
      expect(vm.profile.name, 'DockRent B');
      expect(themeService.themeMode, ThemeMode.light);

      // Cashier 403 on /settings falls back to /settings/appearance read-only
      sessionService.roleSlug = 'cashier';
      stub.onGetAll = () async => throw const ApiException(
            message: 'Forbidden',
            statusCode: 403,
          );
      stub.onGetAppearance = () async => const CompanyAppearanceModel(
            themeMode: 'dark',
            primaryColor: '#7C3AED',
          );
      await vm.loadAll();
      expect(vm.appearanceOnlyMode, isTrue);
      expect(vm.canEdit, isFalse);
      expect(themeService.themeMode, ThemeMode.dark);
    });
  });

  group('SettingsView UI & Responsive Layout', () {
    Widget buildApp(SettingsViewModel vm, Size size) {
      return MaterialApp(
        theme: AppTheme.lightTheme,
        home: MediaQuery(
          data: MediaQueryData(size: size),
          child: SettingsView(viewModel: vm),
        ),
      );
    }

    testWidgets('renders sections, masters dropdowns, and read-only mode',
        (tester) async {
      tester.view.physicalSize = const Size(1366, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final vm = SettingsViewModel(
        settingsService: _StubSettingsService(),
        themeService: themeService,
        sessionService: sessionService,
        mastersService: _StubMastersService(),
      );

      await tester.pumpWidget(buildApp(vm, const Size(1366, 900)));
      await tester.pumpAndSettle();

      expect(find.text('Company Name *'), findsOneWidget);
      expect(find.text('Save Profile'), findsOneWidget);

      await tester.tap(find.text('Invoice & Documents'));
      await tester.pumpAndSettle();
      expect(find.text('Invoice Prefix'), findsOneWidget);
      expect(find.text('GST 18% (18.0%)'), findsOneWidget);

      await tester.tap(find.text('Modules & Features'));
      await tester.pumpAndSettle();
      expect(find.text('Quotation'), findsAtLeastNWidgets(1));
      expect(find.text('Enterprise Addon'), findsOneWidget);
      expect(find.text('Inactive at platform level'), findsOneWidget);
    });

    for (final width in [320.0, 375.0, 430.0, 768.0, 1024.0, 1366.0, 1920.0]) {
      testWidgets(
        'renders cleanly without overflow at ${width.toInt()}px width',
        (tester) async {
          tester.view.physicalSize = Size(width, 900);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          final vm = SettingsViewModel(
            settingsService: _StubSettingsService(),
            themeService: themeService,
            sessionService: sessionService,
            mastersService: _StubMastersService(),
          );

          await tester.pumpWidget(buildApp(vm, Size(width, 900)));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
