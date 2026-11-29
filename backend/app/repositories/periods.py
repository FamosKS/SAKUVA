from __future__ import annotations

from datetime import date
from typing import Any
from uuid import UUID

from app.core.errors import NotFoundError, UpstreamUnavailableError
from app.core.postgrest import PostgRESTClient
from app.schemas.pagination import PaginationParams
from app.schemas.periods import Period, PeriodCreate

_PERIOD_SELECT = "id,name,start_date,end_date,opening_balance,status"


async def list_periods(
    client: PostgRESTClient,
    user_id: UUID,
    pagination: PaginationParams,
) -> list[Period]:
    response = await client.get(
        "/financial_periods",
        params={
            "user_id": f"eq.{user_id}",
            "select": _PERIOD_SELECT,
            "order": "start_date.desc,id.desc",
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
    return [Period.model_validate(row) for row in rows]


async def list_overlapping_periods(
    client: PostgRESTClient,
    user_id: UUID,
    *,
    start_date: date,
    end_date: date,
    exclude_period_id: UUID | None = None,
) -> list[Period]:
    params: dict[str, str] = {
        "user_id": f"eq.{user_id}",
        "start_date": f"lte.{end_date.isoformat()}",
        "end_date": f"gte.{start_date.isoformat()}",
        "select": _PERIOD_SELECT,
        "limit": "1",
    }
    if exclude_period_id is not None:
        params["id"] = f"neq.{exclude_period_id}"

    response = await client.get("/financial_periods", params=params)
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()
    return [Period.model_validate(row) for row in rows]


async def get_period(
    client: PostgRESTClient,
    user_id: UUID,
    period_id: UUID,
) -> Period:
    response = await client.get(
        "/financial_periods",
        params={
            "id": f"eq.{period_id}",
            "user_id": f"eq.{user_id}",
            "select": _PERIOD_SELECT,
        },
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list) or not rows:
        raise NotFoundError("Financial period not found")
    return Period.model_validate(rows[0])


async def create_period(
    client: PostgRESTClient,
    user_id: UUID,
    payload: PeriodCreate,
) -> Period:
    response = await client.post(
        "/financial_periods",
        params={"select": _PERIOD_SELECT},
        json={
            "user_id": str(user_id),
            "name": payload.name,
            "start_date": payload.start_date.isoformat(),
            "end_date": payload.end_date.isoformat(),
            "opening_balance": payload.opening_balance,
        },
        prefer="return=representation",
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list) or not rows:
        raise UpstreamUnavailableError()
    return Period.model_validate(rows[0])


async def update_period(
    client: PostgRESTClient,
    user_id: UUID,
    period_id: UUID,
    updates: dict[str, Any],
) -> Period:
    serialized: dict[str, Any] = {}
    for key, value in updates.items():
        serialized[key] = value.isoformat() if isinstance(value, date) else value

    response = await client.patch(
        "/financial_periods",
        params={
            "id": f"eq.{period_id}",
            "user_id": f"eq.{user_id}",
            "select": _PERIOD_SELECT,
        },
        json=serialized,
        prefer="return=representation",
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list) or not rows:
        raise NotFoundError("Financial period not found")
    return Period.model_validate(rows[0])


async def delete_period(
    client: PostgRESTClient,
    user_id: UUID,
    period_id: UUID,
) -> None:
    response = await client.delete(
        "/financial_periods",
        params={
            "id": f"eq.{period_id}",
            "user_id": f"eq.{user_id}",
            "select": "id",
        },
        prefer="return=representation",
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list) or not rows:
        raise NotFoundError("Financial period not found")
