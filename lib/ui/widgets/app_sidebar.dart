import 'package:dockrent_app/core/navigation/app_navigation.dart';
import 'package:dockrent_app/ui/common/app_colors.dart';
import 'package:dockrent_app/ui/common/app_spacing.dart';
import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:flutter/material.dart';

class AppSidebar extends StatelessWidget {
  final String activeKey;
  final bool isCollapsed;
  final bool isMastersExpanded;
  final bool isDrawer;
  final String? companyLogoUrl;
  final String? companyName;
  final VoidCallback? onToggleCollapse;
  final VoidCallback onToggleMasters;
  final ValueChanged<AppNavItem> onSelectItem;

  const AppSidebar({
    super.key,
    required this.activeKey,
    required this.isCollapsed,
    required this.isMastersExpanded,
    required this.onToggleMasters,
    required this.onSelectItem,
    this.isDrawer = false,
    this.companyLogoUrl,
    this.companyName,
    this.onToggleCollapse,
  });

  @override
  Widget build(BuildContext context) {
    final width = isDrawer
        ? 268.0
        : (isCollapsed
            ? AppBreakpoints.sidebarCollapsedWidth
            : AppBreakpoints.sidebarExpandedWidth);

    return Material(
      color: AppColors.surface(context),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        width: width,
        decoration: BoxDecoration(
          border: Border(
            right: BorderSide(color: AppColors.border(context)),
          ),
        ),
        child: Column(
          children: [
            _buildHeader(context),
            Divider(height: 1, color: AppColors.border(context)),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 10,
                ),
                children: AppNavigation.primaryItems
                    .map((item) => _buildItem(context, item))
                    .toList(),
              ),
            ),
            Divider(height: 1, color: AppColors.border(context)),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: AppNavigation.footerItems
                    .map((item) => _buildItem(context, item))
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return SizedBox(
      height: kToolbarHeight + 4,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: isCollapsed ? 8 : 14),
        child: Row(
          mainAxisAlignment: isCollapsed
              ? MainAxisAlignment.center
              : MainAxisAlignment.spaceBetween,
          children: [
            if (!isCollapsed)
              Expanded(
                child: Row(
                  children: [
                    _buildBrandLogo(cs),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (companyName != null &&
                                    companyName!.trim().isNotEmpty)
                                ? companyName!
                                : 'DockRent',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.2,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'Workspace',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            if (onToggleCollapse != null && !isDrawer)
              IconButton(
                onPressed: onToggleCollapse,
                tooltip: isCollapsed ? 'Expand sidebar' : 'Collapse sidebar',
                icon: Icon(
                  isCollapsed
                      ? Icons.keyboard_double_arrow_right_rounded
                      : Icons.keyboard_double_arrow_left_rounded,
                  size: 20,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBrandLogo(ColorScheme colorScheme) {
    final url = companyLogoUrl?.trim();
    if (url != null && url.isNotEmpty && url.startsWith('http')) {
      return ClipRRect(
        borderRadius: AppRadius.smAll,
        child: Image.network(
          url,
          key: ValueKey(url),
          width: 34,
          height: 34,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _fallbackLogo(colorScheme),
        ),
      );
    }
    return _fallbackLogo(colorScheme);
  }

  Widget _fallbackLogo(ColorScheme cs) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [cs.primary, cs.primary.withValues(alpha: 0.78)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: AppRadius.smAll,
      ),
      child:
          const Icon(Icons.storefront_rounded, color: Colors.white, size: 19),
    );
  }

  Widget _buildItem(BuildContext context, AppNavItem item) {
    if (item.hasChildren) {
      return _buildExpandableGroup(context, item);
    }

    return _NavTile(
      icon: item.icon,
      label: item.label,
      isActive: activeKey == item.key,
      isCollapsed: isCollapsed && !isDrawer,
      onTap: () => onSelectItem(item),
    );
  }

  Widget _buildExpandableGroup(BuildContext context, AppNavItem item) {
    final isChildActive =
        item.children.any((child) => child.key == activeKey) ||
            activeKey == item.key;

    if (isCollapsed && !isDrawer) {
      return PopupMenuButton<AppNavItem>(
        tooltip: item.label,
        onSelected: onSelectItem,
        itemBuilder: (context) => item.children
            .map(
              (child) => PopupMenuItem<AppNavItem>(
                value: child,
                child: Row(
                  children: [
                    Icon(child.icon, size: 18),
                    const SizedBox(width: 10),
                    Text(child.label),
                  ],
                ),
              ),
            )
            .toList(),
        child: _NavTile(
          icon: item.icon,
          label: item.label,
          isActive: isChildActive,
          isCollapsed: true,
          onTap: null,
        ),
      );
    }

    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          borderRadius: AppRadius.mdAll,
          onTap: onToggleMasters,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: isChildActive && !isMastersExpanded
                  ? cs.primary.withValues(alpha: 0.10)
                  : Colors.transparent,
              borderRadius: AppRadius.mdAll,
            ),
            child: Row(
              children: [
                Icon(
                  item.icon,
                  size: 19,
                  color: isChildActive ? cs.primary : cs.onSurfaceVariant,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item.label,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight:
                          isChildActive ? FontWeight.w700 : FontWeight.w500,
                      color: isChildActive ? cs.primary : cs.onSurface,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                AnimatedRotation(
                  duration: const Duration(milliseconds: 160),
                  turns: isMastersExpanded ? 0.5 : 0,
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        AnimatedCrossFade(
          duration: const Duration(milliseconds: 160),
          crossFadeState: isMastersExpanded
              ? CrossFadeState.showFirst
              : CrossFadeState.showSecond,
          firstChild: Padding(
            padding: const EdgeInsets.only(left: 14, top: 2),
            child: Container(
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(color: AppColors.border(context)),
                ),
              ),
              padding: const EdgeInsets.only(left: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: item.children
                    .map(
                      (child) => _NavTile(
                        icon: child.icon,
                        label: child.label,
                        isActive: activeKey == child.key,
                        isCollapsed: false,
                        onTap: () => onSelectItem(child),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
          secondChild: const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _NavTile extends StatefulWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final bool isCollapsed;
  final VoidCallback? onTap;

  const _NavTile({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.isCollapsed,
    required this.onTap,
  });

  @override
  State<_NavTile> createState() => _NavTileState();
}

class _NavTileState extends State<_NavTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final bgColor = widget.isActive
        ? cs.primary.withValues(alpha: 0.12)
        : (_hovered
            ? AppColors.surfaceSubtle(context).withValues(alpha: 0.8)
            : Colors.transparent);

    final fgColor = widget.isActive ? cs.primary : cs.onSurface;
    final iconColor = widget.isActive ? cs.primary : cs.onSurfaceVariant;

    final content = AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      margin: const EdgeInsets.symmetric(vertical: 2),
      padding: EdgeInsets.symmetric(
        horizontal: widget.isCollapsed ? 0 : 12,
        vertical: 10,
      ),
      constraints: const BoxConstraints(minHeight: 42),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: AppRadius.mdAll,
      ),
      child: Row(
        mainAxisAlignment: widget.isCollapsed
            ? MainAxisAlignment.center
            : MainAxisAlignment.start,
        children: [
          if (!widget.isCollapsed && widget.isActive)
            Container(
              width: 3,
              height: 18,
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: cs.primary,
                borderRadius: AppRadius.pillAll,
              ),
            ),
          Icon(widget.icon, size: 19, color: iconColor),
          if (!widget.isCollapsed) ...[
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight:
                      widget.isActive ? FontWeight.w700 : FontWeight.w500,
                  color: fgColor,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ],
      ),
    );

    final interactive = widget.onTap != null
        ? MouseRegion(
            cursor: SystemMouseCursors.click,
            onEnter: (_) => setState(() => _hovered = true),
            onExit: (_) => setState(() => _hovered = false),
            child: InkWell(
              borderRadius: AppRadius.mdAll,
              onTap: widget.onTap,
              child: content,
            ),
          )
        : content;

    if (widget.isCollapsed) {
      return Tooltip(message: widget.label, child: interactive);
    }

    return interactive;
  }
}
