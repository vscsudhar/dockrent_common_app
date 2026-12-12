enum DashboardDatePreset {
  today('Today'),
  yesterday('Yesterday'),
  week('This Week'),
  month('This Month'),
  custom('Custom');

  final String label;
  const DashboardDatePreset(this.label);
}

String _s(dynamic v, [String fallback = '']) =>
    v == null ? fallback : v.toString();

int _i(dynamic v, [int fallback = 0]) {
  if (v is int) return v;
  return int.tryParse(v?.toString() ?? '') ?? fallback;
}

double _d(dynamic v, [double fallback = 0.0]) {
  if (v is num) return v.toDouble();
  return double.tryParse(v?.toString() ?? '') ?? fallback;
}

bool _b(dynamic v, [bool fallback = false]) {
  if (v is bool) return v;
  if (v is num) return v != 0;
  return fallback;
}

class DashboardOverviewModel {
  final String todayDate;
  final String todaySales;
  final String todayGrossSales;
  final String todayPurchase;
  final String todayGrossPurchase;
  final String todayCollections;
  final String todayExpenses;
  final String currentCustomerOutstanding;
  final String currentVendorOutstanding;
  final String outstandingBasis;
  final int totalActiveCustomers;
  final int totalActiveVendors;
  final int totalActiveProducts;
  final int lowStockProductCount;
  final int outOfStockProductCount;
  final int pendingQuotations;
  final int draftInvoices;
  final int draftPurchases;
  final int pendingSalesReturnSettlements;
  final int pendingPurchaseReturnSettlements;

  const DashboardOverviewModel({
    this.todayDate = '',
    this.todaySales = '0.00',
    this.todayGrossSales = '0.00',
    this.todayPurchase = '0.00',
    this.todayGrossPurchase = '0.00',
    this.todayCollections = '0.00',
    this.todayExpenses = '0.00',
    this.currentCustomerOutstanding = '0.00',
    this.currentVendorOutstanding = '0.00',
    this.outstandingBasis = 'current',
    this.totalActiveCustomers = 0,
    this.totalActiveVendors = 0,
    this.totalActiveProducts = 0,
    this.lowStockProductCount = 0,
    this.outOfStockProductCount = 0,
    this.pendingQuotations = 0,
    this.draftInvoices = 0,
    this.draftPurchases = 0,
    this.pendingSalesReturnSettlements = 0,
    this.pendingPurchaseReturnSettlements = 0,
  });

  factory DashboardOverviewModel.fromJson(Map<String, dynamic> json) {
    return DashboardOverviewModel(
      todayDate: _s(json['today_date']),
      todaySales: _s(json['today_sales'], '0.00'),
      todayGrossSales: _s(json['today_gross_sales'], '0.00'),
      todayPurchase: _s(json['today_purchase'], '0.00'),
      todayGrossPurchase: _s(json['today_gross_purchase'], '0.00'),
      todayCollections: _s(json['today_collections'], '0.00'),
      todayExpenses: _s(json['today_expenses'], '0.00'),
      currentCustomerOutstanding:
          _s(json['current_customer_outstanding'], '0.00'),
      currentVendorOutstanding: _s(json['current_vendor_outstanding'], '0.00'),
      outstandingBasis: _s(json['outstanding_basis'], 'current'),
      totalActiveCustomers: _i(json['total_active_customers']),
      totalActiveVendors: _i(json['total_active_vendors']),
      totalActiveProducts: _i(json['total_active_products']),
      lowStockProductCount: _i(json['low_stock_product_count']),
      outOfStockProductCount: _i(json['out_of_stock_product_count']),
      pendingQuotations: _i(json['pending_quotations']),
      draftInvoices: _i(json['draft_invoices']),
      draftPurchases: _i(json['draft_purchases']),
      pendingSalesReturnSettlements:
          _i(json['pending_sales_return_settlements']),
      pendingPurchaseReturnSettlements:
          _i(json['pending_purchase_return_settlements']),
    );
  }
}

class DashboardTrendPoint {
  final String bucket;
  final String label;
  final int count;
  final int returnCount;
  final double grossValue;
  final double returnsTotal;
  final double netValue;

  const DashboardTrendPoint({
    required this.bucket,
    required this.label,
    required this.count,
    required this.returnCount,
    required this.grossValue,
    required this.returnsTotal,
    required this.netValue,
  });

  factory DashboardTrendPoint.fromSalesJson(Map<String, dynamic> json) {
    return DashboardTrendPoint(
      bucket: _s(json['bucket']),
      label: _s(json['label']),
      count: _i(json['invoice_count']),
      returnCount: _i(json['return_count']),
      grossValue: _d(json['gross_sales']),
      returnsTotal: _d(json['returns_total']),
      netValue: _d(json['net_sales']),
    );
  }

  factory DashboardTrendPoint.fromPurchaseJson(Map<String, dynamic> json) {
    return DashboardTrendPoint(
      bucket: _s(json['bucket']),
      label: _s(json['label']),
      count: _i(json['purchase_count']),
      returnCount: _i(json['return_count']),
      grossValue: _d(json['gross_purchases']),
      returnsTotal: _d(json['returns_total']),
      netValue: _d(json['net_purchases']),
    );
  }
}

class DashboardTrendChartModel {
  final String period;
  final String groupBy;
  final String dateFrom;
  final String dateTo;
  final String dateConvention;
  final List<DashboardTrendPoint> series;

  const DashboardTrendChartModel({
    this.period = 'month',
    this.groupBy = 'day',
    this.dateFrom = '',
    this.dateTo = '',
    this.dateConvention = '',
    this.series = const [],
  });

  factory DashboardTrendChartModel.fromSalesJson(Map<String, dynamic> json) {
    final raw = json['series'] as List? ?? const [];
    return DashboardTrendChartModel(
      period: _s(json['period'], 'month'),
      groupBy: _s(json['group_by'], 'day'),
      dateFrom: _s(json['date_from']),
      dateTo: _s(json['date_to']),
      dateConvention: _s(json['date_convention']),
      series: raw
          .whereType<Map<String, dynamic>>()
          .map(DashboardTrendPoint.fromSalesJson)
          .toList(),
    );
  }

  factory DashboardTrendChartModel.fromPurchaseJson(Map<String, dynamic> json) {
    final raw = json['series'] as List? ?? const [];
    return DashboardTrendChartModel(
      period: _s(json['period'], 'month'),
      groupBy: _s(json['group_by'], 'day'),
      dateFrom: _s(json['date_from']),
      dateTo: _s(json['date_to']),
      dateConvention: _s(json['date_convention']),
      series: raw
          .whereType<Map<String, dynamic>>()
          .map(DashboardTrendPoint.fromPurchaseJson)
          .toList(),
    );
  }
}

class CashFlowPoint {
  final String bucket;
  final String label;
  final double receipts;
  final double payments;
  final double netCashFlow;

  const CashFlowPoint({
    required this.bucket,
    required this.label,
    required this.receipts,
    required this.payments,
    required this.netCashFlow,
  });

  factory CashFlowPoint.fromJson(Map<String, dynamic> json) {
    return CashFlowPoint(
      bucket: _s(json['bucket']),
      label: _s(json['label']),
      receipts: _d(json['receipts']),
      payments: _d(json['payments']),
      netCashFlow: _d(json['net_cash_flow']),
    );
  }
}

class CashFlowChartModel {
  final String period;
  final String groupBy;
  final String dateFrom;
  final String dateTo;
  final String basisNote;
  final List<CashFlowPoint> series;

  const CashFlowChartModel({
    this.period = 'month',
    this.groupBy = 'day',
    this.dateFrom = '',
    this.dateTo = '',
    this.basisNote = '',
    this.series = const [],
  });

  factory CashFlowChartModel.fromJson(Map<String, dynamic> json) {
    final raw = json['series'] as List? ?? const [];
    return CashFlowChartModel(
      period: _s(json['period'], 'month'),
      groupBy: _s(json['group_by'], 'day'),
      dateFrom: _s(json['date_from']),
      dateTo: _s(json['date_to']),
      basisNote: _s(json['basis_note']),
      series: raw
          .whereType<Map<String, dynamic>>()
          .map(CashFlowPoint.fromJson)
          .toList(),
    );
  }
}

class TopProductItem {
  final int productId;
  final String? productCode;
  final String description;
  final String netQuantity;
  final String netSales;

  const TopProductItem({
    required this.productId,
    this.productCode,
    required this.description,
    required this.netQuantity,
    required this.netSales,
  });

  factory TopProductItem.fromJson(Map<String, dynamic> json) {
    return TopProductItem(
      productId: _i(json['product_id']),
      productCode: json['product_code']?.toString(),
      description: _s(json['description']),
      netQuantity: _s(json['net_quantity'], '0.000'),
      netSales: _s(json['net_sales'], '0.00'),
    );
  }
}

class TopCustomerItem {
  final int customerId;
  final String customerName;
  final int invoiceCount;
  final String netSales;

  const TopCustomerItem({
    required this.customerId,
    required this.customerName,
    required this.invoiceCount,
    required this.netSales,
  });

  factory TopCustomerItem.fromJson(Map<String, dynamic> json) {
    return TopCustomerItem(
      customerId: _i(json['customer_id']),
      customerName: _s(json['customer_name']),
      invoiceCount: _i(json['invoice_count']),
      netSales: _s(json['net_sales'], '0.00'),
    );
  }
}

class TopVendorItem {
  final int vendorId;
  final String vendorCode;
  final String vendorName;
  final int purchaseCount;
  final String netPurchases;

  const TopVendorItem({
    required this.vendorId,
    required this.vendorCode,
    required this.vendorName,
    required this.purchaseCount,
    required this.netPurchases,
  });

  factory TopVendorItem.fromJson(Map<String, dynamic> json) {
    return TopVendorItem(
      vendorId: _i(json['vendor_id']),
      vendorCode: _s(json['vendor_code']),
      vendorName: _s(json['vendor_name']),
      purchaseCount: _i(json['purchase_count']),
      netPurchases: _s(json['net_purchases'], '0.00'),
    );
  }
}

class LowStockItem {
  final int productId;
  final String productCode;
  final String name;
  final String? unitName;
  final String currentStock;
  final String minimumStock;
  final String stockStatus;
  final bool hasCostBasis;

  const LowStockItem({
    required this.productId,
    required this.productCode,
    required this.name,
    this.unitName,
    required this.currentStock,
    required this.minimumStock,
    required this.stockStatus,
    required this.hasCostBasis,
  });

  factory LowStockItem.fromJson(Map<String, dynamic> json) {
    return LowStockItem(
      productId: _i(json['product_id']),
      productCode: _s(json['product_code']),
      name: _s(json['name']),
      unitName: json['unit_name']?.toString(),
      currentStock: _s(json['current_stock'], '0.000'),
      minimumStock: _s(json['minimum_stock'], '0.000'),
      stockStatus: _s(json['stock_status'], 'low_stock'),
      hasCostBasis: _b(json['has_cost_basis']),
    );
  }
}

class RecentInvoiceItem {
  final int id;
  final String invoiceNumber;
  final String customerName;
  final String invoiceDate;
  final String status;
  final String grandTotal;
  final String balanceAmount;

  const RecentInvoiceItem({
    required this.id,
    required this.invoiceNumber,
    required this.customerName,
    required this.invoiceDate,
    required this.status,
    required this.grandTotal,
    required this.balanceAmount,
  });

  factory RecentInvoiceItem.fromJson(Map<String, dynamic> json) {
    return RecentInvoiceItem(
      id: _i(json['id']),
      invoiceNumber: _s(json['invoice_number']),
      customerName: _s(json['customer_name']),
      invoiceDate: _s(json['invoice_date']),
      status: _s(json['status']),
      grandTotal: _s(json['grand_total'], '0.00'),
      balanceAmount: _s(json['balance_amount'], '0.00'),
    );
  }
}

class RecentPurchaseItem {
  final int id;
  final String purchaseNumber;
  final String vendorName;
  final String purchaseDate;
  final String status;
  final String grandTotal;

  const RecentPurchaseItem({
    required this.id,
    required this.purchaseNumber,
    required this.vendorName,
    required this.purchaseDate,
    required this.status,
    required this.grandTotal,
  });

  factory RecentPurchaseItem.fromJson(Map<String, dynamic> json) {
    return RecentPurchaseItem(
      id: _i(json['id']),
      purchaseNumber: _s(json['purchase_number']),
      vendorName: _s(json['vendor_name']),
      purchaseDate: _s(json['purchase_date']),
      status: _s(json['status']),
      grandTotal: _s(json['grand_total'], '0.00'),
    );
  }
}

class RecentPaymentItem {
  final int id;
  final String paymentNumber;
  final String partyType;
  final String partyName;
  final String paymentType;
  final String paymentDate;
  final String totalAmount;
  final String status;

  const RecentPaymentItem({
    required this.id,
    required this.paymentNumber,
    required this.partyType,
    required this.partyName,
    required this.paymentType,
    required this.paymentDate,
    required this.totalAmount,
    required this.status,
  });

  factory RecentPaymentItem.fromJson(Map<String, dynamic> json) {
    return RecentPaymentItem(
      id: _i(json['id']),
      paymentNumber: _s(json['payment_number']),
      partyType: _s(json['party_type']),
      partyName: _s(json['party_name']),
      paymentType: _s(json['payment_type']),
      paymentDate: _s(json['payment_date']),
      totalAmount: _s(json['total_amount'], '0.00'),
      status: _s(json['status']),
    );
  }
}

class RecentExpenseItem {
  final int id;
  final String expenseNumber;
  final String expenseDate;
  final String categoryName;
  final String? vendorName;
  final String totalAmount;
  final String? referenceNumber;

  const RecentExpenseItem({
    required this.id,
    required this.expenseNumber,
    required this.expenseDate,
    required this.categoryName,
    this.vendorName,
    required this.totalAmount,
    this.referenceNumber,
  });

  factory RecentExpenseItem.fromJson(Map<String, dynamic> json) {
    return RecentExpenseItem(
      id: _i(json['id']),
      expenseNumber: _s(json['expense_number']),
      expenseDate: _s(json['expense_date']),
      categoryName: _s(json['category_name']),
      vendorName: json['vendor_name']?.toString(),
      totalAmount: _s(json['total_amount'], '0.00'),
      referenceNumber: json['reference_number']?.toString(),
    );
  }
}

class PendingActionCounts {
  final int draftInvoices;
  final int draftPurchases;
  final int pendingQuotations;
  final int lowStockProducts;
  final int outOfStockProducts;
  final int pendingSalesReturnSettlements;
  final int pendingPurchaseReturnSettlements;

  const PendingActionCounts({
    this.draftInvoices = 0,
    this.draftPurchases = 0,
    this.pendingQuotations = 0,
    this.lowStockProducts = 0,
    this.outOfStockProducts = 0,
    this.pendingSalesReturnSettlements = 0,
    this.pendingPurchaseReturnSettlements = 0,
  });

  factory PendingActionCounts.fromJson(Map<String, dynamic> json) {
    return PendingActionCounts(
      draftInvoices: _i(json['draft_invoices']),
      draftPurchases: _i(json['draft_purchases']),
      pendingQuotations: _i(json['pending_quotations']),
      lowStockProducts: _i(json['low_stock_products']),
      outOfStockProducts: _i(json['out_of_stock_products']),
      pendingSalesReturnSettlements:
          _i(json['pending_sales_return_settlements']),
      pendingPurchaseReturnSettlements:
          _i(json['pending_purchase_return_settlements']),
    );
  }
}

class PendingActionsModel {
  final PendingActionCounts counts;
  final List<RecentInvoiceItem> draftInvoices;
  final List<RecentPurchaseItem> draftPurchases;
  final List<PendingQuotationItem> pendingQuotations;
  final List<LowStockItem> lowStockProducts;

  const PendingActionsModel({
    this.counts = const PendingActionCounts(),
    this.draftInvoices = const [],
    this.draftPurchases = const [],
    this.pendingQuotations = const [],
    this.lowStockProducts = const [],
  });

  factory PendingActionsModel.fromJson(Map<String, dynamic> json) {
    return PendingActionsModel(
      counts: PendingActionCounts.fromJson(
          json['counts'] as Map<String, dynamic>? ?? const {}),
      draftInvoices: (json['draft_invoices'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(RecentInvoiceItem.fromJson)
          .toList(),
      draftPurchases: (json['draft_purchases'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(RecentPurchaseItem.fromJson)
          .toList(),
      pendingQuotations: (json['pending_quotations'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(PendingQuotationItem.fromJson)
          .toList(),
      lowStockProducts: (json['low_stock_products'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(LowStockItem.fromJson)
          .toList(),
    );
  }
}

class PendingQuotationItem {
  final int id;
  final String quotationNumber;
  final String customerName;
  final String quotationDate;
  final String status;
  final String grandTotal;

  const PendingQuotationItem({
    required this.id,
    required this.quotationNumber,
    required this.customerName,
    required this.quotationDate,
    required this.status,
    required this.grandTotal,
  });

  factory PendingQuotationItem.fromJson(Map<String, dynamic> json) {
    return PendingQuotationItem(
      id: _i(json['id']),
      quotationNumber: _s(json['quotation_number']),
      customerName: _s(json['customer_name']),
      quotationDate: _s(json['quotation_date']),
      status: _s(json['status']),
      grandTotal: _s(json['grand_total'], '0.00'),
    );
  }
}
