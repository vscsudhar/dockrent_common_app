import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/app/app.router.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/services/session_service.dart';
import 'package:stacked/stacked.dart';
import 'package:stacked_services/stacked_services.dart';

class StartupViewModel extends BaseViewModel {
  final SessionService _sessionService;
  final NavigationService _navigationService;

  StartupViewModel({
    SessionService? sessionService,
    NavigationService? navigationService,
  })  : _sessionService = sessionService ?? locator<SessionService>(),
        _navigationService = navigationService ?? locator<NavigationService>();

  String? _errorMessage;

  String? get errorMessage => _errorMessage;

  Future<void> runStartupLogic() async {
    _errorMessage = null;
    setBusy(true);

    try {
      final outcome = await _sessionService.restoreSession();

      switch (outcome) {
        case SessionRestoreOutcome.unauthenticated:
          await _navigationService.replaceWithLoginView();
        case SessionRestoreOutcome.ready:
          await _navigationService.replaceWithDashboardView();
        case SessionRestoreOutcome.needsCompanySelection:
        case SessionRestoreOutcome.noCompanies:
          await _navigationService.replaceWithCompanySelectorView();
      }
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
    } catch (_) {
      _errorMessage = 'Unable to start application. Please try again.';
      notifyListeners();
    } finally {
      setBusy(false);
    }
  }
}
