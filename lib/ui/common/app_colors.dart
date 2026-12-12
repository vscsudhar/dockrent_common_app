import 'package:flutter/material.dart';

// Legacy constants preserved for backward compatibility across existing code.
const Color kcPrimaryColor = Color(0xFF4F46E5);
const Color kcPrimaryColorDark = Color(0xFF312E81);
const Color kcDarkGreyColor = Color(0xFF0F172A);
const Color kcMediumGrey = Color(0xFF475569);
const Color kcLightGrey = Color(0xFFCBD5E1);
const Color kcVeryLightGrey = Color(0xFFE2E8F0);
const Color kcBackgroundColor = kcDarkGreyColor;

/// Centralized semantic color tokens for DockRent's SaaS design system.
abstract final class AppColors {
  // Brand defaults (overridden dynamically by company appearance when set)
  static const Color brandPrimary = Color(0xFF4F46E5);
  static const Color brandSecondary = Color(0xFF0EA5E9);

  // Light surfaces
  static const Color lightCanvas = Color(0xFFF8FAFC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceSubtle = Color(0xFFF1F5F9);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF475569);
  static const Color lightTextMuted = Color(0xFF94A3B8);

  // Dark surfaces
  static const Color darkCanvas = Color(0xFF0B1120);
  static const Color darkSurface = Color(0xFF111827);
  static const Color darkSurfaceSubtle = Color(0xFF1E293B);
  static const Color darkBorder = Color(0xFF283548);
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFFCBD5E1);
  static const Color darkTextMuted = Color(0xFF64748B);

  // Semantic statuses
  static const Color success = Color(0xFF10B981);
  static const Color successSoft = Color(0xFFECFDF5);
  static const Color successDarkSoft = Color(0xFF064E3B);

  static const Color warning = Color(0xFFF59E0B);
  static const Color warningSoft = Color(0xFFFFFBEB);
  static const Color warningDarkSoft = Color(0xFF78350F);

  static const Color error = Color(0xFFEF4444);
  static const Color errorSoft = Color(0xFFFEF2F2);
  static const Color errorDarkSoft = Color(0xFF7F1D1D);

  static const Color info = Color(0xFF0EA5E9);
  static const Color infoSoft = Color(0xFFF0F9FF);
  static const Color infoDarkSoft = Color(0xFF0C4A6E);

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color canvas(BuildContext context) =>
      isDark(context) ? darkCanvas : lightCanvas;

  static Color surface(BuildContext context) =>
      isDark(context) ? darkSurface : lightSurface;

  static Color surfaceSubtle(BuildContext context) =>
      isDark(context) ? darkSurfaceSubtle : lightSurfaceSubtle;

  static Color border(BuildContext context) =>
      isDark(context) ? darkBorder : lightBorder;

  static Color textPrimary(BuildContext context) =>
      isDark(context) ? darkTextPrimary : lightTextPrimary;

  static Color textSecondary(BuildContext context) =>
      isDark(context) ? darkTextSecondary : lightTextSecondary;

  static Color textMuted(BuildContext context) =>
      isDark(context) ? darkTextMuted : lightTextMuted;
}

/// Module-specific accent colors for a rich, cohesive SaaS visual identity.
abstract final class AppModuleColors {
  static const Color dashboard = Color(0xFF4F46E5);
  static const Color dashboardSecondary = Color(0xFF7C3AED);
  static const Color customers = Color(0xFF2563EB);
  static const Color vendors = Color(0xFF0D9488);
  static const Color inventory = Color(0xFF0891B2);
  static const Color billing = Color(0xFF059669);
  static const Color expenses = Color(0xFFEA580C);
  static const Color challan = Color(0xFF1D4ED8);
  static const Color quotation = Color(0xFF9333EA);
  static const Color reports = Color(0xFF6366F1);

  static Color forKey(String key) {
    return switch (key) {
      'dashboard' => dashboard,
      'customer' => customers,
      'vendor' => vendors,
      'inventory_management' || 'products' => inventory,
      'billing_pos' || 'payment_management' => billing,
      'expense' => expenses,
      'dc_challan' => challan,
      'quotation' => quotation,
      'reports' => reports,
      _ => dashboard,
    };
  }
}
