import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/models/company/company_model.dart';
import 'package:dockrent_app/services/session_service.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/billing_pos/models/invoice_model.dart';
import 'package:dockrent_app/ui/views/billing_pos/services/invoice_service.dart';
import 'package:dockrent_app/ui/widgets/app_toast.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class InvoicePrintPreviewView extends StatefulWidget {
  final InvoiceModel invoice;
  final CompanyModel? company;

  const InvoicePrintPreviewView({
    super.key,
    required this.invoice,
    this.company,
  });

  static Future<void> show(
    BuildContext context, {
    required InvoiceModel invoice,
  }) {
    final activeCompany = locator.isRegistered<SessionService>()
        ? locator<SessionService>().activeCompany
        : null;

    return showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840, maxHeight: 900),
          child: InvoicePrintPreviewView(
            invoice: invoice,
            company: activeCompany,
          ),
        ),
      ),
    );
  }

  @override
  State<InvoicePrintPreviewView> createState() =>
      _InvoicePrintPreviewViewState();
}

class _InvoicePrintPreviewViewState extends State<InvoicePrintPreviewView> {
  String _selectedMode = 'a4';
  bool _isLaunching = false;

  String get _apiFormat => _selectedMode == 'a4' ? 'a4' : 'thermal';
  String get _paperWidth => _selectedMode == 'thermal_58' ? '58mm' : '80mm';

  Future<void> _openBackendDocument({required bool downloadPdf}) async {
    if (_isLaunching) return;
    setState(() => _isLaunching = true);

    try {
      final service = locator.isRegistered<InvoiceService>()
          ? locator<InvoiceService>()
          : InvoiceService();

      String target = '';
      if (downloadPdf) {
        final res = await service.getPosPdfDownloadUrl(
          widget.invoice.id,
          format: _apiFormat,
          paperWidth: _paperWidth,
        );
        target = res['pdf_url'] ?? '';
      } else {
        final res = await service.getPosPrintHtmlUrls(
          widget.invoice.id,
          format: _apiFormat,
          paperWidth: _paperWidth,
        );
        target = res['print_url']?.isNotEmpty == true
            ? res['print_url']!
            : (res['html_url'] ?? '');
      }

      if (target.isEmpty) {
        if (mounted) {
          AppToast.error(context, 'Unable to generate invoice document URL.');
        }
        return;
      }

      final launched = await launchUrl(
        Uri.parse(target),
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        if (!downloadPdf) {
          AppToast.warning(
            context,
            'Browser print unavailable. Trying PDF download fallback...',
          );
          setState(() => _isLaunching = false);
          await _openBackendDocument(downloadPdf: true);
          return;
        }
        AppToast.error(context, 'Could not open invoice PDF download.');
      }
    } catch (e) {
      if (mounted) {
        AppToast.error(context, e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _isLaunching = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final invoice = widget.invoice;
    final company = widget.company;
    final logoUrl = company?.logo;
    final isThermal = _apiFormat == 'thermal';
    final modeTitle = switch (_selectedMode) {
      'thermal_58' => 'Thermal 58mm',
      'thermal_80' => 'Thermal 80mm',
      _ => 'A4 Full Page',
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              const Icon(Icons.receipt_long_outlined, size: 20),
              Text(
                'Invoice Preview ($modeTitle)',
                style: theme.textTheme.titleMedium,
              ),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'a4',
                    label: Text('A4'),
                    icon: Icon(Icons.description_outlined, size: 16),
                  ),
                  ButtonSegment(
                    value: 'thermal_80',
                    label: Text('80mm'),
                    icon: Icon(Icons.receipt_outlined, size: 16),
                  ),
                  ButtonSegment(
                    value: 'thermal_58',
                    label: Text('58mm'),
                    icon: Icon(Icons.receipt_long_outlined, size: 16),
                  ),
                ],
                selected: {_selectedMode},
                onSelectionChanged: (sel) {
                  if (sel.isNotEmpty) {
                    setState(() => _selectedMode = sel.first);
                  }
                },
              ),
              OutlinedButton.icon(
                onPressed: _isLaunching
                    ? null
                    : () => _openBackendDocument(downloadPdf: false),
                icon: const Icon(Icons.print_outlined, size: 18),
                label: const Text('HTML / Print'),
              ),
              FilledButton.icon(
                onPressed: _isLaunching
                    ? null
                    : () => _openBackendDocument(downloadPdf: true),
                icon: const Icon(Icons.download_outlined, size: 18),
                label: const Text('Download PDF'),
              ),
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: isThermal ? 340 : 794),
                child: Container(
                  padding: EdgeInsets.all(isThermal ? 16 : 24),
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    border: Border.all(color: colorScheme.outlineVariant),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (logoUrl != null &&
                              logoUrl.startsWith('http')) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: Image.network(
                                logoUrl,
                                width: 48,
                                height: 48,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) =>
                                    const SizedBox.shrink(),
                              ),
                            ),
                            horizontalSpaceSmall,
                          ],
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  company?.name ?? 'DockRent Company',
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (company?.address != null &&
                                    company!.address!.isNotEmpty)
                                  Text(company.address!),
                                if (company?.phone != null &&
                                    company!.phone!.isNotEmpty)
                                  Text('Phone: ${company.phone!}'),
                                if (company?.email != null &&
                                    company!.email!.isNotEmpty)
                                  Text('Email: ${company.email!}'),
                                if (company?.gstNumber != null &&
                                    company!.gstNumber!.isNotEmpty)
                                  Text('GSTIN: ${company.gstNumber!}'),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'TAX INVOICE',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: colorScheme.primary,
                                ),
                              ),
                              verticalSpaceTiny,
                              Text('Invoice #: ${invoice.invoiceNumber}'),
                              Text('Date: ${invoice.invoiceDate}'),
                              if (invoice.dueDate != null &&
                                  invoice.dueDate!.isNotEmpty)
                                Text('Due Date: ${invoice.dueDate}'),
                              Text('Status: ${invoice.statusLabel}'),
                            ],
                          ),
                        ],
                      ),
                      verticalSpaceMedium,
                      const Divider(),
                      verticalSpaceSmall,
                      Text(
                        'Bill To',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      verticalSpaceTiny,
                      Text(invoice.displayCustomerName),
                      if (invoice.customerPhone != null &&
                          invoice.customerPhone!.isNotEmpty)
                        Text('Phone: ${invoice.customerPhone!}'),
                      if (invoice.customerEmail != null &&
                          invoice.customerEmail!.isNotEmpty)
                        Text('Email: ${invoice.customerEmail!}'),
                      if (invoice.billingAddress != null &&
                          invoice.billingAddress!.isNotEmpty)
                        Text('Billing: ${invoice.billingAddress!}'),
                      if (invoice.shippingAddress != null &&
                          invoice.shippingAddress!.isNotEmpty)
                        Text('Shipping: ${invoice.shippingAddress!}'),
                      verticalSpaceMedium,
                      Table(
                        border:
                            TableBorder.all(color: colorScheme.outlineVariant),
                        columnWidths: const {
                          0: FlexColumnWidth(0.5),
                          1: FlexColumnWidth(2.4),
                          2: FlexColumnWidth(1.0),
                          3: FlexColumnWidth(0.9),
                          4: FlexColumnWidth(0.9),
                          5: FlexColumnWidth(1.0),
                        },
                        children: [
                          TableRow(
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerHighest,
                            ),
                            children: const [
                              _HeaderCell('#'),
                              _HeaderCell('Item / Description'),
                              _HeaderCell('Qty'),
                              _HeaderCell('Rate'),
                              _HeaderCell('GST'),
                              _HeaderCell('Total'),
                            ],
                          ),
                          ...List.generate(invoice.items.length, (index) {
                            final item = invoice.items[index];
                            return TableRow(
                              children: [
                                _BodyCell('${index + 1}'),
                                _BodyCell(item.description),
                                _BodyCell(
                                  '${item.formattedQuantity} ${item.displayUnit}',
                                ),
                                _BodyCell(item.formattedUnitPrice),
                                _BodyCell(
                                  '${item.taxPercentage.toStringAsFixed(0)}% (${item.formattedTaxAmount})',
                                ),
                                _BodyCell(item.formattedLineTotal),
                              ],
                            );
                          }),
                        ],
                      ),
                      verticalSpaceMedium,
                      Align(
                        alignment: Alignment.centerRight,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 300),
                          child: Column(
                            children: [
                              _SummaryRow(
                                  'Subtotal', invoice.formattedSubtotal),
                              if (invoice.itemDiscountAmount > 0)
                                _SummaryRow(
                                  'Item Discount',
                                  '-${invoice.formattedItemDiscountAmount}',
                                ),
                              if (invoice.invoiceDiscountAmount > 0)
                                _SummaryRow(
                                  'Invoice Discount',
                                  '-${invoice.formattedInvoiceDiscountAmount}',
                                ),
                              _SummaryRow(
                                  'Tax (GST)', invoice.formattedTaxAmount),
                              if (invoice.roundOff != 0)
                                _SummaryRow(
                                    'Round Off', invoice.formattedRoundOff),
                              const Divider(),
                              _SummaryRow(
                                'Grand Total',
                                invoice.formattedGrandTotal,
                                isBold: true,
                              ),
                              _SummaryRow('Paid', invoice.formattedPaidAmount),
                              _SummaryRow(
                                'Balance',
                                invoice.formattedBalanceAmount,
                                isBold: true,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (invoice.payments.isNotEmpty) ...[
                        verticalSpaceMedium,
                        Text(
                          'Payments Recorded',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        verticalSpaceTiny,
                        ...invoice.payments.map(
                          (p) => Text(
                            '${p.paymentDate} • ${p.paymentMethodName}: ${p.formattedAmount}'
                            '${p.referenceNumber != null ? ' (Ref: ${p.referenceNumber})' : ''}',
                          ),
                        ),
                      ],
                      if (invoice.notes != null &&
                          invoice.notes!.isNotEmpty) ...[
                        verticalSpaceSmall,
                        Text(
                          'Notes: ${invoice.notes!}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                      if (invoice.termsAndConditions != null &&
                          invoice.termsAndConditions!.isNotEmpty) ...[
                        verticalSpaceTiny,
                        Text(
                          'Terms: ${invoice.termsAndConditions!}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                      verticalSpaceLarge,
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 36),
                                Container(
                                  height: 1,
                                  width: 180,
                                  color: colorScheme.outline,
                                ),
                                const SizedBox(height: 4),
                                const Text('Customer Signature'),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                const SizedBox(height: 36),
                                Container(
                                  height: 1,
                                  width: 180,
                                  color: colorScheme.outline,
                                ),
                                const SizedBox(height: 4),
                                const Text('Authorized Signatory'),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _HeaderCell extends StatelessWidget {
  final String text;
  const _HeaderCell(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Text(
        text,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _BodyCell extends StatelessWidget {
  final String text;
  const _BodyCell(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Text(text),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;

  const _SummaryRow(this.label, this.value, {this.isBold = false});

  @override
  Widget build(BuildContext context) {
    final style = isBold
        ? Theme.of(context)
            .textTheme
            .titleSmall
            ?.copyWith(fontWeight: FontWeight.w700)
        : Theme.of(context).textTheme.bodyMedium;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(value, style: style),
        ],
      ),
    );
  }
}
