import 'package:dockrent_app/ui/views/reports/reports_viewmodel.dart';
import 'package:dockrent_app/ui/views/reports/widgets/report_common_widgets.dart';
import 'package:dockrent_app/ui/widgets/state_views.dart';
import 'package:flutter/material.dart';

class PurchaseReportPanel extends StatelessWidget {
  final ReportsViewModel vm;

  const PurchaseReportPanel({super.key, required this.vm});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _subTabs(),
        const SizedBox(height: 12),
        ReportFilterBar(
          filter: vm.filter,
          config: _filterConfig(),
          onApply: vm.applyFilter,
          onClear: vm.clearFilter,
        ),
        const SizedBox(height: 16),
        if (vm.isLoading)
          const LoadingView(message: 'Loading purchase report...')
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
      'Register',
      'By Vendor',
      'By Product',
      'Purchase Returns',
      'Tax Summary',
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
      case 0:
        return ReportFilterConfig(
          showDateRange: true,
          vendorOptions: vm.vendorOptions,
        );
      case 1:
        return ReportFilterConfig(
          showDateRange: true,
          showSearch: true,
          searchHint: 'Purchase # or vendor...',
          vendorOptions: vm.vendorOptions,
          statusOptions: const [
            ReportOptionItem(value: 'received', label: 'Received'),
            ReportOptionItem(value: 'draft', label: 'Draft'),
            ReportOptionItem(value: 'cancelled', label: 'Cancelled'),
          ],
          sortByOptions: const [
            ReportOptionItem(value: 'purchase_date', label: 'Date'),
            ReportOptionItem(value: 'purchase_number', label: 'Purchase #'),
            ReportOptionItem(value: 'grand_total', label: 'Grand Total'),
          ],
        );
      case 2:
        return ReportFilterConfig(
          showDateRange: true,
          showSearch: true,
          searchHint: 'Vendor name...',
          vendorOptions: vm.vendorOptions,
          sortByOptions: const [
            ReportOptionItem(
                value: 'gross_purchases', label: 'Gross Purchases'),
            ReportOptionItem(value: 'purchase_count', label: 'Purchases'),
            ReportOptionItem(value: 'vendor_name', label: 'Vendor'),
          ],
        );
      case 3:
        return ReportFilterConfig(
          showDateRange: true,
          showSearch: true,
          searchHint: 'Product description...',
          productOptions: vm.productOptions,
          vendorOptions: vm.vendorOptions,
          sortByOptions: const [
            ReportOptionItem(
                value: 'gross_purchases', label: 'Gross Purchases'),
            ReportOptionItem(value: 'quantity_received', label: 'Qty Received'),
            ReportOptionItem(value: 'description', label: 'Product'),
          ],
        );
      case 4:
        return ReportFilterConfig(
          showDateRange: true,
          showSearch: true,
          searchHint: 'Return #, purchase #, vendor...',
          vendorOptions: vm.vendorOptions,
          statusOptions: const [
            ReportOptionItem(value: 'processed', label: 'Processed'),
            ReportOptionItem(value: 'draft', label: 'Draft'),
            ReportOptionItem(value: 'cancelled', label: 'Cancelled'),
          ],
          settlementStatusOptions: const [
            ReportOptionItem(value: 'pending', label: 'Pending'),
            ReportOptionItem(value: 'credited', label: 'Credited'),
            ReportOptionItem(value: 'refunded', label: 'Refunded'),
            ReportOptionItem(value: 'adjusted', label: 'Adjusted'),
          ],
        );
      case 5:
        return const ReportFilterConfig(showDateRange: true);
      default:
        return const ReportFilterConfig();
    }
  }

  Widget _body() {
    switch (vm.subTabIndex) {
      case 0:
        final p = vm.purchasesSummary;
        return ReportMetricGrid(
          cards: [
            ReportMetricCard(
              label: 'Purchases',
              value: '${p.purchaseCount}',
              subtitle: 'Received',
            ),
            ReportMetricCard(
              label: 'Gross Subtotal',
              value: formatInr(p.grossSubtotal),
            ),
            ReportMetricCard(
              label: 'Discounts',
              value: formatInr(p.discountAmount),
            ),
            ReportMetricCard(
              label: 'Tax',
              value: formatInr(p.grossTax),
            ),
            ReportMetricCard(
              label: 'Additional Charges',
              value: formatInr(p.additionalCharges),
            ),
            ReportMetricCard(
              label: 'Round-off',
              value: formatInr(p.roundOff),
            ),
            ReportMetricCard(
              label: 'Gross Purchases',
              value: formatInr(p.grossPurchases),
            ),
            ReportMetricCard(
              label: 'Purchase Returns (${p.purchaseReturnsCount})',
              value: formatInr(p.purchaseReturnsTotal),
              subtitle: 'Net Purchases: ${formatInr(p.netPurchases)}',
            ),
          ],
        );
      case 1:
        final page = vm.purchasesRegister;
        if (page == null || page.records.isEmpty) {
          return const EmptyStateView(title: 'No purchases found');
        }
        return Column(
          children: [
            ReportResponsiveTable(
              columns: const [
                ReportTableColumn('Purchase #'),
                ReportTableColumn('Date'),
                ReportTableColumn('Vendor'),
                ReportTableColumn('Status'),
                ReportTableColumn('Discount', numeric: true),
                ReportTableColumn('Tax', numeric: true),
                ReportTableColumn('Charges', numeric: true),
                ReportTableColumn('Round-off', numeric: true),
                ReportTableColumn('Total', numeric: true),
              ],
              rows: page.records
                  .map(
                    (r) => [
                      Text(r.purchaseNumber),
                      Text(r.purchaseDate),
                      Text(r.vendorName),
                      ReportStatusChip(status: r.status),
                      Text(formatInr(r.discountAmount)),
                      Text(formatInr(r.taxAmount)),
                      Text(formatInr(r.additionalCharges)),
                      Text(formatInr(r.roundOff)),
                      Text(formatInr(r.grandTotal)),
                    ],
                  )
                  .toList(),
              mobileCardBuilder: (_, i) {
                final r = page.records[i];
                return ReportMobileRecordCard(
                  title: r.purchaseNumber,
                  subtitle: '${r.vendorName} • ${r.purchaseDate}',
                  trailing: ReportStatusChip(status: r.status),
                  fields: [
                    MapEntry('Discount', formatInr(r.discountAmount)),
                    MapEntry('Tax', formatInr(r.taxAmount)),
                    MapEntry('Charges', formatInr(r.additionalCharges)),
                    MapEntry('Total', formatInr(r.grandTotal)),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            ReportPaginationBar(meta: page.meta, onPageChanged: vm.changePage),
          ],
        );
      case 2:
        final page = vm.purchasesByVendor;
        if (page == null || page.records.isEmpty) {
          return const EmptyStateView(title: 'No vendor purchases found');
        }
        return Column(
          children: [
            ReportResponsiveTable(
              columns: const [
                ReportTableColumn('Vendor'),
                ReportTableColumn('Code'),
                ReportTableColumn('Purchases', numeric: true),
                ReportTableColumn('Subtotal', numeric: true),
                ReportTableColumn('Tax', numeric: true),
                ReportTableColumn('Gross Purchases', numeric: true),
              ],
              rows: page.records
                  .map(
                    (r) => [
                      Text(r.vendorName),
                      Text(r.vendorCode),
                      Text('${r.purchaseCount}'),
                      Text(formatInr(r.subtotal)),
                      Text(formatInr(r.taxAmount)),
                      Text(formatInr(r.grossPurchases)),
                    ],
                  )
                  .toList(),
              mobileCardBuilder: (_, i) {
                final r = page.records[i];
                return ReportMobileRecordCard(
                  title: r.vendorName,
                  subtitle: r.vendorCode,
                  fields: [
                    MapEntry('Purchases', '${r.purchaseCount}'),
                    MapEntry('Tax', formatInr(r.taxAmount)),
                    MapEntry('Gross Purchases', formatInr(r.grossPurchases)),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            ReportPaginationBar(meta: page.meta, onPageChanged: vm.changePage),
          ],
        );
      case 3:
        final page = vm.purchasesByProduct;
        if (page == null || page.records.isEmpty) {
          return const EmptyStateView(title: 'No product purchases found');
        }
        return Column(
          children: [
            ReportResponsiveTable(
              columns: const [
                ReportTableColumn('Product'),
                ReportTableColumn('Code'),
                ReportTableColumn('Qty Received', numeric: true),
                ReportTableColumn('Tax', numeric: true),
                ReportTableColumn('Gross Purchases', numeric: true),
              ],
              rows: page.records
                  .map(
                    (r) => [
                      Text(r.description),
                      Text(r.productCode ?? '-'),
                      Text(r.quantityReceived),
                      Text(formatInr(r.taxAmount)),
                      Text(formatInr(r.grossPurchases)),
                    ],
                  )
                  .toList(),
              mobileCardBuilder: (_, i) {
                final r = page.records[i];
                return ReportMobileRecordCard(
                  title: r.description,
                  subtitle: r.productCode,
                  fields: [
                    MapEntry('Qty Received', r.quantityReceived),
                    MapEntry('Tax', formatInr(r.taxAmount)),
                    MapEntry('Gross Purchases', formatInr(r.grossPurchases)),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            ReportPaginationBar(meta: page.meta, onPageChanged: vm.changePage),
          ],
        );
      case 4:
        final page = vm.purchaseReturns;
        if (page == null || page.records.isEmpty) {
          return const EmptyStateView(title: 'No purchase returns found');
        }
        return Column(
          children: [
            ReportResponsiveTable(
              columns: const [
                ReportTableColumn('Return #'),
                ReportTableColumn('Purchase #'),
                ReportTableColumn('Vendor'),
                ReportTableColumn('Date'),
                ReportTableColumn('Status'),
                ReportTableColumn('Settlement'),
                ReportTableColumn('Total', numeric: true),
              ],
              rows: page.records
                  .map(
                    (r) => [
                      Text(r.returnNumber),
                      Text(r.sourceNumber),
                      Text(r.partyName),
                      Text(r.returnDate),
                      ReportStatusChip(status: r.status),
                      ReportStatusChip(status: r.settlementStatus),
                      Text(formatInr(r.totalAmount)),
                    ],
                  )
                  .toList(),
              mobileCardBuilder: (_, i) {
                final r = page.records[i];
                return ReportMobileRecordCard(
                  title: r.returnNumber,
                  subtitle: '${r.sourceNumber} • ${r.partyName}',
                  trailing: ReportStatusChip(status: r.status),
                  fields: [
                    MapEntry('Date', r.returnDate),
                    MapEntry('Settlement', r.settlementStatus),
                    MapEntry('Total', formatInr(r.totalAmount)),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            ReportPaginationBar(meta: page.meta, onPageChanged: vm.changePage),
          ],
        );
      case 5:
        final tax = vm.purchasesTax;
        if (tax.slabs.isEmpty) {
          return const EmptyStateView(title: 'No purchase tax slabs found');
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ReportMetricGrid(
              cards: [
                ReportMetricCard(
                  label: 'Total Input Tax',
                  value: formatInr(tax.totalTax),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ReportResponsiveTable(
              columns: const [
                ReportTableColumn('Tax Rate %', numeric: true),
                ReportTableColumn('Purchases', numeric: true),
                ReportTableColumn('Tax Amount', numeric: true),
                ReportTableColumn('Total Amount', numeric: true),
              ],
              rows: tax.slabs
                  .map(
                    (s) => [
                      Text('${s.taxRate}%'),
                      Text('${s.purchaseCount}'),
                      Text(formatInr(s.taxAmount)),
                      Text(formatInr(s.totalAmount)),
                    ],
                  )
                  .toList(),
              mobileCardBuilder: (_, i) {
                final s = tax.slabs[i];
                return ReportMobileRecordCard(
                  title: '${s.taxRate}% Tax Rate',
                  subtitle: '${s.purchaseCount} purchases',
                  fields: [
                    MapEntry('Tax', formatInr(s.taxAmount)),
                    MapEntry('Total', formatInr(s.totalAmount)),
                  ],
                );
              },
            ),
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }
}
