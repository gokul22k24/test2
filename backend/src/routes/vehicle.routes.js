import { Router } from 'express';

import * as alignmentController from '../controllers/alignment.controller.js';
import * as insightsController from '../controllers/insights.controller.js';
import * as inspectionController from '../controllers/inspection.controller.js';
import * as maintenanceController from '../controllers/maintenance.controller.js';
import * as pressureController from '../controllers/pressure.controller.js';
import * as replacementController from '../controllers/replacement.controller.js';
import * as rotationController from '../controllers/rotation.controller.js';
import * as tyreController from '../controllers/tyre.controller.js';
import * as vehicleController from '../controllers/vehicle.controller.js';
import { authenticate } from '../middleware/auth.middleware.js';
import { uploadRateLimiter } from '../middleware/rateLimit.middleware.js';
import { uploadSingleImage } from '../middleware/upload.middleware.js';
import { validate } from '../middleware/validate.middleware.js';
import {
  bulkPressureLogSchema,
  createMaintenanceSchema,
  createTripCheckSchema,
  recordAlignmentSchema,
  recordRotationSchema,
  rotationConfigSchema,
} from '../validators/telemetry.validator.js';
import {
  createTyreSchema,
  createVehicleSchema,
  updateVehicleSchema,
  vehicleIdParamSchema,
} from '../validators/vehicle.validator.js';

const router = Router();

router.use(authenticate);

router.get('/', vehicleController.listVehicles);
router.post(
  '/',
  validate({ body: createVehicleSchema }),
  vehicleController.createVehicle,
);
router.get(
  '/:vehicleId',
  validate({ params: vehicleIdParamSchema }),
  vehicleController.getVehicle,
);
router.patch(
  '/:vehicleId',
  validate({ params: vehicleIdParamSchema, body: updateVehicleSchema }),
  vehicleController.updateVehicle,
);
router.delete(
  '/:vehicleId',
  validate({ params: vehicleIdParamSchema }),
  vehicleController.deleteVehicle,
);
router.patch(
  '/:vehicleId/primary',
  validate({ params: vehicleIdParamSchema }),
  vehicleController.setPrimaryVehicle,
);
router.post(
  '/:vehicleId/image',
  uploadRateLimiter,
  validate({ params: vehicleIdParamSchema }),
  ...uploadSingleImage,
  vehicleController.uploadVehicleImage,
);

// Vehicle-scoped nested resources
router.get(
  '/:vehicleId/tyres',
  validate({ params: vehicleIdParamSchema }),
  tyreController.listVehicleTyres,
);
router.post(
  '/:vehicleId/tyres',
  validate({ params: vehicleIdParamSchema, body: createTyreSchema }),
  tyreController.createTyre,
);
router.post(
  '/:vehicleId/pressure-logs/bulk',
  validate({ params: vehicleIdParamSchema, body: bulkPressureLogSchema }),
  pressureController.logBulkPressure,
);
router.get(
  '/:vehicleId/pressure-logs',
  validate({ params: vehicleIdParamSchema }),
  pressureController.listVehiclePressureLogs,
);
router.get(
  '/:vehicleId/pressure-analytics',
  validate({ params: vehicleIdParamSchema }),
  pressureController.getVehiclePressureAnalytics,
);
router.get(
  '/:vehicleId/pressure-report',
  validate({ params: vehicleIdParamSchema }),
  pressureController.downloadPressureReport,
);
router.get(
  '/:vehicleId/ai-analyses',
  validate({ params: vehicleIdParamSchema }),
  inspectionController.listVehicleAiAnalyses,
);
router.get(
  '/:vehicleId/maintenance',
  validate({ params: vehicleIdParamSchema }),
  maintenanceController.listMaintenance,
);
router.post(
  '/:vehicleId/maintenance',
  validate({ params: vehicleIdParamSchema, body: createMaintenanceSchema }),
  maintenanceController.createMaintenance,
);
router.post(
  '/:vehicleId/trip-checks',
  validate({ params: vehicleIdParamSchema, body: createTripCheckSchema }),
  insightsController.runTripCheck,
);
router.get(
  '/:vehicleId/trip-checks',
  validate({ params: vehicleIdParamSchema }),
  insightsController.listTripChecks,
);
router.get(
  '/:vehicleId/analytics',
  validate({ params: vehicleIdParamSchema }),
  insightsController.getVehicleAnalytics,
);
router.get(
  '/:vehicleId/rotation',
  validate({ params: vehicleIdParamSchema }),
  rotationController.getRotationSchedule,
);
router.patch(
  '/:vehicleId/rotation/config',
  validate({ params: vehicleIdParamSchema, body: rotationConfigSchema }),
  rotationController.updateRotationConfig,
);
router.post(
  '/:vehicleId/rotation',
  validate({ params: vehicleIdParamSchema, body: recordRotationSchema }),
  rotationController.recordRotation,
);
router.get(
  '/:vehicleId/alignment',
  validate({ params: vehicleIdParamSchema }),
  alignmentController.getAlignmentOverview,
);
router.post(
  '/:vehicleId/alignment',
  validate({ params: vehicleIdParamSchema, body: recordAlignmentSchema }),
  alignmentController.recordAlignmentService,
);
router.get(
  '/:vehicleId/replacement-predictions',
  validate({ params: vehicleIdParamSchema }),
  replacementController.getVehicleReplacementPredictions,
);

export default router;
