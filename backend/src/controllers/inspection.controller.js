import * as inspectionService from '../services/inspection.service.js';
import { sendSuccess } from '../utils/apiResponse.js';
import { asyncHandler } from '../utils/asyncHandler.js';

export const getUploadSignature = asyncHandler(async (req, res) => {
  const params = await inspectionService.getSignedUploadParams(
    req.user.id,
    req.body.tyreId,
  );
  sendSuccess(res, params);
});

export const uploadMultipartInspection = asyncHandler(async (req, res) => {
  const inspection = await inspectionService.uploadAndAnalyzeMultipart(
    req.user.id,
    req.body.tyreId,
    req.file,
    {
      inspectionType: req.body.inspectionType,
      estimatedTreadMm: req.body.estimatedTreadMm
        ? Number(req.body.estimatedTreadMm)
        : undefined,
      odometerKm: req.body.odometerKm
        ? Number(req.body.odometerKm)
        : undefined,
    },
  );
  sendSuccess(res, inspection, {
    statusCode: 201,
    message: 'Inspection uploaded and analyzed.',
  });
});

export const analyzeInspection = asyncHandler(async (req, res) => {
  const inspection = await inspectionService.analyzeInspection(
    req.user.id,
    req.body,
  );
  sendSuccess(res, inspection, {
    statusCode: 201,
    message: 'Inspection saved.',
  });
});

export const getInspection = asyncHandler(async (req, res) => {
  const inspection = await inspectionService.getInspectionById(
    req.user.id,
    req.params.id,
  );
  sendSuccess(res, inspection);
});

export const listTyreInspections = asyncHandler(async (req, res) => {
  const { items, meta } = await inspectionService.listTyreInspections(
    req.user.id,
    req.params.tyreId,
    req.query,
  );
  sendSuccess(res, items, { meta });
});

export const listTyreAiAnalyses = asyncHandler(async (req, res) => {
  const { items, meta } = await inspectionService.listTyreAiAnalyses(
    req.user.id,
    req.params.tyreId,
    req.query,
  );
  sendSuccess(res, items, { meta });
});

export const listVehicleAiAnalyses = asyncHandler(async (req, res) => {
  const { items, meta } = await inspectionService.listVehicleAiAnalyses(
    req.user.id,
    req.params.vehicleId,
    req.query,
  );
  sendSuccess(res, items, { meta });
});

export const overrideInspection = asyncHandler(async (req, res) => {
  const inspection = await inspectionService.overrideInspectionDepth(
    req.user.id,
    req.params.id,
    req.body,
  );
  sendSuccess(res, inspection, { message: 'Manual tread override applied.' });
});

export const deleteInspection = asyncHandler(async (req, res) => {
  const result = await inspectionService.deleteInspection(
    req.user.id,
    req.params.id,
  );
  sendSuccess(res, result, { message: 'Inspection deleted.' });
});
