import cv2
import numpy as np

from ..config import settings
from ..schemas import QualityMetrics


def evaluate_image_quality(image: np.ndarray) -> QualityMetrics:
    """
    Validates focus (Laplacian variance), exposure brightness, glare ratio,
    and minimum resolution before running ML/CV inference.
    """
    h, w = image.shape[:2]
    if h < 120 or w < 120:
        return QualityMetrics(
            blurScore=0.0,
            brightnessScore=0.0,
            glareRatio=0.0,
            passed=False,
            reason="Image resolution is too small. Please capture a closer, clearer photo.",
        )

    gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
    blur_score = float(cv2.Laplacian(gray, cv2.CV_64F).var())
    brightness = float(np.mean(gray))
    glare_ratio = float(np.mean(gray > 245))

    if blur_score < settings.min_blur_score:
        return QualityMetrics(
            blurScore=round(blur_score, 2),
            brightnessScore=round(brightness, 2),
            glareRatio=round(glare_ratio, 3),
            passed=False,
            reason="Photo appears blurry. Hold the camera steady 15–20 cm from the tyre.",
        )

    if brightness < settings.min_brightness:
        return QualityMetrics(
            blurScore=round(blur_score, 2),
            brightnessScore=round(brightness, 2),
            glareRatio=round(glare_ratio, 3),
            passed=False,
            reason="Photo is too dark. Enable the flashlight or move to better lighting.",
        )

    if brightness > settings.max_brightness or glare_ratio > settings.max_glare_ratio:
        return QualityMetrics(
            blurScore=round(blur_score, 2),
            brightnessScore=round(brightness, 2),
            glareRatio=round(glare_ratio, 3),
            passed=False,
            reason="Strong glare detected. Avoid direct flash reflection on wet rubber.",
        )

    return QualityMetrics(
        blurScore=round(blur_score, 2),
        brightnessScore=round(brightness, 2),
        glareRatio=round(glare_ratio, 3),
        passed=True,
    )
