import { Router } from 'express';

import * as authController from '../controllers/auth.controller.js';
import { authenticate } from '../middleware/auth.middleware.js';
import { uploadRateLimiter } from '../middleware/rateLimit.middleware.js';
import { uploadSingleImage } from '../middleware/upload.middleware.js';
import { validate } from '../middleware/validate.middleware.js';
import {
  changePasswordSchema,
  registerDeviceSchema,
  updateProfileSchema,
} from '../validators/auth.validator.js';

const router = Router();

router.use(authenticate);

router.get('/me', authController.getCurrentUser);
router.patch(
  '/me',
  validate({ body: updateProfileSchema }),
  authController.updateProfile,
);
router.post(
  '/me/change-password',
  validate({ body: changePasswordSchema }),
  authController.changePassword,
);
router.post(
  '/me/avatar',
  uploadRateLimiter,
  ...uploadSingleImage,
  authController.uploadProfileAvatar,
);
router.delete('/me', authController.deleteAccount);
router.post(
  '/me/devices',
  validate({ body: registerDeviceSchema }),
  authController.registerDevice,
);
router.delete('/me/devices/:deviceId', authController.removeDevice);

export default router;
