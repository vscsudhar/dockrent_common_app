class CompanyUserRoleModel {
  final int id;
  final int? companyId;
  final String name;
  final String slug;
  final bool isSystem;

  const CompanyUserRoleModel({
    required this.id,
    this.companyId,
    required this.name,
    required this.slug,
    this.isSystem = true,
  });

  String get scopeLabel => isSystem ? 'System Role' : 'Company Role';
  bool get isCompanyOwner => slug == 'company_owner';

  factory CompanyUserRoleModel.fromJson(Map<String, dynamic> json) {
    return CompanyUserRoleModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['company_id'] as num?)?.toInt(),
      name: (json['name'] as String?) ?? '',
      slug: (json['slug'] as String?) ?? '',
      isSystem: json['is_system'] is bool ? json['is_system'] as bool : true,
    );
  }
}
