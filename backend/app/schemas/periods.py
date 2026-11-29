from __future__ import annotations

from datetime import date
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, StrictInt, field_validator, model_validator

from app.schemas.pagination import ListEnvelope

ALLOWED_PERIOD_STATUSES = frozenset({"ACTIVE", "CLOSED", "ARCHIVED"})
_INT64_MIN = -(2**63)
_INT64_MAX = 2**63 - 1


class Period(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    name: str
    start_date: date
    end_date: date
    opening_balance: StrictInt = Field(ge=_INT64_MIN, le=_INT64_MAX)
    status: str


class PeriodCreate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    name: str
    start_date: date
    end_date: date
    opening_balance: StrictInt = Field(ge=_INT64_MIN, le=_INT64_MAX)

    @field_validator("name")
    @classmethod
    def validate_name(cls, value: str) -> str:
        trimmed = value.strip()
        if not trimmed or len(trimmed) > 120:
            raise ValueError("Period name must be non-blank and at most 120 characters")
        return trimmed

    @model_validator(mode="after")
    def validate_dates(self) -> "PeriodCreate":
        if self.end_date < self.start_date:
            raise ValueError("end_date must be greater than or equal to start_date")
        return self


class PeriodUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    name: str | None = None
    start_date: date | None = None
    end_date: date | None = None
    opening_balance: StrictInt | None = Field(default=None, ge=_INT64_MIN, le=_INT64_MAX)
    status: str | None = None

    @field_validator("name")
    @classmethod
    def validate_name(cls, value: str | None) -> str | None:
        if value is None:
            return None
        trimmed = value.strip()
        if not trimmed or len(trimmed) > 120:
            raise ValueError("Period name must be non-blank and at most 120 characters")
        return trimmed

    @field_validator("status")
    @classmethod
    def validate_status(cls, value: str | None) -> str | None:
        if value is None:
            return None
        normalized = value.strip().upper()
        if normalized not in ALLOWED_PERIOD_STATUSES:
            raise ValueError("Unsupported period status")
        return normalized

    @model_validator(mode="after")
    def validate_partial_constraints(self) -> "PeriodUpdate":
        for field_name in ("name", "start_date", "end_date", "opening_balance", "status"):
            if field_name in self.model_fields_set and getattr(self, field_name) is None:
                raise ValueError(f"{field_name} cannot be null")
        if (
            self.start_date is not None
            and self.end_date is not None
            and self.end_date < self.start_date
        ):
            raise ValueError("end_date must be greater than or equal to start_date")
        return self


class PeriodEnvelope(BaseModel):
    model_config = ConfigDict(extra="forbid")

    success: Literal[True] = True
    message: str
    data: Period


PeriodListEnvelope = ListEnvelope[Period]
