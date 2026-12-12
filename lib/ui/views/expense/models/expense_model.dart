import 'package:dockrent_app/models/common/paginated_result.dart';
import 'package:dockrent_app/core/network/api_response.dart';

class ExpenseAttachmentSelection {
  final String fileName;
  final List<int> bytes;
  final String? mimeType;

  const ExpenseAttachmentSelection({
    required this.fileName,
    required this.bytes,
    this.mimeType,
  });

  int get sizeBytes => bytes.length;

  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
}

class ExpenseCategorySummary {
  final int id;
  final String name;

  const ExpenseCategorySummary({required this.id, required this.name});

  factory ExpenseCategorySummary.fromJson(Map<String, dynamic> json) {
    return ExpenseCategorySummary(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
    );
  }
}

class ExpensePaymentMethodSummary {
  final int id;
  final String name;
  final String? type;

  const ExpensePaymentMethodSummary({
    required this.id,
    required this.name,
    this.type,
  });

  factory ExpensePaymentMethodSummary.fromJson(Map<String, dynamic> json) {
    return ExpensePaymentMethodSummary(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      type: json['type'] as String?,
    );
  }
}

class ExpenseVendorSummary {
  final int id;
  final String vendorCode;
  final String name;

  const ExpenseVendorSummary({
    required this.id,
    this.vendorCode = '',
    required this.name,
  });

  factory ExpenseVendorSummary.fromJson(Map<String, dynamic> json) {
    return ExpenseVendorSummary(
      id: (json['id'] as num?)?.toInt() ?? 0,
      vendorCode: (json['vendor_code'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
    );
  }
}

class ExpenseModel {
  final int id;
  final int? companyId;
  final int expenseCategoryId;
  final String expenseNumber;
  final String expenseDate;
  final double amount;
  final double taxAmount;
  final double totalAmount;
  final int? paymentMethodId;
  final int? financialAccountId;
  final int? financialTransactionId;
  final int? vendorId;
  final String? referenceNumber;
  final String? notes;
  final String? billAttachmentPath;
  final String? billAttachmentOriginalName;
  final String? billAttachmentMimeType;
  final int? billAttachmentSize;
  final ExpenseCategorySummary? category;
  final ExpensePaymentMethodSummary? paymentMethod;
  final ExpenseVendorSummary? vendor;
  final String? creatorName;
  final DateTime? createdAt;

  const ExpenseModel({
    required this.id,
    this.companyId,
    required this.expenseCategoryId,
    this.expenseNumber = '',
    this.expenseDate = '',
    this.amount = 0.0,
    this.taxAmount = 0.0,
    this.totalAmount = 0.0,
    this.paymentMethodId,
    this.financialAccountId,
    this.financialTransactionId,
    this.vendorId,
    this.referenceNumber,
    this.notes,
    this.billAttachmentPath,
    this.billAttachmentOriginalName,
    this.billAttachmentMimeType,
    this.billAttachmentSize,
    this.category,
    this.paymentMethod,
    this.vendor,
    this.creatorName,
    this.createdAt,
  });

  bool get hasAttachment =>
      (billAttachmentOriginalName != null &&
          billAttachmentOriginalName!.isNotEmpty) ||
      (billAttachmentPath != null && billAttachmentPath!.isNotEmpty);

  String get formattedAmount => amount.toStringAsFixed(2);
  String get formattedTaxAmount => taxAmount.toStringAsFixed(2);
  String get formattedTotalAmount => totalAmount.toStringAsFixed(2);

  String get formattedAttachmentSize {
    final size = billAttachmentSize;
    if (size == null) return '';
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)} KB';
    return '${(size / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  static double _parseDouble(dynamic raw, [double fallback = 0.0]) {
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw?.toString() ?? '') ?? fallback;
  }

  factory ExpenseModel.fromJson(Map<String, dynamic> json) {
    final rawCategory = json['category'];
    final rawPm = json['payment_method'];
    final rawVendor = json['vendor'];
    final rawCreator = json['creator'];
    final rawCreatedAt = json['created_at'] as String?;

    return ExpenseModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['company_id'] as num?)?.toInt(),
      expenseCategoryId: (json['expense_category_id'] as num?)?.toInt() ?? 0,
      expenseNumber: (json['expense_number'] as String?) ?? '',
      expenseDate: (json['expense_date'] as String?) ?? '',
      amount: _parseDouble(json['amount']),
      taxAmount: _parseDouble(json['tax_amount']),
      totalAmount: _parseDouble(json['total_amount']),
      paymentMethodId: (json['payment_method_id'] as num?)?.toInt(),
      financialAccountId: (json['financial_account_id'] as num?)?.toInt(),
      financialTransactionId:
          (json['financial_transaction_id'] as num?)?.toInt(),
      vendorId: (json['vendor_id'] as num?)?.toInt(),
      referenceNumber: json['reference_number'] as String?,
      notes: json['notes'] as String?,
      billAttachmentPath: json['bill_attachment_path'] as String?,
      billAttachmentOriginalName:
          json['bill_attachment_original_name'] as String?,
      billAttachmentMimeType: json['bill_attachment_mime_type'] as String?,
      billAttachmentSize: (json['bill_attachment_size'] as num?)?.toInt(),
      category: rawCategory is Map<String, dynamic>
          ? ExpenseCategorySummary.fromJson(rawCategory)
          : null,
      paymentMethod: rawPm is Map<String, dynamic>
          ? ExpensePaymentMethodSummary.fromJson(rawPm)
          : null,
      vendor: rawVendor is Map<String, dynamic>
          ? ExpenseVendorSummary.fromJson(rawVendor)
          : null,
      creatorName: rawCreator is Map<String, dynamic>
          ? rawCreator['name'] as String?
          : null,
      createdAt: rawCreatedAt != null ? DateTime.tryParse(rawCreatedAt) : null,
    );
  }
}

class ExpenseCategoryBreakdown {
  final int expenseCategoryId;
  final String categoryName;
  final double totalAmount;
  final int count;

  const ExpenseCategoryBreakdown({
    required this.expenseCategoryId,
    required this.categoryName,
    this.totalAmount = 0.0,
    this.count = 0,
  });

  String get formattedTotalAmount => totalAmount.toStringAsFixed(2);

  factory ExpenseCategoryBreakdown.fromJson(Map<String, dynamic> json) {
    final rawTotal = json['total_amount'];
    return ExpenseCategoryBreakdown(
      expenseCategoryId: (json['expense_category_id'] as num?)?.toInt() ?? 0,
      categoryName: (json['category_name'] as String?) ?? '',
      totalAmount: rawTotal is num
          ? rawTotal.toDouble()
          : double.tryParse(rawTotal?.toString() ?? '') ?? 0.0,
      count: (json['count'] as num?)?.toInt() ?? 0,
    );
  }
}

class ExpensePaymentMethodBreakdown {
  final int? paymentMethodId;
  final String paymentMethodName;
  final double totalAmount;
  final int count;

  const ExpensePaymentMethodBreakdown({
    this.paymentMethodId,
    required this.paymentMethodName,
    this.totalAmount = 0.0,
    this.count = 0,
  });

  String get formattedTotalAmount => totalAmount.toStringAsFixed(2);

  factory ExpensePaymentMethodBreakdown.fromJson(Map<String, dynamic> json) {
    final rawTotal = json['total_amount'];
    return ExpensePaymentMethodBreakdown(
      paymentMethodId: (json['payment_method_id'] as num?)?.toInt(),
      paymentMethodName: (json['payment_method_name'] as String?) ?? '',
      totalAmount: rawTotal is num
          ? rawTotal.toDouble()
          : double.tryParse(rawTotal?.toString() ?? '') ?? 0.0,
      count: (json['count'] as num?)?.toInt() ?? 0,
    );
  }
}

class ExpenseSummaryModel {
  final double selectedPeriodTotal;
  final double currentMonthTotal;
  final double previousMonthTotal;
  final int expenseCount;
  final List<ExpenseCategoryBreakdown> categoryTotals;
  final List<ExpensePaymentMethodBreakdown> paymentMethodTotals;

  const ExpenseSummaryModel({
    this.selectedPeriodTotal = 0.0,
    this.currentMonthTotal = 0.0,
    this.previousMonthTotal = 0.0,
    this.expenseCount = 0,
    this.categoryTotals = const [],
    this.paymentMethodTotals = const [],
  });

  String get formattedSelectedPeriodTotal =>
      selectedPeriodTotal.toStringAsFixed(2);
  String get formattedCurrentMonthTotal => currentMonthTotal.toStringAsFixed(2);
  String get formattedPreviousMonthTotal =>
      previousMonthTotal.toStringAsFixed(2);

  static double _parseDouble(dynamic raw, [double fallback = 0.0]) {
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw?.toString() ?? '') ?? fallback;
  }

  factory ExpenseSummaryModel.fromJson(Map<String, dynamic> json) {
    final rawCats = json['category_totals'];
    final rawPms = json['payment_method_totals'];

    return ExpenseSummaryModel(
      selectedPeriodTotal: _parseDouble(json['selected_period_total']),
      currentMonthTotal: _parseDouble(json['current_month_total']),
      previousMonthTotal: _parseDouble(json['previous_month_total']),
      expenseCount: (json['expense_count'] as num?)?.toInt() ?? 0,
      categoryTotals: rawCats is List
          ? rawCats
              .whereType<Map<String, dynamic>>()
              .map(ExpenseCategoryBreakdown.fromJson)
              .toList()
          : const [],
      paymentMethodTotals: rawPms is List
          ? rawPms
              .whereType<Map<String, dynamic>>()
              .map(ExpensePaymentMethodBreakdown.fromJson)
              .toList()
          : const [],
    );
  }
}

class ExpenseReportModel {
  final double totalAmount;
  final int expenseCount;
  final List<ExpenseCategoryBreakdown> categoryBreakdown;
  final List<ExpensePaymentMethodBreakdown> paymentMethodBreakdown;
  final PaginatedResult<ExpenseModel> records;

  const ExpenseReportModel({
    this.totalAmount = 0.0,
    this.expenseCount = 0,
    this.categoryBreakdown = const [],
    this.paymentMethodBreakdown = const [],
    this.records = const PaginatedResult(
      items: [],
      meta: ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 0),
    ),
  });

  String get formattedTotalAmount => totalAmount.toStringAsFixed(2);

  factory ExpenseReportModel.fromJson(
    Map<String, dynamic> json,
    ApiMeta? meta,
  ) {
    final summary = (json['summary'] as Map<String, dynamic>?) ?? const {};
    final rawTotal = summary['total_amount'];
    final rawCats = json['category_breakdown'];
    final rawPms = json['payment_method_breakdown'];
    final rawRecords = json['records'];

    final recordsList = rawRecords is List
        ? rawRecords
            .whereType<Map<String, dynamic>>()
            .map(ExpenseModel.fromJson)
            .toList()
        : const <ExpenseModel>[];

    return ExpenseReportModel(
      totalAmount: rawTotal is num
          ? rawTotal.toDouble()
          : double.tryParse(rawTotal?.toString() ?? '') ?? 0.0,
      expenseCount: (summary['expense_count'] as num?)?.toInt() ?? 0,
      categoryBreakdown: rawCats is List
          ? rawCats
              .whereType<Map<String, dynamic>>()
              .map(ExpenseCategoryBreakdown.fromJson)
              .toList()
          : const [],
      paymentMethodBreakdown: rawPms is List
          ? rawPms
              .whereType<Map<String, dynamic>>()
              .map(ExpensePaymentMethodBreakdown.fromJson)
              .toList()
          : const [],
      records: PaginatedResult(
        items: recordsList,
        meta: meta ??
            ApiMeta(
              currentPage: 1,
              lastPage: 1,
              perPage: 15,
              total: recordsList.length,
            ),
      ),
    );
  }
}
