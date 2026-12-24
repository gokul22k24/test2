import { MaintenanceLog } from '../models/maintenanceLog.model.js';
import { Notification } from '../models/notification.model.js';
import { Reminder } from '../models/reminder.model.js';
import { Tyre } from '../models/tyre.model.js';
import { Vehicle } from '../models/vehicle.model.js';
import { ApiError } from '../utils/apiError.js';
import { resolveAlertsByDedupKey } from './alert.service.js';
import { createMaintenanceLog } from './maintenance.service.js';

const PATTERN_MAPS = {
  forward_cross: {
    FL: 'RL',
    FR: 'RR',
    RL: 'FR',
    RR: 'FL',
  },
  rearward_cross: {
    RL: 'FL',
    RR: 'FR',
    FL: 'RR',
    FR: 'RL',
  },
  x_pattern: {
    FL: 'RR',
    FR: 'RL',
    RL: 'FR',
    RR: 'FL',
  },
  front_to_rear: {
    FL: 'RL',
    FR: 'RR',
    RL: 'FL',
    RR: 'FR',
  },
  side_to_side: {
    FL: 'FR',
    FR: 'FL',
    RL: 'RR',
    RR: 'RL',
  },
  five_tyre_cross: {
    FL: 'RL',
    FR: 'RR',
    RL: 'FR',
    RR: 'SPARE',
    SPARE: 'FL',
  },
};

const PATTERN_LABELS = {
  forward_cross: 'Forward Cross (Recommended for FWD)',
  rearward_cross: 'Rearward Cross (Recommended for RWD / 4WD)',
  x_pattern: 'X-Pattern (Recommended for AWD)',
  front_to_rear: 'Front-to-Rear (Directional Tyres)',
  side_to_side: 'Side-to-Side (Staggered Fitment)',
  five_tyre_cross: '5-Tyre Rotation (Includes Full-Size Spare)',
};

/**
 * Recommends a rotation pattern using vehicle drivetrain, fitment,
 * directional flag, and whether a non-compact spare tyre is installed.
 */
export function recommendRotationPattern(vehicle, tyres = []) {
  const preferred = vehicle.preferredRotationPattern;
  if (preferred && preferred !== 'auto' && PATTERN_MAPS[preferred]) {
    return {
      pattern: preferred,
      label: PATTERN_LABELS[preferred] || preferred,
      reason: 'Configured in vehicle rotation settings.',
      suggestedPositionMap: filterMapForInstalledTyres(
        PATTERN_MAPS[preferred],
        tyres,
      ),
    };
  }

  if (vehicle.directionalTyres) {
    return {
      pattern: 'front_to_rear',
      label: PATTERN_LABELS.front_to_rear,
      reason: 'Directional tyres must stay on the same side of the vehicle.',
      suggestedPositionMap: filterMapForInstalledTyres(
        PATTERN_MAPS.front_to_rear,
        tyres,
      ),
    };
  }

  if (vehicle.staggeredFitment) {
    return {
      pattern: 'side_to_side',
      label: PATTERN_LABELS.side_to_side,
      reason:
        'Staggered front/rear tyre sizes cannot be swapped front-to-back.',
      suggestedPositionMap: filterMapForInstalledTyres(
        PATTERN_MAPS.side_to_side,
        tyres,
      ),
    };
  }

  const spare = tyres.find((t) => t.position === 'SPARE');
  if (spare && spare.category !== 'spare_compact') {
    return {
      pattern: 'five_tyre_cross',
      label: PATTERN_LABELS.five_tyre_cross,
      reason: 'Full-size spare tyre is available for 5-tyre rotation.',
      suggestedPositionMap: filterMapForInstalledTyres(
        PATTERN_MAPS.five_tyre_cross,
        tyres,
      ),
    };
  }

  const drivetrain = vehicle.drivetrainType || 'fwd';
  if (drivetrain === 'rwd' || drivetrain === '4wd') {
    return {
      pattern: 'rearward_cross',
      label: PATTERN_LABELS.rearward_cross,
      reason: `${drivetrain.toUpperCase()} drivetrain wears rear drive tyres faster.`,
      suggestedPositionMap: filterMapForInstalledTyres(
        PATTERN_MAPS.rearward_cross,
        tyres,
      ),
    };
  }

  if (drivetrain === 'awd') {
    return {
      pattern: 'x_pattern',
      label: PATTERN_LABELS.x_pattern,
      reason: 'AWD drivetrain benefits from diagonal X-pattern wear balancing.',
      suggestedPositionMap: filterMapForInstalledTyres(
        PATTERN_MAPS.x_pattern,
        tyres,
      ),
    };
  }

  return {
    pattern: 'forward_cross',
    label: PATTERN_LABELS.forward_cross,
    reason: 'FWD drivetrain wears front drive/steer tyres faster.',
    suggestedPositionMap: filterMapForInstalledTyres(
      PATTERN_MAPS.forward_cross,
      tyres,
    ),
  };
}

function filterMapForInstalledTyres(baseMap, tyres) {
  if (!tyres || tyres.length === 0) return baseMap;
  const positions = new Set(tyres.map((t) => t.position).filter(Boolean));
  const filtered = {};
  for (const [from, to] of Object.entries(baseMap)) {
    if (positions.has(from) && positions.has(to)) {
      filtered[from] = to;
    }
  }
  return Object.keys(filtered).length > 0 ? filtered : baseMap;
}

export async function getRotationSchedule(userId, vehicleId) {
  const vehicle = await Vehicle.findOne({ _id: vehicleId, userId }).lean();
  if (!vehicle) throw ApiError.notFound('Vehicle not found.');

  const [tyres, history] = await Promise.all([
    Tyre.find({ vehicleId, status: 'active' }).lean(),
    MaintenanceLog.find({ vehicleId, userId, type: 'rotation' })
      .sort({ performedAt: -1 })
      .limit(20)
      .lean(),
  ]);

  const latestLog = history[0] || null;
  const lastRotationDate =
    latestLog?.performedAt ||
    tyres.find((t) => t.lastRotatedAt)?.lastRotatedAt ||
    null;
  const lastRotationKm =
    latestLog?.odometerKm ??
    tyres.find((t) => t.lastRotatedKm > 0)?.lastRotatedKm ??
    0;

  const intervalKm = vehicle.rotationIntervalKm || 10000;
  const intervalDays = vehicle.rotationIntervalDays || 180;
  const currentOdometerKm = vehicle.odometerKm || 0;
  const kmDrivenSinceRotation = Math.max(0, currentOdometerKm - lastRotationKm);
  const nextDueKm = lastRotationKm + intervalKm;
  const kmRemaining = Math.max(0, nextDueKm - currentOdometerKm);

  const baseDate = lastRotationDate
    ? new Date(lastRotationDate)
    : new Date(vehicle.createdAt || Date.now());
  const nextDueDate = new Date(
    baseDate.getTime() + intervalDays * 24 * 60 * 60 * 1000,
  );
  const now = new Date();
  const daysRemaining = Math.ceil(
    (nextDueDate.getTime() - now.getTime()) / (1000 * 60 * 60 * 24),
  );

  let status = 'on_track';
  if (kmDrivenSinceRotation >= intervalKm || daysRemaining <= 0) {
    status = 'overdue';
  } else if (kmRemaining <= 1000 || daysRemaining <= 14) {
    status = 'due_soon';
  }

  const recommendation = recommendRotationPattern(vehicle, tyres);

  return {
    vehicleId: String(vehicle._id),
    currentOdometerKm,
    lastRotationDate,
    lastRotationKm,
    kmDrivenSinceRotation,
    intervalKm,
    intervalDays,
    nextDueKm,
    kmRemaining,
    nextDueDate,
    daysRemaining,
    status,
    drivetrainType: vehicle.drivetrainType || 'fwd',
    directionalTyres: Boolean(vehicle.directionalTyres),
    staggeredFitment: Boolean(vehicle.staggeredFitment),
    preferredRotationPattern: vehicle.preferredRotationPattern || 'auto',
    recommendation,
    tyres: tyres.map((t) => ({
      id: String(t._id),
      position: t.position,
      brand: t.brand,
      model: t.model,
      currentTreadMm: t.currentTreadMm,
    })),
    history: history.map((h) => ({
      id: String(h._id),
      performedAt: h.performedAt,
      odometerKm: h.odometerKm,
      rotationPattern: h.rotationPattern || 'custom',
      positionMap: h.positionMap || {},
      serviceCenter: h.serviceCenter || '',
      cost: h.cost || 0,
      notes: h.notes || '',
    })),
  };
}

export async function updateRotationConfig(userId, vehicleId, payload) {
  const vehicle = await Vehicle.findOne({ _id: vehicleId, userId });
  if (!vehicle) throw ApiError.notFound('Vehicle not found.');

  const fields = [
    'rotationIntervalKm',
    'rotationIntervalDays',
    'drivetrainType',
    'directionalTyres',
    'staggeredFitment',
    'preferredRotationPattern',
  ];
  for (const field of fields) {
    if (payload[field] !== undefined) {
      vehicle[field] = payload[field];
    }
  }
  await vehicle.save();
  return getRotationSchedule(userId, vehicleId);
}

export async function recordRotation(userId, vehicleId, payload) {
  const log = await createMaintenanceLog(userId, vehicleId, {
    type: 'rotation',
    odometerKm: payload.odometerKm,
    performedAt: payload.performedAt,
    rotationPattern: payload.rotationPattern,
    positionMap: payload.positionMap,
    cost: payload.cost ?? 0,
    serviceCenter: payload.serviceCenter,
    notes: payload.notes,
  });

  const vehicle = await Vehicle.findById(vehicleId).lean();
  const intervalKm = vehicle?.rotationIntervalKm || 10000;
  const intervalDays = vehicle?.rotationIntervalDays || 180;
  const performedAt = new Date(log.performedAt);
  const nextDueDate = new Date(
    performedAt.getTime() + intervalDays * 24 * 60 * 60 * 1000,
  );

  await Reminder.create({
    userId,
    vehicleId,
    type: 'rotation',
    title: `Next tyre rotation for ${vehicle?.name || 'vehicle'}`,
    dueOdometerKm: log.odometerKm + intervalKm,
    dueDate: nextDueDate,
    status: 'upcoming',
  });

  await resolveAlertsByDedupKey(`vehicle:${vehicleId}:ROTATION_DUE`);

  await Notification.create({
    userId,
    vehicleId,
    type: 'rotation_due',
    title: 'Tyre rotation recorded',
    description: `Rotation logged at ${log.odometerKm} km. Next rotation due at ${log.odometerKm + intervalKm} km.`,
    severity: 'info',
    actionRoute: '/rotation',
  });

  return getRotationSchedule(userId, vehicleId);
}
