import '../constants/api_constants.dart';
import '../models/api_response.dart';
import '../models/telemetry_models.dart';
import '../services/api_client.dart';

/// Repository for manual calibrated tread depth records (separate from AI scans).
class TreadRepository {
  TreadRepository(this._api);

  final ApiClient _api;

  Future<ApiResponse<TreadRecordModel>> createTreadRecord({
    required String tyreId,
    required double treadDepthMm,
    double? innerDepthMm,
    double? centerDepthMm,
    double? outerDepthMm,
    double regionalMinMm = 1.6,
    int odometerKm = 0,
    DateTime? inspectionDate,
    String? notes,
  }) {
    return _api.post<TreadRecordModel>(
      ApiConstants.tyreTreadRecords(tyreId),
      data: {
        'treadDepthMm': treadDepthMm,
        if (innerDepthMm != null) 'innerDepthMm': innerDepthMm,
        if (centerDepthMm != null) 'centerDepthMm': centerDepthMm,
        if (outerDepthMm != null) 'outerDepthMm': outerDepthMm,
        'regionalMinMm': regionalMinMm,
        'odometerKm': odometerKm,
        if (inspectionDate != null)
          'inspectionDate': inspectionDate.toUtc().toIso8601String(),
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      },
      fromData: (raw) =>
          TreadRecordModel.fromJson(raw as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<List<TreadRecordModel>>> fetchTreadRecords(
    String tyreId, {
    int limit = 30,
  }) {
    return _api.get<List<TreadRecordModel>>(
      ApiConstants.tyreTreadRecords(tyreId),
      queryParameters: {'limit': limit},
      fromData: (raw) => (raw as List<dynamic>)
          .map((e) => TreadRecordModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
