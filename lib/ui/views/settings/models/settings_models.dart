String _s(dynamic v, [String fallback = '']) =>
    v == null ? fallback : v.toString();

String? _sOrNull(dynamic v) {
  if (v == null) return null;
  final t = v.toString().trim();
  return t.isEmpty ? null : t;
}

int _i(dynamic v, [int fallback = 0]) {
  if (v is int) return v;
  return int.tryParse(v?.toString() ?? '') ?? fallback;
}

int? _iOrNull(dynamic v) {
  if (v == null) return null;
  if (v is int) return v;
  return int.tryParse(v.toString());
}

bool _b(dynamic v, [bool fallback = false]) {
  if (v is bool) return v;
  if (v is num) return v != 0;
  return fallback;
}

class CompanyProfileSettingsModel {
  final int id;
  final String name;
  final String slug;
  final String? email;
  final String? phone;
  final String? address;
  final String? gstNumber;
  final String? logo;
  final bool isActive;
  final String? legalName;
  final String? panNumber;
  final String? website;
  final String? tagline;
  final String? city;
  final String? state;
  final String? pincode;

  const CompanyProfileSettingsModel({
    this.id = 0,
    this.name = '',
    this.slug = '',
    this.email,
    this.phone,
    this.address,
    this.gstNumber,
    this.logo,
    this.isActive = true,
    this.legalName,
    this.panNumber,
    this.website,
    this.tagline,
    this.city,
    this.state,
    this.pincode,
  });

  factory CompanyProfileSettingsModel.fromJson(Map<String, dynamic> json) {
    return CompanyProfileSettingsModel(
      id: _i(json['id']),
      name: _s(json['name']),
      slug: _s(json['slug']),
      email: _sOrNull(json['email']),
      phone: _sOrNull(json['phone']),
      address: _sOrNull(json['address']),
      gstNumber: _sOrNull(json['gst_number']),
      logo: _sOrNull(json['logo']),
      isActive: _b(json['is_active'], true),
      legalName: _sOrNull(json['legal_name']),
      panNumber: _sOrNull(json['pan_number']),
      website: _sOrNull(json['website']),
      tagline: _sOrNull(json['tagline']),
      city: _sOrNull(json['city']),
      state: _sOrNull(json['state']),
      pincode: _sOrNull(json['pincode']),
    );
  }
}

class CompanyPreferencesModel {
  final String dateFormat;
  final String timezone;
  final String currencyCode;
  final String currencySymbol;
  final int decimalPlaces;
  final int quantityDecimalPlaces;
  final int financialYearStartMonth;

  const CompanyPreferencesModel({
    this.dateFormat = 'DD-MM-YYYY',
    this.timezone = 'Asia/Kolkata',
    this.currencyCode = 'INR',
    this.currencySymbol = '₹',
    this.decimalPlaces = 2,
    this.quantityDecimalPlaces = 3,
    this.financialYearStartMonth = 4,
  });

  factory CompanyPreferencesModel.fromJson(Map<String, dynamic> json) {
    return CompanyPreferencesModel(
      dateFormat: _s(json['date_format'], 'DD-MM-YYYY'),
      timezone: _s(json['timezone'], 'Asia/Kolkata'),
      currencyCode: _s(json['currency_code'], 'INR'),
      currencySymbol: _s(json['currency_symbol'], '₹'),
      decimalPlaces: _i(json['decimal_places'], 2),
      quantityDecimalPlaces: _i(json['quantity_decimal_places'], 3),
      financialYearStartMonth: _i(json['financial_year_start_month'], 4),
    );
  }

  Map<String, dynamic> toJson() => {
        'date_format': dateFormat,
        'timezone': timezone,
        'currency_code': currencyCode,
        'currency_symbol': currencySymbol,
        'decimal_places': decimalPlaces,
        'quantity_decimal_places': quantityDecimalPlaces,
        'financial_year_start_month': financialYearStartMonth,
      };

  CompanyPreferencesModel copyWith({
    String? dateFormat,
    String? timezone,
    String? currencyCode,
    String? currencySymbol,
    int? decimalPlaces,
    int? quantityDecimalPlaces,
    int? financialYearStartMonth,
  }) {
    return CompanyPreferencesModel(
      dateFormat: dateFormat ?? this.dateFormat,
      timezone: timezone ?? this.timezone,
      currencyCode: currencyCode ?? this.currencyCode,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      decimalPlaces: decimalPlaces ?? this.decimalPlaces,
      quantityDecimalPlaces:
          quantityDecimalPlaces ?? this.quantityDecimalPlaces,
      financialYearStartMonth:
          financialYearStartMonth ?? this.financialYearStartMonth,
    );
  }
}

class CompanyAppearanceModel {
  final String themeMode;
  final String primaryColor;
  final String secondaryColor;
  final String sidebarStyle;
  final String fontScale;
  final int borderRadius;

  const CompanyAppearanceModel({
    this.themeMode = 'system',
    this.primaryColor = '#1E40AF',
    this.secondaryColor = '#0F766E',
    this.sidebarStyle = 'light',
    this.fontScale = 'normal',
    this.borderRadius = 12,
  });

  factory CompanyAppearanceModel.fromJson(Map<String, dynamic> json) {
    return CompanyAppearanceModel(
      themeMode: _s(json['theme_mode'], 'system'),
      primaryColor: _s(json['primary_color'], '#1E40AF'),
      secondaryColor: _s(json['secondary_color'], '#0F766E'),
      sidebarStyle: _s(json['sidebar_style'], 'light'),
      fontScale: _s(json['font_scale'], 'normal'),
      borderRadius: _i(json['border_radius'], 12),
    );
  }

  Map<String, dynamic> toJson() => {
        'theme_mode': themeMode,
        'primary_color': primaryColor,
        'secondary_color': secondaryColor,
        'sidebar_style': sidebarStyle,
        'font_scale': fontScale,
        'border_radius': borderRadius,
      };

  CompanyAppearanceModel copyWith({
    String? themeMode,
    String? primaryColor,
    String? secondaryColor,
    String? sidebarStyle,
    String? fontScale,
    int? borderRadius,
  }) {
    return CompanyAppearanceModel(
      themeMode: themeMode ?? this.themeMode,
      primaryColor: primaryColor ?? this.primaryColor,
      secondaryColor: secondaryColor ?? this.secondaryColor,
      sidebarStyle: sidebarStyle ?? this.sidebarStyle,
      fontScale: fontScale ?? this.fontScale,
      borderRadius: borderRadius ?? this.borderRadius,
    );
  }
}

class CompanyDocumentSettingsModel {
  final String invoicePrefix;
  final int invoiceNumberPadding;
  final String? defaultInvoiceTerms;
  final String? defaultInvoiceNotes;
  final int? defaultTaxRateId;
  final int? defaultPaymentMethodId;
  final bool showGstOnPrint;
  final String? printHeaderNote;
  final String? printFooterNote;

  const CompanyDocumentSettingsModel({
    this.invoicePrefix = 'INV-',
    this.invoiceNumberPadding = 4,
    this.defaultInvoiceTerms,
    this.defaultInvoiceNotes,
    this.defaultTaxRateId,
    this.defaultPaymentMethodId,
    this.showGstOnPrint = true,
    this.printHeaderNote,
    this.printFooterNote,
  });

  factory CompanyDocumentSettingsModel.fromJson(Map<String, dynamic> json) {
    return CompanyDocumentSettingsModel(
      invoicePrefix: _s(json['invoice_prefix'], 'INV-'),
      invoiceNumberPadding: _i(json['invoice_number_padding'], 4),
      defaultInvoiceTerms: _sOrNull(json['default_invoice_terms']),
      defaultInvoiceNotes: _sOrNull(json['default_invoice_notes']),
      defaultTaxRateId: _iOrNull(json['default_tax_rate_id']),
      defaultPaymentMethodId: _iOrNull(json['default_payment_method_id']),
      showGstOnPrint: _b(json['show_gst_on_print'], true),
      printHeaderNote: _sOrNull(json['print_header_note']),
      printFooterNote: _sOrNull(json['print_footer_note']),
    );
  }

  Map<String, dynamic> toJson() => {
        'invoice_prefix': invoicePrefix,
        'invoice_number_padding': invoiceNumberPadding,
        'default_invoice_terms': defaultInvoiceTerms,
        'default_invoice_notes': defaultInvoiceNotes,
        'default_tax_rate_id': defaultTaxRateId,
        'default_payment_method_id': defaultPaymentMethodId,
        'show_gst_on_print': showGstOnPrint,
        'print_header_note': printHeaderNote,
        'print_footer_note': printFooterNote,
      };

  CompanyDocumentSettingsModel copyWith({
    String? invoicePrefix,
    int? invoiceNumberPadding,
    String? defaultInvoiceTerms,
    String? defaultInvoiceNotes,
    int? defaultTaxRateId,
    int? defaultPaymentMethodId,
    bool? showGstOnPrint,
    String? printHeaderNote,
    String? printFooterNote,
    bool clearTaxRate = false,
    bool clearPaymentMethod = false,
  }) {
    return CompanyDocumentSettingsModel(
      invoicePrefix: invoicePrefix ?? this.invoicePrefix,
      invoiceNumberPadding: invoiceNumberPadding ?? this.invoiceNumberPadding,
      defaultInvoiceTerms: defaultInvoiceTerms ?? this.defaultInvoiceTerms,
      defaultInvoiceNotes: defaultInvoiceNotes ?? this.defaultInvoiceNotes,
      defaultTaxRateId:
          clearTaxRate ? null : (defaultTaxRateId ?? this.defaultTaxRateId),
      defaultPaymentMethodId: clearPaymentMethod
          ? null
          : (defaultPaymentMethodId ?? this.defaultPaymentMethodId),
      showGstOnPrint: showGstOnPrint ?? this.showGstOnPrint,
      printHeaderNote: printHeaderNote ?? this.printHeaderNote,
      printFooterNote: printFooterNote ?? this.printFooterNote,
    );
  }
}

class CompanyModuleSettingItem {
  final int moduleId;
  final String slug;
  final String name;
  final bool isPlatformActive;
  final bool isEnabled;
  final bool canDisable;

  const CompanyModuleSettingItem({
    required this.moduleId,
    required this.slug,
    required this.name,
    required this.isPlatformActive,
    required this.isEnabled,
    required this.canDisable,
  });

  factory CompanyModuleSettingItem.fromJson(Map<String, dynamic> json) {
    return CompanyModuleSettingItem(
      moduleId: _i(json['module_id']),
      slug: _s(json['slug']),
      name: _s(json['name']),
      isPlatformActive: _b(json['is_platform_active'], true),
      isEnabled: _b(json['is_enabled']),
      canDisable: _b(json['can_disable'], true),
    );
  }

  CompanyModuleSettingItem copyWith({bool? isEnabled}) {
    return CompanyModuleSettingItem(
      moduleId: moduleId,
      slug: slug,
      name: name,
      isPlatformActive: isPlatformActive,
      isEnabled: isEnabled ?? this.isEnabled,
      canDisable: canDisable,
    );
  }
}

class CompanyAllSettingsModel {
  final CompanyProfileSettingsModel profile;
  final CompanyPreferencesModel preferences;
  final CompanyAppearanceModel appearance;
  final CompanyDocumentSettingsModel documents;

  const CompanyAllSettingsModel({
    this.profile = const CompanyProfileSettingsModel(),
    this.preferences = const CompanyPreferencesModel(),
    this.appearance = const CompanyAppearanceModel(),
    this.documents = const CompanyDocumentSettingsModel(),
  });

  factory CompanyAllSettingsModel.fromJson(Map<String, dynamic> json) {
    return CompanyAllSettingsModel(
      profile: CompanyProfileSettingsModel.fromJson(
          json['profile'] as Map<String, dynamic>? ?? const {}),
      preferences: CompanyPreferencesModel.fromJson(
          json['preferences'] as Map<String, dynamic>? ?? const {}),
      appearance: CompanyAppearanceModel.fromJson(
          json['appearance'] as Map<String, dynamic>? ?? const {}),
      documents: CompanyDocumentSettingsModel.fromJson(
          json['documents'] as Map<String, dynamic>? ?? const {}),
    );
  }
}
