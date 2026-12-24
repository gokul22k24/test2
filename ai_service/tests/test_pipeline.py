import cv2
import numpy as np

from app.pipeline.analyzer import TyreAnalyzer
from app.pipeline.quality_gate import evaluate_image_quality


def _make_even_tread_image() -> np.ndarray:
    img = np.full((320, 320, 3), 85, dtype=np.uint8)
    for x in range(40, 280, 40):
        cv2.line(img, (x, 20), (x, 300), (25, 25, 25), 10)
    for y in range(30, 300, 30):
        cv2.line(img, (20, y), (300, y), (140, 140, 140), 3)
    return img


def test_quality_gate_rejects_blurry_image():
    blank = np.full((320, 320, 3), 120, dtype=np.uint8)
    metrics = evaluate_image_quality(blank)
    assert metrics.passed is False
    assert metrics.reason is not None


def test_analyzer_classifies_normal_tread_without_claiming_mm():
    analyzer = TyreAnalyzer()
    res = analyzer.analyze(_make_even_tread_image(), inspection_type="tread")
    assert res.status == "completed"
    assert res.treadObservation in (
        "Normal tread appearance",
        "Uneven wear",
        "Possible damage",
    )
    assert "cannot measure exact tread depth" in res.disclaimer.lower()


def test_analyzer_detects_asymmetric_wear():
    img = _make_even_tread_image()
    # Smooth out the right third to simulate one-sided wear
    img[:, 210:] = 95
    analyzer = TyreAnalyzer()
    res = analyzer.analyze(img, inspection_type="tread")
    assert res.status == "completed"
    assert res.wearPattern != "even"
    assert any(d.category == "uneven_tread_wear" for d in res.damages)
