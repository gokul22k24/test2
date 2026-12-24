import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../constants/api_constants.dart';
import '../constants/app_constants.dart';
import '../models/api_response.dart';
import '../models/telemetry_models.dart';
import '../services/api_client.dart';

/// Repository for AI-powered tyre tread wear & visible damage image analysis.
class InspectionRepository {
  InspectionRepository(this._api);

  final ApiClient _api;

  Future<ApiResponse<AiAnalysisResult>> uploadAndAnalyze({
    required String tyreId,
    required Uint8List bytes,
    required String filename,
    String mimeType = 'image/jpeg',
    String inspectionType = 'tread',
    int? odometerKm,
  }) {
    final formData = FormData.fromMap({
      'tyreId': tyreId,
      'inspectionType': inspectionType,
      if (odometerKm != null) 'odometerKm': odometerKm,
      'image': MultipartFile.fromBytes(
        bytes,
        filename: filename,
        contentType: DioMediaType.parse(mimeType),
      ),
    });

    return _api.post<AiAnalysisResult>(
      ApiConstants.inspectionUpload,
      data: formData,
      options: Options(
        contentType: 'multipart/form-data',
        receiveTimeout: AppConstants.aiAnalysisTimeout,
        sendTimeout: AppConstants.aiAnalysisTimeout,
      ),
      fromData: (raw) =>
          AiAnalysisResult.fromJson(raw as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<List<AiAnalysisResult>>> fetchTyreAiAnalyses(
    String tyreId, {
    int limit = 20,
  }) {
    return _api.get<List<AiAnalysisResult>>(
      ApiConstants.tyreAiAnalyses(tyreId),
      queryParameters: {'limit': limit},
      fromData: (raw) => (raw as List<dynamic>)
          .map((e) => AiAnalysisResult.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
