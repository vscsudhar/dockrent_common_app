import 'package:flutter/material.dart';

class AppNavItem {
  final String key;
  final String label;
  final IconData icon;
  final List<AppNavItem> children;
  final bool isFooter;

  const AppNavItem({
    required this.key,
    required this.label,
    required this.icon,
    this.children = const [],
    this.isFooter = false,
  });

  bool get hasChildren => children.isNotEmpty;
}

class AppNavigation {
  static const List<AppNavItem> mastersSubItems = [
    AppNavItem(
      key: 'masters.categories',
      label: 'Categories',
      icon: Icons.category_outlined,
    ),
    AppNavItem(
      key: 'masters.units',
      label: 'Units',
      icon: Icons.straighten_outlined,
    ),
    AppNavItem(
      key: 'masters.brands',
      label: 'Brands',
      icon: Icons.branding_watermark_outlined,
    ),
    AppNavItem(
      key: 'masters.tax_rates',
      label: 'Tax Rates',
      icon: Icons.percent_outlined,
    ),
    AppNavItem(
      key: 'masters.payment_methods',
      label: 'Payment Methods',
      icon: Icons.payment_outlined,
    ),
  ];

  static const List<AppNavItem> allModules = [
    AppNavItem(
      key: 'dashboard',
      label: 'Dashboard',
      icon: Icons.dashboard_outlined,
    ),
    AppNavItem(
      key: 'masters',
      label: 'Masters',
      icon: Icons.tune_outlined,
      children: mastersSubItems,
    ),
    AppNavItem(
      key: 'customer',
      label: 'Customer',
      icon: Icons.people_outline,
    ),
    AppNavItem(
      key: 'vendor',
      label: 'Vendor',
      icon: Icons.local_shipping_outlined,
    ),
    AppNavItem(
      key: 'products',
      label: 'Products',
      icon: Icons.inventory_2_outlined,
    ),
    AppNavItem(
      key: 'inventory_management',
      label: 'Inventory Management',
      icon: Icons.warehouse_outlined,
    ),
    AppNavItem(
      key: 'purchase',
      label: 'Purchase',
      icon: Icons.shopping_cart_outlined,
    ),
    AppNavItem(
      key: 'expense',
      label: 'Expense',
      icon: Icons.receipt_long_outlined,
    ),
    AppNavItem(
      key: 'user_management',
      label: 'User Management',
      icon: Icons.manage_accounts_outlined,
    ),
    AppNavItem(
      key: 'dc_challan',
      label: 'DC / Challan',
      icon: Icons.assignment_outlined,
    ),
    AppNavItem(
      key: 'quotation',
      label: 'Quotation',
      icon: Icons.request_quote_outlined,
    ),
    AppNavItem(
      key: 'billing_pos',
      label: 'Billing / POS',
      icon: Icons.point_of_sale_outlined,
    ),
    AppNavItem(
      key: 'payment_management',
      label: 'Payment Management',
      icon: Icons.account_balance_wallet_outlined,
    ),
    AppNavItem(
      key: 'cash_bank',
      label: 'Cash & Bank',
      icon: Icons.account_balance_outlined,
    ),
    AppNavItem(
      key: 'returns_management',
      label: 'Returns Management',
      icon: Icons.assignment_return_outlined,
    ),
    AppNavItem(
      key: 'reports',
      label: 'Reports',
      icon: Icons.bar_chart_outlined,
    ),
    AppNavItem(
      key: 'settings',
      label: 'Settings',
      icon: Icons.settings_outlined,
      isFooter: true,
    ),
  ];

  static List<AppNavItem> get primaryItems =>
      allModules.where((item) => !item.isFooter).toList();

  static List<AppNavItem> get footerItems =>
      allModules.where((item) => item.isFooter).toList();
}
