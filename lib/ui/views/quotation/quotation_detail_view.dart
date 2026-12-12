import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/quotation/models/quotation_model.dart';
import 'package:dockrent_app/ui/views/quotation/quotation_print_preview_view.dart';
import 'package:dockrent_app/ui/widgets/confirm_delete_dialog.dart';
import 'package:flutter/material.dart';

class QuotationDetailView extends StatefulWidget {
  final int quotationId;
  final Future<QuotationModel> Function(int id) onLoad;
  final Future<void> Function(QuotationModel quotation) onEdit;
  final Future<String?> Function(QuotationModel quotation) onSend;
  final Future<String?> Function(QuotationModel quotation) onAccept;
  final Future<String?> Function(QuotationModel quotation) onReject;
  final Future<String?> Function(QuotationModel quotation) onDelete;

  const QuotationDetailView({
    super.key,
    required this.quotationId,
    required this.onLoad,
    required this.onEdit,
    required this.onSend,
    required this.onAccept,
    required this.onReject,
    required this.onDelete,
  });

  static Future<void> show(
    BuildContext context, {
    required int quotationId,
    required Future<QuotationModel> Function(int id) onLoad,
    required Future<void> Function(QuotationModel quotation) onEdit,
    required Future<String?> Function(QuotationModel quotation) onSend,
    required Future<String?> Function(QuotationModel quotation) onAccept,
    required Future<String?> Function(QuotationModel quotation) onReject,
    required Future<String?> Function(QuotationModel quotation) onDelete,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820, maxHeight: 780),
          child: QuotationDetailView(
            quotationId: quotationId,
            onLoad: onLoad,
            onEdit: onEdit,
            onSend: onSend,
            onAccept: onAccept,
            onReject: onReject,
            onDelete: onDelete,
          ),
        ),
      ),
    );
  }

  @override
  State<QuotationDetailView> createState() => _QuotationDetailViewState();
}

class _QuotationDetailViewState extends State<QuotationDetailView> {
  QuotationModel? _quotation;
  bool _isLoading = true;
  bool _isActing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final result = await widget.onLoad(widget.quotationId);
      if (!mounted) return;
      setState(() {
        _quotation = result;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load quotation details.';
        _isLoading = false;
      });
    }
  }

  Future<void> _runConfirmedTransition({
    required String title,
    required String message,
    required String confirmLabel,
    required String successMessage,
    required Future<String?> Function(QuotationModel quotation) action,
  }) async {
    final quotation = _quotation;
    if (quotation == null) return;

    final confirmed = await ConfirmDeleteDialog.show(
      context,
      title: title,
      message: message,
      confirmLabel: confirmLabel,
    );
    if (!confirmed || !mounted) return;

    setState(() => _isActing = true);
    final err = await action(quotation);
    if (!mounted) return;
    setState(() => _isActing = false);

    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      await _load();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(successMessage)),
      );
      await _load();
    }
  }

  Future<void> _handleDelete(QuotationModel quotation) async {
    final confirmed = await ConfirmDeleteDialog.show(
      context,
      title: 'Delete Quotation',
      message:
          'Are you sure you want to delete draft quotation "${quotation.quotationNumber}"?',
    );
    if (!confirmed || !mounted) return;

    setState(() => _isActing = true);
    final err = await widget.onDelete(quotation);
    if (!mounted) return;
    setState(() => _isActing = false);

    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      await _load();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Quotation deleted.')),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _quotation?.quotationNumber ?? 'Quotation Details',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                if (_quotation != null) ...[
                  IconButton(
                    tooltip: 'Printable Quotation',
                    onPressed: () => QuotationPrintPreviewView.show(
                      context,
                      quotation: _quotation!,
                    ),
                    icon: const Icon(Icons.print_outlined),
                  ),
                  _QuotationStatusChip(quotation: _quotation!),
                  horizontalSpaceSmall,
                ],
                IconButton(
                  onPressed:
                      _isActing ? null : () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            verticalSpaceSmall,
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Column(
                  children: [
                    Text(_error!, style: TextStyle(color: colorScheme.error)),
                    verticalSpaceSmall,
                    OutlinedButton(
                        onPressed: _load, child: const Text('Retry')),
                  ],
                ),
              )
            else if (_quotation != null)
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_quotation!.isExpired &&
                          !_quotation!.isExpiredStatus) ...[
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: colorScheme.errorContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'This quotation passed its valid-until date (${_quotation!.validUntil}) and is marked expired.',
                            style:
                                TextStyle(color: colorScheme.onErrorContainer),
                          ),
                        ),
                        verticalSpaceSmall,
                      ],
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Wrap(
                            spacing: 24,
                            runSpacing: 8,
                            children: [
                              _InfoPair(
                                'Customer',
                                _quotation!.displayCustomerName,
                              ),
                              if (_quotation!.customerPhone != null)
                                _InfoPair('Phone', _quotation!.customerPhone!),
                              if (_quotation!.customerEmail != null)
                                _InfoPair('Email', _quotation!.customerEmail!),
                              _InfoPair(
                                'Quotation Date',
                                _quotation!.quotationDate,
                              ),
                              if (_quotation!.validUntil != null)
                                _InfoPair(
                                    'Valid Until', _quotation!.validUntil!),
                              if (_quotation!.creatorName != null)
                                _InfoPair(
                                    'Created By', _quotation!.creatorName!),
                              if (_quotation!.billingAddress != null)
                                _InfoPair(
                                  'Billing Address',
                                  _quotation!.billingAddress!,
                                ),
                              if (_quotation!.shippingAddress != null)
                                _InfoPair(
                                  'Shipping Address',
                                  _quotation!.shippingAddress!,
                                ),
                            ],
                          ),
                        ),
                      ),
                      verticalSpaceMedium,
                      Text(
                        'Items (${_quotation!.items.length})',
                        style: theme.textTheme.titleSmall,
                      ),
                      verticalSpaceSmall,
                      LayoutBuilder(
                        builder: (context, constraints) {
                          if (AppBreakpoints.isMobile(constraints.maxWidth)) {
                            return Column(
                              children: _quotation!.items
                                  .map(
                                    (item) => Card(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      child: ListTile(
                                        title: Text(item.description),
                                        subtitle: Text(
                                          '${item.formattedQuantity} ${item.displayUnit} × ${item.formattedUnitPrice}'
                                          '${item.discountAmount > 0 ? ' (-${item.formattedDiscountAmount})' : ''}'
                                          ' • Tax ${item.taxPercentage.toStringAsFixed(0)}%',
                                        ),
                                        trailing: Text(
                                          item.formattedLineTotal,
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            );
                          }

                          return SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: DataTable(
                              columns: const [
                                DataColumn(label: Text('Description')),
                                DataColumn(label: Text('Qty'), numeric: true),
                                DataColumn(label: Text('Rate'), numeric: true),
                                DataColumn(label: Text('Disc.'), numeric: true),
                                DataColumn(label: Text('Tax'), numeric: true),
                                DataColumn(label: Text('Total'), numeric: true),
                              ],
                              rows: _quotation!.items
                                  .map(
                                    (item) => DataRow(
                                      cells: [
                                        DataCell(Text(item.description)),
                                        DataCell(
                                          Text(
                                            '${item.formattedQuantity} ${item.displayUnit}',
                                          ),
                                        ),
                                        DataCell(Text(item.formattedUnitPrice)),
                                        DataCell(
                                          Text(item.formattedDiscountAmount),
                                        ),
                                        DataCell(
                                          Text(
                                            '${item.taxPercentage.toStringAsFixed(0)}% (${item.formattedTaxAmount})',
                                          ),
                                        ),
                                        DataCell(Text(item.formattedLineTotal)),
                                      ],
                                    ),
                                  )
                                  .toList(),
                            ),
                          );
                        },
                      ),
                      verticalSpaceSmall,
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                  'Subtotal: ${_quotation!.formattedSubtotal}'),
                              if (_quotation!.discountAmount > 0)
                                Text(
                                  'Discount: -${_quotation!.formattedDiscountAmount}',
                                ),
                              Text('Tax: ${_quotation!.formattedTaxAmount}'),
                              const Divider(),
                              Text(
                                'Grand Total: ${_quotation!.formattedGrandTotal}',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_quotation!.notes != null ||
                          _quotation!.termsAndConditions != null) ...[
                        verticalSpaceSmall,
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (_quotation!.notes != null)
                                  Text('Notes: ${_quotation!.notes!}'),
                                if (_quotation!.termsAndConditions != null)
                                  Text(
                                    'Terms: ${_quotation!.termsAndConditions!}',
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      if (_quotation!.isDraft || _quotation!.isSent) ...[
                        verticalSpaceMedium,
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.end,
                          children: [
                            if (_quotation!.isDraft) ...[
                              OutlinedButton.icon(
                                onPressed: _isActing
                                    ? null
                                    : () async {
                                        await widget.onEdit(_quotation!);
                                        if (mounted) await _load();
                                      },
                                icon: const Icon(Icons.edit_outlined),
                                label: const Text('Edit'),
                              ),
                              FilledButton.icon(
                                onPressed: _isActing
                                    ? null
                                    : () => _runConfirmedTransition(
                                          title: 'Send Quotation',
                                          message:
                                              'Mark "${_quotation!.quotationNumber}" as Sent? Once sent, it can no longer be edited or deleted.',
                                          confirmLabel: 'Send',
                                          successMessage:
                                              'Quotation marked as sent.',
                                          action: widget.onSend,
                                        ),
                                icon: const Icon(Icons.send_outlined),
                                label: const Text('Send'),
                              ),
                              TextButton.icon(
                                onPressed: _isActing
                                    ? null
                                    : () => _handleDelete(_quotation!),
                                icon: Icon(
                                  Icons.delete_outline,
                                  color: colorScheme.error,
                                ),
                                label: Text(
                                  'Delete',
                                  style: TextStyle(color: colorScheme.error),
                                ),
                              ),
                            ],
                            if (_quotation!.isSent) ...[
                              FilledButton.icon(
                                onPressed: _isActing
                                    ? null
                                    : () => _runConfirmedTransition(
                                          title: 'Accept Quotation',
                                          message:
                                              'Mark "${_quotation!.quotationNumber}" as Accepted? This action cannot be undone.',
                                          confirmLabel: 'Accept',
                                          successMessage:
                                              'Quotation marked as accepted.',
                                          action: widget.onAccept,
                                        ),
                                icon: const Icon(Icons.check_circle_outline),
                                label: const Text('Accept'),
                              ),
                              OutlinedButton.icon(
                                onPressed: _isActing
                                    ? null
                                    : () => _runConfirmedTransition(
                                          title: 'Reject Quotation',
                                          message:
                                              'Mark "${_quotation!.quotationNumber}" as Rejected? This action cannot be undone.',
                                          confirmLabel: 'Reject',
                                          successMessage:
                                              'Quotation marked as rejected.',
                                          action: widget.onReject,
                                        ),
                                icon: const Icon(Icons.cancel_outlined),
                                label: const Text('Reject'),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _InfoPair extends StatelessWidget {
  final String label;
  final String value;
  const _InfoPair(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _QuotationStatusChip extends StatelessWidget {
  final QuotationModel quotation;

  const _QuotationStatusChip({required this.quotation});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final Color bg;
    final Color fg;

    if (quotation.isAccepted || quotation.isConverted) {
      bg = colorScheme.primaryContainer;
      fg = colorScheme.onPrimaryContainer;
    } else if (quotation.isRejected || quotation.isExpiredStatus) {
      bg = colorScheme.errorContainer;
      fg = colorScheme.onErrorContainer;
    } else if (quotation.isSent) {
      bg = colorScheme.tertiaryContainer;
      fg = colorScheme.onTertiaryContainer;
    } else {
      bg = colorScheme.secondaryContainer;
      fg = colorScheme.onSecondaryContainer;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        quotation.statusLabel,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}
