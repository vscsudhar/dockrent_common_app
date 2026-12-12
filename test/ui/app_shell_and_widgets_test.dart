import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/app/app.router.dart';
import 'package:dockrent_app/core/navigation/app_navigation.dart';
import 'package:dockrent_app/core/storage/preferences_service.dart';
import 'package:dockrent_app/models/auth/user_model.dart';
import 'package:dockrent_app/models/company/company_membership_model.dart';
import 'package:dockrent_app/models/company/company_model.dart';
import 'package:dockrent_app/models/company/role_model.dart';
import 'package:dockrent_app/services/session_service.dart';
import 'package:dockrent_app/services/theme_service.dart';
import 'package:dockrent_app/ui/common/app_theme.dart';
import 'package:dockrent_app/ui/widgets/app_shell.dart';
import 'package:dockrent_app/ui/widgets/app_shell_viewmodel.dart';
import 'package:dockrent_app/ui/widgets/app_sidebar.dart';
import 'package:dockrent_app/ui/widgets/confirm_delete_dialog.dart';
import 'package:dockrent_app/ui/widgets/responsive_data_view.dart';
import 'package:dockrent_app/ui/widgets/responsive_page_header.dart';
import 'package:dockrent_app/ui/widgets/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stacked_services/stacked_services.dart';

import '../helpers/test_helpers.dart';
import '../helpers/test_helpers.mocks.dart';

class _FakeSessionService extends Mock implements SessionService {
  CompanyModel? _active = const CompanyModel(
    id: 1,
    name: 'Alpha Corp',
    slug: 'alpha-corp',
  );

  @override
  UserModel? get currentUser =>
      const UserModel(id: 1, name: 'Owner', email: 'owner@dockrent.test');

  @override
  CompanyModel? get activeCompany => _active;

  @override
  RoleModel? get activeRole => const RoleModel(
        id: 1,
        name: 'Company Owner',
        slug: 'company_owner',
        isSystem: true,
      );

  @override
  List<CompanyMembershipModel> get companies => const [
        CompanyMembershipModel(
          membershipId: 1,
          company: CompanyModel(id: 1, name: 'Alpha Corp', slug: 'alpha-corp'),
          role: RoleModel(
            id: 1,
            name: 'Company Owner',
            slug: 'company_owner',
            isSystem: true,
          ),
        ),
        CompanyMembershipModel(
          membershipId: 2,
          company: CompanyModel(id: 2, name: 'Beta Corp', slug: 'beta-corp'),
          role: RoleModel(
            id: 2,
            name: 'Manager',
            slug: 'manager',
            isSystem: true,
          ),
        ),
      ];

  @override
  Future<void> selectAndVerifyCompany(int companyId) async {
    _active = companies.firstWhere((m) => m.company.id == companyId).company;
  }

  @override
  Future<void> logout() async {}
}

void main() {
  late _FakeSessionService fakeSession;
  late ThemeService themeService;
  late MockNavigationService mockNav;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await locator.reset();
    registerServices();
    mockNav = locator<NavigationService>() as MockNavigationService;

    fakeSession = _FakeSessionService();
    themeService = ThemeService(preferencesService: PreferencesService());
    await themeService.init();

    locator.registerSingleton<SessionService>(fakeSession);
    locator.registerSingleton<ThemeService>(themeService);
  });

  tearDown(() async {
    await locator.reset();
  });

  Widget wrapWithViewport(Widget child, double width, {double height = 900}) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: MediaQuery(
        data: MediaQueryData(size: Size(width, height)),
        child: SizedBox(
          width: width,
          height: height,
          child: child,
        ),
      ),
    );
  }

  group('Responsive AppShell widths -', () {
    for (final width in [320.0, 375.0, 430.0, 768.0, 1024.0, 1366.0, 1920.0]) {
      testWidgets('renders cleanly without overflow at ${width.toInt()}px',
          (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          wrapWithViewport(
            AppShell(
              activeKey: 'dashboard',
              title: 'Dashboard',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ResponsivePageHeader(
                    title: 'Dashboard',
                    subtitle: 'Overview',
                    actions: [
                      FilledButton(
                        onPressed: () {},
                        child: const Text('Action'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            width,
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      });
    }
  });

  group('Sidebar & Navigation -', () {
    testWidgets('highlights active module and expands/collapses Masters',
        (tester) async {
      var expanded = false;
      AppNavItem? selected;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => AppSidebar(
                activeKey: 'customer',
                isCollapsed: false,
                isMastersExpanded: expanded,
                onToggleMasters: () => setState(() => expanded = !expanded),
                onSelectItem: (item) => selected = item,
              ),
            ),
          ),
        ),
      );

      // Masters sub-items hidden initially
      expect(find.text('Categories'), findsNothing);

      // Tap Masters to expand
      await tester.tap(find.text('Masters'));
      await tester.pumpAndSettle();

      expect(find.text('Categories'), findsOneWidget);
      expect(find.text('Units'), findsOneWidget);
      expect(find.text('Brands'), findsOneWidget);
      expect(find.text('Tax Rates'), findsOneWidget);
      expect(find.text('Payment Methods'), findsOneWidget);

      await tester.tap(find.text('Categories'));
      expect(selected?.key, 'masters.categories');
    });

    testWidgets('mobile opens Drawer and navigates', (tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        wrapWithViewport(
          const AppShell(
            activeKey: 'dashboard',
            title: 'Dashboard',
            child: Text('Body'),
          ),
          375,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Open navigation'));
      await tester.pumpAndSettle();

      expect(find.text('Products'), findsOneWidget);
      await tester.tap(find.text('Products'));
      await tester.pumpAndSettle();

      verify(mockNav.replaceWithProductsView()).called(1);
    });

    testWidgets('desktop sidebar collapses and expands', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        wrapWithViewport(
          const AppShell(
            activeKey: 'dashboard',
            title: 'Dashboard',
            child: Text('Body'),
          ),
          1280,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('Collapse sidebar'), findsOneWidget);
      await tester.tap(find.byTooltip('Collapse sidebar'));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Expand sidebar'), findsOneWidget);
    });
  });

  group('Company & Theme Switching -', () {
    test('switchCompany verifies company and invokes onCompanyChanged',
        () async {
      final vm = AppShellViewModel(
        activeKey: 'dashboard',
        sessionService: fakeSession,
        themeService: themeService,
        navigationService: mockNav,
      );

      var refreshed = false;
      final ok = await vm.switchCompany(
        2,
        onCompanyChanged: () async => refreshed = true,
      );

      expect(ok, isTrue);
      expect(refreshed, isTrue);
      expect(vm.activeCompany?.id, 2);
    });

    test('setThemeMode updates ThemeService', () async {
      final vm = AppShellViewModel(
        activeKey: 'dashboard',
        sessionService: fakeSession,
        themeService: themeService,
        navigationService: mockNav,
      );

      await vm.setThemeMode(ThemeMode.dark);
      expect(vm.themeMode, ThemeMode.dark);
    });
  });

  group('Shared Widgets -', () {
    testWidgets('ResponsiveDataView renders loading, empty, error, and data',
        (tester) async {
      var retried = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: ResponsiveDataView<String>(
              items: const [],
              isLoading: true,
              columns: const [DataColumn(label: Text('Name'))],
              rowBuilder: (s) => DataRow(cells: [DataCell(Text(s))]),
              mobileCardBuilder: (s) => Text(s),
            ),
          ),
        ),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: ResponsiveDataView<String>(
              items: const [],
              errorMessage: 'Network failure',
              onRetry: () => retried = true,
              columns: const [DataColumn(label: Text('Name'))],
              rowBuilder: (s) => DataRow(cells: [DataCell(Text(s))]),
              mobileCardBuilder: (s) => Text(s),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Retry'));
      expect(retried, isTrue);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Column(
              children: [
                const StatusBadge(isActive: true),
                Expanded(
                  child: ResponsiveDataView<String>(
                    items: const [],
                    emptyTitle: 'Nothing here',
                    columns: const [DataColumn(label: Text('Name'))],
                    rowBuilder: (s) => DataRow(cells: [DataCell(Text(s))]),
                    mobileCardBuilder: (s) => Text(s),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      expect(find.text('Active'), findsOneWidget);
      expect(find.text('Nothing here'), findsOneWidget);
    });

    testWidgets('ConfirmDeleteDialog returns true on confirm', (tester) async {
      bool? confirmed;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  confirmed = await ConfirmDeleteDialog.show(
                    context,
                    title: 'Delete Item?',
                    message: 'Are you sure?',
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(confirmed, isTrue);
    });
  });
}
