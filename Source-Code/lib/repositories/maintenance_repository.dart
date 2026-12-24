import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../constants/api_constants.dart';
import '../models/api_response.dart';
import '../models/dashboard_models.dart';
import '../services/api_client.dart';

/// Repository for vehicle maintenance records including atomic tyre rotations.
class MaintenanceRepository {
  MaintenanceRepository(this._api);

  final ApiClient _api;

  Future<ApiResponse<List<MaintenanceItem>>> fetchLogs(
    String vehicleId, {
    String? type,
    String? tyreId,
    DateTime? from,
    DateTime? to,
    int limit = 50,
  }) {
    return _api.get<List<MaintenanceItem>>(
      ApiConstants.vehicleMaintenance(vehicleId),
      queryParameters: {
        'limit': limit,
        if (type != null && type.isNotEmpty) 'type': type,
        if (tyreId != null && tyreId.isNotEmpty) 'tyreId': tyreId,
        if (from != null) 'from': from.toIso8601String(),
        if (to != null) 'to': to.toIso8601String(),
      },
      fromData: (raw) => (raw as List<dynamic>)
          .map((item) => MaintenanceItem.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<ApiResponse<MaintenanceItem>> createLog(
    String vehicleId,
    Map<String, dynamic> body,
  ) {
    return _api.post<MaintenanceItem>(
      ApiConstants.vehicleMaintenance(vehicleId),
      data: body,
      fromData: (raw) => MaintenanceItem.fromJson(raw as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<MaintenanceItem>> updateLog(
    String logId,
    Map<String, dynamic> body,
  ) {
    return _api.patch<MaintenanceItem>(
      ApiConstants.maintenanceById(logId),
      data: body,
      fromData: (raw) => MaintenanceItem.fromJson(raw as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<MaintenanceItem>> uploadReceipt(
    String logId,
    Uint8List bytes,
    String fileName,
  ) {
    final formData = FormData.fromMap({
      'image': MultipartFile.fromBytes(bytes, filename: fileName),
    });
    return _api.post<MaintenanceItem>(
      ApiConstants.maintenanceReceipt(logId),
      data: formData,
      fromData: (raw) => MaintenanceItem.fromJson(raw as Map<String, dynamic>),
    );
  }

  Future<void> deleteLog(String logId) async {
    await _api.delete<dynamic>(ApiConstants.maintenanceById(logId));
  }
}
