import mongoose from 'mongoose';

const replacementPredictionSchema = new mongoose.Schema(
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
    initialTreadMm: { type: Number, required: true, min: 0 },
    currentTreadMm: { type: Number, required: true, min: 0 },
    safetyThresholdMm: { type: Number, default: 1.6, min: 1.0, max: 4.0 },
    treadDataPoints: { type: Number, default: 1, min: 0 },
    wearRateMmPer1000Km: { type: Number, default: null },
    estimatedRemainingKm: { type: Number, default: null },
    estimatedReplacementDate: { type: Date, default: null },
    confidenceScore: { type: Number, min: 0, max: 1, default: 0.35 },
    reliabilityLabel: {
      type: String,
      enum: ['low', 'moderate', 'high'],
      default: 'low',
    },
    status: {
      type: String,
      enum: ['monitor', 'approaching', 'replace_soon', 'critical'],
      default: 'monitor',
    },
    recommendations: [{ type: String, trim: true, maxlength: 300 }],
    disclaimer: {
      type: String,
      default:
        'Replacement estimates are statistical approximations based on recorded tread wear and age. Always confirm with a physical tread and sidewall inspection.',
    },
    predictedAt: { type: Date, default: Date.now },
  },
  {
    timestamps: true,
    toJSON: {
      versionKey: false,
      transform: (_doc, ret) => {
        ret.id = String(ret._id);
        delete ret._id;
        return ret;
      },
    },
  },
);

replacementPredictionSchema.index({ tyreId: 1, predictedAt: -1 });
replacementPredictionSchema.index({ vehicleId: 1, predictedAt: -1 });

export const ReplacementPrediction = mongoose.model(
  'ReplacementPrediction',
  replacementPredictionSchema,
);
