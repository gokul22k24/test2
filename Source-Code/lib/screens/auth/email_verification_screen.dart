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
import '../../widgets/common/app_dialog.dart';
import '../../widgets/common/app_error_view.dart';
import '../../widgets/common/app_text_field.dart';
import '../../widgets/common/responsive_layout.dart';

/// Email Verification screen connected to `/api/v1/auth/verify-email` and
/// `/api/v1/auth/resend-verification`. Allows users to verify immediately or
/// continue directly to the Dashboard.
class EmailVerificationScreen extends ConsumerStatefulWidget {
  const EmailVerificationScreen({
    super.key,
    this.email,
    this.initialToken,
  });

  final String? email;
  final String? initialToken;

  @override
  ConsumerState<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState
    extends ConsumerState<EmailVerificationScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _tokenController =
      TextEditingController(text: widget.initialToken ?? '');
  late String? _devToken = widget.initialToken;

  @override
  void dispose() {
    _tokenController.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (ref.read(authProvider).isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    final result = await ref
        .read(authProvider.notifier)
        .verifyEmail(token: _tokenController.text);

    if (result.ok && mounted) {
      AppSnackBar.show(
        context,
        message: result.message ?? 'Email verified successfully!',
        severity: SnackSeverity.success,
      );
      context.go(AppRoutes.dashboard);
    }
  }

  Future<void> _resend() async {
    if (ref.read(authProvider).isLoading) return;
    final targetEmail = widget.email ?? ref.read(authProvider).user?.email ?? '';
    if (targetEmail.isEmpty) {
      AppSnackBar.show(
        context,
        message: 'No email address available to resend verification.',
        severity: SnackSeverity.warning,
      );
      return;
    }

    final result = await ref
        .read(authProvider.notifier)
        .resendEmailVerification(email: targetEmail);

    if (!mounted) return;
    if (result.ok) {
      setState(() {
        _devToken = result.devVerificationToken;
        if (result.devVerificationToken != null) {
          _tokenController.text = result.devVerificationToken!;
        }
      });
      AppSnackBar.show(
        context,
        message: result.message ?? 'Verification instructions sent.',
        severity: SnackSeverity.info,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final email = widget.email ?? auth.user?.email ?? 'your email address';

    return Scaffold(
      appBar: AppBar(title: const Text('Verify Email')),
      body: SafeArea(
        child: SingleChildScrollView(
          child: ResponsiveContainer(
            maxWidth: 460,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.md),
                Container(
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: context.statusColors.optimalContainer,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: const Icon(
                    Icons.mark_email_unread_outlined,
                    color: AppColors.green600,
                    size: 28,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Verify your email',
                  style: context.textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Enter the verification token sent to $email to secure your account.',
                  style: context.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.xl),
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
                        if (_devToken != null && _devToken!.isNotEmpty) ...[
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              color: context.statusColors.infoContainer,
                              borderRadius: AppRadius.button,
                            ),
                            child: SelectableText(
                              'Dev verification token: $_devToken',
                              style: context.textTheme.bodySmall?.copyWith(
                                color: context.statusColors.info,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                        ],
                        AppTextField(
                          label: 'Verification token',
                          controller: _tokenController,
                          hintText: 'Paste verification token',
                          prefixIcon: Icons.verified_outlined,
                          textInputAction: TextInputAction.done,
                          enabled: !auth.isLoading,
                          onFieldSubmitted: (_) => _verify(),
                          validator: Validators.resetToken,
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        AppButton(
                          label: 'Verify Email',
                          variant: AppButtonVariant.accent,
                          icon: Icons.check_circle_outline_rounded,
                          fullWidth: true,
                          isLoading: auth.isLoading,
                          onPressed: _verify,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        AppButton(
                          label: 'Resend Verification Token',
                          variant: AppButtonVariant.outlined,
                          icon: Icons.send_outlined,
                          fullWidth: true,
                          onPressed: auth.isLoading ? null : _resend,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                TextButton(
                  onPressed: auth.isLoading
                      ? null
                      : () => context.go(AppRoutes.dashboard),
                  child: const Text('Verify later — Go to Dashboard'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
