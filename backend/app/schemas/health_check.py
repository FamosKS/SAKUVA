from __future__ import annotations

from datetime import date as calendar_date
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field

HealthCheckReadinessStatus = Literal[
    "UNKNOWN",
    "INSUFFICIENT",
    "LIMITED",
    "SUFFICIENT",
]

HealthCheckIndicatorKey = Literal[
    "FINANCIAL_CONSISTENCY",
    "SPENDING_AWARENESS",
    "BUDGET_DISCIPLINE",
    "SAVING_HABIT",
    "EMERGENCY_READINESS",
]

HealthCheckIndicatorStatus = Literal[
    "EVALUATED",
    "UNAVAILABLE",
    "INSUFFICIENT_DATA",
    "NOT_CONFIGURED",
    "UNAVAILABLE_NO_INCOME_BASELINE",
    "NO_EXPENSE_BASELINE",
]

HealthCheckActionTarget = Literal[
    "TRACKING",
    "BUDGETS",
    "TRANSACTIONS",
    "FORECAST",
    "INSIGHTS",
    "GUIDANCE",
    "WHAT_IF",
    "SCENARIO_LAB",
    "NONE",
]

HealthCheckRecommendationPriority = Literal["HIGH", "MEDIUM", "LOW"]

HealthCheckScoreBand = Literal[
    "Kebiasaan Terjaga Baik",
    "Cukup Terarah",
    "Perlu Penyesuaian Ringan",
    "Fokus Membangun Dasar",
]


class HealthCheckIndicator(BaseModel):
    """Single explainable Financial Health Check indicator result."""

    model_config = ConfigDict(extra="forbid")

    key: HealthCheckIndicatorKey
    title: str
    status: HealthCheckIndicatorStatus
    score: int | None = Field(default=None, ge=0, le=100)
    effective_weight: float | None = Field(default=None, ge=0.0, le=1.0)
    metric_value: float | None = None
    metric_unit: str
    metric_label: str
    explanation: str
    formula_basis: str
    limitations: list[str] = Field(default_factory=list)


class HealthCheckRecommendation(BaseModel):
    """Actionable next-step guidance mapped to an allowlisted internal target."""

    model_config = ConfigDict(extra="forbid")

    key: str
    title: str
    description: str
    action_target: HealthCheckActionTarget
    priority: HealthCheckRecommendationPriority


class HealthCheckResult(BaseModel):
    """Deterministic, read-only Financial Health Check evaluation envelope data."""

    model_config = ConfigDict(extra="forbid")

    algorithm_version: Literal["HEALTH_CHECK_V1"] = "HEALTH_CHECK_V1"
    as_of_date: calendar_date
    period_id: UUID | None = None
    period_name: str | None = None
    evaluation_start_date: calendar_date | None = None
    evaluation_end_date: calendar_date | None = None
    readiness_status: HealthCheckReadinessStatus
    confirmed_days: int = Field(ge=0)
    elapsed_days: int = Field(ge=0)
    detail_confirmed_days: int = Field(ge=0)
    summary_confirmed_days: int = Field(ge=0)
    unconfirmed_days: int = Field(ge=0)
    overall_score: int | None = Field(default=None, ge=0, le=100)
    score_band: HealthCheckScoreBand | None = None
    score_suppressed: bool
    has_limitation_banner: bool
    suppression_reason: str | None = None
    summary_explanation: str
    indicators: list[HealthCheckIndicator]
    limitations: list[str] = Field(default_factory=list)
    recommendations: list[HealthCheckRecommendation] = Field(default_factory=list)


class HealthCheckEnvelope(BaseModel):
    """Standard API envelope for Financial Health Check responses."""

    model_config = ConfigDict(extra="forbid")

    success: Literal[True] = True
    message: str
    data: HealthCheckResult
