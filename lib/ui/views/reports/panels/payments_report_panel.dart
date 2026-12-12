import 'package:dockrent_app/ui/views/reports/models/report_models.dart';
import 'package:dockrent_app/ui/views/reports/reports_viewmodel.dart';
import 'package:dockrent_app/ui/views/reports/widgets/report_common_widgets.dart';
import 'package:dockrent_app/ui/widgets/state_views.dart';
import 'package:flutter/material.dart';

class PaymentsReportPanel extends StatelessWidget {
  final ReportsViewModel vm;

  const PaymentsReportPanel({super.key, required this.vm});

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
          const LoadingView(message: 'Loading payments report...')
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
      'Customer Outstanding',
      'Vendor Outstanding',
      'Collections / Register',
      'Allocations',
      'Unallocated Advances',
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
          showSearch: true,
          searchHint: 'Customer name, code, phone...',
          customerOptions: vm.customerOptions,
        );
      case 1:
        return ReportFilterConfig(
          showSearch: true,
          searchHint: 'Vendor name, code, phone...',
          vendorOptions: vm.vendorOptions,
        );
      case 2:
        return ReportFilterConfig(
          showDateRange: true,
          showSearch: true,
          searchHint: 'Payment # or party...',
          customerOptions: vm.customerOptions,
          vendorOptions: vm.vendorOptions,
          partyTypeOptions: const [
            ReportOptionItem(value: 'customer', label: 'Customer'),
            ReportOptionItem(value: 'vendor', label: 'Vendor'),
          ],
          statusOptions: const [
            ReportOptionItem(value: 'allocated', label: 'Allocated'),
            ReportOptionItem(
                value: 'partially_allocated', label: 'Partially Allocated'),
            ReportOptionItem(value: 'unallocated', label: 'Unallocated'),
            ReportOptionItem(value: 'reversed', label: 'Reversed'),
          ],
        );
      case 3:
        return const ReportFilterConfig(
          showDateRange: true,
          showSearch: true,
          searchHint: 'Payment #, document #, party...',
          partyTypeOptions: [
            ReportOptionItem(value: 'customer', label: 'Customer'),
            ReportOptionItem(value: 'vendor', label: 'Vendor'),
          ],
          statusOptions: [
            ReportOptionItem(value: 'allocated', label: 'Allocated'),
            ReportOptionItem(
                value: 'partially_allocated', label: 'Partially Allocated'),
            ReportOptionItem(value: 'reversed', label: 'Reversed'),
          ],
        );
      case 4:
        return const ReportFilterConfig(
          showDateRange: true,
          partyTypeOptions: [
            ReportOptionItem(value: 'customer', label: 'Customer'),
            ReportOptionItem(value: 'vendor', label: 'Vendor'),
          ],
        );
      default:
        return const ReportFilterConfig();
    }
  }

  Widget _body() {
    switch (vm.subTabIndex) {
      case 0:
        return _outstandingSection(vm.customerOutstanding, isCustomer: true);
      case 1:
        return _outstandingSection(vm.vendorOutstanding, isCustomer: false);
      case 2:
        final page = vm.paymentsRegister;
        if (page == null || page.records.isEmpty) {
          return const EmptyStateView(title: 'No payment records found');
        }
        return Column(
          children: [
            ReportResponsiveTable(
              columns: const [
                ReportTableColumn('Payment #'),
                ReportTableColumn('Date'),
                ReportTableColumn('Party'),
                ReportTableColumn('Type'),
                ReportTableColumn('Status'),
                ReportTableColumn('Total', numeric: true),
                ReportTableColumn('Allocated', numeric: true),
                ReportTableColumn('Unallocated', numeric: true),
              ],
              rows: page.records
                  .map(
                    (r) => [
                      Text(r.paymentNumber),
                      Text(r.paymentDate),
                      Text(r.partyName),
                      Text(r.paymentType),
                      ReportStatusChip(status: r.status),
                      Text(formatInr(r.totalAmount)),
                      Text(formatInr(r.allocatedAmount)),
                      Text(formatInr(r.unallocatedAmount)),
                    ],
                  )
                  .toList(),
              mobileCardBuilder: (_, i) {
                final r = page.records[i];
                return ReportMobileRecordCard(
                  title: r.paymentNumber,
                  subtitle: '${r.partyName} • ${r.paymentDate}',
                  trailing: ReportStatusChip(status: r.status),
                  fields: [
                    MapEntry('Total', formatInr(r.totalAmount)),
                    MapEntry('Allocated', formatInr(r.allocatedAmount)),
                    MapEntry('Unallocated', formatInr(r.unallocatedAmount)),
                    if (r.reversedAt != null)
                      MapEntry('Reversed At', r.reversedAt!),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            ReportPaginationBar(meta: page.meta, onPageChanged: vm.changePage),
          ],
        );
      case 3:
        final page = vm.paymentAllocations;
        if (page == null || page.records.isEmpty) {
          return const EmptyStateView(title: 'No payment allocations found');
        }
        return Column(
          children: [
            ReportResponsiveTable(
              columns: const [
                ReportTableColumn('Payment #'),
                ReportTableColumn('Date'),
                ReportTableColumn('Party'),
                ReportTableColumn('Document'),
                ReportTableColumn('Status'),
                ReportTableColumn('Allocated', numeric: true),
              ],
              rows: page.records
                  .map(
                    (r) => [
                      Text(r.paymentNumber),
                      Text(r.paymentDate),
                      Text(r.partyName),
                      Text('${r.documentType}: ${r.documentNumber ?? '-'}'),
                      ReportStatusChip(status: r.paymentStatus),
                      Text(formatInr(r.allocatedAmount)),
                    ],
                  )
                  .toList(),
              mobileCardBuilder: (_, i) {
                final r = page.records[i];
                return ReportMobileRecordCard(
                  title: r.paymentNumber,
                  subtitle:
                      '${r.partyName} • ${r.documentNumber ?? r.documentType}',
                  trailing: ReportStatusChip(status: r.paymentStatus),
                  fields: [
                    MapEntry('Date', r.paymentDate),
                    MapEntry('Allocated', formatInr(r.allocatedAmount)),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            ReportPaginationBar(meta: page.meta, onPageChanged: vm.changePage),
          ],
        );
      case 4:
        final page = vm.unallocatedAdvances;
        if (page == null || page.records.isEmpty) {
          return const EmptyStateView(title: 'No unallocated advances found');
        }
        return Column(
          children: [
            ReportResponsiveTable(
              columns: const [
                ReportTableColumn('Payment #'),
                ReportTableColumn('Date'),
                ReportTableColumn('Party'),
                ReportTableColumn('Total', numeric: true),
                ReportTableColumn('Unallocated', numeric: true),
              ],
              rows: page.records
                  .map(
                    (r) => [
                      Text(r.paymentNumber),
                      Text(r.paymentDate),
                      Text(r.partyName),
                      Text(formatInr(r.totalAmount)),
                      Text(formatInr(r.unallocatedAmount)),
                    ],
                  )
                  .toList(),
              mobileCardBuilder: (_, i) {
                final r = page.records[i];
                return ReportMobileRecordCard(
                  title: r.paymentNumber,
                  subtitle: '${r.partyName} • ${r.paymentDate}',
                  fields: [
                    MapEntry('Total', formatInr(r.totalAmount)),
                    MapEntry('Unallocated', formatInr(r.unallocatedAmount)),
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

  Widget _outstandingSection(
    OutstandingReportModel data, {
    required bool isCustomer,
  }) {
    final basisText =
        'Balance basis: ${data.balanceBasis} (date filters applied: ${data.dateFiltersApplied ? 'yes' : 'no'}). '
        '${data.note.isNotEmpty ? data.note : 'Outstanding balances reflect current live balances, not historical point-in-time balances.'}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ReportNoticeBanner(message: basisText),
        const SizedBox(height: 12),
        ReportMetricGrid(
          cards: [
            ReportMetricCard(
              label: isCustomer ? 'Total Receivable' : 'Total Payable',
              value: formatInr(data.totalBalance),
            ),
            ReportMetricCard(
              label: isCustomer
                  ? 'Unallocated Customer Credits'
                  : 'Unallocated Vendor Advances',
              value: formatInr(data.totalUnallocated),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (data.rows.isEmpty)
          const EmptyStateView(title: 'No outstanding balances found')
        else
          ReportResponsiveTable(
            columns: [
              ReportTableColumn(isCustomer ? 'Customer' : 'Vendor'),
              const ReportTableColumn('Code'),
              const ReportTableColumn('Billed', numeric: true),
              const ReportTableColumn('Paid', numeric: true),
              ReportTableColumn(
                isCustomer ? 'Outstanding' : 'Payable',
                numeric: true,
              ),
              const ReportTableColumn('Unallocated', numeric: true),
            ],
            rows: data.rows
                .map(
                  (r) => [
                    Text(r.name),
                    Text(r.partyCode),
                    Text(formatInr(r.billedTotal)),
                    Text(formatInr(r.paidTotal)),
                    Text(formatInr(r.balance)),
                    Text(formatInr(r.unallocated)),
                  ],
                )
                .toList(),
            mobileCardBuilder: (_, i) {
              final r = data.rows[i];
              return ReportMobileRecordCard(
                title: r.name,
                subtitle: r.partyCode,
                fields: [
                  MapEntry('Billed', formatInr(r.billedTotal)),
                  MapEntry('Paid', formatInr(r.paidTotal)),
                  MapEntry(
                    isCustomer ? 'Outstanding' : 'Payable',
                    formatInr(r.balance),
                  ),
                  MapEntry('Unallocated', formatInr(r.unallocated)),
                ],
              );
            },
          ),
      ],
    );
  }
}
