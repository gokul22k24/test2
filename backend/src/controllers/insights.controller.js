import * as tripCheckService from '../services/tripCheck.service.js';
import * as analyticsService from '../services/analytics.service.js';
import { Alert } from '../models/alert.model.js';
import { Tyre } from '../models/tyre.model.js';
import { User } from '../models/user.model.js';
import { Vehicle } from '../models/vehicle.model.js';
import { sendSuccess } from '../utils/apiResponse.js';
import { asyncHandler } from '../utils/asyncHandler.js';

export const runTripCheck = asyncHandler(async (req, res) => {
  const result = await tripCheckService.evaluateTripCheck(
    req.user.id,
    req.params.vehicleId,
    req.body,
  );
  sendSuccess(res, result, { statusCode: 201 });
});

export const listTripChecks = asyncHandler(async (req, res) => {
  const results = await tripCheckService.listTripChecks(
    req.user.id,
    req.params.vehicleId,
  );
  sendSuccess(res, results);
});

export const getVehicleAnalytics = asyncHandler(async (req, res) => {
  const stats = await analyticsService.getVehicleAnalytics(
    req.user.id,
    req.params.vehicleId,
    req.query,
  );
  sendSuccess(res, stats);
});

export const getAdminStats = asyncHandler(async (_req, res) => {
  const [users, vehicles, activeTyres, activeAlerts] = await Promise.all([
    User.countDocuments(),
    Vehicle.countDocuments({ isArchived: false }),
    Tyre.countDocuments({ status: 'active' }),
    Alert.countDocuments({ status: { $in: ['active', 'read'] } }),
  ]);
  sendSuccess(res, { users, vehicles, activeTyres, activeAlerts });
});
