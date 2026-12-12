import 'package:dockrent_app/ui/common/app_colors.dart';
import 'package:dockrent_app/ui/common/app_spacing.dart';
import 'package:dockrent_app/ui/views/company_selector/company_selector_viewmodel.dart';
import 'package:dockrent_app/ui/widgets/app_card.dart';
import 'package:dockrent_app/ui/widgets/app_dialogs.dart';
import 'package:dockrent_app/ui/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';

class CompanySelectorView extends StackedView<CompanySelectorViewModel> {
  const CompanySelectorView({super.key});

  @override
  Widget builder(
    BuildContext context,
    CompanySelectorViewModel viewModel,
    Widget? child,
  ) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Workspace'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border(context)),
        ),
        actions: [
          IconButton(
            onPressed: viewModel.isBusy ? null : viewModel.refreshCompanies,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh companies',
          ),
          TextButton.icon(
            onPressed: viewModel.isBusy
                ? null
                : () async {
                    final confirmed = await AppDialogs.confirmLogout(context);
                    if (confirmed) viewModel.logout();
                  },
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: const Text('Sign out'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (viewModel.userName.isNotEmpty) ...[
                    Text(
                      'Welcome, ${viewModel.userName}',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Choose a company workspace to continue',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (viewModel.errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.10),
                        borderRadius: AppRadius.mdAll,
                        border: Border.all(
                          color: AppColors.error.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        viewModel.errorMessage!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppColors.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Expanded(child: _buildBody(context, viewModel)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    CompanySelectorViewModel viewModel,
  ) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    if (viewModel.isBusy && viewModel.companies.isEmpty) {
      return const LoadingView(message: 'Loading workspaces...');
    }

    if (viewModel.companies.isEmpty) {
      return EmptyStateView(
        icon: Icons.business_outlined,
        title: 'No active companies assigned',
        message: 'Contact your administrator to get access to a company.',
        action: OutlinedButton.icon(
          onPressed: viewModel.isBusy ? null : viewModel.refreshCompanies,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Retry'),
        ),
      );
    }

    return ListView.separated(
      itemCount: viewModel.companies.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final membership = viewModel.companies[index];
        final company = membership.company;
        final isSelecting = viewModel.selectingCompanyId == company.id;

        return AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          onTap: viewModel.isBusy
              ? null
              : () => viewModel.selectCompany(company.id),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: 0.12),
                  borderRadius: AppRadius.mdAll,
                ),
                alignment: Alignment.center,
                child: Text(
                  company.name.isNotEmpty ? company.name[0].toUpperCase() : 'C',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: cs.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      company.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceSubtle(context),
                            borderRadius: AppRadius.pillAll,
                          ),
                          child: Text(
                            membership.role.name,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (company.gstNumber != null &&
                            company.gstNumber!.isNotEmpty)
                          Text(
                            'GST: ${company.gstNumber}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        if (company.planName != null ||
                            company.planExpiresAt != null)
                          Text(
                            _formatCompanyPlan(company),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: company.isPlanExpired
                                  ? AppColors.error
                                  : cs.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (isSelecting)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 16,
                  color: cs.onSurfaceVariant,
                ),
            ],
          ),
        );
      },
    );
  }

  String _formatCompanyPlan(dynamic company) {
    final plan = company.planName ?? 'Plan';
    final exp = company.planExpiresAt as DateTime?;
    if (exp == null) return plan;
    final d = exp.toLocal();
    final dateStr =
        '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
    if (company.isPlanExpired == true) {
      return '$plan • Expired ($dateStr)';
    }
    if (company.daysRemaining != null) {
      return '$plan • Expires $dateStr (${company.daysRemaining}d left)';
    }
    return '$plan • Expires $dateStr';
  }

  @override
  CompanySelectorViewModel viewModelBuilder(BuildContext context) =>
      CompanySelectorViewModel();

  @override
  void onViewModelReady(CompanySelectorViewModel viewModel) => viewModel.init();
}
