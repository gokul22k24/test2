import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/telemetry_models.dart';
import '../models/tyre_model.dart';
import '../models/vehicle_model.dart';
import '../providers/auth_provider.dart';
import '../screens/alerts/alerts_screen.dart';
import '../screens/alignment/alignment_screen.dart';
import '../screens/analytics/analytics_dashboard_screen.dart';
import '../screens/auth/email_verification_screen.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/auth/reset_password_screen.dart';
import '../screens/checks/checks_screen.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/inspections/ai_analysis_result_screen.dart';
import '../screens/inspections/ai_inspection_screen.dart';
import '../screens/maintenance/maintenance_screen.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/pressure/pressure_history_screen.dart';
import '../screens/pressure/pressure_monitor_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/replacement/replacement_prediction_screen.dart';
import '../screens/rotation/rotation_screen.dart';
import '../screens/settings/api_config_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/tread/tread_monitor_screen.dart';
import '../screens/trip_check/pre_trip_inspection_screen.dart';
import '../screens/tyres/tyre_detail_screen.dart';
import '../screens/tyres/tyre_form_screen.dart';
import '../screens/vehicles/vehicle_form_screen.dart';
import '../screens/vehicles/vehicles_screen.dart';
import '../widgets/common/app_error_view.dart';
import '../widgets/layout/app_shell.dart';
import 'app_routes.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// Smooth fade + subtle upward slide transition for routed pages.
CustomTransitionPage<void> _buildTransitionPage({
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: const Duration(milliseconds: 260),
    reverseTransitionDuration: const Duration(milliseconds: 220),
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, widget) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.03),
            end: Offset.zero,
          ).animate(curved),
          child: widget,
        ),
      );
    },
  );
}

/// Application router with 5 preserved shell tabs, smooth transitions,
/// and authentication guards protecting private screens.
final appRouterProvider = Provider<GoRouter>((ref) {
  final authRefresh = ValueNotifier<AuthStatus>(ref.read(authProvider).status);
  ref.listen<AuthState>(authProvider, (_, next) {
    authRefresh.value = next.status;
  });
  ref.onDispose(authRefresh.dispose);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AppRoutes.splash,
    refreshListenable: authRefresh,
    debugLogDiagnostics: false,
    redirect: (context, state) {
      final status = ref.read(authProvider).status;
      final location = state.matchedLocation;
      final isPublic = AppRoutes.publicRoutes.contains(location);

      // Never intercept splash while bootstrapping stored session
      if (location == AppRoutes.splash) return null;

      // On web refresh or deep link before session restore completes,
      // route through SplashScreen so stored tokens can be restored.
      if ((status == AuthStatus.initial || status == AuthStatus.checking) &&
          !isPublic) {
        final next = Uri.encodeComponent(state.uri.toString());
        return '${AppRoutes.splash}?next=$next';
      }

      // Prevent unauthorized access to protected routes
      if (status != AuthStatus.authenticated && !isPublic) {
        return AppRoutes.login;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        name: 'onboarding',
        pageBuilder: (context, state) => _buildTransitionPage(
          state: state,
          child: const OnboardingScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        pageBuilder: (context, state) => _buildTransitionPage(
          state: state,
          child: const LoginScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.register,
        name: 'register',
        pageBuilder: (context, state) => _buildTransitionPage(
          state: state,
          child: const RegisterScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        name: 'forgot-password',
        pageBuilder: (context, state) => _buildTransitionPage(
          state: state,
          child: const ForgotPasswordScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.resetPassword,
        name: 'reset-password',
        pageBuilder: (context, state) => _buildTransitionPage(
          state: state,
          child: ResetPasswordScreen(initialToken: state.extra as String?),
        ),
      ),
      GoRoute(
        path: AppRoutes.verifyEmail,
        name: 'verify-email',
        pageBuilder: (context, state) {
          final extra = state.extra;
          if (extra is Map<String, dynamic>) {
            return _buildTransitionPage(
              state: state,
              child: EmailVerificationScreen(
                email: extra['email'] as String?,
                initialToken: extra['token'] as String?,
              ),
            );
          }
          return _buildTransitionPage(
            state: state,
            child: const EmailVerificationScreen(),
          );
        },
      ),
      StatefulShellRoute(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        navigatorContainerBuilder: (context, navigationShell, children) {
          return _AnimatedBranchContainer(
            currentIndex: navigationShell.currentIndex,
            children: children,
          );
        },
        branches: [
          // Tab 0: Home
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.dashboard,
                name: 'dashboard',
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          // Tab 1: Vehicles
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.vehicles,
                name: 'vehicles',
                builder: (context, state) => const VehiclesScreen(),
              ),
            ],
          ),
          // Tab 2: Tyre Health
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.checks,
                name: 'checks',
                builder: (context, state) => const ChecksScreen(),
              ),
            ],
          ),
          // Tab 3: Maintenance
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.maintenance,
                name: 'maintenance',
                builder: (context, state) => const MaintenanceScreen(),
              ),
            ],
          ),
          // Tab 4: Profile
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                name: 'profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      // Protected secondary full-screen routes
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.alerts,
        name: 'alerts',
        pageBuilder: (context, state) => _buildTransitionPage(
          state: state,
          child: const AlertsScreen(),
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.settings,
        name: 'settings',
        pageBuilder: (context, state) => _buildTransitionPage(
          state: state,
          child: const SettingsScreen(),
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.apiConfig,
        name: 'api-config',
        pageBuilder: (context, state) => _buildTransitionPage(
          state: state,
          child: const ApiConfigScreen(),
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.vehicleForm,
        name: 'vehicle-form',
        pageBuilder: (context, state) => _buildTransitionPage(
          state: state,
          child: VehicleFormScreen(
            existingVehicle: state.extra as VehicleModel?,
          ),
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.tyreForm,
        name: 'tyre-form',
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? const {};
          return _buildTransitionPage(
            state: state,
            child: TyreFormScreen(
              vehicleId: (extra['vehicleId'] as String?) ?? '',
              existingTyre: extra['tyre'] as TyreModel?,
              initialPosition: extra['position'] as String?,
            ),
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.tyreDetail,
        name: 'tyre-detail',
        pageBuilder: (context, state) {
          final tyreId = state.pathParameters['tyreId'] ?? 'FL';
          return _buildTransitionPage(
            state: state,
            child: TyreDetailScreen(tyreId: tyreId),
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.pressureMonitor,
        name: 'pressure-monitor',
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return _buildTransitionPage(
            state: state,
            child: PressureMonitorScreen(
              initialTyreId: extra?['tyreId'] as String?,
            ),
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.pressureHistory,
        name: 'pressure-history',
        pageBuilder: (context, state) => _buildTransitionPage(
          state: state,
          child: const PressureHistoryScreen(),
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.treadMonitor,
        name: 'tread-monitor',
        pageBuilder: (context, state) => _buildTransitionPage(
          state: state,
          child: const TreadMonitorScreen(),
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.aiInspection,
        name: 'ai-inspection',
        pageBuilder: (context, state) => _buildTransitionPage(
          state: state,
          child: const AiInspectionScreen(),
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.aiResult,
        name: 'ai-result',
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? const {};
          final result = extra['result'] as AiAnalysisResult;
          return _buildTransitionPage(
            state: state,
            child: AiAnalysisResultScreen(
              result: result,
              localBytes: extra['localBytes'] as Uint8List?,
            ),
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.rotation,
        name: 'rotation',
        pageBuilder: (context, state) => _buildTransitionPage(
          state: state,
          child: const RotationScreen(),
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.alignment,
        name: 'alignment',
        pageBuilder: (context, state) => _buildTransitionPage(
          state: state,
          child: const AlignmentScreen(),
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.replacement,
        name: 'replacement',
        pageBuilder: (context, state) => _buildTransitionPage(
          state: state,
          child: const ReplacementPredictionScreen(),
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.analytics,
        name: 'analytics',
        pageBuilder: (context, state) => _buildTransitionPage(
          state: state,
          child: const AnalyticsDashboardScreen(),
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.tripCheck,
        name: 'trip-check',
        pageBuilder: (context, state) => _buildTransitionPage(
          state: state,
          child: const PreTripInspectionScreen(),
        ),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: AppErrorView(
        title: 'Page Not Found',
        message: 'Could not navigate to ${state.uri}.',
        retryLabel: 'Go to Home',
        onRetry: () => context.go(AppRoutes.dashboard),
      ),
    ),
  );
});

/// Preserves every tab's state cleanly without frozen opacity overlays.
class _AnimatedBranchContainer extends StatelessWidget {
  const _AnimatedBranchContainer({
    required this.currentIndex,
    required this.children,
  });

  final int currentIndex;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return IndexedStack(
      index: currentIndex,
      children: children,
    );
  }
}
