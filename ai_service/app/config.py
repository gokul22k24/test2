import os
from dataclasses import dataclass


@dataclass(frozen=True)
class Settings:
    api_key: str = os.getenv("AI_SERVICE_API_KEY", "")
    allowed_image_hosts: tuple[str, ...] = tuple(
        h.strip().lower()
        for h in os.getenv("ALLOWED_IMAGE_HOSTS", "res.cloudinary.com").split(",")
        if h.strip()
    )
    model_path: str = os.getenv("MODEL_PATH", "app/models/tyre_classifier.keras")
    model_version: str = os.getenv("MODEL_VERSION", "cv-tf-hybrid-v1")
    max_image_bytes: int = 8 * 1024 * 1024
    min_blur_score: float = float(os.getenv("MIN_BLUR_SCORE", "35.0"))
    min_brightness: float = float(os.getenv("MIN_BRIGHTNESS", "35.0"))
    max_brightness: float = float(os.getenv("MAX_BRIGHTNESS", "230.0"))
    max_glare_ratio: float = float(os.getenv("MAX_GLARE_RATIO", "0.30"))
    confidence_threshold: float = float(os.getenv("CONFIDENCE_THRESHOLD", "0.55"))


settings = Settings()
