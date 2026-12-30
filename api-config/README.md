# TyreTrack API Configuration

This folder centralizes public API & service configuration for TyreTrack.

## Security Boundary
- **Flutter / Android APK (Public Only)**: Only the Backend API Base URL (`API_BASE_URL`) is compiled into or configurable in the Flutter client.
- **Backend Only (Private Secrets)**: Database connection strings (`MONGODB_URI`), JWT secrets (`JWT_ACCESS_SECRET`, `JWT_REFRESH_SECRET`), Cloudinary API secret (`CLOUDINARY_API_SECRET`), Firebase service account private key (`FIREBASE_PRIVATE_KEY`), and AI service keys (`AI_SERVICE_API_KEY`) are stored **exclusively** in `backend/.env` and `ai_service/.env` and are **never** bundled into the APK.

## Files
- [endpoints.json](endpoints.json) — Public environment URLs, health endpoints, and APK release endpoints.
- [services.config.example.json](services.config.example.json) — Structured reference for Backend, Cloudinary, Firebase, and AI Image Analysis configuration.
