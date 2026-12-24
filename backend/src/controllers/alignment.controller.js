import * as alignmentService from '../services/alignment.service.js';
import { sendSuccess } from '../utils/apiResponse.js';
import { asyncHandler } from '../utils/asyncHandler.js';

export const getAlignmentOverview = asyncHandler(async (req, res) => {
  const data = await alignmentService.getAlignmentOverview(
    req.user.id,
    req.params.vehicleId,
  );
  sendSuccess(res, data);
});

export const recordAlignmentService = asyncHandler(async (req, res) => {
  const data = await alignmentService.recordAlignmentService(
    req.user.id,
    req.params.vehicleId,
    req.body,
  );
  sendSuccess(res, data, {
    statusCode: 201,
    message: 'Alignment/balancing service recorded.',
  });
});
