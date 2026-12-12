import 'package:dockrent_app/ui/views/user_management/models/company_user_role_model.dart';

class CompanyUserAccountSummary {
  final int id;
  final String name;
  final String email;
  final DateTime? createdAt;

  const CompanyUserAccountSummary({
    required this.id,
    required this.name,
    required this.email,
    this.createdAt,
  });

  factory CompanyUserAccountSummary.fromJson(Map<String, dynamic> json) {
    final rawCreatedAt = json['created_at'] as String?;
    return CompanyUserAccountSummary(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      createdAt: rawCreatedAt != null ? DateTime.tryParse(rawCreatedAt) : null,
    );
  }
}

class CompanyUserModel {
  final int id;
  final int companyId;
  final int userId;
  final int roleId;
  final bool isActive;
  final DateTime? joinedAt;
  final DateTime? createdAt;
  final CompanyUserAccountSummary? user;
  final CompanyUserRoleModel? role;

  const CompanyUserModel({
    required this.id,
    this.companyId = 0,
    this.userId = 0,
    required this.roleId,
    this.isActive = true,
    this.joinedAt,
    this.createdAt,
    this.user,
    this.role,
  });

  String get displayName => user?.name ?? 'User #$userId';
  String get displayEmail => user?.email ?? '';
  String get roleName => role?.name ?? 'Role #$roleId';
  bool get isOwner => role?.isCompanyOwner ?? false;

  String get formattedJoinedDate {
    final dt = joinedAt ?? createdAt;
    if (dt == null) return '—';
    final local = dt.toLocal();
    return '${local.year.toString().padLeft(4, '0')}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';
  }

  factory CompanyUserModel.fromJson(Map<String, dynamic> json) {
    final rawUser = json['user'];
    final rawRole = json['role'];
    final rawJoinedAt = json['joined_at'] as String?;
    final rawCreatedAt = json['created_at'] as String?;

    return CompanyUserModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['company_id'] as num?)?.toInt() ?? 0,
      userId: (json['user_id'] as num?)?.toInt() ?? 0,
      roleId: (json['role_id'] as num?)?.toInt() ?? 0,
      isActive: json['is_active'] is bool ? json['is_active'] as bool : true,
      joinedAt: rawJoinedAt != null ? DateTime.tryParse(rawJoinedAt) : null,
      createdAt: rawCreatedAt != null ? DateTime.tryParse(rawCreatedAt) : null,
      user: rawUser is Map<String, dynamic>
          ? CompanyUserAccountSummary.fromJson(rawUser)
          : null,
      role: rawRole is Map<String, dynamic>
          ? CompanyUserRoleModel.fromJson(rawRole)
          : null,
    );
  }
}
