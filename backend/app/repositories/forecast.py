from __future__ import annotations

from datetime import date
from uuid import UUID

from app.core.errors import NotFoundError, UpstreamUnavailableError
from app.core.postgrest import PostgRESTClient
from app.schemas.forecast import Forecast
from app.schemas.pagination import PaginationParams

_FORECAST_SELECT = (
    "id,user_id,period_id,as_of_date,result,data_quality,algorithm_version,calculated_at"
)


def _apply_forecast_filters(
    params: dict[str, str],
    *,
    period_id: UUID | None,
    start_date: date | None,
    end_date: date | None,
) -> None:
    if period_id is not None:
        params["period_id"] = f"eq.{period_id}"
    if start_date is not None and end_date is not None:
        params["and"] = (
            f"(as_of_date.gte.{start_date.isoformat()},"
            f"as_of_date.lte.{end_date.isoformat()})"
        )
    elif start_date is not None:
        params["as_of_date"] = f"gte.{start_date.isoformat()}"
    elif end_date is not None:
        params["as_of_date"] = f"lte.{end_date.isoformat()}"


async def insert_forecast_run(
    client: PostgRESTClient,
    user_id: UUID,
    forecast: Forecast,
) -> Forecast:
    payload = {
        "user_id": str(user_id),
        "period_id": str(forecast.period_id),
        "as_of_date": forecast.as_of_date.isoformat(),
        "result": forecast.model_dump(mode="json"),
        "data_quality": forecast.data_quality,
        "algorithm_version": forecast.algorithm_version,
        "calculated_at": forecast.calculated_at.isoformat(),
    }
    response = await client.post(
        "/forecast_runs",
        params={"select": _FORECAST_SELECT},
        json=payload,
        prefer="return=representation",
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list) or not rows or not isinstance(rows[0], dict):
        raise UpstreamUnavailableError()
    return Forecast.from_db_row(rows[0])


async def get_latest_forecast_run(
    client: PostgRESTClient,
    user_id: UUID,
    *,
    period_id: UUID | None = None,
) -> Forecast:
    params: dict[str, str] = {
        "user_id": f"eq.{user_id}",
        "select": _FORECAST_SELECT,
        "order": "calculated_at.desc,as_of_date.desc,id.desc",
        "limit": "1",
    }
    if period_id is not None:
        params["period_id"] = f"eq.{period_id}"

    response = await client.get("/forecast_runs", params=params)
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()
    if not rows or not isinstance(rows[0], dict):
        raise NotFoundError("Forecast not found")
    return Forecast.from_db_row(rows[0])


async def list_forecast_runs(
    client: PostgRESTClient,
    user_id: UUID,
    pagination: PaginationParams,
    *,
    period_id: UUID | None = None,
    start_date: date | None = None,
    end_date: date | None = None,
    chronological: bool = False,
) -> list[Forecast]:
    order = (
        "as_of_date.asc,calculated_at.asc,id.asc"
        if chronological
        else "calculated_at.desc,as_of_date.desc,id.desc"
    )
    params: dict[str, str] = {
        "user_id": f"eq.{user_id}",
        "select": _FORECAST_SELECT,
        "order": order,
        "limit": str(pagination.limit),
        "offset": str(pagination.offset),
    }
    _apply_forecast_filters(
        params,
        period_id=period_id,
        start_date=start_date,
        end_date=end_date,
    )

    response = await client.get("/forecast_runs", params=params)
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()
    return [Forecast.from_db_row(row) for row in rows if isinstance(row, dict)]
