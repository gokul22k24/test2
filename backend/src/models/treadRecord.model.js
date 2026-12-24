import mongoose from 'mongoose';

/**
 * Dedicated Tread Depth Record schema tracking physical gauge or AI-assisted
 * tread depth measurements over a tyre's full lifecycle.
 */
const treadRecordSchema = new mongoose.Schema(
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
    treadDepthMm: {
      type: Number,
      required: true,
      min: [0, 'Tread depth cannot be negative.'],
      max: [25, 'Tread depth exceeds realistic maximum (25 mm).'],
    },
    innerDepthMm: { type: Number, min: 0, max: 25 },
    centerDepthMm: { type: Number, min: 0, max: 25 },
    outerDepthMm: { type: Number, min: 0, max: 25 },
    unevenWearDetected: { type: Boolean, default: false },
    wearType: {
      type: String,
      enum: ['even', 'center_wear', 'edge_wear', 'one_sided', 'unknown'],
      default: 'even',
    },
    regionalMinMm: { type: Number, min: 1.0, max: 4.0, default: 1.6 },
    imageUrl: {
      type: String,
      trim: true,
      default: '',
      validate: {
        validator: (v) => !v || /^https?:\/\//i.test(v),
        message: 'imageUrl must start with http:// or https://',
      },
    },
    wearPercentage: {
      type: Number,
      required: true,
      min: [0, 'Wear percentage must be >= 0.'],
      max: [100, 'Wear percentage must be <= 100.'],
    },
    inspectionDate: {
      type: Date,
      required: true,
      default: Date.now,
    },
    measurementMethod: {
      type: String,
      enum: ['manual_gauge', 'ai_image', 'manual_override'],
      default: 'manual_gauge',
    },
    aiAnalysisId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'AiAnalysis',
      default: null,
    },
    odometerKm: {
      type: Number,
      min: 0,
      default: 0,
    },
    notes: {
      type: String,
      trim: true,
      maxlength: 400,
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

// Optimized compound indexes for tyre history timeline and fleet wear alerts
treadRecordSchema.index({ tyreId: 1, inspectionDate: -1 });
treadRecordSchema.index({ vehicleId: 1, inspectionDate: -1 });
treadRecordSchema.index({ userId: 1, wearPercentage: -1 });

export const TreadRecord = mongoose.model('TreadRecord', treadRecordSchema);
