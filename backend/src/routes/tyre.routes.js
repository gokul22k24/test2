import { Router } from 'express';

import * as inspectionController from '../controllers/inspection.controller.js';
import * as pressureController from '../controllers/pressure.controller.js';
import * as replacementController from '../controllers/replacement.controller.js';
import * as treadController from '../controllers/tread.controller.js';
import * as tyreController from '../controllers/tyre.controller.js';
import { authenticate } from '../middleware/auth.middleware.js';
import { validate } from '../middleware/validate.middleware.js';
import {
  createPressureLogSchema,
  createTreadRecordSchema,
} from '../validators/telemetry.validator.js';
import {
  retireTyreSchema,
  tyreIdParamSchema,
  updateTyreSchema,
} from '../validators/vehicle.validator.js';

const router = Router();

router.use(authenticate);

router.get(
  '/:tyreId',
  validate({ params: tyreIdParamSchema }),
  tyreController.getTyre,
);
router.patch(
  '/:tyreId',
  validate({ params: tyreIdParamSchema, body: updateTyreSchema }),
  tyreController.updateTyre,
);
router.post(
  '/:tyreId/retire',
  validate({ params: tyreIdParamSchema, body: retireTyreSchema }),
  tyreController.retireTyre,
);

router.post(
  '/:tyreId/pressure-logs',
  validate({ params: tyreIdParamSchema, body: createPressureLogSchema }),
  pressureController.logPressure,
);
router.get(
  '/:tyreId/pressure-logs',
  validate({ params: tyreIdParamSchema }),
  pressureController.listPressureLogs,
);
router.get(
  '/:tyreId/inspections',
  validate({ params: tyreIdParamSchema }),
  inspectionController.listTyreInspections,
);
router.get(
  '/:tyreId/ai-analyses',
  validate({ params: tyreIdParamSchema }),
  inspectionController.listTyreAiAnalyses,
);
router.post(
  '/:tyreId/tread-records',
  validate({ params: tyreIdParamSchema, body: createTreadRecordSchema }),
  treadController.createTreadRecord,
);
router.get(
  '/:tyreId/tread-records',
  validate({ params: tyreIdParamSchema }),
  treadController.listTreadRecords,
);
router.post(
  '/:tyreId/replacement-predictions/refresh',
  validate({ params: tyreIdParamSchema }),
  replacementController.refreshTyrePrediction,
);

export default router;
