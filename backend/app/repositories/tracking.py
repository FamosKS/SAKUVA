from __future__ import annotations

from datetime import date
from uuid import UUID

from app.core.errors import UpstreamUnavailableError
from app.core.postgrest import PostgRESTClient
from app.schemas.tracking import DailySummary, DailyTrackingRecord, TrackingStatus

_TRACKING_SELECT = "period_id,tracking_date,status,confirmed_at"
_SUMMARY_SELECT = "id,period_id,tracking_date,total_amount,note"


async def list_tracking_for_period(
    client: PostgRESTClient,
    user_id: UUID,
    period_id: UUID,
) -> list[DailyTrackingRecord]:
    response = await client.get(
        "/daily_tracking_status",
        params={
            "user_id": f"eq.{user_id}",
            "period_id": f"eq.{period_id}",
            "select": _TRACKING_SELECT,
            "order": "tracking_date.asc",
        },
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()
    return [DailyTrackingRecord.model_validate(row) for row in rows]


async def list_summaries_for_period(
    client: PostgRESTClient,
    user_id: UUID,
    period_id: UUID,
) -> list[DailySummary]:
    response = await client.get(
        "/daily_expense_summaries",
        params={
            "user_id": f"eq.{user_id}",
            "period_id": f"eq.{period_id}",
            "select": _SUMMARY_SELECT,
            "order": "tracking_date.asc",
        },
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()
    return [DailySummary.model_validate(row) for row in rows]


async def get_tracking_for_date(
    client: PostgRESTClient,
    user_id: UUID,
    tracking_date: date,
) -> DailyTrackingRecord | None:
    response = await client.get(
        "/daily_tracking_status",
        params={
            "user_id": f"eq.{user_id}",
            "tracking_date": f"eq.{tracking_date.isoformat()}",
            "select": _TRACKING_SELECT,
            "limit": "1",
        },
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()
    if not rows:
        return None
    return DailyTrackingRecord.model_validate(rows[0])


async def get_summary_for_date(
    client: PostgRESTClient,
    user_id: UUID,
    tracking_date: date,
) -> DailySummary | None:
    response = await client.get(
        "/daily_expense_summaries",
        params={
            "user_id": f"eq.{user_id}",
            "tracking_date": f"eq.{tracking_date.isoformat()}",
            "select": _SUMMARY_SELECT,
            "limit": "1",
        },
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()
    if not rows:
        return None
    return DailySummary.model_validate(rows[0])


async def list_expense_ids_for_date(
    client: PostgRESTClient,
    user_id: UUID,
    tracking_date: date,
) -> list[UUID]:
    response = await client.get(
        "/expense_transactions",
        params={
            "user_id": f"eq.{user_id}",
            "transaction_date": f"eq.{tracking_date.isoformat()}",
            "select": "id",
            "order": "created_at.asc,id.asc",
        },
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()
    return [UUID(str(row["id"])) for row in rows]


async def call_transition_daily_tracking_status(
    client: PostgRESTClient,
    *,
    period_id: UUID,
    tracking_date: date,
    status: TrackingStatus,
) -> DailyTrackingRecord:
    response = await client.rpc(
        "transition_daily_tracking_status",
        {
            "p_period_id": str(period_id),
            "p_tracking_date": tracking_date.isoformat(),
            "p_status": status,
        },
    )
    try:
        row = response.json()
    finally:
        await response.aclose()
    if isinstance(row, list) and row:
        row = row[0]
    if not isinstance(row, dict):
        raise UpstreamUnavailableError()
    return DailyTrackingRecord.model_validate(
        {
            "period_id": row["period_id"],
            "tracking_date": row["tracking_date"],
            "status": row["status"],
            "confirmed_at": row.get("confirmed_at"),
        }
    )


async def call_create_daily_summary(
    client: PostgRESTClient,
    *,
    period_id: UUID,
    tracking_date: date,
    total_amount: int,
    note: str | None,
) -> DailySummary:
    response = await client.rpc(
        "create_daily_summary",
        {
            "p_period_id": str(period_id),
            "p_tracking_date": tracking_date.isoformat(),
            "p_total_amount": total_amount,
            "p_note": note,
        },
    )
    try:
        row = response.json()
    finally:
        await response.aclose()
    if isinstance(row, list) and row:
        row = row[0]
    if not isinstance(row, dict):
        raise UpstreamUnavailableError()
    return DailySummary.model_validate(
        {
            "id": row["id"],
            "period_id": row["period_id"],
            "tracking_date": row["tracking_date"],
            "total_amount": row["total_amount"],
            "note": row.get("note"),
        }
    )
