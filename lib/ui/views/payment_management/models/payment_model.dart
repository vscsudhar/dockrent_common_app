import 'package:dockrent_app/ui/views/masters/models/payment_method_model.dart';

class PaymentPartySummary {
  final int id;
  final String code;
  final String name;
  final String? phone;

  const PaymentPartySummary({
    required this.id,
    this.code = '',
    required this.name,
    this.phone,
  });

  factory PaymentPartySummary.fromJson(
    Map<String, dynamic> json, {
    required String codeKey,
  }) {
    return PaymentPartySummary(
      id: (json['id'] as num?)?.toInt() ?? 0,
      code: (json[codeKey] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      phone: json['phone'] as String?,
    );
  }
}

class PaymentAllocationModel {
  final int id;
  final int? companyId;
  final int paymentId;
  final String documentType;
  final int documentId;
  final String? documentNumber;
  final double allocatedAmount;
  final DateTime? createdAt;

  const PaymentAllocationModel({
    required this.id,
    this.companyId,
    this.paymentId = 0,
    this.documentType = 'invoice',
    required this.documentId,
    this.documentNumber,
    this.allocatedAmount = 0.0,
    this.createdAt,
  });

  String get formattedAmount => allocatedAmount.toStringAsFixed(2);
  String get documentTypeLabel =>
      documentType == 'purchase' ? 'Purchase' : 'Invoice';

  static double _parseDouble(dynamic raw, [double fallback = 0.0]) {
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw?.toString() ?? '') ?? fallback;
  }

  factory PaymentAllocationModel.fromJson(Map<String, dynamic> json) {
    final rawCreatedAt = json['created_at'] as String?;
    return PaymentAllocationModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['company_id'] as num?)?.toInt(),
      paymentId: (json['payment_id'] as num?)?.toInt() ?? 0,
      documentType: (json['document_type'] as String?) ?? 'invoice',
      documentId: (json['document_id'] as num?)?.toInt() ?? 0,
      documentNumber: json['document_number'] as String?,
      allocatedAmount: _parseDouble(json['allocated_amount']),
      createdAt: rawCreatedAt != null ? DateTime.tryParse(rawCreatedAt) : null,
    );
  }
}

class PaymentTransactionModel {
  final int id;
  final int? companyId;
  final int paymentId;
  final int? paymentMethodId;
  final String paymentMethodName;
  final String paymentMode;
  final double amount;
  final String? referenceNumber;
  final String transactionDate;
  final String? notes;
  final PaymentMethodModel? paymentMethod;

  const PaymentTransactionModel({
    required this.id,
    this.companyId,
    this.paymentId = 0,
    this.paymentMethodId,
    this.paymentMethodName = '',
    this.paymentMode = 'cash',
    this.amount = 0.0,
    this.referenceNumber,
    this.transactionDate = '',
    this.notes,
    this.paymentMethod,
  });

  String get formattedAmount => amount.toStringAsFixed(2);

  static double _parseDouble(dynamic raw, [double fallback = 0.0]) {
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw?.toString() ?? '') ?? fallback;
  }

  factory PaymentTransactionModel.fromJson(Map<String, dynamic> json) {
    final rawMethod = json['payment_method'];
    return PaymentTransactionModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['company_id'] as num?)?.toInt(),
      paymentId: (json['payment_id'] as num?)?.toInt() ?? 0,
      paymentMethodId: (json['payment_method_id'] as num?)?.toInt(),
      paymentMethodName: (json['payment_method_name'] as String?) ?? '',
      paymentMode: (json['payment_mode'] as String?) ?? 'cash',
      amount: _parseDouble(json['amount']),
      referenceNumber: json['reference_number'] as String?,
      transactionDate: (json['transaction_date'] as String?) ?? '',
      notes: json['notes'] as String?,
      paymentMethod: rawMethod is Map<String, dynamic>
          ? PaymentMethodModel.fromJson(rawMethod)
          : null,
    );
  }
}

class PaymentModel {
  static const List<String> allowedPartyTypes = ['customer', 'vendor'];
  static const List<String> allowedPaymentTypes = ['receipt', 'payment'];
  static const List<String> allowedStatuses = [
    'completed',
    'partially_allocated',
    'unallocated',
    'reversed',
  ];

  final int id;
  final int? companyId;
  final String paymentNumber;
  final String partyType;
  final int? customerId;
  final int? vendorId;
  final String partyName;
  final String paymentType;
  final String paymentDate;
  final double totalAmount;
  final double allocatedAmount;
  final double unallocatedAmount;
  final String status;
  final String? notes;
  final int allocationsCount;
  final String? creatorName;
  final PaymentPartySummary? customer;
  final PaymentPartySummary? vendor;
  final List<PaymentAllocationModel> allocations;
  final List<PaymentTransactionModel> transactions;
  final DateTime? reversedAt;
  final DateTime? createdAt;

  const PaymentModel({
    required this.id,
    this.companyId,
    this.paymentNumber = '',
    this.partyType = 'customer',
    this.customerId,
    this.vendorId,
    this.partyName = '',
    this.paymentType = 'receipt',
    this.paymentDate = '',
    this.totalAmount = 0.0,
    this.allocatedAmount = 0.0,
    this.unallocatedAmount = 0.0,
    this.status = 'unallocated',
    this.notes,
    this.allocationsCount = 0,
    this.creatorName,
    this.customer,
    this.vendor,
    this.allocations = const [],
    this.transactions = const [],
    this.reversedAt,
    this.createdAt,
  });

  bool get isCustomerReceipt => partyType == 'customer';
  bool get isVendorPayment => partyType == 'vendor';
  bool get isReversed => status == 'reversed';
  bool get isCompleted => status == 'completed';
  bool get isPartiallyAllocated => status == 'partially_allocated';
  bool get isUnallocated => status == 'unallocated';
  bool get canAllocate => !isReversed && unallocatedAmount > 0.001;
  bool get canReverse => !isReversed;

  String get partyTypeLabel => partyType == 'vendor' ? 'Vendor' : 'Customer';
  String get paymentTypeLabel =>
      paymentType == 'payment' ? 'Payment' : 'Receipt';

  String get displayPartyName => partyName.isNotEmpty
      ? partyName
      : (customer?.name ?? vendor?.name ?? '—');

  String get formattedTotalAmount => totalAmount.toStringAsFixed(2);
  String get formattedAllocatedAmount => allocatedAmount.toStringAsFixed(2);
  String get formattedUnallocatedAmount => unallocatedAmount.toStringAsFixed(2);

  String get statusLabel {
    switch (status) {
      case 'completed':
        return 'Completed';
      case 'partially_allocated':
        return 'Partially Allocated';
      case 'reversed':
        return 'Reversed';
      default:
        return 'Unallocated';
    }
  }

  static double _parseDouble(dynamic raw, [double fallback = 0.0]) {
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw?.toString() ?? '') ?? fallback;
  }

  static DateTime? _parseDate(dynamic raw) {
    if (raw is String && raw.isNotEmpty) {
      return DateTime.tryParse(raw);
    }
    return null;
  }

  factory PaymentModel.fromJson(Map<String, dynamic> json) {
    final rawCustomer = json['customer'];
    final rawVendor = json['vendor'];
    final rawCreator = json['creator'];
    final rawAllocations = json['allocations'];
    final rawTransactions = json['transactions'];

    final parsedAllocations = rawAllocations is List
        ? rawAllocations
            .whereType<Map<String, dynamic>>()
            .map(PaymentAllocationModel.fromJson)
            .toList()
        : const <PaymentAllocationModel>[];

    final parsedTransactions = rawTransactions is List
        ? rawTransactions
            .whereType<Map<String, dynamic>>()
            .map(PaymentTransactionModel.fromJson)
            .toList()
        : const <PaymentTransactionModel>[];

    return PaymentModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['company_id'] as num?)?.toInt(),
      paymentNumber: (json['payment_number'] as String?) ?? '',
      partyType: (json['party_type'] as String?) ?? 'customer',
      customerId: (json['customer_id'] as num?)?.toInt(),
      vendorId: (json['vendor_id'] as num?)?.toInt(),
      partyName: (json['party_name'] as String?) ?? '',
      paymentType: (json['payment_type'] as String?) ?? 'receipt',
      paymentDate: (json['payment_date'] as String?) ?? '',
      totalAmount: _parseDouble(json['total_amount']),
      allocatedAmount: _parseDouble(json['allocated_amount']),
      unallocatedAmount: _parseDouble(json['unallocated_amount']),
      status: (json['status'] as String?) ?? 'unallocated',
      notes: json['notes'] as String?,
      allocationsCount: (json['allocations_count'] as num?)?.toInt() ??
          parsedAllocations.length,
      creatorName: rawCreator is Map<String, dynamic>
          ? rawCreator['name'] as String?
          : null,
      customer: rawCustomer is Map<String, dynamic>
          ? PaymentPartySummary.fromJson(rawCustomer, codeKey: 'customer_code')
          : null,
      vendor: rawVendor is Map<String, dynamic>
          ? PaymentPartySummary.fromJson(rawVendor, codeKey: 'vendor_code')
          : null,
      allocations: parsedAllocations,
      transactions: parsedTransactions,
      reversedAt: _parseDate(json['reversed_at']),
      createdAt: _parseDate(json['created_at']),
    );
  }
}

class PaymentSummaryModel {
  final double totalReceipts;
  final double totalPayments;
  final double unallocatedReceipts;
  final double unallocatedPayments;
  final int receiptCount;
  final int paymentCount;
  final int reversedCount;

  const PaymentSummaryModel({
    this.totalReceipts = 0.0,
    this.totalPayments = 0.0,
    this.unallocatedReceipts = 0.0,
    this.unallocatedPayments = 0.0,
    this.receiptCount = 0,
    this.paymentCount = 0,
    this.reversedCount = 0,
  });

  double get totalUnallocated => unallocatedReceipts + unallocatedPayments;
  double get totalAllocated =>
      ((totalReceipts + totalPayments) - totalUnallocated)
          .clamp(0.0, double.infinity);
  int get totalCount => receiptCount + paymentCount;

  static double _parseDouble(dynamic raw, [double fallback = 0.0]) {
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw?.toString() ?? '') ?? fallback;
  }

  factory PaymentSummaryModel.fromJson(Map<String, dynamic> json) {
    return PaymentSummaryModel(
      totalReceipts: _parseDouble(json['total_receipts']),
      totalPayments: _parseDouble(json['total_payments']),
      unallocatedReceipts: _parseDouble(json['unallocated_receipts']),
      unallocatedPayments: _parseDouble(json['unallocated_payments']),
      receiptCount: (json['receipt_count'] as num?)?.toInt() ?? 0,
      paymentCount: (json['payment_count'] as num?)?.toInt() ?? 0,
      reversedCount: (json['reversed_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class CustomerOutstandingModel {
  final int customerId;
  final String customerCode;
  final String name;
  final String? phone;
  final double invoicedTotal;
  final double paidTotal;
  final double outstandingBalance;
  final double unallocatedCredits;

  const CustomerOutstandingModel({
    required this.customerId,
    this.customerCode = '',
    required this.name,
    this.phone,
    this.invoicedTotal = 0.0,
    this.paidTotal = 0.0,
    this.outstandingBalance = 0.0,
    this.unallocatedCredits = 0.0,
  });

  static double _parseDouble(dynamic raw, [double fallback = 0.0]) {
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw?.toString() ?? '') ?? fallback;
  }

  factory CustomerOutstandingModel.fromJson(Map<String, dynamic> json) {
    return CustomerOutstandingModel(
      customerId: (json['customer_id'] as num?)?.toInt() ?? 0,
      customerCode: (json['customer_code'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      phone: json['phone'] as String?,
      invoicedTotal: _parseDouble(json['invoiced_total']),
      paidTotal: _parseDouble(json['paid_total']),
      outstandingBalance: _parseDouble(json['outstanding_balance']),
      unallocatedCredits: _parseDouble(json['unallocated_credits']),
    );
  }
}

class VendorOutstandingModel {
  final int vendorId;
  final String vendorCode;
  final String name;
  final String? phone;
  final double purchasesTotal;
  final double paidTotal;
  final double payableBalance;
  final double unallocatedAdvances;

  const VendorOutstandingModel({
    required this.vendorId,
    this.vendorCode = '',
    required this.name,
    this.phone,
    this.purchasesTotal = 0.0,
    this.paidTotal = 0.0,
    this.payableBalance = 0.0,
    this.unallocatedAdvances = 0.0,
  });

  static double _parseDouble(dynamic raw, [double fallback = 0.0]) {
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw?.toString() ?? '') ?? fallback;
  }

  factory VendorOutstandingModel.fromJson(Map<String, dynamic> json) {
    return VendorOutstandingModel(
      vendorId: (json['vendor_id'] as num?)?.toInt() ?? 0,
      vendorCode: (json['vendor_code'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      phone: json['phone'] as String?,
      purchasesTotal: _parseDouble(json['purchases_total']),
      paidTotal: _parseDouble(json['paid_total']),
      payableBalance: _parseDouble(json['payable_balance']),
      unallocatedAdvances: _parseDouble(json['unallocated_advances']),
    );
  }
}
