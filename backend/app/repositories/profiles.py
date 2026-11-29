from __future__ import annotations

from typing import Any
from uuid import UUID

from app.core.errors import UpstreamUnavailableError
from app.core.postgrest import PostgRESTClient
from app.schemas.identity import Profile

_PROFILE_SELECT = "id,display_name,education_level,age_group,created_at"


class ProfileNotFoundError(Exception):
    """Raised when an authenticated caller has no public.profiles record."""


async def get_profile(client: PostgRESTClient, user_id: UUID) -> Profile:
    response = await client.get(
        "/profiles",
        params={
            "id": f"eq.{user_id}",
            "select": _PROFILE_SELECT,
        },
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not rows:
        raise ProfileNotFoundError()
    return Profile.model_validate(rows[0])


async def upsert_profile(
    client: PostgRESTClient,
    user_id: UUID,
    updates: dict[str, Any],
) -> Profile:
    payload: dict[str, Any] = {"id": str(user_id), **updates}
    response = await client.post(
        "/profiles",
        params={
            "on_conflict": "id",
            "select": _PROFILE_SELECT,
        },
        json=payload,
        prefer="resolution=merge-duplicates,return=representation",
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list) or not rows:
        raise UpstreamUnavailableError()
    return Profile.model_validate(rows[0])
