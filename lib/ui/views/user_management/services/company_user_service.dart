import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_client.dart';
import 'package:dockrent_app/core/network/api_response.dart';
import 'package:dockrent_app/models/common/paginated_result.dart';
import 'package:dockrent_app/ui/views/user_management/models/company_user_model.dart';
import 'package:dockrent_app/ui/views/user_management/models/company_user_role_model.dart';

class CompanyUserService {
  final ApiClient _apiClient;

  CompanyUserService({ApiClient? apiClient})
      : _apiClient = apiClient ?? locator<ApiClient>();

  Future<List<CompanyUserRoleModel>> getRoles() async {
    final response = await _apiClient.get<List<CompanyUserRoleModel>>(
      '/company-users/roles',
      dataParser: (raw) {
        if (raw is List) {
          return raw
              .whereType<Map<String, dynamic>>()
              .map(CompanyUserRoleModel.fromJson)
              .toList();
        }
        return const [];
      },
    );
    return response.data ?? const [];
  }

  Future<PaginatedResult<CompanyUserModel>> getMembers({
    String? search,
    int? roleId,
    bool? isActive,
    int page = 1,
    int perPage = 15,
    String sortBy = 'id',
    String sortDirection = 'asc',
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'per_page': perPage,
      'sort_by': sortBy,
      'sort_direction': sortDirection,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (roleId != null) 'role_id': roleId,
      if (isActive != null) 'is_active': isActive ? 'true' : 'false',
    };

    final response = await _apiClient.get<List<CompanyUserModel>>(
      '/company-users',
      queryParameters: queryParams,
      dataParser: (raw) {
        if (raw is List) {
          return raw
              .whereType<Map<String, dynamic>>()
              .map(CompanyUserModel.fromJson)
              .toList();
        }
        return const [];
      },
    );

    final items = response.data ?? const [];
    final meta = response.meta ??
        ApiMeta(
          currentPage: page,
          lastPage: 1,
          perPage: perPage,
          total: items.length,
        );

    return PaginatedResult(items: items, meta: meta);
  }

  Future<CompanyUserModel> getMember(int membershipId) async {
    final response = await _apiClient.get<CompanyUserModel>(
      '/company-users/$membershipId',
      dataParser: (raw) =>
          CompanyUserModel.fromJson(raw as Map<String, dynamic>),
    );
    final member = response.data;
    if (member == null) {
      throw StateError('Company user response was empty.');
    }
    return member;
  }

  Future<CompanyUserModel> addMember({
    required String email,
    String? name,
    String? password,
    required int roleId,
    bool isActive = true,
  }) async {
    final trimmedName = name?.trim();
    final response = await _apiClient.post<CompanyUserModel>(
      '/company-users',
      data: {
        'email': email.trim(),
        if (trimmedName != null && trimmedName.isNotEmpty) 'name': trimmedName,
        if (password != null && password.isNotEmpty) 'password': password,
        'role_id': roleId,
        'is_active': isActive,
      },
      dataParser: (raw) =>
          CompanyUserModel.fromJson(raw as Map<String, dynamic>),
    );
    final member = response.data;
    if (member == null) {
      throw StateError('Add company user response was empty.');
    }
    return member;
  }

  Future<CompanyUserModel> updateMember(
    int membershipId, {
    int? roleId,
    bool? isActive,
  }) async {
    final response = await _apiClient.patch<CompanyUserModel>(
      '/company-users/$membershipId',
      data: {
        if (roleId != null) 'role_id': roleId,
        if (isActive != null) 'is_active': isActive,
      },
      dataParser: (raw) =>
          CompanyUserModel.fromJson(raw as Map<String, dynamic>),
    );
    final member = response.data;
    if (member == null) {
      throw StateError('Update company user response was empty.');
    }
    return member;
  }

  Future<void> removeMember(int membershipId) async {
    await _apiClient.delete<dynamic>('/company-users/$membershipId');
  }
}
