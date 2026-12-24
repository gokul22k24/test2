import { Notification } from '../models/notification.model.js';
import { PressureLog } from '../models/pressureLog.model.js';
import { Tyre } from '../models/tyre.model.js';
import { Vehicle } from '../models/vehicle.model.js';
import { ApiError } from '../utils/apiError.js';
import { buildPaginationMeta, parsePagination } from '../utils/pagination.js';
import { resolveAlertsByDedupKey, upsertAlert } from './alert.service.js';

const PSI_PER_BAR = 14.5037738;
const PSI_PER_KPA = 0.1450377;

export function toCanonicalPsi(value, unit = 'PSI') {
  if (unit === 'bar') return Number((value * PSI_PER_BAR).toFixed(2));
  if (unit === 'kPa') return Number((value * PSI_PER_KPA).toFixed(2));
  return Number(value.toFixed(2));
}

function evaluatePressureStatus(pressurePsi, targetPsi) {
  const deviationPct =
    targetPsi > 0 ? ((pressurePsi - targetPsi) / targetPsi) * 100 : 0;

  if (deviationPct <= -20 || deviationPct >= 25) {
    return { status: 'critical', deviationPct: Number(deviationPct.toFixed(1)) };
  }
  if (deviationPct <= -10 || deviationPct >= 15) {
    return { status: 'caution', deviationPct: Number(deviationPct.toFixed(1)) };
  }
  return { status: 'safe', deviationPct: Number(deviationPct.toFixed(1)) };
}

export async function logPressure(userId, tyreId, payload) {
  const tyre = await Tyre.findOne({ _id: tyreId, userId });
  if (!tyre) throw ApiError.notFound('Tyre not found.');

  const vehicle = await Vehicle.findOne({ _id: tyre.vehicleId, userId });
  if (!vehicle) throw ApiError.notFound('Vehicle not found.');

  const measurementUnit = payload.measurementUnit || 'PSI';
  const rawValue = payload.pressureValue ?? payload.pressurePsi;
  const pressurePsi =
    payload.pressurePsi !== undefined && measurementUnit === 'PSI'
      ? Number(payload.pressurePsi.toFixed(2))
      : toCanonicalPsi(rawValue, measurementUnit);

  const targetPsi = tyre.targetPressurePsi || vehicle.recommendedFrontPsi || 33;
  const { status, deviationPct } = evaluatePressureStatus(
    pressurePsi,
    targetPsi,
  );

  const log = await PressureLog.create({
    userId,
    vehicleId: vehicle._id,
    tyreId: tyre._id,
    pressurePsi,
    pressureValue: rawValue,
    measurementUnit,
    targetPsiSnapshot: targetPsi,
    deviationPct,
    odometerKm: payload.odometerKm ?? vehicle.odometerKm ?? 0,
    temperatureState: payload.temperatureState || 'cold',
    source: payload.source || 'manual',
    sensorId: payload.sensorId || '',
    status,
    note: payload.note,
    recordedAt: payload.recordedAt ? new Date(payload.recordedAt) : new Date(),
  });

  // Update tyre & vehicle snapshots
  tyre.lastPressurePsi = pressurePsi;
  tyre.lastCheckedAt = log.recordedAt;
  if ((payload.odometerKm ?? 0) > tyre.installedOdometerKm) {
    tyre.currentKm = Math.max(
      tyre.currentKm,
      payload.odometerKm - tyre.installedOdometerKm,
    );
  }
  await tyre.save();

  if ((payload.odometerKm ?? 0) > vehicle.odometerKm) {
    vehicle.odometerKm = payload.odometerKm;
    await vehicle.save();
  }

  // Generate or resolve pressure alerts + inbox notification
  const dedupKey = `tyre:${tyre._id}:PRESSURE`;
  if (status === 'critical' || status === 'caution') {
    const direction = deviationPct < 0 ? 'under-inflated' : 'over-inflated';
    const title = `${tyre.position || 'Tyre'} ${status === 'critical' ? 'Critical' : 'Warning'}: ${direction}`;
    const message = `Measured ${pressurePsi} PSI vs target ${targetPsi} PSI (${deviationPct}%).`;

    await upsertAlert({
      userId,
      vehicleId: vehicle._id,
      tyreId: tyre._id,
      source: 'pressure',
      code: deviationPct < 0 ? 'LOW_PRESSURE' : 'HIGH_PRESSURE',
      severity: status === 'critical' ? 'critical' : 'warning',
      title,
      message,
      dedupKey,
    });

    await Notification.create({
      userId,
      vehicleId: vehicle._id,
      tyreId: tyre._id,
      type: 'pressure_alert',
      title,
      description: message,
      severity: status === 'critical' ? 'critical' : 'warning',
      actionRoute: `/tyres/${tyre._id}`,
    });
  } else {
    await resolveAlertsByDedupKey(dedupKey);
  }

  return log;
}

export async function logBulkPressure(userId, vehicleId, payload) {
  const vehicle = await Vehicle.findOne({ _id: vehicleId, userId }).lean();
  if (!vehicle) throw ApiError.notFound('Vehicle not found.');

  const results = [];
  for (const entry of payload.entries) {
    const log = await logPressure(userId, entry.tyreId, {
      pressurePsi: entry.pressurePsi,
      odometerKm: payload.odometerKm,
      temperatureState: payload.temperatureState,
      note: entry.note,
    });
    results.push(log);
  }
  return results;
}

function buildDateFilter(query = {}) {
  if (!query.from && !query.to) return undefined;
  const range = {};
  if (query.from) range.$gte = new Date(query.from);
  if (query.to) range.$lte = new Date(query.to);
  return range;
}

export async function listPressureLogs(userId, tyreId, query = {}) {
  const tyre = await Tyre.findOne({ _id: tyreId, userId }).lean();
  if (!tyre) throw ApiError.notFound('Tyre not found.');

  const { page, limit, skip } = parsePagination(query);
  const filter = { tyreId, userId };
  const dateRange = buildDateFilter(query);
  if (dateRange) filter.recordedAt = dateRange;
  if (query.source) filter.source = query.source;

  const [items, total] = await Promise.all([
    PressureLog.find(filter).sort({ recordedAt: -1 }).skip(skip).limit(limit),
    PressureLog.countDocuments(filter),
  ]);

  return { items, meta: buildPaginationMeta({ page, limit, total }) };
}

export async function listVehiclePressureLogs(userId, vehicleId, query = {}) {
  const vehicle = await Vehicle.findOne({ _id: vehicleId, userId }).lean();
  if (!vehicle) throw ApiError.notFound('Vehicle not found.');

  const { page, limit, skip } = parsePagination(query);
  const filter = { vehicleId, userId };
  if (query.tyreId) filter.tyreId = query.tyreId;
  if (query.source) filter.source = query.source;
  const dateRange = buildDateFilter(query);
  if (dateRange) filter.recordedAt = dateRange;

  const [items, total] = await Promise.all([
    PressureLog.find(filter).sort({ recordedAt: -1 }).skip(skip).limit(limit),
    PressureLog.countDocuments(filter),
  ]);

  return { items, meta: buildPaginationMeta({ page, limit, total }) };
}

function bucketKeyForDate(date, period) {
  const d = new Date(date);
  if (period === 'monthly') {
    return `${d.getUTCFullYear()}-${String(d.getUTCMonth() + 1).padStart(2, '0')}`;
  }
  if (period === 'weekly') {
    const day = d.getUTCDay();
    const diff = d.getUTCDate() - day + (day === 0 ? -6 : 1);
    const monday = new Date(Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), diff));
    return monday.toISOString().slice(0, 10);
  }
  return d.toISOString().slice(0, 10);
}

/**
 * Pure analytics helper computing grouped time-series, repeated pressure loss,
 * and unusual spike/drop variations.
 */
export function computePressureAnalytics(logs = [], period = 'daily') {
  if (logs.length === 0) {
    return {
      period,
      totalReadings: 0,
      averagePsi: 0,
      minPsi: 0,
      maxPsi: 0,
      repeatedPressureLoss: false,
      unusualVariations: [],
      series: [],
    };
  }

  const ordered = [...logs].sort(
    (a, b) => new Date(a.recordedAt) - new Date(b.recordedAt),
  );

  const buckets = new Map();
  let sumPsi = 0;
  let minPsi = Infinity;
  let maxPsi = -Infinity;
  let lowCount = 0;
  let consecutiveDrops = 0;
  let maxConsecutiveDrops = 0;
  const unusualVariations = [];

  for (let i = 0; i < ordered.length; i++) {
    const item = ordered[i];
    const psi = item.pressurePsi;
    sumPsi += psi;
    if (psi < minPsi) minPsi = psi;
    if (psi > maxPsi) maxPsi = psi;
    if (item.deviationPct <= -10) lowCount += 1;

    if (i > 0) {
      const prev = ordered[i - 1];
      const delta = Number((psi - prev.pressurePsi).toFixed(1));
      if (delta <= -1.0) {
        consecutiveDrops += 1;
        if (consecutiveDrops > maxConsecutiveDrops) {
          maxConsecutiveDrops = consecutiveDrops;
        }
      } else {
        consecutiveDrops = 0;
      }
      if (Math.abs(delta) >= 5.0) {
        unusualVariations.push({
          recordedAt: item.recordedAt,
          deltaPsi: delta,
          fromPsi: prev.pressurePsi,
          toPsi: psi,
        });
      }
    }

    const key = bucketKeyForDate(item.recordedAt, period);
    if (!buckets.has(key)) {
      buckets.set(key, {
        bucket: key,
        count: 0,
        sumPsi: 0,
        minPsi: psi,
        maxPsi: psi,
        targetPsi: item.targetPsiSnapshot,
      });
    }
    const b = buckets.get(key);
    b.count += 1;
    b.sumPsi += psi;
    if (psi < b.minPsi) b.minPsi = psi;
    if (psi > b.maxPsi) b.maxPsi = psi;
  }

  const series = Array.from(buckets.values()).map((b) => ({
    bucket: b.bucket,
    avgPsi: Number((b.sumPsi / b.count).toFixed(1)),
    minPsi: b.minPsi,
    maxPsi: b.maxPsi,
    targetPsi: b.targetPsi,
    count: b.count,
  }));

  return {
    period,
    totalReadings: ordered.length,
    averagePsi: Number((sumPsi / ordered.length).toFixed(1)),
    minPsi,
    maxPsi,
    repeatedPressureLoss: maxConsecutiveDrops >= 2 || lowCount >= 2,
    unusualVariations,
    series,
  };
}

export async function getVehiclePressureAnalytics(userId, vehicleId, query = {}) {
  const vehicle = await Vehicle.findOne({ _id: vehicleId, userId }).lean();
  if (!vehicle) throw ApiError.notFound('Vehicle not found.');

  const filter = { vehicleId, userId };
  if (query.tyreId) filter.tyreId = query.tyreId;
  const dateRange = buildDateFilter(query);
  if (dateRange) filter.recordedAt = dateRange;

  const period = ['daily', 'weekly', 'monthly'].includes(query.period)
    ? query.period
    : 'daily';

  const logs = await PressureLog.find(filter).sort({ recordedAt: 1 }).lean();
  return computePressureAnalytics(logs, period);
}

export async function generatePressureCsvReport(userId, vehicleId, query = {}) {
  const vehicle = await Vehicle.findOne({ _id: vehicleId, userId }).lean();
  if (!vehicle) throw ApiError.notFound('Vehicle not found.');

  const filter = { vehicleId, userId };
  if (query.tyreId) filter.tyreId = query.tyreId;
  const dateRange = buildDateFilter(query);
  if (dateRange) filter.recordedAt = dateRange;

  const [logs, tyres] = await Promise.all([
    PressureLog.find(filter).sort({ recordedAt: -1 }).limit(1000).lean(),
    Tyre.find({ vehicleId, userId }).select('_id position brand').lean(),
  ]);

  const tyreMap = new Map(tyres.map((t) => [String(t._id), t]));
  const header =
    'DateTime,Vehicle,Position,PressurePSI,RawValue,Unit,TargetPSI,DeviationPct,Status,Source,TempState,OdometerKm,Note';

  const rows = logs.map((l) => {
    const t = tyreMap.get(String(l.tyreId));
    const safeNote = (l.note || '').replace(/"/g, '""');
    return [
      new Date(l.recordedAt).toISOString(),
      `"${vehicle.name}"`,
      t?.position || 'RETIRED',
      l.pressurePsi,
      l.pressureValue ?? l.pressurePsi,
      l.measurementUnit || 'PSI',
      l.targetPsiSnapshot,
      l.deviationPct,
      l.status,
      l.source || 'manual',
      l.temperatureState,
      l.odometerKm,
      `"${safeNote}"`,
    ].join(',');
  });

  return [header, ...rows].join('\n');
}

export async function deletePressureLog(userId, logId) {
  const deleted = await PressureLog.findOneAndDelete({ _id: logId, userId });
  if (!deleted) throw ApiError.notFound('Pressure log not found.');
  return { id: String(deleted._id), deleted: true };
}
