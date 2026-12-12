import 'package:dockrent_app/ui/views/reports/models/report_models.dart';
import 'package:dockrent_app/ui/views/reports/reports_viewmodel.dart';
import 'package:dockrent_app/ui/views/reports/widgets/report_common_widgets.dart';
import 'package:dockrent_app/ui/widgets/state_views.dart';
import 'package:flutter/material.dart';

class DocumentsReportPanel extends StatelessWidget {
  final ReportsViewModel vm;

  const DocumentsReportPanel({super.key, required this.vm});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: const Text('Delivery Challans'),
                  selected: vm.subTabIndex == 0,
                  onSelected: (_) => vm.selectSubTab(0),
                ),
              ),
              ChoiceChip(
                label: const Text('Quotations'),
                selected: vm.subTabIndex == 1,
                onSelected: (_) => vm.selectSubTab(1),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const ReportNoticeBanner(
          message:
              'Delivery challans and quotations are operational documents and are never counted as completed sales.',
        ),
        const SizedBox(height: 12),
        ReportFilterBar(
          filter: vm.filter,
          config: _filterConfig(),
          onApply: vm.applyFilter,
          onClear: vm.clearFilter,
        ),
        const SizedBox(height: 16),
        if (vm.isLoading)
          const LoadingView(message: 'Loading document report...')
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

  ReportFilterConfig _filterConfig() {
    if (vm.subTabIndex == 0) {
      return ReportFilterConfig(
        showDateRange: true,
        showSearch: true,
        searchHint: 'Challan # or recipient...',
        customerOptions: vm.customerOptions,
        statusOptions: const [
          ReportOptionItem(value: 'draft', label: 'Draft'),
          ReportOptionItem(value: 'delivered', label: 'Delivered'),
          ReportOptionItem(value: 'cancelled', label: 'Cancelled'),
        ],
      );
    }
    return ReportFilterConfig(
      showDateRange: true,
      showSearch: true,
      searchHint: 'Quotation # or customer...',
      customerOptions: vm.customerOptions,
      statusOptions: const [
        ReportOptionItem(value: 'draft', label: 'Draft'),
        ReportOptionItem(value: 'sent', label: 'Sent'),
        ReportOptionItem(value: 'accepted', label: 'Accepted'),
        ReportOptionItem(value: 'rejected', label: 'Rejected'),
        ReportOptionItem(value: 'expired', label: 'Expired'),
        ReportOptionItem(value: 'converted', label: 'Converted'),
      ],
    );
  }

  Widget _body() {
    if (vm.subTabIndex == 0) {
      final page = vm.deliveryChallans;
      if (page == null || page.records.isEmpty) {
        return const EmptyStateView(title: 'No delivery challans found');
      }
      return Column(
        children: [
          ReportResponsiveTable(
            columns: const [
              ReportTableColumn('Challan #'),
              ReportTableColumn('Date'),
              ReportTableColumn('Recipient'),
              ReportTableColumn('Type'),
              ReportTableColumn('Status'),
            ],
            rows: page.records
                .map(
                  (r) => [
                    Text(r.challanNumber),
                    Text(r.challanDate),
                    Text(r.recipientName),
                    Text(r.recipientType),
                    ReportStatusChip(status: r.status),
                  ],
                )
                .toList(),
            mobileCardBuilder: (_, i) {
              final r = page.records[i];
              return ReportMobileRecordCard(
                title: r.challanNumber,
                subtitle: '${r.recipientName} • ${r.challanDate}',
                trailing: ReportStatusChip(status: r.status),
                fields: [
                  MapEntry('Recipient Type', r.recipientType),
                  if (r.expectedDeliveryDate != null)
                    MapEntry('Expected', r.expectedDeliveryDate!),
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          ReportPaginationBar(meta: page.meta, onPageChanged: vm.changePage),
        ],
      );
    }

    final q = vm.quotationsReport;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (q.statusSummary.isNotEmpty) ...[
          ReportMetricGrid(
            cards: q.statusSummary
                .map(
                  (s) => ReportMetricCard(
                    label: '${s.status.toUpperCase()} (${s.count})',
                    value: formatInr(s.totalAmount),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 12),
        ],
        if (q.records.isEmpty)
          const EmptyStateView(title: 'No quotations found')
        else
          Column(
            children: [
              ReportResponsiveTable(
                columns: const [
                  ReportTableColumn('Quotation #'),
                  ReportTableColumn('Date'),
                  ReportTableColumn('Customer'),
                  ReportTableColumn('Valid Until'),
                  ReportTableColumn('Status'),
                  ReportTableColumn('Total', numeric: true),
                ],
                rows: q.records
                    .map(
                      (r) => [
                        Text(r.quotationNumber),
                        Text(r.quotationDate),
                        Text(r.customerName),
                        Text(r.validUntil ?? '-'),
                        ReportStatusChip(status: r.status),
                        Text(formatInr(r.grandTotal)),
                      ],
                    )
                    .toList(),
                mobileCardBuilder: (_, i) {
                  final r = q.records[i];
                  return ReportMobileRecordCard(
                    title: r.quotationNumber,
                    subtitle: '${r.customerName} • ${r.quotationDate}',
                    trailing: ReportStatusChip(status: r.status),
                    fields: [
                      MapEntry('Valid Until', r.validUntil ?? '-'),
                      MapEntry('Total', formatInr(r.grandTotal)),
                    ],
                  );
                },
              ),
              const SizedBox(height: 8),
              ReportPaginationBar(meta: q.meta, onPageChanged: vm.changePage),
            ],
          ),
      ],
    );
  }
}

class ReturnsReportPanel extends StatelessWidget {
  final ReportsViewModel vm;

  const ReturnsReportPanel({super.key, required this.vm});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final entry in const [
                MapEntry(0, 'Summary'),
                MapEntry(1, 'Sales Returns'),
                MapEntry(2, 'Purchase Returns'),
                MapEntry(3, 'Pending Settlement'),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(entry.value),
                    selected: vm.subTabIndex == entry.key,
                    onSelected: (_) => vm.selectSubTab(entry.key),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ReportFilterBar(
          filter: vm.filter,
          config: _filterConfig(),
          onApply: vm.applyFilter,
          onClear: vm.clearFilter,
        ),
        const SizedBox(height: 16),
        if (vm.isLoading)
          const LoadingView(message: 'Loading returns report...')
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

  ReportFilterConfig _filterConfig() {
    if (vm.subTabIndex == 0) {
      return const ReportFilterConfig(showDateRange: true);
    }
    return ReportFilterConfig(
      showDateRange: true,
      showSearch: true,
      searchHint: 'Return #, source #, party...',
      returnTypeOptions: vm.subTabIndex == 3
          ? const [
              ReportOptionItem(value: 'sales', label: 'Sales Returns'),
              ReportOptionItem(value: 'purchase', label: 'Purchase Returns'),
            ]
          : const [],
      statusOptions: const [
        ReportOptionItem(value: 'processed', label: 'Processed'),
        ReportOptionItem(value: 'draft', label: 'Draft'),
        ReportOptionItem(value: 'cancelled', label: 'Cancelled'),
      ],
      settlementStatusOptions: vm.subTabIndex == 3
          ? const []
          : const [
              ReportOptionItem(value: 'pending', label: 'Pending'),
              ReportOptionItem(value: 'credited', label: 'Credited'),
              ReportOptionItem(value: 'refunded', label: 'Refunded'),
              ReportOptionItem(value: 'adjusted', label: 'Adjusted'),
            ],
    );
  }

  Widget _body() {
    if (vm.subTabIndex == 0) {
      final r = vm.returnsSummary;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (r.settlementNote.isNotEmpty) ...[
            ReportNoticeBanner(message: r.settlementNote),
            const SizedBox(height: 12),
          ],
          ReportMetricGrid(
            cards: [
              ReportMetricCard(
                label: 'Sales Returns (${r.salesReturnCount})',
                value: formatInr(r.salesReturnTotal),
                subtitle:
                    'Pending settlement: ${r.pendingSalesSettlementCount}',
              ),
              ReportMetricCard(
                label: 'Purchase Returns (${r.purchaseReturnCount})',
                value: formatInr(r.purchaseReturnTotal),
                subtitle:
                    'Pending settlement: ${r.pendingPurchaseSettlementCount}',
              ),
            ],
          ),
        ],
      );
    }

    final page = vm.returnsRegister;
    if (page == null || page.records.isEmpty) {
      return const EmptyStateView(title: 'No returns found');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (vm.subTabIndex == 3) ...[
          const ReportNoticeBanner(
            message:
                'Processed returns with settlement_status = pending are awaiting financial settlement. No refund or credit-note action is performed from Reports.',
            isWarning: true,
          ),
          const SizedBox(height: 12),
        ],
        _returnsTable(page),
      ],
    );
  }

  Widget _returnsTable(ReportPage<ReturnsRegisterRow> page) {
    return Column(
      children: [
        ReportResponsiveTable(
          columns: const [
            ReportTableColumn('Return #'),
            ReportTableColumn('Source #'),
            ReportTableColumn('Party'),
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
                  Text(
                    r.status == 'processed' && r.settlementStatus == 'pending'
                        ? 'Financial settlement pending'
                        : r.settlementStatus,
                  ),
                  Text(formatInr(r.totalAmount)),
                ],
              )
              .toList(),
          mobileCardBuilder: (_, i) {
            final r = page.records[i];
            final settlementLabel =
                r.status == 'processed' && r.settlementStatus == 'pending'
                    ? 'Financial settlement pending'
                    : r.settlementStatus;
            return ReportMobileRecordCard(
              title: r.returnNumber,
              subtitle: '${r.sourceNumber} • ${r.partyName}',
              trailing: ReportStatusChip(status: r.status),
              fields: [
                MapEntry('Date', r.returnDate),
                MapEntry('Settlement', settlementLabel),
                MapEntry('Total', formatInr(r.totalAmount)),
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
