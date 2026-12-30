import '../constants/api_constants.dart';
import '../models/api_response.dart';
import '../models/tyre_model.dart';
import '../models/tyre_trend_models.dart';
import '../services/api_client.dart';

/// Repository for individual tyre CRUD, retirement/replacement history, and telemetry.
class TyreRepository {
  TyreRepository(this._api);

  final ApiClient _api;

  Future<ApiResponse<List<TyreModel>>> fetchVehicleTyres(
    String vehicleId, {
    bool includeRetired = false,
  }) {
    return _api.get<List<TyreModel>>(
      ApiConstants.vehicleTyres(vehicleId),
      queryParameters: includeRetired ? const {'includeRetired': 'true'} : null,
      fromData: (raw) => (raw as List<dynamic>)
          .map((item) => TyreModel.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<ApiResponse<TyreModel>> fetchTyreDetail(String tyreId) {
    return _api.get<TyreModel>(
      ApiConstants.tyreById(tyreId),
      fromData: (raw) => TyreModel.fromJson(raw as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<TyreModel>> createTyre(
    String vehicleId,
    Map<String, dynamic> body,
  ) {
    return _api.post<TyreModel>(
      ApiConstants.vehicleTyres(vehicleId),
      data: body,
      fromData: (raw) => TyreModel.fromJson(raw as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<TyreModel>> updateTyre(
    String tyreId,
    Map<String, dynamic> body,
  ) {
    return _api.patch<TyreModel>(
      ApiConstants.tyreById(tyreId),
      data: body,
      fromData: (raw) => TyreModel.fromJson(raw as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<TyreModel>> retireTyre({
    required String tyreId,
    required String reason,
    int? finalOdometerKm,
  }) {
    return _api.post<TyreModel>(
      ApiConstants.tyreRetire(tyreId),
      data: {
        'reason': reason,
        'finalOdometerKm': ?finalOdometerKm,
      },
      fromData: (raw) => TyreModel.fromJson(raw as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<List<PressureLogEntry>>> fetchPressureHistory(
    String tyreId, {
    int limit = 20,
  }) {
    return _api.get<List<PressureLogEntry>>(
      ApiConstants.tyrePressureLogs(tyreId),
      queryParameters: {'limit': limit},
      fromData: (raw) => (raw as List<dynamic>)
          .map(
            (item) => PressureLogEntry.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
    );
  }

  Future<ApiResponse<List<TreadInspectionEntry>>> fetchInspectionHistory(
    String tyreId, {
    int limit = 20,
  }) {
    return _api.get<List<TreadInspectionEntry>>(
      ApiConstants.tyreInspections(tyreId),
      queryParameters: {'limit': limit},
      fromData: (raw) => (raw as List<dynamic>)
          .map(
            (item) =>
                TreadInspectionEntry.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> logPressure({
    required String tyreId,
    required double pressurePsi,
    required int odometerKm,
    String temperatureState = 'cold',
    String? note,
  }) {
    return _api.post<Map<String, dynamic>>(
      ApiConstants.tyrePressureLogs(tyreId),
      data: {
        'pressurePsi': pressurePsi,
        'odometerKm': odometerKm,
        'temperatureState': temperatureState,
        if (note != null && note.isNotEmpty) 'note': note,
      },
      fromData: (raw) => raw as Map<String, dynamic>,
    );
  }
}
