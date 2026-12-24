from urllib.parse import urlparse
import cv2
import httpx
import numpy as np

from .config import settings


class ImageLoadError(Exception):
    pass


def validate_image_url(url: str) -> None:
    parsed = urlparse(url)
    if parsed.scheme not in ("https", "http"):
        raise ImageLoadError("Only http/https image URLs are permitted.")
    host = (parsed.hostname or "").lower()
    if settings.allowed_image_hosts and host not in settings.allowed_image_hosts:
        raise ImageLoadError(f"Host '{host}' is not in the allowed image host list.")


async def fetch_and_decode_image(url: str) -> np.ndarray:
    validate_image_url(url)
    async with httpx.AsyncClient(timeout=15.0, follow_redirects=False) as client:
        response = await client.get(url)
        if response.status_code != 200:
            raise ImageLoadError(f"Failed to download image (HTTP {response.status_code}).")
        if len(response.content) > settings.max_image_bytes:
            raise ImageLoadError("Image exceeds maximum allowed download size.")
        return decode_image_bytes(response.content)


def decode_image_bytes(raw_bytes: bytes) -> np.ndarray:
    arr = np.frombuffer(raw_bytes, dtype=np.uint8)
    image = cv2.imdecode(arr, cv2.IMREAD_COLOR)
    if image is None or image.size == 0:
        raise ImageLoadError("Uploaded bytes could not be decoded as a valid image.")
    return image
