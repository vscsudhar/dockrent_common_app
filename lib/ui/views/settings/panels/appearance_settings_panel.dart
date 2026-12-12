import 'package:dockrent_app/ui/common/app_theme.dart';
import 'package:dockrent_app/ui/views/settings/settings_viewmodel.dart';
import 'package:flutter/material.dart';

class AppearanceSettingsPanel extends StatelessWidget {
  final SettingsViewModel vm;

  const AppearanceSettingsPanel({super.key, required this.vm});

  static const _colorPresets = [
    '#1E40AF',
    '#0F766E',
    '#7C3AED',
    '#B45309',
    '#BE123C',
    '#0F172A',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final a = vm.appearance;
    final editable = vm.canEdit && !vm.isSaving;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!vm.canEdit)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cs.secondaryContainer.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: Text(
              'Company-wide appearance settings are managed by an administrator and apply to all company members.',
              style: theme.textTheme.bodySmall,
            ),
          ),
        if (vm.isPreviewingAppearance)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: cs.tertiaryContainer.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: Row(
              children: [
                Icon(Icons.visibility_outlined,
                    size: 18, color: cs.onTertiaryContainer),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Live preview active. Save to persist for all company members, or cancel to restore.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: cs.onTertiaryContainer,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: vm.cancelAppearancePreview,
                  child: const Text('Cancel Preview'),
                ),
              ],
            ),
          ),
        Text(
          'Theme Mode',
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final mode in const ['light', 'dark', 'system'])
              ChoiceChip(
                label: Text(mode[0].toUpperCase() + mode.substring(1)),
                selected: a.themeMode == mode,
                onSelected: editable
                    ? (_) => vm.updateDraftAppearance(
                          a.copyWith(themeMode: mode),
                        )
                    : null,
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          'Primary Color',
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _colorPresets.map((hex) {
            final selected = a.primaryColor.toUpperCase() == hex.toUpperCase();
            return InkWell(
              onTap: editable
                  ? () => vm.updateDraftAppearance(
                        a.copyWith(primaryColor: hex),
                      )
                  : null,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppTheme.parseHexColor(hex),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? cs.onSurface : cs.outlineVariant,
                    width: selected ? 3 : 1,
                  ),
                ),
                child: selected
                    ? Icon(Icons.check, size: 16, color: cs.onPrimary)
                    : null,
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        Text(
          'Secondary Color',
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _colorPresets.map((hex) {
            final selected =
                a.secondaryColor.toUpperCase() == hex.toUpperCase();
            return InkWell(
              onTap: editable
                  ? () => vm.updateDraftAppearance(
                        a.copyWith(secondaryColor: hex),
                      )
                  : null,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppTheme.parseHexColor(hex),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? cs.onSurface : cs.outlineVariant,
                    width: selected ? 3 : 1,
                  ),
                ),
                child: selected
                    ? Icon(Icons.check, size: 16, color: cs.onPrimary)
                    : null,
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final cols = w >= 640 ? 2 : 1;
            const spacing = 12.0;
            final itemWidth = (w - (spacing * (cols - 1))) / cols;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                SizedBox(
                  width: itemWidth,
                  child: DropdownButtonFormField<String>(
                    initialValue: const [
                      'expanded',
                      'collapsed',
                      'dark',
                      'light',
                    ].contains(a.sidebarStyle)
                        ? a.sidebarStyle
                        : 'light',
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'Sidebar Style',
                      errorText: vm.fieldError('sidebar_style'),
                    ),
                    items: const ['light', 'dark', 'expanded', 'collapsed']
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: editable
                        ? (v) {
                            if (v != null) {
                              vm.updateDraftAppearance(
                                a.copyWith(sidebarStyle: v),
                              );
                            }
                          }
                        : null,
                  ),
                ),
                SizedBox(
                  width: itemWidth,
                  child: DropdownButtonFormField<String>(
                    initialValue: const [
                      'compact',
                      'normal',
                      'comfortable',
                    ].contains(a.fontScale)
                        ? a.fontScale
                        : 'normal',
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'Font Scale',
                      errorText: vm.fieldError('font_scale'),
                    ),
                    items: const ['compact', 'normal', 'comfortable']
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: editable
                        ? (v) {
                            if (v != null) {
                              vm.updateDraftAppearance(
                                a.copyWith(fontScale: v),
                              );
                            }
                          }
                        : null,
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Text('Border Radius: ${a.borderRadius}px'),
            Expanded(
              child: Slider(
                value: a.borderRadius.clamp(4, 20).toDouble(),
                min: 4,
                max: 20,
                divisions: 16,
                label: '${a.borderRadius}px',
                onChanged: editable
                    ? (v) => vm.updateDraftAppearance(
                          a.copyWith(borderRadius: v.round()),
                        )
                    : null,
              ),
            ),
          ],
        ),
        if (vm.canEdit) ...[
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 10,
            runSpacing: 8,
            children: [
              if (vm.isPreviewingAppearance)
                OutlinedButton(
                  onPressed: vm.cancelAppearancePreview,
                  child: const Text('Cancel Preview'),
                ),
              FilledButton.icon(
                onPressed: vm.isSaving ? null : vm.saveAppearance,
                icon: vm.isSaving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(vm.isSaving ? 'Saving...' : 'Save Appearance'),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
