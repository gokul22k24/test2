import crypto from 'node:crypto';
import bcrypt from 'bcryptjs';

import { env } from '../config/env.js';
import { EmailVerificationToken } from '../models/emailVerificationToken.model.js';
import { PasswordResetToken } from '../models/passwordResetToken.model.js';
import { RefreshToken } from '../models/refreshToken.model.js';
import { User } from '../models/user.model.js';
import { ApiError } from '../utils/apiError.js';
import {
  generateRefreshToken,
  getRefreshTokenExpiryDate,
  hashToken,
  signAccessToken,
} from '../utils/jwt.js';
import { logger } from '../utils/logger.js';

const BCRYPT_ROUNDS = 12;
const RESET_TOKEN_TTL_MS = 15 * 60 * 1000; // 15 minutes
const EMAIL_VERIFY_TTL_MS = 24 * 60 * 60 * 1000; // 24 hours

async function issueEmailVerificationToken(userId) {
  await EmailVerificationToken.updateMany(
    { userId, usedAt: null },
    { $set: { usedAt: new Date() } },
  );
  const rawToken = crypto.randomBytes(32).toString('hex');
  await EmailVerificationToken.create({
    userId,
    tokenHash: hashToken(rawToken),
    expiresAt: new Date(Date.now() + EMAIL_VERIFY_TTL_MS),
  });
  logger.info(
    { userId: String(userId) },
    'Email verification token issued (deliver via email provider in production)',
  );
  return rawToken;
}

async function issueSession(user, deviceId) {
  const accessToken = signAccessToken(user);
  const rawRefresh = generateRefreshToken();
  const tokenHash = hashToken(rawRefresh);

  await RefreshToken.create({
    userId: user._id,
    tokenHash,
    deviceId: deviceId || undefined,
    expiresAt: getRefreshTokenExpiryDate(),
  });

  return {
    user: user.toJSON(),
    accessToken,
    refreshToken: rawRefresh,
  };
}

export async function register({ name, email, phoneNumber, password, deviceId }) {
  const existing = await User.findOne({ email }).lean();
  if (existing) {
    throw ApiError.conflict(
      'An account with this email already exists.',
      'EMAIL_ALREADY_EXISTS',
    );
  }

  const passwordHash = await bcrypt.hash(password, BCRYPT_ROUNDS);
  const user = await User.create({
    name,
    email,
    phoneNumber: phoneNumber || '',
    passwordHash,
  });

  const verificationToken = await issueEmailVerificationToken(user._id);
  const session = await issueSession(user, deviceId);
  return {
    ...session,
    ...(!env.isProduction ? { verificationToken } : {}),
  };
}

export async function login({ email, password, deviceId }) {
  const user = await User.findOne({ email }).select('+passwordHash');
  if (!user) {
    throw ApiError.unauthorized(
      'Invalid email or password.',
      'INVALID_CREDENTIALS',
    );
  }

  const isMatch = await bcrypt.compare(password, user.passwordHash);
  if (!isMatch) {
    throw ApiError.unauthorized(
      'Invalid email or password.',
      'INVALID_CREDENTIALS',
    );
  }

  return issueSession(user, deviceId);
}

export async function refreshSession({ refreshToken, deviceId }) {
  const incomingHash = hashToken(refreshToken);
  const stored = await RefreshToken.findOne({ tokenHash: incomingHash });

  if (!stored) {
    throw ApiError.unauthorized('Invalid refresh token.', 'INVALID_REFRESH');
  }

  // Reuse detection: if an already-revoked token is presented, revoke all user sessions
  if (stored.revokedAt) {
    await RefreshToken.updateMany(
      { userId: stored.userId, revokedAt: null },
      { $set: { revokedAt: new Date() } },
    );
    throw ApiError.unauthorized(
      'Refresh token reuse detected. Please sign in again.',
      'TOKEN_REUSE_DETECTED',
    );
  }

  if (stored.expiresAt <= new Date()) {
    stored.revokedAt = new Date();
    await stored.save();
    throw ApiError.unauthorized('Refresh token expired.', 'REFRESH_EXPIRED');
  }

  const user = await User.findById(stored.userId);
  if (!user) {
    throw ApiError.unauthorized('User account no longer exists.');
  }

  const newRawRefresh = generateRefreshToken();
  const newHash = hashToken(newRawRefresh);

  stored.revokedAt = new Date();
  stored.replacedByTokenHash = newHash;
  await stored.save();

  await RefreshToken.create({
    userId: user._id,
    tokenHash: newHash,
    deviceId: deviceId ?? stored.deviceId,
    expiresAt: getRefreshTokenExpiryDate(),
  });

  return {
    user: user.toJSON(),
    accessToken: signAccessToken(user),
    refreshToken: newRawRefresh,
  };
}

export async function logout({ userId, refreshToken }) {
  if (refreshToken) {
    await RefreshToken.updateOne(
      { userId, tokenHash: hashToken(refreshToken) },
      { $set: { revokedAt: new Date() } },
    );
  }
  return { loggedOut: true };
}

export async function logoutAll(userId) {
  await RefreshToken.updateMany(
    { userId, revokedAt: null },
    { $set: { revokedAt: new Date() } },
  );
  return { loggedOutAll: true };
}

export async function getCurrentUser(userId) {
  const user = await User.findById(userId);
  if (!user) throw ApiError.notFound('User not found.');
  return user.toJSON();
}

export async function updateProfile(userId, payload) {
  const updates = {};
  if (payload.name !== undefined) updates.name = payload.name;
  if (payload.preferences) {
    for (const [key, value] of Object.entries(payload.preferences)) {
      if (value !== undefined) updates[`preferences.${key}`] = value;
    }
  }

  const user = await User.findByIdAndUpdate(
    userId,
    { $set: updates },
    { new: true, runValidators: true },
  );
  if (!user) throw ApiError.notFound('User not found.');
  return user.toJSON();
}

export async function registerDevice(userId, { deviceId, token, platform }) {
  await User.updateOne(
    { _id: userId },
    { $pull: { fcmDevices: { deviceId } } },
  );
  const user = await User.findByIdAndUpdate(
    userId,
    {
      $push: {
        fcmDevices: {
          deviceId,
          token,
          platform,
          updatedAt: new Date(),
        },
      },
    },
    { new: true },
  );
  if (!user) throw ApiError.notFound('User not found.');
  return { deviceId, registered: true };
}

export async function removeDevice(userId, deviceId) {
  await User.updateOne(
    { _id: userId },
    { $pull: { fcmDevices: { deviceId } } },
  );
  return { deviceId, removed: true };
}

export function generatePasswordResetToken() {
  return crypto.randomBytes(32).toString('hex');
}

/**
 * Initiates a secure password reset without leaking whether the email exists.
 * Stores only the SHA-256 hash of the token with a 15-minute expiration.
 * In non-production environments, returns `resetToken` so local testing works
 * without an SMTP provider.
 */
export async function requestPasswordReset({ email }) {
  const genericResponse = {
    sent: true,
    message:
      'If an account exists for that email, a password reset link/token has been sent.',
    expiresInMinutes: 15,
  };

  const user = await User.findOne({ email, isActive: true }).lean();
  if (!user) {
    return genericResponse;
  }

  // Invalidate any previously issued unused reset tokens for this user
  await PasswordResetToken.updateMany(
    { userId: user._id, usedAt: null },
    { $set: { usedAt: new Date() } },
  );

  const rawToken = generatePasswordResetToken();
  const tokenHash = hashToken(rawToken);

  await PasswordResetToken.create({
    userId: user._id,
    tokenHash,
    expiresAt: new Date(Date.now() + RESET_TOKEN_TTL_MS),
  });

  logger.info(
    { userId: String(user._id) },
    'Password reset token issued (deliver via email provider in production)',
  );

  if (!env.isProduction) {
    return { ...genericResponse, resetToken: rawToken };
  }
  return genericResponse;
}

/**
 * Validates the SHA-256 hashed reset token, updates the bcrypt password hash,
 * marks the token single-use, and revokes all active refresh sessions.
 */
export async function resetPassword({ token, newPassword }) {
  const tokenHash = hashToken(token);
  const record = await PasswordResetToken.findOne({ tokenHash });

  if (!record || record.usedAt) {
    throw ApiError.badRequest(
      'Reset token is invalid or has already been used.',
      'INVALID_RESET_TOKEN',
    );
  }

  if (record.expiresAt <= new Date()) {
    record.usedAt = new Date();
    await record.save();
    throw ApiError.badRequest(
      'Reset token has expired. Please request a new one.',
      'RESET_TOKEN_EXPIRED',
    );
  }

  const user = await User.findById(record.userId);
  if (!user) {
    throw ApiError.notFound('User account no longer exists.');
  }

  user.passwordHash = await bcrypt.hash(newPassword, BCRYPT_ROUNDS);
  await user.save();

  record.usedAt = new Date();
  await record.save();

  // Security: force re-authentication across all devices after password change
  await RefreshToken.updateMany(
    { userId: user._id, revokedAt: null },
    { $set: { revokedAt: new Date() } },
  );

  return {
    reset: true,
    message: 'Password updated successfully. Please sign in with your new password.',
  };
}

/**
 * Verifies a user's email address using a single-use SHA-256 hashed token.
 */
export async function verifyEmail({ token }) {
  const tokenHash = hashToken(token);
  const record = await EmailVerificationToken.findOne({ tokenHash });

  if (!record || record.usedAt) {
    throw ApiError.badRequest(
      'Verification token is invalid or has already been used.',
      'INVALID_VERIFICATION_TOKEN',
    );
  }

  if (record.expiresAt <= new Date()) {
    record.usedAt = new Date();
    await record.save();
    throw ApiError.badRequest(
      'Verification token has expired. Please request a new one.',
      'VERIFICATION_TOKEN_EXPIRED',
    );
  }

  const user = await User.findByIdAndUpdate(
    record.userId,
    { $set: { isVerified: true } },
    { new: true },
  );
  if (!user) {
    throw ApiError.notFound('User account no longer exists.');
  }

  record.usedAt = new Date();
  await record.save();

  return {
    verified: true,
    user: user.toJSON(),
    message: 'Email verified successfully.',
  };
}

/**
 * Re-issues an email verification token without leaking account existence.
 */
export async function resendEmailVerification({ email }) {
  const genericResponse = {
    sent: true,
    message:
      'If an unverified account exists for that email, a verification token has been sent.',
    expiresInHours: 24,
  };

  const user = await User.findOne({ email, isActive: true }).lean();
  if (!user || user.isVerified) {
    return genericResponse;
  }

  const verificationToken = await issueEmailVerificationToken(user._id);
  if (!env.isProduction) {
    return { ...genericResponse, verificationToken };
  }
  return genericResponse;
}

export async function changePassword(userId, { currentPassword, newPassword }) {
  const user = await User.findById(userId).select('+passwordHash');
  if (!user || !user.isActive) {
    throw ApiError.notFound('User account not found.');
  }

  const valid = await bcrypt.compare(currentPassword, user.passwordHash);
  if (!valid) {
    throw ApiError.badRequest(
      'Current password is incorrect.',
      'INVALID_CURRENT_PASSWORD',
    );
  }

  user.passwordHash = await bcrypt.hash(newPassword, 12);
  await user.save();

  await RefreshToken.updateMany(
    { userId: user._id, revokedAt: null },
    { $set: { revokedAt: new Date() } },
  );

  return { changed: true, message: 'Password updated successfully.' };
}

export async function uploadProfileAvatar(userId, file) {
  const { uploadImageBuffer } = await import('./cloudinary.service.js');
  const uploaded = await uploadImageBuffer(file.buffer, {
    userId,
    folderOverride: `tyretrack/avatars/${userId}`,
  });

  const user = await User.findByIdAndUpdate(
    userId,
    {
      $set: {
        profileImage: {
          publicId: uploaded.publicId,
          url: uploaded.secureUrl,
        },
      },
    },
    { new: true },
  );
  if (!user) throw ApiError.notFound('User account not found.');
  return user.toJSON();
}

export async function deleteAccount(userId) {
  const user = await User.findByIdAndUpdate(
    userId,
    {
      $set: {
        isActive: false,
        fcmDevices: [],
        name: 'Deleted User',
        phoneNumber: '',
        email: `deleted_${userId}@deleted.tyretrack.local`,
      },
    },
    { new: true },
  );
  if (!user) throw ApiError.notFound('User account not found.');

  await RefreshToken.updateMany(
    { userId: user._id, revokedAt: null },
    { $set: { revokedAt: new Date() } },
  );

  return {
    deleted: true,
    retentionPolicy:
      'Personal identifiers anonymized and active sessions revoked immediately.',
  };
}
