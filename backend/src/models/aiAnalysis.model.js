import mongoose from 'mongoose';

const detectedDamageSchema = new mongoose.Schema(
  {
    type: {
      type: String,
      required: true,
      enum: [
        'sidewall_cracks',
        'visible_cuts',
        'bulges_deformation',
        'uneven_tread_wear',
        'foreign_objects',
        'abnormal_tread_patterns',
        'severe_surface_damage',
        'crack',
        'cut',
        'bulge',
        'puncture',
        'foreign_object',
        'bald_spot',
        'sidewall_scrape',
        'uneven_wear',
        'other',
      ],
    },
    severity: {
      type: String,
      enum: ['low', 'medium', 'high', 'critical'],
      default: 'low',
    },
    confidence: {
      type: Number,
      required: true,
      min: 0,
      max: 1,
    },
    bbox: {
      type: [Number],
      default: undefined,
      validate: {
        validator: (arr) => !arr || arr.length === 4,
        message: 'Bounding box must contain exactly 4 numbers [x, y, w, h].',
      },
    },
  },
  { _id: false },
);

/**
 * Dedicated AI Analysis schema persisting Python/TensorFlow/OpenCV inference
 * outputs separately from human-calibrated tread depth records.
 */
const aiAnalysisSchema = new mongoose.Schema(
  {
    userId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      index: true,
    },
    vehicleId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Vehicle',
      required: true,
      index: true,
    },
    tyreId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Tyre',
      required: true,
      index: true,
    },
    treadRecordId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'TreadRecord',
      default: null,
    },
    imageUrl: {
      type: String,
      required: true,
      trim: true,
      validate: {
        validator: (v) => /^https?:\/\//i.test(v),
        message: 'imageUrl must be a valid http(s) URL.',
      },
    },
    publicId: { type: String, trim: true },
    overlayUrl: { type: String, trim: true },
    detectedDamage: {
      type: [detectedDamageSchema],
      default: [],
    },
    treadObservation: {
      type: String,
      enum: [
        'Normal tread appearance',
        'Visible tread wear',
        'Uneven wear',
        'Possible damage',
        'Unable to determine',
      ],
      default: 'Unable to determine',
    },
    treadCondition: {
      type: String,
      required: true,
      enum: ['optimal', 'good', 'fair', 'worn', 'critical', 'unknown'],
      default: 'unknown',
    },
    estimatedTreadMm: { type: Number, min: 0, max: 25 },
    wearPattern: {
      type: String,
      enum: [
        'even',
        'center_wear',
        'edge_wear',
        'one_sided_wear',
        'feathering',
        'unknown',
      ],
      default: 'unknown',
    },
    confidenceScore: {
      type: Number,
      required: true,
      min: [0, 'Confidence score must be between 0 and 1.'],
      max: [1, 'Confidence score must be between 0 and 1.'],
    },
    isCriticalSafetyRisk: { type: Boolean, default: false },
    safetyWarning: { type: String, default: '' },
    recommendations: { type: [String], default: [] },
    disclaimer: { type: String, default: '' },
    modelVersion: { type: String, required: true, default: 'tf-tyre-v1' },
    qualityMetrics: {
      blurScore: { type: Number },
      brightnessScore: { type: Number },
      glareRatio: { type: Number, min: 0, max: 1 },
      passed: { type: Boolean, default: true },
    },
    status: {
      type: String,
      enum: ['processing', 'completed', 'rejected_quality', 'failed'],
      default: 'completed',
    },
    analysisDate: {
      type: Date,
      required: true,
      default: Date.now,
    },
  },
  {
    timestamps: true,
    toJSON: {
      virtuals: true,
      versionKey: false,
      transform: (_doc, ret) => {
        ret.id = String(ret._id);
        delete ret._id;
        return ret;
      },
    },
  },
);

aiAnalysisSchema.index({ tyreId: 1, analysisDate: -1 });
aiAnalysisSchema.index({ userId: 1, treadCondition: 1, analysisDate: -1 });
aiAnalysisSchema.index({ modelVersion: 1, confidenceScore: 1 });
aiAnalysisSchema.index({ status: 1, createdAt: -1 });

export const AiAnalysis = mongoose.model('AiAnalysis', aiAnalysisSchema);
