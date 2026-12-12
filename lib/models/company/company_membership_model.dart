import 'package:dockrent_app/models/company/company_model.dart';
import 'package:dockrent_app/models/company/role_model.dart';

class CompanyMembershipModel {
  final int membershipId;
  final CompanyModel company;
  final RoleModel role;
  final bool isActive;
  final DateTime? joinedAt;

  const CompanyMembershipModel({
    required this.membershipId,
    required this.company,
    required this.role,
    this.isActive = true,
    this.joinedAt,
  });

  factory CompanyMembershipModel.fromJson(Map<String, dynamic> json) {
    final roleJson = json['role'] as Map<String, dynamic>? ?? const {};
    final companyJson = json['company'];

    final CompanyModel company;
    if (companyJson is Map<String, dynamic>) {
      company = CompanyModel.fromJson(companyJson);
    } else {
      // Matches /auth/me flat company fields
      final rawExpiry = json['plan_expires_at'] as String?;
      company = CompanyModel(
        id: (json['company_id'] as num?)?.toInt() ?? 0,
        name: (json['company_name'] as String?) ?? '',
        slug: (json['company_slug'] as String?) ?? '',
        planId: (json['plan_id'] as num?)?.toInt(),
        planName: json['plan_name'] as String?,
        planExpiresAt: rawExpiry != null ? DateTime.tryParse(rawExpiry) : null,
        isPlanExpired:
            json['is_plan_expired'] == true || json['is_plan_expired'] == 1,
        daysRemaining: (json['days_remaining'] as num?)?.toInt(),
      );
    }

    final rawJoinedAt = json['joined_at'] as String?;

    return CompanyMembershipModel(
      membershipId:
          (json['membership_id'] as num? ?? json['id'] as num?)?.toInt() ?? 0,
      company: company,
      role: RoleModel.fromJson(roleJson),
      isActive: json['is_active'] is bool ? json['is_active'] as bool : true,
      joinedAt: rawJoinedAt != null ? DateTime.tryParse(rawJoinedAt) : null,
    );
  }
}
