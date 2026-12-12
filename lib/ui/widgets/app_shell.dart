import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/widgets/app_shell_viewmodel.dart';
import 'package:dockrent_app/ui/widgets/app_sidebar.dart';
import 'package:dockrent_app/ui/widgets/app_toast.dart';
import 'package:dockrent_app/ui/widgets/app_top_bar.dart';
import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';

class AppShell extends StatelessWidget {
  final String activeKey;
  final String title;
  final Widget child;
  final Future<void> Function()? onCompanyChanged;

  const AppShell({
    super.key,
    required this.activeKey,
    required this.title,
    required this.child,
    this.onCompanyChanged,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenType = AppBreakpoints.resolve(constraints.maxWidth);
        final isMobile = screenType == DeviceScreenType.mobile;
        final isTablet = screenType == DeviceScreenType.tablet;

        return ViewModelBuilder<AppShellViewModel>.reactive(
          viewModelBuilder: () => AppShellViewModel(
            activeKey: activeKey,
            initialCollapsed: isTablet,
          ),
          builder: (context, viewModel, _) {
            final scaffoldKey = GlobalKey<ScaffoldState>();

            Future<void> handleCompanySelect(int companyId) async {
              final ok = await viewModel.switchCompany(
                companyId,
                onCompanyChanged: onCompanyChanged,
              );
              if (!ok && viewModel.switchError != null && context.mounted) {
                AppToast.error(context, viewModel.switchError!);
              }
            }

            final mainArea = Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppBreakpoints.maxContentWidth,
                ),
                child: Padding(
                  padding: EdgeInsets.all(isMobile ? 12 : 24),
                  child: child,
                ),
              ),
            );

            return Scaffold(
              key: scaffoldKey,
              appBar: AppTopBar(
                title: title,
                isMobile: isMobile,
                activeCompany: viewModel.activeCompany,
                companies: viewModel.companies,
                isSwitchingCompany: viewModel.isSwitchingCompany,
                themeMode: viewModel.themeMode,
                currentUser: viewModel.currentUser,
                onMenuPressed: isMobile
                    ? () => scaffoldKey.currentState?.openDrawer()
                    : null,
                onSelectCompany: handleCompanySelect,
                onSelectThemeMode: viewModel.setThemeMode,
                onLogout: viewModel.logout,
              ),
              drawer: isMobile
                  ? Drawer(
                      child: SafeArea(
                        child: AppSidebar(
                          activeKey: activeKey,
                          isCollapsed: false,
                          isMastersExpanded: viewModel.isMastersExpanded,
                          isDrawer: true,
                          companyLogoUrl: viewModel.activeCompanyLogoUrl,
                          companyName: viewModel.activeCompany?.name,
                          onToggleMasters: viewModel.toggleMastersExpanded,
                          onSelectItem: (item) {
                            Navigator.of(context).pop();
                            viewModel.navigateTo(item);
                          },
                        ),
                      ),
                    )
                  : null,
              body: isMobile
                  ? mainArea
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppSidebar(
                          activeKey: activeKey,
                          isCollapsed: viewModel.isCollapsed,
                          isMastersExpanded: viewModel.isMastersExpanded,
                          companyLogoUrl: viewModel.activeCompanyLogoUrl,
                          companyName: viewModel.activeCompany?.name,
                          onToggleCollapse: viewModel.toggleSidebarCollapse,
                          onToggleMasters: viewModel.toggleMastersExpanded,
                          onSelectItem: viewModel.navigateTo,
                        ),
                        Expanded(child: mainArea),
                      ],
                    ),
            );
          },
        );
      },
    );
  }
}
