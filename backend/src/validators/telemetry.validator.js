import { z } from 'zod';

const objectId = z.string().regex(/^[a-fA-F0-9]{24}$/, 'Invalid MongoDB ID.');

export const createPressureLogSchema = z
  .object({
    pressurePsi: z.number().min(1).max(150).optional(),
    pressureValue: z.number().min(0.1).max(1200).optional(),
    measurementUnit: z.enum(['PSI', 'bar', 'kPa']).default('PSI'),
    odometerKm: z.number().min(0).default(0),
    temperatureState: z.enum(['cold', 'warm']).default('cold'),
    source: z.enum(['manual', 'tpms_ble']).default('manual'),
    sensorId: z.string().trim().max(64).optional(),
    note: z.string().trim().max(300).optional(),
    recordedAt: z.string().datetime().optional(),
  })
  .refine(
    (d) => d.pressurePsi !== undefined || d.pressureValue !== undefined,
    { message: 'Provide either pressurePsi or pressureValue.' },
  );

export const createTreadRecordSchema = z.object({
  treadDepthMm: z.number().min(0).max(25),
  innerDepthMm: z.number().min(0).max(25).optional(),
  centerDepthMm: z.number().min(0).max(25).optional(),
  outerDepthMm: z.number().min(0).max(25).optional(),
  regionalMinMm: z.number().min(1.0).max(4.0).default(1.6),
  odometerKm: z.number().min(0).default(0),
  inspectionDate: z.string().datetime().optional(),
  notes: z.string().trim().max(400).optional(),
});

export const bulkPressureLogSchema = z.object({
  odometerKm: z.number().min(0),
  temperatureState: z.enum(['cold', 'warm']).default('cold'),
  entries: z
    .array(
      z.object({
        tyreId: objectId,
        pressurePsi: z.number().min(1).max(150),
        note: z.string().trim().max(300).optional(),
      }),
    )
    .min(1)
    .max(10),
});

export const uploadSignatureSchema = z.object({
  tyreId: objectId,
});

export const analyzeInspectionSchema = z.object({
  tyreId: objectId,
  publicId: z.string().trim().min(1),
  secureUrl: z.string().url(),
  width: z.number().int().positive().optional(),
  height: z.number().int().positive().optional(),
  inspectionType: z.enum(['tread', 'sidewall', 'damage']).default('tread'),
  estimatedTreadMm: z.number().min(0).max(20).optional(),
  odometerKm: z.number().min(0).optional(),
});

export const overrideInspectionSchema = z.object({
  depthMm: z.number().min(0).max(20),
  note: z.string().trim().max(300).optional(),
});

export const createMaintenanceSchema = z.object({
  type: z.enum([
    'rotation',
    'alignment',
    'balancing',
    'balance',
    'puncture_repair',
    'repair',
    'replacement',
    'pressure_inspection',
    'tread_inspection',
    'servicing',
  ]),
  tyreIds: z.array(objectId).default([]),
  positionMap: z
    .record(
      z.enum(['FL', 'FR', 'RL', 'RR', 'SPARE']),
      z.enum(['FL', 'FR', 'RL', 'RR', 'SPARE']),
    )
    .optional(),
  rotationPattern: z.string().trim().max(40).optional(),
  symptoms: z.array(z.string().trim().max(80)).default([]),
  unevenWearObserved: z.boolean().default(false),
  balancingDone: z.boolean().default(false),
  description: z.string().trim().max(300).optional(),
  odometerKm: z.number().min(0),
  performedAt: z.string().datetime().optional(),
  cost: z.number().min(0).default(0),
  currency: z.string().trim().max(5).default('INR'),
  serviceCenter: z.string().trim().max(100).optional(),
  notes: z.string().trim().max(500).optional(),
});

export const updateMaintenanceSchema = createMaintenanceSchema.partial();

export const rotationConfigSchema = z.object({
  rotationIntervalKm: z.number().min(1000).max(50000).optional(),
  rotationIntervalDays: z.number().min(30).max(730).optional(),
  drivetrainType: z.enum(['fwd', 'rwd', 'awd', '4wd', 'unknown']).optional(),
  directionalTyres: z.boolean().optional(),
  staggeredFitment: z.boolean().optional(),
  preferredRotationPattern: z
    .enum([
      'auto',
      'forward_cross',
      'rearward_cross',
      'x_pattern',
      'front_to_rear',
      'side_to_side',
      'five_tyre_cross',
    ])
    .optional(),
});

export const recordRotationSchema = z.object({
  odometerKm: z.number().min(0),
  performedAt: z.string().datetime().optional(),
  rotationPattern: z.string().trim().max(40).optional(),
  positionMap: z.record(z.string(), z.string()).optional(),
  cost: z.number().min(0).default(0),
  serviceCenter: z.string().trim().max(100).optional(),
  notes: z.string().trim().max(500).optional(),
});

export const recordAlignmentSchema = z.object({
  type: z.enum(['alignment', 'balancing', 'balance']).default('alignment'),
  odometerKm: z.number().min(0),
  performedAt: z.string().datetime().optional(),
  cost: z.number().min(0).default(0),
  serviceCenter: z.string().trim().max(100).optional(),
  symptoms: z.array(z.string().trim().max(80)).default([]),
  unevenWearObserved: z.boolean().default(false),
  balancingDone: z.boolean().default(false),
  notes: z.string().trim().max(500).optional(),
});

export const createTripCheckSchema = z.object({
  plannedDistanceKm: z.number().min(1).max(20000),
  loadMode: z.enum(['normal', 'heavy']).default('normal'),
  checklist: z
    .array(
      z.object({
        key: z.string().trim().min(1).max(60),
        label: z.string().trim().min(1).max(160),
        completed: z.boolean(),
      }),
    )
    .optional(),
  notes: z.string().trim().max(500).optional(),
});

export const snoozeReminderSchema = z.object({
  days: z.number().int().min(1).max(90).default(7),
});
