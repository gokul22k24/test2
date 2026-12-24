import { MaintenanceLog } from '../models/maintenanceLog.model.js';
import { Notification } from '../models/notification.model.js';
import { Reminder } from '../models/reminder.model.js';
import { Tyre } from '../models/tyre.model.js';
import { Vehicle } from '../models/vehicle.model.js';
import { ApiError } from '../utils/apiError.js';
import { createMaintenanceLog } from './maintenance.service.js';

export const ALIGNMENT_DISCLAIMER =
  'TyreTrack tracks alignment/balancing service records and driver-reported symptoms. A mobile phone camera cannot physically measure wheel alignment angles (camber, caster, toe).';

export async function getAlignmentOverview(userId, vehicleId) {
  const vehicle = await Vehicle.findOne({ _id: vehicleId, userId }).lean();
  if (!vehicle) throw ApiError.notFound('Vehicle not found.');

  const [history, tyres, reminders] = await Promise.all([
    MaintenanceLog.find({
      vehicleId,
      userId,
      type: { $in: ['alignment', 'balancing', 'balance'] },
    })
      .sort({ performedAt: -1 })
      .limit(30)
      .lean(),
    Tyre.find({ vehicleId, status: 'active' }).lean(),
    Reminder.find({
      vehicleId,
      userId,
      type: { $in: ['alignment', 'balance'] },
      status: { $ne: 'completed' },
    })
      .sort({ dueDate: 1 })
      .lean(),
  ]);

  const latestAlignment = history.find((h) => h.type === 'alignment') || null;
  const latestBalancing =
    history.find((h) => h.type === 'balancing' || h.type === 'balance') || null;

  const lastAlignmentDate =
    latestAlignment?.performedAt ||
    tyres.find((t) => t.lastAlignedAt)?.lastAlignedAt ||
    null;
  const lastAlignmentKm =
    latestAlignment?.odometerKm ??
    tyres.find((t) => t.lastAlignedKm > 0)?.lastAlignedKm ??
    0;

  const intervalKm = vehicle.alignmentIntervalKm || 20000;
  const intervalDays = vehicle.alignmentIntervalDays || 365;
  const currentOdometerKm = vehicle.odometerKm || 0;
  const kmSinceAlignment = Math.max(0, currentOdometerKm - lastAlignmentKm);
  const nextDueKm = lastAlignmentKm + intervalKm;

  const baseDate = lastAlignmentDate
    ? new Date(lastAlignmentDate)
    : new Date(vehicle.createdAt || Date.now());
  const nextDueDate = new Date(
    baseDate.getTime() + intervalDays * 24 * 60 * 60 * 1000,
  );
  const daysRemaining = Math.ceil(
    (nextDueDate.getTime() - Date.now()) / (1000 * 60 * 60 * 24),
  );

  let status = 'on_track';
  if (kmSinceAlignment >= intervalKm || daysRemaining <= 0) {
    status = 'overdue';
  } else if (nextDueKm - currentOdometerKm <= 1500 || daysRemaining <= 21) {
    status = 'due_soon';
  }

  return {
    vehicleId: String(vehicle._id),
    currentOdometerKm,
    lastAlignmentDate,
    lastAlignmentKm,
    lastBalancingDate: latestBalancing?.performedAt || null,
    lastBalancingKm: latestBalancing?.odometerKm ?? null,
    kmSinceAlignment,
    intervalKm,
    intervalDays,
    nextDueKm,
    nextDueDate,
    daysRemaining,
    status,
    disclaimer: ALIGNMENT_DISCLAIMER,
    upcomingReminders: reminders.map((r) => ({
      id: String(r._id),
      type: r.type,
      title: r.title,
      dueOdometerKm: r.dueOdometerKm,
      dueDate: r.dueDate,
      status: r.status,
    })),
    history: history.map((h) => ({
      id: String(h._id),
      type: h.type,
      performedAt: h.performedAt,
      odometerKm: h.odometerKm,
      serviceCenter: h.serviceCenter || '',
      cost: h.cost || 0,
      symptoms: h.symptoms || [],
      unevenWearObserved: Boolean(h.unevenWearObserved),
      balancingDone: Boolean(h.balancingDone),
      notes: h.notes || '',
    })),
  };
}

export async function recordAlignmentService(userId, vehicleId, payload) {
  const type =
    payload.type === 'balancing' || payload.type === 'balance'
      ? 'balancing'
      : 'alignment';

  const log = await createMaintenanceLog(userId, vehicleId, {
    type,
    odometerKm: payload.odometerKm,
    performedAt: payload.performedAt,
    cost: payload.cost ?? 0,
    serviceCenter: payload.serviceCenter,
    symptoms: payload.symptoms || [],
    unevenWearObserved: Boolean(payload.unevenWearObserved),
    balancingDone: Boolean(payload.balancingDone || type === 'balancing'),
    notes: payload.notes,
  });

  const vehicle = await Vehicle.findById(vehicleId).lean();
  const intervalKm = vehicle?.alignmentIntervalKm || 20000;
  const intervalDays = vehicle?.alignmentIntervalDays || 365;
  const performedAt = new Date(log.performedAt);
  const nextDueDate = new Date(
    performedAt.getTime() + intervalDays * 24 * 60 * 60 * 1000,
  );

  await Reminder.create({
    userId,
    vehicleId,
    type: 'alignment',
    title: `Next wheel alignment inspection for ${vehicle?.name || 'vehicle'}`,
    dueOdometerKm: log.odometerKm + intervalKm,
    dueDate: nextDueDate,
    status: 'upcoming',
  });

  await Notification.create({
    userId,
    vehicleId,
    type: 'alignment_due',
    title:
      type === 'balancing'
        ? 'Wheel balancing recorded'
        : 'Wheel alignment recorded',
    description: `${type === 'balancing' ? 'Balancing' : 'Alignment'} logged at ${log.odometerKm} km.`,
    severity: 'info',
    actionRoute: '/alignment',
  });

  return getAlignmentOverview(userId, vehicleId);
}
