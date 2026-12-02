from __future__ import annotations

from datetime import date
from uuid import UUID

from app.core.errors import DomainValidationError
from app.core.postgrest import PostgRESTClient
from app.repositories.dashboard import load_period_ledger
from app.repositories.forecast import (
    get_latest_forecast_run,
    insert_forecast_run,
    list_forecast_runs,
)
from app.repositories.periods import get_period
from app.schemas.forecast import Forecast, ForecastRunRequest
from app.schemas.pagination import PaginationParams
from app.services.forecast_engine import compute_period_forecast


def _validate_date_range(start_date: date | None, end_date: date | None) -> None:
    if start_date is not None and end_date is not None and start_date > end_date:
        raise DomainValidationError("start_date must be on or before end_date")


async def run_caller_forecast(
    client: PostgRESTClient,
    user_id: UUID,
    payload: ForecastRunRequest,
) -> Forecast:
    period = await get_period(client, user_id, payload.period_id)
    if payload.as_of_date < period.start_date:
        raise DomainValidationError("as_of_date cannot be earlier than period start_date")

    ledger = await load_period_ledger(
        client,
        user_id,
        period,
        include_incomes=True,
        include_budgets=True,
        include_categories=False,
    )
    forecast = compute_period_forecast(ledger, as_of_date=payload.as_of_date)
    return await insert_forecast_run(client, user_id, forecast)


async def get_caller_latest_forecast(
    client: PostgRESTClient,
    user_id: UUID,
    *,
    period_id: UUID | None = None,
) -> Forecast:
    return await get_latest_forecast_run(client, user_id, period_id=period_id)


async def list_caller_forecast_history(
    client: PostgRESTClient,
    user_id: UUID,
    pagination: PaginationParams,
    *,
    period_id: UUID | None = None,
    start_date: date | None = None,
    end_date: date | None = None,
) -> list[Forecast]:
    _validate_date_range(start_date, end_date)
    return await list_forecast_runs(
        client,
        user_id,
        pagination,
        period_id=period_id,
        start_date=start_date,
        end_date=end_date,
        chronological=False,
    )


async def list_caller_forecast_trends(
    client: PostgRESTClient,
    user_id: UUID,
    pagination: PaginationParams,
    *,
    period_id: UUID | None = None,
    start_date: date | None = None,
    end_date: date | None = None,
) -> list[Forecast]:
    _validate_date_range(start_date, end_date)
    return await list_forecast_runs(
        client,
        user_id,
        pagination,
        period_id=period_id,
        start_date=start_date,
        end_date=end_date,
        chronological=True,
    )
