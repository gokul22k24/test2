import { AiAnalysis } from '../models/aiAnalysis.model.js';
import { Notification } from '../models/notification.model.js';
import { Reminder } from '../models/reminder.model.js';
import { ReplacementPrediction } from '../models/replacementPrediction.model.js';
import { TreadRecord } from '../models/treadRecord.model.js';
import { Tyre } from '../models/tyre.model.js';
import { Vehicle } from '../models/vehicle.model.js';
import { ApiError } from '../utils/apiError.js';

export const REPLACEMENT_DISCLAIMER =
  'Replacement estimates carry uncertainty and never guarantee lifespan from mileage alone. Rubber aging, road hazards, alignment, and driving style all affect tyre life — confirm with a physical inspection.';

/**
 * Pure prediction calculator combining initial tread, current tread,
 * historical tread records, odometer distance, installation/manufactured age,
 * and AI damage/wear observations.
 */
export function computeTyreReplacementEstimate({
  tyre,
  vehicle,
  treadRecords = [],
  aiAnalyses = [],
  safetyThresholdMm = 1.6,
}) {
  const initialMm = tyre.initialTreadMm ?? 8.0;
  const currentMm = tyre.currentTreadMm ?? initialMm;
  const remainingUsableMm = Math.max(0, currentMm - safetyThresholdMm);

  const now = new Date();
  const installedAt = tyre.installedAt ? new Date(tyre.installedAt) : null;
  const manufacturedAt = tyre.manufacturedAt
    ? new Date(tyre.manufacturedAt)
    : null;
  const ageBase = manufacturedAt || installedAt;
  const tyreAgeYears = ageBase
    ? Number(
        ((now.getTime() - ageBase.getTime()) / (1000 * 60 * 60 * 24 * 365.25)).toFixed(
          1,
        ),
      )
    : null;

  // Build ordered tread data points with odometer readings
  const orderedRecords = [...treadRecords]
    .filter((r) => typeof r.treadDepthMm === 'number')
    .sort((a, b) => new Date(a.inspectionDate) - new Date(b.inspectionDate));

  let wearRateMmPer1000Km = null;
  let kmUsed = 0;

  if (orderedRecords.length >= 2) {
    const first = orderedRecords[0];
    const last = orderedRecords[orderedRecords.length - 1];
    const deltaKm = (last.odometerKm || 0) - (first.odometerKm || 0);
    const deltaMm = first.treadDepthMm - last.treadDepthMm;
    if (deltaKm >= 200 && deltaMm > 0) {
      wearRateMmPer1000Km = Number(((deltaMm / deltaKm) * 1000).toFixed(3));
      kmUsed = deltaKm;
    }
  }

  // Fallback to installation odometer if available
  if (
    wearRateMmPer1000Km === null &&
    vehicle?.odometerKm > (tyre.installedOdometerKm || 0) &&
    initialMm > currentMm
  ) {
    const deltaKm = vehicle.odometerKm - (tyre.installedOdometerKm || 0);
    const deltaMm = initialMm - currentMm;
    if (deltaKm >= 500 && deltaMm > 0) {
      wearRateMmPer1000Km = Number(((deltaMm / deltaKm) * 1000).toFixed(3));
      kmUsed = deltaKm;
    }
  }

  let estimatedRemainingKm = null;
  if (wearRateMmPer1000Km && wearRateMmPer1000Km > 0) {
    estimatedRemainingKm = Math.round(
      (remainingUsableMm / wearRateMmPer1000Km) * 1000,
    );
  } else if (tyre.estimatedRemainingKm > 0) {
    estimatedRemainingKm = tyre.estimatedRemainingKm;
  }

  // Estimate replacement date using observed km/day pace (default 35 km/day)
  let kmPerDay = 35;
  if (installedAt && vehicle?.odometerKm > (tyre.installedOdometerKm || 0)) {
    const daysOwned = Math.max(
      14,
      (now.getTime() - installedAt.getTime()) / (1000 * 60 * 60 * 24),
    );
    const observed =
      (vehicle.odometerKm - (tyre.installedOdometerKm || 0)) / daysOwned;
    if (observed >= 5 && observed <= 400) kmPerDay = observed;
  }

  let estimatedReplacementDate = null;
  if (estimatedRemainingKm !== null) {
    const daysLeft = Math.max(0, Math.round(estimatedRemainingKm / kmPerDay));
    estimatedReplacementDate = new Date(
      now.getTime() + daysLeft * 24 * 60 * 60 * 1000,
    );
  }

  // Confidence / reliability indicator
  let confidenceScore = 0.35;
  let reliabilityLabel = 'low';
  if (orderedRecords.length >= 4 && kmUsed >= 1000) {
    confidenceScore = 0.85;
    reliabilityLabel = 'high';
  } else if (orderedRecords.length >= 2 || kmUsed >= 500) {
    confidenceScore = 0.62;
    reliabilityLabel = 'moderate';
  }

  const hasCriticalAiDamage = aiAnalyses.some((a) => a.isCriticalSafetyRisk);
  const hasUnevenWear = orderedRecords.some((r) => r.unevenWearDetected);

  let status = 'monitor';
  if (currentMm <= safetyThresholdMm || hasCriticalAiDamage) {
    status = 'critical';
  } else if (
    currentMm <= safetyThresholdMm + 0.8 ||
    (estimatedRemainingKm !== null && estimatedRemainingKm <= 2500) ||
    (tyreAgeYears !== null && tyreAgeYears >= 6)
  ) {
    status = 'replace_soon';
  } else if (
    currentMm <= safetyThresholdMm + 1.5 ||
    (estimatedRemainingKm !== null && estimatedRemainingKm <= 6000) ||
    (tyreAgeYears !== null && tyreAgeYears >= 5)
  ) {
    status = 'approaching';
  }

  const recommendations = [];
  if (hasCriticalAiDamage) {
    recommendations.push(
      'AI scan flagged possible serious damage. Replace or inspect physically before relying on tread life.',
    );
  }
  if (currentMm <= safetyThresholdMm) {
    recommendations.push(
      `Tread (${currentMm.toFixed(1)} mm) is at/below the ${safetyThresholdMm.toFixed(1)} mm safety limit. Replace immediately.`,
    );
  } else if (status === 'replace_soon') {
    recommendations.push(
      'Plan tyre replacement soon and inspect wet-weather braking performance.',
    );
  }
  if (hasUnevenWear) {
    recommendations.push(
      'Uneven wear detected in manual tread checks; schedule wheel alignment and rotation.',
    );
  }
  if (tyreAgeYears !== null && tyreAgeYears >= 5) {
    recommendations.push(
      `Tyre is ~${tyreAgeYears} years old. Rubber compounds harden with age even if tread remains.`,
    );
  }
  if (orderedRecords.length < 2) {
    recommendations.push(
      'Log at least 2 dated manual tread readings to improve wear-rate prediction reliability.',
    );
  }

  return {
    tyreId: String(tyre._id),
    position: tyre.position,
    brand: tyre.brand,
    model: tyre.model,
    initialTreadMm: initialMm,
    currentTreadMm: currentMm,
    safetyThresholdMm,
    remainingUsableMm: Number(remainingUsableMm.toFixed(2)),
    tyreAgeYears,
    treadDataPoints: orderedRecords.length,
    wearRateMmPer1000Km,
    estimatedRemainingKm,
    estimatedReplacementDate,
    confidenceScore,
    reliabilityLabel,
    status,
    recommendations,
    disclaimer: REPLACEMENT_DISCLAIMER,
  };
}

export async function refreshPredictionForTyre(
  userId,
  tyreId,
  safetyThresholdMm = 1.6,
) {
  const tyre = await Tyre.findOne({ _id: tyreId, userId }).lean();
  if (!tyre) throw ApiError.notFound('Tyre not found.');

  const [vehicle, treadRecords, aiAnalyses] = await Promise.all([
    Vehicle.findById(tyre.vehicleId).lean(),
    TreadRecord.find({ tyreId, userId }).sort({ inspectionDate: 1 }).lean(),
    AiAnalysis.find({ tyreId, userId }).sort({ analysisDate: -1 }).limit(5).lean(),
  ]);

  const estimate = computeTyreReplacementEstimate({
    tyre,
    vehicle,
    treadRecords,
    aiAnalyses,
    safetyThresholdMm,
  });

  const saved = await ReplacementPrediction.create({
    userId,
    vehicleId: tyre.vehicleId,
    tyreId,
    initialTreadMm: estimate.initialTreadMm,
    currentTreadMm: estimate.currentTreadMm,
    safetyThresholdMm: estimate.safetyThresholdMm,
    treadDataPoints: estimate.treadDataPoints,
    wearRateMmPer1000Km: estimate.wearRateMmPer1000Km,
    estimatedRemainingKm: estimate.estimatedRemainingKm,
    estimatedReplacementDate: estimate.estimatedReplacementDate,
    confidenceScore: estimate.confidenceScore,
    reliabilityLabel: estimate.reliabilityLabel,
    status: estimate.status,
    recommendations: estimate.recommendations,
    disclaimer: estimate.disclaimer,
  });

  if (estimate.status === 'replace_soon' || estimate.status === 'critical') {
    await Reminder.findOneAndUpdate(
      { vehicleId: tyre.vehicleId, tyreId, type: 'replacement' },
      {
        userId,
        title: `Plan replacement for ${tyre.position} (${tyre.brand})`,
        dueDate: estimate.estimatedReplacementDate || new Date(),
        status: estimate.status === 'critical' ? 'overdue' : 'due_soon',
      },
      { upsert: true },
    );

    const existingRecent = await Notification.findOne({
      userId,
      tyreId,
      type: 'replacement_due',
      timestamp: { $gte: new Date(Date.now() - 24 * 60 * 60 * 1000) },
    }).lean();
    if (!existingRecent) {
      await Notification.create({
        userId,
        vehicleId: tyre.vehicleId,
        tyreId,
        type: 'replacement_due',
        title: `${tyre.position} tyre approaching replacement`,
        description:
          estimate.estimatedRemainingKm !== null
            ? `Estimated ~${estimate.estimatedRemainingKm} km remaining (${estimate.reliabilityLabel} confidence).`
            : `Current tread ${estimate.currentTreadMm.toFixed(1)} mm requires inspection.`,
        severity: estimate.status === 'critical' ? 'critical' : 'warning',
        actionRoute: '/replacement',
      });
    }
  }

  return { estimate, saved };
}

export async function getVehicleReplacementPredictions(
  userId,
  vehicleId,
  query = {},
) {
  const vehicle = await Vehicle.findOne({ _id: vehicleId, userId }).lean();
  if (!vehicle) throw ApiError.notFound('Vehicle not found.');

  const safetyThresholdMm = Number(query.safetyThresholdMm) || 1.6;
  const tyres = await Tyre.find({ vehicleId, status: 'active' }).lean();

  const predictions = [];
  for (const tyre of tyres) {
    const [treadRecords, aiAnalyses, history] = await Promise.all([
      TreadRecord.find({ tyreId: tyre._id, userId })
        .sort({ inspectionDate: 1 })
        .lean(),
      AiAnalysis.find({ tyreId: tyre._id, userId })
        .sort({ analysisDate: -1 })
        .limit(5)
        .lean(),
      ReplacementPrediction.find({ tyreId: tyre._id, userId })
        .sort({ predictedAt: -1 })
        .limit(10)
        .lean(),
    ]);

    const estimate = computeTyreReplacementEstimate({
      tyre,
      vehicle,
      treadRecords,
      aiAnalyses,
      safetyThresholdMm,
    });
    predictions.push({
      ...estimate,
      history: history.map((h) => ({
        id: String(h._id),
        estimatedRemainingKm: h.estimatedRemainingKm,
        estimatedReplacementDate: h.estimatedReplacementDate,
        confidenceScore: h.confidenceScore,
        status: h.status,
        predictedAt: h.predictedAt,
      })),
    });
  }

  return {
    vehicleId: String(vehicle._id),
    safetyThresholdMm,
    disclaimer: REPLACEMENT_DISCLAIMER,
    predictions,
  };
}
