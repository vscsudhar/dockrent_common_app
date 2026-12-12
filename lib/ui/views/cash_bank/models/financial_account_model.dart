class FinancialAccountModel {
  static const List<String> allowedTypes = ['cash', 'bank'];

  final int id;
  final int? companyId;
  final String accountName;
  final String accountCode;
  final String accountType;
  final String? bankName;
  final String? accountNumber;
  final String? ifscSwift;
  final String? branchName;
  final double openingBalance;
  final String? openingBalanceDate;
  final double currentBalance;
  final bool allowNegativeBalance;
  final bool isDefault;
  final bool isActive;
  final String? notes;
  final String? creatorName;

  const FinancialAccountModel({
    required this.id,
    this.companyId,
    required this.accountName,
    required this.accountCode,
    required this.accountType,
    this.bankName,
    this.accountNumber,
    this.ifscSwift,
    this.branchName,
    this.openingBalance = 0.0,
    this.openingBalanceDate,
    this.currentBalance = 0.0,
    this.allowNegativeBalance = false,
    this.isDefault = false,
    this.isActive = true,
    this.notes,
    this.creatorName,
  });

  bool get isCash => accountType == 'cash';
  bool get isBank => accountType == 'bank';

  String get typeLabel => isCash ? 'Cash' : 'Bank';

  String get displayLabel => '$accountName ($accountCode)';

  String get formattedCurrentBalance => currentBalance.toStringAsFixed(2);
  String get formattedOpeningBalance => openingBalance.toStringAsFixed(2);

  factory FinancialAccountModel.fromJson(Map<String, dynamic> json) {
    final creator = json['creator'];
    return FinancialAccountModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['company_id'] as num?)?.toInt(),
      accountName: (json['account_name'] as String?) ?? '',
      accountCode: (json['account_code'] as String?) ?? '',
      accountType: (json['account_type'] as String?) ?? 'cash',
      bankName: json['bank_name'] as String?,
      accountNumber: json['account_number'] as String?,
      ifscSwift: json['ifsc_swift'] as String?,
      branchName: json['branch_name'] as String?,
      openingBalance: _toDouble(json['opening_balance']),
      openingBalanceDate: json['opening_balance_date'] as String?,
      currentBalance: _toDouble(json['current_balance']),
      allowNegativeBalance: json['allow_negative_balance'] == true,
      isDefault: json['is_default'] == true,
      isActive: json['is_active'] is bool ? json['is_active'] as bool : true,
      notes: json['notes'] as String?,
      creatorName:
          creator is Map<String, dynamic> ? creator['name'] as String? : null,
    );
  }
}

class AccountSummaryItemModel {
  final int id;
  final String accountName;
  final String accountCode;
  final String accountType;
  final bool isActive;
  final bool isDefault;
  final bool allowNegativeBalance;
  final double openingBalance;
  final double totalInflow;
  final double totalOutflow;
  final double closingBalance;
  final double currentBalance;

  const AccountSummaryItemModel({
    required this.id,
    required this.accountName,
    required this.accountCode,
    required this.accountType,
    this.isActive = true,
    this.isDefault = false,
    this.allowNegativeBalance = false,
    this.openingBalance = 0.0,
    this.totalInflow = 0.0,
    this.totalOutflow = 0.0,
    this.closingBalance = 0.0,
    this.currentBalance = 0.0,
  });

  factory AccountSummaryItemModel.fromJson(Map<String, dynamic> json) {
    return AccountSummaryItemModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      accountName: (json['account_name'] as String?) ?? '',
      accountCode: (json['account_code'] as String?) ?? '',
      accountType: (json['account_type'] as String?) ?? 'cash',
      isActive: json['is_active'] is bool ? json['is_active'] as bool : true,
      isDefault: json['is_default'] == true,
      allowNegativeBalance: json['allow_negative_balance'] == true,
      openingBalance: _toDouble(json['opening_balance']),
      totalInflow: _toDouble(json['total_inflow']),
      totalOutflow: _toDouble(json['total_outflow']),
      closingBalance: _toDouble(json['closing_balance']),
      currentBalance: _toDouble(json['current_balance']),
    );
  }
}

class CashBankSummaryModel {
  final double totalCashBalance;
  final double totalBankBalance;
  final double totalBalance;
  final int activeAccountCount;
  final List<AccountSummaryItemModel> accounts;

  const CashBankSummaryModel({
    this.totalCashBalance = 0.0,
    this.totalBankBalance = 0.0,
    this.totalBalance = 0.0,
    this.activeAccountCount = 0,
    this.accounts = const [],
  });

  factory CashBankSummaryModel.fromJson(Map<String, dynamic> json) {
    final rawAccounts = json['accounts'];
    return CashBankSummaryModel(
      totalCashBalance: _toDouble(json['total_cash_balance']),
      totalBankBalance: _toDouble(json['total_bank_balance']),
      totalBalance: _toDouble(json['total_balance']),
      activeAccountCount: (json['active_account_count'] as num?)?.toInt() ?? 0,
      accounts: rawAccounts is List
          ? rawAccounts
              .whereType<Map<String, dynamic>>()
              .map(AccountSummaryItemModel.fromJson)
              .toList()
          : const [],
    );
  }
}

double _toDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0.0;
  return 0.0;
}
