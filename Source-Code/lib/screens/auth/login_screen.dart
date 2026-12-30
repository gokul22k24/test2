import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../constants/validators.dart';
import '../../providers/auth_provider.dart';
import '../../providers/core_providers.dart';
import '../../routing/app_routes.dart';
import '../../themes/app_spacing.dart';
import '../../themes/theme_extensions.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_error_view.dart';
import '../../widgets/common/app_text_field.dart';
import '../../widgets/common/responsive_layout.dart';
import '../../widgets/common/tyretrack_logo.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  late bool _rememberSession =
      ref.read(localStorageServiceProvider).readRememberSession();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (ref.read(authProvider).isLoading) return;
    if (!_formKey.currentState!.validate()) return;
    final ok = await ref.read(authProvider.notifier).login(
          email: _emailController.text,
          password: _passwordController.text,
          rememberSession: _rememberSession,
        );
    if (ok && mounted) {
      context.go(AppRoutes.dashboard);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: ResponsiveContainer(
            maxWidth: 460,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.xxxl),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const TyreTrackBrandMark(logoSize: 40, fontSize: 24),
                    IconButton(
                      tooltip: 'Server / API Settings',
                      icon: const Icon(Icons.wifi_tethering_rounded),
                      onPressed: () => context.push(AppRoutes.apiConfig),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                Text('Welcome back', style: context.textTheme.displaySmall),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Sign in to sync tyre health, AI inspections, and reminders.',
                  style: context.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.xxl),
                AppCard(
                  padding: AppSpacing.cardPaddingLarge,
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (auth.error != null) ...[
                          AppErrorBanner(
                            message: auth.error!.message,
                            onDismiss: () =>
                                ref.read(authProvider.notifier).clearError(),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                        ],
                        AppTextField(
                          label: 'Email address',
                          controller: _emailController,
                          hintText: 'driver@example.com',
                          prefixIcon: Icons.email_outlined,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.email],
                          validator: Validators.email,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        AppTextField(
                          label: 'Password',
                          controller: _passwordController,
                          hintText: 'Enter your password',
                          prefixIcon: Icons.lock_outline_rounded,
                          obscureText: true,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.password],
                          onFieldSubmitted: (_) => _submit(),
                          validator: Validators.loginPassword,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: auth.isLoading
                                  ? null
                                  : () => setState(
                                        () => _rememberSession =
                                            !_rememberSession,
                                      ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Checkbox(
                                    value: _rememberSession,
                                    onChanged: auth.isLoading
                                        ? null
                                        : (v) => setState(
                                              () => _rememberSession = v ?? true,
                                            ),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  Text(
                                    'Remember session',
                                    style: context.textTheme.bodySmall?.copyWith(
                                      color: context.colorScheme.onSurface,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: auth.isLoading
                                  ? null
                                  : () =>
                                      context.push(AppRoutes.forgotPassword),
                              child: const Text('Forgot password?'),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        AppButton(
                          label: 'Sign In',
                          variant: AppButtonVariant.accent,
                          fullWidth: true,
                          isLoading: auth.isLoading,
                          onPressed: _submit,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'New to TyreTrack?',
                      style: context.textTheme.bodyMedium,
                    ),
                    TextButton(
                      onPressed: () => context.push(AppRoutes.register),
                      child: const Text('Create account'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
