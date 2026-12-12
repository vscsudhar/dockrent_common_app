import 'package:dockrent_app/ui/views/settings/settings_viewmodel.dart';
import 'package:flutter/material.dart';

class PreferencesSettingsPanel extends StatelessWidget {
  final SettingsViewModel vm;

  const PreferencesSettingsPanel({super.key, required this.vm});

  static const _dateFormats = [
    'DD-MM-YYYY',
    'YYYY-MM-DD',
    'DD/MM/YYYY',
    'MM/DD/YYYY',
  ];

  static const _timezones = [
    'Asia/Kolkata',
    'UTC',
    'Asia/Dubai',
    'Asia/Singapore',
    'Europe/London',
    'America/New_York',
  ];

  static const _currencies = <String, String>{
    'INR': '₹',
    'USD': '\$',
    'EUR': '€',
    'GBP': '£',
    'AED': 'AED',
    'SGD': 'S\$',
    'AUD': 'A\$',
    'CAD': 'C\$',
  };

  @override
  Widget build(BuildContext context) {
    final p = vm.preferences;
    final editable = vm.canEdit && !vm.isSaving;

    final tzOptions = _timezones.contains(p.timezone)
        ? _timezones
        : [p.timezone, ..._timezones];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final cols = w >= 640 ? 2 : 1;
            const spacing = 12.0;
            final itemWidth = (w - (spacing * (cols - 1))) / cols;

            final items = <Widget>[
              DropdownButtonFormField<String>(
                initialValue: _dateFormats.contains(p.dateFormat)
                    ? p.dateFormat
                    : _dateFormats.first,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Date Format',
                  errorText: vm.fieldError('date_format'),
                ),
                items: _dateFormats
                    .map((f) => DropdownMenuItem(value: f, child: Text(f)))
                    .toList(),
                onChanged: editable
                    ? (v) {
                        if (v != null) {
                          vm.updateDraftPreferences(p.copyWith(dateFormat: v));
                        }
                      }
                    : null,
              ),
              DropdownButtonFormField<String>(
                initialValue: p.timezone,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Timezone',
                  errorText: vm.fieldError('timezone'),
                ),
                items: tzOptions
                    .map((tz) => DropdownMenuItem(value: tz, child: Text(tz)))
                    .toList(),
                onChanged: editable
                    ? (v) {
                        if (v != null) {
                          vm.updateDraftPreferences(p.copyWith(timezone: v));
                        }
                      }
                    : null,
              ),
              DropdownButtonFormField<String>(
                initialValue: _currencies.containsKey(p.currencyCode)
                    ? p.currencyCode
                    : 'INR',
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Currency Code',
                  errorText: vm.fieldError('currency_code'),
                ),
                items: _currencies.entries
                    .map(
                      (e) => DropdownMenuItem(
                        value: e.key,
                        child: Text('${e.key} (${e.value})'),
                      ),
                    )
                    .toList(),
                onChanged: editable
                    ? (v) {
                        if (v != null) {
                          vm.updateDraftPreferences(
                            p.copyWith(
                              currencyCode: v,
                              currencySymbol:
                                  _currencies[v] ?? p.currencySymbol,
                            ),
                          );
                        }
                      }
                    : null,
              ),
              TextFormField(
                key: ValueKey('sym_${p.currencySymbol}'),
                initialValue: p.currencySymbol,
                enabled: editable,
                decoration: InputDecoration(
                  labelText: 'Currency Symbol',
                  errorText: vm.fieldError('currency_symbol'),
                ),
                onChanged: (v) => vm.updateDraftPreferences(
                  p.copyWith(currencySymbol: v.trim()),
                ),
              ),
              DropdownButtonFormField<int>(
                initialValue: p.decimalPlaces.clamp(0, 4),
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Amount Decimal Places (0–4)',
                  errorText: vm.fieldError('decimal_places'),
                ),
                items: [0, 1, 2, 3, 4]
                    .map((d) => DropdownMenuItem(value: d, child: Text('$d')))
                    .toList(),
                onChanged: editable
                    ? (v) {
                        if (v != null) {
                          vm.updateDraftPreferences(
                            p.copyWith(decimalPlaces: v),
                          );
                        }
                      }
                    : null,
              ),
              DropdownButtonFormField<int>(
                initialValue: p.quantityDecimalPlaces.clamp(0, 3),
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Quantity Decimal Places (0–3)',
                  errorText: vm.fieldError('quantity_decimal_places'),
                ),
                items: [0, 1, 2, 3]
                    .map((d) => DropdownMenuItem(value: d, child: Text('$d')))
                    .toList(),
                onChanged: editable
                    ? (v) {
                        if (v != null) {
                          vm.updateDraftPreferences(
                            p.copyWith(quantityDecimalPlaces: v),
                          );
                        }
                      }
                    : null,
              ),
              DropdownButtonFormField<int>(
                initialValue: p.financialYearStartMonth.clamp(1, 12),
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Financial Year Start Month',
                  errorText: vm.fieldError('financial_year_start_month'),
                ),
                items: List.generate(
                  12,
                  (i) => DropdownMenuItem(
                    value: i + 1,
                    child: Text('Month ${i + 1}'),
                  ),
                ),
                onChanged: editable
                    ? (v) {
                        if (v != null) {
                          vm.updateDraftPreferences(
                            p.copyWith(financialYearStartMonth: v),
                          );
                        }
                      }
                    : null,
              ),
            ];

            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: items
                  .map((wItem) => SizedBox(width: itemWidth, child: wItem))
                  .toList(),
            );
          },
        ),
        if (vm.canEdit) ...[
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: vm.isSaving ? null : vm.savePreferences,
              icon: vm.isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(vm.isSaving ? 'Saving...' : 'Save Preferences'),
            ),
          ),
        ],
      ],
    );
  }
}
