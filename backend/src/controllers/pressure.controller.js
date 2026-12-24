import * as pressureService from '../services/pressure.service.js';
import { sendSuccess } from '../utils/apiResponse.js';
import { asyncHandler } from '../utils/asyncHandler.js';

export const logPressure = asyncHandler(async (req, res) => {
  const log = await pressureService.logPressure(
    req.user.id,
    req.params.tyreId,
    req.body,
  );
  sendSuccess(res, log, { statusCode: 201, message: 'Pressure recorded.' });
});

export const logBulkPressure = asyncHandler(async (req, res) => {
  const logs = await pressureService.logBulkPressure(
    req.user.id,
    req.params.vehicleId,
    req.body,
  );
  sendSuccess(res, logs, {
    statusCode: 201,
    message: 'Bulk pressure check recorded.',
  });
});

export const listPressureLogs = asyncHandler(async (req, res) => {
  const { items, meta } = await pressureService.listPressureLogs(
    req.user.id,
    req.params.tyreId,
    req.query,
  );
  sendSuccess(res, items, { meta });
});

export const listVehiclePressureLogs = asyncHandler(async (req, res) => {
  const { items, meta } = await pressureService.listVehiclePressureLogs(
    req.user.id,
    req.params.vehicleId,
    req.query,
  );
  sendSuccess(res, items, { meta });
});

export const getVehiclePressureAnalytics = asyncHandler(async (req, res) => {
  const summary = await pressureService.getVehiclePressureAnalytics(
    req.user.id,
    req.params.vehicleId,
    req.query,
  );
  sendSuccess(res, summary);
});

export const downloadPressureReport = asyncHandler(async (req, res) => {
  const csv = await pressureService.generatePressureCsvReport(
    req.user.id,
    req.params.vehicleId,
    req.query,
  );
  res.setHeader('Content-Type', 'text/csv; charset=utf-8');
  res.setHeader(
    'Content-Disposition',
    `attachment; filename="tyretrack-pressure-${req.params.vehicleId}.csv"`,
  );
  res.status(200).send(csv);
});

export const deletePressureLog = asyncHandler(async (req, res) => {
  const result = await pressureService.deletePressureLog(
    req.user.id,
    req.params.id,
  );
  sendSuccess(res, result, { message: 'Pressure log deleted.' });
});
