import { getFirebaseMessaging } from '../config/firebase.js';
import { Notification } from '../models/notification.model.js';
import { User } from '../models/user.model.js';
import { ApiError } from '../utils/apiError.js';
import { logger } from '../utils/logger.js';
import { buildPaginationMeta, parsePagination } from '../utils/pagination.js';

/**
 * Sends FCM push notifications to a user's registered devices and automatically
 * prunes invalid/unregistered tokens. Falls back to structured logging if
 * Firebase credentials are not configured locally.
 */
export async function sendPushToUser(
  userId,
  { title, body, data = {}, priority = 'normal' },
) {
  const user = await User.findById(userId).select('preferences fcmDevices').lean();
  if (!user || user.preferences?.pushEnabled === false) {
    return { sent: 0, skipped: true };
  }

  const devices = user.fcmDevices ?? [];
  if (devices.length === 0) {
    return { sent: 0, skipped: true };
  }

  const messaging = getFirebaseMessaging();
  const stringData = Object.fromEntries(
    Object.entries(data).map(([k, v]) => [k, String(v)]),
  );

  if (!messaging) {
    logger.info(
      { userId, title, body, priority, deviceCount: devices.length },
      '[FCM-DRY-RUN] Push notification logged',
    );
    return { sent: devices.length, dryRun: true };
  }

  const tokens = devices.map((d) => d.token);
  const response = await messaging.sendEachForMulticast({
    tokens,
    notification: { title, body },
    data: stringData,
    android: { priority: priority === 'high' ? 'high' : 'normal' },
  });

  const invalidTokens = [];
  response.responses.forEach((resp, idx) => {
    const code = resp.error?.code;
    if (
      !resp.success &&
      (code === 'messaging/registration-token-not-registered' ||
        code === 'messaging/invalid-registration-token')
    ) {
      invalidTokens.push(tokens[idx]);
    }
  });

  if (invalidTokens.length > 0) {
    await User.updateOne(
      { _id: userId },
      { $pull: { fcmDevices: { token: { $in: invalidTokens } } } },
    );
  }

  return { sent: response.successCount, failed: response.failureCount };
}

/**
 * Persists a notification with 24h duplicate suppression for the same
 * (userId, vehicleId, tyreId, type, title) and dispatches FCM push.
 */
export async function createAndDispatchNotification({
  userId,
  vehicleId = null,
  tyreId = null,
  type,
  title,
  description,
  severity = 'info',
  actionRoute = '',
  metadata = {},
  dedupHours = 12,
}) {
  const since = new Date(Date.now() - dedupHours * 60 * 60 * 1000);
  const existing = await Notification.findOne({
    userId,
    vehicleId,
    tyreId,
    type,
    title,
    timestamp: { $gte: since },
  }).lean();
  if (existing) return existing;

  const doc = await Notification.create({
    userId,
    vehicleId,
    tyreId,
    type,
    title,
    description,
    severity,
    actionRoute,
    metadata,
  });

  await sendPushToUser(userId, {
    title,
    body: description,
    priority: severity === 'critical' ? 'high' : 'normal',
    data: {
      notificationId: String(doc._id),
      type,
      actionRoute,
      vehicleId: vehicleId ? String(vehicleId) : '',
      tyreId: tyreId ? String(tyreId) : '',
    },
  });

  return doc;
}

export async function listUserNotifications(userId, query = {}) {
  const { page, limit, skip } = parsePagination(query);
  const filter = { userId };
  if (query.type) filter.type = query.type;
  if (query.unreadOnly === 'true') filter.isRead = false;

  const [items, total, unreadCount] = await Promise.all([
    Notification.find(filter)
      .sort({ timestamp: -1 })
      .skip(skip)
      .limit(limit),
    Notification.countDocuments(filter),
    Notification.countDocuments({ userId, isRead: false }),
  ]);

  return {
    items,
    meta: { ...buildPaginationMeta({ page, limit, total }), unreadCount },
  };
}

export async function getUnreadNotificationCount(userId) {
  const unreadCount = await Notification.countDocuments({
    userId,
    isRead: false,
  });
  return { unreadCount };
}

export async function markNotificationRead(userId, notificationId) {
  const updated = await Notification.findOneAndUpdate(
    { _id: notificationId, userId },
    { $set: { isRead: true, readAt: new Date() } },
    { new: true },
  );
  if (!updated) throw ApiError.notFound('Notification not found.');
  return updated;
}

export async function markAllNotificationsRead(userId) {
  const res = await Notification.updateMany(
    { userId, isRead: false },
    { $set: { isRead: true, readAt: new Date() } },
  );
  return { modifiedCount: res.modifiedCount };
}

export async function deleteNotification(userId, notificationId) {
  const deleted = await Notification.findOneAndDelete({
    _id: notificationId,
    userId,
  });
  if (!deleted) throw ApiError.notFound('Notification not found.');
  return { id: String(deleted._id), deleted: true };
}
