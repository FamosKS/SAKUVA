from __future__ import annotations

from datetime import date
from uuid import UUID

from app.core.postgrest import PostgRESTClient
from app.repositories.dashboard import list_all_caller_periods, load_period_ledger
from app.repositories.periods import get_period
from app.schemas.dashboard import CategoryExpenseTotal, DashboardSummary, TrendPoint
from app.schemas.pagination import PaginationParams
from app.schemas.periods import Period
from app.services.financial_aggregator import (
    compute_category_expense_totals,
    compute_daily_trend_points,
    compute_dashboard_summary,
    jakarta_today,
)
from app.services.transactions import validate_date_range


async def _resolve_target_period(
    client: PostgRESTClient,
    user_id: UUID,
    period_id: UUID | None,
    as_of_date: date,
) -> Period | None:
    if period_id is not None:
        return await get_period(client, user_id, period_id)

    periods = await list_all_caller_periods(client, user_id)
    if not periods:
        return None

    for period in periods:
        if period.start_date <= as_of_date <= period.end_date:
            return period
    for period in periods:
        if period.status == "ACTIVE":
            return period
    return periods[0]


async def get_caller_dashboard_summary(
    client: PostgRESTClient,
    user_id: UUID,
    *,
    period_id: UUID | None = None,
    as_of_date: date | None = None,
) -> DashboardSummary:
    target_date = as_of_date or jakarta_today()
    period = await _resolve_target_period(client, user_id, period_id, target_date)
    if period is None:
        return compute_dashboard_summary(None, as_of_date=target_date)

    ledger = await load_period_ledger(
        client,
        user_id,
        period,
        include_incomes=True,
        include_budgets=True,
        include_categories=False,
    )
    return compute_dashboard_summary(ledger, as_of_date=target_date)


async def get_caller_dashboard_categories(
    client: PostgRESTClient,
    user_id: UUID,
    pagination: PaginationParams,
    *,
    period_id: UUID | None = None,
    start_date: date | None = None,
    end_date: date | None = None,
) -> list[CategoryExpenseTotal]:
    validate_date_range(start_date, end_date)
    period = await _resolve_target_period(client, user_id, period_id, jakarta_today())
    if period is None:
        return []

    ledger = await load_period_ledger(
        client,
        user_id,
        period,
        include_incomes=False,
        include_budgets=False,
        include_categories=True,
    )
    totals = compute_category_expense_totals(
        ledger,
        start_date=start_date,
        end_date=end_date,
    )
    start = pagination.offset
    end = start + pagination.limit
    return totals[start:end]


async def get_caller_dashboard_trends(
    client: PostgRESTClient,
    user_id: UUID,
    pagination: PaginationParams,
    *,
    period_id: UUID | None = None,
    start_date: date | None = None,
    end_date: date | None = None,
) -> list[TrendPoint]:
    validate_date_range(start_date, end_date)
    period = await _resolve_target_period(client, user_id, period_id, jakarta_today())
    if period is None:
        return []

    ledger = await load_period_ledger(
        client,
        user_id,
        period,
        include_incomes=False,
        include_budgets=False,
        include_categories=False,
    )
    points = compute_daily_trend_points(
        ledger,
        start_date=start_date,
        end_date=end_date,
    )
    start = pagination.offset
    end = start + pagination.limit
    return points[start:end]
