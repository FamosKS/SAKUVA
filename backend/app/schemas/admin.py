from __future__ import annotations

from datetime import datetime
from decimal import Decimal, InvalidOperation
import math
from typing import Any, Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator

from app.core.errors import DomainValidationError, NotFoundError
from app.schemas.learning import (
    ALLOWED_BEHAVIOR_RULE_CONTEXT_KEYS,
    ALLOWED_FORECAST_QUALITY_CONTEXT_KEYS,
    ActionTarget,
    GuidanceContextType,
    LearningModule,
    LessonDetail,
)


class LearningModuleWrite(BaseModel):
    model_config = ConfigDict(extra="forbid")

    title: str = Field(min_length=1, max_length=200)
    description: str | None = Field(default=None, max_length=1000)
    is_published: bool

    @field_validator("title")
    @classmethod
    def _clean_title(cls, value: str) -> str:
        cleaned = value.strip()
        if not cleaned:
            raise ValueError("title must not be blank")
        return cleaned

    @field_validator("description")
    @classmethod
    def _clean_description(cls, value: str | None) -> str | None:
        if value is None:
            return None
        cleaned = value.strip()
        return cleaned if cleaned else None


class GuidanceContextMappingWrite(BaseModel):
    model_config = ConfigDict(extra="forbid")

    context_type: GuidanceContextType
    context_key: str = Field(min_length=1, max_length=100)

    @model_validator(mode="after")
    def _validate_allowlisted_pair(self) -> GuidanceContextMappingWrite:
        cleaned = self.context_key.strip().upper()
        if self.context_type == "BEHAVIOR_RULE":
            if cleaned not in ALLOWED_BEHAVIOR_RULE_CONTEXT_KEYS:
                raise ValueError(
                    "context_key is not an allowlisted BEHAVIOR_RULE key"
                )
        elif self.context_type == "FORECAST_QUALITY":
            if cleaned not in ALLOWED_FORECAST_QUALITY_CONTEXT_KEYS:
                raise ValueError(
                    "context_key is not an allowlisted FORECAST_QUALITY key"
                )
        self.context_key = cleaned
        return self


class LessonWrite(BaseModel):
    model_config = ConfigDict(extra="forbid")

    module_id: UUID
    title: str = Field(min_length=1, max_length=200)
    content: str = Field(min_length=1, max_length=10000)
    sequence_number: int = Field(ge=1)
    action_target: ActionTarget
    context_mappings: list[GuidanceContextMappingWrite] | None = None

    @field_validator("title", "content")
    @classmethod
    def _clean_required_text(cls, value: str) -> str:
        cleaned = value.strip()
        if not cleaned:
            raise ValueError("field must not be blank")
        return cleaned


class AdminBehaviorRule(BaseModel):
    model_config = ConfigDict(extra="forbid")

    rule_key: str = Field(min_length=1)
    parameters: dict[str, Any]
    version: int = Field(ge=1)
    is_active: bool

    @classmethod
    def from_db_row(cls, row: dict[str, Any]) -> AdminBehaviorRule:
        raw_version = row.get("version")
        try:
            version_int = int(str(raw_version).strip())
        except (TypeError, ValueError) as exc:
            raise ValueError("Invalid behavior rule version") from exc
        raw_params = row.get("parameters")
        params = dict(raw_params) if isinstance(raw_params, dict) else {}
        return cls(
            rule_key=str(row["rule_key"]),
            parameters=params,
            version=version_int,
            is_active=bool(row.get("is_active")),
        )


class BehaviorRuleUpdate(BaseModel):
    """Concurrency-safe behavior rule update payload (C-03 / approved P5-D06)."""

    model_config = ConfigDict(extra="forbid", allow_inf_nan=False)

    expected_version: int = Field(ge=1)
    parameters: dict[str, Any] | None = None
    is_active: bool | None = None

    @field_validator("expected_version", mode="before")
    @classmethod
    def _reject_bool_expected_version(cls, value: Any) -> Any:
        if isinstance(value, bool) or not isinstance(value, int):
            raise ValueError("expected_version must be an integer >= 1")
        return value

    @field_validator("is_active", mode="before")
    @classmethod
    def _strict_bool_is_active(cls, value: Any) -> Any:
        if value is not None and not isinstance(value, bool):
            raise ValueError("is_active must be a boolean")
        return value

    @model_validator(mode="after")
    def _require_at_least_one_field_and_finite_values(self) -> BehaviorRuleUpdate:
        if self.parameters is None and self.is_active is None:
            raise ValueError("At least one of parameters or is_active must be provided")
        if self.parameters is not None:
            if len(self.parameters) == 0:
                raise ValueError("parameters must specify at least one parameter")
            for key, val in self.parameters.items():
                if isinstance(val, float) and not math.isfinite(val):
                    raise ValueError(f"Parameter '{key}' must be a finite number")
        return self


_IMMUTABLE_RULE_SEVERITY: dict[str, str] = {
    "BUDGET_EXCEEDED": "CRITICAL",
    "HIGH_SPENDING_PACE": "WARNING",
    "CATEGORY_SPENDING_SPIKE": "WARNING",
}

_ALLOWED_RULE_KEYS: dict[str, frozenset[str]] = {
    "BUDGET_EXCEEDED": frozenset({"threshold", "severity"}),
    "HIGH_SPENDING_PACE": frozenset(
        {"threshold_gap", "minimum_elapsed_ratio", "severity"}
    ),
    "CATEGORY_SPENDING_SPIKE": frozenset(
        {
            "increase_threshold",
            "min_previous_daily_average",
            "min_current_spending_days",
            "window_days",
            "min_confirmed_days",
            "severity",
        }
    ),
}


def _to_finite_decimal(value: Any, field_name: str) -> Decimal:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise DomainValidationError(f"{field_name} must be a finite number")
    if isinstance(value, float) and not math.isfinite(value):
        raise DomainValidationError(f"{field_name} must be a finite number")
    try:
        dec = Decimal(str(value))
    except InvalidOperation as exc:
        raise DomainValidationError(f"{field_name} must be a finite number") from exc
    if not dec.is_finite():
        raise DomainValidationError(f"{field_name} must be a finite number")
    return dec


def _to_strict_int(value: Any, field_name: str) -> int:
    if isinstance(value, bool) or type(value) is not int:
        raise DomainValidationError(f"{field_name} must be a strict integer")
    return value


def validate_behavior_rule_update(
    rule_key: str,
    payload: BehaviorRuleUpdate,
    *,
    existing_parameters: dict[str, Any] | None = None,
) -> str:
    """Validate behavior rule updates against approved P5-D06 bounds and invariants.

    Returns the normalized rule_key. PostgreSQL RPC `admin_update_behavior_rule`
    remains the authoritative enforcement boundary.
    """
    cleaned_key = rule_key.strip()
    if not cleaned_key or cleaned_key not in _ALLOWED_RULE_KEYS:
        raise NotFoundError("Behavior rule not found")

    if cleaned_key == "BUDGET_EXCEEDED" and payload.is_active is False:
        raise DomainValidationError("BUDGET_EXCEEDED cannot be deactivated")

    if payload.parameters is None:
        return cleaned_key

    allowed = _ALLOWED_RULE_KEYS[cleaned_key]
    for key in payload.parameters:
        if key not in allowed:
            raise DomainValidationError(f"Unknown behavior rule parameter key: {key}")

    if "severity" in payload.parameters:
        sev = payload.parameters["severity"]
        expected_sev = _IMMUTABLE_RULE_SEVERITY[cleaned_key]
        if not isinstance(sev, str) or sev != expected_sev:
            raise DomainValidationError("Rule severity is immutable and cannot be modified")

    params = payload.parameters

    if cleaned_key == "BUDGET_EXCEEDED":
        if "threshold" in params:
            threshold = _to_finite_decimal(params["threshold"], "threshold")
            if threshold < Decimal("1.00") or threshold > Decimal("1.25"):
                raise DomainValidationError("threshold must be between 1.00 and 1.25")

    elif cleaned_key == "HIGH_SPENDING_PACE":
        gap_dec: Decimal | None = None
        min_elapsed_dec: Decimal | None = None
        if "threshold_gap" in params:
            gap_dec = _to_finite_decimal(params["threshold_gap"], "threshold_gap")
        if "minimum_elapsed_ratio" in params:
            min_elapsed_dec = _to_finite_decimal(
                params["minimum_elapsed_ratio"], "minimum_elapsed_ratio"
            )

        effective_gap = gap_dec
        effective_min_elapsed = min_elapsed_dec
        if effective_gap is None and existing_parameters and "threshold_gap" in existing_parameters:
            effective_gap = _to_finite_decimal(
                existing_parameters["threshold_gap"], "threshold_gap"
            )
        if (
            effective_min_elapsed is None
            and existing_parameters
            and "minimum_elapsed_ratio" in existing_parameters
        ):
            effective_min_elapsed = _to_finite_decimal(
                existing_parameters["minimum_elapsed_ratio"], "minimum_elapsed_ratio"
            )

        if (
            effective_gap is not None
            and effective_min_elapsed is not None
            and (effective_gap + effective_min_elapsed) > Decimal("0.90")
        ):
            raise DomainValidationError(
                "threshold_gap + minimum_elapsed_ratio must be <= 0.90"
            )

        if gap_dec is not None and (gap_dec < Decimal("0.10") or gap_dec > Decimal("0.45")):
            raise DomainValidationError("threshold_gap must be between 0.10 and 0.45")
        if min_elapsed_dec is not None and (
            min_elapsed_dec < Decimal("0.15") or min_elapsed_dec > Decimal("0.45")
        ):
            raise DomainValidationError(
                "minimum_elapsed_ratio must be between 0.15 and 0.45"
            )

    elif cleaned_key == "CATEGORY_SPENDING_SPIKE":
        if "window_days" in params:
            win = _to_strict_int(params["window_days"], "window_days")
            if win != 7:
                raise DomainValidationError("window_days is immutable and must remain 7")
        if "min_confirmed_days" in params:
            mcd = _to_strict_int(params["min_confirmed_days"], "min_confirmed_days")
            if mcd != 5:
                raise DomainValidationError(
                    "min_confirmed_days is immutable and must remain 5"
                )
        if "increase_threshold" in params:
            inc = _to_finite_decimal(params["increase_threshold"], "increase_threshold")
            if inc < Decimal("0.15") or inc > Decimal("1.50"):
                raise DomainValidationError(
                    "increase_threshold must be between 0.15 and 1.50"
                )
        if "min_previous_daily_average" in params:
            min_prev = _to_strict_int(
                params["min_previous_daily_average"], "min_previous_daily_average"
            )
            if min_prev < 5000 or min_prev > 100000:
                raise DomainValidationError(
                    "min_previous_daily_average must be an integer between 5000 and 100000"
                )
        if "min_current_spending_days" in params:
            min_days = _to_strict_int(
                params["min_current_spending_days"], "min_current_spending_days"
            )
            if min_days < 2 or min_days > 5:
                raise DomainValidationError(
                    "min_current_spending_days must be an integer between 2 and 5"
                )

    return cleaned_key


class AdminAuditLog(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    admin_id: UUID
    action: str
    resource_type: str
    resource_id: UUID | None = None
    created_at: datetime


class LearningModuleEnvelope(BaseModel):
    model_config = ConfigDict(extra="forbid")

    success: Literal[True] = True
    message: str
    data: LearningModule


class LessonEnvelope(BaseModel):
    model_config = ConfigDict(extra="forbid")

    success: Literal[True] = True
    message: str
    data: LessonDetail


class LessonListEnvelope(BaseModel):
    model_config = ConfigDict(extra="forbid")

    success: Literal[True] = True
    message: str
    data: list[LessonDetail]


class BehaviorRuleEnvelope(BaseModel):
    model_config = ConfigDict(extra="forbid")

    success: Literal[True] = True
    message: str
    data: AdminBehaviorRule


class BehaviorRuleListEnvelope(BaseModel):
    model_config = ConfigDict(extra="forbid")

    success: Literal[True] = True
    message: str
    data: list[AdminBehaviorRule]


class AdminAuditLogListEnvelope(BaseModel):
    model_config = ConfigDict(extra="forbid")

    success: Literal[True] = True
    message: str
    data: list[AdminAuditLog]


AdminTimeWindow = Literal["ALL_TIME", "LAST_7_DAYS", "LAST_30_DAYS"]
AdminSuppressionReason = Literal[
    "COHORT_BELOW_THRESHOLD",
    "COMPLEMENTARY_SUPPRESSION",
]
AdminAnalyticsEndpoint = Literal["overview", "learning"]


class AdminAggregate(BaseModel):
    model_config = ConfigDict(extra="forbid", allow_inf_nan=False)

    metric: str = Field(min_length=1)
    value: int | float | None = None
    cohort_size: int | None = Field(default=None, ge=5)
    suppressed: bool
    suppression_reason: AdminSuppressionReason | None = None
    window: AdminTimeWindow | None = None

    @model_validator(mode="after")
    def _enforce_suppression_invariants(self) -> AdminAggregate:
        if self.suppressed:
            if self.value is not None or self.cohort_size is not None:
                raise ValueError(
                    "Suppressed aggregates must expose null value and null cohort_size"
                )
            if self.suppression_reason is None:
                raise ValueError("Suppressed aggregates must specify suppression_reason")
        else:
            if self.cohort_size is None or self.cohort_size < 5:
                raise ValueError("Unsuppressed aggregates must satisfy cohort_size >= 5")
            if self.suppression_reason is not None:
                raise ValueError("Unsuppressed aggregates must not set suppression_reason")
        return self


class AdminAggregateMeta(BaseModel):
    model_config = ConfigDict(extra="forbid")

    has_suppressed_buckets: bool
    window: AdminTimeWindow


class AdminAggregateListEnvelope(BaseModel):
    model_config = ConfigDict(extra="forbid")

    success: Literal[True] = True
    message: str
    data: list[AdminAggregate]
    meta: AdminAggregateMeta


class AdminAnalyticsResult(BaseModel):
    model_config = ConfigDict(extra="forbid")

    data: list[AdminAggregate]
    meta: AdminAggregateMeta
    rate_limit_headers: dict[str, str]
    correlation_id: UUID
