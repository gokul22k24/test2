/// Centralized REST API paths matching the TyreTrack Node.js/Express backend.
abstract final class ApiConstants {
  static const String apiVersion = '/api/v1';

  // System
  static const String health = '$apiVersion/health';

  // Auth & Users
  static const String register = '$apiVersion/auth/register';
  static const String login = '$apiVersion/auth/login';
  static const String refreshToken = '$apiVersion/auth/refresh';
  static const String logout = '$apiVersion/auth/logout';
  static const String logoutAll = '$apiVersion/auth/logout-all';
  static const String forgotPassword = '$apiVersion/auth/forgot-password';
  static const String resetPassword = '$apiVersion/auth/reset-password';
  static const String verifyEmail = '$apiVersion/auth/verify-email';
  static const String resendVerification =
      '$apiVersion/auth/resend-verification';
  static const String currentUser = '$apiVersion/users/me';
  static const String changePassword = '$apiVersion/users/me/change-password';
  static const String userAvatar = '$apiVersion/users/me/avatar';
  static const String userDevices = '$apiVersion/users/me/devices';

  // Vehicles
  static const String vehicles = '$apiVersion/vehicles';
  static String vehicleById(String vehicleId) => '$vehicles/$vehicleId';
  static String vehiclePrimary(String vehicleId) =>
      '$vehicles/$vehicleId/primary';
  static String vehicleImage(String vehicleId) => '$vehicles/$vehicleId/image';
  static String vehicleTyres(String vehicleId) => '$vehicles/$vehicleId/tyres';
  static String vehicleMaintenance(String vehicleId) =>
      '$vehicles/$vehicleId/maintenance';
  static String vehicleTripChecks(String vehicleId) =>
      '$vehicles/$vehicleId/trip-checks';
  static String vehicleBulkPressureLogs(String vehicleId) =>
      '$vehicles/$vehicleId/pressure-logs/bulk';
  static String vehiclePressureLogs(String vehicleId) =>
      '$vehicles/$vehicleId/pressure-logs';
  static String vehiclePressureAnalytics(String vehicleId) =>
      '$vehicles/$vehicleId/pressure-analytics';
  static String vehiclePressureReport(String vehicleId) =>
      '$vehicles/$vehicleId/pressure-report';
  static String vehicleAiAnalyses(String vehicleId) =>
      '$vehicles/$vehicleId/ai-analyses';
  static String vehicleAnalytics(String vehicleId) =>
      '$vehicles/$vehicleId/analytics';
  static String vehicleRotation(String vehicleId) =>
      '$vehicles/$vehicleId/rotation';
  static String vehicleRotationConfig(String vehicleId) =>
      '$vehicles/$vehicleId/rotation/config';
  static String vehicleAlignment(String vehicleId) =>
      '$vehicles/$vehicleId/alignment';
  static String vehicleReplacementPredictions(String vehicleId) =>
      '$vehicles/$vehicleId/replacement-predictions';

  // Tyres & Telemetry
  static const String tyres = '$apiVersion/tyres';
  static String tyreById(String tyreId) => '$tyres/$tyreId';
  static String tyreRetire(String tyreId) => '$tyres/$tyreId/retire';
  static String tyrePressureLogs(String tyreId) =>
      '$tyres/$tyreId/pressure-logs';
  static String tyreTreadRecords(String tyreId) =>
      '$tyres/$tyreId/tread-records';
  static String tyreInspections(String tyreId) => '$tyres/$tyreId/inspections';
  static String tyreAiAnalyses(String tyreId) => '$tyres/$tyreId/ai-analyses';

  // Inspections & Cloudinary Upload
  static const String inspectionUploadSignature =
      '$apiVersion/inspections/upload-signature';
  static const String inspectionUpload = '$apiVersion/inspections/upload';
  static const String inspectionAnalyze = '$apiVersion/inspections/analyze';
  static String inspectionById(String inspectionId) =>
      '$apiVersion/inspections/$inspectionId';
  static String inspectionOverride(String inspectionId) =>
      '$apiVersion/inspections/$inspectionId/override';

  // Maintenance, Notifications, Alerts & Reminders
  static const String maintenance = '$apiVersion/maintenance';
  static String maintenanceById(String logId) => '$maintenance/$logId';
  static String maintenanceReceipt(String logId) =>
      '$maintenance/$logId/receipt';
  static const String notifications = '$apiVersion/notifications';
  static const String notificationsUnreadCount =
      '$apiVersion/notifications/unread-count';
  static const String notificationsReadAll =
      '$apiVersion/notifications/read-all';
  static String notificationRead(String id) => '$notifications/$id/read';
  static String notificationById(String id) => '$notifications/$id';
  static const String pressureLogs = '$apiVersion/pressure-logs';
  static String pressureLogById(String logId) => '$pressureLogs/$logId';
  static const String alerts = '$apiVersion/alerts';
  static String alertRead(String alertId) => '$alerts/$alertId/read';
  static String alertDismiss(String alertId) => '$alerts/$alertId/dismiss';
  static const String reminders = '$apiVersion/reminders';
  static String reminderSnooze(String reminderId) =>
      '$reminders/$reminderId/snooze';
}
