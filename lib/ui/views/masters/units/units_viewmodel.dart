import 'dart:async';

import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/views/masters/models/unit_model.dart';
import 'package:dockrent_app/ui/views/masters/services/masters_service.dart';
import 'package:stacked/stacked.dart';

class UnitsViewModel extends BaseViewModel {
  final MastersService _mastersService;

  UnitsViewModel({MastersService? mastersService})
      : _mastersService = mastersService ?? locator<MastersService>();

  List<UnitModel> _units = const [];
  bool _isLoading = false;
  bool _isMutating = false;
  String? _errorMessage;
  String _searchQuery = '';
  bool? _activeFilter;
  int _currentPage = 1;
  int _lastPage = 1;
  int _total = 0;
  Timer? _searchDebounce;

  List<UnitModel> get units => _units;
  bool get isLoading => _isLoading;
  bool get isMutating => _isMutating;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  bool? get activeFilter => _activeFilter;
  int get currentPage => _currentPage;
  int get lastPage => _lastPage;
  int get total => _total;
  bool get hasActiveFilters =>
      _searchQuery.trim().isNotEmpty || _activeFilter != null;

  Future<void> init() async {
    await loadUnits(page: 1);
  }

  Future<void> loadUnits({int? page}) async {
    if (_isLoading) {
      return;
    }

    final targetPage = page ?? _currentPage;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _mastersService.getUnits(
        search: _searchQuery,
        isActive: _activeFilter,
        page: targetPage,
      );

      _units = result.items;
      _currentPage = result.meta.currentPage;
      _lastPage = result.meta.lastPage;
      _total = result.meta.total;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Failed to load units.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void onSearchChanged(String value) {
    _searchQuery = value;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      loadUnits(page: 1);
    });
  }

  Future<void> setActiveFilter(bool? value) async {
    if (_activeFilter == value) {
      return;
    }
    _activeFilter = value;
    await loadUnits(page: 1);
  }

  Future<void> onCompanyChanged() async {
    _searchDebounce?.cancel();
    _units = const [];
    _errorMessage = null;
    _currentPage = 1;
    _lastPage = 1;
    _total = 0;
    notifyListeners();
    await loadUnits(page: 1);
  }

  Future<UnitModel> saveUnit({
    int? id,
    required String name,
    required String shortName,
    bool allowDecimal = false,
    bool isActive = true,
  }) async {
    _isMutating = true;
    notifyListeners();

    try {
      final saved = id == null
          ? await _mastersService.createUnit(
              name: name,
              shortName: shortName,
              allowDecimal: allowDecimal,
              isActive: isActive,
            )
          : await _mastersService.updateUnit(
              id,
              name: name,
              shortName: shortName,
              allowDecimal: allowDecimal,
              isActive: isActive,
            );

      await loadUnits(page: id == null ? 1 : _currentPage);
      return saved;
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> toggleStatus(UnitModel unit) async {
    _isMutating = true;
    notifyListeners();

    try {
      await _mastersService.updateUnitStatus(
        unit.id,
        isActive: !unit.isActive,
      );
      await loadUnits(page: _currentPage);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to update unit status.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> deleteUnit(UnitModel unit) async {
    _isMutating = true;
    notifyListeners();

    try {
      await _mastersService.deleteUnit(unit.id);
      final nextPage = _units.length == 1 && _currentPage > 1
          ? _currentPage - 1
          : _currentPage;
      await loadUnits(page: nextPage);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to delete unit.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }
}
