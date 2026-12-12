class UnitModel {
  final int id;
  final int? companyId;
  final String name;
  final String shortName;
  final bool allowDecimal;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const UnitModel({
    required this.id,
    this.companyId,
    required this.name,
    required this.shortName,
    this.allowDecimal = false,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  factory UnitModel.fromJson(Map<String, dynamic> json) {
    final rawCreatedAt = json['created_at'] as String?;
    final rawUpdatedAt = json['updated_at'] as String?;

    return UnitModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['company_id'] as num?)?.toInt(),
      name: (json['name'] as String?) ?? '',
      shortName: (json['short_name'] as String?) ?? '',
      allowDecimal: json['allow_decimal'] == true,
      isActive: json['is_active'] is bool ? json['is_active'] as bool : true,
      createdAt: rawCreatedAt != null ? DateTime.tryParse(rawCreatedAt) : null,
      updatedAt: rawUpdatedAt != null ? DateTime.tryParse(rawUpdatedAt) : null,
    );
  }
}
