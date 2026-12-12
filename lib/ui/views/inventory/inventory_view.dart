import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/inventory/inventory_adjustment_form_view.dart';
import 'package:dockrent_app/ui/views/inventory/inventory_adjustments_view.dart';
import 'package:dockrent_app/ui/views/inventory/inventory_movements_view.dart';
import 'package:dockrent_app/ui/views/inventory/inventory_product_detail_view.dart';
import 'package:dockrent_app/ui/views/inventory/inventory_stock_view.dart';
import 'package:dockrent_app/ui/views/inventory/inventory_viewmodel.dart';
import 'package:dockrent_app/ui/widgets/app_shell.dart';
import 'package:dockrent_app/ui/widgets/responsive_page_header.dart';
import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';

class InventoryView extends StatefulWidget {
  const InventoryView({super.key});

  @override
  State<InventoryView> createState() => _InventoryViewState();
}

class _InventoryViewState extends State<InventoryView> {
  final _stockSearchController = TextEditingController();
  final _movementSearchController = TextEditingController();
  final _adjustmentSearchController = TextEditingController();

  @override
  void dispose() {
    _stockSearchController.dispose();
    _movementSearchController.dispose();
    _adjustmentSearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ViewModelBuilder<InventoryViewModel>.reactive(
      viewModelBuilder: () => InventoryViewModel(),
      onViewModelReady: (vm) => vm.init(),
      builder: (context, viewModel, _) {
        Future<void> openAdjustmentForm() async {
          final products = await viewModel.fetchTrackedProductsForAdjustment();
          if (!context.mounted) return;
          if (products.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'No tracked inventory products available for adjustment.',
                ),
              ),
            );
            return;
          }

          final saved = await InventoryAdjustmentFormView.show(
            context,
            trackedProducts: products,
            onSave: viewModel.createAdjustment,
          );
          if (saved && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Stock adjustment saved.')),
            );
          }
        }

        return AppShell(
          activeKey: 'inventory_management',
          title: 'Inventory',
          onCompanyChanged: () async {
            _stockSearchController.clear();
            _movementSearchController.clear();
            _adjustmentSearchController.clear();
            await viewModel.onCompanyChanged();
          },
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Inventory Management',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                verticalSpaceTiny,
                ResponsivePageHeader(
                  title: 'Inventory',
                  subtitle:
                      'Track stock levels, ledger movements, and adjustments',
                  actions: [
                    FilledButton.icon(
                      onPressed:
                          viewModel.isMutating ? null : openAdjustmentForm,
                      icon: const Icon(Icons.tune),
                      label: const Text('New Adjustment'),
                    ),
                  ],
                ),
                verticalSpaceMedium,
                _buildSummarySection(context, viewModel),
                verticalSpaceMedium,
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment<int>(
                      value: 0,
                      label: Text('Stock'),
                      icon: Icon(Icons.inventory_2_outlined),
                    ),
                    ButtonSegment<int>(
                      value: 1,
                      label: Text('Movements'),
                      icon: Icon(Icons.swap_horiz),
                    ),
                    ButtonSegment<int>(
                      value: 2,
                      label: Text('Adjustments'),
                      icon: Icon(Icons.edit_note),
                    ),
                  ],
                  selected: {viewModel.activeTabIndex},
                  onSelectionChanged: (selection) {
                    if (selection.isNotEmpty) {
                      viewModel.setActiveTab(selection.first);
                    }
                  },
                ),
                verticalSpaceMedium,
                if (viewModel.activeTabIndex == 0)
                  InventoryStockView(
                    viewModel: viewModel,
                    searchController: _stockSearchController,
                    onOpenDetail: (item) => InventoryProductDetailView.show(
                      context,
                      productId: item.id,
                      onLoad: viewModel.fetchProductDetail,
                    ),
                  )
                else if (viewModel.activeTabIndex == 1)
                  InventoryMovementsView(
                    viewModel: viewModel,
                    searchController: _movementSearchController,
                  )
                else
                  InventoryAdjustmentsView(
                    viewModel: viewModel,
                    searchController: _adjustmentSearchController,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSummarySection(
    BuildContext context,
    InventoryViewModel viewModel,
  ) {
    final summary = viewModel.summary;
    final colorScheme = Theme.of(context).colorScheme;

    if (viewModel.summaryError != null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  viewModel.summaryError!,
                  style: TextStyle(color: colorScheme.error),
                ),
              ),
              OutlinedButton(
                onPressed: viewModel.loadSummary,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final cards = <Widget>[
      _SummaryCard(
        label: 'Tracked Products',
        value: '${summary.totalTrackedProducts}',
        icon: Icons.inventory_2_outlined,
      ),
      _SummaryCard(
        label: 'Total Stock Qty',
        value: summary.formattedTotalStockQuantity,
        icon: Icons.layers_outlined,
      ),
      _SummaryCard(
        label: 'Low Stock',
        value: '${summary.lowStockCount}',
        icon: Icons.warning_amber_outlined,
        isWarning: summary.lowStockCount > 0,
      ),
      _SummaryCard(
        label: 'Out of Stock',
        value: '${summary.outOfStockCount}',
        icon: Icons.error_outline,
        isError: summary.outOfStockCount > 0,
      ),
      if (summary.formattedInventoryValuation != null)
        _SummaryCard(
          label: 'Valuation',
          value: summary.formattedInventoryValuation!,
          icon: Icons.account_balance_wallet_outlined,
        ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = AppBreakpoints.isMobile(width)
            ? 2
            : AppBreakpoints.isTablet(width)
                ? 3
                : cards.length;
        const spacing = 12.0;
        final cardWidth = (width - (spacing * (columns - 1))) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children:
              cards.map((c) => SizedBox(width: cardWidth, child: c)).toList(),
        );
      },
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool isWarning;
  final bool isError;

  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    this.isWarning = false,
    this.isError = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final accent = isError
        ? colorScheme.error
        : isWarning
            ? colorScheme.tertiary
            : colorScheme.primary;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: accent),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            verticalSpaceSmall,
            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
