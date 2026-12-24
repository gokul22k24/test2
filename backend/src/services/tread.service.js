import { Notification } from '../models/notification.model.js';
import { Reminder } from '../models/reminder.model.js';
import { TreadRecord } from '../models/treadRecord.model.js';
import { Tyre } from '../models/tyre.model.js';
import { ApiError } from '../utils/apiError.js';
import { buildPaginationMeta, parsePagination } from '../utils/pagination.js';
import { resolveAlertsByDedupKey, upsertAlert } from './alert.service.js';
import { refreshPredictionForTyre } from './replacement.service.js';

/**
 * Evaluates uneven tread wear when inner, center, and outer groove readings
 * are provided, plus wear percentage relative to configurable regional min.
 */
export function evaluateManualTreadMetrics({
  treadDepthMm,
  initialTreadMm = 8.0,
  regionalMinMm = 1.6,
  innerDepthMm,
  centerDepthMm,
  outerDepthMm,
}) {
  const usable = Math.max(0.1, initialTreadMm - regionalMinMm);
  const worn = Math.max(0, initialTreadMm - treadDepthMm);
  const wearPercentage = Number(
    Math.min(100, (worn / usable) * 100).toFixed(1),
  );

  let unevenWearDetected = false;
  let wearType = 'even';

  if (
    innerDepthMm !== undefined &&
    centerDepthMm !== undefined &&
    outerDepthMm !== undefined
  ) {
    const maxD = Math.max(innerDepthMm, centerDepthMm, outerDepthMm);
    const minD = Math.min(innerDepthMm, centerDepthMm, outerDepthMm);
    if (maxD - minD >= 1.5) {
      unevenWearDetected = true;
      if (centerDepthMm < innerDepthMm && centerDepthMm < outerDepthMm) {
        wearType = 'center_wear';
      } else if (centerDepthMm > innerDepthMm && centerDepthMm > outerDepthMm) {
        wearType = 'edge_wear';
      } else {
        wearType = 'one_sided';
      }
    }
  }

  return { wearPercentage, unevenWearDetected, wearType };
}

export async function createTreadRecord(userId, tyreId, payload) {
  const tyre = await Tyre.findOne({ _id: tyreId, userId });
  if (!tyre) throw ApiError.notFound('Tyre not found.');

  const regionalMinMm = payload.regionalMinMm ?? 1.6;
  const { wearPercentage, unevenWearDetected, wearType } =
    evaluateManualTreadMetrics({
      treadDepthMm: payload.treadDepthMm,
      initialTreadMm: tyre.initialTreadMm ?? 8.0,
      regionalMinMm,
      innerDepthMm: payload.innerDepthMm,
      centerDepthMm: payload.centerDepthMm,
      outerDepthMm: payload.outerDepthMm,
    });

  const inspectionDate = payload.inspectionDate
    ? new Date(payload.inspectionDate)
    : new Date();

  const record = await TreadRecord.create({
    userId,
    vehicleId: tyre.vehicleId,
    tyreId: tyre._id,
    treadDepthMm: payload.treadDepthMm,
    innerDepthMm: payload.innerDepthMm,
    centerDepthMm: payload.centerDepthMm,
    outerDepthMm: payload.outerDepthMm,
    unevenWearDetected,
    wearType,
    regionalMinMm,
    wearPercentage,
    inspectionDate,
    measurementMethod: 'manual_gauge',
    odometerKm: payload.odometerKm ?? 0,
    notes: payload.notes,
  });

  // Update physical tread snapshot on Tyre
  tyre.currentTreadMm = payload.treadDepthMm;
  tyre.lastCheckedAt = inspectionDate;
  const remainingMm = Math.max(0, payload.treadDepthMm - regionalMinMm);
  const wearRate = tyre.wearRateMmPer1000Km || 0.12;
  tyre.estimatedRemainingKm = Math.round((remainingMm / wearRate) * 1000);
  await tyre.save();

  const dedupKey = `tyre:${tyre._id}:TREAD`;
  if (payload.treadDepthMm <= regionalMinMm) {
    const title = `${tyre.position || 'Tyre'} tread at regional minimum`;
    const msg = `Measured ${payload.treadDepthMm.toFixed(1)} mm (≤ ${regionalMinMm.toFixed(1)} mm limit). Replace tyre.`;
    await upsertAlert({
      userId,
      vehicleId: tyre.vehicleId,
      tyreId: tyre._id,
      source: 'tread',
      code: 'CRITICAL_TREAD',
      severity: 'critical',
      title,
      message: msg,
      dedupKey,
    });
    await Notification.create({
      userId,
      vehicleId: tyre.vehicleId,
      tyreId: tyre._id,
      type: 'tread_alert',
      title,
      description: msg,
      severity: 'critical',
      actionRoute: `/tyres/${tyre._id}`,
    });
  } else if (payload.treadDepthMm <= regionalMinMm + 1.4) {
    await upsertAlert({
      userId,
      vehicleId: tyre.vehicleId,
      tyreId: tyre._id,
      source: 'tread',
      code: 'LOW_TREAD',
      severity: 'warning',
      title: `${tyre.position || 'Tyre'} approaching tread limit`,
      message: `Measured ${payload.treadDepthMm.toFixed(1)} mm. Plan replacement soon.`,
      dedupKey,
    });
    await Reminder.findOneAndUpdate(
      { vehicleId: tyre.vehicleId, tyreId: tyre._id, type: 'replacement' },
      {
        userId,
        title: `Replace ${tyre.position || ''} tyre (${payload.treadDepthMm.toFixed(1)} mm)`,
        status: 'due',
        dueDate: new Date(Date.now() + 14 * 24 * 60 * 60 * 1000),
      },
      { upsert: true },
    );
  } else {
    await resolveAlertsByDedupKey(dedupKey);
  }

  // Persist an updated replacement prediction snapshot whenever a manual tread reading is recorded.
  await refreshPredictionForTyre(userId, tyreId, regionalMinMm).catch(() => {});

  return record;
}

export async function listTyreTreadRecords(userId, tyreId, query = {}) {
  const tyre = await Tyre.findOne({ _id: tyreId, userId }).lean();
  if (!tyre) throw ApiError.notFound('Tyre not found.');

  const { page, limit, skip } = parsePagination(query);
  const filter = { tyreId, userId };
  if (query.from || query.to) {
    filter.inspectionDate = {};
    if (query.from) filter.inspectionDate.$gte = new Date(query.from);
    if (query.to) filter.inspectionDate.$lte = new Date(query.to);
  }

  const [items, total] = await Promise.all([
    TreadRecord.find(filter)
      .sort({ inspectionDate: -1 })
      .skip(skip)
      .limit(limit),
    TreadRecord.countDocuments(filter),
  ]);

  return { items, meta: buildPaginationMeta({ page, limit, total }) };
}

export async function deleteTreadRecord(userId, recordId) {
  const deleted = await TreadRecord.findOneAndDelete({ _id: recordId, userId });
  if (!deleted) throw ApiError.notFound('Tread record not found.');
  return { id: String(deleted._id), deleted: true };
}
