from __future__ import annotations

from datetime import date, datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, StrictInt, field_validator, model_validator

from app.schemas.categories import Category
from app.schemas.pagination import ListEnvelope

_INT64_MAX = 2**63 - 1
_MAX_NOTE_LENGTH = 500
_MAX_ENTRY_MODE_LENGTH = 40
_RESERVED_EXPENSE_ENTRY_MODES = frozenset({"DAILY_SUMMARY"})


def _normalize_optional_note(value: str | None) -> str | None:
    if value is None:
        return None
    trimmed = value.strip()
    if not trimmed:
        return None
    if len(trimmed) > _MAX_NOTE_LENGTH:
        raise ValueError(f"Note must be at most {_MAX_NOTE_LENGTH} characters")
    return trimmed


class IncomeTransaction(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    period_id: UUID
    category_id: UUID
    amount: StrictInt = Field(ge=1, le=_INT64_MAX)
    transaction_date: date
    note: str | None = None
    created_at: datetime


class TransactionCreate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    period_id: UUID
    category_id: UUID
    amount: StrictInt = Field(ge=1, le=_INT64_MAX)
    transaction_date: date
    note: str | None = None

    @field_validator("note")
    @classmethod
    def validate_note(cls, value: str | None) -> str | None:
        return _normalize_optional_note(value)


class TransactionUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    period_id: UUID | None = None
    category_id: UUID | None = None
    amount: StrictInt | None = Field(default=None, ge=1, le=_INT64_MAX)
    transaction_date: date | None = None
    note: str | None = None

    @field_validator("note")
    @classmethod
    def validate_note(cls, value: str | None) -> str | None:
        return _normalize_optional_note(value)

    @model_validator(mode="after")
    def reject_non_nullable_nulls(self) -> "TransactionUpdate":
        for field_name in ("period_id", "category_id", "amount", "transaction_date"):
            if field_name in self.model_fields_set and getattr(self, field_name) is None:
                raise ValueError(f"{field_name} cannot be null")
        return self


class IncomeEnvelope(BaseModel):
    model_config = ConfigDict(extra="forbid")

    success: Literal[True] = True
    message: str
    data: IncomeTransaction


IncomeListEnvelope = ListEnvelope[IncomeTransaction]


class ExpenseTransaction(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    period_id: UUID
    category_id: UUID
    amount: StrictInt = Field(ge=1, le=_INT64_MAX)
    transaction_date: date
    note: str | None = None
    entry_mode: str
    created_at: datetime


class ExpenseCreate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    period_id: UUID
    category_id: UUID
    amount: StrictInt = Field(ge=1, le=_INT64_MAX)
    transaction_date: date
    description: str | None = None
    entry_mode: str = "QUICK_ADD"
    template_id: UUID | None = None

    @field_validator("description")
    @classmethod
    def validate_description(cls, value: str | None) -> str | None:
        return _normalize_optional_note(value)

    @field_validator("entry_mode")
    @classmethod
    def validate_entry_mode(cls, value: str) -> str:
        normalized = value.strip().upper()
        if not normalized or len(normalized) > _MAX_ENTRY_MODE_LENGTH:
            raise ValueError("entry_mode must be non-blank and at most 40 characters")
        if normalized in _RESERVED_EXPENSE_ENTRY_MODES:
            raise ValueError("DAILY_SUMMARY is reserved for daily expense summaries")
        return normalized


class ExpenseCreated(BaseModel):
    model_config = ConfigDict(extra="forbid")

    transaction_id: UUID
    amount: StrictInt = Field(ge=1, le=_INT64_MAX)
    category: Category
    transaction_date: date
    entry_mode: str
    created_at: datetime


class ExpenseEnvelope(BaseModel):
    model_config = ConfigDict(extra="forbid")

    success: Literal[True] = True
    message: str
    data: ExpenseTransaction


ExpenseListEnvelope = ListEnvelope[ExpenseTransaction]


class ExpenseCreatedEnvelope(BaseModel):
    model_config = ConfigDict(extra="forbid")

    success: Literal[True] = True
    message: str
    data: ExpenseCreated
