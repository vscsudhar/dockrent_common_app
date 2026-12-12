import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/user_management/company_user_viewmodel.dart';
import 'package:dockrent_app/ui/views/user_management/models/company_user_model.dart';
import 'package:dockrent_app/ui/views/user_management/user_detail_view.dart';
import 'package:dockrent_app/ui/views/user_management/user_form_view.dart';
import 'package:dockrent_app/ui/widgets/app_shell.dart';
import 'package:dockrent_app/ui/widgets/confirm_delete_dialog.dart';
import 'package:dockrent_app/ui/widgets/responsive_data_view.dart';
import 'package:dockrent_app/ui/widgets/responsive_page_header.dart';
import 'package:dockrent_app/ui/widgets/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';

class UserManagementView extends StatefulWidget {
  const UserManagementView({super.key});

  @override
  State<UserManagementView> createState() => _UserManagementViewState();
}

class _UserManagementViewState extends State<UserManagementView> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ViewModelBuilder<CompanyUserViewModel>.reactive(
      viewModelBuilder: () => CompanyUserViewModel(),
      onViewModelReady: (vm) => vm.init(),
      builder: (context, viewModel, _) {
        Future<void> openAddForm() async {
          final saved = await UserFormView.show(
            context,
            roles: viewModel.roles,
            onSave: viewModel.addMember,
          );
          if (saved && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('User added to company.')),
            );
          }
        }

        Future<void> openDetail(CompanyUserModel member) async {
          await UserDetailView.show(
            context,
            membershipId: member.id,
            roles: viewModel.roles,
            onLoad: viewModel.fetchMemberDetail,
            onChangeRole: viewModel.updateMemberRole,
            onToggleStatus: viewModel.toggleMemberStatus,
            onRemove: viewModel.removeMember,
          );
        }

        Future<void> handleToggle(CompanyUserModel member) async {
          final err = await viewModel.toggleMemberStatus(member);
          if (!context.mounted) return;
          if (err != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(err)),
            );
          }
        }

        Future<void> handleRemove(CompanyUserModel member) async {
          final confirmed = await ConfirmDeleteDialog.show(
            context,
            title: 'Remove User',
            message: 'Remove "${member.displayName}" from the active company?',
            confirmLabel: 'Remove',
          );
          if (!confirmed) return;

          final err = await viewModel.removeMember(member);
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(err ?? 'User removed from company.')),
          );
        }

        return AppShell(
          activeKey: 'user_management',
          title: 'User Management',
          onCompanyChanged: () async {
            _searchController.clear();
            await viewModel.onCompanyChanged();
          },
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'User Management',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                verticalSpaceTiny,
                ResponsivePageHeader(
                  title: 'Company Users',
                  subtitle: 'Manage team access, roles, and active memberships',
                  actions: [
                    OutlinedButton.icon(
                      onPressed: viewModel.isLoading
                          ? null
                          : () => viewModel.loadMembers(force: true),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Refresh'),
                    ),
                    FilledButton.icon(
                      onPressed: viewModel.isMutating ? null : openAddForm,
                      icon: const Icon(Icons.person_add_outlined),
                      label: const Text('Add User'),
                    ),
                  ],
                ),
                verticalSpaceMedium,
                _buildFilters(context, viewModel),
                verticalSpaceMedium,
                ResponsiveDataView<CompanyUserModel>(
                  items: viewModel.members,
                  isLoading: viewModel.isLoading,
                  errorMessage: viewModel.errorMessage,
                  onRetry: () => viewModel.loadMembers(force: true),
                  emptyTitle: viewModel.hasActiveFilters
                      ? 'No matching users'
                      : 'No users in this company',
                  emptyMessage: viewModel.hasActiveFilters
                      ? 'Try adjusting your search, role, or status filter.'
                      : 'Add team members to grant access to this company.',
                  emptyAction: viewModel.hasActiveFilters
                      ? OutlinedButton(
                          onPressed: () {
                            _searchController.clear();
                            viewModel.clearFilters();
                          },
                          child: const Text('Clear Filters'),
                        )
                      : FilledButton.icon(
                          onPressed: openAddForm,
                          icon: const Icon(Icons.person_add_outlined),
                          label: const Text('Add User'),
                        ),
                  currentPage: viewModel.currentPage,
                  lastPage: viewModel.lastPage,
                  total: viewModel.total,
                  onPageChanged: (page) =>
                      viewModel.loadMembers(page: page, force: true),
                  columns: const [
                    DataColumn(label: Text('Name')),
                    DataColumn(label: Text('Email')),
                    DataColumn(label: Text('Role')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Joined')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rowBuilder: (member) => DataRow(
                    cells: [
                      DataCell(Text(member.displayName)),
                      DataCell(Text(member.displayEmail)),
                      DataCell(Text(member.roleName)),
                      DataCell(StatusBadge(isActive: member.isActive)),
                      DataCell(Text(member.formattedJoinedDate)),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'View & Manage',
                              onPressed: () => openDetail(member),
                              icon: const Icon(Icons.visibility_outlined),
                            ),
                            IconButton(
                              tooltip:
                                  member.isActive ? 'Deactivate' : 'Activate',
                              onPressed: viewModel.isMutating
                                  ? null
                                  : () => handleToggle(member),
                              icon: Icon(
                                member.isActive
                                    ? Icons.toggle_on_outlined
                                    : Icons.toggle_off_outlined,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Remove',
                              onPressed: viewModel.isMutating
                                  ? null
                                  : () => handleRemove(member),
                              icon: Icon(
                                Icons.delete_outline,
                                color: colorScheme.error,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  mobileCardBuilder: (member) => Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => openDetail(member),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    member.displayName,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                ),
                                StatusBadge(isActive: member.isActive),
                              ],
                            ),
                            verticalSpaceTiny,
                            Text(
                              member.displayEmail,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            verticalSpaceSmall,
                            Wrap(
                              spacing: 12,
                              runSpacing: 4,
                              children: [
                                Text('Role: ${member.roleName}'),
                                Text('Joined: ${member.formattedJoinedDate}'),
                              ],
                            ),
                            verticalSpaceSmall,
                            Wrap(
                              spacing: 6,
                              children: [
                                TextButton.icon(
                                  onPressed: () => openDetail(member),
                                  icon: const Icon(
                                    Icons.visibility_outlined,
                                    size: 18,
                                  ),
                                  label: const Text('Manage'),
                                ),
                                TextButton.icon(
                                  onPressed: viewModel.isMutating
                                      ? null
                                      : () => handleToggle(member),
                                  icon: Icon(
                                    member.isActive
                                        ? Icons.toggle_off_outlined
                                        : Icons.toggle_on_outlined,
                                    size: 18,
                                  ),
                                  label: Text(
                                    member.isActive ? 'Deactivate' : 'Activate',
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: viewModel.isMutating
                                      ? null
                                      : () => handleRemove(member),
                                  icon: Icon(
                                    Icons.delete_outline,
                                    size: 18,
                                    color: colorScheme.error,
                                  ),
                                  label: Text(
                                    'Remove',
                                    style: TextStyle(color: colorScheme.error),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFilters(
    BuildContext context,
    CompanyUserViewModel viewModel,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = AppBreakpoints.isMobile(constraints.maxWidth);
        final searchWidth = isMobile ? constraints.maxWidth : 260.0;
        final filterWidth = isMobile ? constraints.maxWidth : 185.0;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: searchWidth,
              child: TextField(
                controller: _searchController,
                onChanged: viewModel.onSearchChanged,
                decoration: InputDecoration(
                  hintText: 'Search name or email...',
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                  suffixIcon: viewModel.searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            viewModel.onSearchChanged('');
                          },
                        )
                      : null,
                ),
              ),
            ),
            SizedBox(
              width: filterWidth,
              child: DropdownButtonFormField<int?>(
                initialValue: viewModel.roleIdFilter,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Role',
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem<int?>(value: null, child: Text('All')),
                  ...viewModel.roles.map(
                    (r) => DropdownMenuItem<int?>(
                      value: r.id,
                      child: Text(r.name, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
                onChanged: viewModel.setRoleIdFilter,
              ),
            ),
            SizedBox(
              width: filterWidth,
              child: DropdownButtonFormField<bool?>(
                initialValue: viewModel.activeFilter,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Status',
                  isDense: true,
                ),
                items: const [
                  DropdownMenuItem<bool?>(value: null, child: Text('All')),
                  DropdownMenuItem<bool?>(value: true, child: Text('Active')),
                  DropdownMenuItem<bool?>(
                    value: false,
                    child: Text('Inactive'),
                  ),
                ],
                onChanged: viewModel.setActiveFilter,
              ),
            ),
            if (viewModel.hasActiveFilters)
              OutlinedButton.icon(
                onPressed: () {
                  _searchController.clear();
                  viewModel.clearFilters();
                },
                icon: const Icon(Icons.filter_alt_off_outlined),
                label: const Text('Clear'),
              ),
          ],
        );
      },
    );
  }
}
