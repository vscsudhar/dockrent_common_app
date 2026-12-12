import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:dockrent_app/ui/common/ui_helpers.dart';
import 'package:dockrent_app/ui/views/cash_bank/models/financial_account_model.dart';
import 'package:dockrent_app/ui/views/expense/models/expense_category_model.dart';
import 'package:dockrent_app/ui/views/expense/models/expense_model.dart';
import 'package:dockrent_app/ui/views/masters/models/payment_method_model.dart';
import 'package:dockrent_app/ui/views/vendors/models/vendor_model.dart';
import 'package:dockrent_app/ui/widgets/app_dialogs.dart';
import 'package:flutter/material.dart';

typedef SaveExpenseCallback = Future<ExpenseModel> Function({
  int? id,
  required int expenseCategoryId,
  required String expenseDate,
  required double amount,
  double taxAmount,
  int? paymentMethodId,
  int? financialAccountId,
  int? vendorId,
  String? referenceNumber,
  String? notes,
  ExpenseAttachmentSelection? attachment,
  bool removeAttachment,
  ProgressCallback? onSendProgress,
});

typedef PickAttachmentCallback = Future<ExpenseAttachmentSelection?> Function();

class ExpenseFormView extends StatefulWidget {
  static const int maxAttachmentBytes = 5 * 1024 * 1024;
  static const List<String> allowedExtensions = ['pdf', 'jpg', 'jpeg', 'png'];

  final ExpenseModel? expense;
  final List<ExpenseCategoryModel> categories;
  final List<PaymentMethodModel> paymentMethods;
  final List<FinancialAccountModel> financialAccounts;
  final List<VendorModel> vendors;
  final SaveExpenseCallback onSave;
  final PickAttachmentCallback? onPickAttachment;
  final Future<ExpenseCategoryModel?> Function(BuildContext context)?
      onCreateCategory;

  const ExpenseFormView({
    super.key,
    this.expense,
    required this.categories,
    required this.paymentMethods,
    this.financialAccounts = const [],
    required this.vendors,
    required this.onSave,
    this.onPickAttachment,
    this.onCreateCategory,
  });

  static Future<bool> show(
    BuildContext context, {
    ExpenseModel? expense,
    required List<ExpenseCategoryModel> categories,
    required List<PaymentMethodModel> paymentMethods,
    List<FinancialAccountModel> financialAccounts = const [],
    required List<VendorModel> vendors,
    required SaveExpenseCallback onSave,
    PickAttachmentCallback? onPickAttachment,
    Future<ExpenseCategoryModel?> Function(BuildContext context)?
        onCreateCategory,
  }) async {
    final width = MediaQuery.of(context).size.width;
    final isMobile = AppBreakpoints.isMobile(width);

    if (isMobile) {
      final result = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (ctx) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: ExpenseFormView(
            expense: expense,
            categories: categories,
            paymentMethods: paymentMethods,
            financialAccounts: financialAccounts,
            vendors: vendors,
            onSave: onSave,
            onPickAttachment: onPickAttachment,
            onCreateCategory: onCreateCategory,
          ),
        ),
      );
      return result == true;
    }

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720, maxHeight: 840),
          child: ExpenseFormView(
            expense: expense,
            categories: categories,
            paymentMethods: paymentMethods,
            financialAccounts: financialAccounts,
            vendors: vendors,
            onSave: onSave,
            onPickAttachment: onPickAttachment,
            onCreateCategory: onCreateCategory,
          ),
        ),
      ),
    );
    return result == true;
  }

  @override
  State<ExpenseFormView> createState() => _ExpenseFormViewState();
}

class _ExpenseFormViewState extends State<ExpenseFormView> {
  late List<ExpenseCategoryModel> _categories;
  late final TextEditingController _dateController;
  late final TextEditingController _amountController;
  late final TextEditingController _taxController;
  late final TextEditingController _referenceController;
  late final TextEditingController _notesController;

  int? _categoryId;
  int? _paymentMethodId;
  int? _financialAccountId;
  int? _vendorId;
  ExpenseAttachmentSelection? _selectedAttachment;
  bool _removeExistingAttachment = false;
  bool _isSaving = false;
  double? _uploadProgress;
  String? _generalError;
  Map<String, String> _fieldErrors = const {};

  bool get _isEditing => widget.expense != null;

  @override
  void initState() {
    super.initState();
    final e = widget.expense;
    final now = DateTime.now();
    final today =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    _categories = List<ExpenseCategoryModel>.of(widget.categories);

    _categoryId = e?.expenseCategoryId ??
        (_categories.isNotEmpty ? _categories.first.id : null);
    _paymentMethodId = e?.paymentMethodId;
    _financialAccountId = e?.financialAccountId;
    _vendorId = e?.vendorId;
    _dateController = TextEditingController(text: e?.expenseDate ?? today);
    _amountController = TextEditingController(
      text: e != null ? e.formattedAmount : '',
    );
    _taxController = TextEditingController(
      text: e != null ? e.formattedTaxAmount : '0.00',
    );
    _referenceController =
        TextEditingController(text: e?.referenceNumber ?? '');
    _notesController = TextEditingController(text: e?.notes ?? '');
  }

  @override
  void dispose() {
    _dateController.dispose();
    _amountController.dispose();
    _taxController.dispose();
    _referenceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  double get _calculatedTotal {
    final amount = double.tryParse(_amountController.text.trim()) ?? 0.0;
    final tax = double.tryParse(_taxController.text.trim()) ?? 0.0;
    return (amount > 0 ? amount : 0.0) + (tax > 0 ? tax : 0.0);
  }

  String? _validateAttachment(ExpenseAttachmentSelection file) {
    final parts = file.fileName.toLowerCase().split('.');
    final ext = parts.length > 1 ? parts.last : '';
    if (!ExpenseFormView.allowedExtensions.contains(ext)) {
      return 'Only PDF, JPG, JPEG, and PNG files are allowed.';
    }
    if (file.sizeBytes > ExpenseFormView.maxAttachmentBytes) {
      return 'Attachment must not exceed 5 MB.';
    }
    return null;
  }

  Future<void> _pickAttachment() async {
    ExpenseAttachmentSelection? picked;
    if (widget.onPickAttachment != null) {
      picked = await widget.onPickAttachment!();
    } else {
      picked = await _promptLocalFilePath();
    }

    if (picked == null || !mounted) return;
    final error = _validateAttachment(picked);
    if (error != null) {
      setState(() {
        _fieldErrors = {..._fieldErrors, 'bill_attachment': error};
      });
      return;
    }

    setState(() {
      _selectedAttachment = picked;
      _removeExistingAttachment = false;
      final nextErrors = Map<String, String>.from(_fieldErrors);
      nextErrors.remove('bill_attachment');
      _fieldErrors = nextErrors;
    });
  }

  Future<ExpenseAttachmentSelection?> _promptLocalFilePath() async {
    final controller = TextEditingController();
    final path = await showDialog<String>(
      context: context,
      builder: (ctx) => AppFormDialog(
        title: 'Attach Bill File',
        subtitle: 'Supported formats: PDF, JPG, PNG',
        icon: Icons.attach_file_rounded,
        maxWidth: 460,
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('Attach'),
          ),
        ],
        child: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'File Path (PDF, JPG, PNG)',
            hintText: r'C:\path\to\receipt.pdf',
          ),
        ),
      ),
    );
    controller.dispose();
    if (path == null || path.isEmpty) return null;

    final file = File(path);
    if (!await file.exists()) {
      if (mounted) {
        setState(() {
          _fieldErrors = {
            ..._fieldErrors,
            'bill_attachment': 'Selected file could not be read.',
          };
        });
      }
      return null;
    }
    final bytes = await file.readAsBytes();
    final name = file.uri.pathSegments.isNotEmpty
        ? file.uri.pathSegments.last
        : 'attachment';
    return ExpenseAttachmentSelection(fileName: name, bytes: bytes);
  }

  Future<void> _submit() async {
    if (_isSaving) return;

    final clientErrors = <String, String>{};
    if (_categoryId == null) {
      clientErrors['expense_category_id'] = 'Expense category is required.';
    }
    final date = _dateController.text.trim();
    if (date.isEmpty) {
      clientErrors['expense_date'] = 'Expense date is required.';
    }
    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      clientErrors['amount'] = 'Amount must be greater than 0.';
    }
    final taxRaw = _taxController.text.trim();
    final tax = taxRaw.isEmpty ? 0.0 : double.tryParse(taxRaw);
    if (tax == null || tax < 0) {
      clientErrors['tax_amount'] = 'Tax amount must be 0 or greater.';
    }
    if (_selectedAttachment != null) {
      final attachErr = _validateAttachment(_selectedAttachment!);
      if (attachErr != null) {
        clientErrors['bill_attachment'] = attachErr;
      }
    }

    if (clientErrors.isNotEmpty) {
      setState(() {
        _fieldErrors = clientErrors;
        _generalError = null;
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _uploadProgress = _selectedAttachment != null ? 0.0 : null;
      _generalError = null;
      _fieldErrors = const {};
    });

    try {
      await widget.onSave(
        id: widget.expense?.id,
        expenseCategoryId: _categoryId!,
        expenseDate: date,
        amount: amount!,
        taxAmount: tax!,
        paymentMethodId: _paymentMethodId,
        financialAccountId: _financialAccountId,
        vendorId: _vendorId,
        referenceNumber: _referenceController.text,
        notes: _notesController.text,
        attachment: _selectedAttachment,
        removeAttachment: _removeExistingAttachment,
        onSendProgress: (sent, total) {
          if (mounted && total > 0) {
            setState(() => _uploadProgress = sent / total);
          }
        },
      );
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      final mapped = <String, String>{};
      for (final entry in e.errors.entries) {
        if (entry.value.isNotEmpty) {
          mapped[entry.key] = entry.value.first;
        }
      }
      setState(() {
        _fieldErrors = mapped;
        if (mapped.isEmpty || e.statusCode != 422) {
          _generalError = e.message;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _generalError = 'Failed to save expense.');
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _uploadProgress = null;
        });
      }
    }
  }

  Widget _pair(double maxWidth, Widget left, Widget right) {
    if (maxWidth >= 520) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: left),
          horizontalSpaceSmall,
          Expanded(child: right),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [left, verticalSpaceSmall, right],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasExisting =
        !_removeExistingAttachment && (widget.expense?.hasAttachment ?? false);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final maxWidth = constraints.maxWidth;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _isEditing ? 'Edit Expense' : 'Add Expense',
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      onPressed: _isSaving
                          ? null
                          : () => Navigator.of(context).pop(false),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                verticalSpaceSmall,
                if (_generalError != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _generalError!,
                      style: TextStyle(color: colorScheme.onErrorContainer),
                    ),
                  ),
                  verticalSpaceSmall,
                ],
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _pair(
                          maxWidth,
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<int?>(
                                  initialValue: _categoryId,
                                  isExpanded: true,
                                  decoration: InputDecoration(
                                    labelText: 'Expense Category *',
                                    errorText:
                                        _fieldErrors['expense_category_id'],
                                  ),
                                  items: _categories
                                      .map(
                                        (c) => DropdownMenuItem<int?>(
                                          value: c.id,
                                          child: Text(
                                            c.name,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: _isSaving
                                      ? null
                                      : (v) => setState(() => _categoryId = v),
                                ),
                              ),
                              if (widget.onCreateCategory != null) ...[
                                const SizedBox(width: 6),
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: IconButton(
                                    tooltip: 'Add Expense Category',
                                    onPressed: _isSaving
                                        ? null
                                        : () async {
                                            final created =
                                                await widget.onCreateCategory!(
                                                    context);
                                            if (created != null && mounted) {
                                              setState(() {
                                                if (!_categories.any(
                                                    (c) => c.id == created.id)) {
                                                  _categories.add(created);
                                                }
                                                _categoryId = created.id;
                                                _fieldErrors.remove(
                                                    'expense_category_id');
                                              });
                                            }
                                          },
                                    icon: const Icon(Icons.add_circle_outline),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          TextFormField(
                            controller: _dateController,
                            enabled: !_isSaving,
                            decoration: InputDecoration(
                              labelText: 'Expense Date (YYYY-MM-DD) *',
                              errorText: _fieldErrors['expense_date'],
                            ),
                          ),
                        ),
                        verticalSpaceSmall,
                        _pair(
                          maxWidth,
                          TextFormField(
                            controller: _amountController,
                            enabled: !_isSaving,
                            onChanged: (_) => setState(() {}),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Amount *',
                              errorText: _fieldErrors['amount'],
                            ),
                          ),
                          TextFormField(
                            controller: _taxController,
                            enabled: !_isSaving,
                            onChanged: (_) => setState(() {}),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Tax Amount',
                              errorText: _fieldErrors['tax_amount'],
                            ),
                          ),
                        ),
                        verticalSpaceSmall,
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              const Expanded(
                                child: Text('Estimated Total Amount'),
                              ),
                              Text(
                                _calculatedTotal.toStringAsFixed(2),
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        verticalSpaceSmall,
                        _pair(
                          maxWidth,
                          DropdownButtonFormField<int?>(
                            initialValue: _paymentMethodId,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: 'Payment Method',
                              errorText: _fieldErrors['payment_method_id'],
                            ),
                            items: [
                              const DropdownMenuItem<int?>(
                                value: null,
                                child: Text('None'),
                              ),
                              ...widget.paymentMethods.map(
                                (p) => DropdownMenuItem<int?>(
                                  value: p.id,
                                  child: Text(
                                    p.name,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                            onChanged: _isSaving
                                ? null
                                : (v) => setState(() => _paymentMethodId = v),
                          ),
                          DropdownButtonFormField<int?>(
                            initialValue: _vendorId,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: 'Vendor (Optional)',
                              errorText: _fieldErrors['vendor_id'],
                            ),
                            items: [
                              const DropdownMenuItem<int?>(
                                value: null,
                                child: Text('None'),
                              ),
                              ...widget.vendors.map(
                                (v) => DropdownMenuItem<int?>(
                                  value: v.id,
                                  child: Text(
                                    v.name,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                            onChanged: _isSaving
                                ? null
                                : (v) => setState(() => _vendorId = v),
                          ),
                        ),
                        if (widget.financialAccounts.isNotEmpty) ...[
                          verticalSpaceSmall,
                          DropdownButtonFormField<int?>(
                            initialValue: widget.financialAccounts
                                    .any((a) => a.id == _financialAccountId)
                                ? _financialAccountId
                                : null,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText:
                                  'Cash / Bank Account (Optional — auto-resolved from payment method)',
                              errorText: _fieldErrors['financial_account_id'],
                            ),
                            items: [
                              const DropdownMenuItem<int?>(
                                value: null,
                                child: Text('Auto-select from payment method'),
                              ),
                              ...widget.financialAccounts.map(
                                (a) => DropdownMenuItem<int?>(
                                  value: a.id,
                                  child: Text(
                                    '${a.displayLabel} • Bal: ${a.formattedCurrentBalance}',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                            onChanged: _isSaving
                                ? null
                                : (v) =>
                                    setState(() => _financialAccountId = v),
                          ),
                        ],
                        verticalSpaceSmall,
                        TextFormField(
                          controller: _referenceController,
                          enabled: !_isSaving,
                          decoration: InputDecoration(
                            labelText: 'Reference Number',
                            errorText: _fieldErrors['reference_number'],
                          ),
                        ),
                        verticalSpaceSmall,
                        TextFormField(
                          controller: _notesController,
                          enabled: !_isSaving,
                          maxLines: 2,
                          decoration: InputDecoration(
                            labelText: 'Notes',
                            errorText: _fieldErrors['notes'],
                          ),
                        ),
                        verticalSpaceMedium,
                        Text(
                          'Bill Attachment (PDF, JPG, PNG • Max 5 MB)',
                          style: theme.textTheme.titleSmall,
                        ),
                        verticalSpaceSmall,
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            OutlinedButton.icon(
                              onPressed: _isSaving ? null : _pickAttachment,
                              icon: const Icon(Icons.attach_file),
                              label: Text(
                                (_selectedAttachment != null || hasExisting)
                                    ? 'Replace Attachment'
                                    : 'Attach Bill',
                              ),
                            ),
                            if (_selectedAttachment != null)
                              Chip(
                                label: Text(
                                  '${_selectedAttachment!.fileName} (${_selectedAttachment!.formattedSize})',
                                ),
                                onDeleted: _isSaving
                                    ? null
                                    : () => setState(
                                          () => _selectedAttachment = null,
                                        ),
                              )
                            else if (hasExisting)
                              Chip(
                                label: Text(
                                  '${widget.expense!.billAttachmentOriginalName ?? 'Attached Bill'}'
                                  '${widget.expense!.formattedAttachmentSize.isNotEmpty ? ' (${widget.expense!.formattedAttachmentSize})' : ''}',
                                ),
                                onDeleted: _isSaving
                                    ? null
                                    : () => setState(
                                          () =>
                                              _removeExistingAttachment = true,
                                        ),
                              ),
                          ],
                        ),
                        if (_fieldErrors['bill_attachment'] != null) ...[
                          verticalSpaceTiny,
                          Text(
                            _fieldErrors['bill_attachment']!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.error,
                            ),
                          ),
                        ],
                        if (_uploadProgress != null) ...[
                          verticalSpaceSmall,
                          LinearProgressIndicator(value: _uploadProgress),
                        ],
                      ],
                    ),
                  ),
                ),
                verticalSpaceMedium,
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _isSaving
                          ? null
                          : () => Navigator.of(context).pop(false),
                      child: const Text('Cancel'),
                    ),
                    horizontalSpaceSmall,
                    FilledButton(
                      onPressed: _isSaving ? null : _submit,
                      child: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              _isEditing ? 'Save Changes' : 'Create Expense'),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
