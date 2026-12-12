import 'dart:async';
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
import 'package:dockrent_app/ui/views/vendors/models/vendor_model.dart';
import 'package:dockrent_app/services/session_service.dart';
import 'package:dockrent_app/services/theme_service.dart';
import 'package:dockrent_app/ui/views/vendors/services/vendor_service.dart';
import 'package:dockrent_app/ui/common/app_theme.dart';
import 'package:dockrent_app/ui/views/vendors/vendor_form_view.dart';
import 'package:dockrent_app/ui/views/vendors/vendors_view.dart';
import 'package:dockrent_app/ui/views/vendors/vendors_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_helpers.dart';

class _StubHttpAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) onFetch;
  _StubHttpAdapter(this.onFetch);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      onFetch(options);

  @override
  void close({bool force = false}) {}
}

class _FakeVendorService extends Mock implements VendorService {
  Future<PaginatedResult<VendorModel>> Function({
    String? search,
    String? vendorType,
    bool? isActive,
    int page,
  })? onGetVendors;

  @override
  Future<PaginatedResult<VendorModel>> getVendors({
    String? search,
    String? vendorType,
    bool? isActive,
    int page = 1,
    int perPage = 15,
    String sortBy = 'name',
    String sortDirection = 'asc',
  }) {
    if (onGetVendors != null) {
      return onGetVendors!(
        search: search,
        vendorType: vendorType,
        isActive: isActive,
        page: page,
      );
    }
    return Future.value(
      const PaginatedResult(
        items: [],
        meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 0),
      ),
    );
  }
}

class _FakeSessionService extends Mock implements SessionService {
  @override
  UserModel? get currentUser =>
      const UserModel(id: 1, name: 'Owner', email: 'owner@dockrent.test');

  @override
  CompanyModel? get activeCompany =>
      const CompanyModel(id: 1, name: 'Alpha Corp', slug: 'alpha-corp');

  @override
  List<CompanyMembershipModel> get companies => const [
        CompanyMembershipModel(
          membershipId: 1,
          company: CompanyModel(id: 1, name: 'Alpha Corp', slug: 'alpha-corp'),
          role: RoleModel(
            id: 1,
            name: 'Owner',
            slug: 'company_owner',
            isSystem: true,
          ),
        ),
      ];
}

void main() {
  group('VendorModel & VendorService -', () {
    test(
        'VendorModel parses nullable fields and decimal opening_balance safely',
        () {
      final model = VendorModel.fromJson({
        'id': 12,
        'company_id': 1,
        'vendor_type': 'business',
        'vendor_code': 'VEND-0001',
        'name': 'Global Suppliers',
        'phone': null,
        'email': null,
        'gstin': '29ABCDE1234F1Z5',
        'shipping_same_as_billing': true,
        'opening_balance': '3200.75',
        'opening_balance_type': 'payable',
        'is_active': true,
      });

      expect(model.id, 12);
      expect(model.vendorTypeLabel, 'Business');
      expect(model.phone, isNull);
      expect(model.email, isNull);
      expect(model.openingBalance, 3200.75);
      expect(model.formattedOpeningBalance, '3200.75');
    });

    test('VendorService handles CRUD, filters, auto-code, 422, and 409',
        () async {
      final apiClient = ApiClient(
        config: AppConfig(baseUrl: 'http://127.0.0.1:8000/api/v1'),
        tokenProvider: () => 'token',
        companyIdProvider: () => 1,
      );

      apiClient.dio.httpClientAdapter = _StubHttpAdapter((options) async {
        if (options.method == 'GET' && options.path == '/vendors') {
          expect(options.headers['X-Company-Id'], '1');
          expect(options.queryParameters['search'], 'Global');
          expect(options.queryParameters['vendor_type'], 'business');
          expect(options.queryParameters['is_active'], 'true');
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'Vendors retrieved',
              'data': [
                {
                  'id': 1,
                  'vendor_type': 'business',
                  'vendor_code': 'VEND-0001',
                  'name': 'Global Suppliers',
                  'opening_balance': '0.00',
                  'opening_balance_type': 'none',
                  'is_active': true,
                }
              ],
              'meta': {
                'current_page': 1,
                'last_page': 1,
                'per_page': 15,
                'total': 1,
              },
            }),
            200,
            headers: {
              Headers.contentTypeHeader: ['application/json']
            },
          );
        }

        if (options.method == 'POST' && options.path == '/vendors') {
          final body = options.data as Map<String, dynamic>;
          if (body['name'] == 'Valid Auto') {
            expect(body.containsKey('vendor_code'), isFalse);
            return ResponseBody.fromString(
              jsonEncode({
                'success': true,
                'message': 'Vendor created',
                'data': {
                  'id': 2,
                  'vendor_type': 'business',
                  'vendor_code': 'VEND-0002',
                  'name': 'Valid Auto',
                  'opening_balance': '0.00',
                  'opening_balance_type': 'none',
                  'is_active': true,
                },
              }),
              201,
              headers: {
                Headers.contentTypeHeader: ['application/json']
              },
            );
          }
          return ResponseBody.fromString(
            jsonEncode({
              'success': false,
              'message': 'Validation failed',
              'errors': {
                'gstin': ['The gstin field format is invalid.'],
              },
            }),
            422,
            headers: {
              Headers.contentTypeHeader: ['application/json']
            },
          );
        }

        return ResponseBody.fromString(
          jsonEncode({
            'success': false,
            'message':
                'Cannot delete a vendor referenced by existing transactions.',
          }),
          409,
          headers: {
            Headers.contentTypeHeader: ['application/json']
          },
        );
      });

      final service = VendorService(apiClient: apiClient);

      final result = await service.getVendors(
        search: 'Global',
        vendorType: 'business',
        isActive: true,
      );
      expect(result.items.length, 1);
      expect(result.items.first.vendorCode, 'VEND-0001');

      final created = await service.createVendor(
        vendorType: 'business',
        name: 'Valid Auto',
      );
      expect(created.vendorCode, 'VEND-0002');

      await expectLater(
        service.createVendor(
          vendorType: 'business',
          name: 'Bad GSTIN',
          gstin: 'BAD',
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 422)
              .having((e) => e.fieldError('gstin'), 'gstin',
                  'The gstin field format is invalid.'),
        ),
      );

      await expectLater(
        service.deleteVendor(1),
        throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'statusCode', 409)),
      );
    });
  });

  group('VendorsViewModel -', () {
    late _FakeVendorService fakeService;
    late VendorsViewModel viewModel;

    setUp(() {
      fakeService = _FakeVendorService();
      viewModel = VendorsViewModel(vendorService: fakeService);
    });

    tearDown(() => viewModel.dispose());

    test('prevents stale responses from old company during company switch',
        () async {
      final oldCompleter = Completer<PaginatedResult<VendorModel>>();
      var call = 0;

      fakeService.onGetVendors = ({
        String? search,
        String? vendorType,
        bool? isActive,
        int page = 1,
      }) {
        call++;
        if (call == 1) {
          return oldCompleter.future;
        }
        return Future.value(
          const PaginatedResult(
            items: [
              VendorModel(
                id: 2,
                vendorCode: 'VEND-0001',
                name: 'Beta Vendor',
              ),
            ],
            meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
          ),
        );
      };

      final oldFuture = viewModel.loadVendors();

      await viewModel.onCompanyChanged();
      expect(viewModel.vendors.first.name, 'Beta Vendor');

      oldCompleter.complete(
        const PaginatedResult(
          items: [
            VendorModel(
              id: 1,
              vendorCode: 'VEND-0001',
              name: 'Stale Alpha Vendor',
            ),
          ],
          meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
        ),
      );
      await oldFuture;

      expect(viewModel.vendors.length, 1);
      expect(viewModel.vendors.first.name, 'Beta Vendor');
    });
  });

  group('VendorsView & VendorFormView Responsive -', () {
    late _FakeVendorService fakeService;
    late ThemeService themeService;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await locator.reset();
      registerServices();

      fakeService = _FakeVendorService();
      fakeService.onGetVendors = ({
        String? search,
        String? vendorType,
        bool? isActive,
        int page = 1,
      }) async =>
          const PaginatedResult(
            items: [
              VendorModel(
                id: 1,
                vendorType: 'business',
                vendorCode: 'VEND-0001',
                name: 'Global Suppliers',
                phone: '9876511111',
                email: 'sales@globalsuppliers.test',
                gstin: '29ABCDE1234F1Z5',
                openingBalance: 1200.0,
                openingBalanceType: 'payable',
                isActive: true,
              ),
            ],
            meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 1),
          );

      themeService = ThemeService(preferencesService: PreferencesService());
      await themeService.init();

      locator.registerSingleton<VendorService>(fakeService);
      locator.registerSingleton<SessionService>(_FakeSessionService());
      locator.registerSingleton<ThemeService>(themeService);
    });

    tearDown(() async => locator.reset());

    for (final width in [320.0, 375.0, 430.0, 768.0, 1024.0, 1366.0, 1920.0]) {
      testWidgets('VendorsView renders without overflow at ${width.toInt()}px',
          (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: MediaQuery(
              data: MediaQueryData(size: Size(width, 900)),
              child: const VendorsView(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Global Suppliers'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets(
        'VendorFormView toggles shipping fields and populates edit mode',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: VendorFormView(
              vendor: const VendorModel(
                id: 5,
                vendorType: 'business',
                vendorCode: 'VEND-0005',
                name: 'Existing Supplier',
                shippingSameAsBilling: true,
                openingBalance: 500.0,
                openingBalanceType: 'payable',
              ),
              onSave: ({
                id,
                required vendorType,
                required name,
                vendorCode,
                phone,
                alternatePhone,
                email,
                gstin,
                billingAddress,
                billingCity,
                billingState,
                billingPincode,
                billingCountry,
                shippingSameAsBilling = true,
                shippingAddress,
                shippingCity,
                shippingState,
                shippingPincode,
                shippingCountry,
                openingBalance = 0.0,
                openingBalanceType = 'none',
                notes,
                isActive = true,
              }) async =>
                  const VendorModel(id: 5, name: 'Existing Supplier'),
            ),
          ),
        ),
      );

      expect(find.text('Edit Vendor'), findsOneWidget);
      expect(find.text('Existing Supplier'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
      expect(find.text('Shipping City'), findsNothing);

      await tester.tap(find.text('Same as billing address'));
      await tester.pumpAndSettle();

      expect(find.text('Shipping City'), findsOneWidget);
    });
  });
}
