import * as maintenanceService from '../services/maintenance.service.js';
import { sendSuccess } from '../utils/apiResponse.js';
import { asyncHandler } from '../utils/asyncHandler.js';

export const listMaintenance = asyncHandler(async (req, res) => {
  const { items, meta } = await maintenanceService.listMaintenanceLogs(
    req.user.id,
    req.params.vehicleId,
    req.query,
  );
  sendSuccess(res, items, { meta });
});

export const createMaintenance = asyncHandler(async (req, res) => {
  const log = await maintenanceService.createMaintenanceLog(
    req.user.id,
    req.params.vehicleId,
    req.body,
  );
  sendSuccess(res, log, {
    statusCode: 201,
    message: 'Maintenance record saved.',
  });
});

export const updateMaintenance = asyncHandler(async (req, res) => {
  const log = await maintenanceService.updateMaintenanceLog(
    req.user.id,
    req.params.id,
    req.body,
  );
  sendSuccess(res, log, { message: 'Maintenance record updated.' });
});

export const deleteMaintenance = asyncHandler(async (req, res) => {
  const result = await maintenanceService.deleteMaintenanceLog(
    req.user.id,
    req.params.id,
  );
  sendSuccess(res, result, { message: 'Maintenance record deleted.' });
});

export const uploadMaintenanceReceipt = asyncHandler(async (req, res) => {
  const log = await maintenanceService.uploadMaintenanceReceipt(
    req.user.id,
    req.params.id,
    req.file,
  );
  sendSuccess(res, log, { message: 'Receipt uploaded.' });
});
