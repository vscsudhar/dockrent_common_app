class CompanyModel {
  final int id;
  final String name;
  final String slug;
  final String? email;
  final String? phone;
  final String? address;
  final String? gstNumber;
  final String? logo;
  final bool isActive;
  final int? planId;
  final String? planName;
  final DateTime? planExpiresAt;
  final bool isPlanExpired;
  final int? daysRemaining;

  const CompanyModel({
    required this.id,
    required this.name,
    required this.slug,
    this.email,
    this.phone,
    this.address,
    this.gstNumber,
    this.logo,
    this.isActive = true,
    this.planId,
    this.planName,
    this.planExpiresAt,
    this.isPlanExpired = false,
    this.daysRemaining,
  });

  CompanyModel copyWith({
    String? name,
    String? email,
    String? phone,
    String? address,
    String? gstNumber,
    String? logo,
    bool clearLogo = false,
  }) {
    return CompanyModel(
      id: id,
      name: name ?? this.name,
      slug: slug,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      gstNumber: gstNumber ?? this.gstNumber,
      logo: clearLogo ? null : (logo ?? this.logo),
      isActive: isActive,
      planId: planId,
      planName: planName,
      planExpiresAt: planExpiresAt,
      isPlanExpired: isPlanExpired,
      daysRemaining: daysRemaining,
    );
  }

  factory CompanyModel.fromJson(Map<String, dynamic> json) {
    final rawExpiry = json['plan_expires_at'] as String?;
    return CompanyModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      slug: (json['slug'] as String?) ?? '',
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      address: json['address'] as String?,
      gstNumber: json['gst_number'] as String?,
      logo: json['logo'] as String?,
      isActive: json['is_active'] is bool ? json['is_active'] as bool : true,
      planId: (json['plan_id'] as num?)?.toInt(),
      planName: json['plan_name'] as String?,
      planExpiresAt: rawExpiry != null ? DateTime.tryParse(rawExpiry) : null,
      isPlanExpired:
          json['is_plan_expired'] == true || json['is_plan_expired'] == 1,
      daysRemaining: (json['days_remaining'] as num?)?.toInt(),
    );
  }
}
