import 'dart:typed_data';

import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/expense/models/expense_model.dart';
import 'package:dockrent_app/ui/widgets/confirm_delete_dialog.dart';
import 'package:flutter/material.dart';

class ExpenseDetailView extends StatefulWidget {
  final int expenseId;
  final Future<ExpenseModel> Function(int id) onLoad;
  final Future<List<int>> Function(int id) onDownloadAttachment;
  final Future<void> Function(ExpenseModel expense) onEdit;
  final Future<String?> Function(ExpenseModel expense) onDelete;

  const ExpenseDetailView({
    super.key,
    required this.expenseId,
    required this.onLoad,
    required this.onDownloadAttachment,
    required this.onEdit,
    required this.onDelete,
  });

  static Future<void> show(
    BuildContext context, {
    required int expenseId,
    required Future<ExpenseModel> Function(int id) onLoad,
    required Future<List<int>> Function(int id) onDownloadAttachment,
    required Future<void> Function(ExpenseModel expense) onEdit,
    required Future<String?> Function(ExpenseModel expense) onDelete,
  }) async {
    final width = MediaQuery.of(context).size.width;
    final isMobile = AppBreakpoints.isMobile(width);

    if (isMobile) {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => ExpenseDetailView(
          expenseId: expenseId,
          onLoad: onLoad,
          onDownloadAttachment: onDownloadAttachment,
          onEdit: onEdit,
          onDelete: onDelete,
        ),
      );
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680, maxHeight: 820),
          child: ExpenseDetailView(
            expenseId: expenseId,
            onLoad: onLoad,
            onDownloadAttachment: onDownloadAttachment,
            onEdit: onEdit,
            onDelete: onDelete,
          ),
        ),
      ),
    );
  }

  @override
  State<ExpenseDetailView> createState() => _ExpenseDetailViewState();
}

class _ExpenseDetailViewState extends State<ExpenseDetailView> {
  ExpenseModel? _expense;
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
      final result = await widget.onLoad(widget.expenseId);
      if (!mounted) return;
      setState(() {
        _expense = result;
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
        _error = 'Failed to load expense details.';
        _isLoading = false;
      });
    }
  }

  Future<void> _handleAttachment({required bool viewInline}) async {
    final expense = _expense;
    if (expense == null) return;

    setState(() => _isActing = true);
    try {
      final bytes = await widget.onDownloadAttachment(expense.id);
      if (!mounted) return;

      if (viewInline &&
          (expense.billAttachmentMimeType?.startsWith('image/') ?? false)) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => Dialog(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          expense.billAttachmentOriginalName ??
                              'Bill Attachment',
                          style: Theme.of(ctx).textTheme.titleMedium,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  verticalSpaceSmall,
                  Flexible(
                    child: Image.memory(
                      Uint8List.fromList(bytes),
                      fit: BoxFit.contain,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Downloaded ${expense.billAttachmentOriginalName ?? 'attachment'} (${bytes.length} bytes).',
            ),
          ),
        );
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to fetch bill attachment.')),
      );
    } finally {
      if (mounted) setState(() => _isActing = false);
    }
  }

  Future<void> _handleDelete(ExpenseModel expense) async {
    final confirmed = await ConfirmDeleteDialog.show(
      context,
      title: 'Delete Expense',
      message: 'Are you sure you want to delete "${expense.expenseNumber}"?',
    );
    if (!confirmed || !mounted) return;

    setState(() => _isActing = true);
    final error = await widget.onDelete(expense);
    if (!mounted) return;
    setState(() => _isActing = false);

    if (error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Expense deleted.')),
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
                    _expense?.expenseNumber ?? 'Expense Details',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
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
            else if (_expense != null)
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _DetailLine(
                        label: 'Expense Date',
                        value: _expense!.expenseDate,
                      ),
                      _DetailLine(
                        label: 'Category',
                        value: _expense!.category?.name ??
                            '#${_expense!.expenseCategoryId}',
                      ),
                      _DetailLine(
                        label: 'Payment Method',
                        value: _expense!.paymentMethod?.name ?? '—',
                      ),
                      _DetailLine(
                        label: 'Vendor',
                        value: _expense!.vendor?.name ?? '—',
                      ),
                      _DetailLine(
                        label: 'Reference Number',
                        value: _expense!.referenceNumber ?? '—',
                      ),
                      _DetailLine(
                        label: 'Amount',
                        value: _expense!.formattedAmount,
                      ),
                      _DetailLine(
                        label: 'Tax Amount',
                        value: _expense!.formattedTaxAmount,
                      ),
                      _DetailLine(
                        label: 'Total Amount',
                        value: _expense!.formattedTotalAmount,
                        isBold: true,
                      ),
                      if (_expense!.notes != null &&
                          _expense!.notes!.isNotEmpty)
                        _DetailLine(label: 'Notes', value: _expense!.notes!),
                      if (_expense!.createdAt != null)
                        _DetailLine(
                          label: 'Created Date',
                          value: _expense!.createdAt!
                              .toLocal()
                              .toString()
                              .split('.')
                              .first,
                        ),
                      if (_expense!.hasAttachment) ...[
                        verticalSpaceMedium,
                        Card(
                          child: ListTile(
                            leading: const Icon(Icons.attach_file),
                            title: Text(
                              _expense!.billAttachmentOriginalName ??
                                  'Bill Attachment',
                            ),
                            subtitle: Text(
                              _expense!.formattedAttachmentSize.isNotEmpty
                                  ? _expense!.formattedAttachmentSize
                                  : (_expense!.billAttachmentMimeType ?? ''),
                            ),
                            trailing: Wrap(
                              spacing: 4,
                              children: [
                                TextButton(
                                  onPressed: _isActing
                                      ? null
                                      : () => _handleAttachment(
                                            viewInline: true,
                                          ),
                                  child: const Text('View'),
                                ),
                                IconButton(
                                  tooltip: 'Download Attachment',
                                  onPressed: _isActing
                                      ? null
                                      : () => _handleAttachment(
                                            viewInline: false,
                                          ),
                                  icon: const Icon(Icons.download_outlined),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      verticalSpaceMedium,
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.end,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _isActing
                                ? null
                                : () async {
                                    await widget.onEdit(_expense!);
                                    if (mounted) await _load();
                                  },
                            icon: const Icon(Icons.edit_outlined),
                            label: const Text('Edit'),
                          ),
                          TextButton.icon(
                            onPressed: _isActing
                                ? null
                                : () => _handleDelete(_expense!),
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
                      ),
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

class _DetailLine extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;

  const _DetailLine({
    required this.label,
    required this.value,
    this.isBold = false,
  });

  @override
  Widget build(BuildContext context) {
    final style = isBold
        ? Theme.of(context)
            .textTheme
            .titleMedium
            ?.copyWith(fontWeight: FontWeight.w700)
        : Theme.of(context).textTheme.bodyMedium;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
          Expanded(child: Text(value, style: style)),
        ],
      ),
    );
  }
}
