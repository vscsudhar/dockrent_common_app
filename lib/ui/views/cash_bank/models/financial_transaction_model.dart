import 'package:dockrent_app/core/network/api_response.dart';

class FinancialTransactionEntryModel {
  final int id;
  final int financialTransactionId;
  final int? financialAccountId;
  final String? accountName;
  final String? accountCode;
  final String? accountType;
  final String? counterpartyAccountCode;
  final String entrySide;
  final double debitAmount;
  final double creditAmount;
  final double? runningBalance;
  final String? notes;
  final FinancialTransactionHeader? transaction;

  const FinancialTransactionEntryModel({
    required this.id,
    required this.financialTransactionId,
    this.financialAccountId,
    this.accountName,
    this.accountCode,
    this.accountType,
    this.counterpartyAccountCode,
    required this.entrySide,
    this.debitAmount = 0.0,
    this.creditAmount = 0.0,
    this.runningBalance,
    this.notes,
    this.transaction,
  });

  factory FinancialTransactionEntryModel.fromJson(Map<String, dynamic> json) {
    final acc = json['account'];
    final tx = json['transaction'];
    return FinancialTransactionEntryModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      financialTransactionId:
          (json['financial_transaction_id'] as num?)?.toInt() ?? 0,
      financialAccountId: (json['financial_account_id'] as num?)?.toInt(),
      accountName:
          acc is Map<String, dynamic> ? acc['account_name'] as String? : null,
      accountCode:
          acc is Map<String, dynamic> ? acc['account_code'] as String? : null,
      accountType:
          acc is Map<String, dynamic> ? acc['account_type'] as String? : null,
      counterpartyAccountCode: json['counterparty_account_code'] as String?,
      entrySide: (json['entry_side'] as String?) ?? 'debit',
      debitAmount: _toDouble(json['debit_amount']),
      creditAmount: _toDouble(json['credit_amount']),
      runningBalance: json['running_balance'] != null
          ? _toDouble(json['running_balance'])
          : null,
      notes: json['notes'] as String?,
      transaction: tx is Map<String, dynamic>
          ? FinancialTransactionHeader.fromJson(tx)
          : null,
    );
  }
}

class FinancialTransactionHeader {
  final int id;
  final String transactionNumber;
  final String transactionDate;
  final String transactionType;
  final String status;
  final double totalAmount;
  final String? sourceType;
  final int? sourceId;
  final String? paymentMethodName;
  final String? referenceNumber;
  final String? description;
  final String? notes;
  final String? creatorName;

  const FinancialTransactionHeader({
    required this.id,
    required this.transactionNumber,
    required this.transactionDate,
    required this.transactionType,
    required this.status,
    required this.totalAmount,
    this.sourceType,
    this.sourceId,
    this.paymentMethodName,
    this.referenceNumber,
    this.description,
    this.notes,
    this.creatorName,
  });

  factory FinancialTransactionHeader.fromJson(Map<String, dynamic> json) {
    final pm = json['payment_method'];
    final creator = json['creator'];
    return FinancialTransactionHeader(
      id: (json['id'] as num?)?.toInt() ?? 0,
      transactionNumber: (json['transaction_number'] as String?) ?? '',
      transactionDate: (json['transaction_date'] as String?) ?? '',
      transactionType: (json['transaction_type'] as String?) ?? '',
      status: (json['status'] as String?) ?? 'posted',
      totalAmount: _toDouble(json['total_amount']),
      sourceType: json['source_type'] as String?,
      sourceId: (json['source_id'] as num?)?.toInt(),
      paymentMethodName:
          pm is Map<String, dynamic> ? pm['name'] as String? : null,
      referenceNumber: json['reference_number'] as String?,
      description: json['description'] as String?,
      notes: json['notes'] as String?,
      creatorName:
          creator is Map<String, dynamic> ? creator['name'] as String? : null,
    );
  }
}

class FinancialTransactionModel {
  final int id;
  final int? companyId;
  final String transactionNumber;
  final String transactionDate;
  final String transactionType;
  final String status;
  final double totalAmount;
  final String? sourceType;
  final int? sourceId;
  final int? reversedTransactionId;
  final String? reversedTransactionNumber;
  final int? reversalTransactionId;
  final String? reversalTransactionNumber;
  final int? paymentMethodId;
  final String? paymentMethodName;
  final String? referenceNumber;
  final String? description;
  final String? notes;
  final String? creatorName;
  final String? reversedByName;
  final String? reversedAt;
  final List<FinancialTransactionEntryModel> entries;

  const FinancialTransactionModel({
    required this.id,
    this.companyId,
    required this.transactionNumber,
    required this.transactionDate,
    required this.transactionType,
    required this.status,
    required this.totalAmount,
    this.sourceType,
    this.sourceId,
    this.reversedTransactionId,
    this.reversedTransactionNumber,
    this.reversalTransactionId,
    this.reversalTransactionNumber,
    this.paymentMethodId,
    this.paymentMethodName,
    this.referenceNumber,
    this.description,
    this.notes,
    this.creatorName,
    this.reversedByName,
    this.reversedAt,
    this.entries = const [],
  });

  bool get isPosted => status == 'posted';
  bool get isReversed => status == 'reversed';
  bool get isReversal => transactionType == 'reversal';
  bool get canReverse =>
      isPosted && !isReversal && reversalTransactionId == null;

  String get typeLabel => switch (transactionType) {
        'opening_balance' => 'Opening Balance',
        'receipt' => 'Receipt',
        'payment' => 'Payment',
        'transfer' => 'Transfer',
        'adjustment_in' => 'Adjustment (+)',
        'adjustment_out' => 'Adjustment (-)',
        'reversal' => 'Reversal',
        _ => transactionType.toUpperCase(),
      };

  String get accountSummary {
    final accountEntries = entries.where((e) => e.accountName != null).toList();
    if (accountEntries.isEmpty) return '-';
    if (accountEntries.length == 1) return accountEntries.first.accountName!;
    final from = accountEntries
        .where((e) => e.creditAmount > 0)
        .map((e) => e.accountName!)
        .firstOrNull;
    final to = accountEntries
        .where((e) => e.debitAmount > 0)
        .map((e) => e.accountName!)
        .firstOrNull;
    if (from != null && to != null) return '$from → $to';
    return accountEntries.map((e) => e.accountName!).join(', ');
  }

  factory FinancialTransactionModel.fromJson(Map<String, dynamic> json) {
    final pm = json['payment_method'];
    final creator = json['creator'];
    final reversedBy = json['reversed_by'];
    final revOriginal = json['reversed_transaction'];
    final revTarget = json['reversal_transaction'];
    final rawEntries = json['entries'];

    return FinancialTransactionModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['company_id'] as num?)?.toInt(),
      transactionNumber: (json['transaction_number'] as String?) ?? '',
      transactionDate: (json['transaction_date'] as String?) ?? '',
      transactionType: (json['transaction_type'] as String?) ?? '',
      status: (json['status'] as String?) ?? 'posted',
      totalAmount: _toDouble(json['total_amount']),
      sourceType: json['source_type'] as String?,
      sourceId: (json['source_id'] as num?)?.toInt(),
      reversedTransactionId: (json['reversed_transaction_id'] as num?)?.toInt(),
      reversedTransactionNumber: revOriginal is Map<String, dynamic>
          ? revOriginal['transaction_number'] as String?
          : null,
      reversalTransactionId: (json['reversal_transaction_id'] as num?)?.toInt(),
      reversalTransactionNumber: revTarget is Map<String, dynamic>
          ? revTarget['transaction_number'] as String?
          : null,
      paymentMethodId: (json['payment_method_id'] as num?)?.toInt(),
      paymentMethodName:
          pm is Map<String, dynamic> ? pm['name'] as String? : null,
      referenceNumber: json['reference_number'] as String?,
      description: json['description'] as String?,
      notes: json['notes'] as String?,
      creatorName:
          creator is Map<String, dynamic> ? creator['name'] as String? : null,
      reversedByName: reversedBy is Map<String, dynamic>
          ? reversedBy['name'] as String?
          : null,
      reversedAt: json['reversed_at'] as String?,
      entries: rawEntries is List
          ? rawEntries
              .whereType<Map<String, dynamic>>()
              .map(FinancialTransactionEntryModel.fromJson)
              .toList()
          : const [],
    );
  }
}

class CashBankLedgerSummary {
  final double openingBalance;
  final double totalDebit;
  final double totalCredit;
  final double closingBalance;

  const CashBankLedgerSummary({
    this.openingBalance = 0.0,
    this.totalDebit = 0.0,
    this.totalCredit = 0.0,
    this.closingBalance = 0.0,
  });

  factory CashBankLedgerSummary.fromJson(Map<String, dynamic> json) {
    return CashBankLedgerSummary(
      openingBalance: _toDouble(json['opening_balance']),
      totalDebit: _toDouble(json['total_debit']),
      totalCredit: _toDouble(json['total_credit']),
      closingBalance: _toDouble(json['closing_balance']),
    );
  }
}

class CashBankLedgerResult {
  final CashBankLedgerSummary summary;
  final List<FinancialTransactionEntryModel> entries;
  final ApiMeta meta;

  const CashBankLedgerResult({
    required this.summary,
    required this.entries,
    required this.meta,
  });

  factory CashBankLedgerResult.fromJson(Map<String, dynamic> json) {
    final rawSummary = json['summary'];
    final rawEntries = json['entries'];
    final rawMeta = json['meta'];
    return CashBankLedgerResult(
      summary: rawSummary is Map<String, dynamic>
          ? CashBankLedgerSummary.fromJson(rawSummary)
          : const CashBankLedgerSummary(),
      entries: rawEntries is List
          ? rawEntries
              .whereType<Map<String, dynamic>>()
              .map(FinancialTransactionEntryModel.fromJson)
              .toList()
          : const [],
      meta: rawMeta is Map<String, dynamic>
          ? ApiMeta.fromJson(rawMeta)
          : const ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 0),
    );
  }
}

double _toDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0.0;
  return 0.0;
}
