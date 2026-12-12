// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// StackedLocatorGenerator
// **************************************************************************

// ignore_for_file: public_member_api_docs, implementation_imports, depend_on_referenced_packages

import 'package:stacked_services/src/bottom_sheet/bottom_sheet_service.dart';
import 'package:stacked_services/src/dialog/dialog_service.dart';
import 'package:stacked_services/src/navigation/navigation_service.dart';
import 'package:stacked_shared/stacked_shared.dart';

import '../core/config/app_config.dart';
import '../core/network/api_client.dart';
import '../core/storage/preferences_service.dart';
import '../core/storage/secure_storage_service.dart';
import '../services/auth_service.dart';
import '../services/company_settings_store.dart';
import '../services/session_service.dart';
import '../services/theme_service.dart';
import '../ui/views/billing_pos/services/invoice_service.dart';
import '../ui/views/cash_bank/services/cash_bank_service.dart';
import '../ui/views/customer/services/customer_service.dart';
import '../ui/views/dashboard/services/dashboard_service.dart';
import '../ui/views/dc_challan/services/delivery_challan_service.dart';
import '../ui/views/expense/services/expense_service.dart';
import '../ui/views/inventory/services/inventory_service.dart';
import '../ui/views/masters/services/masters_service.dart';
import '../ui/views/payment_management/services/payment_service.dart';
import '../ui/views/products/services/product_service.dart';
import '../ui/views/purchase/services/purchase_service.dart';
import '../ui/views/quotation/services/quotation_service.dart';
import '../ui/views/reports/services/reports_service.dart';
import '../ui/views/returns_management/services/returns_service.dart';
import '../ui/views/settings/services/settings_service.dart';
import '../ui/views/user_management/services/company_user_service.dart';
import '../ui/views/vendors/services/vendor_service.dart';

final locator = StackedLocator.instance;

Future<void> setupLocator(
    {String? environment, EnvironmentFilter? environmentFilter}) async {
// Register environments
  locator.registerEnvironment(
      environment: environment, environmentFilter: environmentFilter);

// Register dependencies
  locator.registerLazySingleton(() => BottomSheetService());
  locator.registerLazySingleton(() => DialogService());
  locator.registerLazySingleton(() => NavigationService());
  locator.registerLazySingleton(() => AppConfig());
  locator.registerLazySingleton(() => SecureStorageService());
  locator.registerLazySingleton(() => PreferencesService());
  locator.registerLazySingleton(() => ApiClient());
  locator.registerLazySingleton(() => ThemeService());
  locator.registerLazySingleton(() => CompanySettingsStore());
  locator.registerLazySingleton(() => AuthService());
  locator.registerLazySingleton(() => SessionService());
  locator.registerLazySingleton(() => MastersService());
  locator.registerLazySingleton(() => CustomerService());
  locator.registerLazySingleton(() => VendorService());
  locator.registerLazySingleton(() => ProductService());
  locator.registerLazySingleton(() => InventoryService());
  locator.registerLazySingleton(() => PurchaseService());
  locator.registerLazySingleton(() => ExpenseService());
  locator.registerLazySingleton(() => CompanyUserService());
  locator.registerLazySingleton(() => DeliveryChallanService());
  locator.registerLazySingleton(() => QuotationService());
  locator.registerLazySingleton(() => InvoiceService());
  locator.registerLazySingleton(() => PaymentService());
  locator.registerLazySingleton(() => CashBankService());
  locator.registerLazySingleton(() => ReturnsService());
  locator.registerLazySingleton(() => ReportsService());
  locator.registerLazySingleton(() => DashboardService());
  locator.registerLazySingleton(() => SettingsService());
}
