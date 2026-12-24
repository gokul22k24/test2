from typing import Literal
from pydantic import BaseModel, Field


DamageCategory = Literal[
    "sidewall_cracks",
    "visible_cuts",
    "bulges_deformation",
    "uneven_tread_wear",
    "foreign_objects",
    "abnormal_tread_patterns",
    "severe_surface_damage",
]

TreadObservation = Literal[
    "Normal tread appearance",
    "Visible tread wear",
    "Uneven wear",
    "Possible damage",
    "Unable to determine",
]


class AnalyzeRequest(BaseModel):
    imageUrl: str = Field(..., min_length=8)
    inspectionType: Literal["tread", "sidewall", "damage"] = "tread"
    tyreSpec: str = ""


class QualityMetrics(BaseModel):
    blurScore: float
    brightnessScore: float
    glareRatio: float
    passed: bool
    reason: str | None = None


class DamageFinding(BaseModel):
    category: DamageCategory
    severity: Literal["low", "medium", "high", "critical"]
    confidence: float = Field(..., ge=0.0, le=1.0)
    bbox: list[float] | None = Field(
        default=None,
        description="Normalized [x, y, width, height] in 0.0-1.0 image coordinates.",
    )
    description: str


class AnalyzeResponse(BaseModel):
    status: Literal["completed", "rejected_quality"]
    treadObservation: TreadObservation
    treadCondition: Literal["optimal", "good", "fair", "worn", "critical", "unknown"]
    wearPattern: Literal[
        "even",
        "center_wear",
        "edge_wear",
        "one_sided_wear",
        "feathering",
        "unknown",
    ]
    damages: list[DamageFinding] = Field(default_factory=list)
    confidence: float = Field(..., ge=0.0, le=1.0)
    quality: QualityMetrics
    isCriticalSafetyRisk: bool = False
    safetyWarning: str | None = None
    recommendations: list[str] = Field(default_factory=list)
    disclaimer: str
    modelVersion: str
