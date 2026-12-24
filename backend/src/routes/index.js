import { Router } from 'express';

import { isDatabaseReady } from '../config/db.js';
import { env } from '../config/env.js';
import { sendSuccess } from '../utils/apiResponse.js';
import authRoutes from './auth.routes.js';
import inspectionRoutes from './inspection.routes.js';
import notificationRoutes from './notification.routes.js';
import {
  adminRouter,
  alertRouter,
  maintenanceRouter,
  pressureRouter,
  reminderRouter,
  treadRouter,
} from './resource.routes.js';
import tyreRoutes from './tyre.routes.js';
import userRoutes from './user.routes.js';
import vehicleRoutes from './vehicle.routes.js';

const apiRouter = Router();

apiRouter.get('/health', (_req, res) => {
  const dbReady = isDatabaseReady();
  sendSuccess(
    res,
    {
      status: dbReady ? 'ok' : 'degraded',
      uptimeSeconds: Math.round(process.uptime()),
      database: dbReady ? 'connected' : 'disconnected',
      services: {
        cloudinary: env.cloudinaryConfigured ? 'configured' : 'unconfigured',
        firebase: env.firebaseConfigured ? 'configured' : 'log-only',
        aiService: env.aiServiceConfigured ? 'configured' : 'unconfigured',
      },
    },
    { statusCode: dbReady ? 200 : 503 },
  );
});

apiRouter.use('/auth', authRoutes);
apiRouter.use('/users', userRoutes);
apiRouter.use('/vehicles', vehicleRoutes);
apiRouter.use('/tyres', tyreRoutes);
apiRouter.use('/pressure-logs', pressureRouter);
apiRouter.use('/tread-records', treadRouter);
apiRouter.use('/inspections', inspectionRoutes);
apiRouter.use('/maintenance', maintenanceRouter);
apiRouter.use('/alerts', alertRouter);
apiRouter.use('/notifications', notificationRoutes);
apiRouter.use('/reminders', reminderRouter);
apiRouter.use('/admin', adminRouter);

export default apiRouter;
