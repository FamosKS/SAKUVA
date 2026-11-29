from __future__ import annotations

from datetime import date as calendar_date
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, StrictInt

from app.schemas.budgets import BudgetStatus
from app.schemas.pagination import ListEnvelope
from app.schemas.tracking import TrackingStatus

_INT64_MIN = -(2**63)
_INT64_MAX = 2**63 - 1


class DashboardSummary(BaseModel):
    model_config = ConfigDict(extra="forbid")

    period_id: UUID | None = None
    opening_balance: StrictInt | None = Field(default=None, ge=_INT64_MIN, le=_INT64_MAX)
    total_income: StrictInt = Field(ge=0, le=_INT64_MAX)
    total_expense: StrictInt = Field(ge=0, le=_INT64_MAX)
    available_balance: StrictInt = Field(ge=_INT64_MIN, le=_INT64_MAX)
    budget_status: list[BudgetStatus]
    tracking_status: TrackingStatus


class CategoryExpenseTotal(BaseModel):
    model_config = ConfigDict(extra="forbid")

    category_id: UUID
    category_name: str
    total_amount: StrictInt = Field(ge=0, le=_INT64_MAX)


class TrendPoint(BaseModel):
    model_config = ConfigDict(extra="forbid")

    date: calendar_date
    total_expense: StrictInt = Field(ge=0, le=_INT64_MAX)


class DashboardSummaryEnvelope(BaseModel):
    model_config = ConfigDict(extra="forbid")

    success: Literal[True] = True
    message: str
    data: DashboardSummary


CategoryExpenseListEnvelope = ListEnvelope[CategoryExpenseTotal]
TrendPointListEnvelope = ListEnvelope[TrendPoint]
