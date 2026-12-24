import mongoose from 'mongoose';

const deviceSchema = new mongoose.Schema(
  {
    deviceId: { type: String, required: true, trim: true },
    token: { type: String, required: true, trim: true },
    platform: {
      type: String,
      enum: ['android', 'ios', 'web'],
      default: 'android',
    },
    updatedAt: { type: Date, default: Date.now },
  },
  { _id: false },
);

const preferencesSchema = new mongoose.Schema(
  {
    pressureUnit: { type: String, enum: ['PSI', 'bar', 'kPa'], default: 'PSI' },
    distanceUnit: { type: String, enum: ['km', 'mi'], default: 'km' },
    regionalMinTreadMm: { type: Number, default: 1.6, min: 1.0, max: 4.0 },
    pushEnabled: { type: Boolean, default: true },
    quietHoursStart: { type: String, default: '22:00' },
    quietHoursEnd: { type: String, default: '07:00' },
    pressureCheckIntervalDays: { type: Number, default: 14, min: 1, max: 90 },
  },
  { _id: false },
);

const profileImageSchema = new mongoose.Schema(
  {
    publicId: { type: String, trim: true, default: '' },
    url: {
      type: String,
      trim: true,
      default: '',
      validate: {
        validator: (v) => !v || /^https?:\/\//i.test(v),
        message: 'Profile image URL must start with http:// or https://',
      },
    },
  },
  { _id: false },
);

const userSchema = new mongoose.Schema(
  {
    name: { type: String, required: true, trim: true, minlength: 2, maxlength: 80 },
    email: {
      type: String,
      required: true,
      unique: true,
      lowercase: true,
      trim: true,
      match: [/^[^\s@]+@[^\s@]+\.[^\s@]+$/, 'Please provide a valid email address.'],
    },
    passwordHash: { type: String, required: true, select: false },
    phoneNumber: {
      type: String,
      trim: true,
      default: '',
      validate: {
        validator: (v) => !v || /^\+?[0-9\-\s()]{7,20}$/.test(v),
        message: 'Please provide a valid phone number.',
      },
    },
    profileImage: { type: profileImageSchema, default: () => ({}) },
    role: { type: String, enum: ['user', 'admin'], default: 'user' },
    isVerified: { type: Boolean, default: false },
    isActive: { type: Boolean, default: true },
    preferences: { type: preferencesSchema, default: () => ({}) },
    accountSettings: {
      twoFactorEnabled: { type: Boolean, default: false },
      timezone: { type: String, default: 'Asia/Kolkata' },
      language: { type: String, default: 'en' },
      emailAlertsEnabled: { type: Boolean, default: true },
    },
    fcmDevices: { type: [deviceSchema], default: [] },
    lastLoginAt: { type: Date },
  },
  {
    timestamps: true,
    toJSON: {
      virtuals: true,
      versionKey: false,
      transform: (_doc, ret) => {
        ret.id = String(ret._id);
        delete ret._id;
        delete ret.passwordHash;
        return ret;
      },
    },
  },
);

userSchema.index({ phoneNumber: 1 }, { sparse: true });
userSchema.index({ role: 1, isActive: 1 });

export const User = mongoose.model('User', userSchema);
