import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/core_providers.dart';
import '../../routing/app_routes.dart';
import '../../themes/app_colors.dart';
import '../../themes/app_spacing.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/tyretrack_logo.dart';
import 'onboarding_illustrations.dart';

class _OnboardingPageData {
  const _OnboardingPageData({
    required this.illustration,
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.highlights,
  });

  final OnboardingIllustrationType illustration;
  final String eyebrow;
  final String title;
  final String description;
  final List<String> highlights;
}

/// 4-screen onboarding introducing TyreTrack in plain, driver-friendly language.
/// Saves completion locally and navigates new users to Registration.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageController = PageController();
  int _currentPage = 0;

  static const List<_OnboardingPageData> _pages = [
    _OnboardingPageData(
      illustration: OnboardingIllustrationType.monitoring,
      eyebrow: 'SMART TYRE MONITORING',
      title: 'Know Your Tyres At A Glance',
      description:
          'Easily track tyre pressure, tread depth, mileage driven, and overall tyre condition for every wheel — including your spare.',
      highlights: ['Pressure', 'Tread Depth', 'Mileage'],
    ),
    _OnboardingPageData(
      illustration: OnboardingIllustrationType.aiAnalysis,
      eyebrow: 'AI TYRE ANALYSIS',
      title: 'Snap A Photo, Spot Wear Early',
      description:
          'Capture quick tyre photos to get AI-assisted assessments of tread wear and visible damage like cracks, cuts, or bulges.',
      highlights: ['Tread Scan', 'Damage Check', 'Confidence Score'],
    ),
    _OnboardingPageData(
      illustration: OnboardingIllustrationType.maintenance,
      eyebrow: 'SMART MAINTENANCE',
      title: 'Never Miss A Tyre Service',
      description:
          'Receive automatic reminders for tyre rotation, wheel alignment, routine inspections, and timely replacements.',
      highlights: ['Rotation', 'Alignment', 'Replacements'],
    ),
    _OnboardingPageData(
      illustration: OnboardingIllustrationType.journeySafety,
      eyebrow: 'JOURNEY SAFETY',
      title: 'Drive Long Trips With Confidence',
      description:
          'Run a quick safety check before long journeys so you know your pressure and tread are ready for the road ahead.',
      highlights: ['Pre-Trip Check', 'Safety Verdict', 'Peace of Mind'],
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finishOnboarding() async {
    await ref.read(localStorageServiceProvider).saveOnboardingCompleted();
    if (mounted) {
      context.go(AppRoutes.register);
    }
  }

  void _onNextPressed() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 340),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finishOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLastPage = _currentPage == _pages.length - 1;
    final screen = MediaQuery.sizeOf(context);
    final illustrationSize = (screen.shortestSide * 0.58).clamp(180.0, 260.0);

    return Scaffold(
      backgroundColor: AppColors.navy950,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.navy900,
              AppColors.navy950,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                child: Row(
                  children: [
                    const TyreTrackBrandMark(
                      logoSize: 32,
                      fontSize: 18,
                      textColor: AppColors.white,
                    ),
                    const Spacer(),
                    if (!isLastPage)
                      TextButton(
                        onPressed: _finishOnboarding,
                        child: const Text(
                          'Skip',
                          style: TextStyle(
                            color: AppColors.slate300,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _pages.length,
                  onPageChanged: (index) => setState(() => _currentPage = index),
                  itemBuilder: (context, index) {
                    return AnimatedBuilder(
                      animation: _pageController,
                      builder: (context, child) {
                        var delta = 0.0;
                        if (_pageController.position.haveDimensions) {
                          delta = (_pageController.page ?? index.toDouble()) -
                              index;
                        }
                        final factor = (1 - (delta.abs() * 0.18)).clamp(0.82, 1.0);
                        final opacity = (1 - (delta.abs() * 0.45)).clamp(0.35, 1.0);
                        return Opacity(
                          opacity: opacity,
                          child: Transform.scale(scale: factor, child: child),
                        );
                      },
                      child: _OnboardingSlide(
                        data: _pages[index],
                        illustrationSize: illustrationSize,
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xxl,
                  AppSpacing.sm,
                  AppSpacing.xxl,
                  AppSpacing.xxl,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    children: [
                      // Page indicator pills
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < _pages.length; i++)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 240),
                              curve: Curves.easeOutCubic,
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              height: 6,
                              width: i == _currentPage ? 28 : 8,
                              decoration: BoxDecoration(
                                color: i == _currentPage
                                    ? AppColors.green400
                                    : AppColors.navy600,
                                borderRadius: AppRadius.badge,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      AppButton(
                        label: isLastPage ? 'Get Started' : 'Next',
                        variant: AppButtonVariant.accent,
                        icon: isLastPage
                            ? Icons.arrow_forward_rounded
                            : Icons.chevron_right_rounded,
                        fullWidth: true,
                        onPressed: _onNextPressed,
                      ),
                      if (isLastPage) ...[
                        const SizedBox(height: AppSpacing.sm),
                        TextButton(
                          onPressed: () async {
                            await ref
                                .read(localStorageServiceProvider)
                                .saveOnboardingCompleted();
                            if (context.mounted) context.go(AppRoutes.login);
                          },
                          child: const Text(
                            'Already have an account? Sign In',
                            style: TextStyle(color: AppColors.slate300),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingSlide extends StatelessWidget {
  const _OnboardingSlide({
    required this.data,
    required this.illustrationSize,
  });

  final _OnboardingPageData data;
  final double illustrationSize;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              OnboardingIllustration(
                type: data.illustration,
                size: illustrationSize,
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(
                data.eyebrow,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                  color: AppColors.green400,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                data.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                  height: 1.2,
                  color: AppColors.white,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                data.description,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.55,
                  color: AppColors.slate300,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                alignment: WrapAlignment.center,
                children: [
                  for (final label in data.highlights)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.navy800,
                        borderRadius: AppRadius.badge,
                        border: Border.all(
                          color: AppColors.green500.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.check_circle_rounded,
                            size: 14,
                            color: AppColors.green400,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            label,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
