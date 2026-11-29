from __future__ import annotations

from datetime import date, datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, StrictInt, field_validator

_INT64_MAX = 2**63 - 1
_MAX_NOTE_LENGTH = 500

TrackingStatus = Literal[
    "COMPLETE",
    "NO_SPENDING",
    "DAILY_SUMMARY",
    "INCOMPLETE",
    "UNKNOWN",
]


def _normalize_optional_summary_note(value: str | None) -> str | None:
    if value is None:
        return None
    trimmed = value.strip()
    if not trimmed:
        return None
    if len(trimmed) > _MAX_NOTE_LENGTH:
        raise ValueError(f"Note must be at most {_MAX_NOTE_LENGTH} characters")
    return trimmed


class DailyTrackingRecord(BaseModel):
    model_config = ConfigDict(extra="forbid")

    period_id: UUID
    tracking_date: date
    status: TrackingStatus
    confirmed_at: datetime | None = None


class DailySummary(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    period_id: UUID
    tracking_date: date
    total_amount: StrictInt = Field(ge=1, le=_INT64_MAX)
    note: str | None = None


class DailySummaryCreate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    period_id: UUID
    total_amount: StrictInt = Field(ge=1, le=_INT64_MAX)
    note: str | None = None

    @field_validator("note")
    @classmethod
    def validate_note(cls, value: str | None) -> str | None:
        return _normalize_optional_summary_note(value)


class DailyTrackingUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    status: TrackingStatus


class DailyDetailTracking(BaseModel):
    model_config = ConfigDict(extra="forbid")

    tracking_date: date
    status: Literal["COMPLETE", "NO_SPENDING"]
    confirmed_at: datetime
    detail_transaction_ids: list[UUID]


class DailySummaryTracking(BaseModel):
    model_config = ConfigDict(extra="forbid")

    tracking_date: date
    status: Literal["DAILY_SUMMARY"] = "DAILY_SUMMARY"
    confirmed_at: datetime
    summary: DailySummary


class DailyUnconfirmedTracking(BaseModel):
    model_config = ConfigDict(extra="forbid")

    tracking_date: date
    status: Literal["INCOMPLETE", "UNKNOWN"]
    confirmed_at: None


DailyTracking = DailyDetailTracking | DailySummaryTracking | DailyUnconfirmedTracking


class DailyTrackingEnvelope(BaseModel):
    model_config = ConfigDict(extra="forbid")

    success: Literal[True] = True
    message: str
    data: DailyTracking


class DailySummaryEnvelope(BaseModel):
    model_config = ConfigDict(extra="forbid")

    success: Literal[True] = True
    message: str
    data: DailySummary
