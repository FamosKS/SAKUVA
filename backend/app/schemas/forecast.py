from __future__ import annotations

from datetime import date, datetime
from typing import Any, Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, StrictInt

ForecastDataQuality = Literal["HIGH", "MEDIUM", "LOW", "INSUFFICIENT"]
ForecastTrendStatus = Literal["INSUFFICIENT_HISTORY", "NEW_BASELINE", "INSUFFICIENT"]


class ForecastRunRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    period_id: UUID
    as_of_date: date


class Forecast(BaseModel):
    model_config = ConfigDict(extra="forbid")

    period_id: UUID
    as_of_date: date
    algorithm_version: str
    data_quality: ForecastDataQuality
    confirmed_days_current_window: StrictInt = Field(ge=0, le=7)
    confirmed_days_previous_window: StrictInt | None = Field(default=None, ge=0, le=7)
    trend_status: ForecastTrendStatus | None
    current_ma7: StrictInt | None
    previous_ma7: StrictInt | None
    trend_change_percent: float | None
    actual_expenses_to_date: StrictInt
    remaining_days: StrictInt = Field(ge=0)
    projected_period_expenses: StrictInt | None
    budget_total: StrictInt | None
    projected_budget_variance: StrictInt | None
    current_available_balance: StrictInt
    projected_ending_balance: StrictInt | None
    cash_runway_days: float | None = Field(default=None, ge=0)
    assumptions: list[str]
    calculated_at: datetime

    @classmethod
    def from_db_row(cls, row: dict[str, Any]) -> "Forecast":
        raw_result = row.get("result")
        payload: dict[str, Any] = dict(raw_result) if isinstance(raw_result, dict) else {}
        payload["period_id"] = row.get("period_id", payload.get("period_id"))
        payload["as_of_date"] = row.get("as_of_date", payload.get("as_of_date"))
        payload["data_quality"] = row.get("data_quality", payload.get("data_quality"))
        payload["algorithm_version"] = row.get(
            "algorithm_version",
            payload.get("algorithm_version"),
        )
        payload["calculated_at"] = row.get("calculated_at", payload.get("calculated_at"))
        return cls.model_validate(payload)


class ForecastEnvelope(BaseModel):
    model_config = ConfigDict(extra="forbid")

    success: bool = True
    message: str
    data: Forecast


class ForecastListEnvelope(BaseModel):
    model_config = ConfigDict(extra="forbid")

    success: bool = True
    message: str
    data: list[Forecast]
