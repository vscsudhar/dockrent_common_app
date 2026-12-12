import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/user_management/models/company_user_model.dart';
import 'package:dockrent_app/ui/views/user_management/models/company_user_role_model.dart';
import 'package:dockrent_app/ui/widgets/confirm_delete_dialog.dart';
import 'package:dockrent_app/ui/widgets/status_badge.dart';
import 'package:flutter/material.dart';

class UserDetailView extends StatefulWidget {
  final int membershipId;
  final List<CompanyUserRoleModel> roles;
  final Future<CompanyUserModel> Function(int membershipId) onLoad;
  final Future<String?> Function(CompanyUserModel member, int roleId)
      onChangeRole;
  final Future<String?> Function(CompanyUserModel member) onToggleStatus;
  final Future<String?> Function(CompanyUserModel member) onRemove;

  const UserDetailView({
    super.key,
    required this.membershipId,
    required this.roles,
    required this.onLoad,
    required this.onChangeRole,
    required this.onToggleStatus,
    required this.onRemove,
  });

  static Future<void> show(
    BuildContext context, {
    required int membershipId,
    required List<CompanyUserRoleModel> roles,
    required Future<CompanyUserModel> Function(int membershipId) onLoad,
    required Future<String?> Function(CompanyUserModel member, int roleId)
        onChangeRole,
    required Future<String?> Function(CompanyUserModel member) onToggleStatus,
    required Future<String?> Function(CompanyUserModel member) onRemove,
  }) async {
    final width = MediaQuery.of(context).size.width;
    final isMobile = AppBreakpoints.isMobile(width);

    if (isMobile) {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => UserDetailView(
          membershipId: membershipId,
          roles: roles,
          onLoad: onLoad,
          onChangeRole: onChangeRole,
          onToggleStatus: onToggleStatus,
          onRemove: onRemove,
        ),
      );
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 720),
          child: UserDetailView(
            membershipId: membershipId,
            roles: roles,
            onLoad: onLoad,
            onChangeRole: onChangeRole,
            onToggleStatus: onToggleStatus,
            onRemove: onRemove,
          ),
        ),
      ),
    );
  }

  @override
  State<UserDetailView> createState() => _UserDetailViewState();
}

class _UserDetailViewState extends State<UserDetailView> {
  CompanyUserModel? _member;
  int? _selectedRoleId;
  bool _isLoading = true;
  bool _isActing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final result = await widget.onLoad(widget.membershipId);
      if (!mounted) return;
      setState(() {
        _member = result;
        _selectedRoleId = result.roleId;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load user details.';
        _isLoading = false;
      });
    }
  }

  List<CompanyUserRoleModel> get _roleOptions {
    final list = List<CompanyUserRoleModel>.from(widget.roles);
    final currentRole = _member?.role;
    if (currentRole != null && !list.any((r) => r.id == currentRole.id)) {
      list.insert(0, currentRole);
    }
    return list;
  }

  Future<void> _handleRoleSave() async {
    final member = _member;
    final roleId = _selectedRoleId;
    if (member == null || roleId == null || roleId == member.roleId) return;

    setState(() => _isActing = true);
    final err = await widget.onChangeRole(member, roleId);
    if (!mounted) return;
    setState(() => _isActing = false);

    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User role updated.')),
      );
      await _load();
    }
  }

  Future<void> _handleToggleStatus() async {
    final member = _member;
    if (member == null) return;

    setState(() => _isActing = true);
    final err = await widget.onToggleStatus(member);
    if (!mounted) return;
    setState(() => _isActing = false);

    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            member.isActive
                ? 'Company membership deactivated.'
                : 'Company membership activated.',
          ),
        ),
      );
      await _load();
    }
  }

  Future<void> _handleRemove() async {
    final member = _member;
    if (member == null) return;

    final confirmed = await ConfirmDeleteDialog.show(
      context,
      title: 'Remove User from Company',
      message:
          'Remove "${member.displayName}" (${member.displayEmail}) from this company? Their account and other company memberships will remain intact.',
      confirmLabel: 'Remove',
    );
    if (!confirmed || !mounted) return;

    setState(() => _isActing = true);
    final err = await widget.onRemove(member);
    if (!mounted) return;
    setState(() => _isActing = false);

    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User removed from company.')),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _member?.displayName ?? 'User Details',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                if (_member != null) ...[
                  StatusBadge(isActive: _member!.isActive),
                  horizontalSpaceSmall,
                ],
                IconButton(
                  onPressed:
                      _isActing ? null : () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            verticalSpaceSmall,
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Column(
                  children: [
                    Text(_error!, style: TextStyle(color: colorScheme.error)),
                    verticalSpaceSmall,
                    OutlinedButton(
                        onPressed: _load, child: const Text('Retry')),
                  ],
                ),
              )
            else if (_member != null)
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _InfoRow(label: 'Email', value: _member!.displayEmail),
                      _InfoRow(
                        label: 'Current Role',
                        value:
                            '${_member!.roleName} (${_member!.role?.scopeLabel ?? ''})',
                      ),
                      _InfoRow(
                        label: 'Joined Date',
                        value: _member!.formattedJoinedDate,
                      ),
                      verticalSpaceMedium,
                      Text(
                        'Role Assignment',
                        style: theme.textTheme.titleSmall,
                      ),
                      verticalSpaceSmall,
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<int?>(
                              initialValue: _selectedRoleId,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Assigned Role',
                                isDense: true,
                              ),
                              items: _roleOptions
                                  .map(
                                    (r) => DropdownMenuItem<int?>(
                                      value: r.id,
                                      child: Text(
                                        '${r.name} (${r.scopeLabel})',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: _isActing
                                  ? null
                                  : (value) =>
                                      setState(() => _selectedRoleId = value),
                            ),
                          ),
                          horizontalSpaceSmall,
                          FilledButton(
                            onPressed: (_isActing ||
                                    _selectedRoleId == null ||
                                    _selectedRoleId == _member!.roleId)
                                ? null
                                : _handleRoleSave,
                            child: const Text('Update Role'),
                          ),
                        ],
                      ),
                      verticalSpaceMedium,
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.end,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _isActing ? null : _handleToggleStatus,
                            icon: Icon(
                              _member!.isActive
                                  ? Icons.block_outlined
                                  : Icons.check_circle_outline,
                            ),
                            label: Text(
                              _member!.isActive ? 'Deactivate' : 'Activate',
                            ),
                          ),
                          TextButton.icon(
                            onPressed: _isActing ? null : _handleRemove,
                            icon: Icon(
                              Icons.person_remove_outlined,
                              color: colorScheme.error,
                            ),
                            label: Text(
                              'Remove from Company',
                              style: TextStyle(color: colorScheme.error),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
          Expanded(
            child: Text(value, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
