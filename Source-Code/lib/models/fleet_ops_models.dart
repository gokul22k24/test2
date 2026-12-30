/// Data models for Rotation, Alignment, Replacement Predictions, Notifications,
/// Advanced Analytics, and Pre-Trip Safety Inspections.
library;

class RotationRecommendation {
  const RotationRecommendation({
    required this.pattern,
    required this.label,
    required this.reason,
    required this.suggestedPositionMap,
  });

  final String pattern;
  final String label;
  final String reason;
  final Map<String, String> suggestedPositionMap;

  factory RotationRecommendation.fromJson(Map<String, dynamic> json) {
    final rawMap =
        json['suggestedPositionMap'] as Map<String, dynamic>? ?? const {};
    return RotationRecommendation(
      pattern: json['pattern'] as String? ?? 'forward_cross',
      label: json['label'] as String? ?? 'Forward Cross',
      reason: json['reason'] as String? ?? '',
      suggestedPositionMap: rawMap.map((k, v) => MapEntry(k, v.toString())),
    );
  }
}

class RotationHistoryItem {
  const RotationHistoryItem({
    required this.id,
    required this.performedAt,
    required this.odometerKm,
    required this.rotationPattern,
    required this.positionMap,
    this.serviceCenter = '',
    this.cost = 0,
    this.notes = '',
  });

  final String id;
  final DateTime performedAt;
  final double odometerKm;
  final String rotationPattern;
  final Map<String, String> positionMap;
  final String serviceCenter;
  final double cost;
  final String notes;

  factory RotationHistoryItem.fromJson(Map<String, dynamic> json) {
    final rawMap = json['positionMap'] as Map<String, dynamic>? ?? const {};
    return RotationHistoryItem(
      id: (json['id'] ?? json['_id'] ?? '') as String,
      performedAt: DateTime.tryParse(json['performedAt'] as String? ?? '') ??
          DateTime.now(),
      odometerKm: (json['odometerKm'] as num?)?.toDouble() ?? 0,
      rotationPattern: json['rotationPattern'] as String? ?? 'custom',
      positionMap: rawMap.map((k, v) => MapEntry(k, v.toString())),
      serviceCenter: json['serviceCenter'] as String? ?? '',
      cost: (json['cost'] as num?)?.toDouble() ?? 0,
      notes: json['notes'] as String? ?? '',
    );
  }
}

class RotationScheduleModel {
  const RotationScheduleModel({
    required this.vehicleId,
    required this.currentOdometerKm,
    required this.lastRotationKm,
    required this.kmDrivenSinceRotation,
    required this.intervalKm,
    required this.intervalDays,
    required this.nextDueKm,
    required this.kmRemaining,
    required this.daysRemaining,
    required this.status,
    required this.drivetrainType,
    required this.directionalTyres,
    required this.staggeredFitment,
    required this.preferredRotationPattern,
    required this.recommendation,
    this.lastRotationDate,
    this.nextDueDate,
    this.history = const [],
  });

  final String vehicleId;
  final double currentOdometerKm;
  final DateTime? lastRotationDate;
  final double lastRotationKm;
  final double kmDrivenSinceRotation;
  final double intervalKm;
  final int intervalDays;
  final double nextDueKm;
  final double kmRemaining;
  final DateTime? nextDueDate;
  final int daysRemaining;
  final String status;
  final String drivetrainType;
  final bool directionalTyres;
  final bool staggeredFitment;
  final String preferredRotationPattern;
  final RotationRecommendation recommendation;
  final List<RotationHistoryItem> history;

  factory RotationScheduleModel.fromJson(Map<String, dynamic> json) {
    final hist = json['history'] as List<dynamic>? ?? const [];
    return RotationScheduleModel(
      vehicleId: json['vehicleId'] as String? ?? '',
      currentOdometerKm: (json['currentOdometerKm'] as num?)?.toDouble() ?? 0,
      lastRotationDate: json['lastRotationDate'] != null
          ? DateTime.tryParse(json['lastRotationDate'] as String)
          : null,
      lastRotationKm: (json['lastRotationKm'] as num?)?.toDouble() ?? 0,
      kmDrivenSinceRotation:
          (json['kmDrivenSinceRotation'] as num?)?.toDouble() ?? 0,
      intervalKm: (json['intervalKm'] as num?)?.toDouble() ?? 10000,
      intervalDays: (json['intervalDays'] as num?)?.toInt() ?? 180,
      nextDueKm: (json['nextDueKm'] as num?)?.toDouble() ?? 10000,
      kmRemaining: (json['kmRemaining'] as num?)?.toDouble() ?? 0,
      nextDueDate: json['nextDueDate'] != null
          ? DateTime.tryParse(json['nextDueDate'] as String)
          : null,
      daysRemaining: (json['daysRemaining'] as num?)?.toInt() ?? 0,
      status: json['status'] as String? ?? 'on_track',
      drivetrainType: json['drivetrainType'] as String? ?? 'fwd',
      directionalTyres: json['directionalTyres'] as bool? ?? false,
      staggeredFitment: json['staggeredFitment'] as bool? ?? false,
      preferredRotationPattern:
          json['preferredRotationPattern'] as String? ?? 'auto',
      recommendation: RotationRecommendation.fromJson(
        json['recommendation'] as Map<String, dynamic>? ?? const {},
      ),
      history: hist
          .map((e) => RotationHistoryItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class AlignmentHistoryItem {
  const AlignmentHistoryItem({
    required this.id,
    required this.type,
    required this.performedAt,
    required this.odometerKm,
    this.serviceCenter = '',
    this.cost = 0,
    this.symptoms = const [],
    this.unevenWearObserved = false,
    this.balancingDone = false,
    this.notes = '',
  });

  final String id;
  final String type;
  final DateTime performedAt;
  final double odometerKm;
  final String serviceCenter;
  final double cost;
  final List<String> symptoms;
  final bool unevenWearObserved;
  final bool balancingDone;
  final String notes;

  factory AlignmentHistoryItem.fromJson(Map<String, dynamic> json) {
    final rawSymptoms = json['symptoms'] as List<dynamic>? ?? const [];
    return AlignmentHistoryItem(
      id: (json['id'] ?? json['_id'] ?? '') as String,
      type: json['type'] as String? ?? 'alignment',
      performedAt: DateTime.tryParse(json['performedAt'] as String? ?? '') ??
          DateTime.now(),
      odometerKm: (json['odometerKm'] as num?)?.toDouble() ?? 0,
      serviceCenter: json['serviceCenter'] as String? ?? '',
      cost: (json['cost'] as num?)?.toDouble() ?? 0,
      symptoms: rawSymptoms.map((e) => e.toString()).toList(),
      unevenWearObserved: json['unevenWearObserved'] as bool? ?? false,
      balancingDone: json['balancingDone'] as bool? ?? false,
      notes: json['notes'] as String? ?? '',
    );
  }
}

class AlignmentOverviewModel {
  const AlignmentOverviewModel({
    required this.vehicleId,
    required this.currentOdometerKm,
    required this.lastAlignmentKm,
    required this.kmSinceAlignment,
    required this.intervalKm,
    required this.intervalDays,
    required this.nextDueKm,
    required this.daysRemaining,
    required this.status,
    required this.disclaimer,
    this.lastAlignmentDate,
    this.lastBalancingDate,
    this.nextDueDate,
    this.history = const [],
  });

  final String vehicleId;
  final double currentOdometerKm;
  final DateTime? lastAlignmentDate;
  final double lastAlignmentKm;
  final DateTime? lastBalancingDate;
  final double kmSinceAlignment;
  final double intervalKm;
  final int intervalDays;
  final double nextDueKm;
  final DateTime? nextDueDate;
  final int daysRemaining;
  final String status;
  final String disclaimer;
  final List<AlignmentHistoryItem> history;

  factory AlignmentOverviewModel.fromJson(Map<String, dynamic> json) {
    final hist = json['history'] as List<dynamic>? ?? const [];
    return AlignmentOverviewModel(
      vehicleId: json['vehicleId'] as String? ?? '',
      currentOdometerKm: (json['currentOdometerKm'] as num?)?.toDouble() ?? 0,
      lastAlignmentDate: json['lastAlignmentDate'] != null
          ? DateTime.tryParse(json['lastAlignmentDate'] as String)
          : null,
      lastAlignmentKm: (json['lastAlignmentKm'] as num?)?.toDouble() ?? 0,
      lastBalancingDate: json['lastBalancingDate'] != null
          ? DateTime.tryParse(json['lastBalancingDate'] as String)
          : null,
      kmSinceAlignment: (json['kmSinceAlignment'] as num?)?.toDouble() ?? 0,
      intervalKm: (json['intervalKm'] as num?)?.toDouble() ?? 20000,
      intervalDays: (json['intervalDays'] as num?)?.toInt() ?? 365,
      nextDueKm: (json['nextDueKm'] as num?)?.toDouble() ?? 20000,
      nextDueDate: json['nextDueDate'] != null
          ? DateTime.tryParse(json['nextDueDate'] as String)
          : null,
      daysRemaining: (json['daysRemaining'] as num?)?.toInt() ?? 0,
      status: json['status'] as String? ?? 'on_track',
      disclaimer: json['disclaimer'] as String? ?? '',
      history: hist
          .map((e) => AlignmentHistoryItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class ReplacementHistoryPoint {
  const ReplacementHistoryPoint({
    required this.id,
    required this.confidenceScore,
    required this.status,
    required this.predictedAt,
    this.estimatedRemainingKm,
  });

  final String id;
  final double? estimatedRemainingKm;
  final double confidenceScore;
  final String status;
  final DateTime predictedAt;

  factory ReplacementHistoryPoint.fromJson(Map<String, dynamic> json) {
    return ReplacementHistoryPoint(
      id: (json['id'] ?? '') as String,
      estimatedRemainingKm: (json['estimatedRemainingKm'] as num?)?.toDouble(),
      confidenceScore: (json['confidenceScore'] as num?)?.toDouble() ?? 0.35,
      status: json['status'] as String? ?? 'monitor',
      predictedAt: DateTime.tryParse(json['predictedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class ReplacementPredictionModel {
  const ReplacementPredictionModel({
    required this.tyreId,
    required this.position,
    required this.brand,
    required this.model,
    required this.initialTreadMm,
    required this.currentTreadMm,
    required this.safetyThresholdMm,
    required this.remainingUsableMm,
    required this.treadDataPoints,
    required this.confidenceScore,
    required this.reliabilityLabel,
    required this.status,
    required this.disclaimer,
    this.tyreAgeYears,
    this.wearRateMmPer1000Km,
    this.estimatedRemainingKm,
    this.estimatedReplacementDate,
    this.recommendations = const [],
    this.history = const [],
  });

  final String tyreId;
  final String position;
  final String brand;
  final String model;
  final double initialTreadMm;
  final double currentTreadMm;
  final double safetyThresholdMm;
  final double remainingUsableMm;
  final double? tyreAgeYears;
  final int treadDataPoints;
  final double? wearRateMmPer1000Km;
  final double? estimatedRemainingKm;
  final DateTime? estimatedReplacementDate;
  final double confidenceScore;
  final String reliabilityLabel;
  final String status;
  final List<String> recommendations;
  final String disclaimer;
  final List<ReplacementHistoryPoint> history;

  factory ReplacementPredictionModel.fromJson(Map<String, dynamic> json) {
    final recs = json['recommendations'] as List<dynamic>? ?? const [];
    final hist = json['history'] as List<dynamic>? ?? const [];
    return ReplacementPredictionModel(
      tyreId: json['tyreId'] as String? ?? '',
      position: json['position'] as String? ?? '',
      brand: json['brand'] as String? ?? '',
      model: json['model'] as String? ?? '',
      initialTreadMm: (json['initialTreadMm'] as num?)?.toDouble() ?? 8.0,
      currentTreadMm: (json['currentTreadMm'] as num?)?.toDouble() ?? 8.0,
      safetyThresholdMm: (json['safetyThresholdMm'] as num?)?.toDouble() ?? 1.6,
      remainingUsableMm: (json['remainingUsableMm'] as num?)?.toDouble() ?? 0,
      tyreAgeYears: (json['tyreAgeYears'] as num?)?.toDouble(),
      treadDataPoints: (json['treadDataPoints'] as num?)?.toInt() ?? 0,
      wearRateMmPer1000Km: (json['wearRateMmPer1000Km'] as num?)?.toDouble(),
      estimatedRemainingKm: (json['estimatedRemainingKm'] as num?)?.toDouble(),
      estimatedReplacementDate: json['estimatedReplacementDate'] != null
          ? DateTime.tryParse(json['estimatedReplacementDate'] as String)
          : null,
      confidenceScore: (json['confidenceScore'] as num?)?.toDouble() ?? 0.35,
      reliabilityLabel: json['reliabilityLabel'] as String? ?? 'low',
      status: json['status'] as String? ?? 'monitor',
      recommendations: recs.map((e) => e.toString()).toList(),
      disclaimer: json['disclaimer'] as String? ?? '',
      history: hist
          .map((e) =>
              ReplacementHistoryPoint.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class NotificationItemModel {
  const NotificationItemModel({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.severity,
    required this.isRead,
    required this.timestamp,
    this.actionRoute = '',
    this.vehicleId,
    this.tyreId,
  });

  final String id;
  final String type;
  final String title;
  final String description;
  final String severity;
  final bool isRead;
  final DateTime timestamp;
  final String actionRoute;
  final String? vehicleId;
  final String? tyreId;

  factory NotificationItemModel.fromJson(Map<String, dynamic> json) {
    return NotificationItemModel(
      id: (json['id'] ?? json['_id'] ?? '') as String,
      type: json['type'] as String? ?? 'system',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      severity: json['severity'] as String? ?? 'info',
      isRead: json['isRead'] as bool? ?? false,
      timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ??
          DateTime.now(),
      actionRoute: json['actionRoute'] as String? ?? '',
      vehicleId: json['vehicleId']?.toString(),
      tyreId: json['tyreId']?.toString(),
    );
  }
}

class TyreComparisonMetric {
  const TyreComparisonMetric({
    required this.tyreId,
    required this.position,
    required this.brand,
    required this.model,
    required this.healthScore,
    required this.currentPressurePsi,
    required this.targetPressurePsi,
    required this.currentTreadMm,
    required this.wearPercentage,
  });

  final String tyreId;
  final String position;
  final String brand;
  final String model;
  final int healthScore;
  final double currentPressurePsi;
  final double targetPressurePsi;
  final double currentTreadMm;
  final double wearPercentage;

  factory TyreComparisonMetric.fromJson(Map<String, dynamic> json) {
    return TyreComparisonMetric(
      tyreId: json['tyreId'] as String? ?? '',
      position: json['position'] as String? ?? '',
      brand: json['brand'] as String? ?? '',
      model: json['model'] as String? ?? '',
      healthScore: (json['healthScore'] as num?)?.toInt() ?? 100,
      currentPressurePsi: (json['currentPressurePsi'] as num?)?.toDouble() ?? 0,
      targetPressurePsi: (json['targetPressurePsi'] as num?)?.toDouble() ?? 33,
      currentTreadMm: (json['currentTreadMm'] as num?)?.toDouble() ?? 0,
      wearPercentage: (json['wearPercentage'] as num?)?.toDouble() ?? 0,
    );
  }
}

class ExpenseCategoryMetric {
  const ExpenseCategoryMetric({required this.category, required this.totalCost});

  final String category;
  final double totalCost;

  factory ExpenseCategoryMetric.fromJson(Map<String, dynamic> json) {
    return ExpenseCategoryMetric(
      category: json['category'] as String? ?? 'other',
      totalCost: (json['totalCost'] as num?)?.toDouble() ?? 0,
    );
  }
}

class VehicleAnalyticsModel {
  const VehicleAnalyticsModel({
    required this.vehicleId,
    required this.period,
    required this.healthScore,
    required this.activeTyreCount,
    required this.averageTreadMm,
    required this.averagePressurePsi,
    required this.totalDistanceTravelledKm,
    required this.totalMaintenanceSpend,
    required this.totalSpend,
    required this.completedRotationsCount,
    this.tyreComparisons = const [],
    this.pressureTrend = const [],
    this.treadTrend = const [],
    this.expenseByCategory = const [],
    this.upcomingMaintenanceCount = 0,
  });

  final String vehicleId;
  final String period;
  final int healthScore;
  final int activeTyreCount;
  final double averageTreadMm;
  final double averagePressurePsi;
  final double totalDistanceTravelledKm;
  final double totalMaintenanceSpend;
  final double totalSpend;
  final int completedRotationsCount;
  final int upcomingMaintenanceCount;
  final List<TyreComparisonMetric> tyreComparisons;
  final List<double> pressureTrend;
  final List<double> treadTrend;
  final List<ExpenseCategoryMetric> expenseByCategory;

  factory VehicleAnalyticsModel.fromJson(Map<String, dynamic> json) {
    final comps = json['tyreComparisons'] as List<dynamic>? ?? const [];
    final pTrend = json['pressureTrend'] as List<dynamic>? ?? const [];
    final tTrend = json['treadTrend'] as List<dynamic>? ?? const [];
    final expenses = json['expenseByCategory'] as List<dynamic>? ?? const [];
    final upcoming = json['upcomingMaintenance'] as List<dynamic>? ?? const [];
    return VehicleAnalyticsModel(
      vehicleId: json['vehicleId'] as String? ?? '',
      period: json['period'] as String? ?? 'monthly',
      healthScore: (json['healthScore'] as num?)?.toInt() ?? 100,
      activeTyreCount: (json['activeTyreCount'] as num?)?.toInt() ?? 0,
      averageTreadMm: (json['averageTreadMm'] as num?)?.toDouble() ?? 0,
      averagePressurePsi: (json['averagePressurePsi'] as num?)?.toDouble() ?? 0,
      totalDistanceTravelledKm:
          (json['totalDistanceTravelledKm'] as num?)?.toDouble() ?? 0,
      totalMaintenanceSpend:
          (json['totalMaintenanceSpend'] as num?)?.toDouble() ?? 0,
      totalSpend: (json['totalSpend'] as num?)?.toDouble() ?? 0,
      completedRotationsCount:
          (json['completedRotationsCount'] as num?)?.toInt() ?? 0,
      upcomingMaintenanceCount: upcoming.length,
      tyreComparisons: comps
          .map((e) => TyreComparisonMetric.fromJson(e as Map<String, dynamic>))
          .toList(),
      pressureTrend: pTrend
          .map((e) => ((e as Map<String, dynamic>)['avgPsi'] as num).toDouble())
          .toList(),
      treadTrend: tTrend
          .map((e) => ((e as Map<String, dynamic>)['avgMm'] as num).toDouble())
          .toList(),
      expenseByCategory: expenses
          .map((e) => ExpenseCategoryMetric.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class TripChecklistItem {
  const TripChecklistItem({
    required this.key,
    required this.label,
    this.completed = false,
  });

  final String key;
  final String label;
  final bool completed;

  Map<String, dynamic> toJson() => {
        'key': key,
        'label': label,
        'completed': completed,
      };

  factory TripChecklistItem.fromJson(Map<String, dynamic> json) {
    return TripChecklistItem(
      key: json['key'] as String? ?? '',
      label: json['label'] as String? ?? '',
      completed: json['completed'] as bool? ?? false,
    );
  }
}

class TripWarningItem {
  const TripWarningItem({
    required this.code,
    required this.severity,
    required this.message,
    this.position = '',
    this.recommendation = '',
  });

  final String position;
  final String code;
  final String severity;
  final String message;
  final String recommendation;

  factory TripWarningItem.fromJson(Map<String, dynamic> json) {
    return TripWarningItem(
      position: json['position'] as String? ?? '',
      code: json['code'] as String? ?? '',
      severity: json['severity'] as String? ?? 'info',
      message: json['message'] as String? ?? '',
      recommendation: json['recommendation'] as String? ?? '',
    );
  }
}

class TripCheckModel {
  const TripCheckModel({
    required this.id,
    required this.plannedDistanceKm,
    required this.loadMode,
    required this.verdict,
    required this.checkedAt,
    this.notes = '',
    this.disclaimer = '',
    this.checklist = const [],
    this.warnings = const [],
  });

  final String id;
  final double plannedDistanceKm;
  final String loadMode;
  final String verdict;
  final DateTime checkedAt;
  final String notes;
  final String disclaimer;
  final List<TripChecklistItem> checklist;
  final List<TripWarningItem> warnings;

  factory TripCheckModel.fromJson(Map<String, dynamic> json) {
    final checks = json['checklist'] as List<dynamic>? ?? const [];
    final warns = json['warnings'] as List<dynamic>? ?? const [];
    return TripCheckModel(
      id: (json['id'] ?? json['_id'] ?? '') as String,
      plannedDistanceKm: (json['plannedDistanceKm'] as num?)?.toDouble() ?? 0,
      loadMode: json['loadMode'] as String? ?? 'normal',
      verdict: json['verdict'] as String? ?? 'caution',
      checkedAt: DateTime.tryParse(json['checkedAt'] as String? ?? '') ??
          DateTime.now(),
      notes: json['notes'] as String? ?? '',
      disclaimer: json['disclaimer'] as String? ?? '',
      checklist: checks
          .map((e) => TripChecklistItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      warnings: warns
          .map((e) => TripWarningItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
