/// Centralized route paths and names for go_router navigation.
abstract final class AppRoutes {
  // Public / auth routes
  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String resetPassword = '/reset-password';
  static const String verifyEmail = '/verify-email';

  // Five primary bottom-navigation tabs
  static const String dashboard = '/dashboard';
  static const String vehicles = '/vehicles';
  static const String checks = '/checks';
  static const String maintenance = '/maintenance';
  static const String profile = '/profile';

  // Secondary protected routes
  static const String alerts = '/alerts';
  static const String settings = '/settings';
  static const String apiConfig = '/settings/api-config';
  static const String vehicleForm = '/vehicles/form';
  static const String tyreForm = '/tyres/form';
  static const String tyreDetail = '/tyres/:tyreId';
  static const String pressureMonitor = '/pressure';
  static const String pressureHistory = '/pressure/history';
  static const String treadMonitor = '/tread';
  static const String aiInspection = '/ai-inspection';
  static const String aiResult = '/ai-inspection/result';
  static const String rotation = '/rotation';
  static const String alignment = '/alignment';
  static const String replacement = '/replacement';
  static const String analytics = '/analytics';
  static const String tripCheck = '/trip-check';

  static const Set<String> publicRoutes = {
    splash,
    onboarding,
    login,
    register,
    forgotPassword,
    resetPassword,
    verifyEmail,
    apiConfig,
  };

  static String tyreDetailPath(String tyreId) => '/tyres/$tyreId';
}
