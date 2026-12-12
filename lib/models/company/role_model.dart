class RoleModel {
  final int id;
  final String name;
  final String slug;
  final bool isSystem;

  const RoleModel({
    required this.id,
    required this.name,
    required this.slug,
    required this.isSystem,
  });

  factory RoleModel.fromJson(Map<String, dynamic> json) {
    return RoleModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      slug: (json['slug'] as String?) ?? '',
      isSystem: json['is_system'] == true,
    );
  }
}
