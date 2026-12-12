import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/views/settings/panels/appearance_settings_panel.dart';
import 'package:dockrent_app/ui/views/settings/panels/documents_settings_panel.dart';
import 'package:dockrent_app/ui/views/settings/panels/modules_settings_panel.dart';
import 'package:dockrent_app/ui/views/settings/panels/preferences_settings_panel.dart';
import 'package:dockrent_app/ui/views/settings/panels/profile_settings_panel.dart';
import 'package:dockrent_app/ui/views/settings/settings_viewmodel.dart';
import 'package:dockrent_app/ui/widgets/app_shell.dart';
import 'package:dockrent_app/ui/widgets/responsive_page_header.dart';
import 'package:dockrent_app/ui/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';

class SettingsView extends StackedView<SettingsViewModel> {
  final SettingsViewModel? viewModel;

  const SettingsView({super.key, this.viewModel});

  @override
  SettingsViewModel viewModelBuilder(BuildContext context) =>
      viewModel ?? SettingsViewModel();

  @override
  void onViewModelReady(SettingsViewModel viewModel) {
    viewModel.init();
  }

  @override
  Widget builder(
    BuildContext context,
    SettingsViewModel viewModel,
    Widget? child,
  ) {
    return _SettingsBody(vm: viewModel);
  }
}

class _SettingsBody extends StatefulWidget {
  final SettingsViewModel vm;

  const _SettingsBody({required this.vm});

  @override
  State<_SettingsBody> createState() => _SettingsBodyState();
}

class _SettingsBodyState extends State<_SettingsBody> {
  bool _mobileInDetail = false;

  @override
  Widget build(BuildContext context) {
    final vm = widget.vm;
    final visibleSections = vm.appearanceOnlyMode
        ? const [SettingsSection.appearance]
        : SettingsSection.values;

    return AppShell(
      activeKey: 'settings',
      title: 'Settings',
      onCompanyChanged: vm.onCompanyChanged,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final isMobile = AppBreakpoints.isMobile(w);
          final isDesktop = AppBreakpoints.isDesktop(w);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: ResponsivePageHeader(
                  title: isMobile && _mobileInDetail
                      ? vm.section.label
                      : 'Settings',
                  subtitle: vm.appearanceOnlyMode
                      ? 'Company-wide appearance'
                      : 'Company profile, preferences, appearance, documents, and modules',
                  actions: [
                    if (isMobile && _mobileInDetail && !vm.appearanceOnlyMode)
                      OutlinedButton.icon(
                        onPressed: () =>
                            setState(() => _mobileInDetail = false),
                        icon: const Icon(Icons.arrow_back, size: 18),
                        label: const Text('Sections'),
                      ),
                    IconButton(
                      tooltip: 'Refresh',
                      onPressed: vm.loadAll,
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (vm.isLoading)
                const Expanded(
                  child: LoadingView(message: 'Loading settings...'),
                )
              else if (vm.errorMessage != null &&
                  vm.profile.id == 0 &&
                  !vm.appearanceOnlyMode)
                Expanded(
                  child: ErrorStateView(
                    message: vm.errorMessage!,
                    onRetry: vm.loadAll,
                  ),
                )
              else if (isMobile && !_mobileInDetail && !vm.appearanceOnlyMode)
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: visibleSections.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final sec = visibleSections[i];
                      return Card(
                        elevation: 0,
                        child: ListTile(
                          leading: Icon(sec.icon),
                          title: Text(sec.label),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {
                            vm.selectSection(sec);
                            setState(() => _mobileInDetail = true);
                          },
                        ),
                      );
                    },
                  ),
                )
              else if (!isDesktop) ...[
                if (!isMobile && visibleSections.length > 1) ...[
                  SizedBox(
                    height: 44,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      scrollDirection: Axis.horizontal,
                      itemCount: visibleSections.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, i) {
                        final sec = visibleSections[i];
                        return ChoiceChip(
                          avatar: Icon(sec.icon, size: 16),
                          label: Text(sec.label),
                          selected: vm.section == sec,
                          onSelected: (_) => vm.selectSection(sec),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    child: _contentPanel(context, vm),
                  ),
                ),
              ] else
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 230,
                        child: ListView(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          children: visibleSections.map((sec) {
                            final selected = vm.section == sec;
                            final cs = Theme.of(context).colorScheme;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: ListTile(
                                dense: true,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                selected: selected,
                                selectedTileColor:
                                    cs.primaryContainer.withValues(alpha: 0.5),
                                leading: Icon(sec.icon, size: 18),
                                title: Text(
                                  sec.label,
                                  style: TextStyle(
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                                onTap: () => vm.selectSection(sec),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const VerticalDivider(width: 1),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                          child: _contentPanel(context, vm),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _contentPanel(BuildContext context, SettingsViewModel vm) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (vm.successMessage != null)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: cs.primaryContainer.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: Text(
              vm.successMessage!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: cs.onPrimaryContainer,
                  ),
            ),
          ),
        if (vm.errorMessage != null)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: cs.errorContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              vm.errorMessage!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: cs.onErrorContainer,
                  ),
            ),
          ),
        switch (vm.section) {
          SettingsSection.profile => ProfileSettingsPanel(vm: vm),
          SettingsSection.preferences => PreferencesSettingsPanel(vm: vm),
          SettingsSection.appearance => AppearanceSettingsPanel(vm: vm),
          SettingsSection.documents => DocumentsSettingsPanel(vm: vm),
          SettingsSection.modules => ModulesSettingsPanel(vm: vm),
        },
      ],
    );
  }
}
