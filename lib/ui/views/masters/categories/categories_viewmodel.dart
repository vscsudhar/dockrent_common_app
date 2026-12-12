import 'dart:async';

import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/ui/views/masters/models/category_model.dart';
import 'package:dockrent_app/ui/views/masters/services/masters_service.dart';
import 'package:stacked/stacked.dart';

class CategoriesViewModel extends BaseViewModel {
  final MastersService _mastersService;

  CategoriesViewModel({MastersService? mastersService})
      : _mastersService = mastersService ?? locator<MastersService>();

  List<CategoryModel> _categories = const [];
  bool _isLoading = false;
  bool _isMutating = false;
  String? _errorMessage;
  String _searchQuery = '';
  bool? _activeFilter;
  int _currentPage = 1;
  int _lastPage = 1;
  int _total = 0;
  Timer? _searchDebounce;

  List<CategoryModel> get categories => _categories;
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
    await loadCategories(page: 1);
  }

  Future<void> loadCategories({int? page}) async {
    if (_isLoading) {
      return;
    }

    final targetPage = page ?? _currentPage;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _mastersService.getCategories(
        search: _searchQuery,
        isActive: _activeFilter,
        page: targetPage,
      );

      _categories = result.items;
      _currentPage = result.meta.currentPage;
      _lastPage = result.meta.lastPage;
      _total = result.meta.total;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Failed to load categories.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void onSearchChanged(String value) {
    _searchQuery = value;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      loadCategories(page: 1);
    });
  }

  Future<void> setActiveFilter(bool? value) async {
    if (_activeFilter == value) {
      return;
    }
    _activeFilter = value;
    await loadCategories(page: 1);
  }

  Future<void> onCompanyChanged() async {
    _searchDebounce?.cancel();
    _categories = const [];
    _errorMessage = null;
    _currentPage = 1;
    _lastPage = 1;
    _total = 0;
    notifyListeners();
    await loadCategories(page: 1);
  }

  /// Returns parent candidates excluding [editing] and all of its descendants
  /// to prevent self-parenting and circular hierarchies in the UI.
  List<CategoryModel> eligibleParentsFor(CategoryModel? editing) {
    if (editing == null) {
      return _categories;
    }

    final excludedIds = <int>{editing.id};
    final queue = <int>[editing.id];

    while (queue.isNotEmpty) {
      final currentId = queue.removeAt(0);
      for (final cat in _categories) {
        if (cat.parentId == currentId && excludedIds.add(cat.id)) {
          queue.add(cat.id);
        }
        if (cat.id == currentId) {
          for (final child in cat.children) {
            if (excludedIds.add(child.id)) {
              queue.add(child.id);
            }
          }
        }
      }
    }

    return _categories.where((c) => !excludedIds.contains(c.id)).toList();
  }

  Future<CategoryModel> saveCategory({
    int? id,
    required String name,
    required String slug,
    String? description,
    int? parentId,
    int sortOrder = 0,
    bool isActive = true,
  }) async {
    _isMutating = true;
    notifyListeners();

    try {
      final saved = id == null
          ? await _mastersService.createCategory(
              name: name,
              slug: slug,
              description: description,
              parentId: parentId,
              sortOrder: sortOrder,
              isActive: isActive,
            )
          : await _mastersService.updateCategory(
              id,
              name: name,
              slug: slug,
              description: description,
              parentId: parentId,
              sortOrder: sortOrder,
              isActive: isActive,
            );

      await loadCategories(page: id == null ? 1 : _currentPage);
      return saved;
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> toggleStatus(CategoryModel category) async {
    _isMutating = true;
    notifyListeners();

    try {
      await _mastersService.updateCategoryStatus(
        category.id,
        isActive: !category.isActive,
      );
      await loadCategories(page: _currentPage);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to update category status.';
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<String?> deleteCategory(CategoryModel category) async {
    _isMutating = true;
    notifyListeners();

    try {
      await _mastersService.deleteCategory(category.id);
      final nextPage = _categories.length == 1 && _currentPage > 1
          ? _currentPage - 1
          : _currentPage;
      await loadCategories(page: nextPage);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to delete category.';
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
