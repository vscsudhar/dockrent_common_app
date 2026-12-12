import 'package:dockrent_app/ui/common/app_colors.dart';
import 'package:dockrent_app/ui/common/app_spacing.dart';
import 'package:dockrent_app/ui/views/login/login_viewmodel.dart';
import 'package:dockrent_app/ui/widgets/app_button.dart';
import 'package:dockrent_app/ui/widgets/app_card.dart';
import 'package:dockrent_app/ui/widgets/app_text_field.dart';
import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return ViewModelBuilder<LoginViewModel>.reactive(
      viewModelBuilder: () => LoginViewModel(),
      builder: (context, viewModel, child) {
        return Scaffold(
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  cs.primary.withValues(alpha: 0.08),
                  AppColors.canvas(context),
                  cs.secondary.withValues(alpha: 0.06),
                ],
              ),
            ),
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: AppCard(
                      padding: const EdgeInsets.all(28),
                      borderRadius: AppRadius.xlAll,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: cs.primary.withValues(alpha: 0.08),
                                borderRadius: AppRadius.lgAll,
                              ),
                              child: ClipRRect(
                                borderRadius: AppRadius.mdAll,
                                child: Image.asset(
                                  'assets/images/dockrent_logo.png',
                                  height: 60,
                                  width: 60,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Welcome to DockRent',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Sign in to manage billing, inventory & accounts',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 24),
                          if (viewModel.generalError != null) ...[
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.error.withValues(alpha: 0.10),
                                borderRadius: AppRadius.mdAll,
                                border: Border.all(
                                  color: AppColors.error.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline_rounded,
                                    color: AppColors.error,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      viewModel.generalError!,
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color: AppColors.error,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                          AppTextField(
                            controller: _emailController,
                            label: 'Email address',
                            hint: 'you@company.com',
                            prefixIcon: Icons.email_outlined,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            enabled: !viewModel.isBusy,
                            errorText: viewModel.emailError,
                            onChanged: (_) => viewModel.clearFieldErrors(),
                          ),
                          const SizedBox(height: 14),
                          AppTextField(
                            controller: _passwordController,
                            label: 'Password',
                            prefixIcon: Icons.lock_outline_rounded,
                            obscureText: viewModel.obscurePassword,
                            textInputAction: TextInputAction.done,
                            enabled: !viewModel.isBusy,
                            errorText: viewModel.passwordError,
                            onChanged: (_) => viewModel.clearFieldErrors(),
                            onSubmitted: (_) => viewModel.login(
                              email: _emailController.text,
                              password: _passwordController.text,
                            ),
                            suffixIcon: IconButton(
                              onPressed: viewModel.isBusy
                                  ? null
                                  : viewModel.togglePasswordVisibility,
                              icon: Icon(
                                viewModel.obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 20,
                              ),
                              tooltip: viewModel.obscurePassword
                                  ? 'Show password'
                                  : 'Hide password',
                            ),
                          ),
                          const SizedBox(height: 22),
                          AppButton(
                            label: 'Sign In',
                            icon: Icons.login_rounded,
                            expanded: true,
                            isLoading: viewModel.isBusy,
                            onPressed: () => viewModel.login(
                              email: _emailController.text,
                              password: _passwordController.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
