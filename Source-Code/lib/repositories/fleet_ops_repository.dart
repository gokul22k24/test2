import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../constants/api_constants.dart';
import '../models/api_response.dart';
import '../models/fleet_ops_models.dart';
import '../models/user_model.dart';
import '../services/api_client.dart';

/// Unified repository for Rotation, Alignment, Replacement Predictions,
/// Notifications, Advanced Analytics, Pre-Trip Checks, and Profile actions.
class FleetOpsRepository {
  FleetOpsRepository(this._api);

  final ApiClient _api;

  // Rotation
  Future<ApiResponse<RotationScheduleModel>> fetchRotationSchedule(
    String vehicleId,
  ) {
    return _api.get<RotationScheduleModel>(
      ApiConstants.vehicleRotation(vehicleId),
      fromData: (raw) =>
          RotationScheduleModel.fromJson(raw as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<RotationScheduleModel>> updateRotationConfig(
    String vehicleId,
    Map<String, dynamic> body,
  ) {
    return _api.patch<RotationScheduleModel>(
      ApiConstants.vehicleRotationConfig(vehicleId),
      data: body,
      fromData: (raw) =>
          RotationScheduleModel.fromJson(raw as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<RotationScheduleModel>> recordRotation(
    String vehicleId,
    Map<String, dynamic> body,
  ) {
    return _api.post<RotationScheduleModel>(
      ApiConstants.vehicleRotation(vehicleId),
      data: body,
      fromData: (raw) =>
          RotationScheduleModel.fromJson(raw as Map<String, dynamic>),
    );
  }

  // Alignment & Balancing
  Future<ApiResponse<AlignmentOverviewModel>> fetchAlignmentOverview(
    String vehicleId,
  ) {
    return _api.get<AlignmentOverviewModel>(
      ApiConstants.vehicleAlignment(vehicleId),
      fromData: (raw) =>
          AlignmentOverviewModel.fromJson(raw as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<AlignmentOverviewModel>> recordAlignmentService(
    String vehicleId,
    Map<String, dynamic> body,
  ) {
    return _api.post<AlignmentOverviewModel>(
      ApiConstants.vehicleAlignment(vehicleId),
      data: body,
      fromData: (raw) =>
          AlignmentOverviewModel.fromJson(raw as Map<String, dynamic>),
    );
  }

  // Replacement Predictions
  Future<ApiResponse<List<ReplacementPredictionModel>>>
      fetchReplacementPredictions(
    String vehicleId, {
    double safetyThresholdMm = 1.6,
  }) {
    return _api.get<List<ReplacementPredictionModel>>(
      ApiConstants.vehicleReplacementPredictions(vehicleId),
      queryParameters: {'safetyThresholdMm': safetyThresholdMm},
      fromData: (raw) {
        final map = raw as Map<String, dynamic>;
        final list = map['predictions'] as List<dynamic>? ?? const [];
        return list
            .map((e) =>
                ReplacementPredictionModel.fromJson(e as Map<String, dynamic>))
            .toList();
      },
    );
  }

  // Notifications
  Future<ApiResponse<List<NotificationItemModel>>> fetchNotifications({
    String? type,
    bool unreadOnly = false,
  }) {
    return _api.get<List<NotificationItemModel>>(
      ApiConstants.notifications,
      queryParameters: {
        if (type != null && type.isNotEmpty) 'type': type,
        if (unreadOnly) 'unreadOnly': 'true',
      },
      fromData: (raw) => (raw as List<dynamic>)
          .map((e) => NotificationItemModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<void> markNotificationRead(String id) async {
    await _api.patch<dynamic>(ApiConstants.notificationRead(id));
  }

  Future<void> markAllNotificationsRead() async {
    await _api.patch<dynamic>(ApiConstants.notificationsReadAll);
  }

  Future<void> deleteNotification(String id) async {
    await _api.delete<dynamic>(ApiConstants.notificationById(id));
  }

  // Advanced Analytics
  Future<ApiResponse<VehicleAnalyticsModel>> fetchVehicleAnalytics(
    String vehicleId, {
    String period = 'monthly',
  }) {
    return _api.get<VehicleAnalyticsModel>(
      ApiConstants.vehicleAnalytics(vehicleId),
      queryParameters: {'period': period},
      fromData: (raw) =>
          VehicleAnalyticsModel.fromJson(raw as Map<String, dynamic>),
    );
  }

  // Pre-Trip Safety Checks
  Future<ApiResponse<List<TripCheckModel>>> fetchTripChecks(String vehicleId) {
    return _api.get<List<TripCheckModel>>(
      ApiConstants.vehicleTripChecks(vehicleId),
      fromData: (raw) => (raw as List<dynamic>)
          .map((e) => TripCheckModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<ApiResponse<TripCheckModel>> runTripCheck(
    String vehicleId,
    Map<String, dynamic> body,
  ) {
    return _api.post<TripCheckModel>(
      ApiConstants.vehicleTripChecks(vehicleId),
      data: body,
      fromData: (raw) => TripCheckModel.fromJson(raw as Map<String, dynamic>),
    );
  }

  // Profile & Account Settings
  Future<ApiResponse<UserModel>> updateProfile(Map<String, dynamic> body) {
    return _api.patch<UserModel>(
      ApiConstants.currentUser,
      data: body,
      fromData: (raw) {
        final map = raw as Map<String, dynamic>;
        return UserModel.fromJson((map['user'] ?? map) as Map<String, dynamic>);
      },
    );
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _api.post<dynamic>(
      ApiConstants.changePassword,
      data: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      },
    );
  }

  Future<ApiResponse<UserModel>> uploadAvatar(
    Uint8List bytes,
    String fileName,
  ) {
    final formData = FormData.fromMap({
      'image': MultipartFile.fromBytes(bytes, filename: fileName),
    });
    return _api.post<UserModel>(
      ApiConstants.userAvatar,
      data: formData,
      fromData: (raw) {
        final map = raw as Map<String, dynamic>;
        return UserModel.fromJson((map['user'] ?? map) as Map<String, dynamic>);
      },
    );
  }

  Future<void> deleteAccount() async {
    await _api.delete<dynamic>(ApiConstants.currentUser);
  }
}
