import 'package:dockrent_app/ui/views/reports/models/report_models.dart';
import 'package:dockrent_app/ui/views/reports/reports_viewmodel.dart';
import 'package:dockrent_app/ui/views/reports/widgets/report_common_widgets.dart';
import 'package:dockrent_app/ui/widgets/state_views.dart';
import 'package:flutter/material.dart';

class InventoryReportPanel extends StatelessWidget {
  final ReportsViewModel vm;

  const InventoryReportPanel({super.key, required this.vm});

  @override
  Widget build(BuildContext context) {
    final cfg = _filterConfig();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _subTabs(),
        if (vm.subTabIndex != 0) ...[
          const SizedBox(height: 12),
          ReportFilterBar(
            filter: vm.filter,
            config: cfg,
            onApply: vm.applyFilter,
            onClear: vm.clearFilter,
          ),
        ],
        const SizedBox(height: 16),
        if (vm.isLoading)
          const LoadingView(message: 'Loading inventory report...')
        else if (vm.errorMessage != null)
          ErrorStateView(
            message: vm.errorMessage!,
            onRetry: vm.loadCurrentReport,
          )
        else
          _body(),
      ],
    );
  }

  Widget _subTabs() {
    const labels = [
      'Summary',
      'Current Stock',
      'Valuation',
      'Movements',
      'Low / Out of Stock',
      'Adjustments',
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(
          labels.length,
          (i) => Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(labels[i]),
              selected: vm.subTabIndex == i,
              onSelected: (_) => vm.selectSubTab(i),
            ),
          ),
        ),
      ),
    );
  }

  ReportFilterConfig _filterConfig() {
    switch (vm.subTabIndex) {
      case 1:
      case 2:
        return ReportFilterConfig(
          showSearch: true,
          searchHint: 'Product or code...',
          productOptions: vm.productOptions,
          categoryOptions: vm.categoryOptions,
        );
      case 3:
        return ReportFilterConfig(
          showDateRange: true,
          showSearch: true,
          searchHint: 'Product, code, or notes...',
          productOptions: vm.productOptions,
          movementTypeOptions: const [
            ReportOptionItem(value: 'opening', label: 'Opening'),
            ReportOptionItem(value: 'purchase_in', label: 'Purchase In'),
            ReportOptionItem(value: 'sale_out', label: 'Sale Out'),
            ReportOptionItem(
                value: 'sales_return_in', label: 'Sales Return In'),
            ReportOptionItem(
                value: 'purchase_return_out', label: 'Purchase Return Out'),
            ReportOptionItem(
                value: 'challan_out', label: 'Delivery Challan Out'),
            ReportOptionItem(value: 'adjustment_in', label: 'Adjustment In'),
            ReportOptionItem(value: 'adjustment_out', label: 'Adjustment Out'),
          ],
        );
      case 4:
        return ReportFilterConfig(
          showSearch: true,
          searchHint: 'Product or code...',
          productOptions: vm.productOptions,
          categoryOptions: vm.categoryOptions,
          statusOptions: const [
            ReportOptionItem(value: 'low_stock', label: 'Low Stock'),
            ReportOptionItem(value: 'out_of_stock', label: 'Out of Stock'),
          ],
        );
      case 5:
        return const ReportFilterConfig(
          showDateRange: true,
          showSearch: true,
          searchHint: 'Adjustment # or reason...',
          statusOptions: [
            ReportOptionItem(value: 'draft', label: 'Draft'),
            ReportOptionItem(value: 'posted', label: 'Posted'),
            ReportOptionItem(value: 'cancelled', label: 'Cancelled'),
          ],
        );
      default:
        return const ReportFilterConfig();
    }
  }

  Widget _body() {
    switch (vm.subTabIndex) {
      case 0:
        final s = vm.inventorySummary;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const ReportNoticeBanner(
              message:
                  'Stock valuation uses current product purchase_price (not historical FIFO or weighted average).',
            ),
            const SizedBox(height: 12),
            ReportMetricGrid(
              cards: [
                ReportMetricCard(
                  label: 'Tracked Products',
                  value: '${s.totalTrackedProducts}',
                ),
                ReportMetricCard(
                  label: 'Total Stock Qty',
                  value: s.totalStockQuantity,
                ),
                ReportMetricCard(
                  label: 'Low Stock',
                  value: '${s.lowStockCount}',
                ),
                ReportMetricCard(
                  label: 'Out of Stock',
                  value: '${s.outOfStockCount}',
                ),
                ReportMetricCard(
                  label: 'Inventory Valuation',
                  value: formatInr(s.inventoryValuation),
                  subtitle: 'Basis: Current product purchase price',
                ),
                ReportMetricCard(
                  label: 'Missing Cost Basis',
                  value: '${s.productsWithoutCostBasisCount}',
                  subtitle: 'Positive stock without purchase price',
                ),
              ],
            ),
          ],
        );
      case 1:
        return _stockTable(vm.inventoryStock);
      case 2:
        final val = vm.inventoryValuation;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ReportNoticeBanner(
              message: val.note.isNotEmpty
                  ? val.note
                  : 'Valuation uses current product purchase_price (not FIFO or weighted average). Products without cost basis display Cost unavailable.',
              isWarning: val.productsWithoutCostBasisCount > 0,
            ),
            const SizedBox(height: 12),
            ReportMetricGrid(
              cards: [
                ReportMetricCard(
                  label: 'Total Valuation (Current Purchase Price)',
                  value: formatInr(val.totalValuation),
                ),
                ReportMetricCard(
                  label: 'Products With Cost Unavailable',
                  value: '${val.productsWithoutCostBasisCount}',
                ),
              ],
            ),
            const SizedBox(height: 12),
            _stockTable(
              ReportPage(records: val.records, meta: val.meta),
            ),
          ],
        );
      case 3:
        final page = vm.inventoryMovements;
        if (page == null || page.records.isEmpty) {
          return const EmptyStateView(title: 'No stock movements found');
        }
        return Column(
          children: [
            ReportResponsiveTable(
              columns: const [
                ReportTableColumn('Product'),
                ReportTableColumn('Type'),
                ReportTableColumn('Reference'),
                ReportTableColumn('In', numeric: true),
                ReportTableColumn('Out', numeric: true),
                ReportTableColumn('Balance', numeric: true),
                ReportTableColumn('Unit Cost', numeric: true),
              ],
              rows: page.records
                  .map(
                    (r) => [
                      Text('${r.productName} (${r.productCode})'),
                      ReportStatusChip(status: r.movementType),
                      Text(
                        r.referenceType != null
                            ? '${r.referenceType} #${r.referenceId ?? ''}'
                            : '-',
                      ),
                      Text(r.quantityIn),
                      Text(r.quantityOut),
                      Text(r.balanceAfter),
                      Text(formatInr(r.unitCost)),
                    ],
                  )
                  .toList(),
              mobileCardBuilder: (_, i) {
                final r = page.records[i];
                return ReportMobileRecordCard(
                  title: r.productName,
                  subtitle: '${r.productCode} • ${r.createdAt}',
                  trailing: ReportStatusChip(status: r.movementType),
                  fields: [
                    MapEntry('In', r.quantityIn),
                    MapEntry('Out', r.quantityOut),
                    MapEntry('Balance', r.balanceAfter),
                    MapEntry(
                      'Ref',
                      r.referenceType != null
                          ? '${r.referenceType} #${r.referenceId ?? ''}'
                          : '-',
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            ReportPaginationBar(meta: page.meta, onPageChanged: vm.changePage),
          ],
        );
      case 4:
        return _stockTable(vm.inventoryLowStock);
      case 5:
        final page = vm.inventoryAdjustments;
        if (page == null || page.records.isEmpty) {
          return const EmptyStateView(title: 'No stock adjustments found');
        }
        return Column(
          children: [
            ReportResponsiveTable(
              columns: const [
                ReportTableColumn('Adjustment #'),
                ReportTableColumn('Date'),
                ReportTableColumn('Type'),
                ReportTableColumn('Status'),
                ReportTableColumn('Reason'),
              ],
              rows: page.records
                  .map(
                    (r) => [
                      Text(r.adjustmentNumber),
                      Text(r.adjustmentDate),
                      Text(r.adjustmentType),
                      ReportStatusChip(status: r.status),
                      Text(r.reason ?? '-'),
                    ],
                  )
                  .toList(),
              mobileCardBuilder: (_, i) {
                final r = page.records[i];
                return ReportMobileRecordCard(
                  title: r.adjustmentNumber,
                  subtitle: '${r.adjustmentDate} • ${r.adjustmentType}',
                  trailing: ReportStatusChip(status: r.status),
                  fields: [
                    MapEntry('Reason', r.reason ?? '-'),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            ReportPaginationBar(meta: page.meta, onPageChanged: vm.changePage),
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _stockTable(ReportPage<InventoryStockRow>? page) {
    if (page == null || page.records.isEmpty) {
      return const EmptyStateView(title: 'No inventory records found');
    }
    return Column(
      children: [
        ReportResponsiveTable(
          columns: const [
            ReportTableColumn('Code'),
            ReportTableColumn('Product'),
            ReportTableColumn('Available', numeric: true),
            ReportTableColumn('Min Stock', numeric: true),
            ReportTableColumn('Status'),
            ReportTableColumn('Cost Basis', numeric: true),
            ReportTableColumn('Stock Value', numeric: true),
          ],
          rows: page.records
              .map(
                (r) => [
                  Text(r.productCode),
                  Text(r.name),
                  Text('${r.currentStock} ${r.unitName ?? ''}'.trim()),
                  Text(r.minimumStock),
                  ReportStatusChip(status: r.stockStatus),
                  Text(
                    r.hasCostBasis
                        ? formatInr(r.purchasePrice)
                        : 'Cost unavailable',
                  ),
                  Text(
                    r.hasCostBasis && r.stockValue != null
                        ? formatInr(r.stockValue)
                        : 'Cost unavailable',
                  ),
                ],
              )
              .toList(),
          mobileCardBuilder: (_, i) {
            final r = page.records[i];
            final costLabel = r.hasCostBasis
                ? formatInr(r.purchasePrice)
                : 'Cost unavailable';
            final valueLabel = r.hasCostBasis && r.stockValue != null
                ? formatInr(r.stockValue)
                : 'Cost unavailable';
            return ReportMobileRecordCard(
              title: r.name,
              subtitle: r.productCode,
              trailing: ReportStatusChip(status: r.stockStatus),
              fields: [
                MapEntry('Available', r.currentStock),
                MapEntry('Min Stock', r.minimumStock),
                MapEntry('Cost Basis', costLabel),
                MapEntry('Stock Value', valueLabel),
              ],
            );
          },
        ),
        const SizedBox(height: 8),
        ReportPaginationBar(meta: page.meta, onPageChanged: vm.changePage),
      ],
    );
  }
}
