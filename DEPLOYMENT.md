# TyreTrack — Setup, API, Testing & Deployment Guide

## 1. Architecture Overview
- **Mobile Frontend (`Source-Code/`)**: Flutter + Dart (Riverpod, GoRouter, Dio, SecureStorage, Material 3 Navy/White/Green theme).
- **Backend API (`backend/`)**: Node.js + Express.js + Mongoose (MongoDB), Zod validation, JWT access/refresh tokens, Cloudinary uploads, Firebase Cloud Messaging (FCM), and `node-cron` reminder sweeps.
- **AI Microservice (`ai_service/`)**: Python FastAPI + OpenCV + TensorFlow image quality gating, CLAHE preprocessing, tread observation classification, and 7-category damage detection with bounding boxes.

---

## 2. Environment Configuration

### Backend (`backend/.env`)
```env
NODE_ENV=production
PORT=4000
MONGODB_URI=mongodb+srv://<user>:<pass>@cluster.mongodb.net/tyretrack
JWT_ACCESS_SECRET=<64-char-random-hex>
JWT_REFRESH_SECRET=<64-char-random-hex>
CORS_ORIGINS=https://your-app-domain.com
CLOUDINARY_CLOUD_NAME=<cloud_name>
CLOUDINARY_API_KEY=<api_key>
CLOUDINARY_API_SECRET=<api_secret>
CLOUDINARY_FOLDER_PREFIX=tyretrack
FIREBASE_PROJECT_ID=<firebase_project_id>
FIREBASE_CLIENT_EMAIL=<service_account_email>
FIREBASE_PRIVATE_KEY="-----BEGIN PRIVATE KEY-----\n...\n-----END PRIVATE KEY-----\n"
AI_SERVICE_URL=https://your-ai-service-host
AI_SERVICE_API_KEY=<shared_secret>
```

### AI Service (`ai_service/.env`)
```env
AI_API_KEY=<shared_secret>
TF_MODEL_PATH=./models/tyre_classifier.keras
```

---

## 3. Running Locally

### Backend
```bash
cd backend
npm install
npm test
npm start
```

### Python AI Microservice
```bash
cd ai_service
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
pytest
uvicorn app.main:app --host 0.0.0.0 --port 8000
```

### Flutter App
```bash
cd Source-Code
flutter pub get
flutter test
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:4000
```

---

## 4. REST API Reference (`/api/v1`)

| Module | Method & Path | Purpose |
|---|---|---|
| Health | `GET /health` | Service, MongoDB, Cloudinary, FCM, AI status |
| Auth | `POST /auth/register`, `POST /auth/login`, `POST /auth/refresh`, `POST /auth/logout` | JWT registration, login, rotation, logout |
| Password | `POST /auth/forgot-password`, `POST /auth/reset-password`, `POST /auth/verify-email` | Hashed token reset & email verification |
| Profile | `GET/PATCH/DELETE /users/me`, `POST /users/me/change-password`, `POST /users/me/avatar` | Profile, password, avatar, deletion |
| Devices | `POST /users/me/devices`, `DELETE /users/me/devices/:deviceId` | FCM device token registration |
| Vehicles | `GET/POST /vehicles`, `GET/PATCH/DELETE /vehicles/:vehicleId`, `PATCH /vehicles/:vehicleId/primary` | Multi-vehicle CRUD & primary selection |
| Tyres | `GET/POST /vehicles/:vehicleId/tyres`, `GET/PATCH /tyres/:tyreId`, `POST /tyres/:tyreId/retire` | Individual & spare tyre lifecycle |
| Pressure | `POST/GET /tyres/:tyreId/pressure-logs`, `GET /vehicles/:vehicleId/pressure-analytics`, `GET /vehicles/:vehicleId/pressure-report` | Manual/BLE pressure, analytics, CSV export |
| Tread | `POST/GET /tyres/:tyreId/tread-records`, `DELETE /tread-records/:id` | Manual mm tread depth & uneven wear |
| AI Scan | `POST /inspections/upload`, `POST /inspections/analyze`, `GET /vehicles/:vehicleId/ai-analyses` | Cloudinary upload + AI tread/damage scan |
| Rotation | `GET/POST /vehicles/:vehicleId/rotation`, `PATCH /vehicles/:vehicleId/rotation/config` | Drivetrain-aware rotation & position swap |
| Alignment | `GET/POST /vehicles/:vehicleId/alignment` | Alignment/balancing history & symptoms |
| Replacement | `GET /vehicles/:vehicleId/replacement-predictions`, `POST /tyres/:tyreId/replacement-predictions/refresh` | Wear-rate & replacement life estimation |
| Maintenance | `GET/POST /vehicles/:vehicleId/maintenance`, `PATCH/DELETE /maintenance/:id`, `POST /maintenance/:id/receipt` | 8-category maintenance + receipts |
| Analytics | `GET /vehicles/:vehicleId/analytics` | Composite health, trends & expense bars |
| Pre-Trip | `GET/POST /vehicles/:vehicleId/trip-checks` | 8-point safety checklist & verdict |
| Notifications | `GET /notifications`, `PATCH /notifications/read-all`, `PATCH /notifications/:id/read`, `DELETE /notifications/:id` | Notification inbox & read status |

---

## 5. Android Release Build (APK & AAB)
1. Generate a release keystore (`keytool -genkey -v -keystore tyretrack-release.jks ...`) and configure `Source-Code/android/key.properties` (never commit `.jks` or `key.properties`).
2. Build production artifacts with your production API URL:
```bash
cd Source-Code
flutter build apk --release --dart-define=API_BASE_URL=https://api.yourdomain.com
flutter build appbundle --release --dart-define=API_BASE_URL=https://api.yourdomain.com
```
3. Outputs are written to:
   - `Source-Code/build/app/outputs/flutter-apk/app-release.apk`
   - `Source-Code/build/app/outputs/bundle/release/app-release.aab`
