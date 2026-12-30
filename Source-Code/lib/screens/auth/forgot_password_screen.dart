import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../constants/validators.dart';
import '../../providers/auth_provider.dart';
import '../../routing/app_routes.dart';
import '../../themes/app_colors.dart';
import '../../themes/app_spacing.dart';
import '../../themes/theme_extensions.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_error_view.dart';
import '../../widgets/common/app_text_field.dart';
import '../../widgets/common/responsive_layout.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  bool _submitted = false;
  String? _serverMessage;
  String? _devResetToken;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (ref.read(authProvider).isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    final result = await ref
        .read(authProvider.notifier)
        .requestPasswordReset(email: _emailController.text);

    if (result.ok && mounted) {
      setState(() {
        _submitted = true;
        _serverMessage = result.message;
        _devResetToken = result.devResetToken;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Forgot Password')),
      body: SafeArea(
        child: SingleChildScrollView(
          child: ResponsiveContainer(
            maxWidth: 460,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.md),
                Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: context.statusColors.optimalContainer,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: const Icon(
                    Icons.lock_reset_rounded,
                    color: AppColors.green600,
                    size: 28,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Reset your password',
                  style: context.textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Enter the email linked to your TyreTrack account and we will send a time-limited reset token.',
                  style: context.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.xl),
                AppCard(
                  padding: AppSpacing.cardPaddingLarge,
                  child: _submitted
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.mark_email_read_outlined,
                                  color: context.statusColors.optimal,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    'Check your inbox',
                                    style: context.textTheme.titleMedium,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              _serverMessage ??
                                  'If an account exists for that email, a reset token has been sent.',
                              style: context.textTheme.bodyMedium,
                            ),
                            if (_devResetToken != null) ...[
                              const SizedBox(height: AppSpacing.md),
                              Container(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                decoration: BoxDecoration(
                                  color: context.statusColors.infoContainer,
                                  borderRadius: AppRadius.button,
                                ),
                                child: SelectableText(
                                  'Dev reset token: $_devResetToken',
                                  style: context.textTheme.bodySmall?.copyWith(
                                    color: context.statusColors.info,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: AppSpacing.xl),
                            AppButton(
                              label: 'Enter Reset Token',
                              variant: AppButtonVariant.accent,
                              fullWidth: true,
                              onPressed: () => context.push(
                                AppRoutes.resetPassword,
                                extra: _devResetToken,
                              ),
                            ),
                          ],
                        )
                      : Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (auth.error != null) ...[
                                AppErrorBanner(
                                  message: auth.error!.message,
                                  onDismiss: () => ref
                                      .read(authProvider.notifier)
                                      .clearError(),
                                ),
                                const SizedBox(height: AppSpacing.lg),
                              ],
                              AppTextField(
                                label: 'Email address',
                                controller: _emailController,
                                hintText: 'driver@example.com',
                                prefixIcon: Icons.email_outlined,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.done,
                                autofillHints: const [AutofillHints.email],
                                onFieldSubmitted: (_) => _submit(),
                                validator: Validators.email,
                              ),
                              const SizedBox(height: AppSpacing.xl),
                              AppButton(
                                label: 'Send Reset Instructions',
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
                      'Already have a token?',
                      style: context.textTheme.bodyMedium,
                    ),
                    TextButton(
                      onPressed: () => context.push(AppRoutes.resetPassword),
                      child: const Text('Reset now'),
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
