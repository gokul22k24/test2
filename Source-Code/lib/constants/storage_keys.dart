/// Centralized keys for secure and local key-value storage.
abstract final class StorageKeys {
  // Secure storage (JWT / sensitive tokens)
  static const String accessToken = 'tt_access_token';
  static const String refreshToken = 'tt_refresh_token';
  static const String deviceId = 'tt_device_id';

  // SharedPreferences (non-sensitive preferences)
  static const String themeMode = 'tt_theme_mode';
  static const String pressureUnit = 'tt_pressure_unit';
  static const String distanceUnit = 'tt_distance_unit';
  static const String regionalMinTreadMm = 'tt_regional_min_tread_mm';
  static const String onboardingCompleted = 'tt_onboarding_completed';
  static const String rememberSession = 'tt_remember_session';
  static const String selectedVehicleId = 'tt_selected_vehicle_id';
  static const String apiBaseUrl = 'tt_api_base_url';
}
