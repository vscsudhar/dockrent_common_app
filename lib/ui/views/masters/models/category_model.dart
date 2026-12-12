class CategoryModel {
  final int id;
  final int? companyId;
  final int? parentId;
  final String name;
  final String slug;
  final String? description;
  final int sortOrder;
  final bool isActive;
  final CategoryModel? parent;
  final List<CategoryModel> children;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const CategoryModel({
    required this.id,
    this.companyId,
    this.parentId,
    required this.name,
    required this.slug,
    this.description,
    this.sortOrder = 0,
    this.isActive = true,
    this.parent,
    this.children = const [],
    this.createdAt,
    this.updatedAt,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    final rawParent = json['parent'];
    final rawChildren = json['children'];
    final rawCreatedAt = json['created_at'] as String?;
    final rawUpdatedAt = json['updated_at'] as String?;

    return CategoryModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['company_id'] as num?)?.toInt(),
      parentId: (json['parent_id'] as num?)?.toInt(),
      name: (json['name'] as String?) ?? '',
      slug: (json['slug'] as String?) ?? '',
      description: json['description'] as String?,
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
      isActive: json['is_active'] is bool ? json['is_active'] as bool : true,
      parent: rawParent is Map<String, dynamic>
          ? CategoryModel.fromJson(rawParent)
          : null,
      children: rawChildren is List
          ? rawChildren
              .whereType<Map<String, dynamic>>()
              .map(CategoryModel.fromJson)
              .toList()
          : const [],
      createdAt: rawCreatedAt != null ? DateTime.tryParse(rawCreatedAt) : null,
      updatedAt: rawUpdatedAt != null ? DateTime.tryParse(rawUpdatedAt) : null,
    );
  }
}
