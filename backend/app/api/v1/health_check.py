from __future__ import annotations

from datetime import date
from uuid import UUID

from fastapi import APIRouter, Depends, Query

from app.api.deps import get_postgrest_client, require_student_principal
from app.core.auth import Principal
from app.core.postgrest import PostgRESTClient
from app.schemas.health_check import HealthCheckEnvelope
from app.services.health_check import get_caller_health_check

router = APIRouter(
    tags=["Insights"],
    dependencies=[Depends(require_student_principal)],
)


@router.get("/intelligence/health-check", response_model=HealthCheckEnvelope)
async def get_financial_health_check(
    period_id: UUID | None = Query(default=None),
    as_of_date: date | None = Query(default=None),
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> HealthCheckEnvelope:
    """Compute a deterministic, read-only Financial Health Check for the caller."""
    result = await get_caller_health_check(
        client,
        principal.user_id,
        period_id=period_id,
        as_of_date=as_of_date,
    )
    return HealthCheckEnvelope(
        message="Financial health check evaluated",
        data=result,
    )
