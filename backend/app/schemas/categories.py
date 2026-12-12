from __future__ import annotations

from typing import Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, StrictBool, field_validator, model_validator

from app.schemas.pagination import ListEnvelope

CategoryTransactionType = Literal["INCOME", "EXPENSE"]


class Category(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    name: str
    transaction_type: CategoryTransactionType
    is_active: bool
    is_system: bool = False


class CategoryCreate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    name: str
    transaction_type: CategoryTransactionType

    @field_validator("name")
    @classmethod
    def validate_name(cls, value: str) -> str:
        trimmed = value.strip()
        if not trimmed or len(trimmed) > 100:
            raise ValueError("Category name must be non-blank and at most 100 characters")
        return trimmed


class CategoryUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    name: str | None = None
    transaction_type: CategoryTransactionType | None = None
    is_active: StrictBool | None = None

    @field_validator("name")
    @classmethod
    def validate_name(cls, value: str | None) -> str | None:
        if value is None:
            return None
        trimmed = value.strip()
        if not trimmed or len(trimmed) > 100:
            raise ValueError("Category name must be non-blank and at most 100 characters")
        return trimmed

    @model_validator(mode="after")
    def reject_explicit_nulls(self) -> "CategoryUpdate":
        for field_name in ("name", "transaction_type", "is_active"):
            if field_name in self.model_fields_set and getattr(self, field_name) is None:
                raise ValueError(f"{field_name} cannot be null")
        return self


class CategoryEnvelope(BaseModel):
    model_config = ConfigDict(extra="forbid")

    success: Literal[True] = True
    message: str
    data: Category


CategoryListEnvelope = ListEnvelope[Category]
