import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/app/app.router.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/models/company/company_membership_model.dart';
import 'package:dockrent_app/services/session_service.dart';
import 'package:stacked/stacked.dart';
import 'package:stacked_services/stacked_services.dart';

class CompanySelectorViewModel extends BaseViewModel {
  final SessionService _sessionService;
  final NavigationService _navigationService;

  CompanySelectorViewModel({
    SessionService? sessionService,
    NavigationService? navigationService,
  })  : _sessionService = sessionService ?? locator<SessionService>(),
        _navigationService = navigationService ?? locator<NavigationService>();

  String? _errorMessage;
  int? _selectingCompanyId;

  List<CompanyMembershipModel> get companies => _sessionService.companies;
  String? get errorMessage => _errorMessage;
  int? get selectingCompanyId => _selectingCompanyId;
  String get userName => _sessionService.currentUser?.name ?? '';

  Future<void> init() async {
    if (_sessionService.companies.isEmpty) {
      await refreshCompanies();
    }
  }

  Future<void> refreshCompanies() async {
    _errorMessage = null;
    setBusy(true);
    try {
      await _sessionService.refreshCompanies();
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Failed to load companies.';
    } finally {
      setBusy(false);
    }
  }

  Future<bool> selectCompany(int companyId) async {
    _errorMessage = null;
    _selectingCompanyId = companyId;
    setBusy(true);

    try {
      await _sessionService.selectAndVerifyCompany(companyId);
      await _navigationService.clearStackAndShow(Routes.dashboardView);
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Unable to verify selected company.';
      return false;
    } finally {
      _selectingCompanyId = null;
      setBusy(false);
    }
  }

  Future<void> logout() async {
    setBusy(true);
    try {
      await _sessionService.logout();
    } finally {
      setBusy(false);
    }
  }
}
