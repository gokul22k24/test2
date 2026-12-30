import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/storage_keys.dart';

/// Non-sensitive local preferences wrapper (theme, units, selected vehicle).
class LocalStorageService {
  LocalStorageService(this._prefs);

  final SharedPreferences _prefs;

  ThemeMode readThemeMode() {
    final raw = _prefs.getString(StorageKeys.themeMode);
    return switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await _prefs.setString(StorageKeys.themeMode, value);
  }

  String readPressureUnit() =>
      _prefs.getString(StorageKeys.pressureUnit) ?? 'PSI';

  Future<void> savePressureUnit(String unit) =>
      _prefs.setString(StorageKeys.pressureUnit, unit);

  String readDistanceUnit() =>
      _prefs.getString(StorageKeys.distanceUnit) ?? 'km';

  Future<void> saveDistanceUnit(String unit) =>
      _prefs.setString(StorageKeys.distanceUnit, unit);

  double readRegionalMinTreadMm() =>
      _prefs.getDouble(StorageKeys.regionalMinTreadMm) ?? 1.6;

  Future<void> saveRegionalMinTreadMm(double mm) =>
      _prefs.setDouble(StorageKeys.regionalMinTreadMm, mm);

  String? readSelectedVehicleId() =>
      _prefs.getString(StorageKeys.selectedVehicleId);

  Future<void> saveSelectedVehicleId(String vehicleId) =>
      _prefs.setString(StorageKeys.selectedVehicleId, vehicleId);

  bool hasCompletedOnboarding() =>
      _prefs.getBool(StorageKeys.onboardingCompleted) ?? false;

  Future<void> saveOnboardingCompleted({bool completed = true}) =>
      _prefs.setBool(StorageKeys.onboardingCompleted, completed);

  bool readRememberSession() =>
      _prefs.getBool(StorageKeys.rememberSession) ?? true;

  Future<void> saveRememberSession(bool remember) =>
      _prefs.setBool(StorageKeys.rememberSession, remember);

  String? readApiBaseUrl() => _prefs.getString(StorageKeys.apiBaseUrl);

  Future<void> saveApiBaseUrl(String? url) {
    final trimmed = url?.trim() ?? '';
    if (trimmed.isEmpty) return _prefs.remove(StorageKeys.apiBaseUrl);
    return _prefs.setString(StorageKeys.apiBaseUrl, trimmed);
  }
}
