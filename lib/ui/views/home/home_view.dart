import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/widgets/app_shell.dart';
import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';

import 'home_viewmodel.dart';

class HomeView extends StackedView<HomeViewModel> {
  const HomeView({super.key});

  @override
  void onViewModelReady(HomeViewModel viewModel) {
    viewModel.init();
  }

  @override
  Widget builder(BuildContext context, HomeViewModel viewModel, Widget? child) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AppShell(
      activeKey: 'dashboard',
      title: 'Dashboard',
      onCompanyChanged: viewModel.loadExpenseSummary,
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'DockRent Dashboard',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
                textAlign: TextAlign.center,
              ),
              verticalSpaceMedium,
              FilledButton(
                onPressed: viewModel.incrementCounter,
                child: Text(viewModel.counterLabel),
              ),
              verticalSpaceMedium,
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  OutlinedButton(
                    onPressed: viewModel.showDialog,
                    child: const Text('Show Dialog'),
                  ),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colorScheme.primary,
                    ),
                    onPressed: viewModel.showBottomSheet,
                    child: const Text('Show Bottom Sheet'),
                  ),
                ],
              ),
              verticalSpaceMedium,
              _buildExpenseSummaryCard(context, viewModel),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExpenseSummaryCard(
    BuildContext context,
    HomeViewModel viewModel,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final summary = viewModel.expenseSummary;

    if (viewModel.isLoadingExpenseSummary && summary == null) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (viewModel.expenseSummaryError != null && summary == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  viewModel.expenseSummaryError!,
                  style: TextStyle(color: colorScheme.error),
                ),
              ),
              horizontalSpaceSmall,
              OutlinedButton(
                onPressed: viewModel.loadExpenseSummary,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (summary == null) {
      return const SizedBox.shrink();
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 680),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 20,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Expense Summary',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Refresh Expense Summary',
                    onPressed: viewModel.isLoadingExpenseSummary
                        ? null
                        : viewModel.loadExpenseSummary,
                    icon: const Icon(Icons.refresh, size: 18),
                  ),
                ],
              ),
              verticalSpaceSmall,
              Wrap(
                spacing: 20,
                runSpacing: 8,
                children: [
                  _DashboardMetric(
                    label: 'Current Month',
                    value: summary.formattedCurrentMonthTotal,
                  ),
                  _DashboardMetric(
                    label: 'Previous Month',
                    value: summary.formattedPreviousMonthTotal,
                  ),
                  _DashboardMetric(
                    label: 'Expenses',
                    value: '${summary.expenseCount}',
                  ),
                ],
              ),
              if (summary.categoryTotals.isNotEmpty) ...[
                verticalSpaceSmall,
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: summary.categoryTotals
                      .take(4)
                      .map(
                        (c) => Chip(
                          label: Text(
                            '${c.categoryName}: ${c.formattedTotalAmount}',
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  HomeViewModel viewModelBuilder(BuildContext context) => HomeViewModel();
}

class _DashboardMetric extends StatelessWidget {
  final String label;
  final String value;

  const _DashboardMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
