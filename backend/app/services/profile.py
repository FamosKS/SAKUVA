from __future__ import annotations

from collections.abc import Sequence
from dataclasses import dataclass
from uuid import UUID

from app.core.postgrest import PostgRESTClient
from app.repositories.consents import create_consent, list_consents
from app.repositories.profiles import get_profile, upsert_profile
from app.schemas.identity import Profile
from app.schemas.pagination import PaginationParams
from app.schemas.profile import (
    UNDER_18_AGE_GROUPS,
    UNDER_18_POLICY_VALIDATION_NOTE,
    ConsentCreate,
    ConsentRecord,
    ProfileUpdate,
)


@dataclass(frozen=True)
class ConsentGateStatus:
    """Fail-closed consent gate evaluation aligned with P11-D08."""

    is_satisfied: bool
    profile_missing: bool
    requires_guardian_acknowledgement: bool
    missing_consents: tuple[str, ...]
    requires_institutional_legal_validation: bool = True
    validation_note: str = UNDER_18_POLICY_VALIDATION_NOTE


def is_under_18_age_group(age_group: str | None) -> bool:
    if age_group is None:
        return False
    return age_group.strip().lower() in UNDER_18_AGE_GROUPS


def evaluate_consent_gate(
    profile: Profile | None,
    consents: Sequence[ConsentRecord],
) -> ConsentGateStatus:
    """Evaluate fail-closed consent readiness per P11-D08.

    - Requires an accepted ``privacy_notice`` record for every user.
    - Requires an accepted ``guardian_acknowledgement`` record when the
      profile age_group indicates an under-18 user (e.g. ``17-18``).
    - Fails closed if the profile is missing or the latest record for a
      required consent type is declined/revoked/absent.
    """
    latest_by_type: dict[str, ConsentRecord] = {}
    for record in consents:
        key = record.consent_type.strip().lower()
        existing = latest_by_type.get(key)
        if existing is None or (record.recorded_at, str(record.id)) > (
            existing.recorded_at,
            str(existing.id),
        ):
            latest_by_type[key] = record

    missing: list[str] = []
    privacy_record = latest_by_type.get("privacy_notice")
    if privacy_record is None or privacy_record.status.strip().lower() != "accepted":
        missing.append("privacy_notice")

    profile_missing = profile is None
    requires_guardian = is_under_18_age_group(profile.age_group if profile else None)
    if requires_guardian:
        guardian_record = latest_by_type.get("guardian_acknowledgement")
        if guardian_record is None or guardian_record.status.strip().lower() != "accepted":
            missing.append("guardian_acknowledgement")

    is_satisfied = (not profile_missing) and (not missing)
    return ConsentGateStatus(
        is_satisfied=is_satisfied,
        profile_missing=profile_missing,
        requires_guardian_acknowledgement=requires_guardian,
        missing_consents=tuple(missing),
    )


async def get_caller_profile(client: PostgRESTClient, user_id: UUID) -> Profile:
    return await get_profile(client, user_id)


async def upsert_caller_profile(
    client: PostgRESTClient,
    user_id: UUID,
    payload: ProfileUpdate,
) -> Profile:
    updates = payload.model_dump(exclude_unset=True)
    return await upsert_profile(client, user_id, updates)


async def list_caller_consents(
    client: PostgRESTClient,
    user_id: UUID,
    pagination: PaginationParams,
) -> list[ConsentRecord]:
    return await list_consents(client, user_id, pagination)


async def record_caller_consent(
    client: PostgRESTClient,
    user_id: UUID,
    payload: ConsentCreate,
) -> ConsentRecord:
    return await create_consent(client, user_id, payload)
