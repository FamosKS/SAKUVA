from __future__ import annotations

import asyncio
from datetime import date
from uuid import UUID

from app.core.errors import ConflictError, DomainValidationError, NotFoundError
from app.core.postgrest import PostgRESTClient
from app.repositories.dashboard import find_period_covering_date
from app.repositories.periods import get_period
from app.repositories.tracking import (
    call_create_daily_summary,
    call_transition_daily_tracking_status,
    get_summary_for_date,
    get_tracking_for_date,
    list_expense_ids_for_date,
)
from app.schemas.tracking import (
    DailyDetailTracking,
    DailySummary,
    DailySummaryCreate,
    DailySummaryTracking,
    DailyTracking,
    DailyTrackingRecord,
    DailyTrackingUpdate,
    DailyUnconfirmedTracking,
)


async def _build_tracking_response(
    client: PostgRESTClient,
    user_id: UUID,
    record: DailyTrackingRecord,
) -> DailyTracking:
    detail_ids, summary = await asyncio.gather(
        list_expense_ids_for_date(client, user_id, record.tracking_date),
        get_summary_for_date(client, user_id, record.tracking_date),
    )

    if record.status == "DAILY_SUMMARY":
        if summary is None or detail_ids:
            raise ConflictError("Daily summary status is inconsistent with daily records")
        if record.confirmed_at is None:
            raise ConflictError("Daily summary status requires confirmed_at")
        return DailySummaryTracking(
            tracking_date=record.tracking_date,
            status="DAILY_SUMMARY",
            confirmed_at=record.confirmed_at,
            summary=summary,
        )

    if record.status in ("COMPLETE", "NO_SPENDING"):
        if summary is not None:
            raise ConflictError("Daily summary and detailed expenses cannot exist on the same date")
        if record.status == "NO_SPENDING" and detail_ids:
            raise ConflictError("Tracking status conflicts with existing financial records for this date")
        if record.confirmed_at is None:
            raise ConflictError("Confirmed tracking status requires confirmed_at")
        return DailyDetailTracking(
            tracking_date=record.tracking_date,
            status=record.status,
            confirmed_at=record.confirmed_at,
            detail_transaction_ids=detail_ids,
        )

    # INCOMPLETE or UNKNOWN
    if summary is not None:
        raise ConflictError("Daily summary and detailed expenses cannot exist on the same date")
    return DailyUnconfirmedTracking(
        tracking_date=record.tracking_date,
        status=record.status,
        confirmed_at=None,
    )


async def get_caller_daily_tracking(
    client: PostgRESTClient,
    user_id: UUID,
    tracking_date: date,
) -> DailyTracking:
    record = await get_tracking_for_date(client, user_id, tracking_date)
    if record is None:
        covering_period = await find_period_covering_date(client, user_id, tracking_date)
        if covering_period is None:
            raise NotFoundError("Daily tracking record not found")
        summary = await get_summary_for_date(client, user_id, tracking_date)
        if summary is not None:
            raise ConflictError("Daily summary exists without DAILY_SUMMARY tracking status")
        return DailyUnconfirmedTracking(
            tracking_date=tracking_date,
            status="UNKNOWN",
            confirmed_at=None,
        )
    return await _build_tracking_response(client, user_id, record)


async def update_caller_daily_tracking(
    client: PostgRESTClient,
    user_id: UUID,
    tracking_date: date,
    payload: DailyTrackingUpdate,
) -> DailyTracking:
    period = await find_period_covering_date(client, user_id, tracking_date)
    if period is None:
        raise DomainValidationError("No financial period covers the requested tracking date")

    record = await call_transition_daily_tracking_status(
        client,
        period_id=period.id,
        tracking_date=tracking_date,
        status=payload.status,
    )
    return await _build_tracking_response(client, user_id, record)


async def create_caller_daily_summary(
    client: PostgRESTClient,
    user_id: UUID,
    tracking_date: date,
    payload: DailySummaryCreate,
) -> DailySummary:
    period = await get_period(client, user_id, payload.period_id)
    if not (period.start_date <= tracking_date <= period.end_date):
        raise DomainValidationError("tracking_date must fall within the financial period")

    return await call_create_daily_summary(
        client,
        period_id=payload.period_id,
        tracking_date=tracking_date,
        total_amount=payload.total_amount,
        note=payload.note,
    )
