import 'dart:async';

import 'package:dockrent_app/core/network/api_response.dart';
import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/views/reports/models/report_models.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

String formatInr(String? raw, {String fallback = '₹0.00'}) {
  if (raw == null || raw.isEmpty) return fallback;
  final trimmed = raw.trim();
  if (trimmed.startsWith('-')) {
    return '-₹${trimmed.substring(1)}';
  }
  return '₹$trimmed';
}

class ReportOptionItem<T> {
  final T value;
  final String label;

  const ReportOptionItem({required this.value, required this.label});
}

class ReportMetricCard extends StatelessWidget {
  final String label;
  final String value;
  final String? subtitle;
  final IconData? icon;
  final Color? accentColor;

  const ReportMetricCard({
    super.key,
    required this.label,
    required this.value,
    this.subtitle,
    this.icon,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final color = accentColor ?? cs.primary;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 18, color: color),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: cs.onSurface,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (subtitle != null && subtitle!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ReportMetricGrid extends StatelessWidget {
  final List<ReportMetricCard> cards;

  const ReportMetricGrid({super.key, required this.cards});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final cols = w >= 1000
            ? 4
            : w >= 640
                ? 2
                : 1;
        const spacing = 12.0;
        final itemWidth = (w - (spacing * (cols - 1))) / cols;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children:
              cards.map((c) => SizedBox(width: itemWidth, child: c)).toList(),
        );
      },
    );
  }
}

class ReportNoticeBanner extends StatelessWidget {
  final String message;
  final IconData icon;
  final bool isWarning;

  const ReportNoticeBanner({
    super.key,
    required this.message,
    this.icon = Icons.info_outline,
    this.isWarning = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final bg = isWarning
        ? cs.tertiaryContainer.withValues(alpha: 0.45)
        : cs.secondaryContainer.withValues(alpha: 0.45);
    final fg = isWarning ? cs.onTertiaryContainer : cs.onSecondaryContainer;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(color: fg),
            ),
          ),
        ],
      ),
    );
  }
}

class ReportFilterConfig {
  final bool showDateRange;
  final bool showSearch;
  final String searchHint;
  final List<ReportOptionItem<String>> statusOptions;
  final List<ReportOptionItem<int>> customerOptions;
  final List<ReportOptionItem<int>> vendorOptions;
  final List<ReportOptionItem<int>> productOptions;
  final List<ReportOptionItem<int>> categoryOptions;
  final List<ReportOptionItem<int>> paymentMethodOptions;
  final List<ReportOptionItem<int>> financialAccountOptions;
  final List<ReportOptionItem<String>> accountTypeOptions;
  final List<ReportOptionItem<String>> partyTypeOptions;
  final List<ReportOptionItem<String>> returnTypeOptions;
  final List<ReportOptionItem<String>> settlementStatusOptions;
  final List<ReportOptionItem<String>> movementTypeOptions;
  final List<ReportOptionItem<String>> sortByOptions;

  const ReportFilterConfig({
    this.showDateRange = false,
    this.showSearch = false,
    this.searchHint = 'Search...',
    this.statusOptions = const [],
    this.customerOptions = const [],
    this.vendorOptions = const [],
    this.productOptions = const [],
    this.categoryOptions = const [],
    this.paymentMethodOptions = const [],
    this.financialAccountOptions = const [],
    this.accountTypeOptions = const [],
    this.partyTypeOptions = const [],
    this.returnTypeOptions = const [],
    this.settlementStatusOptions = const [],
    this.movementTypeOptions = const [],
    this.sortByOptions = const [],
  });
}

class ReportFilterBar extends StatefulWidget {
  final ReportFilterQuery filter;
  final ReportFilterConfig config;
  final ValueChanged<ReportFilterQuery> onApply;
  final VoidCallback onClear;

  const ReportFilterBar({
    super.key,
    required this.filter,
    required this.config,
    required this.onApply,
    required this.onClear,
  });

  @override
  State<ReportFilterBar> createState() => _ReportFilterBarState();
}

class _ReportFilterBarState extends State<ReportFilterBar> {
  late TextEditingController _searchCtrl;
  Timer? _debounce;
  bool _tabletExpanded = false;

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController(text: widget.filter.search ?? '');
  }

  @override
  void didUpdateWidget(covariant ReportFilterBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((widget.filter.search ?? '') != _searchCtrl.text) {
      _searchCtrl.text = widget.filter.search ?? '';
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate(bool isFrom) async {
    final initial = DateTime.tryParse(
          (isFrom ? widget.filter.dateFrom : widget.filter.dateTo) ?? '',
        ) ??
        DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    final formatted =
        '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    widget.onApply(
      isFrom
          ? widget.filter.copyWith(dateFrom: formatted, page: 1)
          : widget.filter.copyWith(dateTo: formatted, page: 1),
    );
  }

  void _onSearchChanged(String val) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      final trimmed = val.trim();
      widget.onApply(
        trimmed.isEmpty
            ? widget.filter.copyWith(clearSearch: true, page: 1)
            : widget.filter.copyWith(search: trimmed, page: 1),
      );
    });
  }

  Future<void> _openMobileFilterSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Report Filters',
                      style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _buildFilterControls(isMobileSheet: true),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        widget.onClear();
                      },
                      child: const Text('Clear'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('Done'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterControls({bool isMobileSheet = false}) {
    final cfg = widget.config;
    final f = widget.filter;
    final controls = <Widget>[];

    if (cfg.showDateRange) {
      controls.add(
        OutlinedButton.icon(
          onPressed: () => _pickDate(true),
          icon: const Icon(Icons.calendar_today, size: 16),
          label: Text(f.dateFrom ?? 'Date From'),
        ),
      );
      controls.add(
        OutlinedButton.icon(
          onPressed: () => _pickDate(false),
          icon: const Icon(Icons.calendar_today, size: 16),
          label: Text(f.dateTo ?? 'Date To'),
        ),
      );
    }

    if (cfg.statusOptions.isNotEmpty) {
      controls.add(_dropdown<String>(
        label: 'Status',
        value: f.status,
        options: cfg.statusOptions,
        onChanged: (v) => widget.onApply(
          v == null
              ? f.copyWith(clearStatus: true, page: 1)
              : f.copyWith(status: v, page: 1),
        ),
      ));
    }

    if (cfg.customerOptions.isNotEmpty) {
      controls.add(_dropdown<int>(
        label: 'Customer',
        value: f.customerId,
        options: cfg.customerOptions,
        onChanged: (v) => widget.onApply(
          v == null
              ? f.copyWith(clearCustomer: true, page: 1)
              : f.copyWith(customerId: v, page: 1),
        ),
      ));
    }

    if (cfg.vendorOptions.isNotEmpty) {
      controls.add(_dropdown<int>(
        label: 'Vendor',
        value: f.vendorId,
        options: cfg.vendorOptions,
        onChanged: (v) => widget.onApply(
          v == null
              ? f.copyWith(clearVendor: true, page: 1)
              : f.copyWith(vendorId: v, page: 1),
        ),
      ));
    }

    if (cfg.productOptions.isNotEmpty) {
      controls.add(_dropdown<int>(
        label: 'Product',
        value: f.productId,
        options: cfg.productOptions,
        onChanged: (v) => widget.onApply(
          v == null
              ? f.copyWith(clearProduct: true, page: 1)
              : f.copyWith(productId: v, page: 1),
        ),
      ));
    }

    if (cfg.categoryOptions.isNotEmpty) {
      controls.add(_dropdown<int>(
        label: 'Category',
        value: f.categoryId,
        options: cfg.categoryOptions,
        onChanged: (v) => widget.onApply(
          v == null
              ? f.copyWith(clearCategory: true, page: 1)
              : f.copyWith(categoryId: v, page: 1),
        ),
      ));
    }

    if (cfg.paymentMethodOptions.isNotEmpty) {
      controls.add(_dropdown<int>(
        label: 'Payment Method',
        value: f.paymentMethodId,
        options: cfg.paymentMethodOptions,
        onChanged: (v) => widget.onApply(
          v == null
              ? f.copyWith(clearPaymentMethod: true, page: 1)
              : f.copyWith(paymentMethodId: v, page: 1),
        ),
      ));
    }

    if (cfg.financialAccountOptions.isNotEmpty) {
      controls.add(_dropdown<int>(
        label: 'Account',
        value: f.financialAccountId,
        options: cfg.financialAccountOptions,
        onChanged: (v) => widget.onApply(
          v == null
              ? f.copyWith(clearFinancialAccount: true, page: 1)
              : f.copyWith(financialAccountId: v, page: 1),
        ),
      ));
    }

    if (cfg.accountTypeOptions.isNotEmpty) {
      controls.add(_dropdown<String>(
        label: 'Book Type',
        value: f.accountType ?? 'cash',
        includeAll: false,
        options: cfg.accountTypeOptions,
        onChanged: (v) => widget.onApply(
          f.copyWith(
            accountType: v ?? 'cash',
            clearFinancialAccount: true,
            page: 1,
          ),
        ),
      ));
    }

    if (cfg.partyTypeOptions.isNotEmpty) {
      controls.add(_dropdown<String>(
        label: 'Party Type',
        value: f.partyType,
        options: cfg.partyTypeOptions,
        onChanged: (v) => widget.onApply(
          v == null
              ? f.copyWith(clearPartyType: true, page: 1)
              : f.copyWith(partyType: v, page: 1),
        ),
      ));
    }

    if (cfg.returnTypeOptions.isNotEmpty) {
      controls.add(_dropdown<String>(
        label: 'Return Type',
        value: f.returnType ?? 'sales',
        includeAll: false,
        options: cfg.returnTypeOptions,
        onChanged: (v) => widget.onApply(
          f.copyWith(returnType: v ?? 'sales', page: 1),
        ),
      ));
    }

    if (cfg.settlementStatusOptions.isNotEmpty) {
      controls.add(_dropdown<String>(
        label: 'Settlement',
        value: f.settlementStatus,
        options: cfg.settlementStatusOptions,
        onChanged: (v) => widget.onApply(
          v == null
              ? f.copyWith(clearSettlementStatus: true, page: 1)
              : f.copyWith(settlementStatus: v, page: 1),
        ),
      ));
    }

    if (cfg.movementTypeOptions.isNotEmpty) {
      controls.add(_dropdown<String>(
        label: 'Movement',
        value: f.movementType,
        options: cfg.movementTypeOptions,
        onChanged: (v) => widget.onApply(
          v == null
              ? f.copyWith(clearMovementType: true, page: 1)
              : f.copyWith(movementType: v, page: 1),
        ),
      ));
    }

    if (cfg.sortByOptions.isNotEmpty) {
      controls.add(_dropdown<String>(
        label: 'Sort By',
        value: f.sortBy,
        options: cfg.sortByOptions,
        onChanged: (v) => widget.onApply(
          v == null
              ? f.copyWith(clearSort: true, page: 1)
              : f.copyWith(sortBy: v, page: 1),
        ),
      ));
      controls.add(_dropdown<String>(
        label: 'Order',
        value: f.sortDirection ?? 'desc',
        includeAll: false,
        options: const [
          ReportOptionItem(value: 'desc', label: 'Descending'),
          ReportOptionItem(value: 'asc', label: 'Ascending'),
        ],
        onChanged: (v) => widget.onApply(
          f.copyWith(sortDirection: v ?? 'desc', page: 1),
        ),
      ));
    }

    if (!isMobileSheet) {
      controls.add(
        TextButton.icon(
          onPressed: widget.onClear,
          icon: const Icon(Icons.clear_all, size: 18),
          label: const Text('Clear'),
        ),
      );
    }

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: controls,
    );
  }

  Widget _dropdown<T>({
    required String label,
    required T? value,
    required List<ReportOptionItem<T>> options,
    required ValueChanged<T?> onChanged,
    bool includeAll = true,
  }) {
    return SizedBox(
      width: 175,
      child: DropdownButtonFormField<T?>(
        initialValue: options.any((o) => o.value == value) ? value : null,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: label,
          isDense: true,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        ),
        items: [
          if (includeAll)
            DropdownMenuItem<T?>(
              value: null,
              child: Text('All $label', overflow: TextOverflow.ellipsis),
            ),
          ...options.map(
            (o) => DropdownMenuItem<T?>(
              value: o.value,
              child: Text(o.label, overflow: TextOverflow.ellipsis),
            ),
          ),
        ],
        onChanged: onChanged,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final isMobile = AppBreakpoints.isMobile(w);
        final isTablet = AppBreakpoints.isTablet(w);

        final searchField = widget.config.showSearch
            ? SizedBox(
                width: isMobile ? double.infinity : 240,
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: _onSearchChanged,
                  decoration: InputDecoration(
                    hintText: widget.config.searchHint,
                    prefixIcon: const Icon(Icons.search, size: 18),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              )
            : null;

        if (isMobile) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  if (searchField != null)
                    Expanded(child: searchField)
                  else
                    const Spacer(),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: _openMobileFilterSheet,
                    icon: const Icon(Icons.filter_list, size: 18),
                    label: const Text('Filters'),
                  ),
                ],
              ),
            ],
          );
        }

        if (isTablet) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (searchField != null) searchField,
                  if (searchField != null) const SizedBox(width: 10),
                  OutlinedButton.icon(
                    onPressed: () =>
                        setState(() => _tabletExpanded = !_tabletExpanded),
                    icon: Icon(
                      _tabletExpanded ? Icons.expand_less : Icons.filter_list,
                      size: 18,
                    ),
                    label: Text(_tabletExpanded ? 'Hide Filters' : 'Filters'),
                  ),
                ],
              ),
              if (_tabletExpanded) ...[
                const SizedBox(height: 10),
                _buildFilterControls(),
              ],
            ],
          );
        }

        return Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (searchField != null) searchField,
            _buildFilterControls(),
          ],
        );
      },
    );
  }
}

class ReportTableColumn {
  final String label;
  final bool numeric;

  const ReportTableColumn(this.label, {this.numeric = false});
}

class ReportResponsiveTable extends StatelessWidget {
  final List<ReportTableColumn> columns;
  final List<List<Widget>> rows;
  final Widget Function(BuildContext context, int index) mobileCardBuilder;

  const ReportResponsiveTable({
    super.key,
    required this.columns,
    required this.rows,
    required this.mobileCardBuilder,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        if (AppBreakpoints.isMobile(constraints.maxWidth)) {
          return ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: rows.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: mobileCardBuilder,
          );
        }

        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: cs.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth - 2),
              child: DataTable(
                headingRowHeight: 44,
                dataRowMinHeight: 44,
                dataRowMaxHeight: 56,
                columnSpacing: 20,
                columns: columns
                    .map(
                      (c) => DataColumn(
                        numeric: c.numeric,
                        label: Text(
                          c.label,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    )
                    .toList(),
                rows: rows
                    .map(
                      (cells) => DataRow(
                        cells: cells.map((w) => DataCell(w)).toList(),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
        );
      },
    );
  }
}

class ReportMobileRecordCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final List<MapEntry<String, String>> fields;

  const ReportMobileRecordCard({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.fields = const [],
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (subtitle != null && subtitle!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 8),
                  trailing!,
                ],
              ],
            ),
            if (fields.isNotEmpty) ...[
              const Divider(height: 16),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: fields
                    .map(
                      (e) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            e.key,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            e.value,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    )
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ReportPaginationBar extends StatelessWidget {
  final ApiMeta meta;
  final ValueChanged<int> onPageChanged;

  const ReportPaginationBar({
    super.key,
    required this.meta,
    required this.onPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    if (meta.total == 0) return const SizedBox.shrink();

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            'Page ${meta.currentPage} of ${meta.lastPage} (${meta.total} records)',
            style: Theme.of(context).textTheme.bodySmall,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Previous page',
              onPressed: meta.currentPage > 1
                  ? () => onPageChanged(meta.currentPage - 1)
                  : null,
              icon: const Icon(Icons.chevron_left),
            ),
            IconButton(
              tooltip: 'Next page',
              onPressed: meta.currentPage < meta.lastPage
                  ? () => onPageChanged(meta.currentPage + 1)
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ],
    );
  }
}

class ReportStatusChip extends StatelessWidget {
  final String status;

  const ReportStatusChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final lower = status.toLowerCase();
    final isNegative = lower == 'reversed' ||
        lower == 'cancelled' ||
        lower == 'rejected' ||
        lower == 'out_of_stock';
    final isWarning = lower == 'pending' ||
        lower == 'low_stock' ||
        lower == 'draft' ||
        lower == 'partially_paid' ||
        lower == 'partially_allocated';

    final bg = isNegative
        ? cs.errorContainer
        : isWarning
            ? cs.tertiaryContainer
            : cs.primaryContainer;
    final fg = isNegative
        ? cs.onErrorContainer
        : isWarning
            ? cs.onTertiaryContainer
            : cs.onPrimaryContainer;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: theme.textTheme.labelSmall?.copyWith(
          color: fg,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class ReportExportMenuButton extends StatefulWidget {
  final Future<Map<String, String>> Function() onRequestExportUrls;

  const ReportExportMenuButton({
    super.key,
    required this.onRequestExportUrls,
  });

  @override
  State<ReportExportMenuButton> createState() => _ReportExportMenuButtonState();
}

class _ReportExportMenuButtonState extends State<ReportExportMenuButton> {
  bool _isExporting = false;

  Future<void> _handleExport(String key) async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      final urls = await widget.onRequestExportUrls();
      final target = urls[key] ?? '';
      if (target.isEmpty) {
        throw Exception('Export URL was not returned.');
      }
      final launched = await launchUrl(
        Uri.parse(target),
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open export link in browser.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to export report: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      enabled: !_isExporting,
      tooltip: 'Export report',
      onSelected: _handleExport,
      itemBuilder: (context) => const [
        PopupMenuItem<String>(
          value: 'csv_url',
          child: Row(
            children: [
              Icon(Icons.table_chart_outlined, size: 18),
              SizedBox(width: 10),
              Text('Export CSV (Excel)'),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'html_url',
          child: Row(
            children: [
              Icon(Icons.open_in_new, size: 18),
              SizedBox(width: 10),
              Text('HTML View'),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'print_url',
          child: Row(
            children: [
              Icon(Icons.print_outlined, size: 18),
              SizedBox(width: 10),
              Text('Print / Save PDF'),
            ],
          ),
        ),
      ],
      child: IgnorePointer(
        child: OutlinedButton.icon(
          onPressed: _isExporting ? null : () {},
          icon: _isExporting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.download_outlined, size: 18),
          label: Text(_isExporting ? 'Exporting...' : 'Export'),
        ),
      ),
    );
  }
}
