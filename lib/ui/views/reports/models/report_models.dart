import 'package:dockrent_app/core/network/api_response.dart';

class ReportFilterQuery {
  final String? dateFrom;
  final String? dateTo;
  final int? customerId;
  final int? vendorId;
  final int? productId;
  final int? categoryId;
  final int? paymentMethodId;
  final int? financialAccountId;
  final String? status;
  final String? accountType;
  final String? movementType;
  final String? referenceType;
  final String? partyType;
  final String? returnType;
  final String? settlementStatus;
  final String? search;
  final int page;
  final int perPage;
  final String? sortBy;
  final String? sortDirection;

  const ReportFilterQuery({
    this.dateFrom,
    this.dateTo,
    this.customerId,
    this.vendorId,
    this.productId,
    this.categoryId,
    this.paymentMethodId,
    this.financialAccountId,
    this.status,
    this.accountType,
    this.movementType,
    this.referenceType,
    this.partyType,
    this.returnType,
    this.settlementStatus,
    this.search,
    this.page = 1,
    this.perPage = 15,
    this.sortBy,
    this.sortDirection,
  });

  Map<String, dynamic> toQueryParameters() {
    return <String, dynamic>{
      'page': page,
      'per_page': perPage,
      if (dateFrom != null && dateFrom!.isNotEmpty) 'date_from': dateFrom,
      if (dateTo != null && dateTo!.isNotEmpty) 'date_to': dateTo,
      if (customerId != null) 'customer_id': customerId,
      if (vendorId != null) 'vendor_id': vendorId,
      if (productId != null) 'product_id': productId,
      if (categoryId != null) 'category_id': categoryId,
      if (paymentMethodId != null) 'payment_method_id': paymentMethodId,
      if (financialAccountId != null)
        'financial_account_id': financialAccountId,
      if (status != null && status!.isNotEmpty) 'status': status,
      if (accountType != null && accountType!.isNotEmpty)
        'account_type': accountType,
      if (movementType != null && movementType!.isNotEmpty)
        'movement_type': movementType,
      if (referenceType != null && referenceType!.isNotEmpty)
        'reference_type': referenceType,
      if (partyType != null && partyType!.isNotEmpty) 'party_type': partyType,
      if (returnType != null && returnType!.isNotEmpty)
        'return_type': returnType,
      if (settlementStatus != null && settlementStatus!.isNotEmpty)
        'settlement_status': settlementStatus,
      if (search != null && search!.trim().isNotEmpty) 'search': search!.trim(),
      if (sortBy != null && sortBy!.isNotEmpty) 'sort_by': sortBy,
      if (sortDirection != null && sortDirection!.isNotEmpty)
        'sort_direction': sortDirection,
    };
  }

  ReportFilterQuery copyWith({
    String? dateFrom,
    String? dateTo,
    int? customerId,
    int? vendorId,
    int? productId,
    int? categoryId,
    int? paymentMethodId,
    int? financialAccountId,
    String? status,
    String? accountType,
    String? movementType,
    String? referenceType,
    String? partyType,
    String? returnType,
    String? settlementStatus,
    String? search,
    int? page,
    int? perPage,
    String? sortBy,
    String? sortDirection,
    bool clearDateFrom = false,
    bool clearDateTo = false,
    bool clearCustomer = false,
    bool clearVendor = false,
    bool clearProduct = false,
    bool clearCategory = false,
    bool clearPaymentMethod = false,
    bool clearFinancialAccount = false,
    bool clearStatus = false,
    bool clearMovementType = false,
    bool clearReferenceType = false,
    bool clearPartyType = false,
    bool clearSettlementStatus = false,
    bool clearSearch = false,
    bool clearSort = false,
  }) {
    return ReportFilterQuery(
      dateFrom: clearDateFrom ? null : (dateFrom ?? this.dateFrom),
      dateTo: clearDateTo ? null : (dateTo ?? this.dateTo),
      customerId: clearCustomer ? null : (customerId ?? this.customerId),
      vendorId: clearVendor ? null : (vendorId ?? this.vendorId),
      productId: clearProduct ? null : (productId ?? this.productId),
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      paymentMethodId:
          clearPaymentMethod ? null : (paymentMethodId ?? this.paymentMethodId),
      financialAccountId: clearFinancialAccount
          ? null
          : (financialAccountId ?? this.financialAccountId),
      status: clearStatus ? null : (status ?? this.status),
      accountType: accountType ?? this.accountType,
      movementType:
          clearMovementType ? null : (movementType ?? this.movementType),
      referenceType:
          clearReferenceType ? null : (referenceType ?? this.referenceType),
      partyType: clearPartyType ? null : (partyType ?? this.partyType),
      returnType: returnType ?? this.returnType,
      settlementStatus: clearSettlementStatus
          ? null
          : (settlementStatus ?? this.settlementStatus),
      search: clearSearch ? null : (search ?? this.search),
      page: page ?? this.page,
      perPage: perPage ?? this.perPage,
      sortBy: clearSort ? null : (sortBy ?? this.sortBy),
      sortDirection: clearSort ? null : (sortDirection ?? this.sortDirection),
    );
  }
}

class ReportPage<T> {
  final List<T> records;
  final ApiMeta meta;

  const ReportPage({required this.records, required this.meta});

  factory ReportPage.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) mapper,
  ) {
    final rawRecords = json['records'] as List? ?? const [];
    final rawMeta = json['meta'] as Map<String, dynamic>? ?? const {};
    return ReportPage(
      records:
          rawRecords.whereType<Map<String, dynamic>>().map(mapper).toList(),
      meta: ApiMeta.fromJson(rawMeta),
    );
  }
}

String _str(dynamic v, [String fallback = '']) =>
    v == null ? fallback : v.toString();

int _int(dynamic v, [int fallback = 0]) {
  if (v is int) return v;
  return int.tryParse(v?.toString() ?? '') ?? fallback;
}

int? _intOrNull(dynamic v) {
  if (v == null) return null;
  if (v is int) return v;
  return int.tryParse(v.toString());
}

bool _bool(dynamic v, [bool fallback = false]) {
  if (v is bool) return v;
  if (v is num) return v != 0;
  return fallback;
}

class ReportsOverviewModel {
  final SalesSummaryModel sales;
  final PurchasesSummaryModel purchases;
  final InventorySummaryModel inventory;
  final String expenseTotal;
  final String expenseTax;
  final int expenseCount;
  final String cashBalance;
  final String bankBalance;
  final String totalCashBankBalance;
  final int activeAccountCount;
  final ReturnsSummaryReportModel returns;

  const ReportsOverviewModel({
    this.sales = const SalesSummaryModel(),
    this.purchases = const PurchasesSummaryModel(),
    this.inventory = const InventorySummaryModel(),
    this.expenseTotal = '0.00',
    this.expenseTax = '0.00',
    this.expenseCount = 0,
    this.cashBalance = '0.00',
    this.bankBalance = '0.00',
    this.totalCashBankBalance = '0.00',
    this.activeAccountCount = 0,
    this.returns = const ReturnsSummaryReportModel(),
  });

  factory ReportsOverviewModel.fromJson(Map<String, dynamic> json) {
    final exp = json['expenses'] as Map<String, dynamic>? ?? const {};
    final cb = json['cash_bank'] as Map<String, dynamic>? ?? const {};
    return ReportsOverviewModel(
      sales: SalesSummaryModel.fromJson(
          json['sales'] as Map<String, dynamic>? ?? const {}),
      purchases: PurchasesSummaryModel.fromJson(
          json['purchases'] as Map<String, dynamic>? ?? const {}),
      inventory: InventorySummaryModel.fromJson(
          json['inventory'] as Map<String, dynamic>? ?? const {}),
      expenseTotal: _str(exp['total_amount'], '0.00'),
      expenseTax: _str(exp['tax_amount'], '0.00'),
      expenseCount: _int(exp['expense_count']),
      cashBalance: _str(cb['total_cash_balance'], '0.00'),
      bankBalance: _str(cb['total_bank_balance'], '0.00'),
      totalCashBankBalance: _str(cb['total_balance'], '0.00'),
      activeAccountCount: _int(cb['active_account_count']),
      returns: ReturnsSummaryReportModel.fromJson(
          json['returns'] as Map<String, dynamic>? ?? const {}),
    );
  }
}

class SalesSummaryModel {
  final int invoiceCount;
  final String grossSubtotal;
  final String discountAmount;
  final String grossTax;
  final String roundOff;
  final String grossSales;
  final int salesReturnsCount;
  final String salesReturnsTotal;
  final String netSales;
  final String collectedOnInvoices;
  final String outstandingBalance;

  const SalesSummaryModel({
    this.invoiceCount = 0,
    this.grossSubtotal = '0.00',
    this.discountAmount = '0.00',
    this.grossTax = '0.00',
    this.roundOff = '0.00',
    this.grossSales = '0.00',
    this.salesReturnsCount = 0,
    this.salesReturnsTotal = '0.00',
    this.netSales = '0.00',
    this.collectedOnInvoices = '0.00',
    this.outstandingBalance = '0.00',
  });

  factory SalesSummaryModel.fromJson(Map<String, dynamic> json) {
    return SalesSummaryModel(
      invoiceCount: _int(json['invoice_count']),
      grossSubtotal: _str(json['gross_subtotal'], '0.00'),
      discountAmount: _str(json['discount_amount'], '0.00'),
      grossTax: _str(json['gross_tax'], '0.00'),
      roundOff: _str(json['round_off'], '0.00'),
      grossSales: _str(json['gross_sales'], '0.00'),
      salesReturnsCount: _int(json['sales_returns_count']),
      salesReturnsTotal: _str(json['sales_returns_total'], '0.00'),
      netSales: _str(json['net_sales'], '0.00'),
      collectedOnInvoices: _str(json['collected_on_invoices'], '0.00'),
      outstandingBalance: _str(json['outstanding_balance'], '0.00'),
    );
  }
}

class SalesRegisterRow {
  final int id;
  final String invoiceNumber;
  final int? customerId;
  final String customerName;
  final String invoiceDate;
  final String status;
  final String subtotal;
  final String discountAmount;
  final String taxAmount;
  final String roundOff;
  final String grandTotal;
  final String paidAmount;
  final String balanceAmount;

  const SalesRegisterRow({
    required this.id,
    required this.invoiceNumber,
    this.customerId,
    required this.customerName,
    required this.invoiceDate,
    required this.status,
    required this.subtotal,
    required this.discountAmount,
    required this.taxAmount,
    required this.roundOff,
    required this.grandTotal,
    required this.paidAmount,
    required this.balanceAmount,
  });

  factory SalesRegisterRow.fromJson(Map<String, dynamic> json) {
    return SalesRegisterRow(
      id: _int(json['id']),
      invoiceNumber: _str(json['invoice_number']),
      customerId: _intOrNull(json['customer_id']),
      customerName: _str(json['customer_name']),
      invoiceDate: _str(json['invoice_date']),
      status: _str(json['status']),
      subtotal: _str(json['subtotal'], '0.00'),
      discountAmount: _str(json['discount_amount'], '0.00'),
      taxAmount: _str(json['tax_amount'], '0.00'),
      roundOff: _str(json['round_off'], '0.00'),
      grandTotal: _str(json['grand_total'], '0.00'),
      paidAmount: _str(json['paid_amount'], '0.00'),
      balanceAmount: _str(json['balance_amount'], '0.00'),
    );
  }
}

class SalesByCustomerRow {
  final int? customerId;
  final String customerName;
  final int invoiceCount;
  final String subtotal;
  final String taxAmount;
  final String grossSales;
  final String paidAmount;
  final String balanceAmount;

  const SalesByCustomerRow({
    this.customerId,
    required this.customerName,
    required this.invoiceCount,
    required this.subtotal,
    required this.taxAmount,
    required this.grossSales,
    required this.paidAmount,
    required this.balanceAmount,
  });

  factory SalesByCustomerRow.fromJson(Map<String, dynamic> json) {
    return SalesByCustomerRow(
      customerId: _intOrNull(json['customer_id']),
      customerName: _str(json['customer_name']),
      invoiceCount: _int(json['invoice_count']),
      subtotal: _str(json['subtotal'], '0.00'),
      taxAmount: _str(json['tax_amount'], '0.00'),
      grossSales: _str(json['gross_sales'], '0.00'),
      paidAmount: _str(json['paid_amount'], '0.00'),
      balanceAmount: _str(json['balance_amount'], '0.00'),
    );
  }
}

class SalesByProductRow {
  final int? productId;
  final String? productCode;
  final String description;
  final String quantitySold;
  final String taxableAmount;
  final String taxAmount;
  final String grossSales;

  const SalesByProductRow({
    this.productId,
    this.productCode,
    required this.description,
    required this.quantitySold,
    required this.taxableAmount,
    required this.taxAmount,
    required this.grossSales,
  });

  factory SalesByProductRow.fromJson(Map<String, dynamic> json) {
    return SalesByProductRow(
      productId: _intOrNull(json['product_id']),
      productCode: json['product_code']?.toString(),
      description: _str(json['description']),
      quantitySold: _str(json['quantity_sold'], '0.000'),
      taxableAmount: _str(json['taxable_amount'], '0.00'),
      taxAmount: _str(json['tax_amount'], '0.00'),
      grossSales: _str(json['gross_sales'], '0.00'),
    );
  }
}

class SalesTaxSummaryModel {
  final List<SalesTaxSlabRow> slabs;
  final String totalTax;

  const SalesTaxSummaryModel({this.slabs = const [], this.totalTax = '0.00'});

  factory SalesTaxSummaryModel.fromJson(Map<String, dynamic> json) {
    final list = json['slabs'] as List? ?? const [];
    return SalesTaxSummaryModel(
      slabs: list
          .whereType<Map<String, dynamic>>()
          .map(SalesTaxSlabRow.fromJson)
          .toList(),
      totalTax: _str(json['total_tax'], '0.00'),
    );
  }
}

class SalesTaxSlabRow {
  final String taxPercentage;
  final int invoiceCount;
  final String taxableAmount;
  final String taxAmount;
  final String totalAmount;

  const SalesTaxSlabRow({
    required this.taxPercentage,
    required this.invoiceCount,
    required this.taxableAmount,
    required this.taxAmount,
    required this.totalAmount,
  });

  factory SalesTaxSlabRow.fromJson(Map<String, dynamic> json) {
    return SalesTaxSlabRow(
      taxPercentage: _str(json['tax_percentage'], '0.00'),
      invoiceCount: _int(json['invoice_count']),
      taxableAmount: _str(json['taxable_amount'], '0.00'),
      taxAmount: _str(json['tax_amount'], '0.00'),
      totalAmount: _str(json['total_amount'], '0.00'),
    );
  }
}

class SalesCollectionsModel {
  final List<SalesCollectionModeRow> byPaymentMode;
  final String totalCollected;

  const SalesCollectionsModel({
    this.byPaymentMode = const [],
    this.totalCollected = '0.00',
  });

  factory SalesCollectionsModel.fromJson(Map<String, dynamic> json) {
    final list = json['by_payment_mode'] as List? ?? const [];
    return SalesCollectionsModel(
      byPaymentMode: list
          .whereType<Map<String, dynamic>>()
          .map(SalesCollectionModeRow.fromJson)
          .toList(),
      totalCollected: _str(json['total_collected'], '0.00'),
    );
  }
}

class SalesCollectionModeRow {
  final int? paymentMethodId;
  final String paymentMethodName;
  final String paymentMode;
  final int transactionCount;
  final String totalCollected;

  const SalesCollectionModeRow({
    this.paymentMethodId,
    required this.paymentMethodName,
    required this.paymentMode,
    required this.transactionCount,
    required this.totalCollected,
  });

  factory SalesCollectionModeRow.fromJson(Map<String, dynamic> json) {
    return SalesCollectionModeRow(
      paymentMethodId: _intOrNull(json['payment_method_id']),
      paymentMethodName: _str(json['payment_method_name']),
      paymentMode: _str(json['payment_mode']),
      transactionCount: _int(json['transaction_count']),
      totalCollected: _str(json['total_collected'], '0.00'),
    );
  }
}

class PurchasesSummaryModel {
  final int purchaseCount;
  final String grossSubtotal;
  final String discountAmount;
  final String grossTax;
  final String additionalCharges;
  final String roundOff;
  final String grossPurchases;
  final int purchaseReturnsCount;
  final String purchaseReturnsTotal;
  final String netPurchases;

  const PurchasesSummaryModel({
    this.purchaseCount = 0,
    this.grossSubtotal = '0.00',
    this.discountAmount = '0.00',
    this.grossTax = '0.00',
    this.additionalCharges = '0.00',
    this.roundOff = '0.00',
    this.grossPurchases = '0.00',
    this.purchaseReturnsCount = 0,
    this.purchaseReturnsTotal = '0.00',
    this.netPurchases = '0.00',
  });

  factory PurchasesSummaryModel.fromJson(Map<String, dynamic> json) {
    return PurchasesSummaryModel(
      purchaseCount: _int(json['purchase_count']),
      grossSubtotal: _str(json['gross_subtotal'], '0.00'),
      discountAmount: _str(json['discount_amount'], '0.00'),
      grossTax: _str(json['gross_tax'], '0.00'),
      additionalCharges: _str(json['additional_charges'], '0.00'),
      roundOff: _str(json['round_off'], '0.00'),
      grossPurchases: _str(json['gross_purchases'], '0.00'),
      purchaseReturnsCount: _int(json['purchase_returns_count']),
      purchaseReturnsTotal: _str(json['purchase_returns_total'], '0.00'),
      netPurchases: _str(json['net_purchases'], '0.00'),
    );
  }
}

class PurchasesRegisterRow {
  final int id;
  final String purchaseNumber;
  final int vendorId;
  final String vendorName;
  final String purchaseDate;
  final String status;
  final String subtotal;
  final String discountAmount;
  final String taxAmount;
  final String additionalCharges;
  final String roundOff;
  final String grandTotal;

  const PurchasesRegisterRow({
    required this.id,
    required this.purchaseNumber,
    required this.vendorId,
    required this.vendorName,
    required this.purchaseDate,
    required this.status,
    required this.subtotal,
    required this.discountAmount,
    required this.taxAmount,
    required this.additionalCharges,
    required this.roundOff,
    required this.grandTotal,
  });

  factory PurchasesRegisterRow.fromJson(Map<String, dynamic> json) {
    return PurchasesRegisterRow(
      id: _int(json['id']),
      purchaseNumber: _str(json['purchase_number']),
      vendorId: _int(json['vendor_id']),
      vendorName: _str(json['vendor_name']),
      purchaseDate: _str(json['purchase_date']),
      status: _str(json['status']),
      subtotal: _str(json['subtotal'], '0.00'),
      discountAmount: _str(json['discount_amount'], '0.00'),
      taxAmount: _str(json['tax_amount'], '0.00'),
      additionalCharges: _str(json['additional_charges'], '0.00'),
      roundOff: _str(json['round_off'], '0.00'),
      grandTotal: _str(json['grand_total'], '0.00'),
    );
  }
}

class PurchasesByVendorRow {
  final int vendorId;
  final String vendorCode;
  final String vendorName;
  final int purchaseCount;
  final String subtotal;
  final String taxAmount;
  final String grossPurchases;

  const PurchasesByVendorRow({
    required this.vendorId,
    required this.vendorCode,
    required this.vendorName,
    required this.purchaseCount,
    required this.subtotal,
    required this.taxAmount,
    required this.grossPurchases,
  });

  factory PurchasesByVendorRow.fromJson(Map<String, dynamic> json) {
    return PurchasesByVendorRow(
      vendorId: _int(json['vendor_id']),
      vendorCode: _str(json['vendor_code']),
      vendorName: _str(json['vendor_name']),
      purchaseCount: _int(json['purchase_count']),
      subtotal: _str(json['subtotal'], '0.00'),
      taxAmount: _str(json['tax_amount'], '0.00'),
      grossPurchases: _str(json['gross_purchases'], '0.00'),
    );
  }
}

class PurchasesByProductRow {
  final int? productId;
  final String? productCode;
  final String description;
  final String quantityReceived;
  final String taxAmount;
  final String grossPurchases;

  const PurchasesByProductRow({
    this.productId,
    this.productCode,
    required this.description,
    required this.quantityReceived,
    required this.taxAmount,
    required this.grossPurchases,
  });

  factory PurchasesByProductRow.fromJson(Map<String, dynamic> json) {
    return PurchasesByProductRow(
      productId: _intOrNull(json['product_id']),
      productCode: json['product_code']?.toString(),
      description: _str(json['description']),
      quantityReceived: _str(json['quantity_received'], '0.000'),
      taxAmount: _str(json['tax_amount'], '0.00'),
      grossPurchases: _str(json['gross_purchases'], '0.00'),
    );
  }
}

class PurchasesTaxSummaryModel {
  final List<PurchaseTaxSlabRow> slabs;
  final String totalTax;

  const PurchasesTaxSummaryModel({
    this.slabs = const [],
    this.totalTax = '0.00',
  });

  factory PurchasesTaxSummaryModel.fromJson(Map<String, dynamic> json) {
    final list = json['slabs'] as List? ?? const [];
    return PurchasesTaxSummaryModel(
      slabs: list
          .whereType<Map<String, dynamic>>()
          .map(PurchaseTaxSlabRow.fromJson)
          .toList(),
      totalTax: _str(json['total_tax'], '0.00'),
    );
  }
}

class PurchaseTaxSlabRow {
  final String taxRate;
  final int purchaseCount;
  final String taxAmount;
  final String totalAmount;

  const PurchaseTaxSlabRow({
    required this.taxRate,
    required this.purchaseCount,
    required this.taxAmount,
    required this.totalAmount,
  });

  factory PurchaseTaxSlabRow.fromJson(Map<String, dynamic> json) {
    return PurchaseTaxSlabRow(
      taxRate: _str(json['tax_rate'], '0.00'),
      purchaseCount: _int(json['purchase_count']),
      taxAmount: _str(json['tax_amount'], '0.00'),
      totalAmount: _str(json['total_amount'], '0.00'),
    );
  }
}

class InventorySummaryModel {
  final int totalTrackedProducts;
  final String totalStockQuantity;
  final int lowStockCount;
  final int outOfStockCount;
  final String inventoryValuation;
  final int productsWithoutCostBasisCount;
  final String costBasis;
  final String valuationMethod;

  const InventorySummaryModel({
    this.totalTrackedProducts = 0,
    this.totalStockQuantity = '0.000',
    this.lowStockCount = 0,
    this.outOfStockCount = 0,
    this.inventoryValuation = '0.00',
    this.productsWithoutCostBasisCount = 0,
    this.costBasis = 'product_purchase_price',
    this.valuationMethod = 'current_product_purchase_price',
  });

  factory InventorySummaryModel.fromJson(Map<String, dynamic> json) {
    return InventorySummaryModel(
      totalTrackedProducts: _int(json['total_tracked_products']),
      totalStockQuantity: _str(json['total_stock_quantity'], '0.000'),
      lowStockCount: _int(json['low_stock_count']),
      outOfStockCount: _int(json['out_of_stock_count']),
      inventoryValuation: _str(json['inventory_valuation'], '0.00'),
      productsWithoutCostBasisCount:
          _int(json['products_without_cost_basis_count']),
      costBasis: _str(json['cost_basis'], 'product_purchase_price'),
      valuationMethod:
          _str(json['valuation_method'], 'current_product_purchase_price'),
    );
  }
}

class InventoryStockRow {
  final int productId;
  final String productCode;
  final String name;
  final String? unitName;
  final String currentStock;
  final String minimumStock;
  final String stockStatus;
  final String? purchasePrice;
  final bool hasCostBasis;
  final String? stockValue;

  const InventoryStockRow({
    required this.productId,
    required this.productCode,
    required this.name,
    this.unitName,
    required this.currentStock,
    required this.minimumStock,
    required this.stockStatus,
    this.purchasePrice,
    required this.hasCostBasis,
    this.stockValue,
  });

  factory InventoryStockRow.fromJson(Map<String, dynamic> json) {
    return InventoryStockRow(
      productId: _int(json['product_id']),
      productCode: _str(json['product_code']),
      name: _str(json['name']),
      unitName: json['unit_name']?.toString(),
      currentStock: _str(json['current_stock'], '0.000'),
      minimumStock: _str(json['minimum_stock'], '0.000'),
      stockStatus: _str(json['stock_status'], 'in_stock'),
      purchasePrice: json['purchase_price']?.toString(),
      hasCostBasis: _bool(json['has_cost_basis']),
      stockValue: json['stock_value']?.toString(),
    );
  }
}

class InventoryValuationModel {
  final String costBasis;
  final String valuationMethod;
  final String note;
  final String totalValuation;
  final int productsWithoutCostBasisCount;
  final List<InventoryStockRow> records;
  final ApiMeta meta;

  const InventoryValuationModel({
    this.costBasis = 'product_purchase_price',
    this.valuationMethod = 'current_product_purchase_price',
    this.note = '',
    this.totalValuation = '0.00',
    this.productsWithoutCostBasisCount = 0,
    this.records = const [],
    this.meta =
        const ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 0),
  });

  factory InventoryValuationModel.fromJson(Map<String, dynamic> json) {
    final page = ReportPage.fromJson(json, InventoryStockRow.fromJson);
    return InventoryValuationModel(
      costBasis: _str(json['cost_basis'], 'product_purchase_price'),
      valuationMethod:
          _str(json['valuation_method'], 'current_product_purchase_price'),
      note: _str(json['note']),
      totalValuation: _str(json['total_valuation'], '0.00'),
      productsWithoutCostBasisCount:
          _int(json['products_without_cost_basis_count']),
      records: page.records,
      meta: page.meta,
    );
  }
}

class StockMovementReportRow {
  final int id;
  final int productId;
  final String productCode;
  final String productName;
  final String movementType;
  final String? referenceType;
  final int? referenceId;
  final String quantityIn;
  final String quantityOut;
  final String balanceAfter;
  final String unitCost;
  final String? notes;
  final String createdAt;

  const StockMovementReportRow({
    required this.id,
    required this.productId,
    required this.productCode,
    required this.productName,
    required this.movementType,
    this.referenceType,
    this.referenceId,
    required this.quantityIn,
    required this.quantityOut,
    required this.balanceAfter,
    required this.unitCost,
    this.notes,
    required this.createdAt,
  });

  factory StockMovementReportRow.fromJson(Map<String, dynamic> json) {
    return StockMovementReportRow(
      id: _int(json['id']),
      productId: _int(json['product_id']),
      productCode: _str(json['product_code']),
      productName: _str(json['product_name']),
      movementType: _str(json['movement_type']),
      referenceType: json['reference_type']?.toString(),
      referenceId: _intOrNull(json['reference_id']),
      quantityIn: _str(json['quantity_in'], '0.000'),
      quantityOut: _str(json['quantity_out'], '0.000'),
      balanceAfter: _str(json['balance_after'], '0.000'),
      unitCost: _str(json['unit_cost'], '0.00'),
      notes: json['notes']?.toString(),
      createdAt: _str(json['created_at']),
    );
  }
}

class InventoryAdjustmentReportRow {
  final int id;
  final String adjustmentNumber;
  final String adjustmentDate;
  final String adjustmentType;
  final String status;
  final String? reason;
  final String? notes;

  const InventoryAdjustmentReportRow({
    required this.id,
    required this.adjustmentNumber,
    required this.adjustmentDate,
    required this.adjustmentType,
    required this.status,
    this.reason,
    this.notes,
  });

  factory InventoryAdjustmentReportRow.fromJson(Map<String, dynamic> json) {
    return InventoryAdjustmentReportRow(
      id: _int(json['id']),
      adjustmentNumber: _str(json['adjustment_number']),
      adjustmentDate: _str(json['adjustment_date']),
      adjustmentType: _str(json['adjustment_type']),
      status: _str(json['status']),
      reason: json['reason']?.toString(),
      notes: json['notes']?.toString(),
    );
  }
}

class OutstandingReportModel {
  final String balanceBasis;
  final bool dateFiltersApplied;
  final String note;
  final String totalBalance;
  final String totalUnallocated;
  final List<OutstandingPartyRow> rows;

  const OutstandingReportModel({
    this.balanceBasis = 'current',
    this.dateFiltersApplied = false,
    this.note = '',
    this.totalBalance = '0.00',
    this.totalUnallocated = '0.00',
    this.rows = const [],
  });

  factory OutstandingReportModel.fromCustomerJson(Map<String, dynamic> json) {
    final list = json['rows'] as List? ?? const [];
    return OutstandingReportModel(
      balanceBasis: _str(json['balance_basis'], 'current'),
      dateFiltersApplied: _bool(json['date_filters_applied']),
      note: _str(json['note']),
      totalBalance: _str(json['total_outstanding'], '0.00'),
      totalUnallocated: _str(json['total_unallocated_credits'], '0.00'),
      rows: list
          .whereType<Map<String, dynamic>>()
          .map(OutstandingPartyRow.fromCustomerJson)
          .toList(),
    );
  }

  factory OutstandingReportModel.fromVendorJson(Map<String, dynamic> json) {
    final list = json['rows'] as List? ?? const [];
    return OutstandingReportModel(
      balanceBasis: _str(json['balance_basis'], 'current'),
      dateFiltersApplied: _bool(json['date_filters_applied']),
      note: _str(json['note']),
      totalBalance: _str(json['total_payable'], '0.00'),
      totalUnallocated: _str(json['total_unallocated_advances'], '0.00'),
      rows: list
          .whereType<Map<String, dynamic>>()
          .map(OutstandingPartyRow.fromVendorJson)
          .toList(),
    );
  }
}

class OutstandingPartyRow {
  final int partyId;
  final String partyCode;
  final String name;
  final String? phone;
  final String billedTotal;
  final String paidTotal;
  final String balance;
  final String unallocated;

  const OutstandingPartyRow({
    required this.partyId,
    required this.partyCode,
    required this.name,
    this.phone,
    required this.billedTotal,
    required this.paidTotal,
    required this.balance,
    required this.unallocated,
  });

  factory OutstandingPartyRow.fromCustomerJson(Map<String, dynamic> json) {
    return OutstandingPartyRow(
      partyId: _int(json['customer_id']),
      partyCode: _str(json['customer_code']),
      name: _str(json['name']),
      phone: json['phone']?.toString(),
      billedTotal: _str(json['invoiced_total'], '0.00'),
      paidTotal: _str(json['paid_total'], '0.00'),
      balance: _str(json['outstanding_balance'], '0.00'),
      unallocated: _str(json['unallocated_credits'], '0.00'),
    );
  }

  factory OutstandingPartyRow.fromVendorJson(Map<String, dynamic> json) {
    return OutstandingPartyRow(
      partyId: _int(json['vendor_id']),
      partyCode: _str(json['vendor_code']),
      name: _str(json['name']),
      phone: json['phone']?.toString(),
      billedTotal: _str(json['total_billed'], '0.00'),
      paidTotal: _str(json['paid_total'], '0.00'),
      balance: _str(json['payable_balance'], '0.00'),
      unallocated: _str(json['unallocated_advances'], '0.00'),
    );
  }
}

class PaymentRegisterRow {
  final int id;
  final String paymentNumber;
  final String partyType;
  final String partyName;
  final String paymentType;
  final String paymentDate;
  final String totalAmount;
  final String allocatedAmount;
  final String unallocatedAmount;
  final String status;
  final String? reversedAt;

  const PaymentRegisterRow({
    required this.id,
    required this.paymentNumber,
    required this.partyType,
    required this.partyName,
    required this.paymentType,
    required this.paymentDate,
    required this.totalAmount,
    required this.allocatedAmount,
    required this.unallocatedAmount,
    required this.status,
    this.reversedAt,
  });

  factory PaymentRegisterRow.fromJson(Map<String, dynamic> json) {
    return PaymentRegisterRow(
      id: _int(json['id']),
      paymentNumber: _str(json['payment_number']),
      partyType: _str(json['party_type']),
      partyName: _str(json['party_name']),
      paymentType: _str(json['payment_type']),
      paymentDate: _str(json['payment_date']),
      totalAmount: _str(json['total_amount'], '0.00'),
      allocatedAmount: _str(json['allocated_amount'], '0.00'),
      unallocatedAmount: _str(json['unallocated_amount'], '0.00'),
      status: _str(json['status']),
      reversedAt: json['reversed_at']?.toString(),
    );
  }
}

class PaymentAllocationReportRow {
  final int id;
  final String paymentNumber;
  final String partyType;
  final String partyName;
  final String paymentDate;
  final String paymentStatus;
  final String documentType;
  final String? documentNumber;
  final String allocatedAmount;

  const PaymentAllocationReportRow({
    required this.id,
    required this.paymentNumber,
    required this.partyType,
    required this.partyName,
    required this.paymentDate,
    required this.paymentStatus,
    required this.documentType,
    this.documentNumber,
    required this.allocatedAmount,
  });

  factory PaymentAllocationReportRow.fromJson(Map<String, dynamic> json) {
    return PaymentAllocationReportRow(
      id: _int(json['id']),
      paymentNumber: _str(json['payment_number']),
      partyType: _str(json['party_type']),
      partyName: _str(json['party_name']),
      paymentDate: _str(json['payment_date']),
      paymentStatus: _str(json['payment_status']),
      documentType: _str(json['document_type']),
      documentNumber: json['document_number']?.toString(),
      allocatedAmount: _str(json['allocated_amount'], '0.00'),
    );
  }
}

class UnallocatedAdvanceRow {
  final int id;
  final String paymentNumber;
  final String partyType;
  final String partyName;
  final String paymentType;
  final String paymentDate;
  final String totalAmount;
  final String unallocatedAmount;
  final String status;

  const UnallocatedAdvanceRow({
    required this.id,
    required this.paymentNumber,
    required this.partyType,
    required this.partyName,
    required this.paymentType,
    required this.paymentDate,
    required this.totalAmount,
    required this.unallocatedAmount,
    required this.status,
  });

  factory UnallocatedAdvanceRow.fromJson(Map<String, dynamic> json) {
    return UnallocatedAdvanceRow(
      id: _int(json['id']),
      paymentNumber: _str(json['payment_number']),
      partyType: _str(json['party_type']),
      partyName: _str(json['party_name']),
      paymentType: _str(json['payment_type']),
      paymentDate: _str(json['payment_date']),
      totalAmount: _str(json['total_amount'], '0.00'),
      unallocatedAmount: _str(json['unallocated_amount'], '0.00'),
      status: _str(json['status']),
    );
  }
}

class ExpenseSummaryReportModel {
  final int expenseCount;
  final String amount;
  final String taxAmount;
  final String totalAmount;

  const ExpenseSummaryReportModel({
    this.expenseCount = 0,
    this.amount = '0.00',
    this.taxAmount = '0.00',
    this.totalAmount = '0.00',
  });

  factory ExpenseSummaryReportModel.fromJson(Map<String, dynamic> json) {
    return ExpenseSummaryReportModel(
      expenseCount: _int(json['expense_count']),
      amount: _str(json['amount'], '0.00'),
      taxAmount: _str(json['tax_amount'], '0.00'),
      totalAmount: _str(json['total_amount'], '0.00'),
    );
  }
}

class ExpenseRegisterRow {
  final int id;
  final String expenseNumber;
  final String expenseDate;
  final String categoryName;
  final String? paymentMethodName;
  final String? vendorName;
  final String amount;
  final String taxAmount;
  final String totalAmount;
  final String? referenceNumber;

  const ExpenseRegisterRow({
    required this.id,
    required this.expenseNumber,
    required this.expenseDate,
    required this.categoryName,
    this.paymentMethodName,
    this.vendorName,
    required this.amount,
    required this.taxAmount,
    required this.totalAmount,
    this.referenceNumber,
  });

  factory ExpenseRegisterRow.fromJson(Map<String, dynamic> json) {
    return ExpenseRegisterRow(
      id: _int(json['id']),
      expenseNumber: _str(json['expense_number']),
      expenseDate: _str(json['expense_date']),
      categoryName: _str(json['category_name']),
      paymentMethodName: json['payment_method_name']?.toString(),
      vendorName: json['vendor_name']?.toString(),
      amount: _str(json['amount'], '0.00'),
      taxAmount: _str(json['tax_amount'], '0.00'),
      totalAmount: _str(json['total_amount'], '0.00'),
      referenceNumber: json['reference_number']?.toString(),
    );
  }
}

class ExpenseBreakdownModel {
  final List<ExpenseCategoryRow> byCategory;
  final List<ExpensePaymentMethodRow> byPaymentMethod;

  const ExpenseBreakdownModel({
    this.byCategory = const [],
    this.byPaymentMethod = const [],
  });

  factory ExpenseBreakdownModel.fromJson(Map<String, dynamic> json) {
    final cats = json['by_category'] as List? ?? const [];
    final pms = json['by_payment_method'] as List? ?? const [];
    return ExpenseBreakdownModel(
      byCategory: cats
          .whereType<Map<String, dynamic>>()
          .map(ExpenseCategoryRow.fromJson)
          .toList(),
      byPaymentMethod: pms
          .whereType<Map<String, dynamic>>()
          .map(ExpensePaymentMethodRow.fromJson)
          .toList(),
    );
  }
}

class ExpenseCategoryRow {
  final int categoryId;
  final String categoryName;
  final int expenseCount;
  final String totalAmount;

  const ExpenseCategoryRow({
    required this.categoryId,
    required this.categoryName,
    required this.expenseCount,
    required this.totalAmount,
  });

  factory ExpenseCategoryRow.fromJson(Map<String, dynamic> json) {
    return ExpenseCategoryRow(
      categoryId: _int(json['category_id']),
      categoryName: _str(json['category_name']),
      expenseCount: _int(json['expense_count']),
      totalAmount: _str(json['total_amount'], '0.00'),
    );
  }
}

class ExpensePaymentMethodRow {
  final int? paymentMethodId;
  final String paymentMethodName;
  final int expenseCount;
  final String totalAmount;

  const ExpensePaymentMethodRow({
    this.paymentMethodId,
    required this.paymentMethodName,
    required this.expenseCount,
    required this.totalAmount,
  });

  factory ExpensePaymentMethodRow.fromJson(Map<String, dynamic> json) {
    return ExpensePaymentMethodRow(
      paymentMethodId: _intOrNull(json['payment_method_id']),
      paymentMethodName: _str(json['payment_method_name'], 'Unspecified'),
      expenseCount: _int(json['expense_count']),
      totalAmount: _str(json['total_amount'], '0.00'),
    );
  }
}

class DeliveryChallanReportRow {
  final int id;
  final String challanNumber;
  final String recipientType;
  final int? customerId;
  final String recipientName;
  final String challanDate;
  final String? expectedDeliveryDate;
  final String status;

  const DeliveryChallanReportRow({
    required this.id,
    required this.challanNumber,
    required this.recipientType,
    this.customerId,
    required this.recipientName,
    required this.challanDate,
    this.expectedDeliveryDate,
    required this.status,
  });

  factory DeliveryChallanReportRow.fromJson(Map<String, dynamic> json) {
    return DeliveryChallanReportRow(
      id: _int(json['id']),
      challanNumber: _str(json['challan_number']),
      recipientType: _str(json['recipient_type']),
      customerId: _intOrNull(json['customer_id']),
      recipientName: _str(json['recipient_name']),
      challanDate: _str(json['challan_date']),
      expectedDeliveryDate: json['expected_delivery_date']?.toString(),
      status: _str(json['status']),
    );
  }
}

class QuotationsReportModel {
  final List<QuotationStatusSummaryRow> statusSummary;
  final List<QuotationReportRow> records;
  final ApiMeta meta;

  const QuotationsReportModel({
    this.statusSummary = const [],
    this.records = const [],
    this.meta =
        const ApiMeta(currentPage: 1, lastPage: 1, perPage: 15, total: 0),
  });

  factory QuotationsReportModel.fromJson(Map<String, dynamic> json) {
    final summary = json['status_summary'] as List? ?? const [];
    final page = ReportPage.fromJson(json, QuotationReportRow.fromJson);
    return QuotationsReportModel(
      statusSummary: summary
          .whereType<Map<String, dynamic>>()
          .map(QuotationStatusSummaryRow.fromJson)
          .toList(),
      records: page.records,
      meta: page.meta,
    );
  }
}

class QuotationStatusSummaryRow {
  final String status;
  final int count;
  final String totalAmount;

  const QuotationStatusSummaryRow({
    required this.status,
    required this.count,
    required this.totalAmount,
  });

  factory QuotationStatusSummaryRow.fromJson(Map<String, dynamic> json) {
    return QuotationStatusSummaryRow(
      status: _str(json['status']),
      count: _int(json['count']),
      totalAmount: _str(json['total_amount'], '0.00'),
    );
  }
}

class QuotationReportRow {
  final int id;
  final String quotationNumber;
  final int? customerId;
  final String customerName;
  final String quotationDate;
  final String? validUntil;
  final String status;
  final String grandTotal;

  const QuotationReportRow({
    required this.id,
    required this.quotationNumber,
    this.customerId,
    required this.customerName,
    required this.quotationDate,
    this.validUntil,
    required this.status,
    required this.grandTotal,
  });

  factory QuotationReportRow.fromJson(Map<String, dynamic> json) {
    return QuotationReportRow(
      id: _int(json['id']),
      quotationNumber: _str(json['quotation_number']),
      customerId: _intOrNull(json['customer_id']),
      customerName: _str(json['customer_name']),
      quotationDate: _str(json['quotation_date']),
      validUntil: json['valid_until']?.toString(),
      status: _str(json['status']),
      grandTotal: _str(json['grand_total'], '0.00'),
    );
  }
}

class ReturnsSummaryReportModel {
  final int salesReturnCount;
  final String salesReturnTotal;
  final int purchaseReturnCount;
  final String purchaseReturnTotal;
  final int pendingSalesSettlementCount;
  final int pendingPurchaseSettlementCount;
  final String settlementNote;

  const ReturnsSummaryReportModel({
    this.salesReturnCount = 0,
    this.salesReturnTotal = '0.00',
    this.purchaseReturnCount = 0,
    this.purchaseReturnTotal = '0.00',
    this.pendingSalesSettlementCount = 0,
    this.pendingPurchaseSettlementCount = 0,
    this.settlementNote = '',
  });

  factory ReturnsSummaryReportModel.fromJson(Map<String, dynamic> json) {
    final sr = json['sales_returns'] as Map<String, dynamic>? ?? const {};
    final pr = json['purchase_returns'] as Map<String, dynamic>? ?? const {};
    return ReturnsSummaryReportModel(
      salesReturnCount:
          _int(sr['processed_count'] ?? json['sales_return_count']),
      salesReturnTotal:
          _str(sr['processed_total'] ?? json['sales_return_total'], '0.00'),
      purchaseReturnCount:
          _int(pr['processed_count'] ?? json['purchase_return_count']),
      purchaseReturnTotal:
          _str(pr['processed_total'] ?? json['purchase_return_total'], '0.00'),
      pendingSalesSettlementCount: _int(sr['pending_settlement_count']),
      pendingPurchaseSettlementCount: _int(pr['pending_settlement_count']),
      settlementNote: _str(json['settlement_note']),
    );
  }
}

class ReturnsRegisterRow {
  final int id;
  final String returnType;
  final String returnNumber;
  final String sourceNumber;
  final String partyName;
  final String returnDate;
  final String status;
  final String settlementStatus;
  final String subtotal;
  final String taxAmount;
  final String totalAmount;
  final String? reason;

  const ReturnsRegisterRow({
    required this.id,
    required this.returnType,
    required this.returnNumber,
    required this.sourceNumber,
    required this.partyName,
    required this.returnDate,
    required this.status,
    required this.settlementStatus,
    required this.subtotal,
    required this.taxAmount,
    required this.totalAmount,
    this.reason,
  });

  factory ReturnsRegisterRow.fromJson(Map<String, dynamic> json) {
    return ReturnsRegisterRow(
      id: _int(json['id']),
      returnType: _str(json['return_type'], 'sales'),
      returnNumber: _str(json['return_number']),
      sourceNumber: _str(json['source_number']),
      partyName: _str(json['party_name']),
      returnDate: _str(json['return_date']),
      status: _str(json['status']),
      settlementStatus: _str(json['settlement_status']),
      subtotal: _str(json['subtotal'], '0.00'),
      taxAmount: _str(json['tax_amount'], '0.00'),
      totalAmount: _str(json['total_amount'], '0.00'),
      reason: json['reason']?.toString(),
    );
  }
}
