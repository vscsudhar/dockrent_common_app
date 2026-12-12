class CustomerModel {
  static const List<String> allowedTypes = ['individual', 'business'];
  static const List<String> allowedBalanceTypes = [
    'receivable',
    'payable',
    'none',
  ];

  final int id;
  final int? companyId;
  final String customerType;
  final String customerCode;
  final String name;
  final String? phone;
  final String? alternatePhone;
  final String? email;
  final String? gstin;
  final String? billingAddress;
  final String? billingCity;
  final String? billingState;
  final String? billingPincode;
  final String? billingCountry;
  final String? shippingAddress;
  final String? shippingCity;
  final String? shippingState;
  final String? shippingPincode;
  final String? shippingCountry;
  final bool shippingSameAsBilling;
  final double openingBalance;
  final String openingBalanceType;
  final String? notes;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const CustomerModel({
    required this.id,
    this.companyId,
    this.customerType = 'individual',
    this.customerCode = '',
    required this.name,
    this.phone,
    this.alternatePhone,
    this.email,
    this.gstin,
    this.billingAddress,
    this.billingCity,
    this.billingState,
    this.billingPincode,
    this.billingCountry,
    this.shippingAddress,
    this.shippingCity,
    this.shippingState,
    this.shippingPincode,
    this.shippingCountry,
    this.shippingSameAsBilling = true,
    this.openingBalance = 0.0,
    this.openingBalanceType = 'none',
    this.notes,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  String get customerTypeLabel =>
      customerType == 'business' ? 'Business' : 'Individual';

  String get formattedOpeningBalance => openingBalance.toStringAsFixed(2);

  factory CustomerModel.fromJson(Map<String, dynamic> json) {
    final rawBalance = json['opening_balance'];
    final parsedBalance = rawBalance is num
        ? rawBalance.toDouble()
        : double.tryParse(rawBalance?.toString() ?? '') ?? 0.0;

    final rawCreatedAt = json['created_at'] as String?;
    final rawUpdatedAt = json['updated_at'] as String?;

    return CustomerModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['company_id'] as num?)?.toInt(),
      customerType: (json['customer_type'] as String?) ?? 'individual',
      customerCode: (json['customer_code'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      phone: json['phone'] as String?,
      alternatePhone: json['alternate_phone'] as String?,
      email: json['email'] as String?,
      gstin: json['gstin'] as String?,
      billingAddress: json['billing_address'] as String?,
      billingCity: json['billing_city'] as String?,
      billingState: json['billing_state'] as String?,
      billingPincode: json['billing_pincode'] as String?,
      billingCountry: json['billing_country'] as String?,
      shippingAddress: json['shipping_address'] as String?,
      shippingCity: json['shipping_city'] as String?,
      shippingState: json['shipping_state'] as String?,
      shippingPincode: json['shipping_pincode'] as String?,
      shippingCountry: json['shipping_country'] as String?,
      shippingSameAsBilling: json['shipping_same_as_billing'] is bool
          ? json['shipping_same_as_billing'] as bool
          : true,
      openingBalance: parsedBalance,
      openingBalanceType: (json['opening_balance_type'] as String?) ?? 'none',
      notes: json['notes'] as String?,
      isActive: json['is_active'] is bool ? json['is_active'] as bool : true,
      createdAt: rawCreatedAt != null ? DateTime.tryParse(rawCreatedAt) : null,
      updatedAt: rawUpdatedAt != null ? DateTime.tryParse(rawUpdatedAt) : null,
    );
  }
}
