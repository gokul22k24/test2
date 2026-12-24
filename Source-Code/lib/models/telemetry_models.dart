/// Models for Pressure History/Analytics, Manual Tread Depth, and AI Analysis.
class PressureSeriesPoint {
  const PressureSeriesPoint({
    required this.bucket,
    required this.avgPsi,
    required this.minPsi,
    required this.maxPsi,
    required this.targetPsi,
    required this.count,
  });

  final String bucket;
  final double avgPsi;
  final double minPsi;
  final double maxPsi;
  final double targetPsi;
  final int count;

  factory PressureSeriesPoint.fromJson(Map<String, dynamic> json) {
    return PressureSeriesPoint(
      bucket: json['bucket'] as String? ?? '',
      avgPsi: (json['avgPsi'] as num?)?.toDouble() ?? 0.0,
      minPsi: (json['minPsi'] as num?)?.toDouble() ?? 0.0,
      maxPsi: (json['maxPsi'] as num?)?.toDouble() ?? 0.0,
      targetPsi: (json['targetPsi'] as num?)?.toDouble() ?? 33.0,
      count: (json['count'] as num?)?.toInt() ?? 0,
    );
  }
}

class PressureVariationEvent {
  const PressureVariationEvent({
    required this.recordedAt,
    required this.deltaPsi,
    required this.fromPsi,
    required this.toPsi,
  });

  final DateTime recordedAt;
  final double deltaPsi;
  final double fromPsi;
  final double toPsi;

  factory PressureVariationEvent.fromJson(Map<String, dynamic> json) {
    return PressureVariationEvent(
      recordedAt: json['recordedAt'] is String
          ? (DateTime.tryParse(json['recordedAt'] as String) ?? DateTime.now())
          : DateTime.now(),
      deltaPsi: (json['deltaPsi'] as num?)?.toDouble() ?? 0.0,
      fromPsi: (json['fromPsi'] as num?)?.toDouble() ?? 0.0,
      toPsi: (json['toPsi'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class PressureAnalyticsSummary {
  const PressureAnalyticsSummary({
    required this.period,
    required this.totalReadings,
    required this.averagePsi,
    required this.minPsi,
    required this.maxPsi,
    required this.repeatedPressureLoss,
    required this.unusualVariations,
    required this.series,
  });

  final String period;
  final int totalReadings;
  final double averagePsi;
  final double minPsi;
  final double maxPsi;
  final bool repeatedPressureLoss;
  final List<PressureVariationEvent> unusualVariations;
  final List<PressureSeriesPoint> series;

  factory PressureAnalyticsSummary.fromJson(Map<String, dynamic> json) {
    final rawSeries = json['series'] as List<dynamic>? ?? const [];
    final rawVars = json['unusualVariations'] as List<dynamic>? ?? const [];
    return PressureAnalyticsSummary(
      period: json['period'] as String? ?? 'daily',
      totalReadings: (json['totalReadings'] as num?)?.toInt() ?? 0,
      averagePsi: (json['averagePsi'] as num?)?.toDouble() ?? 0.0,
      minPsi: (json['minPsi'] as num?)?.toDouble() ?? 0.0,
      maxPsi: (json['maxPsi'] as num?)?.toDouble() ?? 0.0,
      repeatedPressureLoss: json['repeatedPressureLoss'] as bool? ?? false,
      unusualVariations: rawVars
          .whereType<Map<String, dynamic>>()
          .map(PressureVariationEvent.fromJson)
          .toList(),
      series: rawSeries
          .whereType<Map<String, dynamic>>()
          .map(PressureSeriesPoint.fromJson)
          .toList(),
    );
  }
}

class PressureLogRecord {
  const PressureLogRecord({
    required this.id,
    required this.tyreId,
    required this.pressurePsi,
    required this.pressureValue,
    required this.measurementUnit,
    required this.targetPsiSnapshot,
    required this.deviationPct,
    required this.odometerKm,
    required this.status,
    required this.source,
    required this.temperatureState,
    required this.recordedAt,
    this.sensorId = '',
    this.note,
  });

  final String id;
  final String tyreId;
  final double pressurePsi;
  final double pressureValue;
  final String measurementUnit;
  final double targetPsiSnapshot;
  final double deviationPct;
  final int odometerKm;
  final String status;
  final String source;
  final String temperatureState;
  final DateTime recordedAt;
  final String sensorId;
  final String? note;

  bool get isManual => source != 'tpms_ble';

  factory PressureLogRecord.fromJson(Map<String, dynamic> json) {
    final psi = (json['pressurePsi'] as num?)?.toDouble() ?? 0.0;
    return PressureLogRecord(
      id: (json['id'] ?? json['_id'] ?? '') as String,
      tyreId: json['tyreId'] as String? ?? '',
      pressurePsi: psi,
      pressureValue: (json['pressureValue'] as num?)?.toDouble() ?? psi,
      measurementUnit: json['measurementUnit'] as String? ?? 'PSI',
      targetPsiSnapshot: (json['targetPsiSnapshot'] as num?)?.toDouble() ?? 33.0,
      deviationPct: (json['deviationPct'] as num?)?.toDouble() ?? 0.0,
      odometerKm: (json['odometerKm'] as num?)?.toInt() ?? 0,
      status: json['status'] as String? ?? 'safe',
      source: json['source'] as String? ?? 'manual',
      temperatureState: json['temperatureState'] as String? ?? 'cold',
      sensorId: json['sensorId'] as String? ?? '',
      note: json['note'] as String?,
      recordedAt: json['recordedAt'] is String
          ? (DateTime.tryParse(json['recordedAt'] as String) ?? DateTime.now())
          : DateTime.now(),
    );
  }
}

class TreadRecordModel {
  const TreadRecordModel({
    required this.id,
    required this.tyreId,
    required this.treadDepthMm,
    required this.wearPercentage,
    required this.inspectionDate,
    this.innerDepthMm,
    this.centerDepthMm,
    this.outerDepthMm,
    this.unevenWearDetected = false,
    this.wearType = 'even',
    this.regionalMinMm = 1.6,
    this.odometerKm = 0,
    this.notes,
  });

  final String id;
  final String tyreId;
  final double treadDepthMm;
  final double wearPercentage;
  final DateTime inspectionDate;
  final double? innerDepthMm;
  final double? centerDepthMm;
  final double? outerDepthMm;
  final bool unevenWearDetected;
  final String wearType;
  final double regionalMinMm;
  final int odometerKm;
  final String? notes;

  factory TreadRecordModel.fromJson(Map<String, dynamic> json) {
    return TreadRecordModel(
      id: (json['id'] ?? json['_id'] ?? '') as String,
      tyreId: json['tyreId'] as String? ?? '',
      treadDepthMm: (json['treadDepthMm'] as num?)?.toDouble() ?? 0.0,
      wearPercentage: (json['wearPercentage'] as num?)?.toDouble() ?? 0.0,
      innerDepthMm: (json['innerDepthMm'] as num?)?.toDouble(),
      centerDepthMm: (json['centerDepthMm'] as num?)?.toDouble(),
      outerDepthMm: (json['outerDepthMm'] as num?)?.toDouble(),
      unevenWearDetected: json['unevenWearDetected'] as bool? ?? false,
      wearType: json['wearType'] as String? ?? 'even',
      regionalMinMm: (json['regionalMinMm'] as num?)?.toDouble() ?? 1.6,
      odometerKm: (json['odometerKm'] as num?)?.toInt() ?? 0,
      notes: json['notes'] as String?,
      inspectionDate: json['inspectionDate'] is String
          ? (DateTime.tryParse(json['inspectionDate'] as String) ??
              DateTime.now())
          : DateTime.now(),
    );
  }
}

class AiDamageFinding {
  const AiDamageFinding({
    required this.type,
    required this.severity,
    required this.confidence,
    this.bbox,
  });

  final String type;
  final String severity;
  final double confidence;
  final List<double>? bbox;

  static String formatCategory(String raw) {
    return switch (raw) {
      'sidewall_cracks' => 'Sidewall Cracks',
      'visible_cuts' => 'Visible Cuts',
      'bulges_deformation' => 'Bulges / Deformation',
      'uneven_tread_wear' => 'Uneven Tread Wear',
      'foreign_objects' => 'Foreign Objects',
      'abnormal_tread_patterns' => 'Abnormal Tread Pattern',
      'severe_surface_damage' => 'Severe Surface Damage',
      _ => raw.replaceAll('_', ' '),
    };
  }

  factory AiDamageFinding.fromJson(Map<String, dynamic> json) {
    final rawBox = json['bbox'];
    return AiDamageFinding(
      type: (json['type'] ?? json['category'] ?? 'other') as String,
      severity: json['severity'] as String? ?? 'low',
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
      bbox: rawBox is List<dynamic>
          ? rawBox.map((e) => (e as num).toDouble()).toList()
          : null,
    );
  }
}

class AiAnalysisResult {
  const AiAnalysisResult({
    required this.id,
    required this.tyreId,
    required this.imageUrl,
    required this.treadObservation,
    required this.treadCondition,
    required this.wearPattern,
    required this.confidenceScore,
    required this.status,
    required this.analysisDate,
    this.detectedDamage = const [],
    this.isCriticalSafetyRisk = false,
    this.safetyWarning = '',
    this.recommendations = const [],
    this.disclaimer = '',
    this.modelVersion = '',
    this.qualityReason,
  });

  final String id;
  final String tyreId;
  final String imageUrl;
  final String treadObservation;
  final String treadCondition;
  final String wearPattern;
  final double confidenceScore;
  final String status;
  final DateTime analysisDate;
  final List<AiDamageFinding> detectedDamage;
  final bool isCriticalSafetyRisk;
  final String safetyWarning;
  final List<String> recommendations;
  final String disclaimer;
  final String modelVersion;
  final String? qualityReason;

  bool get isQualityRejected => status == 'rejected_quality';

  factory AiAnalysisResult.fromJson(Map<String, dynamic> json) {
    final rawDamage = json['detectedDamage'] as List<dynamic>? ?? const [];
    final rawRecs = json['recommendations'] as List<dynamic>? ?? const [];
    final quality = json['qualityMetrics'];

    return AiAnalysisResult(
      id: (json['id'] ?? json['_id'] ?? '') as String,
      tyreId: json['tyreId'] as String? ?? '',
      imageUrl: json['imageUrl'] as String? ?? '',
      treadObservation:
          json['treadObservation'] as String? ?? 'Unable to determine',
      treadCondition: json['treadCondition'] as String? ?? 'unknown',
      wearPattern: json['wearPattern'] as String? ?? 'unknown',
      confidenceScore: (json['confidenceScore'] as num?)?.toDouble() ?? 0.0,
      status: json['status'] as String? ?? 'completed',
      isCriticalSafetyRisk: json['isCriticalSafetyRisk'] as bool? ?? false,
      safetyWarning: json['safetyWarning'] as String? ?? '',
      disclaimer: json['disclaimer'] as String? ??
          'AI analysis is an assistance feature only. Physical inspection is required.',
      modelVersion: json['modelVersion'] as String? ?? '',
      qualityReason: quality is Map<String, dynamic>
          ? quality['reason'] as String?
          : null,
      recommendations: rawRecs.map((e) => e.toString()).toList(),
      detectedDamage: rawDamage
          .whereType<Map<String, dynamic>>()
          .map(AiDamageFinding.fromJson)
          .toList(),
      analysisDate: json['analysisDate'] is String
          ? (DateTime.tryParse(json['analysisDate'] as String) ??
              DateTime.now())
          : DateTime.now(),
    );
  }
}
