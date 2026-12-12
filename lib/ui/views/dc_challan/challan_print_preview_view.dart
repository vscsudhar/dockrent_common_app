import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/models/company/company_model.dart';
import 'package:dockrent_app/services/session_service.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/dc_challan/models/delivery_challan_model.dart';
import 'package:flutter/material.dart';

class ChallanPrintPreviewView extends StatelessWidget {
  final DeliveryChallanModel challan;
  final CompanyModel? company;

  const ChallanPrintPreviewView({
    super.key,
    required this.challan,
    this.company,
  });

  static Future<void> show(
    BuildContext context, {
    required DeliveryChallanModel challan,
    CompanyModel? company,
  }) {
    final resolvedCompany = company ??
        (locator.isRegistered<SessionService>()
            ? locator<SessionService>().activeCompany
            : null);

    return showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 794, maxHeight: 880),
          child: ChallanPrintPreviewView(
            challan: challan,
            company: resolvedCompany,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                const Icon(Icons.print_outlined),
                horizontalSpaceSmall,
                Expanded(
                  child: Text(
                    'Printable Challan Preview (A4)',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                IconButton(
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
                              'DELIVERY CHALLAN',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: colorScheme.primary,
                              ),
                            ),
                            verticalSpaceTiny,
                            Text('Challan #: ${challan.challanNumber}'),
                            Text('Date: ${challan.challanDate}'),
                            if (challan.expectedDeliveryDate != null &&
                                challan.expectedDeliveryDate!.isNotEmpty)
                              Text(
                                'Expected: ${challan.expectedDeliveryDate}',
                              ),
                            Text('Status: ${challan.statusLabel}'),
                          ],
                        ),
                      ],
                    ),
                    verticalSpaceMedium,
                    const Divider(),
                    verticalSpaceSmall,
                    Text(
                      'Deliver To',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    verticalSpaceTiny,
                    Text(challan.displayRecipientName),
                    if (challan.displayRecipientPhone != '—')
                      Text('Phone: ${challan.displayRecipientPhone}'),
                    if (challan.recipientAddress != null &&
                        challan.recipientAddress!.isNotEmpty)
                      Text(challan.recipientAddress!),
                    verticalSpaceMedium,
                    Table(
                      border:
                          TableBorder.all(color: colorScheme.outlineVariant),
                      columnWidths: const {
                        0: FlexColumnWidth(0.7),
                        1: FlexColumnWidth(3.3),
                        2: FlexColumnWidth(1.2),
                        3: FlexColumnWidth(1.0),
                      },
                      children: [
                        TableRow(
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHighest,
                          ),
                          children: const [
                            Padding(
                              padding: EdgeInsets.all(8),
                              child: Text(
                                '#',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                            Padding(
                              padding: EdgeInsets.all(8),
                              child: Text(
                                'Item / Description',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                            Padding(
                              padding: EdgeInsets.all(8),
                              child: Text(
                                'Quantity',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                            Padding(
                              padding: EdgeInsets.all(8),
                              child: Text(
                                'Unit',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                        ...List.generate(challan.items.length, (index) {
                          final item = challan.items[index];
                          return TableRow(
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(8),
                                child: Text('${index + 1}'),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(8),
                                child: Text(
                                  item.description ??
                                      item.product?.name ??
                                      'Product #${item.productId}',
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(8),
                                child: Text(item.formattedQuantity),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(8),
                                child: Text(item.unit?.shortName ?? '—'),
                              ),
                            ],
                          );
                        }),
                      ],
                    ),
                    if (challan.notes != null && challan.notes!.isNotEmpty) ...[
                      verticalSpaceMedium,
                      Text(
                        'Notes',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(challan.notes!),
                    ],
                    if (challan.terms != null && challan.terms!.isNotEmpty) ...[
                      verticalSpaceSmall,
                      Text(
                        'Terms & Conditions',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(challan.terms!),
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
                              const Text('Received By (Signature)'),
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
      ),
    );
  }
}
