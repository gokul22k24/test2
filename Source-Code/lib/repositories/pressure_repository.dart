import 'package:dio/dio.dart';

import '../constants/api_constants.dart';
import '../models/api_response.dart';
import '../models/telemetry_models.dart';
import '../services/api_client.dart';

/// Repository for pressure logging (manual + future BLE TPMS), history & analytics.
class PressureRepository {
  PressureRepository(this._api);

  final ApiClient _api;

  Future<ApiResponse<PressureLogRecord>> logPressure({
    required String tyreId,
    required double pressureValue,
    required String measurementUnit,
    required int odometerKm,
    String temperatureState = 'cold',
    String source = 'manual',
    String? sensorId,
    String? note,
  }) {
    return _api.post<PressureLogRecord>(
      ApiConstants.tyrePressureLogs(tyreId),
      data: {
        'pressureValue': pressureValue,
        'measurementUnit': measurementUnit,
        'odometerKm': odometerKm,
        'temperatureState': temperatureState,
        'source': source,
        if (sensorId != null && sensorId.isNotEmpty) 'sensorId': sensorId,
        if (note != null && note.isNotEmpty) 'note': note,
      },
      fromData: (raw) =>
          PressureLogRecord.fromJson(raw as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<List<PressureLogRecord>>> fetchVehiclePressureLogs(
    String vehicleId, {
    String? tyreId,
    DateTime? from,
    DateTime? to,
    int limit = 50,
  }) {
    return _api.get<List<PressureLogRecord>>(
      ApiConstants.vehiclePressureLogs(vehicleId),
      queryParameters: {
        'limit': limit,
        if (tyreId != null && tyreId.isNotEmpty) 'tyreId': tyreId,
        if (from != null) 'from': from.toUtc().toIso8601String(),
        if (to != null) 'to': to.toUtc().toIso8601String(),
      },
      fromData: (raw) => (raw as List<dynamic>)
          .map((e) => PressureLogRecord.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<ApiResponse<PressureAnalyticsSummary>> fetchAnalytics(
    String vehicleId, {
    String? tyreId,
    String period = 'daily',
    DateTime? from,
    DateTime? to,
  }) {
    return _api.get<PressureAnalyticsSummary>(
      ApiConstants.vehiclePressureAnalytics(vehicleId),
      queryParameters: {
        'period': period,
        if (tyreId != null && tyreId.isNotEmpty) 'tyreId': tyreId,
        if (from != null) 'from': from.toUtc().toIso8601String(),
        if (to != null) 'to': to.toUtc().toIso8601String(),
      },
      fromData: (raw) =>
          PressureAnalyticsSummary.fromJson(raw as Map<String, dynamic>),
    );
  }

  Future<String> downloadCsvReport(
    String vehicleId, {
    String? tyreId,
    DateTime? from,
    DateTime? to,
  }) async {
    final response = await _api.rawDio.get<String>(
      ApiConstants.vehiclePressureReport(vehicleId),
      queryParameters: {
        if (tyreId != null && tyreId.isNotEmpty) 'tyreId': tyreId,
        if (from != null) 'from': from.toUtc().toIso8601String(),
        if (to != null) 'to': to.toUtc().toIso8601String(),
      },
      options: Options(responseType: ResponseType.plain),
    );
    return response.data ?? '';
  }
}
