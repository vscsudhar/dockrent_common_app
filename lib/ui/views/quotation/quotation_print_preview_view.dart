import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/models/company/company_model.dart';
import 'package:dockrent_app/services/session_service.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/quotation/models/quotation_model.dart';
import 'package:flutter/material.dart';

class QuotationPrintPreviewView extends StatelessWidget {
  final QuotationModel quotation;
  final CompanyModel? company;

  const QuotationPrintPreviewView({
    super.key,
    required this.quotation,
    this.company,
  });

  static Future<void> show(
    BuildContext context, {
    required QuotationModel quotation,
  }) {
    final activeCompany = locator.isRegistered<SessionService>()
        ? locator<SessionService>().activeCompany
        : null;

    return showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 794, maxHeight: 900),
          child: QuotationPrintPreviewView(
            quotation: quotation,
            company: activeCompany,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final logoUrl = company?.logo;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
          child: Row(
            children: [
              const Icon(Icons.description_outlined, size: 20),
              horizontalSpaceSmall,
              Expanded(
                child: Text(
                  'Quotation Preview (A4)',
                  style: theme.textTheme.titleMedium,
                ),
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
            child: Container(
              padding: const EdgeInsets.all(24),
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
                      if (logoUrl != null && logoUrl.startsWith('http')) ...[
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
                              Text(company!.address!),
                            if (company?.phone != null &&
                                company!.phone!.isNotEmpty)
                              Text('Phone: ${company!.phone!}'),
                            if (company?.email != null &&
                                company!.email!.isNotEmpty)
                              Text('Email: ${company!.email!}'),
                            if (company?.gstNumber != null &&
                                company!.gstNumber!.isNotEmpty)
                              Text('GSTIN: ${company!.gstNumber!}'),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'QUOTATION',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: colorScheme.primary,
                            ),
                          ),
                          verticalSpaceTiny,
                          Text('Quotation #: ${quotation.quotationNumber}'),
                          Text('Date: ${quotation.quotationDate}'),
                          if (quotation.validUntil != null &&
                              quotation.validUntil!.isNotEmpty)
                            Text('Valid Until: ${quotation.validUntil}'),
                          Text('Status: ${quotation.statusLabel}'),
                        ],
                      ),
                    ],
                  ),
                  verticalSpaceMedium,
                  const Divider(),
                  verticalSpaceSmall,
                  Text(
                    'Quote To',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  verticalSpaceTiny,
                  Text(quotation.displayCustomerName),
                  if (quotation.customerPhone != null &&
                      quotation.customerPhone!.isNotEmpty)
                    Text('Phone: ${quotation.customerPhone!}'),
                  if (quotation.customerEmail != null &&
                      quotation.customerEmail!.isNotEmpty)
                    Text('Email: ${quotation.customerEmail!}'),
                  if (quotation.billingAddress != null &&
                      quotation.billingAddress!.isNotEmpty)
                    Text('Billing: ${quotation.billingAddress!}'),
                  if (quotation.shippingAddress != null &&
                      quotation.shippingAddress!.isNotEmpty)
                    Text('Shipping: ${quotation.shippingAddress!}'),
                  verticalSpaceMedium,
                  Table(
                    border: TableBorder.all(color: colorScheme.outlineVariant),
                    columnWidths: const {
                      0: FlexColumnWidth(0.5),
                      1: FlexColumnWidth(2.6),
                      2: FlexColumnWidth(1.0),
                      3: FlexColumnWidth(1.0),
                      4: FlexColumnWidth(0.9),
                      5: FlexColumnWidth(1.1),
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
                          _HeaderCell('Tax'),
                          _HeaderCell('Total'),
                        ],
                      ),
                      ...List.generate(quotation.items.length, (index) {
                        final item = quotation.items[index];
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
                      constraints: const BoxConstraints(maxWidth: 280),
                      child: Column(
                        children: [
                          _SummaryRow('Subtotal', quotation.formattedSubtotal),
                          if (quotation.discountAmount > 0)
                            _SummaryRow(
                              'Discount',
                              '-${quotation.formattedDiscountAmount}',
                            ),
                          _SummaryRow('Tax', quotation.formattedTaxAmount),
                          const Divider(),
                          _SummaryRow(
                            'Grand Total',
                            quotation.formattedGrandTotal,
                            isBold: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (quotation.notes != null &&
                      quotation.notes!.isNotEmpty) ...[
                    verticalSpaceMedium,
                    Text(
                      'Notes',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(quotation.notes!),
                  ],
                  if (quotation.termsAndConditions != null &&
                      quotation.termsAndConditions!.isNotEmpty) ...[
                    verticalSpaceSmall,
                    Text(
                      'Terms & Conditions',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(quotation.termsAndConditions!),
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
                            const Text('Customer Acceptance'),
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
