import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../repositories/auth_repository.dart';
import '../repositories/dashboard_repository.dart';
import '../repositories/fleet_ops_repository.dart';
import '../repositories/inspection_repository.dart';
import '../repositories/maintenance_repository.dart';
import '../repositories/pressure_repository.dart';
import '../repositories/tread_repository.dart';
import '../repositories/tyre_repository.dart';
import '../repositories/vehicle_repository.dart';
import '../services/api_client.dart';
import '../services/api_config.dart';
import '../services/local_storage_service.dart';
import '../services/secure_storage_service.dart';
import 'auth_provider.dart';

/// Overridden in `main.dart` with the initialized [SharedPreferences] instance.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'sharedPreferencesProvider must be overridden inside ProviderScope.',
  );
});

final localStorageServiceProvider = Provider<LocalStorageService>((ref) {
  return LocalStorageService(ref.watch(sharedPreferencesProvider));
});

final secureStorageServiceProvider = Provider<SecureStorageService>((ref) {
  return SecureStorageService();
});

final apiClientProvider = Provider<ApiClient>((ref) {
  final savedUrl = ref.read(localStorageServiceProvider).readApiBaseUrl();
  if (savedUrl != null && savedUrl.isNotEmpty) {
    ApiConfig.setRuntimeBaseUrl(savedUrl);
  }
  return ApiClient(
    secureStorage: ref.watch(secureStorageServiceProvider),
    onSessionExpired: () =>
        ref.read(authProvider.notifier).handleSessionExpired(),
  );
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    apiClient: ref.watch(apiClientProvider),
    secureStorage: ref.watch(secureStorageServiceProvider),
  );
});

final vehicleRepositoryProvider = Provider<VehicleRepository>((ref) {
  return VehicleRepository(ref.watch(apiClientProvider));
});

final tyreRepositoryProvider = Provider<TyreRepository>((ref) {
  return TyreRepository(ref.watch(apiClientProvider));
});

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepository(ref.watch(apiClientProvider));
});

final maintenanceRepositoryProvider = Provider<MaintenanceRepository>((ref) {
  return MaintenanceRepository(ref.watch(apiClientProvider));
});

final pressureRepositoryProvider = Provider<PressureRepository>((ref) {
  return PressureRepository(ref.watch(apiClientProvider));
});

final treadRepositoryProvider = Provider<TreadRepository>((ref) {
  return TreadRepository(ref.watch(apiClientProvider));
});

final inspectionRepositoryProvider = Provider<InspectionRepository>((ref) {
  return InspectionRepository(ref.watch(apiClientProvider));
});

final fleetOpsRepositoryProvider = Provider<FleetOpsRepository>((ref) {
  return FleetOpsRepository(ref.watch(apiClientProvider));
});
