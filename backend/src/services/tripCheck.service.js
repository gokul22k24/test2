import { AiAnalysis } from '../models/aiAnalysis.model.js';
import { Reminder } from '../models/reminder.model.js';
import { TripCheck } from '../models/tripCheck.model.js';
import { Tyre } from '../models/tyre.model.js';
import { Vehicle } from '../models/vehicle.model.js';
import { ApiError } from '../utils/apiError.js';

export const DEFAULT_TRIP_CHECKLIST = [
  { key: 'pressure_checked', label: 'Check all tyre pressure readings' },
  { key: 'damage_inspected', label: 'Inspect visible tyre damage' },
  { key: 'tread_reviewed', label: 'Review tread depth measurements' },
  { key: 'uneven_wear_checked', label: 'Check for uneven tyre wear' },
  { key: 'spare_checked', label: 'Verify spare tyre condition' },
  { key: 'rotation_checked', label: 'Check latest tyre rotation record' },
  { key: 'reminders_reviewed', label: 'Review maintenance reminders' },
  {
    key: 'pro_inspection_checked',
    label: 'Confirm whether any tyre requires professional inspection',
  },
];

export async function evaluateTripCheck(
  userId,
  vehicleId,
  { plannedDistanceKm, loadMode = 'normal', checklist, notes = '' },
) {
  const vehicle = await Vehicle.findOne({ _id: vehicleId, userId }).lean();
  if (!vehicle) throw ApiError.notFound('Vehicle not found.');

  const [tyres, reminders, recentAi] = await Promise.all([
    Tyre.find({ vehicleId, status: 'active' }).lean(),
    Reminder.find({ vehicleId, userId, status: { $ne: 'completed' } }).lean(),
    AiAnalysis.find({ vehicleId, userId, isCriticalSafetyRisk: true })
      .sort({ analysisDate: -1 })
      .limit(5)
      .lean(),
  ]);

  const warnings = [];
  const loadBonusPsi = loadMode === 'heavy' ? 2 : 0;
  const byPos = new Map(tyres.map((t) => [t.position, t]));
  let hasUnknownCondition = tyres.length < 4;

  if (tyres.length < 4) {
    warnings.push({
      position: 'VEHICLE',
      code: 'INCOMPLETE_TYRE_PROFILE',
      severity: 'warning',
      message: `Only ${tyres.length} active tyres registered. Unknown wheel conditions cannot be verified.`,
      recommendation: 'Register all active tyres and inspect them physically.',
    });
  }

  for (const tyre of tyres) {
    if (tyre.position === 'SPARE') {
      if (!tyre.lastPressurePsi || tyre.lastPressurePsi <= 0) {
        hasUnknownCondition = true;
        warnings.push({
          tyreId: String(tyre._id),
          position: 'SPARE',
          code: 'UNKNOWN_SPARE_PRESSURE',
          severity: 'warning',
          message: 'Spare tyre pressure has not been recorded.',
          recommendation: 'Verify spare tyre inflation and condition before departure.',
        });
      }
      continue;
    }

    const targetPsi = (tyre.targetPressurePsi || 33) + loadBonusPsi;
    if (!tyre.lastPressurePsi || tyre.lastPressurePsi <= 0) {
      hasUnknownCondition = true;
      warnings.push({
        tyreId: String(tyre._id),
        position: tyre.position,
        code: 'UNKNOWN_PRESSURE',
        severity: 'warning',
        message: `${tyre.position} pressure has not been recorded.`,
        recommendation: `Measure ${tyre.position} pressure with a gauge and inflate to ${targetPsi} PSI.`,
      });
    } else {
      const diffPct = ((tyre.lastPressurePsi - targetPsi) / targetPsi) * 100;
      if (diffPct <= -20) {
        warnings.push({
          tyreId: String(tyre._id),
          position: tyre.position,
          code: 'CRITICAL_LOW_PRESSURE',
          severity: 'critical',
          message: `${tyre.position} is critically low (${tyre.lastPressurePsi} PSI vs ${targetPsi} PSI target).`,
          recommendation: `Inflate ${tyre.position} to ${targetPsi} PSI before departure.`,
        });
      } else if (diffPct <= -10) {
        warnings.push({
          tyreId: String(tyre._id),
          position: tyre.position,
          code: 'LOW_PRESSURE',
          severity: 'warning',
          message: `${tyre.position} is under-inflated (${tyre.lastPressurePsi} PSI vs ${targetPsi} PSI).`,
          recommendation: `Top up ${tyre.position} to ${targetPsi} PSI for ${loadMode} load.`,
        });
      }
    }

    if (tyre.currentTreadMm === undefined || tyre.currentTreadMm === null) {
      hasUnknownCondition = true;
      warnings.push({
        tyreId: String(tyre._id),
        position: tyre.position,
        code: 'UNKNOWN_TREAD',
        severity: 'warning',
        message: `${tyre.position} tread depth has not been measured.`,
        recommendation: 'Measure tread depth manually with a depth gauge.',
      });
    } else if (tyre.currentTreadMm <= 1.6) {
      warnings.push({
        tyreId: String(tyre._id),
        position: tyre.position,
        code: 'CRITICAL_TREAD',
        severity: 'critical',
        message: `${tyre.position} tread is at legal minimum (${tyre.currentTreadMm.toFixed(1)} mm).`,
        recommendation: 'Replace this tyre before taking a long trip.',
      });
    } else if (tyre.currentTreadMm <= 3.0) {
      warnings.push({
        tyreId: String(tyre._id),
        position: tyre.position,
        code: 'LOW_TREAD',
        severity: 'warning',
        message: `${tyre.position} tread is low (${tyre.currentTreadMm.toFixed(1)} mm).`,
        recommendation: 'Drive cautiously on wet roads and schedule replacement.',
      });
    }

    if (
      tyre.estimatedRemainingKm > 0 &&
      plannedDistanceKm > tyre.estimatedRemainingKm
    ) {
      warnings.push({
        tyreId: String(tyre._id),
        position: tyre.position,
        code: 'INSUFFICIENT_REMAINING_LIFE',
        severity: 'warning',
        message: `${tyre.position} estimated life (${tyre.estimatedRemainingKm} km) is less than planned trip (${plannedDistanceKm} km).`,
        recommendation: 'Have this tyre inspected before departure.',
      });
    }
  }

  for (const [leftPos, rightPos, axle] of [
    ['FL', 'FR', 'Front'],
    ['RL', 'RR', 'Rear'],
  ]) {
    const left = byPos.get(leftPos);
    const right = byPos.get(rightPos);
    if (left?.lastPressurePsi && right?.lastPressurePsi) {
      const diff = Math.abs(left.lastPressurePsi - right.lastPressurePsi);
      if (diff >= 4) {
        warnings.push({
          position: `${leftPos}/${rightPos}`,
          code: 'AXLE_IMBALANCE',
          severity: 'warning',
          message: `${axle} axle pressure imbalance of ${diff.toFixed(1)} PSI.`,
          recommendation: 'Equalize left and right tyre pressures.',
        });
      }
    }
  }

  if (recentAi.length > 0) {
    warnings.push({
      position: 'VEHICLE',
      code: 'AI_DAMAGE_FLAGGED',
      severity: 'critical',
      message: `${recentAi.length} recent AI scan(s) flagged possible critical tyre damage.`,
      recommendation: 'Obtain a professional physical inspection before driving.',
    });
  }

  if (reminders.some((r) => r.status === 'overdue')) {
    warnings.push({
      position: 'VEHICLE',
      code: 'OVERDUE_MAINTENANCE',
      severity: 'warning',
      message: 'Vehicle has overdue rotation or alignment reminders.',
      recommendation: 'Review maintenance reminders prior to long-distance travel.',
    });
  }

  const normalizedChecklist =
    Array.isArray(checklist) && checklist.length > 0
      ? checklist
      : DEFAULT_TRIP_CHECKLIST.map((item) => ({
          ...item,
          completed: false,
        }));

  const pendingChecklistCount = normalizedChecklist.filter(
    (c) => !c.completed,
  ).length;
  if (pendingChecklistCount > 0) {
    hasUnknownCondition = true;
  }

  const hasCritical = warnings.some((w) => w.severity === 'critical');
  const hasWarning =
    warnings.some((w) => w.severity === 'warning') || hasUnknownCondition;
  const verdict = hasCritical ? 'unsafe' : hasWarning ? 'caution' : 'safe';

  return TripCheck.create({
    userId,
    vehicleId,
    plannedDistanceKm,
    loadMode,
    verdict,
    checklist: normalizedChecklist,
    notes,
    warnings,
  });
}

export async function listTripChecks(userId, vehicleId) {
  const vehicle = await Vehicle.findOne({ _id: vehicleId, userId }).lean();
  if (!vehicle) throw ApiError.notFound('Vehicle not found.');
  return TripCheck.find({ vehicleId, userId }).sort({ checkedAt: -1 }).limit(30);
}
