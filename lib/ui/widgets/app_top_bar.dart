import 'package:dockrent_app/models/auth/user_model.dart';
import 'package:dockrent_app/models/company/company_membership_model.dart';
import 'package:dockrent_app/models/company/company_model.dart';
import 'package:dockrent_app/ui/common/app_colors.dart';
import 'package:dockrent_app/ui/common/app_spacing.dart';
import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/widgets/app_dialogs.dart';
import 'package:dockrent_app/ui/widgets/app_toast.dart';
import 'package:flutter/material.dart';

class AppTopBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final bool isMobile;
  final CompanyModel? activeCompany;
  final List<CompanyMembershipModel> companies;
  final bool isSwitchingCompany;
  final ThemeMode themeMode;
  final UserModel? currentUser;
  final VoidCallback? onMenuPressed;
  final ValueChanged<int> onSelectCompany;
  final ValueChanged<ThemeMode> onSelectThemeMode;
  final VoidCallback onLogout;

  const AppTopBar({
    super.key,
    required this.title,
    required this.isMobile,
    required this.activeCompany,
    required this.companies,
    required this.isSwitchingCompany,
    required this.themeMode,
    required this.currentUser,
    required this.onSelectCompany,
    required this.onSelectThemeMode,
    required this.onLogout,
    this.onMenuPressed,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 4);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppBar(
      toolbarHeight: kToolbarHeight + 4,
      leading: onMenuPressed != null
          ? IconButton(
              onPressed: onMenuPressed,
              icon: const Icon(Icons.menu_rounded),
              tooltip: 'Open navigation',
            )
          : null,
      title: Text(
        title,
        style: theme.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
        overflow: TextOverflow.ellipsis,
        maxLines: 1,
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Divider(height: 1, color: AppColors.border(context)),
      ),
      actions: [
        _buildCompanySelector(context),
        const SizedBox(width: 4),
        IconButton(
          tooltip: 'Notifications',
          onPressed: () {
            AppToast.info(context, 'You are all caught up — no new alerts.');
          },
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(Icons.notifications_none_rounded, size: 22),
              Positioned(
                right: 1,
                top: 1,
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: AppColors.success,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.surface(context),
                      width: 1,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        _buildThemeMenu(context),
        const SizedBox(width: 4),
        _buildUserMenu(context),
        SizedBox(width: isMobile ? 8 : 14),
      ],
    );
  }

  Widget _buildCompanySelector(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    if (isSwitchingCompany) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 12),
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    return PopupMenuButton<int>(
      tooltip: 'Switch company',
      onSelected: onSelectCompany,
      itemBuilder: (context) => companies
          .map(
            (m) => PopupMenuItem<int>(
              value: m.company.id,
              child: Row(
                children: [
                  Icon(
                    m.company.id == activeCompany?.id
                        ? Icons.check_circle_rounded
                        : Icons.business_outlined,
                    size: 18,
                    color: m.company.id == activeCompany?.id
                        ? cs.primary
                        : cs.onSurfaceVariant,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${m.company.name} (${m.role.name})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
      child: isMobile
          ? const SizedBox(
              width: 44,
              height: 44,
              child: Icon(Icons.business_outlined, size: 21),
            )
          : Container(
              margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.surfaceSubtle(context),
                border: Border.all(color: AppColors.border(context)),
                borderRadius: AppRadius.pillAll,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.success,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: AppBreakpoints.isDesktop(
                        MediaQuery.of(context).size.width,
                      )
                          ? 180
                          : 120,
                    ),
                    child: Text(
                      activeCompany?.name ?? 'Select Company',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: cs.onSurfaceVariant,
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildThemeMenu(BuildContext context) {
    final icon = switch (themeMode) {
      ThemeMode.light => Icons.light_mode_outlined,
      ThemeMode.dark => Icons.dark_mode_outlined,
      ThemeMode.system => Icons.brightness_auto_outlined,
    };

    return PopupMenuButton<ThemeMode>(
      tooltip: 'Theme mode',
      icon: Icon(icon, size: 21),
      onSelected: onSelectThemeMode,
      itemBuilder: (context) => const [
        PopupMenuItem(
          value: ThemeMode.light,
          child: Row(
            children: [
              Icon(Icons.light_mode_outlined, size: 18),
              SizedBox(width: 10),
              Text('Light'),
            ],
          ),
        ),
        PopupMenuItem(
          value: ThemeMode.dark,
          child: Row(
            children: [
              Icon(Icons.dark_mode_outlined, size: 18),
              SizedBox(width: 10),
              Text('Dark'),
            ],
          ),
        ),
        PopupMenuItem(
          value: ThemeMode.system,
          child: Row(
            children: [
              Icon(Icons.brightness_auto_outlined, size: 18),
              SizedBox(width: 10),
              Text('System'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildUserMenu(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final initial = (currentUser?.name.trim().isNotEmpty == true)
        ? currentUser!.name.trim()[0].toUpperCase()
        : 'U';

    return PopupMenuButton<String>(
      tooltip: 'Account menu',
      onSelected: (value) async {
        if (value == 'logout') {
          final confirmed = await AppDialogs.confirmLogout(context);
          if (confirmed) onLogout();
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        child: CircleAvatar(
          radius: 17,
          backgroundColor: cs.primary.withValues(alpha: 0.14),
          foregroundColor: cs.primary,
          child: Text(
            initial,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
        ),
      ),
      itemBuilder: (context) => [
        if (currentUser != null)
          PopupMenuItem<String>(
            enabled: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  currentUser!.name,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                Text(
                  currentUser!.email,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        const PopupMenuDivider(),
        const PopupMenuItem<String>(
          value: 'logout',
          child: Row(
            children: [
              Icon(Icons.logout_rounded, size: 18, color: AppColors.error),
              SizedBox(width: 10),
              Text(
                'Sign out',
                style: TextStyle(
                  color: AppColors.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
