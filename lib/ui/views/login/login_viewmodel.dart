import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/app/app.router.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/services/session_service.dart';
import 'package:stacked/stacked.dart';
import 'package:stacked_services/stacked_services.dart';

class LoginViewModel extends BaseViewModel {
  final SessionService _sessionService;
  final NavigationService _navigationService;

  LoginViewModel({
    SessionService? sessionService,
    NavigationService? navigationService,
  })  : _sessionService = sessionService ?? locator<SessionService>(),
        _navigationService = navigationService ?? locator<NavigationService>();

  bool _obscurePassword = true;
  String? _generalError;
  String? _emailError;
  String? _passwordError;

  bool get obscurePassword => _obscurePassword;
  String? get generalError => _generalError;
  String? get emailError => _emailError;
  String? get passwordError => _passwordError;

  void togglePasswordVisibility() {
    _obscurePassword = !_obscurePassword;
    notifyListeners();
  }

  void clearFieldErrors() {
    if (_generalError != null ||
        _emailError != null ||
        _passwordError != null) {
      _generalError = null;
      _emailError = null;
      _passwordError = null;
      notifyListeners();
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _generalError = null;
    _emailError = null;
    _passwordError = null;

    final trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty) {
      _emailError = 'Email is required.';
    }
    if (password.isEmpty) {
      _passwordError = 'Password is required.';
    }
    if (_emailError != null || _passwordError != null) {
      notifyListeners();
      return false;
    }

    setBusy(true);
    try {
      final outcome = await _sessionService.login(
        email: trimmedEmail,
        password: password,
      );

      switch (outcome) {
        case SessionRestoreOutcome.ready:
          await _navigationService.clearStackAndShow(Routes.dashboardView);
        case SessionRestoreOutcome.needsCompanySelection:
        case SessionRestoreOutcome.noCompanies:
          await _navigationService
              .clearStackAndShow(Routes.companySelectorView);
        case SessionRestoreOutcome.unauthenticated:
          _generalError = 'Unable to establish session. Please try again.';
          notifyListeners();
          return false;
      }

      return true;
    } on ApiException catch (e) {
      _emailError = e.fieldError('email');
      _passwordError = e.fieldError('password');
      if (_emailError == null && _passwordError == null) {
        _generalError = e.message;
      } else if (e.statusCode != 422) {
        _generalError = e.message;
      }
      notifyListeners();
      return false;
    } catch (_) {
      _generalError = 'An unexpected error occurred. Please try again.';
      notifyListeners();
      return false;
    } finally {
      setBusy(false);
    }
  }
}
