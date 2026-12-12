// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// StackedNavigatorGenerator
// **************************************************************************

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:dockrent_app/ui/views/billing_pos/billing_pos_view.dart'
    as _i21;
import 'package:dockrent_app/ui/views/cash_bank/cash_bank_view.dart' as _i23;
import 'package:dockrent_app/ui/views/cash_bank/cash_bank_viewmodel.dart'
    as _i30;
import 'package:dockrent_app/ui/views/company_selector/company_selector_view.dart'
    as _i5;
import 'package:dockrent_app/ui/views/customer/customers_view.dart' as _i12;
import 'package:dockrent_app/ui/views/dashboard/dashboard_view.dart' as _i26;
import 'package:dockrent_app/ui/views/dashboard/dashboard_viewmodel.dart'
    as _i33;
import 'package:dockrent_app/ui/views/dc_challan/delivery_challan_view.dart'
    as _i19;
import 'package:dockrent_app/ui/views/expense/expense_view.dart' as _i17;
import 'package:dockrent_app/ui/views/home/home_view.dart' as _i2;
import 'package:dockrent_app/ui/views/inventory/inventory_view.dart' as _i15;
import 'package:dockrent_app/ui/views/login/login_view.dart' as _i4;
import 'package:dockrent_app/ui/views/masters/brands/brands_view.dart' as _i9;
import 'package:dockrent_app/ui/views/masters/categories/categories_view.dart'
    as _i7;
import 'package:dockrent_app/ui/views/masters/payment_methods/payment_methods_view.dart'
    as _i11;
import 'package:dockrent_app/ui/views/masters/tax_rates/tax_rates_view.dart'
    as _i10;
import 'package:dockrent_app/ui/views/masters/units/units_view.dart' as _i8;
import 'package:dockrent_app/ui/views/module_placeholder/module_placeholder_view.dart'
    as _i6;
import 'package:dockrent_app/ui/views/payment_management/payment_management_view.dart'
    as _i22;
import 'package:dockrent_app/ui/views/products/products_view.dart' as _i14;
import 'package:dockrent_app/ui/views/purchase/purchase_view.dart' as _i16;
import 'package:dockrent_app/ui/views/quotation/quotation_view.dart' as _i20;
import 'package:dockrent_app/ui/views/reports/reports_view.dart' as _i25;
import 'package:dockrent_app/ui/views/reports/reports_viewmodel.dart' as _i32;
import 'package:dockrent_app/ui/views/returns_management/returns_management_view.dart'
    as _i24;
import 'package:dockrent_app/ui/views/returns_management/returns_management_viewmodel.dart'
    as _i31;
import 'package:dockrent_app/ui/views/settings/settings_view.dart' as _i27;
import 'package:dockrent_app/ui/views/settings/settings_viewmodel.dart' as _i34;
import 'package:dockrent_app/ui/views/startup/startup_view.dart' as _i3;
import 'package:dockrent_app/ui/views/user_management/user_management_view.dart'
    as _i18;
import 'package:dockrent_app/ui/views/vendors/vendors_view.dart' as _i13;
import 'package:flutter/foundation.dart' as _i29;
import 'package:flutter/material.dart' as _i28;
import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart' as _i1;
import 'package:stacked_services/stacked_services.dart' as _i35;

class Routes {
  static const homeView = '/home-view';

  static const startupView = '/startup-view';

  static const loginView = '/login-view';

  static const companySelectorView = '/company-selector-view';

  static const modulePlaceholderView = '/module-placeholder-view';

  static const categoriesView = '/categories-view';

  static const unitsView = '/units-view';

  static const brandsView = '/brands-view';

  static const taxRatesView = '/tax-rates-view';

  static const paymentMethodsView = '/payment-methods-view';

  static const customersView = '/customers-view';

  static const vendorsView = '/vendors-view';

  static const productsView = '/products-view';

  static const inventoryView = '/inventory-view';

  static const purchaseView = '/purchase-view';

  static const expenseView = '/expense-view';

  static const userManagementView = '/user-management-view';

  static const deliveryChallanView = '/delivery-challan-view';

  static const quotationView = '/quotation-view';

  static const billingPosView = '/billing-pos-view';

  static const paymentManagementView = '/payment-management-view';

  static const cashBankView = '/cash-bank-view';

  static const returnsManagementView = '/returns-management-view';

  static const reportsView = '/reports-view';

  static const dashboardView = '/dashboard-view';

  static const settingsView = '/settings-view';

  static const all = <String>{
    homeView,
    startupView,
    loginView,
    companySelectorView,
    modulePlaceholderView,
    categoriesView,
    unitsView,
    brandsView,
    taxRatesView,
    paymentMethodsView,
    customersView,
    vendorsView,
    productsView,
    inventoryView,
    purchaseView,
    expenseView,
    userManagementView,
    deliveryChallanView,
    quotationView,
    billingPosView,
    paymentManagementView,
    cashBankView,
    returnsManagementView,
    reportsView,
    dashboardView,
    settingsView,
  };
}

class StackedRouter extends _i1.RouterBase {
  final _routes = <_i1.RouteDef>[
    _i1.RouteDef(
      Routes.homeView,
      page: _i2.HomeView,
    ),
    _i1.RouteDef(
      Routes.startupView,
      page: _i3.StartupView,
    ),
    _i1.RouteDef(
      Routes.loginView,
      page: _i4.LoginView,
    ),
    _i1.RouteDef(
      Routes.companySelectorView,
      page: _i5.CompanySelectorView,
    ),
    _i1.RouteDef(
      Routes.modulePlaceholderView,
      page: _i6.ModulePlaceholderView,
    ),
    _i1.RouteDef(
      Routes.categoriesView,
      page: _i7.CategoriesView,
    ),
    _i1.RouteDef(
      Routes.unitsView,
      page: _i8.UnitsView,
    ),
    _i1.RouteDef(
      Routes.brandsView,
      page: _i9.BrandsView,
    ),
    _i1.RouteDef(
      Routes.taxRatesView,
      page: _i10.TaxRatesView,
    ),
    _i1.RouteDef(
      Routes.paymentMethodsView,
      page: _i11.PaymentMethodsView,
    ),
    _i1.RouteDef(
      Routes.customersView,
      page: _i12.CustomersView,
    ),
    _i1.RouteDef(
      Routes.vendorsView,
      page: _i13.VendorsView,
    ),
    _i1.RouteDef(
      Routes.productsView,
      page: _i14.ProductsView,
    ),
    _i1.RouteDef(
      Routes.inventoryView,
      page: _i15.InventoryView,
    ),
    _i1.RouteDef(
      Routes.purchaseView,
      page: _i16.PurchaseView,
    ),
    _i1.RouteDef(
      Routes.expenseView,
      page: _i17.ExpenseView,
    ),
    _i1.RouteDef(
      Routes.userManagementView,
      page: _i18.UserManagementView,
    ),
    _i1.RouteDef(
      Routes.deliveryChallanView,
      page: _i19.DeliveryChallanView,
    ),
    _i1.RouteDef(
      Routes.quotationView,
      page: _i20.QuotationView,
    ),
    _i1.RouteDef(
      Routes.billingPosView,
      page: _i21.BillingPosView,
    ),
    _i1.RouteDef(
      Routes.paymentManagementView,
      page: _i22.PaymentManagementView,
    ),
    _i1.RouteDef(
      Routes.cashBankView,
      page: _i23.CashBankView,
    ),
    _i1.RouteDef(
      Routes.returnsManagementView,
      page: _i24.ReturnsManagementView,
    ),
    _i1.RouteDef(
      Routes.reportsView,
      page: _i25.ReportsView,
    ),
    _i1.RouteDef(
      Routes.dashboardView,
      page: _i26.DashboardView,
    ),
    _i1.RouteDef(
      Routes.settingsView,
      page: _i27.SettingsView,
    ),
  ];

  final _pagesMap = <Type, _i1.StackedRouteFactory>{
    _i2.HomeView: (data) {
      final args = data.getArgs<HomeViewArguments>(
        orElse: () => const HomeViewArguments(),
      );
      return _i28.MaterialPageRoute<dynamic>(
        builder: (context) => _i2.HomeView(key: args.key),
        settings: data,
      );
    },
    _i3.StartupView: (data) {
      final args = data.getArgs<StartupViewArguments>(
        orElse: () => const StartupViewArguments(),
      );
      return _i28.MaterialPageRoute<dynamic>(
        builder: (context) => _i3.StartupView(key: args.key),
        settings: data,
      );
    },
    _i4.LoginView: (data) {
      final args = data.getArgs<LoginViewArguments>(
        orElse: () => const LoginViewArguments(),
      );
      return _i28.MaterialPageRoute<dynamic>(
        builder: (context) => _i4.LoginView(key: args.key),
        settings: data,
      );
    },
    _i5.CompanySelectorView: (data) {
      final args = data.getArgs<CompanySelectorViewArguments>(
        orElse: () => const CompanySelectorViewArguments(),
      );
      return _i28.MaterialPageRoute<dynamic>(
        builder: (context) => _i5.CompanySelectorView(key: args.key),
        settings: data,
      );
    },
    _i6.ModulePlaceholderView: (data) {
      final args = data.getArgs<ModulePlaceholderViewArguments>(nullOk: false);
      return _i28.MaterialPageRoute<dynamic>(
        builder: (context) => _i6.ModulePlaceholderView(
            key: args.key, title: args.title, moduleKey: args.moduleKey),
        settings: data,
      );
    },
    _i7.CategoriesView: (data) {
      final args = data.getArgs<CategoriesViewArguments>(
        orElse: () => const CategoriesViewArguments(),
      );
      return _i28.MaterialPageRoute<dynamic>(
        builder: (context) => _i7.CategoriesView(key: args.key),
        settings: data,
      );
    },
    _i8.UnitsView: (data) {
      final args = data.getArgs<UnitsViewArguments>(
        orElse: () => const UnitsViewArguments(),
      );
      return _i28.MaterialPageRoute<dynamic>(
        builder: (context) => _i8.UnitsView(key: args.key),
        settings: data,
      );
    },
    _i9.BrandsView: (data) {
      final args = data.getArgs<BrandsViewArguments>(
        orElse: () => const BrandsViewArguments(),
      );
      return _i28.MaterialPageRoute<dynamic>(
        builder: (context) => _i9.BrandsView(key: args.key),
        settings: data,
      );
    },
    _i10.TaxRatesView: (data) {
      final args = data.getArgs<TaxRatesViewArguments>(
        orElse: () => const TaxRatesViewArguments(),
      );
      return _i28.MaterialPageRoute<dynamic>(
        builder: (context) => _i10.TaxRatesView(key: args.key),
        settings: data,
      );
    },
    _i11.PaymentMethodsView: (data) {
      final args = data.getArgs<PaymentMethodsViewArguments>(
        orElse: () => const PaymentMethodsViewArguments(),
      );
      return _i28.MaterialPageRoute<dynamic>(
        builder: (context) => _i11.PaymentMethodsView(key: args.key),
        settings: data,
      );
    },
    _i12.CustomersView: (data) {
      final args = data.getArgs<CustomersViewArguments>(
        orElse: () => const CustomersViewArguments(),
      );
      return _i28.MaterialPageRoute<dynamic>(
        builder: (context) => _i12.CustomersView(key: args.key),
        settings: data,
      );
    },
    _i13.VendorsView: (data) {
      final args = data.getArgs<VendorsViewArguments>(
        orElse: () => const VendorsViewArguments(),
      );
      return _i28.MaterialPageRoute<dynamic>(
        builder: (context) => _i13.VendorsView(key: args.key),
        settings: data,
      );
    },
    _i14.ProductsView: (data) {
      final args = data.getArgs<ProductsViewArguments>(
        orElse: () => const ProductsViewArguments(),
      );
      return _i28.MaterialPageRoute<dynamic>(
        builder: (context) => _i14.ProductsView(key: args.key),
        settings: data,
      );
    },
    _i15.InventoryView: (data) {
      final args = data.getArgs<InventoryViewArguments>(
        orElse: () => const InventoryViewArguments(),
      );
      return _i28.MaterialPageRoute<dynamic>(
        builder: (context) => _i15.InventoryView(key: args.key),
        settings: data,
      );
    },
    _i16.PurchaseView: (data) {
      final args = data.getArgs<PurchaseViewArguments>(
        orElse: () => const PurchaseViewArguments(),
      );
      return _i28.MaterialPageRoute<dynamic>(
        builder: (context) => _i16.PurchaseView(key: args.key),
        settings: data,
      );
    },
    _i17.ExpenseView: (data) {
      final args = data.getArgs<ExpenseViewArguments>(
        orElse: () => const ExpenseViewArguments(),
      );
      return _i28.MaterialPageRoute<dynamic>(
        builder: (context) => _i17.ExpenseView(key: args.key),
        settings: data,
      );
    },
    _i18.UserManagementView: (data) {
      final args = data.getArgs<UserManagementViewArguments>(
        orElse: () => const UserManagementViewArguments(),
      );
      return _i28.MaterialPageRoute<dynamic>(
        builder: (context) => _i18.UserManagementView(key: args.key),
        settings: data,
      );
    },
    _i19.DeliveryChallanView: (data) {
      final args = data.getArgs<DeliveryChallanViewArguments>(
        orElse: () => const DeliveryChallanViewArguments(),
      );
      return _i28.MaterialPageRoute<dynamic>(
        builder: (context) => _i19.DeliveryChallanView(key: args.key),
        settings: data,
      );
    },
    _i20.QuotationView: (data) {
      final args = data.getArgs<QuotationViewArguments>(
        orElse: () => const QuotationViewArguments(),
      );
      return _i28.MaterialPageRoute<dynamic>(
        builder: (context) => _i20.QuotationView(key: args.key),
        settings: data,
      );
    },
    _i21.BillingPosView: (data) {
      final args = data.getArgs<BillingPosViewArguments>(
        orElse: () => const BillingPosViewArguments(),
      );
      return _i28.MaterialPageRoute<dynamic>(
        builder: (context) => _i21.BillingPosView(
            key: args.key, initialPosMode: args.initialPosMode),
        settings: data,
      );
    },
    _i22.PaymentManagementView: (data) {
      final args = data.getArgs<PaymentManagementViewArguments>(
        orElse: () => const PaymentManagementViewArguments(),
      );
      return _i28.MaterialPageRoute<dynamic>(
        builder: (context) => _i22.PaymentManagementView(key: args.key),
        settings: data,
      );
    },
    _i23.CashBankView: (data) {
      final args = data.getArgs<CashBankViewArguments>(
        orElse: () => const CashBankViewArguments(),
      );
      return _i28.MaterialPageRoute<dynamic>(
        builder: (context) =>
            _i23.CashBankView(key: args.key, viewModel: args.viewModel),
        settings: data,
      );
    },
    _i24.ReturnsManagementView: (data) {
      final args = data.getArgs<ReturnsManagementViewArguments>(
        orElse: () => const ReturnsManagementViewArguments(),
      );
      return _i28.MaterialPageRoute<dynamic>(
        builder: (context) => _i24.ReturnsManagementView(
            key: args.key, viewModel: args.viewModel),
        settings: data,
      );
    },
    _i25.ReportsView: (data) {
      final args = data.getArgs<ReportsViewArguments>(
        orElse: () => const ReportsViewArguments(),
      );
      return _i28.MaterialPageRoute<dynamic>(
        builder: (context) =>
            _i25.ReportsView(key: args.key, viewModel: args.viewModel),
        settings: data,
      );
    },
    _i26.DashboardView: (data) {
      final args = data.getArgs<DashboardViewArguments>(
        orElse: () => const DashboardViewArguments(),
      );
      return _i28.MaterialPageRoute<dynamic>(
        builder: (context) =>
            _i26.DashboardView(key: args.key, viewModel: args.viewModel),
        settings: data,
      );
    },
    _i27.SettingsView: (data) {
      final args = data.getArgs<SettingsViewArguments>(
        orElse: () => const SettingsViewArguments(),
      );
      return _i28.MaterialPageRoute<dynamic>(
        builder: (context) =>
            _i27.SettingsView(key: args.key, viewModel: args.viewModel),
        settings: data,
      );
    },
  };

  @override
  List<_i1.RouteDef> get routes => _routes;

  @override
  Map<Type, _i1.StackedRouteFactory> get pagesMap => _pagesMap;
}

class HomeViewArguments {
  const HomeViewArguments({this.key});

  final _i29.Key? key;

  @override
  String toString() {
    return '{"key": "$key"}';
  }

  @override
  bool operator ==(covariant HomeViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key;
  }

  @override
  int get hashCode {
    return key.hashCode;
  }
}

class StartupViewArguments {
  const StartupViewArguments({this.key});

  final _i29.Key? key;

  @override
  String toString() {
    return '{"key": "$key"}';
  }

  @override
  bool operator ==(covariant StartupViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key;
  }

  @override
  int get hashCode {
    return key.hashCode;
  }
}

class LoginViewArguments {
  const LoginViewArguments({this.key});

  final _i29.Key? key;

  @override
  String toString() {
    return '{"key": "$key"}';
  }

  @override
  bool operator ==(covariant LoginViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key;
  }

  @override
  int get hashCode {
    return key.hashCode;
  }
}

class CompanySelectorViewArguments {
  const CompanySelectorViewArguments({this.key});

  final _i29.Key? key;

  @override
  String toString() {
    return '{"key": "$key"}';
  }

  @override
  bool operator ==(covariant CompanySelectorViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key;
  }

  @override
  int get hashCode {
    return key.hashCode;
  }
}

class ModulePlaceholderViewArguments {
  const ModulePlaceholderViewArguments({
    this.key,
    required this.title,
    required this.moduleKey,
  });

  final _i29.Key? key;

  final String title;

  final String moduleKey;

  @override
  String toString() {
    return '{"key": "$key", "title": "$title", "moduleKey": "$moduleKey"}';
  }

  @override
  bool operator ==(covariant ModulePlaceholderViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key &&
        other.title == title &&
        other.moduleKey == moduleKey;
  }

  @override
  int get hashCode {
    return key.hashCode ^ title.hashCode ^ moduleKey.hashCode;
  }
}

class CategoriesViewArguments {
  const CategoriesViewArguments({this.key});

  final _i29.Key? key;

  @override
  String toString() {
    return '{"key": "$key"}';
  }

  @override
  bool operator ==(covariant CategoriesViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key;
  }

  @override
  int get hashCode {
    return key.hashCode;
  }
}

class UnitsViewArguments {
  const UnitsViewArguments({this.key});

  final _i29.Key? key;

  @override
  String toString() {
    return '{"key": "$key"}';
  }

  @override
  bool operator ==(covariant UnitsViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key;
  }

  @override
  int get hashCode {
    return key.hashCode;
  }
}

class BrandsViewArguments {
  const BrandsViewArguments({this.key});

  final _i29.Key? key;

  @override
  String toString() {
    return '{"key": "$key"}';
  }

  @override
  bool operator ==(covariant BrandsViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key;
  }

  @override
  int get hashCode {
    return key.hashCode;
  }
}

class TaxRatesViewArguments {
  const TaxRatesViewArguments({this.key});

  final _i29.Key? key;

  @override
  String toString() {
    return '{"key": "$key"}';
  }

  @override
  bool operator ==(covariant TaxRatesViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key;
  }

  @override
  int get hashCode {
    return key.hashCode;
  }
}

class PaymentMethodsViewArguments {
  const PaymentMethodsViewArguments({this.key});

  final _i29.Key? key;

  @override
  String toString() {
    return '{"key": "$key"}';
  }

  @override
  bool operator ==(covariant PaymentMethodsViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key;
  }

  @override
  int get hashCode {
    return key.hashCode;
  }
}

class CustomersViewArguments {
  const CustomersViewArguments({this.key});

  final _i29.Key? key;

  @override
  String toString() {
    return '{"key": "$key"}';
  }

  @override
  bool operator ==(covariant CustomersViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key;
  }

  @override
  int get hashCode {
    return key.hashCode;
  }
}

class VendorsViewArguments {
  const VendorsViewArguments({this.key});

  final _i29.Key? key;

  @override
  String toString() {
    return '{"key": "$key"}';
  }

  @override
  bool operator ==(covariant VendorsViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key;
  }

  @override
  int get hashCode {
    return key.hashCode;
  }
}

class ProductsViewArguments {
  const ProductsViewArguments({this.key});

  final _i29.Key? key;

  @override
  String toString() {
    return '{"key": "$key"}';
  }

  @override
  bool operator ==(covariant ProductsViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key;
  }

  @override
  int get hashCode {
    return key.hashCode;
  }
}

class InventoryViewArguments {
  const InventoryViewArguments({this.key});

  final _i29.Key? key;

  @override
  String toString() {
    return '{"key": "$key"}';
  }

  @override
  bool operator ==(covariant InventoryViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key;
  }

  @override
  int get hashCode {
    return key.hashCode;
  }
}

class PurchaseViewArguments {
  const PurchaseViewArguments({this.key});

  final _i29.Key? key;

  @override
  String toString() {
    return '{"key": "$key"}';
  }

  @override
  bool operator ==(covariant PurchaseViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key;
  }

  @override
  int get hashCode {
    return key.hashCode;
  }
}

class ExpenseViewArguments {
  const ExpenseViewArguments({this.key});

  final _i29.Key? key;

  @override
  String toString() {
    return '{"key": "$key"}';
  }

  @override
  bool operator ==(covariant ExpenseViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key;
  }

  @override
  int get hashCode {
    return key.hashCode;
  }
}

class UserManagementViewArguments {
  const UserManagementViewArguments({this.key});

  final _i29.Key? key;

  @override
  String toString() {
    return '{"key": "$key"}';
  }

  @override
  bool operator ==(covariant UserManagementViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key;
  }

  @override
  int get hashCode {
    return key.hashCode;
  }
}

class DeliveryChallanViewArguments {
  const DeliveryChallanViewArguments({this.key});

  final _i29.Key? key;

  @override
  String toString() {
    return '{"key": "$key"}';
  }

  @override
  bool operator ==(covariant DeliveryChallanViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key;
  }

  @override
  int get hashCode {
    return key.hashCode;
  }
}

class QuotationViewArguments {
  const QuotationViewArguments({this.key});

  final _i29.Key? key;

  @override
  String toString() {
    return '{"key": "$key"}';
  }

  @override
  bool operator ==(covariant QuotationViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key;
  }

  @override
  int get hashCode {
    return key.hashCode;
  }
}

class BillingPosViewArguments {
  const BillingPosViewArguments({
    this.key,
    this.initialPosMode = false,
  });

  final _i29.Key? key;

  final bool initialPosMode;

  @override
  String toString() {
    return '{"key": "$key", "initialPosMode": "$initialPosMode"}';
  }

  @override
  bool operator ==(covariant BillingPosViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key && other.initialPosMode == initialPosMode;
  }

  @override
  int get hashCode {
    return key.hashCode ^ initialPosMode.hashCode;
  }
}

class PaymentManagementViewArguments {
  const PaymentManagementViewArguments({this.key});

  final _i29.Key? key;

  @override
  String toString() {
    return '{"key": "$key"}';
  }

  @override
  bool operator ==(covariant PaymentManagementViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key;
  }

  @override
  int get hashCode {
    return key.hashCode;
  }
}

class CashBankViewArguments {
  const CashBankViewArguments({
    this.key,
    this.viewModel,
  });

  final _i29.Key? key;

  final _i30.CashBankViewModel? viewModel;

  @override
  String toString() {
    return '{"key": "$key", "viewModel": "$viewModel"}';
  }

  @override
  bool operator ==(covariant CashBankViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key && other.viewModel == viewModel;
  }

  @override
  int get hashCode {
    return key.hashCode ^ viewModel.hashCode;
  }
}

class ReturnsManagementViewArguments {
  const ReturnsManagementViewArguments({
    this.key,
    this.viewModel,
  });

  final _i29.Key? key;

  final _i31.ReturnsManagementViewModel? viewModel;

  @override
  String toString() {
    return '{"key": "$key", "viewModel": "$viewModel"}';
  }

  @override
  bool operator ==(covariant ReturnsManagementViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key && other.viewModel == viewModel;
  }

  @override
  int get hashCode {
    return key.hashCode ^ viewModel.hashCode;
  }
}

class ReportsViewArguments {
  const ReportsViewArguments({
    this.key,
    this.viewModel,
  });

  final _i29.Key? key;

  final _i32.ReportsViewModel? viewModel;

  @override
  String toString() {
    return '{"key": "$key", "viewModel": "$viewModel"}';
  }

  @override
  bool operator ==(covariant ReportsViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key && other.viewModel == viewModel;
  }

  @override
  int get hashCode {
    return key.hashCode ^ viewModel.hashCode;
  }
}

class DashboardViewArguments {
  const DashboardViewArguments({
    this.key,
    this.viewModel,
  });

  final _i29.Key? key;

  final _i33.DashboardViewModel? viewModel;

  @override
  String toString() {
    return '{"key": "$key", "viewModel": "$viewModel"}';
  }

  @override
  bool operator ==(covariant DashboardViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key && other.viewModel == viewModel;
  }

  @override
  int get hashCode {
    return key.hashCode ^ viewModel.hashCode;
  }
}

class SettingsViewArguments {
  const SettingsViewArguments({
    this.key,
    this.viewModel,
  });

  final _i29.Key? key;

  final _i34.SettingsViewModel? viewModel;

  @override
  String toString() {
    return '{"key": "$key", "viewModel": "$viewModel"}';
  }

  @override
  bool operator ==(covariant SettingsViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key && other.viewModel == viewModel;
  }

  @override
  int get hashCode {
    return key.hashCode ^ viewModel.hashCode;
  }
}

extension NavigatorStateExtension on _i35.NavigationService {
  Future<dynamic> navigateToHomeView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return navigateTo<dynamic>(Routes.homeView,
        arguments: HomeViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> navigateToStartupView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return navigateTo<dynamic>(Routes.startupView,
        arguments: StartupViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> navigateToLoginView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return navigateTo<dynamic>(Routes.loginView,
        arguments: LoginViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> navigateToCompanySelectorView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return navigateTo<dynamic>(Routes.companySelectorView,
        arguments: CompanySelectorViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> navigateToModulePlaceholderView({
    _i29.Key? key,
    required String title,
    required String moduleKey,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return navigateTo<dynamic>(Routes.modulePlaceholderView,
        arguments: ModulePlaceholderViewArguments(
            key: key, title: title, moduleKey: moduleKey),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> navigateToCategoriesView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return navigateTo<dynamic>(Routes.categoriesView,
        arguments: CategoriesViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> navigateToUnitsView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return navigateTo<dynamic>(Routes.unitsView,
        arguments: UnitsViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> navigateToBrandsView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return navigateTo<dynamic>(Routes.brandsView,
        arguments: BrandsViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> navigateToTaxRatesView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return navigateTo<dynamic>(Routes.taxRatesView,
        arguments: TaxRatesViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> navigateToPaymentMethodsView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return navigateTo<dynamic>(Routes.paymentMethodsView,
        arguments: PaymentMethodsViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> navigateToCustomersView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return navigateTo<dynamic>(Routes.customersView,
        arguments: CustomersViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> navigateToVendorsView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return navigateTo<dynamic>(Routes.vendorsView,
        arguments: VendorsViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> navigateToProductsView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return navigateTo<dynamic>(Routes.productsView,
        arguments: ProductsViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> navigateToInventoryView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return navigateTo<dynamic>(Routes.inventoryView,
        arguments: InventoryViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> navigateToPurchaseView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return navigateTo<dynamic>(Routes.purchaseView,
        arguments: PurchaseViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> navigateToExpenseView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return navigateTo<dynamic>(Routes.expenseView,
        arguments: ExpenseViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> navigateToUserManagementView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return navigateTo<dynamic>(Routes.userManagementView,
        arguments: UserManagementViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> navigateToDeliveryChallanView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return navigateTo<dynamic>(Routes.deliveryChallanView,
        arguments: DeliveryChallanViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> navigateToQuotationView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return navigateTo<dynamic>(Routes.quotationView,
        arguments: QuotationViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> navigateToBillingPosView({
    _i29.Key? key,
    bool initialPosMode = false,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return navigateTo<dynamic>(Routes.billingPosView,
        arguments:
            BillingPosViewArguments(key: key, initialPosMode: initialPosMode),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> navigateToPaymentManagementView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return navigateTo<dynamic>(Routes.paymentManagementView,
        arguments: PaymentManagementViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> navigateToCashBankView({
    _i29.Key? key,
    _i30.CashBankViewModel? viewModel,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return navigateTo<dynamic>(Routes.cashBankView,
        arguments: CashBankViewArguments(key: key, viewModel: viewModel),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> navigateToReturnsManagementView({
    _i29.Key? key,
    _i31.ReturnsManagementViewModel? viewModel,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return navigateTo<dynamic>(Routes.returnsManagementView,
        arguments:
            ReturnsManagementViewArguments(key: key, viewModel: viewModel),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> navigateToReportsView({
    _i29.Key? key,
    _i32.ReportsViewModel? viewModel,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return navigateTo<dynamic>(Routes.reportsView,
        arguments: ReportsViewArguments(key: key, viewModel: viewModel),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> navigateToDashboardView({
    _i29.Key? key,
    _i33.DashboardViewModel? viewModel,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return navigateTo<dynamic>(Routes.dashboardView,
        arguments: DashboardViewArguments(key: key, viewModel: viewModel),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> navigateToSettingsView({
    _i29.Key? key,
    _i34.SettingsViewModel? viewModel,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return navigateTo<dynamic>(Routes.settingsView,
        arguments: SettingsViewArguments(key: key, viewModel: viewModel),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> replaceWithHomeView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return replaceWith<dynamic>(Routes.homeView,
        arguments: HomeViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> replaceWithStartupView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return replaceWith<dynamic>(Routes.startupView,
        arguments: StartupViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> replaceWithLoginView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return replaceWith<dynamic>(Routes.loginView,
        arguments: LoginViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> replaceWithCompanySelectorView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return replaceWith<dynamic>(Routes.companySelectorView,
        arguments: CompanySelectorViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> replaceWithModulePlaceholderView({
    _i29.Key? key,
    required String title,
    required String moduleKey,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return replaceWith<dynamic>(Routes.modulePlaceholderView,
        arguments: ModulePlaceholderViewArguments(
            key: key, title: title, moduleKey: moduleKey),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> replaceWithCategoriesView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return replaceWith<dynamic>(Routes.categoriesView,
        arguments: CategoriesViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> replaceWithUnitsView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return replaceWith<dynamic>(Routes.unitsView,
        arguments: UnitsViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> replaceWithBrandsView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return replaceWith<dynamic>(Routes.brandsView,
        arguments: BrandsViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> replaceWithTaxRatesView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return replaceWith<dynamic>(Routes.taxRatesView,
        arguments: TaxRatesViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> replaceWithPaymentMethodsView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return replaceWith<dynamic>(Routes.paymentMethodsView,
        arguments: PaymentMethodsViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> replaceWithCustomersView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return replaceWith<dynamic>(Routes.customersView,
        arguments: CustomersViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> replaceWithVendorsView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return replaceWith<dynamic>(Routes.vendorsView,
        arguments: VendorsViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> replaceWithProductsView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return replaceWith<dynamic>(Routes.productsView,
        arguments: ProductsViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> replaceWithInventoryView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return replaceWith<dynamic>(Routes.inventoryView,
        arguments: InventoryViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> replaceWithPurchaseView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return replaceWith<dynamic>(Routes.purchaseView,
        arguments: PurchaseViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> replaceWithExpenseView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return replaceWith<dynamic>(Routes.expenseView,
        arguments: ExpenseViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> replaceWithUserManagementView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return replaceWith<dynamic>(Routes.userManagementView,
        arguments: UserManagementViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> replaceWithDeliveryChallanView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return replaceWith<dynamic>(Routes.deliveryChallanView,
        arguments: DeliveryChallanViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> replaceWithQuotationView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return replaceWith<dynamic>(Routes.quotationView,
        arguments: QuotationViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> replaceWithBillingPosView({
    _i29.Key? key,
    bool initialPosMode = false,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return replaceWith<dynamic>(Routes.billingPosView,
        arguments:
            BillingPosViewArguments(key: key, initialPosMode: initialPosMode),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> replaceWithPaymentManagementView({
    _i29.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return replaceWith<dynamic>(Routes.paymentManagementView,
        arguments: PaymentManagementViewArguments(key: key),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> replaceWithCashBankView({
    _i29.Key? key,
    _i30.CashBankViewModel? viewModel,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return replaceWith<dynamic>(Routes.cashBankView,
        arguments: CashBankViewArguments(key: key, viewModel: viewModel),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> replaceWithReturnsManagementView({
    _i29.Key? key,
    _i31.ReturnsManagementViewModel? viewModel,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return replaceWith<dynamic>(Routes.returnsManagementView,
        arguments:
            ReturnsManagementViewArguments(key: key, viewModel: viewModel),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> replaceWithReportsView({
    _i29.Key? key,
    _i32.ReportsViewModel? viewModel,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return replaceWith<dynamic>(Routes.reportsView,
        arguments: ReportsViewArguments(key: key, viewModel: viewModel),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> replaceWithDashboardView({
    _i29.Key? key,
    _i33.DashboardViewModel? viewModel,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return replaceWith<dynamic>(Routes.dashboardView,
        arguments: DashboardViewArguments(key: key, viewModel: viewModel),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }

  Future<dynamic> replaceWithSettingsView({
    _i29.Key? key,
    _i34.SettingsViewModel? viewModel,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
        transition,
  }) async {
    return replaceWith<dynamic>(Routes.settingsView,
        arguments: SettingsViewArguments(key: key, viewModel: viewModel),
        id: routerId,
        preventDuplicates: preventDuplicates,
        parameters: parameters,
        transition: transition);
  }
}
