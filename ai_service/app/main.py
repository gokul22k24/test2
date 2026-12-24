from fastapi import FastAPI, File, Form, Header, HTTPException, UploadFile

from .config import settings
from .pipeline.analyzer import TyreAnalyzer
from .pipeline.image_loader import (
    ImageLoadError,
    decode_image_bytes,
    fetch_and_decode_image,
)
from .schemas import AnalyzeRequest, AnalyzeResponse

app = FastAPI(
    title="TyreTrack AI Service",
    version="1.0.0",
    description="OpenCV + TensorFlow tyre tread wear and visible damage analysis microservice.",
)

analyzer = TyreAnalyzer()


def _verify_internal_key(x_internal_key: str | None) -> None:
    if settings.api_key and x_internal_key != settings.api_key:
        raise HTTPException(status_code=401, detail="Invalid internal API key.")


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok", "modelVersion": settings.model_version}


@app.post("/v1/analyze", response_model=AnalyzeResponse)
async def analyze_by_url(
    payload: AnalyzeRequest,
    x_internal_key: str | None = Header(default=None),
) -> AnalyzeResponse:
    _verify_internal_key(x_internal_key)
    try:
        image = await fetch_and_decode_image(payload.imageUrl)
    except ImageLoadError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc

    return analyzer.analyze(image, inspection_type=payload.inspectionType)


@app.post("/v1/analyze-upload", response_model=AnalyzeResponse)
async def analyze_upload(
    image: UploadFile = File(...),
    inspectionType: str = Form(default="tread"),
    x_internal_key: str | None = Header(default=None),
) -> AnalyzeResponse:
    _verify_internal_key(x_internal_key)
    raw = await image.read()
    if len(raw) > settings.max_image_bytes:
        raise HTTPException(status_code=400, detail="Uploaded image exceeds 8 MB.")
    try:
        decoded = decode_image_bytes(raw)
    except ImageLoadError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc

    return analyzer.analyze(decoded, inspection_type=inspectionType)
