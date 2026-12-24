/// Strongly typed read models backing the TyreTrack Home Dashboard.
/// All values originate from backend `/api/v1` endpoints.
class VehicleAnalytics {
  const VehicleAnalytics({
    required this.vehicleId,
    required this.healthScore,
    required this.activeTyreCount,
    required this.averageTreadMm,
    required this.minEstimatedRemainingKm,
    required this.totalSpend,
  });

  final String vehicleId;
  final int healthScore;
  final int activeTyreCount;
  final double averageTreadMm;
  final int minEstimatedRemainingKm;
  final double totalSpend;

  factory VehicleAnalytics.fromJson(Map<String, dynamic> json) {
    return VehicleAnalytics(
      vehicleId: json['vehicleId'] as String? ?? '',
      healthScore: (json['healthScore'] as num?)?.round() ?? 100,
      activeTyreCount: (json['activeTyreCount'] as num?)?.toInt() ?? 0,
      averageTreadMm: (json['averageTreadMm'] as num?)?.toDouble() ?? 0.0,
      minEstimatedRemainingKm:
          (json['minEstimatedRemainingKm'] as num?)?.toInt() ?? 0,
      totalSpend: (json['totalSpend'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class MaintenanceItem {
  const MaintenanceItem({
    required this.id,
    required this.vehicleId,
    required this.type,
    required this.odometerKm,
    required this.performedAt,
    this.cost = 0,
    this.currency = 'INR',
    this.serviceCenter,
    this.description,
    this.receiptUrl,
    this.tyreIds = const [],
    this.notes,
  });

  final String id;
  final String vehicleId;
  final String type;
  final int odometerKm;
  final DateTime performedAt;
  final double cost;
  final String currency;
  final String? serviceCenter;
  final String? description;
  final String? receiptUrl;
  final List<String> tyreIds;
  final String? notes;

  factory MaintenanceItem.fromJson(Map<String, dynamic> json) {
    final receipt = json['receiptImage'];
    final rawTyreIds = json['tyreIds'] as List<dynamic>? ?? const [];
    return MaintenanceItem(
      id: (json['id'] ?? json['_id'] ?? '') as String,
      vehicleId: json['vehicleId'] as String? ?? '',
      type: json['type'] as String? ?? 'service',
      odometerKm: (json['odometerKm'] as num?)?.toInt() ?? 0,
      performedAt: json['performedAt'] is String
          ? (DateTime.tryParse(json['performedAt'] as String) ?? DateTime.now())
          : DateTime.now(),
      cost: (json['cost'] as num?)?.toDouble() ?? 0,
      currency: json['currency'] as String? ?? 'INR',
      serviceCenter: json['serviceCenter'] as String?,
      description: json['description'] as String?,
      receiptUrl: receipt is Map<String, dynamic>
          ? receipt['secureUrl'] as String?
          : null,
      tyreIds: rawTyreIds.map((e) => e.toString()).toList(),
      notes: json['notes'] as String?,
    );
  }
}

class ReminderItem {
  const ReminderItem({
    required this.id,
    required this.vehicleId,
    required this.type,
    required this.title,
    required this.status,
    this.dueDate,
    this.dueOdometerKm,
  });

  final String id;
  final String vehicleId;
  final String type;
  final String title;
  final String status;
  final DateTime? dueDate;
  final int? dueOdometerKm;

  factory ReminderItem.fromJson(Map<String, dynamic> json) {
    return ReminderItem(
      id: (json['id'] ?? json['_id'] ?? '') as String,
      vehicleId: json['vehicleId'] as String? ?? '',
      type: json['type'] as String? ?? 'maintenance',
      title: json['title'] as String? ?? 'Scheduled service',
      status: json['status'] as String? ?? 'upcoming',
      dueDate: json['dueDate'] is String
          ? DateTime.tryParse(json['dueDate'] as String)
          : null,
      dueOdometerKm: (json['dueOdometerKm'] as num?)?.toInt(),
    );
  }
}

class AlertItem {
  const AlertItem({
    required this.id,
    required this.vehicleId,
    required this.source,
    required this.severity,
    required this.title,
    required this.message,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String vehicleId;
  final String source;
  final String severity;
  final String title;
  final String message;
  final String status;
  final DateTime createdAt;

  bool get isUnread => status == 'active';

  factory AlertItem.fromJson(Map<String, dynamic> json) {
    return AlertItem(
      id: (json['id'] ?? json['_id'] ?? '') as String,
      vehicleId: json['vehicleId'] as String? ?? '',
      source: json['source'] as String? ?? 'pressure',
      severity: json['severity'] as String? ?? 'info',
      title: json['title'] as String? ?? 'Alert',
      message: json['message'] as String? ?? '',
      status: json['status'] as String? ?? 'active',
      createdAt: json['createdAt'] is String
          ? (DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now())
          : DateTime.now(),
    );
  }
}

enum ActivityKind { pressure, inspection, maintenance, alert }

class DashboardActivity {
  const DashboardActivity({
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.timestamp,
  });

  final ActivityKind kind;
  final String title;
  final String subtitle;
  final DateTime timestamp;
}
