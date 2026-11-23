from datetime import datetime
from uuid import UUID

from pydantic import BaseModel, ConfigDict


class Profile(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    display_name: str | None = None
    education_level: str | None = None
    age_group: str | None = None
    created_at: datetime


class VerifiedIdentity(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    role: str
    profile: Profile
