import 'package:dockrent_app/ui/views/settings/settings_viewmodel.dart';
import 'package:dockrent_app/ui/widgets/state_views.dart';
import 'package:flutter/material.dart';

class ModulesSettingsPanel extends StatelessWidget {
  final SettingsViewModel vm;

  const ModulesSettingsPanel({super.key, required this.vm});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final editable = vm.canEdit && !vm.isSaving;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: cs.secondaryContainer.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: cs.outlineVariant),
          ),
          child: Text(
            'Module availability is controlled by platform entitlement. Only modules assigned to this company can be toggled, and Settings cannot be disabled.',
            style: theme.textTheme.bodySmall,
          ),
        ),
        const SizedBox(height: 12),
        if (vm.modules.isEmpty)
          const EmptyStateView(title: 'No assigned modules found')
        else
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: cs.outlineVariant),
            ),
            child: Column(
              children: vm.modules.map((m) {
                final canToggle = editable &&
                    m.isPlatformActive &&
                    (m.canDisable || !m.isEnabled);
                return SwitchListTile(
                  title: Text(m.name),
                  subtitle: Text(
                    !m.isPlatformActive
                        ? 'Inactive at platform level'
                        : !m.canDisable
                            ? 'Required system module (${m.slug})'
                            : m.slug,
                  ),
                  value: m.isEnabled,
                  onChanged:
                      canToggle ? (val) => vm.toggleModule(m.slug, val) : null,
                );
              }).toList(),
            ),
          ),
        if (vm.canEdit && vm.modules.isNotEmpty) ...[
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: vm.isSaving ? null : vm.saveModules,
              icon: vm.isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(vm.isSaving ? 'Saving...' : 'Save Modules'),
            ),
          ),
        ],
      ],
    );
  }
}
