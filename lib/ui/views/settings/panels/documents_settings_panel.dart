import 'package:dockrent_app/ui/views/settings/settings_viewmodel.dart';
import 'package:flutter/material.dart';

class DocumentsSettingsPanel extends StatelessWidget {
  final SettingsViewModel vm;

  const DocumentsSettingsPanel({super.key, required this.vm});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final d = vm.documents;
    final editable = vm.canEdit && !vm.isSaving;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: cs.secondaryContainer.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: cs.outlineVariant),
          ),
          child: Text(
            'Changing invoice prefix or padding applies only to newly generated invoice numbers. Existing invoices remain unchanged.',
            style: theme.textTheme.bodySmall,
          ),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final cols = w >= 640 ? 2 : 1;
            const spacing = 12.0;
            final itemWidth = (w - (spacing * (cols - 1))) / cols;

            final items = <Widget>[
              TextFormField(
                key: ValueKey('prefix_${d.invoicePrefix}'),
                initialValue: d.invoicePrefix,
                enabled: editable,
                decoration: InputDecoration(
                  labelText: 'Invoice Prefix',
                  errorText: vm.fieldError('invoice_prefix'),
                ),
                onChanged: (v) => vm.updateDraftDocuments(
                  d.copyWith(invoicePrefix: v),
                ),
              ),
              DropdownButtonFormField<int>(
                initialValue: d.invoiceNumberPadding.clamp(3, 8),
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Number Padding (3–8 digits)',
                  errorText: vm.fieldError('invoice_number_padding'),
                ),
                items: [3, 4, 5, 6, 7, 8]
                    .map((n) => DropdownMenuItem(value: n, child: Text('$n')))
                    .toList(),
                onChanged: editable
                    ? (v) {
                        if (v != null) {
                          vm.updateDraftDocuments(
                            d.copyWith(invoiceNumberPadding: v),
                          );
                        }
                      }
                    : null,
              ),
              DropdownButtonFormField<int?>(
                initialValue: vm.taxRates.any((t) => t.id == d.defaultTaxRateId)
                    ? d.defaultTaxRateId
                    : null,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Default Tax Rate',
                  errorText: vm.fieldError('default_tax_rate_id'),
                ),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('None'),
                  ),
                  ...vm.taxRates.map(
                    (t) => DropdownMenuItem<int?>(
                      value: t.id,
                      child: Text('${t.name} (${t.rate}%)'),
                    ),
                  ),
                ],
                onChanged: editable
                    ? (v) => vm.updateDraftDocuments(
                          v == null
                              ? d.copyWith(clearTaxRate: true)
                              : d.copyWith(defaultTaxRateId: v),
                        )
                    : null,
              ),
              DropdownButtonFormField<int?>(
                initialValue: vm.paymentMethods
                        .any((m) => m.id == d.defaultPaymentMethodId)
                    ? d.defaultPaymentMethodId
                    : null,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Default Payment Method',
                  errorText: vm.fieldError('default_payment_method_id'),
                ),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('None'),
                  ),
                  ...vm.paymentMethods.map(
                    (m) => DropdownMenuItem<int?>(
                      value: m.id,
                      child: Text(m.name),
                    ),
                  ),
                ],
                onChanged: editable
                    ? (v) => vm.updateDraftDocuments(
                          v == null
                              ? d.copyWith(clearPaymentMethod: true)
                              : d.copyWith(defaultPaymentMethodId: v),
                        )
                    : null,
              ),
            ];

            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: items
                  .map((c) => SizedBox(width: itemWidth, child: c))
                  .toList(),
            );
          },
        ),
        const SizedBox(height: 12),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Show GST on Print'),
          value: d.showGstOnPrint,
          onChanged: editable
              ? (v) => vm.updateDraftDocuments(d.copyWith(showGstOnPrint: v))
              : null,
        ),
        const SizedBox(height: 8),
        TextFormField(
          key: ValueKey('terms_${d.defaultInvoiceTerms ?? ''}'),
          initialValue: d.defaultInvoiceTerms ?? '',
          enabled: editable,
          maxLines: 2,
          decoration: InputDecoration(
            labelText: 'Default Invoice Terms',
            errorText: vm.fieldError('default_invoice_terms'),
          ),
          onChanged: (v) => vm.updateDraftDocuments(
            d.copyWith(defaultInvoiceTerms: v),
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          key: ValueKey('notes_${d.defaultInvoiceNotes ?? ''}'),
          initialValue: d.defaultInvoiceNotes ?? '',
          enabled: editable,
          maxLines: 2,
          decoration: InputDecoration(
            labelText: 'Default Invoice Notes',
            errorText: vm.fieldError('default_invoice_notes'),
          ),
          onChanged: (v) => vm.updateDraftDocuments(
            d.copyWith(defaultInvoiceNotes: v),
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          key: ValueKey('header_${d.printHeaderNote ?? ''}'),
          initialValue: d.printHeaderNote ?? '',
          enabled: editable,
          decoration: InputDecoration(
            labelText: 'Print Header Note',
            errorText: vm.fieldError('print_header_note'),
          ),
          onChanged: (v) => vm.updateDraftDocuments(
            d.copyWith(printHeaderNote: v),
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          key: ValueKey('footer_${d.printFooterNote ?? ''}'),
          initialValue: d.printFooterNote ?? '',
          enabled: editable,
          decoration: InputDecoration(
            labelText: 'Print Footer Note',
            errorText: vm.fieldError('print_footer_note'),
          ),
          onChanged: (v) => vm.updateDraftDocuments(
            d.copyWith(printFooterNote: v),
          ),
        ),
        if (vm.canEdit) ...[
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: vm.isSaving ? null : vm.saveDocuments,
              icon: vm.isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(vm.isSaving ? 'Saving...' : 'Save Document Settings'),
            ),
          ),
        ],
      ],
    );
  }
}
