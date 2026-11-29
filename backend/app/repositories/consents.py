from __future__ import annotations

from uuid import UUID

from app.core.errors import UpstreamUnavailableError
from app.core.postgrest import PostgRESTClient
from app.schemas.pagination import PaginationParams
from app.schemas.profile import ConsentCreate, ConsentRecord

_CONSENT_SELECT = "id,consent_type,status,policy_version,recorded_at"


async def list_consents(
    client: PostgRESTClient,
    user_id: UUID,
    pagination: PaginationParams,
) -> list[ConsentRecord]:
    response = await client.get(
        "/consent_records",
        params={
            "user_id": f"eq.{user_id}",
            "select": _CONSENT_SELECT,
            "order": "recorded_at.desc,id.desc",
            "offset": str(pagination.offset),
            "limit": str(pagination.limit),
        },
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()
    return [ConsentRecord.model_validate(row) for row in rows]


async def create_consent(
    client: PostgRESTClient,
    user_id: UUID,
    payload: ConsentCreate,
) -> ConsentRecord:
    response = await client.post(
        "/consent_records",
        params={"select": _CONSENT_SELECT},
        json={
            "user_id": str(user_id),
            "consent_type": payload.consent_type,
            "status": payload.status,
            "policy_version": payload.policy_version,
        },
        prefer="return=representation",
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list) or not rows:
        raise UpstreamUnavailableError()
    return ConsentRecord.model_validate(rows[0])
