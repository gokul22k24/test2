import * as rotationService from '../services/rotation.service.js';
import { sendSuccess } from '../utils/apiResponse.js';
import { asyncHandler } from '../utils/asyncHandler.js';

export const getRotationSchedule = asyncHandler(async (req, res) => {
  const data = await rotationService.getRotationSchedule(
    req.user.id,
    req.params.vehicleId,
  );
  sendSuccess(res, data);
});

export const updateRotationConfig = asyncHandler(async (req, res) => {
  const data = await rotationService.updateRotationConfig(
    req.user.id,
    req.params.vehicleId,
    req.body,
  );
  sendSuccess(res, data, { message: 'Rotation preferences updated.' });
});

export const recordRotation = asyncHandler(async (req, res) => {
  const data = await rotationService.recordRotation(
    req.user.id,
    req.params.vehicleId,
    req.body,
  );
  sendSuccess(res, data, {
    statusCode: 201,
    message: 'Tyre rotation recorded and positions updated.',
  });
});
