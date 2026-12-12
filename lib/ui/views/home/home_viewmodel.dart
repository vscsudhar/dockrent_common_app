import 'package:dockrent_app/app/app.bottomsheets.dart';
import 'package:dockrent_app/app/app.dialogs.dart';
import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/common/app_strings.dart';
import 'package:dockrent_app/ui/views/expense/models/expense_model.dart';
import 'package:dockrent_app/ui/views/expense/services/expense_service.dart';
import 'package:stacked/stacked.dart';
import 'package:stacked_services/stacked_services.dart';

class HomeViewModel extends BaseViewModel {
  final _dialogService = locator<DialogService>();
  final _bottomSheetService = locator<BottomSheetService>();
  final ExpenseService? _expenseService;

  HomeViewModel({ExpenseService? expenseService})
      : _expenseService = expenseService ??
            (locator.isRegistered<ExpenseService>()
                ? locator<ExpenseService>()
                : null);

  String get counterLabel => 'Counter is: $_counter';

  int _counter = 0;

  ExpenseSummaryModel? _expenseSummary;
  bool _isLoadingExpenseSummary = false;
  String? _expenseSummaryError;
  int _summaryEpoch = 0;

  ExpenseSummaryModel? get expenseSummary => _expenseSummary;
  bool get isLoadingExpenseSummary => _isLoadingExpenseSummary;
  String? get expenseSummaryError => _expenseSummaryError;

  Future<void> init() async {
    await loadExpenseSummary();
  }

  Future<void> loadExpenseSummary() async {
    final service = _expenseService;
    if (service == null) return;

    final epoch = ++_summaryEpoch;
    _isLoadingExpenseSummary = true;
    _expenseSummaryError = null;
    rebuildUi();

    try {
      final result = await service.getSummary();
      if (epoch != _summaryEpoch) return;
      _expenseSummary = result;
    } on ApiException catch (e) {
      if (epoch != _summaryEpoch) return;
      _expenseSummaryError = e.message;
    } catch (_) {
      if (epoch != _summaryEpoch) return;
      _expenseSummaryError = 'Failed to load expense summary.';
    } finally {
      if (epoch == _summaryEpoch) {
        _isLoadingExpenseSummary = false;
        rebuildUi();
      }
    }
  }

  void incrementCounter() {
    _counter++;
    rebuildUi();
  }

  void showDialog() {
    _dialogService.showCustomDialog(
      variant: DialogType.infoAlert,
      title: 'Stacked Rocks!',
      description: 'Give stacked $_counter stars on Github',
    );
  }

  void showBottomSheet() {
    _bottomSheetService.showCustomSheet(
      variant: BottomSheetType.notice,
      title: ksHomeBottomSheetTitle,
      description: ksHomeBottomSheetDescription,
    );
  }
}
