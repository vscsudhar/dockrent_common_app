import 'dart:async';

import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/views/billing_pos/models/invoice_model.dart';
import 'package:dockrent_app/ui/views/billing_pos/services/invoice_service.dart';
import 'package:dockrent_app/ui/views/customer/models/customer_model.dart';
import 'package:dockrent_app/ui/views/customer/services/customer_service.dart';
import 'package:dockrent_app/ui/views/masters/models/category_model.dart';
import 'package:dockrent_app/ui/views/masters/models/payment_method_model.dart';
import 'package:dockrent_app/ui/views/masters/models/tax_rate_model.dart';
import 'package:dockrent_app/ui/views/masters/models/unit_model.dart';
import 'package:dockrent_app/ui/views/masters/services/masters_service.dart';
import 'package:dockrent_app/ui/views/products/models/product_model.dart';
import 'package:dockrent_app/ui/views/products/services/product_service.dart';
import 'package:stacked/stacked.dart';

class BillingPosViewModel extends BaseViewModel {
  final InvoiceService _invoiceService;
  final CustomerService _customerService;
  final ProductService _productService;
  final MastersService _mastersService;

  BillingPosViewModel({
    InvoiceService? invoiceService,
    CustomerService? customerService,
    ProductService? productService,
    MastersService? mastersService,
  })  : _invoiceService = invoiceService ?? locator<InvoiceService>(),
        _customerService = customerService ?? locator<CustomerService>(),
        _productService = productService ?? locator<ProductService>(),
        _mastersService = mastersService ?? locator<MastersService>();

  List<InvoiceModel> _invoices = const [];
  List<CustomerModel> _customers = const [];
  List<ProductModel> _products = const [];
  List<CategoryModel> _categories = const [];
  List<UnitModel> _units = const [];
  List<TaxRateModel> _taxRates = const [];
  List<PaymentMethodModel> _paymentMethods = const [];
  List<PosHeldCartModel> _heldCarts = const [];

  bool _isLoading = false;
  bool _isMutating = false;
  String? _errorMessage;
  String _searchQuery = '';
  int? _customerIdFilter;
  String? _statusFilter;
  String? _paymentStatusFilter;
  String? _dateFromFilter;
  String? _dateToFilter;
  String _sortBy = 'invoice_date';
  String _sortDirection = 'desc';
  int _currentPage = 1;
  int _lastPage = 1;
  int _total = 0;

  Timer? _searchDebounce;
  int _requestEpoch = 0;
  int _referenceEpoch = 0;

  List<InvoiceModel> get invoices => _invoices;
  List<CustomerModel> get customers => _customers;
  List<ProductModel> get products => _products;
  List<CategoryModel> get categories => _categories;
  List<UnitModel> get units => _units;
  List<TaxRateModel> get taxRates => _taxRates;
  List<PaymentMethodModel> get paymentMethods => _paymentMethods;
  List<PosHeldCartModel> get heldCarts => _heldCarts;

  bool get isLoading => _isLoading;
  bool get isMutating => _isMutating;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  int? get customerIdFilter => _customerIdFilter;
  String? get statusFilter => _statusFilter;
  String? get paymentStatusFilter => _paymentStatusFilter;
  String? get dateFromFilter => _dateFromFilter;
  String? get dateToFilter => _dateToFilter;
  String get sortBy => _sortBy;
  String get sortDirection => _sortDirection;
  int get currentPage => _currentPage;
  int get lastPage => _lastPage;
  int get total => _total;

  Future<void> init() async {
    await Future.wait([
      loadReferenceData(),
      loadInvoices(page: 1, force: true),
      loadHeldCarts(),
    ]);
  }

  Future<void> loadReferenceData() async {
    final epoch = ++_referenceEpoch;
    try {
      final results = await Future.wait([
        _customerService.getCustomers(isActive: true, perPage: 100),
        _productService.getProducts(isActive: true, perPage: 100),
        _mastersService.getCategories(isActive: true, perPage: 100),
        _mastersService.getUnits(isActive: true, perPage: 100),
        _mastersService.getTaxRates(isActive: true, perPage: 100),
        _mastersService.getPaymentMethods(isActive: true, perPage: 100),
      ]);
      if (epoch != _referenceEpoch) return;

      _customers = results[0].items as List<CustomerModel>;
      _products = results[1].items as List<ProductModel>;
      _categories = results[2].items as List<CategoryModel>;
      _units = results[3].items as List<UnitModel>;
      _taxRates = results[4].items as List<TaxRateModel>;
      _paymentMethods = results[5].items as List<PaymentMethodModel>;
      notifyListeners();
    } catch (_) {
      // Reference errors surface when interacting with forms/POS.
    }
  }

  Future<void> loadHeldCarts() async {
    final epoch = _referenceEpoch;
    try {
      final carts = await _invoiceService.getHeldCarts();
      if (epoch != _referenceEpoch) return;
      _heldCarts = carts;
      notifyListeners();
    } catch (_) {
      // Ignore silent held cart load failure; surfaced on explicit action.
    }
  }

  Future<void> loadInvoices({int? page, bool force = false}) async {
    if (_isLoading && !force) return;

    final targetPage = page ?? _currentPage;
    final epoch = ++_requestEpoch;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _invoiceService.getInvoices(
        search: _searchQuery,
        customerId: _customerIdFilter,
        status: _statusFilter,
        paymentStatus: _paymentStatusFilter,
        dateFrom: _dateFromFilter,
        dateTo: _dateToFilter,
        page: targetPage,
        sortBy: _sortBy,
        sortDirection: _sortDirection,
      );
      if (epoch != _requestEpoch) return;

      _invoices = result.items;
      _currentPage = result.meta.currentPage;
      _lastPage = result.meta.lastPage;
      _total = result.meta.total;
    } on ApiException catch (e) {
      if (epoch != _requestEpoch) return;
      _errorMessage = e.message;
    } catch (_) {
      if (epoch != _requestEpoch) return;
      _errorMessage = 'Failed to load invoices.';
    } finally {
      if (epoch == _requestEpoch) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  void onSearchChanged(String value) {
    _searchQuery = value;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      loadInvoices(page: 1, force: true);
    });
  }

  Future<void> setCustomerIdFilter(int? value) async {
    if (_customerIdFilter == value) return;
    _customerIdFilter = value;
    await loadInvoices(page: 1, force: true);
  }

  Future<void> setStatusFilter(String? value) async {
    if (_statusFilter == value) return;
    _statusFilter = value;
    await loadInvoices(page: 1, force: true);
  }

  Future<void> setPaymentStatusFilter(String? value) async {
    if (_paymentStatusFilter == value) return;
    _paymentStatusFilter = value;
    await loadInvoices(page: 1, force: true);
  }

  Future<void> setDateRangeFilter({String? from, String? to}) async {
    final normalizedFrom = from?.trim().isEmpty == true ? null : from?.trim();
    final normalizedTo = to?.trim().isEmpty == true ? null : to?.trim();
    if (_dateFromFilter == normalizedFrom && _dateToFilter == normalizedTo) {
      return;
    }
    _dateFromFilter = normalizedFrom;
    _dateToFilter = normalizedTo;
    await loadInvoices(page: 1, force: true);
  }

  Future<void> setSort(String sortBy, String sortDirection) async {
    if (_sortBy == sortBy && _sortDirection == sortDirection) return;
    _sortBy = sortBy;
    _sortDirection = sortDirection;
    await loadInvoices(page: 1, force: true);
  }

  Future<void> clearFilters() async {
    _searchDebounce?.cancel();
    _searchQuery = '';
    _customerIdFilter = null;
    _statusFilter = null;
    _paymentStatusFilter = null;
    _dateFromFilter = null;
    _dateToFilter = null;
    _sortBy = 'invoice_date';
    _sortDirection = 'desc';
    await loadInvoices(page: 1, force: true);
  }

  Future<InvoiceModel> getInvoiceDetails(int id) {
    return _invoiceService.getInvoice(id);
  }

  Future<InvoiceModel> saveDraft({
    int? id,
    int? customerId,
    String? customerName,
    String? customerPhone,
    String? customerEmail,
    String? billingAddress,
    String? shippingAddress,
    required String invoiceDate,
    String? dueDate,
    String? invoiceDiscountType,
    double invoiceDiscountValue = 0.0,
    double roundOff = 0.0,
    String? notes,
    String? termsAndConditions,
    required List<InvoiceItemInput> items,
  }) async {
    if (_isMutating) {
      throw const ApiException(
        message: 'Another operation is already in progress.',
        statusCode: 409,
      );
    }
    _isMutating = true;
    notifyListeners();

    try {
      final saved = id == null
          ? await _invoiceService.createDraft(
              customerId: customerId,
              customerName: customerName,
              customerPhone: customerPhone,
              customerEmail: customerEmail,
              billingAddress: billingAddress,
              shippingAddress: shippingAddress,
              invoiceDate: invoiceDate,
              dueDate: dueDate,
              invoiceDiscountType: invoiceDiscountType,
              invoiceDiscountValue: invoiceDiscountValue,
              roundOff: roundOff,
              notes: notes,
              termsAndConditions: termsAndConditions,
              items: items,
            )
          : await _invoiceService.updateDraft(
              id,
              customerId: customerId,
              customerName: customerName,
              customerPhone: customerPhone,
              customerEmail: customerEmail,
              billingAddress: billingAddress,
              shippingAddress: shippingAddress,
              invoiceDate: invoiceDate,
              dueDate: dueDate,
              invoiceDiscountType: invoiceDiscountType,
              invoiceDiscountValue: invoiceDiscountValue,
              roundOff: roundOff,
              notes: notes,
              termsAndConditions: termsAndConditions,
              items: items,
            );
      await loadInvoices(page: id == null ? 1 : _currentPage, force: true);
      return saved;
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<InvoiceModel> saveAndIssueInvoice({
    int? id,
    int? customerId,
    String? customerName,
    String? customerPhone,
    String? customerEmail,
    String? billingAddress,
    String? shippingAddress,
    required String invoiceDate,
    String? dueDate,
    String? invoiceDiscountType,
    double invoiceDiscountValue = 0.0,
    double roundOff = 0.0,
    String? notes,
    String? termsAndConditions,
    required List<InvoiceItemInput> items,
  }) async {
    if (_isMutating) {
      throw const ApiException(
        message: 'Another operation is already in progress.',
        statusCode: 409,
      );
    }
    _isMutating = true;
    notifyListeners();

    try {
      final saved = id == null
          ? await _invoiceService.createDraft(
              customerId: customerId,
              customerName: customerName,
              customerPhone: customerPhone,
              customerEmail: customerEmail,
              billingAddress: billingAddress,
              shippingAddress: shippingAddress,
              invoiceDate: invoiceDate,
              dueDate: dueDate,
              invoiceDiscountType: invoiceDiscountType,
              invoiceDiscountValue: invoiceDiscountValue,
              roundOff: roundOff,
              notes: notes,
              termsAndConditions: termsAndConditions,
              items: items,
            )
          : await _invoiceService.updateDraft(
              id,
              customerId: customerId,
              customerName: customerName,
              customerPhone: customerPhone,
              customerEmail: customerEmail,
              billingAddress: billingAddress,
              shippingAddress: shippingAddress,
              invoiceDate: invoiceDate,
              dueDate: dueDate,
              invoiceDiscountType: invoiceDiscountType,
              invoiceDiscountValue: invoiceDiscountValue,
              roundOff: roundOff,
              notes: notes,
              termsAndConditions: termsAndConditions,
              items: items,
            );
      final issued = await _invoiceService.issueInvoice(saved.id);
      await loadInvoices(page: 1, force: true);
      return issued;
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<InvoiceModel> checkoutPosCart({
    int? customerId,
    String? customerName,
    String? customerPhone,
    String? customerEmail,
    String? billingAddress,
    String? shippingAddress,
    required String invoiceDate,
    String? dueDate,
    String? invoiceDiscountType,
    double invoiceDiscountValue = 0.0,
    double roundOff = 0.0,
    String? notes,
    String? termsAndConditions,
    required List<InvoiceItemInput> items,
    List<InvoicePaymentInput> payments = const [],
  }) async {
    if (_isMutating) {
      throw const ApiException(
        message: 'Checkout is already in progress.',
        statusCode: 409,
      );
    }
    _isMutating = true;
    notifyListeners();

    try {
      final draft = await _invoiceService.createDraft(
        customerId: customerId,
        customerName: customerName,
        customerPhone: customerPhone,
        customerEmail: customerEmail,
        billingAddress: billingAddress,
        shippingAddress: shippingAddress,
        invoiceDate: invoiceDate,
        dueDate: dueDate,
        invoiceDiscountType: invoiceDiscountType,
        invoiceDiscountValue: invoiceDiscountValue,
        roundOff: roundOff,
        notes: notes,
        termsAndConditions: termsAndConditions,
        items: items,
      );

      try {
        final issued = await _invoiceService.issueInvoice(
          draft.id,
          payments: payments,
        );
        await loadInvoices(page: 1, force: true);
        return issued;
      } catch (e) {
        // Clean up draft if issue fails (e.g. insufficient stock) so user can retry from preserved POS cart.
        try {
          await _invoiceService.deleteDraft(draft.id);
        } catch (_) {}
        rethrow;
      }
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> issueInvoice(
    InvoiceModel invoice, {
    List<InvoicePaymentInput> payments = const [],
  }) async {
    if (_isMutating) return 'Another operation is in progress.';
    _isMutating = true;
    notifyListeners();

    try {
      await _invoiceService.issueInvoice(invoice.id, payments: payments);
      await loadInvoices(force: true);
      return null;
    } on ApiException catch (e) {
      if (e.statusCode == 409) {
        await loadInvoices(force: true);
      }
      return e.message;
    } catch (_) {
      return 'Failed to issue invoice.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> recordPayments(
    InvoiceModel invoice, {
    required List<InvoicePaymentInput> payments,
  }) async {
    if (_isMutating) return 'Another operation is in progress.';
    _isMutating = true;
    notifyListeners();

    try {
      await _invoiceService.recordPayments(invoice.id, payments: payments);
      await loadInvoices(force: true);
      return null;
    } on ApiException catch (e) {
      if (e.statusCode == 409) {
        await loadInvoices(force: true);
      }
      return e.message;
    } catch (_) {
      return 'Failed to record payment.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> cancelInvoice(InvoiceModel invoice) async {
    if (_isMutating) return 'Another operation is in progress.';
    _isMutating = true;
    notifyListeners();

    try {
      await _invoiceService.cancelInvoice(invoice.id);
      await loadInvoices(force: true);
      return null;
    } on ApiException catch (e) {
      if (e.statusCode == 409) {
        await loadInvoices(force: true);
      }
      return e.message;
    } catch (_) {
      return 'Failed to cancel invoice.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> deleteDraft(InvoiceModel invoice) async {
    if (_isMutating) return 'Another operation is in progress.';
    _isMutating = true;
    notifyListeners();

    try {
      await _invoiceService.deleteDraft(invoice.id);
      final nextPage = _invoices.length == 1 && _currentPage > 1
          ? _currentPage - 1
          : _currentPage;
      await loadInvoices(page: nextPage, force: true);
      return null;
    } on ApiException catch (e) {
      if (e.statusCode == 409) {
        await loadInvoices(force: true);
      }
      return e.message;
    } catch (_) {
      return 'Failed to delete draft invoice.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<PosHeldCartModel> holdCart({
    String? holdReference,
    int? customerId,
    String? customerName,
    String? customerPhone,
    required Map<String, dynamic> payload,
  }) async {
    if (_isMutating) {
      throw const ApiException(
        message: 'Another operation is in progress.',
        statusCode: 409,
      );
    }
    _isMutating = true;
    notifyListeners();

    try {
      final cart = await _invoiceService.holdCart(
        holdReference: holdReference,
        customerId: customerId,
        customerName: customerName,
        customerPhone: customerPhone,
        payload: payload,
      );
      await loadHeldCarts();
      return cart;
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> deleteHeldCart(int id) async {
    if (_isMutating) return 'Another operation is in progress.';
    _isMutating = true;
    notifyListeners();

    try {
      await _invoiceService.deleteHeldCart(id);
      await loadHeldCarts();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to remove held cart.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<void> onCompanyChanged() async {
    _searchDebounce?.cancel();
    _requestEpoch++;
    _referenceEpoch++;
    _invoices = const [];
    _customers = const [];
    _products = const [];
    _categories = const [];
    _units = const [];
    _taxRates = const [];
    _paymentMethods = const [];
    _heldCarts = const [];
    _searchQuery = '';
    _customerIdFilter = null;
    _statusFilter = null;
    _paymentStatusFilter = null;
    _dateFromFilter = null;
    _dateToFilter = null;
    _sortBy = 'invoice_date';
    _sortDirection = 'desc';
    _errorMessage = null;
    _currentPage = 1;
    _lastPage = 1;
    _total = 0;
    _isLoading = false;
    notifyListeners();

    await init();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }
}
