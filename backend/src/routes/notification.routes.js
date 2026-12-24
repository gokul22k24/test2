import { Router } from 'express';

import * as notificationController from '../controllers/notification.controller.js';
import { authenticate } from '../middleware/auth.middleware.js';
import { validate } from '../middleware/validate.middleware.js';
import { idParamSchema } from '../validators/vehicle.validator.js';

const router = Router();

router.use(authenticate);

router.get('/', notificationController.listNotifications);
router.get('/unread-count', notificationController.getUnreadCount);
router.patch('/read-all', notificationController.markAllRead);
router.patch(
  '/:id/read',
  validate({ params: idParamSchema }),
  notificationController.markRead,
);
router.delete(
  '/:id',
  validate({ params: idParamSchema }),
  notificationController.deleteNotification,
);

export default router;
