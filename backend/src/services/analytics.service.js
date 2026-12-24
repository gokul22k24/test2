import { MaintenanceLog } from '../models/maintenanceLog.model.js';
import { PressureLog } from '../models/pressureLog.model.js';
import { Reminder } from '../models/reminder.model.js';
import { TreadRecord } from '../models/treadRecord.model.js';
import { Tyre } from '../models/tyre.model.js';
import { Vehicle } from '../models/vehicle.model.js';
import { ApiError } from '../utils/apiError.js';

function bucketKey(date, period) {
  const d = new Date(date);
  if (period === 'yearly') return String(d.getUTCFullYear());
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

export async function getVehicleAnalytics(userId, vehicleId, query = {}) {
  const vehicle = await Vehicle.findOne({ _id: vehicleId, userId }).lean();
  if (!vehicle) throw ApiError.notFound('Vehicle not found.');

  const period = ['daily', 'weekly', 'monthly', 'yearly'].includes(query.period)
    ? query.period
    : 'monthly';

  const dateFilter = {};
  if (query.from) dateFilter.$gte = new Date(query.from);
  if (query.to) dateFilter.$lte = new Date(query.to);
  const hasDateFilter = Object.keys(dateFilter).length > 0;

  const [tyres, maintenanceLogs, pressureLogs, treadRecords, reminders] =
    await Promise.all([
      Tyre.find({ vehicleId, status: 'active' }).lean(),
      MaintenanceLog.find({
        vehicleId,
        userId,
        ...(hasDateFilter ? { performedAt: dateFilter } : {}),
      })
        .sort({ performedAt: 1 })
        .lean(),
      PressureLog.find({
        vehicleId,
        userId,
        ...(hasDateFilter ? { recordedAt: dateFilter } : {}),
      })
        .sort({ recordedAt: 1 })
        .lean(),
      TreadRecord.find({
        vehicleId,
        userId,
        ...(hasDateFilter ? { inspectionDate: dateFilter } : {}),
      })
        .sort({ inspectionDate: 1 })
        .lean(),
      Reminder.find({
        vehicleId,
        userId,
        status: { $ne: 'completed' },
      })
        .sort({ dueDate: 1 })
        .limit(10)
        .lean(),
    ]);

  const totalMaintenanceSpend = maintenanceLogs.reduce(
    (sum, item) => sum + (item.cost || 0),
    0,
  );
  const totalTyrePurchaseSpend = tyres.reduce(
    (sum, t) => sum + (t.purchaseCost || 0),
    0,
  );
  const completedRotationsCount = maintenanceLogs.filter(
    (m) => m.type === 'rotation',
  ).length;

  const avgTreadMm =
    tyres.length > 0
      ? Number(
          (
            tyres.reduce((sum, t) => sum + (t.currentTreadMm ?? 0), 0) /
            tyres.length
          ).toFixed(2),
        )
      : 0;

  const tyresWithPressure = tyres.filter((t) => (t.lastPressurePsi || 0) > 0);
  const averagePressurePsi =
    tyresWithPressure.length > 0
      ? Number(
          (
            tyresWithPressure.reduce((sum, t) => sum + t.lastPressurePsi, 0) /
            tyresWithPressure.length
          ).toFixed(1),
        )
      : 0;

  const minRemainingKm =
    tyres.length > 0
      ? Math.min(...tyres.map((t) => t.estimatedRemainingKm ?? 0))
      : 0;

  let penalties = 0;
  const tyreComparisons = tyres.map((tyre) => {
    let tyreScore = 100;
    if (tyre.currentTreadMm <= 1.6) {
      penalties += 30;
      tyreScore -= 45;
    } else if (tyre.currentTreadMm <= 3.0) {
      penalties += 12;
      tyreScore -= 20;
    }
    if (tyre.lastPressurePsi > 0 && tyre.targetPressurePsi > 0) {
      const diffPct =
        (Math.abs(tyre.lastPressurePsi - tyre.targetPressurePsi) /
          tyre.targetPressurePsi) *
        100;
      if (diffPct >= 20) {
        penalties += 25;
        tyreScore -= 35;
      } else if (diffPct >= 10) {
        penalties += 10;
        tyreScore -= 15;
      }
    }
    const initial = tyre.initialTreadMm || 8.0;
    const wearPct = Number(
      Math.min(
        100,
        Math.max(0, ((initial - (tyre.currentTreadMm ?? initial)) / (initial - 1.6)) * 100),
      ).toFixed(1),
    );
    return {
      tyreId: String(tyre._id),
      position: tyre.position,
      brand: tyre.brand,
      model: tyre.model,
      healthScore: Math.max(0, tyreScore),
      currentPressurePsi: tyre.lastPressurePsi || 0,
      targetPressurePsi: tyre.targetPressurePsi || 33,
      currentTreadMm: tyre.currentTreadMm ?? 0,
      wearPercentage: wearPct,
      estimatedRemainingKm: tyre.estimatedRemainingKm ?? 0,
    };
  });

  const healthScore = Math.max(0, 100 - penalties);

  // Pressure trend buckets
  const pressureBuckets = new Map();
  for (const p of pressureLogs) {
    const key = bucketKey(p.recordedAt, period);
    const b = pressureBuckets.get(key) || { bucket: key, sum: 0, count: 0 };
    b.sum += p.pressurePsi;
    b.count += 1;
    pressureBuckets.set(key, b);
  }
  const pressureTrend = Array.from(pressureBuckets.values()).map((b) => ({
    bucket: b.bucket,
    avgPsi: Number((b.sum / b.count).toFixed(1)),
    count: b.count,
  }));

  // Tread trend buckets
  const treadBuckets = new Map();
  for (const t of treadRecords) {
    const key = bucketKey(t.inspectionDate, period);
    const b = treadBuckets.get(key) || { bucket: key, sum: 0, count: 0 };
    b.sum += t.treadDepthMm;
    b.count += 1;
    treadBuckets.set(key, b);
  }
  const treadTrend = Array.from(treadBuckets.values()).map((b) => ({
    bucket: b.bucket,
    avgMm: Number((b.sum / b.count).toFixed(2)),
    count: b.count,
  }));

  // Expense by category for bar chart
  const categoryMap = new Map();
  for (const m of maintenanceLogs) {
    const cat = m.type;
    categoryMap.set(cat, (categoryMap.get(cat) || 0) + (m.cost || 0));
  }
  const expenseByCategory = Array.from(categoryMap.entries()).map(
    ([category, totalCost]) => ({ category, totalCost }),
  );

  return {
    vehicleId: String(vehicleId),
    period,
    healthScore,
    activeTyreCount: tyres.length,
    averageTreadMm: avgTreadMm,
    averagePressurePsi,
    minEstimatedRemainingKm: minRemainingKm,
    totalDistanceTravelledKm: vehicle.odometerKm || 0,
    totalMaintenanceSpend,
    totalTyrePurchaseSpend,
    totalSpend: totalMaintenanceSpend + totalTyrePurchaseSpend,
    completedRotationsCount,
    upcomingMaintenance: reminders.map((r) => ({
      id: String(r._id),
      type: r.type,
      title: r.title,
      dueDate: r.dueDate,
      dueOdometerKm: r.dueOdometerKm,
      status: r.status,
    })),
    tyreComparisons,
    pressureTrend,
    treadTrend,
    expenseByCategory,
  };
}
