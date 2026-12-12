import 'package:dio/dio.dart';
import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_client.dart';
import 'package:dockrent_app/core/storage/secure_storage_service.dart';
import 'package:dockrent_app/models/auth/auth_session_model.dart';
import 'package:dockrent_app/models/auth/user_model.dart';
import 'package:dockrent_app/models/company/company_membership_model.dart';
import 'package:dockrent_app/models/company/company_model.dart';
import 'package:dockrent_app/models/company/role_model.dart';

class CurrentCompanyContextResult {
  final CompanyModel company;
  final int membershipId;
  final bool membershipIsActive;
  final DateTime? joinedAt;
  final RoleModel role;

  const CurrentCompanyContextResult({
    required this.company,
    required this.membershipId,
    required this.membershipIsActive,
    this.joinedAt,
    required this.role,
  });

  factory CurrentCompanyContextResult.fromJson(Map<String, dynamic> json) {
    final companyJson = json['company'] as Map<String, dynamic>? ?? const {};
    final membershipJson =
        json['membership'] as Map<String, dynamic>? ?? const {};
    final roleJson = json['role'] as Map<String, dynamic>? ?? const {};
    final rawJoinedAt = membershipJson['joined_at'] as String?;

    return CurrentCompanyContextResult(
      company: CompanyModel.fromJson(companyJson),
      membershipId: (membershipJson['id'] as num?)?.toInt() ?? 0,
      membershipIsActive: membershipJson['is_active'] is bool
          ? membershipJson['is_active'] as bool
          : true,
      joinedAt: rawJoinedAt != null ? DateTime.tryParse(rawJoinedAt) : null,
      role: RoleModel.fromJson(roleJson),
    );
  }
}

class AuthService {
  final ApiClient _apiClient;
  final SecureStorageService _secureStorage;

  AuthService({
    ApiClient? apiClient,
    SecureStorageService? secureStorage,
  })  : _apiClient = apiClient ?? locator<ApiClient>(),
        _secureStorage = secureStorage ?? locator<SecureStorageService>();

  Future<AuthSessionModel> login({
    required String email,
    required String password,
    String? deviceName,
  }) async {
    final response = await _apiClient.post<AuthSessionModel>(
      '/auth/login',
      data: {
        'email': email.trim(),
        'password': password,
        if (deviceName != null && deviceName.trim().isNotEmpty)
          'device_name': deviceName.trim(),
      },
      dataParser: (raw) =>
          AuthSessionModel.fromJson(raw as Map<String, dynamic>),
    );

    final session = response.data;
    if (session == null || session.token.isEmpty) {
      throw StateError('Login response did not include an access token.');
    }

    await _secureStorage.saveToken(session.token);
    return session;
  }

  Future<({UserModel user, List<CompanyMembershipModel> companies})>
      fetchMe() async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '/auth/me',
      options: Options(extra: const {'requiresCompany': false}),
    );

    final data = response.data ?? const <String, dynamic>{};
    final user = UserModel.fromJson(
      data['user'] as Map<String, dynamic>? ?? const {},
    );
    final rawCompanies = data['companies'] as List<dynamic>? ?? const [];
    final companies = rawCompanies
        .whereType<Map<String, dynamic>>()
        .map(CompanyMembershipModel.fromJson)
        .toList();

    return (user: user, companies: companies);
  }

  Future<List<CompanyMembershipModel>> fetchCompanies() async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '/companies',
      options: Options(extra: const {'requiresCompany': false}),
    );

    final data = response.data ?? const <String, dynamic>{};
    final rawCompanies = data['companies'] as List<dynamic>? ?? const [];

    return rawCompanies
        .whereType<Map<String, dynamic>>()
        .map(CompanyMembershipModel.fromJson)
        .toList();
  }

  Future<CurrentCompanyContextResult> verifyCurrentCompany(
      int companyId) async {
    final response = await _apiClient.get<CurrentCompanyContextResult>(
      '/companies/current',
      options: Options(
        headers: {'X-Company-Id': companyId.toString()},
        extra: const {'requiresCompany': false},
      ),
      dataParser: (raw) =>
          CurrentCompanyContextResult.fromJson(raw as Map<String, dynamic>),
    );

    final result = response.data;
    if (result == null) {
      throw StateError('Company verification response was empty.');
    }
    return result;
  }

  Future<void> logout() async {
    try {
      await _apiClient.post<dynamic>(
        '/auth/logout',
        options: Options(extra: const {'requiresCompany': false}),
      );
    } catch (_) {
      // Best-effort server revocation; local token cleanup always proceeds.
    } finally {
      await _secureStorage.clearAuthData();
    }
  }
}
