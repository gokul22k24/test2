import { env } from '../config/env.js';
import { AiAnalysis } from '../models/aiAnalysis.model.js';
import { Notification } from '../models/notification.model.js';
import { TreadInspection } from '../models/treadInspection.model.js';
import { Tyre } from '../models/tyre.model.js';
import { ApiError } from '../utils/apiError.js';
import { buildPaginationMeta, parsePagination } from '../utils/pagination.js';
import { upsertAlert } from './alert.service.js';
import {
  buildUserTyreFolder,
  createUploadSignature,
  deleteImageAsset,
  uploadImageBuffer,
} from './cloudinary.service.js';

const AI_DISCLAIMER =
  'AI analysis is an assistance feature only and cannot measure exact tread depth ' +
  'in millimetres from uncalibrated photographs. Physical inspection is required for ' +
  'safety-critical decisions.';

export async function getSignedUploadParams(userId, tyreId) {
  const tyre = await Tyre.findOne({ _id: tyreId, userId }).lean();
  if (!tyre) throw ApiError.notFound('Tyre not found.');
  return createUploadSignature({ userId, tyreId });
}

export async function uploadAndAnalyzeMultipart(userId, tyreId, file, meta = {}) {
  const tyre = await Tyre.findOne({ _id: tyreId, userId });
  if (!tyre) throw ApiError.notFound('Tyre not found.');
  if (!file) throw ApiError.badRequest('Image file is required.', 'IMAGE_REQUIRED');

  const uploaded = await uploadImageBuffer(file.buffer, {
    userId,
    tyreId,
    tags: [meta.inspectionType || 'tread'],
  });

  return analyzeInspection(userId, {
    tyreId,
    publicId: uploaded.publicId,
    secureUrl: uploaded.secureUrl,
    width: uploaded.width,
    height: uploaded.height,
    inspectionType: meta.inspectionType || 'tread',
    odometerKm: meta.odometerKm,
  });
}

export async function analyzeInspection(userId, payload) {
  const tyre = await Tyre.findOne({ _id: payload.tyreId, userId });
  if (!tyre) throw ApiError.notFound('Tyre not found.');

  const expectedPrefix = buildUserTyreFolder(userId, payload.tyreId);
  if (!payload.publicId.startsWith(expectedPrefix)) {
    throw ApiError.forbidden(
      'Image asset does not belong to this tyre/account.',
      'INVALID_ASSET_OWNER',
    );
  }

  let status = 'completed';
  let treadObservation = 'Unable to determine';
  let treadCondition = 'unknown';
  let wearPattern = 'unknown';
  let detectedDamage = [];
  let confidenceScore = 0.0;
  let isCriticalSafetyRisk = false;
  let safetyWarning = '';
  let recommendations = [
    'Use a calibrated tread depth gauge or schedule a physical workshop check.',
  ];
  let qualityMetrics = { passed: true };
  let modelVersion = 'ai-service-offline-fallback';

  if (env.aiServiceConfigured) {
    try {
      const controller = new AbortController();
      const timeout = setTimeout(
        () => controller.abort(),
        env.AI_SERVICE_TIMEOUT_MS,
      );
      const response = await fetch(`${env.AI_SERVICE_URL}/v1/analyze`, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'X-Internal-Key': env.AI_SERVICE_API_KEY,
        },
        body: JSON.stringify({
          imageUrl: payload.secureUrl,
          inspectionType: payload.inspectionType,
          tyreSpec: tyre.sizeSpec,
        }),
        signal: controller.signal,
      });
      clearTimeout(timeout);

      if (response.ok) {
        const ai = await response.json();
        status = ai.status === 'rejected_quality' ? 'rejected_quality' : 'completed';
        treadObservation = ai.treadObservation ?? treadObservation;
        treadCondition = ai.treadCondition ?? 'unknown';
        wearPattern = ai.wearPattern ?? 'unknown';
        confidenceScore = ai.confidence ?? 0.5;
        isCriticalSafetyRisk = Boolean(ai.isCriticalSafetyRisk);
        safetyWarning = ai.safetyWarning ?? '';
        recommendations = Array.isArray(ai.recommendations)
          ? ai.recommendations
          : recommendations;
        qualityMetrics = ai.quality ?? qualityMetrics;
        modelVersion = ai.modelVersion ?? 'cv-tf-hybrid-v1';
        detectedDamage = Array.isArray(ai.damages)
          ? ai.damages.map((d) => ({
              type: d.category ?? d.type ?? 'other',
              severity: d.severity ?? 'low',
              confidence: d.confidence ?? 0.5,
              bbox: d.bbox,
            }))
          : [];
      }
    } catch {
      // Keep graceful fallback record when AI service is unreachable
    }
  }

  // Persist AI assessment separately from physical gauge measurements
  const aiAnalysis = await AiAnalysis.create({
    userId,
    vehicleId: tyre.vehicleId,
    tyreId: tyre._id,
    imageUrl: payload.secureUrl,
    publicId: payload.publicId,
    detectedDamage,
    treadObservation,
    treadCondition,
    wearPattern,
    confidenceScore,
    isCriticalSafetyRisk,
    safetyWarning,
    recommendations,
    disclaimer: AI_DISCLAIMER,
    qualityMetrics,
    status,
    modelVersion,
    analysisDate: new Date(),
  });

  // Also keep backward-compatible TreadInspection history entry
  await TreadInspection.create({
    userId,
    vehicleId: tyre.vehicleId,
    tyreId: tyre._id,
    inspectionType: payload.inspectionType,
    status,
    image: {
      publicId: payload.publicId,
      secureUrl: payload.secureUrl,
      width: payload.width,
      height: payload.height,
    },
    wearPattern,
    damages: detectedDamage.map((d) => ({
      type: d.type,
      severity: d.severity,
      confidence: d.confidence,
      bbox: d.bbox,
    })),
    overallConfidence: confidenceScore,
    modelVersion,
    odometerKm: payload.odometerKm,
  });

  if (isCriticalSafetyRisk) {
    const title = `Urgent: Possible serious damage on ${tyre.position || 'tyre'}`;
    const msg =
      safetyWarning ||
      'AI detected possible bulge, major cut, or severe damage. Avoid unnecessary driving until professionally inspected.';
    await upsertAlert({
      userId,
      vehicleId: tyre.vehicleId,
      tyreId: tyre._id,
      source: 'damage',
      code: 'CRITICAL_DAMAGE_DETECTED',
      severity: 'critical',
      title,
      message: msg,
      dedupKey: `tyre:${tyre._id}:CRITICAL_DAMAGE`,
    });
    await Notification.create({
      userId,
      vehicleId: tyre.vehicleId,
      tyreId: tyre._id,
      type: 'damage_alert',
      title,
      description: msg,
      severity: 'critical',
      actionRoute: `/tyres/${tyre._id}`,
    });
  }

  return aiAnalysis;
}

export async function listTyreAiAnalyses(userId, tyreId, query = {}) {
  const tyre = await Tyre.findOne({ _id: tyreId, userId }).lean();
  if (!tyre) throw ApiError.notFound('Tyre not found.');

  const { page, limit, skip } = parsePagination(query);
  const filter = { tyreId, userId };
  const [items, total] = await Promise.all([
    AiAnalysis.find(filter).sort({ analysisDate: -1 }).skip(skip).limit(limit),
    AiAnalysis.countDocuments(filter),
  ]);

  return { items, meta: buildPaginationMeta({ page, limit, total }) };
}

export async function listVehicleAiAnalyses(userId, vehicleId, query = {}) {
  const { page, limit, skip } = parsePagination(query);
  const filter = { vehicleId, userId };
  const [items, total] = await Promise.all([
    AiAnalysis.find(filter).sort({ analysisDate: -1 }).skip(skip).limit(limit),
    AiAnalysis.countDocuments(filter),
  ]);
  return { items, meta: buildPaginationMeta({ page, limit, total }) };
}

export async function overrideInspectionDepth(userId, inspectionId, payload) {
  const inspection = await TreadInspection.findOne({
    _id: inspectionId,
    userId,
  });
  if (!inspection) throw ApiError.notFound('Inspection not found.');

  inspection.manualOverride = {
    depthMm: payload.depthMm,
    note: payload.note,
    overriddenAt: new Date(),
  };
  await inspection.save();
  return inspection;
}

export async function getInspectionById(userId, inspectionId) {
  const inspection = await AiAnalysis.findOne({ _id: inspectionId, userId });
  if (inspection) return inspection;
  const legacy = await TreadInspection.findOne({ _id: inspectionId, userId });
  if (!legacy) throw ApiError.notFound('Inspection not found.');
  return legacy;
}

export async function listTyreInspections(userId, tyreId, query = {}) {
  const tyre = await Tyre.findOne({ _id: tyreId, userId }).lean();
  if (!tyre) throw ApiError.notFound('Tyre not found.');

  const { page, limit, skip } = parsePagination(query);
  const filter = { tyreId, userId };
  const [items, total] = await Promise.all([
    TreadInspection.find(filter)
      .sort({ recordedAt: -1 })
      .skip(skip)
      .limit(limit),
    TreadInspection.countDocuments(filter),
  ]);

  return { items, meta: buildPaginationMeta({ page, limit, total }) };
}

export async function deleteInspection(userId, inspectionId) {
  const ai = await AiAnalysis.findOneAndDelete({ _id: inspectionId, userId });
  if (ai) {
    if (ai.publicId) await deleteImageAsset(ai.publicId);
    return { id: String(ai._id), deleted: true };
  }
  const inspection = await TreadInspection.findOneAndDelete({
    _id: inspectionId,
    userId,
  });
  if (!inspection) throw ApiError.notFound('Inspection not found.');

  if (inspection.image?.publicId) {
    await deleteImageAsset(inspection.image.publicId);
  }
  return { id: String(inspection._id), deleted: true };
}
