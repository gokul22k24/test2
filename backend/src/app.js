import cors from 'cors';
import express from 'express';
import helmet from 'helmet';

import { env } from './config/env.js';
import { errorHandler, notFoundHandler } from './middleware/error.middleware.js';
import { globalRateLimiter } from './middleware/rateLimit.middleware.js';
import { requestLogger } from './middleware/requestLogger.middleware.js';
import apiV1Routes from './routes/index.js';
import downloadRoutes from './routes/download.routes.js';
import { ApiError } from './utils/apiError.js';
import { sanitizeBody } from './utils/sanitize.js';

export function createApp() {
  const app = express();

  // Security headers
  app.disable('x-powered-by');
  app.use(
    helmet({
      contentSecurityPolicy: false,
    }),
  );

  // Strict CORS allowlist
  app.use(
    cors({
      origin(origin, callback) {
        // Allow server-to-server / native mobile requests with no Origin header
        if (!origin) return callback(null, true);
        if (env.corsOrigins.includes(origin)) return callback(null, true);
        return callback(
          ApiError.forbidden(
            `CORS origin '${origin}' is not allowed.`,
            'CORS_FORBIDDEN',
          ),
        );
      },
      credentials: true,
      methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
      allowedHeaders: ['Content-Type', 'Authorization', 'X-Request-Id'],
    }),
  );

  // Request correlation ID & structured HTTP logging
  app.use(requestLogger);

  // Rate limiting
  app.use(globalRateLimiter);

  // Body parsing + MongoDB operator sanitization
  app.use(express.json({ limit: '1mb' }));
  app.use(express.urlencoded({ extended: false, limit: '1mb' }));
  app.use(sanitizeBody);

  // Root banner
  app.get('/', (_req, res) => {
    res.json({
      service: 'TyreTrack API',
      version: 'v1',
      docs: '/api/v1/health',
    });
  });

  // Versioned API routes & mobile APK download page
  app.use('/api/v1', apiV1Routes);
  app.use('/download', downloadRoutes);

  // 404 & centralized error handling
  app.use(notFoundHandler);
  app.use(errorHandler);

  return app;
}
