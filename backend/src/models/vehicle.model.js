import mongoose from 'mongoose';

const vehicleSchema = new mongoose.Schema(
  {
    userId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      index: true,
    },
    name: { type: String, required: true, trim: true, maxlength: 80 },
    make: { type: String, required: true, trim: true, maxlength: 50 },
    model: { type: String, required: true, trim: true, maxlength: 50 },
    year: { type: Number, required: true, min: 1950, max: 2100 },
    plate: { type: String, trim: true, uppercase: true, maxlength: 20, default: '' },
    vehicleType: {
      type: String,
      enum: ['sedan', 'hatchback', 'suv', 'truck', 'van', 'motorcycle', 'other'],
      default: 'sedan',
    },
    fuelType: {
      type: String,
      enum: ['petrol', 'diesel', 'electric', 'hybrid', 'cng', 'lpg', 'other'],
      default: 'petrol',
    },
    image: {
      publicId: { type: String, trim: true, default: '' },
      url: {
        type: String,
        trim: true,
        default: '',
        validate: {
          validator: (v) => !v || /^https?:\/\//i.test(v),
          message: 'Vehicle image URL must start with http:// or https://',
        },
      },
    },
    odometerKm: { type: Number, required: true, min: 0, default: 0 },
    recommendedFrontPsi: { type: Number, required: true, min: 10, max: 120, default: 33 },
    recommendedRearPsi: { type: Number, required: true, min: 10, max: 120, default: 32 },
    recommendedSparePsi: { type: Number, min: 10, max: 120, default: 60 },
    rotationIntervalKm: { type: Number, default: 10000, min: 1000 },
    rotationIntervalDays: { type: Number, default: 180, min: 30 },
    drivetrainType: {
      type: String,
      enum: ['fwd', 'rwd', 'awd', '4wd', 'unknown'],
      default: 'fwd',
    },
    directionalTyres: { type: Boolean, default: false },
    staggeredFitment: { type: Boolean, default: false },
    preferredRotationPattern: {
      type: String,
      enum: [
        'auto',
        'forward_cross',
        'rearward_cross',
        'x_pattern',
        'front_to_rear',
        'side_to_side',
        'five_tyre_cross',
      ],
      default: 'auto',
    },
    alignmentIntervalKm: { type: Number, default: 20000, min: 1000 },
    alignmentIntervalDays: { type: Number, default: 365, min: 30 },
    healthScore: { type: Number, default: 100, min: 0, max: 100 },
    isPrimary: { type: Boolean, default: false },
    isArchived: { type: Boolean, default: false },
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

vehicleSchema.virtual('ownerId').get(function () {
  return this.userId;
});
vehicleSchema.virtual('registrationNumber').get(function () {
  return this.plate;
});
vehicleSchema.virtual('brand').get(function () {
  return this.make;
});
vehicleSchema.virtual('currentMileage').get(function () {
  return this.odometerKm;
});

vehicleSchema.index({ userId: 1, isArchived: 1, isPrimary: -1, updatedAt: -1 });
vehicleSchema.index(
  { userId: 1, plate: 1 },
  {
    unique: true,
    partialFilterExpression: {
      isArchived: false,
      plate: { $type: 'string', $gt: '' },
    },
  },
);
vehicleSchema.index({ make: 1, model: 1, year: -1 });

export const Vehicle = mongoose.model('Vehicle', vehicleSchema);
