import 'package:dockrent_app/ui/views/reports/reports_viewmodel.dart';
import 'package:dockrent_app/ui/views/reports/widgets/report_common_widgets.dart';
import 'package:dockrent_app/ui/widgets/state_views.dart';
import 'package:flutter/material.dart';

class SalesReportPanel extends StatelessWidget {
  final ReportsViewModel vm;

  const SalesReportPanel({super.key, required this.vm});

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
          const LoadingView(message: 'Loading sales report...')
        else if (vm.errorMessage != null)
          ErrorStateView(
            message: vm.errorMessage!,
            onRetry: vm.loadCurrentReport,
          )
        else
          _body(context),
      ],
    );
  }

  Widget _subTabs() {
    const labels = [
      'Summary',
      'Register',
      'By Customer',
      'By Product',
      'Sales Returns',
      'Tax / GST',
      'Collections',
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
          customerOptions: vm.customerOptions,
        );
      case 1:
        return ReportFilterConfig(
          showDateRange: true,
          showSearch: true,
          searchHint: 'Invoice # or customer...',
          customerOptions: vm.customerOptions,
          statusOptions: const [
            ReportOptionItem(value: 'issued', label: 'Issued'),
            ReportOptionItem(value: 'partially_paid', label: 'Partially Paid'),
            ReportOptionItem(value: 'paid', label: 'Paid'),
            ReportOptionItem(value: 'draft', label: 'Draft'),
            ReportOptionItem(value: 'cancelled', label: 'Cancelled'),
          ],
          sortByOptions: const [
            ReportOptionItem(value: 'invoice_date', label: 'Date'),
            ReportOptionItem(value: 'invoice_number', label: 'Invoice #'),
            ReportOptionItem(value: 'grand_total', label: 'Grand Total'),
            ReportOptionItem(value: 'balance_amount', label: 'Balance'),
          ],
        );
      case 2:
        return ReportFilterConfig(
          showDateRange: true,
          showSearch: true,
          searchHint: 'Customer name...',
          customerOptions: vm.customerOptions,
          sortByOptions: const [
            ReportOptionItem(value: 'gross_sales', label: 'Gross Sales'),
            ReportOptionItem(value: 'invoice_count', label: 'Invoices'),
            ReportOptionItem(value: 'customer_name', label: 'Customer'),
          ],
        );
      case 3:
        return ReportFilterConfig(
          showDateRange: true,
          showSearch: true,
          searchHint: 'Product or code...',
          productOptions: vm.productOptions,
          customerOptions: vm.customerOptions,
          sortByOptions: const [
            ReportOptionItem(value: 'gross_sales', label: 'Gross Sales'),
            ReportOptionItem(value: 'quantity_sold', label: 'Qty Sold'),
            ReportOptionItem(value: 'description', label: 'Product'),
          ],
        );
      case 4:
        return ReportFilterConfig(
          showDateRange: true,
          showSearch: true,
          searchHint: 'Return #, invoice #, customer...',
          customerOptions: vm.customerOptions,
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
      case 6:
        return ReportFilterConfig(
          showDateRange: true,
          customerOptions: vm.customerOptions,
          paymentMethodOptions: vm.paymentMethodOptions,
        );
      default:
        return const ReportFilterConfig();
    }
  }

  Widget _body(BuildContext context) {
    switch (vm.subTabIndex) {
      case 0:
        final s = vm.salesSummary;
        return ReportMetricGrid(
          cards: [
            ReportMetricCard(
              label: 'Invoices',
              value: '${s.invoiceCount}',
              subtitle: 'Issued / Paid',
              icon: Icons.receipt_outlined,
            ),
            ReportMetricCard(
              label: 'Gross Subtotal',
              value: formatInr(s.grossSubtotal),
            ),
            ReportMetricCard(
              label: 'Discounts',
              value: formatInr(s.discountAmount),
            ),
            ReportMetricCard(
              label: 'Tax / GST',
              value: formatInr(s.grossTax),
            ),
            ReportMetricCard(
              label: 'Round-off',
              value: formatInr(s.roundOff),
            ),
            ReportMetricCard(
              label: 'Gross Sales',
              value: formatInr(s.grossSales),
            ),
            ReportMetricCard(
              label: 'Sales Returns (${s.salesReturnsCount})',
              value: formatInr(s.salesReturnsTotal),
            ),
            ReportMetricCard(
              label: 'Net Sales',
              value: formatInr(s.netSales),
              subtitle:
                  'Collected: ${formatInr(s.collectedOnInvoices)} • Due: ${formatInr(s.outstandingBalance)}',
            ),
          ],
        );
      case 1:
        final page = vm.salesRegister;
        if (page == null || page.records.isEmpty) {
          return const EmptyStateView(
            title: 'No sales invoices found',
            message: 'Try adjusting your date range or filters.',
          );
        }
        return Column(
          children: [
            ReportResponsiveTable(
              columns: const [
                ReportTableColumn('Invoice #'),
                ReportTableColumn('Date'),
                ReportTableColumn('Customer'),
                ReportTableColumn('Status'),
                ReportTableColumn('Discount', numeric: true),
                ReportTableColumn('Tax', numeric: true),
                ReportTableColumn('Round-off', numeric: true),
                ReportTableColumn('Total', numeric: true),
                ReportTableColumn('Balance', numeric: true),
              ],
              rows: page.records
                  .map(
                    (r) => [
                      Text(r.invoiceNumber),
                      Text(r.invoiceDate),
                      Text(r.customerName),
                      ReportStatusChip(status: r.status),
                      Text(formatInr(r.discountAmount)),
                      Text(formatInr(r.taxAmount)),
                      Text(formatInr(r.roundOff)),
                      Text(formatInr(r.grandTotal)),
                      Text(formatInr(r.balanceAmount)),
                    ],
                  )
                  .toList(),
              mobileCardBuilder: (_, i) {
                final r = page.records[i];
                return ReportMobileRecordCard(
                  title: r.invoiceNumber,
                  subtitle: '${r.customerName} • ${r.invoiceDate}',
                  trailing: ReportStatusChip(status: r.status),
                  fields: [
                    MapEntry('Discount', formatInr(r.discountAmount)),
                    MapEntry('Tax', formatInr(r.taxAmount)),
                    MapEntry('Round-off', formatInr(r.roundOff)),
                    MapEntry('Total', formatInr(r.grandTotal)),
                    MapEntry('Balance', formatInr(r.balanceAmount)),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            ReportPaginationBar(meta: page.meta, onPageChanged: vm.changePage),
          ],
        );
      case 2:
        final page = vm.salesByCustomer;
        if (page == null || page.records.isEmpty) {
          return const EmptyStateView(title: 'No customer sales found');
        }
        return Column(
          children: [
            ReportResponsiveTable(
              columns: const [
                ReportTableColumn('Customer'),
                ReportTableColumn('Invoices', numeric: true),
                ReportTableColumn('Subtotal', numeric: true),
                ReportTableColumn('Tax', numeric: true),
                ReportTableColumn('Gross Sales', numeric: true),
                ReportTableColumn('Paid', numeric: true),
                ReportTableColumn('Balance', numeric: true),
              ],
              rows: page.records
                  .map(
                    (r) => [
                      Text(r.customerName),
                      Text('${r.invoiceCount}'),
                      Text(formatInr(r.subtotal)),
                      Text(formatInr(r.taxAmount)),
                      Text(formatInr(r.grossSales)),
                      Text(formatInr(r.paidAmount)),
                      Text(formatInr(r.balanceAmount)),
                    ],
                  )
                  .toList(),
              mobileCardBuilder: (_, i) {
                final r = page.records[i];
                return ReportMobileRecordCard(
                  title: r.customerName,
                  subtitle: '${r.invoiceCount} invoices',
                  fields: [
                    MapEntry('Gross Sales', formatInr(r.grossSales)),
                    MapEntry('Paid', formatInr(r.paidAmount)),
                    MapEntry('Balance', formatInr(r.balanceAmount)),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            ReportPaginationBar(meta: page.meta, onPageChanged: vm.changePage),
          ],
        );
      case 3:
        final page = vm.salesByProduct;
        if (page == null || page.records.isEmpty) {
          return const EmptyStateView(title: 'No product sales found');
        }
        return Column(
          children: [
            ReportResponsiveTable(
              columns: const [
                ReportTableColumn('Product'),
                ReportTableColumn('Code'),
                ReportTableColumn('Qty Sold', numeric: true),
                ReportTableColumn('Taxable', numeric: true),
                ReportTableColumn('Tax', numeric: true),
                ReportTableColumn('Gross Sales', numeric: true),
              ],
              rows: page.records
                  .map(
                    (r) => [
                      Text(r.description),
                      Text(r.productCode ?? '-'),
                      Text(r.quantitySold),
                      Text(formatInr(r.taxableAmount)),
                      Text(formatInr(r.taxAmount)),
                      Text(formatInr(r.grossSales)),
                    ],
                  )
                  .toList(),
              mobileCardBuilder: (_, i) {
                final r = page.records[i];
                return ReportMobileRecordCard(
                  title: r.description,
                  subtitle: r.productCode,
                  fields: [
                    MapEntry('Qty Sold', r.quantitySold),
                    MapEntry('Tax', formatInr(r.taxAmount)),
                    MapEntry('Gross Sales', formatInr(r.grossSales)),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            ReportPaginationBar(meta: page.meta, onPageChanged: vm.changePage),
          ],
        );
      case 4:
        final page = vm.salesReturns;
        if (page == null || page.records.isEmpty) {
          return const EmptyStateView(title: 'No sales returns found');
        }
        return Column(
          children: [
            ReportResponsiveTable(
              columns: const [
                ReportTableColumn('Return #'),
                ReportTableColumn('Invoice #'),
                ReportTableColumn('Customer'),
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
        final tax = vm.salesTax;
        if (tax.slabs.isEmpty) {
          return const EmptyStateView(title: 'No sales tax slabs found');
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ReportMetricGrid(
              cards: [
                ReportMetricCard(
                  label: 'Total Output Tax / GST',
                  value: formatInr(tax.totalTax),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ReportResponsiveTable(
              columns: const [
                ReportTableColumn('Tax %', numeric: true),
                ReportTableColumn('Invoices', numeric: true),
                ReportTableColumn('Taxable Amount', numeric: true),
                ReportTableColumn('Tax Amount', numeric: true),
                ReportTableColumn('Total Amount', numeric: true),
              ],
              rows: tax.slabs
                  .map(
                    (s) => [
                      Text('${s.taxPercentage}%'),
                      Text('${s.invoiceCount}'),
                      Text(formatInr(s.taxableAmount)),
                      Text(formatInr(s.taxAmount)),
                      Text(formatInr(s.totalAmount)),
                    ],
                  )
                  .toList(),
              mobileCardBuilder: (_, i) {
                final s = tax.slabs[i];
                return ReportMobileRecordCard(
                  title: '${s.taxPercentage}% GST Slab',
                  subtitle: '${s.invoiceCount} invoices',
                  fields: [
                    MapEntry('Taxable', formatInr(s.taxableAmount)),
                    MapEntry('Tax', formatInr(s.taxAmount)),
                    MapEntry('Total', formatInr(s.totalAmount)),
                  ],
                );
              },
            ),
          ],
        );
      case 6:
        final col = vm.salesCollections;
        if (col.byPaymentMode.isEmpty) {
          return const EmptyStateView(title: 'No payment collections found');
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ReportMetricGrid(
              cards: [
                ReportMetricCard(
                  label: 'Total Active Collections',
                  value: formatInr(col.totalCollected),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ReportResponsiveTable(
              columns: const [
                ReportTableColumn('Payment Method'),
                ReportTableColumn('Mode'),
                ReportTableColumn('Transactions', numeric: true),
                ReportTableColumn('Collected', numeric: true),
              ],
              rows: col.byPaymentMode
                  .map(
                    (m) => [
                      Text(m.paymentMethodName),
                      Text(m.paymentMode),
                      Text('${m.transactionCount}'),
                      Text(formatInr(m.totalCollected)),
                    ],
                  )
                  .toList(),
              mobileCardBuilder: (_, i) {
                final m = col.byPaymentMode[i];
                return ReportMobileRecordCard(
                  title: m.paymentMethodName,
                  subtitle: m.paymentMode,
                  fields: [
                    MapEntry('Transactions', '${m.transactionCount}'),
                    MapEntry('Collected', formatInr(m.totalCollected)),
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
