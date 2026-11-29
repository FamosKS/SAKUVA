from __future__ import annotations

from datetime import datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, field_validator

from app.schemas.identity import Profile
from app.schemas.pagination import ListEnvelope

ALLOWED_CONSENT_TYPES = frozenset({"privacy_notice", "guardian_acknowledgement"})
ALLOWED_CONSENT_STATUSES = frozenset({"accepted", "declined", "revoked"})
UNDER_18_AGE_GROUPS = frozenset({"17-18", "under-18", "<18"})
UNDER_18_POLICY_VALIDATION_NOTE = (
    "Under-18 consent policy requires institutional and legal validation "
    "before any real-user pilot."
)


class ProfileUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    display_name: str | None = None
    education_level: str | None = None
    age_group: str | None = None

    @field_validator("display_name", "education_level", "age_group")
    @classmethod
    def validate_optional_text(cls, value: str | None) -> str | None:
        if value is None:
            return None
        trimmed = value.strip()
        if not trimmed:
            raise ValueError("Field cannot be blank")
        if len(trimmed) > 120:
            raise ValueError("Field exceeds maximum length")
        return trimmed


class ProfileEnvelope(BaseModel):
    model_config = ConfigDict(extra="forbid")

    success: Literal[True] = True
    message: str
    data: Profile


class ConsentCreate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    consent_type: str
    status: str
    policy_version: str

    @field_validator("consent_type")
    @classmethod
    def validate_consent_type(cls, value: str) -> str:
        normalized = value.strip().lower()
        if normalized not in ALLOWED_CONSENT_TYPES:
            raise ValueError("Unsupported consent_type")
        return normalized

    @field_validator("status")
    @classmethod
    def validate_status(cls, value: str) -> str:
        normalized = value.strip().lower()
        if normalized not in ALLOWED_CONSENT_STATUSES:
            raise ValueError("Unsupported consent status")
        return normalized

    @field_validator("policy_version")
    @classmethod
    def validate_policy_version(cls, value: str) -> str:
        trimmed = value.strip()
        if not trimmed or len(trimmed) > 40:
            raise ValueError("Invalid policy_version")
        return trimmed


class ConsentRecord(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    consent_type: str
    status: str
    policy_version: str
    recorded_at: datetime


class ConsentEnvelope(BaseModel):
    model_config = ConfigDict(extra="forbid")

    success: Literal[True] = True
    message: str
    data: ConsentRecord


ConsentListEnvelope = ListEnvelope[ConsentRecord]
