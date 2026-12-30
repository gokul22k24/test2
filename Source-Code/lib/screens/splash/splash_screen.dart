import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../constants/app_constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/core_providers.dart';
import '../../routing/app_routes.dart';
import '../../themes/app_colors.dart';
import '../../themes/app_spacing.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/tyretrack_logo.dart';

/// Branded launch screen for TyreTrack.
///
/// Immediately checks authentication & onboarding state with no artificial delay:
/// - Authenticated user       -> Dashboard
/// - New (non-onboarded) user -> Onboarding
/// - Returning signed-out     -> Login
/// - Initialization failure   -> Recoverable error UI with Retry / Continue
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entranceController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  late final AnimationController _spinController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  );

  late final Animation<double> _fadeAnimation = CurvedAnimation(
    parent: _entranceController,
    curve: Curves.easeOutCubic,
  );

  late final Animation<double> _scaleAnimation = Tween<double>(
    begin: 0.86,
    end: 1.0,
  ).animate(
    CurvedAnimation(parent: _entranceController, curve: Curves.easeOutBack),
  );

  bool _hasStartedAnimations = false;
  bool _isInitializing = true;
  String? _initError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initializeApp());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasStartedAnimations) return;
    _hasStartedAnimations = true;

    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      _entranceController.value = 1.0;
      _spinController.value = 0.2;
    } else {
      _entranceController.forward();
      _spinController.repeat();
    }
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _spinController.dispose();
    super.dispose();
  }

  Future<void> _initializeApp() async {
    if (!mounted) return;
    setState(() {
      _isInitializing = true;
      _initError = null;
    });

    try {
      final localStorage = ref.read(localStorageServiceProvider);
      final authNotifier = ref.read(authProvider.notifier);

      final isAuthenticated = await authNotifier.restoreSession();
      if (!mounted) return;

      if (isAuthenticated) {
        final next = GoRouterState.of(context).uri.queryParameters['next'];
        final target = (next != null &&
                next.startsWith('/') &&
                !AppRoutes.publicRoutes.contains(Uri.parse(next).path))
            ? next
            : AppRoutes.dashboard;
        context.go(target);
        return;
      }

      final completedOnboarding = localStorage.hasCompletedOnboarding();
      context.go(completedOnboarding ? AppRoutes.login : AppRoutes.onboarding);
    } catch (error) {
      if (!mounted) return;
      _spinController.stop();
      setState(() {
        _isInitializing = false;
        _initError =
            'Unable to initialize TyreTrack. Please check your device state or connection and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final logoSize = (screen.shortestSide * 0.34).clamp(108.0, 168.0);
    final titleSize = (screen.shortestSide * 0.085).clamp(28.0, 38.0);

    return Scaffold(
      backgroundColor: AppColors.navy950,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.25),
            radius: 1.05,
            colors: [
              AppColors.navy700,
              AppColors.navy900,
              AppColors.navy950,
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xxl,
                  vertical: AppSpacing.xl,
                ),
                child: Column(
                  children: [
                    const Spacer(flex: 3),
                    FadeTransition(
                      opacity: _fadeAnimation,
                      child: ScaleTransition(
                        scale: _scaleAnimation,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedBuilder(
                              animation: _spinController,
                              builder: (context, _) {
                                final progress = _spinController.value;
                                return TyreTrackLogo(
                                  size: logoSize,
                                  rotationRadians: progress * 2 * math.pi,
                                  scanProgress: progress,
                                );
                              },
                            ),
                            const SizedBox(height: AppSpacing.xxl),
                            Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: 'Tyre',
                                    style: TextStyle(
                                      fontSize: titleSize,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.9,
                                      color: AppColors.white,
                                    ),
                                  ),
                                  TextSpan(
                                    text: 'Track',
                                    style: TextStyle(
                                      fontSize: titleSize,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.9,
                                      color: AppColors.green400,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              AppConstants.appTagline,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 0.4,
                                color: AppColors.slate300.withValues(alpha: 0.92),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(flex: 3),
                    if (_initError != null)
                      _SplashErrorCard(
                        message: _initError!,
                        onRetry: () {
                          _spinController.repeat();
                          _initializeApp();
                        },
                        onContinue: () => context.go(AppRoutes.login),
                      )
                    else if (_isInitializing)
                      const _SplashLoadingBar(),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      'v${AppConstants.appVersion}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.0,
                        color: AppColors.slate400.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SplashLoadingBar extends StatelessWidget {
  const _SplashLoadingBar();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: AppRadius.badge,
          child: const SizedBox(
            width: 168,
            height: 4,
            child: LinearProgressIndicator(
              color: AppColors.green400,
              backgroundColor: AppColors.navy700,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        const Text(
          'Initializing vehicle telemetry...',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.2,
            color: AppColors.slate300,
          ),
        ),
      ],
    );
  }
}

class _SplashErrorCard extends StatelessWidget {
  const _SplashErrorCard({
    required this.message,
    required this.onRetry,
    required this.onContinue,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.navy800,
        borderRadius: AppRadius.card,
        border: Border.all(
          color: AppColors.dangerDark.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.dangerDark,
            size: 28,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              height: 1.45,
              color: AppColors.slate200,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Continue',
                  variant: AppButtonVariant.outlined,
                  height: 42,
                  onPressed: onContinue,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: AppButton(
                  label: 'Retry',
                  variant: AppButtonVariant.accent,
                  icon: Icons.refresh_rounded,
                  height: 42,
                  onPressed: onRetry,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
