# TyreTrack AI Microservice (FastAPI + OpenCV + TensorFlow)

Independent Python microservice for tyre tread wear observation and visible damage detection.

## Setup

```bash
cd ai_service
python -m venv .venv
.venv\Scripts\activate      # Windows
pip install -r requirements.txt
cp .env.example .env
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

## Run Tests

```bash
pytest
```

## Notes
- Drop a trained Keras model at `app/models/tyre_classifier.keras` to blend neural-network predictions with OpenCV quality gating and anomaly localization.
- Never claims exact tread depth in mm from uncalibrated photos.
