import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/views/expense/models/expense_model.dart';
import 'package:dockrent_app/ui/views/expense/services/expense_service.dart';
import 'package:stacked/stacked.dart';

class ExpenseReportViewModel extends BaseViewModel {
  final ExpenseService _expenseService;

  ExpenseReportViewModel({ExpenseService? expenseService})
      : _expenseService = expenseService ?? locator<ExpenseService>();

  ExpenseReportModel _report = const ExpenseReportModel();
  bool _isLoading = false;
  String? _errorMessage;

  String? _dateFrom;
  String? _dateTo;
  int? _categoryId;
  int? _paymentMethodId;
  int? _vendorId;
  int _currentPage = 1;
  int _requestEpoch = 0;

  ExpenseReportModel get report => _report;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  String? get dateFrom => _dateFrom;
  String? get dateTo => _dateTo;
  int? get categoryId => _categoryId;
  int? get paymentMethodId => _paymentMethodId;
  int? get vendorId => _vendorId;
  int get currentPage => _currentPage;

  bool get hasActiveFilters =>
      (_dateFrom != null && _dateFrom!.isNotEmpty) ||
      (_dateTo != null && _dateTo!.isNotEmpty) ||
      _categoryId != null ||
      _paymentMethodId != null ||
      _vendorId != null;

  Future<void> loadReport({int? page, bool force = false}) async {
    if (_isLoading && !force) return;

    final targetPage = page ?? _currentPage;
    final epoch = ++_requestEpoch;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _expenseService.getReport(
        dateFrom: _dateFrom,
        dateTo: _dateTo,
        expenseCategoryId: _categoryId,
        paymentMethodId: _paymentMethodId,
        vendorId: _vendorId,
        page: targetPage,
      );
      if (epoch != _requestEpoch) return;

      _report = result;
      _currentPage = result.records.meta.currentPage;
    } on ApiException catch (e) {
      if (epoch != _requestEpoch) return;
      _errorMessage = e.message;
    } catch (_) {
      if (epoch != _requestEpoch) return;
      _errorMessage = 'Failed to load expense report.';
    } finally {
      if (epoch == _requestEpoch) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> setDateRange({String? from, String? to}) async {
    _dateFrom = (from != null && from.trim().isNotEmpty) ? from.trim() : null;
    _dateTo = (to != null && to.trim().isNotEmpty) ? to.trim() : null;
    await loadReport(page: 1, force: true);
  }

  Future<void> setCategoryId(int? value) async {
    if (_categoryId == value) return;
    _categoryId = value;
    await loadReport(page: 1, force: true);
  }

  Future<void> setPaymentMethodId(int? value) async {
    if (_paymentMethodId == value) return;
    _paymentMethodId = value;
    await loadReport(page: 1, force: true);
  }

  Future<void> setVendorId(int? value) async {
    if (_vendorId == value) return;
    _vendorId = value;
    await loadReport(page: 1, force: true);
  }

  Future<void> clearFilters() async {
    _dateFrom = null;
    _dateTo = null;
    _categoryId = null;
    _paymentMethodId = null;
    _vendorId = null;
    await loadReport(page: 1, force: true);
  }

  Future<void> onCompanyChanged() async {
    _requestEpoch++;
    _report = const ExpenseReportModel();
    _dateFrom = null;
    _dateTo = null;
    _categoryId = null;
    _paymentMethodId = null;
    _vendorId = null;
    _currentPage = 1;
    _errorMessage = null;
    _isLoading = false;
    notifyListeners();
    await loadReport(page: 1, force: true);
  }
}
