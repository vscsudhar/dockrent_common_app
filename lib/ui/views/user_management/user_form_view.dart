import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/user_management/models/company_user_model.dart';
import 'package:dockrent_app/ui/views/user_management/models/company_user_role_model.dart';
import 'package:flutter/material.dart';

typedef AddCompanyUserCallback = Future<CompanyUserModel> Function({
  required String email,
  String? name,
  String? password,
  required int roleId,
  bool isActive,
});

class UserFormView extends StatefulWidget {
  final List<CompanyUserRoleModel> roles;
  final AddCompanyUserCallback onSave;

  const UserFormView({
    super.key,
    required this.roles,
    required this.onSave,
  });

  static Future<bool> show(
    BuildContext context, {
    required List<CompanyUserRoleModel> roles,
    required AddCompanyUserCallback onSave,
  }) async {
    final width = MediaQuery.of(context).size.width;
    final isMobile = AppBreakpoints.isMobile(width);

    if (isMobile) {
      final result = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (ctx) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: UserFormView(roles: roles, onSave: onSave),
        ),
      );
      return result == true;
    }

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 760),
          child: UserFormView(roles: roles, onSave: onSave),
        ),
      ),
    );
    return result == true;
  }

  @override
  State<UserFormView> createState() => _UserFormViewState();
}

class _UserFormViewState extends State<UserFormView> {
  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final _emailController = TextEditingController();
  final _nameController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isNewUser = false;
  int? _roleId;
  bool _isActive = true;
  bool _isSaving = false;
  String? _generalError;
  Map<String, String> _fieldErrors = const {};

  @override
  void initState() {
    super.initState();
    if (widget.roles.isNotEmpty) {
      final staff = widget.roles.where((r) => r.slug == 'staff').toList();
      _roleId = staff.isNotEmpty ? staff.first.id : widget.roles.first.id;
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _nameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving) return;

    final clientErrors = <String, String>{};
    final email = _emailController.text.trim();
    if (email.isEmpty || !_emailRegex.hasMatch(email)) {
      clientErrors['email'] = 'Enter a valid email address.';
    }

    if (_isNewUser) {
      if (_nameController.text.trim().isEmpty) {
        clientErrors['name'] = 'Name is required for a new user.';
      }
      if (_passwordController.text.length < 8) {
        clientErrors['password'] =
            'Initial password must be at least 8 characters.';
      }
    }

    if (_roleId == null) {
      clientErrors['role_id'] = 'Role is required.';
    }

    if (clientErrors.isNotEmpty) {
      setState(() {
        _fieldErrors = clientErrors;
        _generalError = null;
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _generalError = null;
      _fieldErrors = const {};
    });

    try {
      await widget.onSave(
        email: email,
        name: _isNewUser ? _nameController.text.trim() : null,
        password: _isNewUser ? _passwordController.text : null,
        roleId: _roleId!,
        isActive: _isActive,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      final mapped = <String, String>{};
      for (final entry in e.errors.entries) {
        if (entry.value.isNotEmpty) {
          mapped[entry.key] = entry.value.first;
        }
      }
      setState(() {
        _fieldErrors = mapped;
        if (mapped.isEmpty || e.statusCode != 422) {
          _generalError = e.message;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _generalError = 'Failed to add user.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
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
                    'Add Company User',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  onPressed:
                      _isSaving ? null : () => Navigator.of(context).pop(false),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            verticalSpaceSmall,
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment<bool>(
                  value: false,
                  label: Text('Existing User'),
                  icon: Icon(Icons.person_search_outlined),
                ),
                ButtonSegment<bool>(
                  value: true,
                  label: Text('New User'),
                  icon: Icon(Icons.person_add_outlined),
                ),
              ],
              selected: {_isNewUser},
              onSelectionChanged: _isSaving
                  ? null
                  : (selection) {
                      if (selection.isNotEmpty) {
                        setState(() {
                          _isNewUser = selection.first;
                          _fieldErrors = const {};
                          _generalError = null;
                        });
                      }
                    },
            ),
            verticalSpaceSmall,
            if (_generalError != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _generalError!,
                  style: TextStyle(color: colorScheme.onErrorContainer),
                ),
              ),
              verticalSpaceSmall,
            ],
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _isNewUser
                          ? 'Create a new DockRent account and assign a role in this company.'
                          : 'Link an existing DockRent user by email without changing their password.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    verticalSpaceSmall,
                    if (_isNewUser) ...[
                      TextFormField(
                        controller: _nameController,
                        enabled: !_isSaving,
                        decoration: InputDecoration(
                          labelText: 'Full Name *',
                          errorText: _fieldErrors['name'],
                        ),
                      ),
                      verticalSpaceSmall,
                    ],
                    TextFormField(
                      controller: _emailController,
                      enabled: !_isSaving,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: 'Email Address *',
                        errorText: _fieldErrors['email'],
                      ),
                    ),
                    if (_isNewUser) ...[
                      verticalSpaceSmall,
                      TextFormField(
                        controller: _passwordController,
                        enabled: !_isSaving,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: 'Initial Password *',
                          helperText: 'Minimum 8 characters',
                          errorText: _fieldErrors['password'],
                        ),
                      ),
                    ],
                    verticalSpaceSmall,
                    DropdownButtonFormField<int?>(
                      initialValue: _roleId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'Role *',
                        errorText: _fieldErrors['role_id'],
                      ),
                      items: widget.roles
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
                      onChanged: _isSaving
                          ? null
                          : (value) => setState(() => _roleId = value),
                    ),
                    verticalSpaceSmall,
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Active Membership'),
                      value: _isActive,
                      onChanged: _isSaving
                          ? null
                          : (value) => setState(() => _isActive = value),
                    ),
                  ],
                ),
              ),
            ),
            verticalSpaceMedium,
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed:
                      _isSaving ? null : () => Navigator.of(context).pop(false),
                  child: const Text('Cancel'),
                ),
                horizontalSpaceSmall,
                FilledButton(
                  onPressed: _isSaving ? null : _submit,
                  child: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_isNewUser ? 'Create & Add' : 'Add User'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
