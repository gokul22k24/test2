import * as authService from '../services/auth.service.js';
import { sendSuccess } from '../utils/apiResponse.js';
import { asyncHandler } from '../utils/asyncHandler.js';

export const register = asyncHandler(async (req, res) => {
  const session = await authService.register(req.body);
  sendSuccess(res, session, { statusCode: 201, message: 'Account created.' });
});

export const login = asyncHandler(async (req, res) => {
  const session = await authService.login(req.body);
  sendSuccess(res, session, { message: 'Signed in successfully.' });
});

export const refresh = asyncHandler(async (req, res) => {
  const session = await authService.refreshSession(req.body);
  sendSuccess(res, session);
});

export const forgotPassword = asyncHandler(async (req, res) => {
  const result = await authService.requestPasswordReset(req.body);
  sendSuccess(res, result, { message: result.message });
});

export const resetPassword = asyncHandler(async (req, res) => {
  const result = await authService.resetPassword(req.body);
  sendSuccess(res, result, { message: result.message });
});

export const verifyEmail = asyncHandler(async (req, res) => {
  const result = await authService.verifyEmail(req.body);
  sendSuccess(res, result, { message: result.message });
});

export const resendVerification = asyncHandler(async (req, res) => {
  const result = await authService.resendEmailVerification(req.body);
  sendSuccess(res, result, { message: result.message });
});

export const logout = asyncHandler(async (req, res) => {
  const result = await authService.logout({
    userId: req.user.id,
    refreshToken: req.body?.refreshToken,
  });
  sendSuccess(res, result, { message: 'Signed out.' });
});

export const logoutAll = asyncHandler(async (req, res) => {
  const result = await authService.logoutAll(req.user.id);
  sendSuccess(res, result, { message: 'All sessions revoked.' });
});

export const getCurrentUser = asyncHandler(async (req, res) => {
  const user = await authService.getCurrentUser(req.user.id);
  sendSuccess(res, user);
});

export const updateProfile = asyncHandler(async (req, res) => {
  const user = await authService.updateProfile(req.user.id, req.body);
  sendSuccess(res, user, { message: 'Profile updated.' });
});

export const registerDevice = asyncHandler(async (req, res) => {
  const result = await authService.registerDevice(req.user.id, req.body);
  sendSuccess(res, result, { statusCode: 201 });
});

export const removeDevice = asyncHandler(async (req, res) => {
  const result = await authService.removeDevice(
    req.user.id,
    req.params.deviceId,
  );
  sendSuccess(res, result);
});

export const changePassword = asyncHandler(async (req, res) => {
  const result = await authService.changePassword(req.user.id, req.body);
  sendSuccess(res, result, { message: result.message });
});

export const uploadProfileAvatar = asyncHandler(async (req, res) => {
  const user = await authService.uploadProfileAvatar(req.user.id, req.file);
  sendSuccess(res, { user }, { message: 'Profile photo updated.' });
});

export const deleteAccount = asyncHandler(async (req, res) => {
  const result = await authService.deleteAccount(req.user.id);
  sendSuccess(res, result, { message: 'Account deleted.' });
});
