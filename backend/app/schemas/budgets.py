from __future__ import annotations

from typing import Annotated, Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, StrictInt, model_validator

from app.schemas.pagination import ListEnvelope

_INT64_MAX = 2**63 - 1


class Budget(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    period_id: UUID
    category_id: UUID | None = None
    budget_amount: StrictInt = Field(ge=1, le=_INT64_MAX)


class BudgetCreate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    period_id: UUID
    category_id: UUID | None = None
    budget_amount: StrictInt = Field(ge=1, le=_INT64_MAX)


class BudgetUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    period_id: UUID | None = None
    category_id: UUID | None = None
    budget_amount: StrictInt | None = Field(default=None, ge=1, le=_INT64_MAX)

    @model_validator(mode="after")
    def reject_non_nullable_nulls(self) -> "BudgetUpdate":
        for field_name in ("period_id", "budget_amount"):
            if field_name in self.model_fields_set and getattr(self, field_name) is None:
                raise ValueError(f"{field_name} cannot be null")
        return self


class ConfiguredBudgetStatus(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    period_id: UUID
    category_id: UUID | None
    configured: Literal[True] = True
    budget_amount: StrictInt = Field(ge=1, le=_INT64_MAX)
    actual_expense: StrictInt = Field(ge=0, le=_INT64_MAX)
    utilization: float = Field(ge=0.0)


class UnconfiguredBudgetStatus(BaseModel):
    model_config = ConfigDict(extra="forbid")

    period_id: UUID
    category_id: UUID | None
    configured: Literal[False] = False
    budget_amount: None
    actual_expense: StrictInt = Field(ge=0, le=_INT64_MAX)
    utilization: None


BudgetStatus = Annotated[
    ConfiguredBudgetStatus | UnconfiguredBudgetStatus,
    Field(discriminator="configured"),
]


class BudgetEnvelope(BaseModel):
    model_config = ConfigDict(extra="forbid")

    success: Literal[True] = True
    message: str
    data: Budget


BudgetListEnvelope = ListEnvelope[BudgetStatus]
