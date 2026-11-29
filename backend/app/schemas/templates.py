from __future__ import annotations

from datetime import datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, StrictInt, field_validator, model_validator

from app.schemas.pagination import ListEnvelope

_INT64_MAX = 2**63 - 1
_MAX_TEMPLATE_NAME_LENGTH = 120


def normalize_template_name(value: str) -> str:
    return value.strip().lower()


class Template(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    name: str
    category_id: UUID
    suggested_amount: StrictInt | None = Field(default=None, ge=1, le=_INT64_MAX)
    last_used_at: datetime | None = None
    use_count: StrictInt = Field(ge=0)


class TemplateCreate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    name: str
    category_id: UUID
    suggested_amount: StrictInt | None = Field(default=None, ge=1, le=_INT64_MAX)

    @field_validator("name")
    @classmethod
    def validate_name(cls, value: str) -> str:
        trimmed = value.strip()
        if not trimmed or len(trimmed) > _MAX_TEMPLATE_NAME_LENGTH:
            raise ValueError(
                f"Template name must be non-blank and at most {_MAX_TEMPLATE_NAME_LENGTH} characters"
            )
        return trimmed

    @model_validator(mode="after")
    def reject_explicit_null_suggested_amount(self) -> "TemplateCreate":
        if "suggested_amount" in self.model_fields_set and self.suggested_amount is None:
            raise ValueError("suggested_amount cannot be null")
        return self


class TemplateUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    name: str | None = None
    category_id: UUID | None = None
    suggested_amount: StrictInt | None = Field(default=None, ge=1, le=_INT64_MAX)

    @field_validator("name")
    @classmethod
    def validate_name(cls, value: str | None) -> str | None:
        if value is None:
            return None
        trimmed = value.strip()
        if not trimmed or len(trimmed) > _MAX_TEMPLATE_NAME_LENGTH:
            raise ValueError(
                f"Template name must be non-blank and at most {_MAX_TEMPLATE_NAME_LENGTH} characters"
            )
        return trimmed

    @model_validator(mode="after")
    def reject_explicit_nulls(self) -> "TemplateUpdate":
        for field_name in ("name", "category_id", "suggested_amount"):
            if field_name in self.model_fields_set and getattr(self, field_name) is None:
                raise ValueError(f"{field_name} cannot be null")
        return self


class TemplateEnvelope(BaseModel):
    model_config = ConfigDict(extra="forbid")

    success: Literal[True] = True
    message: str
    data: Template


TemplateListEnvelope = ListEnvelope[Template]
