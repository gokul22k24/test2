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
import '../../widgets/common/tyretrack_logo.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _acceptedTerms = false;
  bool _showTermsError = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (ref.read(authProvider).isLoading) return;
    final formValid = _formKey.currentState!.validate();
    if (!_acceptedTerms) {
      setState(() => _showTermsError = true);
    }
    if (!formValid || !_acceptedTerms) return;

    final result = await ref.read(authProvider.notifier).register(
          name: _nameController.text,
          email: _emailController.text,
          phoneNumber: _phoneController.text,
          password: _passwordController.text,
          acceptedTerms: _acceptedTerms,
        );

    if (result.ok && mounted) {
      AppSnackBar.show(
        context,
        message: 'Account created! Verify your email or continue to Dashboard.',
        severity: SnackSeverity.success,
      );
      context.go(
        AppRoutes.verifyEmail,
        extra: {
          'email': _emailController.text.trim().toLowerCase(),
          'token': result.devVerificationToken,
        },
      );
    }
  }

  void _showTermsDialog() {
    AppDialog.info(
      context,
      title: 'Terms & Conditions',
      icon: Icons.description_outlined,
      message:
          'By creating a TyreTrack account, you agree to provide accurate '
          'vehicle telemetry and understand that AI-assisted tread and damage '
          'readings are informational guidance — not a replacement for a '
          'physical tread gauge or certified mechanic inspection. Your account '
          'tokens are stored securely on your device.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Account'),
        actions: [
          IconButton(
            tooltip: 'Server / API Settings',
            icon: const Icon(Icons.wifi_tethering_rounded),
            onPressed: () => context.push(AppRoutes.apiConfig),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: ResponsiveContainer(
            maxWidth: 460,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: TyreTrackBrandMark(logoSize: 34, fontSize: 20),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Start monitoring your tyres',
                  style: context.textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Track pressure, tread depth, AI scans, and maintenance across vehicles.',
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
                        AppTextField(
                          label: 'Full name',
                          controller: _nameController,
                          hintText: 'Alex Morgan',
                          prefixIcon: Icons.person_outline_rounded,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.name],
                          enabled: !auth.isLoading,
                          validator: Validators.name,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppTextField(
                          label: 'Email address',
                          controller: _emailController,
                          hintText: 'driver@example.com',
                          prefixIcon: Icons.email_outlined,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.email],
                          enabled: !auth.isLoading,
                          validator: Validators.email,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppTextField(
                          label: 'Mobile number',
                          controller: _phoneController,
                          hintText: '+91 98765 43210',
                          prefixIcon: Icons.phone_outlined,
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.telephoneNumber],
                          enabled: !auth.isLoading,
                          validator: Validators.phoneNumber,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppTextField(
                          label: 'Password',
                          controller: _passwordController,
                          hintText: '8+ chars with letter & number',
                          prefixIcon: Icons.lock_outline_rounded,
                          obscureText: true,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.newPassword],
                          enabled: !auth.isLoading,
                          validator: Validators.strongPassword,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppTextField(
                          label: 'Confirm password',
                          controller: _confirmController,
                          hintText: 'Re-enter your password',
                          prefixIcon: Icons.verified_user_outlined,
                          obscureText: true,
                          textInputAction: TextInputAction.done,
                          enabled: !auth.isLoading,
                          onFieldSubmitted: (_) => _submit(),
                          validator: (v) => Validators.confirmPassword(
                            v,
                            _passwordController.text,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        InkWell(
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          onTap: auth.isLoading
                              ? null
                              : () => setState(() {
                                    _acceptedTerms = !_acceptedTerms;
                                    if (_acceptedTerms) _showTermsError = false;
                                  }),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Checkbox(
                                value: _acceptedTerms,
                                onChanged: auth.isLoading
                                    ? null
                                    : (v) => setState(() {
                                          _acceptedTerms = v ?? false;
                                          if (_acceptedTerms) {
                                            _showTermsError = false;
                                          }
                                        }),
                                visualDensity: VisualDensity.compact,
                              ),
                              Expanded(
                                child: Wrap(
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      'I accept the ',
                                      style: context.textTheme.bodySmall,
                                    ),
                                    GestureDetector(
                                      onTap: _showTermsDialog,
                                      child: Text(
                                        'Terms & Conditions',
                                        style: context.textTheme.bodySmall
                                            ?.copyWith(
                                          color: AppColors.green600,
                                          fontWeight: FontWeight.w700,
                                          decoration: TextDecoration.underline,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_showTermsError) ...[
                          Padding(
                            padding: const EdgeInsets.only(left: 12, top: 2),
                            child: Text(
                              'Please accept the Terms & Conditions to continue.',
                              style: context.textTheme.bodySmall?.copyWith(
                                color: context.statusColors.critical,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.lg),
                        AppButton(
                          label: 'Create Account',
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
                      'Already have an account?',
                      style: context.textTheme.bodyMedium,
                    ),
                    TextButton(
                      onPressed: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go(AppRoutes.login);
                        }
                      },
                      child: const Text('Sign in'),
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
