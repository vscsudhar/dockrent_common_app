import 'package:dockrent_app/ui/common/app_colors.dart';
import 'package:dockrent_app/ui/common/app_spacing.dart';
import 'package:dockrent_app/ui/widgets/app_dialogs.dart';
import 'package:dockrent_app/ui/widgets/app_toast.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

typedef FetchPrintHtmlUrls = Future<Map<String, String>> Function({
  required String format,
  required String paperWidth,
});

typedef FetchPdfDownloadUrl = Future<Map<String, String>> Function({
  required String format,
  required String paperWidth,
});

/// Shared SaaS Print & PDF Download dialog for Delivery Challan, Quotation, and bulk jobs.
class DocumentPrintDialog extends StatefulWidget {
  final String title;
  final String subtitle;
  final FetchPrintHtmlUrls onFetchPrintHtml;
  final FetchPdfDownloadUrl onFetchPdfDownload;

  const DocumentPrintDialog({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onFetchPrintHtml,
    required this.onFetchPdfDownload,
  });

  static Future<void> show(
    BuildContext context, {
    required String title,
    required String subtitle,
    required FetchPrintHtmlUrls onFetchPrintHtml,
    required FetchPdfDownloadUrl onFetchPdfDownload,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => DocumentPrintDialog(
        title: title,
        subtitle: subtitle,
        onFetchPrintHtml: onFetchPrintHtml,
        onFetchPdfDownload: onFetchPdfDownload,
      ),
    );
  }

  @override
  State<DocumentPrintDialog> createState() => _DocumentPrintDialogState();
}

class _DocumentPrintDialogState extends State<DocumentPrintDialog> {
  String _selectedMode = 'a4';
  bool _isWorking = false;

  String get _format => _selectedMode == 'a4' ? 'a4' : 'thermal';
  String get _paperWidth => _selectedMode == 'thermal_58' ? '58mm' : '80mm';

  Future<void> _launchAction(
      {required bool downloadPdf, bool previewOnly = false}) async {
    if (_isWorking) return;
    setState(() => _isWorking = true);
    try {
      String target = '';
      if (downloadPdf) {
        final res = await widget.onFetchPdfDownload(
          format: _format,
          paperWidth: _paperWidth,
        );
        target = res['pdf_url'] ?? '';
      } else {
        final res = await widget.onFetchPrintHtml(
          format: _format,
          paperWidth: _paperWidth,
        );
        target = previewOnly
            ? (res['html_url'] ?? '')
            : (res['print_url']?.isNotEmpty == true
                ? res['print_url']!
                : (res['html_url'] ?? ''));
      }

      if (target.isEmpty) {
        if (mounted)
          AppToast.error(context, 'Document URL could not be generated.');
        return;
      }

      final ok = await launchUrl(
        Uri.parse(target),
        mode: LaunchMode.externalApplication,
      );
      if (!ok && mounted) {
        if (!downloadPdf) {
          AppToast.warning(
            context,
            'Browser print unavailable. Downloading PDF instead...',
          );
          setState(() => _isWorking = false);
          await _launchAction(downloadPdf: true);
          return;
        }
        AppToast.error(context, 'Unable to open PDF download.');
      }
    } catch (e) {
      if (mounted) AppToast.error(context, e.toString());
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return AppFormDialog(
      title: widget.title,
      subtitle: widget.subtitle,
      icon: Icons.print_rounded,
      maxWidth: 500,
      actions: [
        OutlinedButton(
          onPressed: _isWorking ? null : () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
        OutlinedButton.icon(
          onPressed: _isWorking
              ? null
              : () => _launchAction(downloadPdf: false, previewOnly: true),
          icon: const Icon(Icons.open_in_new_rounded, size: 17),
          label: const Text('HTML Preview'),
        ),
        FilledButton.tonalIcon(
          onPressed: _isWorking ? null : () => _launchAction(downloadPdf: true),
          icon: const Icon(Icons.picture_as_pdf_outlined, size: 17),
          label: const Text('Download PDF'),
        ),
        FilledButton.icon(
          onPressed:
              _isWorking ? null : () => _launchAction(downloadPdf: false),
          icon: const Icon(Icons.print_outlined, size: 17),
          label: const Text('Print'),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Select Paper Format',
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'a4',
                label: Text('A4 (210mm)'),
                icon: Icon(Icons.description_outlined, size: 16),
              ),
              ButtonSegment(
                value: 'thermal_80',
                label: Text('Thermal 80mm'),
                icon: Icon(Icons.receipt_outlined, size: 16),
              ),
              ButtonSegment(
                value: 'thermal_58',
                label: Text('Thermal 58mm'),
                icon: Icon(Icons.receipt_long_outlined, size: 16),
              ),
            ],
            selected: {_selectedMode},
            onSelectionChanged: _isWorking
                ? null
                : (sel) {
                    if (sel.isNotEmpty) {
                      setState(() => _selectedMode = sel.first);
                    }
                  },
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle(context),
              borderRadius: AppRadius.mdAll,
              border: Border.all(color: AppColors.border(context)),
            ),
            child: Row(
              children: [
                Icon(Icons.verified_outlined, color: cs.primary, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Both HTML Print and PDF Download use the exact same backend template for consistent alignment, logos, and page breaks.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: cs.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_isWorking) ...[
            const SizedBox(height: 14),
            const LinearProgressIndicator(minHeight: 3),
          ],
        ],
      ),
    );
  }
}
