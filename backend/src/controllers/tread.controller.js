import * as treadService from '../services/tread.service.js';
import { sendSuccess } from '../utils/apiResponse.js';
import { asyncHandler } from '../utils/asyncHandler.js';

export const createTreadRecord = asyncHandler(async (req, res) => {
  const record = await treadService.createTreadRecord(
    req.user.id,
    req.params.tyreId,
    req.body,
  );
  sendSuccess(res, record, {
    statusCode: 201,
    message: 'Tread depth recorded.',
  });
});

export const listTreadRecords = asyncHandler(async (req, res) => {
  const { items, meta } = await treadService.listTyreTreadRecords(
    req.user.id,
    req.params.tyreId,
    req.query,
  );
  sendSuccess(res, items, { meta });
});

export const deleteTreadRecord = asyncHandler(async (req, res) => {
  const result = await treadService.deleteTreadRecord(
    req.user.id,
    req.params.id,
  );
  sendSuccess(res, result, { message: 'Tread record deleted.' });
});
