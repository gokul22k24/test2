import mongoose from 'mongoose';

const pressureLogSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    vehicleId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Vehicle',
      required: true,
    },
    tyreId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Tyre',
      required: true,
    },
    pressurePsi: { type: Number, required: true, min: 1, max: 150 },
    pressureValue: {
      type: Number,
      min: 0.1,
      max: 1200,
      default: function () {
        return this.pressurePsi;
      },
    },
    measurementUnit: {
      type: String,
      enum: ['PSI', 'bar', 'kPa'],
      default: 'PSI',
    },
    targetPsiSnapshot: { type: Number, required: true },
    deviationPct: { type: Number, required: true },
    odometerKm: { type: Number, required: true, min: 0 },
    temperatureState: {
      type: String,
      enum: ['cold', 'warm'],
      default: 'cold',
    },
    source: {
      type: String,
      enum: ['manual', 'tpms_ble'],
      default: 'manual',
    },
    sensorId: { type: String, trim: true, maxlength: 64, default: '' },
    status: {
      type: String,
      enum: ['safe', 'caution', 'critical'],
      required: true,
    },
    note: { type: String, trim: true, maxlength: 300 },
    recordedAt: { type: Date, default: Date.now },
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

pressureLogSchema.pre('validate', function (next) {
  if (this.pressureValue === undefined && this.pressurePsi !== undefined) {
    this.pressureValue = this.pressurePsi;
  }
  next();
});

pressureLogSchema.virtual('readingDate').get(function () {
  return this.recordedAt;
});
pressureLogSchema.virtual('pressureStatus').get(function () {
  return this.status;
});

pressureLogSchema.index({ tyreId: 1, recordedAt: -1 });
pressureLogSchema.index({ vehicleId: 1, recordedAt: -1 });
pressureLogSchema.index({ userId: 1, status: 1, recordedAt: -1 });

export const PressureLog = mongoose.model('PressureLog', pressureLogSchema);
