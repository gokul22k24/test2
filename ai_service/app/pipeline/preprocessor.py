import cv2
import numpy as np


def preprocess_for_analysis(
    image: np.ndarray,
    inspection_type: str = "tread",
    target_size: int = 320,
) -> tuple[np.ndarray, np.ndarray]:
    """
    Normalizes lighting with CLAHE and returns (resized_bgr, normalized_gray_roi).
    """
    resized = cv2.resize(image, (target_size, target_size), interpolation=cv2.INTER_AREA)

    if inspection_type == "tread":
        margin = int(target_size * 0.1)
        roi = resized[margin : target_size - margin, margin : target_size - margin]
    else:
        roi = resized

    gray = cv2.cvtColor(roi, cv2.COLOR_BGR2GRAY)
    clahe = cv2.createCLAHE(clipLimit=2.2, tileGridSize=(8, 8))
    norm_gray = clahe.apply(gray)
    return resized, norm_gray
