from __future__ import annotations

from uuid import UUID

from app.core.errors import ConflictError, DomainValidationError
from app.core.postgrest import PostgRESTClient
from app.repositories.periods import (
    create_period,
    delete_period,
    get_period,
    list_overlapping_periods,
    list_periods,
    update_period,
)
from app.schemas.pagination import PaginationParams
from app.schemas.periods import Period, PeriodCreate, PeriodUpdate


async def list_caller_periods(
    client: PostgRESTClient,
    user_id: UUID,
    pagination: PaginationParams,
) -> list[Period]:
    return await list_periods(client, user_id, pagination)


async def get_caller_period(
    client: PostgRESTClient,
    user_id: UUID,
    period_id: UUID,
) -> Period:
    return await get_period(client, user_id, period_id)


async def create_caller_period(
    client: PostgRESTClient,
    user_id: UUID,
    payload: PeriodCreate,
) -> Period:
    if payload.end_date < payload.start_date:
        raise DomainValidationError("end_date must be greater than or equal to start_date")

    overlapping = await list_overlapping_periods(
        client,
        user_id,
        start_date=payload.start_date,
        end_date=payload.end_date,
    )
    if overlapping:
        raise ConflictError("Financial period dates overlap an existing period")

    return await create_period(client, user_id, payload)


async def update_caller_period(
    client: PostgRESTClient,
    user_id: UUID,
    period_id: UUID,
    payload: PeriodUpdate,
) -> Period:
    existing = await get_period(client, user_id, period_id)
    updates = payload.model_dump(exclude_unset=True)
    if not updates:
        return existing

    merged_start = updates.get("start_date", existing.start_date)
    merged_end = updates.get("end_date", existing.end_date)
    if merged_end < merged_start:
        raise DomainValidationError("end_date must be greater than or equal to start_date")

    if "start_date" in updates or "end_date" in updates:
        overlapping = await list_overlapping_periods(
            client,
            user_id,
            start_date=merged_start,
            end_date=merged_end,
            exclude_period_id=period_id,
        )
        if overlapping:
            raise ConflictError("Financial period dates overlap an existing period")

    return await update_period(client, user_id, period_id, updates)


async def delete_caller_period(
    client: PostgRESTClient,
    user_id: UUID,
    period_id: UUID,
) -> None:
    await delete_period(client, user_id, period_id)
