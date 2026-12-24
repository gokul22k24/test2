import mongoose from 'mongoose';

const maintenanceLogSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    vehicleId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Vehicle',
      required: true,
    },
    type: {
      type: String,
      enum: [
        'rotation',
        'alignment',
        'balancing',
        'balance',
        'puncture_repair',
        'repair',
        'replacement',
        'pressure_inspection',
        'tread_inspection',
        'servicing',
      ],
      required: true,
    },
    tyreIds: [{ type: mongoose.Schema.Types.ObjectId, ref: 'Tyre' }],
    positionMap: { type: Map, of: String },
    rotationPattern: { type: String, trim: true, maxlength: 40 },
    symptoms: [{ type: String, trim: true, maxlength: 80 }],
    unevenWearObserved: { type: Boolean, default: false },
    balancingDone: { type: Boolean, default: false },
    description: { type: String, trim: true, maxlength: 300 },
    odometerKm: { type: Number, required: true, min: 0 },
    performedAt: { type: Date, default: Date.now },
    cost: { type: Number, min: 0, default: 0 },
    currency: { type: String, default: 'INR', maxlength: 5 },
    serviceCenter: { type: String, trim: true, maxlength: 100 },
    receiptImage: {
      publicId: { type: String },
      secureUrl: { type: String },
    },
    notes: { type: String, trim: true, maxlength: 500 },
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

maintenanceLogSchema.virtual('serviceCost').get(function () {
  return this.cost;
});
maintenanceLogSchema.virtual('serviceDate').get(function () {
  return this.performedAt;
});

maintenanceLogSchema.index({ vehicleId: 1, performedAt: -1 });
maintenanceLogSchema.index({ vehicleId: 1, type: 1, performedAt: -1 });
maintenanceLogSchema.index({ userId: 1, performedAt: -1 });

export const MaintenanceLog = mongoose.model(
  'MaintenanceLog',
  maintenanceLogSchema,
);
