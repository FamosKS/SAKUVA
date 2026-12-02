from __future__ import annotations

from datetime import date
from uuid import UUID

from fastapi import APIRouter, Depends, Query

from app.api.deps import get_pagination_params, get_postgrest_client, get_principal
from app.core.auth import Principal
from app.core.errors import ForbiddenError
from app.core.postgrest import PostgRESTClient
from app.schemas.forecast import (
    ForecastEnvelope,
    ForecastListEnvelope,
    ForecastRunRequest,
)
from app.schemas.pagination import PaginationParams
from app.services.forecast import (
    get_caller_latest_forecast,
    list_caller_forecast_history,
    list_caller_forecast_trends,
    run_caller_forecast,
)

router = APIRouter(tags=["Forecasts"])


def _require_non_admin(principal: Principal) -> None:
    if principal.role.strip().lower() == "admin":
        raise ForbiddenError("Admin accounts cannot access personal forecast endpoints")


@router.post("/forecast/run", response_model=ForecastEnvelope)
async def run_forecast(
    payload: ForecastRunRequest,
    principal: Principal = Depends(get_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> ForecastEnvelope:
    _require_non_admin(principal)
    forecast = await run_caller_forecast(client, principal.user_id, payload)
    return ForecastEnvelope(
        message="Forecast calculated",
        data=forecast,
    )


@router.get("/forecast/latest", response_model=ForecastEnvelope)
async def get_latest_forecast(
    period_id: UUID | None = Query(default=None),
    principal: Principal = Depends(get_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> ForecastEnvelope:
    _require_non_admin(principal)
    forecast = await get_caller_latest_forecast(
        client,
        principal.user_id,
        period_id=period_id,
    )
    return ForecastEnvelope(
        message="Latest forecast retrieved",
        data=forecast,
    )


@router.get("/forecast/history", response_model=ForecastListEnvelope)
async def list_forecast_history(
    period_id: UUID | None = Query(default=None),
    start_date: date | None = Query(default=None),
    end_date: date | None = Query(default=None),
    pagination: PaginationParams = Depends(get_pagination_params),
    principal: Principal = Depends(get_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> ForecastListEnvelope:
    _require_non_admin(principal)
    forecasts = await list_caller_forecast_history(
        client,
        principal.user_id,
        pagination,
        period_id=period_id,
        start_date=start_date,
        end_date=end_date,
    )
    return ForecastListEnvelope(
        message="Forecast history retrieved",
        data=forecasts,
    )


@router.get("/forecast/trends", response_model=ForecastListEnvelope)
async def get_forecast_trends(
    period_id: UUID | None = Query(default=None),
    start_date: date | None = Query(default=None),
    end_date: date | None = Query(default=None),
    pagination: PaginationParams = Depends(get_pagination_params),
    principal: Principal = Depends(get_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> ForecastListEnvelope:
    _require_non_admin(principal)
    forecasts = await list_caller_forecast_trends(
        client,
        principal.user_id,
        pagination,
        period_id=period_id,
        start_date=start_date,
        end_date=end_date,
    )
    return ForecastListEnvelope(
        message="Forecast trends retrieved",
        data=forecasts,
    )
