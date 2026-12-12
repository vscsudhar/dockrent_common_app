class PaymentMethodModel {
  static const List<String> allowedTypes = [
    'cash',
    'upi',
    'card',
    'bank',
    'cheque',
    'credit',
    'other',
  ];

  final int id;
  final int? companyId;
  final String name;
  final String code;
  final String type;
  final int? financialAccountId;
  final bool requiresReference;
  final bool isDefault;
  final int sortOrder;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const PaymentMethodModel({
    required this.id,
    this.companyId,
    required this.name,
    required this.code,
    required this.type,
    this.financialAccountId,
    this.requiresReference = false,
    this.isDefault = false,
    this.sortOrder = 0,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  String get typeLabel => switch (type) {
        'upi' => 'UPI',
        'cash' => 'Cash',
        'card' => 'Card',
        'bank' => 'Bank',
        'cheque' => 'Cheque',
        'credit' => 'Credit',
        'other' => 'Other',
        _ => type.toUpperCase(),
      };

  factory PaymentMethodModel.fromJson(Map<String, dynamic> json) {
    final rawCreatedAt = json['created_at'] as String?;
    final rawUpdatedAt = json['updated_at'] as String?;

    return PaymentMethodModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['company_id'] as num?)?.toInt(),
      name: (json['name'] as String?) ?? '',
      code: (json['code'] as String?) ?? '',
      type: (json['type'] as String?) ?? 'cash',
      financialAccountId: (json['financial_account_id'] as num?)?.toInt(),
      requiresReference: json['requires_reference'] == true,
      isDefault: json['is_default'] == true,
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
      isActive: json['is_active'] is bool ? json['is_active'] as bool : true,
      createdAt: rawCreatedAt != null ? DateTime.tryParse(rawCreatedAt) : null,
      updatedAt: rawUpdatedAt != null ? DateTime.tryParse(rawUpdatedAt) : null,
    );
  }
}
