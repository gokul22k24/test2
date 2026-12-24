import * as replacementService from '../services/replacement.service.js';
import { sendSuccess } from '../utils/apiResponse.js';
import { asyncHandler } from '../utils/asyncHandler.js';

export const getVehicleReplacementPredictions = asyncHandler(async (req, res) => {
  const data = await replacementService.getVehicleReplacementPredictions(
    req.user.id,
    req.params.vehicleId,
    req.query,
  );
  sendSuccess(res, data);
});

export const refreshTyrePrediction = asyncHandler(async (req, res) => {
  const threshold = Number(req.body?.safetyThresholdMm) || 1.6;
  const data = await replacementService.refreshPredictionForTyre(
    req.user.id,
    req.params.tyreId,
    threshold,
  );
  sendSuccess(res, data, {
    statusCode: 201,
    message: 'Replacement prediction updated.',
  });
});
