import * as notificationService from '../services/notification.service.js';
import { sendSuccess } from '../utils/apiResponse.js';
import { asyncHandler } from '../utils/asyncHandler.js';

export const listNotifications = asyncHandler(async (req, res) => {
  const { items, meta } = await notificationService.listUserNotifications(
    req.user.id,
    req.query,
  );
  sendSuccess(res, items, { meta });
});

export const getUnreadCount = asyncHandler(async (req, res) => {
  const data = await notificationService.getUnreadNotificationCount(req.user.id);
  sendSuccess(res, data);
});

export const markRead = asyncHandler(async (req, res) => {
  const data = await notificationService.markNotificationRead(
    req.user.id,
    req.params.id,
  );
  sendSuccess(res, data);
});

export const markAllRead = asyncHandler(async (req, res) => {
  const data = await notificationService.markAllNotificationsRead(req.user.id);
  sendSuccess(res, data, { message: 'All notifications marked as read.' });
});

export const deleteNotification = asyncHandler(async (req, res) => {
  const data = await notificationService.deleteNotification(
    req.user.id,
    req.params.id,
  );
  sendSuccess(res, data);
});
