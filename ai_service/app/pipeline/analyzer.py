import os
import cv2
import numpy as np

from ..config import settings
from ..schemas import AnalyzeResponse, DamageFinding, QualityMetrics
from .preprocessor import preprocess_for_analysis
from .quality_gate import evaluate_image_quality

DISCLAIMER_TEXT = (
    "AI analysis is an assistance feature only and cannot measure exact tread depth "
    "in millimetres from uncalibrated photographs. Physical inspection with a calibrated "
    "tread depth gauge or certified mechanic is required for safety-critical decisions."
)

_CRITICAL_CATEGORIES = {
    "bulges_deformation",
    "visible_cuts",
    "severe_surface_damage",
}


class TyreAnalyzer:
    """
    Hybrid TensorFlow + OpenCV tyre tread wear and visible damage analyzer.
    Loads a TensorFlow Keras/TFLite model when present in `MODEL_PATH`, and
    combines it with deterministic OpenCV texture, symmetry, and anomaly cues.
    """

    def __init__(self) -> None:
        self._tf_model = None
        self._load_tf_model_if_available()

    def _load_tf_model_if_available(self) -> None:
        if not os.path.exists(settings.model_path):
            return
        try:
            import tensorflow as tf  # type: ignore

            self._tf_model = tf.keras.models.load_model(settings.model_path)
        except Exception:
            self._tf_model = None

    def analyze(
        self,
        image: np.ndarray,
        inspection_type: str = "tread",
    ) -> AnalyzeResponse:
        quality: QualityMetrics = evaluate_image_quality(image)
        if not quality.passed:
            return AnalyzeResponse(
                status="rejected_quality",
                treadObservation="Unable to determine",
                treadCondition="unknown",
                wearPattern="unknown",
                damages=[],
                confidence=0.0,
                quality=quality,
                isCriticalSafetyRisk=False,
                recommendations=[
                    quality.reason or "Retake a clearer, well-lit photograph."
                ],
                disclaimer=DISCLAIMER_TEXT,
                modelVersion=settings.model_version,
            )

        resized, norm_gray = preprocess_for_analysis(image, inspection_type)
        damages = self._detect_visible_anomalies(resized, norm_gray, inspection_type)

        # OpenCV groove-contrast & directional edge metrics
        sobel_x = cv2.Sobel(norm_gray, cv2.CV_64F, 1, 0, ksize=3)
        sobel_y = cv2.Sobel(norm_gray, cv2.CV_64F, 0, 1, ksize=3)
        edge_energy = float(np.mean(np.hypot(sobel_x, sobel_y)))
        contrast_std = float(np.std(norm_gray))

        # Left-center-right symmetry check for uneven wear
        h, w = norm_gray.shape
        left_energy = float(np.std(norm_gray[:, : w // 3]))
        center_energy = float(np.std(norm_gray[:, w // 3 : (2 * w) // 3]))
        right_energy = float(np.std(norm_gray[:, (2 * w) // 3 :]))

        max_side = max(left_energy, center_energy, right_energy, 1.0)
        min_side = min(left_energy, center_energy, right_energy)
        asymmetry_ratio = (max_side - min_side) / max_side

        wear_pattern = "even"
        if asymmetry_ratio > 0.38:
            if abs(left_energy - right_energy) / max_side > 0.32:
                wear_pattern = "one_sided_wear"
            elif center_energy < min(left_energy, right_energy) * 0.78:
                wear_pattern = "center_wear"
            else:
                wear_pattern = "edge_wear"

            damages.append(
                DamageFinding(
                    category="uneven_tread_wear",
                    severity="medium",
                    confidence=round(min(0.88, 0.58 + asymmetry_ratio * 0.5), 2),
                    bbox=[0.1, 0.15, 0.8, 0.7],
                    description="Asymmetric tread texture across inner/center/outer zones.",
                )
            )

        # Optional TensorFlow model score blending when trained weights are present
        tf_wear_prob = None
        if self._tf_model is not None:
            try:
                inp = np.expand_dims(resized.astype("float32") / 255.0, axis=0)
                preds = self._tf_model.predict(inp, verbose=0)
                tf_wear_prob = float(np.max(preds))
            except Exception:
                tf_wear_prob = None

        has_damage = len(damages) > 0
        has_critical = any(
            d.category in _CRITICAL_CATEGORIES or d.severity == "critical"
            for d in damages
        )

        # Map visual texture cues to non-mm qualitative tread observations
        if edge_energy < 18.0 and contrast_std < 28.0:
            tread_condition = "worn"
            tread_observation = (
                "Possible damage" if has_critical else "Visible tread wear"
            )
            base_conf = 0.72
        elif has_critical:
            tread_condition = "critical"
            tread_observation = "Possible damage"
            base_conf = 0.78
        elif wear_pattern != "even":
            tread_condition = "fair"
            tread_observation = "Uneven wear"
            base_conf = 0.74
        elif edge_energy >= 28.0 and contrast_std >= 35.0:
            tread_condition = "good"
            tread_observation = (
                "Possible damage" if has_damage else "Normal tread appearance"
            )
            base_conf = 0.81
        else:
            tread_condition = "unknown"
            tread_observation = "Unable to determine"
            base_conf = 0.45

        confidence = round(
            (base_conf + tf_wear_prob) / 2 if tf_wear_prob is not None else base_conf,
            2,
        )

        recommendations = self._build_recommendations(
            tread_observation=tread_observation,
            wear_pattern=wear_pattern,
            damages=damages,
            is_critical=has_critical,
        )

        safety_warning = None
        if has_critical:
            safety_warning = (
                "SAFETY WARNING: Possible bulge, major cut, or severe surface damage detected. "
                "Avoid unnecessary driving and have a qualified tyre technician inspect this tyre immediately."
            )

        return AnalyzeResponse(
            status="completed",
            treadObservation=tread_observation,
            treadCondition=tread_condition,
            wearPattern=wear_pattern,
            damages=damages,
            confidence=confidence,
            quality=quality,
            isCriticalSafetyRisk=has_critical,
            safetyWarning=safety_warning,
            recommendations=recommendations,
            disclaimer=DISCLAIMER_TEXT,
            modelVersion=settings.model_version,
        )

    def _detect_visible_anomalies(
        self,
        resized_bgr: np.ndarray,
        norm_gray: np.ndarray,
        inspection_type: str,
    ) -> list[DamageFinding]:
        findings: list[DamageFinding] = []
        h, w = norm_gray.shape

        # Detect sharp dark/bright localized anomalies (cuts, punctures, foreign objects)
        blurred = cv2.GaussianBlur(norm_gray, (5, 5), 0)
        diff = cv2.absdiff(norm_gray, blurred)
        _, thresh = cv2.threshold(diff, 48, 255, cv2.THRESH_BINARY)
        contours, _ = cv2.findContours(
            thresh, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE
        )

        large_contours = [
            c for c in contours if 90 <= cv2.contourArea(c) <= (h * w * 0.25)
        ]
        large_contours.sort(key=cv2.contourArea, reverse=True)

        for idx, cnt in enumerate(large_contours[:2]):
            x, y, bw, bh = cv2.boundingRect(cnt)
            aspect = max(bw, bh) / max(1, min(bw, bh))
            area_ratio = cv2.contourArea(cnt) / (h * w)
            bbox = [
                round(x / w, 3),
                round(y / h, 3),
                round(bw / w, 3),
                round(bh / h, 3),
            ]

            if inspection_type == "sidewall":
                if aspect >= 2.8:
                    findings.append(
                        DamageFinding(
                            category="sidewall_cracks" if area_ratio < 0.04 else "visible_cuts",
                            severity="high" if area_ratio >= 0.04 else "medium",
                            confidence=0.68,
                            bbox=bbox,
                            description="Linear sidewall surface anomaly detected.",
                        )
                    )
                elif area_ratio >= 0.05:
                    findings.append(
                        DamageFinding(
                            category="bulges_deformation",
                            severity="critical",
                            confidence=0.66,
                            bbox=bbox,
                            description="Possible sidewall deformation or localized bulge.",
                        )
                    )
            else:
                if aspect >= 3.2 and area_ratio >= 0.025:
                    findings.append(
                        DamageFinding(
                            category="visible_cuts",
                            severity="high",
                            confidence=0.67,
                            bbox=bbox,
                            description="Distinct linear cut-like anomaly across tread blocks.",
                        )
                    )
                elif idx == 0 and area_ratio >= 0.03 and np.mean(resized_bgr) > 0:
                    findings.append(
                        DamageFinding(
                            category="foreign_objects",
                            severity="medium",
                            confidence=0.61,
                            bbox=bbox,
                            description="Localized high-contrast object or irregularity in tread.",
                        )
                    )

        return findings

    @staticmethod
    def _build_recommendations(
        *,
        tread_observation: str,
        wear_pattern: str,
        damages: list[DamageFinding],
        is_critical: bool,
    ) -> list[str]:
        recs: list[str] = []
        if is_critical:
            recs.append(
                "Avoid highway speeds and schedule an immediate professional tyre inspection."
            )
        if wear_pattern == "center_wear":
            recs.append("Check for over-inflation and adjust to recommended cold PSI.")
        elif wear_pattern == "edge_wear":
            recs.append("Check for under-inflation across both tyres on this axle.")
        elif wear_pattern == "one_sided_wear":
            recs.append("Schedule a wheel alignment and suspension inspection.")
        if tread_observation == "Visible tread wear":
            recs.append("Measure remaining tread depth in mm with a physical gauge.")
        if not recs and not damages:
            recs.append("Continue routine pressure checks every 14 days.")
        return recs
