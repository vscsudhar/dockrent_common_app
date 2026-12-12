import 'dart:async';

import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/views/user_management/models/company_user_model.dart';
import 'package:dockrent_app/ui/views/user_management/models/company_user_role_model.dart';
import 'package:dockrent_app/ui/views/user_management/services/company_user_service.dart';
import 'package:stacked/stacked.dart';

class CompanyUserViewModel extends BaseViewModel {
  final CompanyUserService _service;

  CompanyUserViewModel({CompanyUserService? service})
      : _service = service ?? locator<CompanyUserService>();

  List<CompanyUserModel> _members = const [];
  List<CompanyUserRoleModel> _roles = const [];

  bool _isLoading = false;
  bool _isMutating = false;
  String? _errorMessage;

  String _searchQuery = '';
  int? _roleIdFilter;
  bool? _activeFilter;

  int _currentPage = 1;
  int _lastPage = 1;
  int _total = 0;
  int _requestEpoch = 0;
  int _rolesRequestEpoch = 0;
  Timer? _searchDebounce;

  List<CompanyUserModel> get members => _members;
  List<CompanyUserRoleModel> get roles => _roles;

  bool get isLoading => _isLoading;
  bool get isMutating => _isMutating;
  String? get errorMessage => _errorMessage;

  String get searchQuery => _searchQuery;
  int? get roleIdFilter => _roleIdFilter;
  bool? get activeFilter => _activeFilter;

  int get currentPage => _currentPage;
  int get lastPage => _lastPage;
  int get total => _total;

  bool get hasActiveFilters =>
      _searchQuery.trim().isNotEmpty ||
      _roleIdFilter != null ||
      _activeFilter != null;

  Future<void> init() async {
    await Future.wait([
      loadRoles(),
      loadMembers(page: 1),
    ]);
  }

  Future<void> loadRoles() async {
    final epoch = ++_rolesRequestEpoch;
    try {
      final result = await _service.getRoles();
      if (epoch != _rolesRequestEpoch) return;
      _roles = result;
      notifyListeners();
    } catch (_) {
      // Role list errors are surfaced if form cannot load roles.
    }
  }

  Future<void> loadMembers({int? page, bool force = false}) async {
    if (_isLoading && !force) return;

    final targetPage = page ?? _currentPage;
    final epoch = ++_requestEpoch;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _service.getMembers(
        search: _searchQuery,
        roleId: _roleIdFilter,
        isActive: _activeFilter,
        page: targetPage,
      );
      if (epoch != _requestEpoch) return;

      _members = result.items;
      _currentPage = result.meta.currentPage;
      _lastPage = result.meta.lastPage;
      _total = result.meta.total;
    } on ApiException catch (e) {
      if (epoch != _requestEpoch) return;
      _errorMessage = e.message;
    } catch (_) {
      if (epoch != _requestEpoch) return;
      _errorMessage = 'Failed to load company users.';
    } finally {
      if (epoch == _requestEpoch) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  void onSearchChanged(String value) {
    _searchQuery = value;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      loadMembers(page: 1, force: true);
    });
  }

  Future<void> setRoleIdFilter(int? value) async {
    if (_roleIdFilter == value) return;
    _roleIdFilter = value;
    await loadMembers(page: 1, force: true);
  }

  Future<void> setActiveFilter(bool? value) async {
    if (_activeFilter == value) return;
    _activeFilter = value;
    await loadMembers(page: 1, force: true);
  }

  Future<void> clearFilters() async {
    _searchDebounce?.cancel();
    _searchQuery = '';
    _roleIdFilter = null;
    _activeFilter = null;
    await loadMembers(page: 1, force: true);
  }

  Future<CompanyUserModel> fetchMemberDetail(int membershipId) =>
      _service.getMember(membershipId);

  Future<CompanyUserModel> addMember({
    required String email,
    String? name,
    String? password,
    required int roleId,
    bool isActive = true,
  }) async {
    if (_isMutating) {
      throw StateError('Another operation is in progress.');
    }

    _isMutating = true;
    notifyListeners();

    try {
      final created = await _service.addMember(
        email: email,
        name: name,
        password: password,
        roleId: roleId,
        isActive: isActive,
      );
      await loadMembers(page: 1, force: true);
      return created;
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> updateMemberRole(
    CompanyUserModel member,
    int newRoleId,
  ) async {
    if (_isMutating) return 'Another operation is in progress.';
    _isMutating = true;
    notifyListeners();

    try {
      await _service.updateMember(member.id, roleId: newRoleId);
      await loadMembers(force: true);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to update user role.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> toggleMemberStatus(CompanyUserModel member) async {
    if (_isMutating) return 'Another operation is in progress.';
    _isMutating = true;
    notifyListeners();

    try {
      await _service.updateMember(member.id, isActive: !member.isActive);
      await loadMembers(force: true);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to update membership status.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> removeMember(CompanyUserModel member) async {
    if (_isMutating) return 'Another operation is in progress.';
    _isMutating = true;
    notifyListeners();

    try {
      await _service.removeMember(member.id);
      final nextPage = _members.length == 1 && _currentPage > 1
          ? _currentPage - 1
          : _currentPage;
      await loadMembers(page: nextPage, force: true);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to remove user from company.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<void> onCompanyChanged() async {
    _searchDebounce?.cancel();
    _requestEpoch++;
    _members = const [];
    _roles = const [];
    _searchQuery = '';
    _roleIdFilter = null;
    _activeFilter = null;
    _errorMessage = null;
    _currentPage = 1;
    _lastPage = 1;
    _total = 0;
    _isLoading = false;
    notifyListeners();

    await init();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }
}
