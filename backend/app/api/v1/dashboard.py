from datetime import date
from uuid import UUID

from fastapi import APIRouter, Depends, Query

from app.api.deps import (
    get_pagination_params,
    get_postgrest_client,
    require_student_principal,
)
from app.core.auth import Principal
from app.core.postgrest import PostgRESTClient
from app.schemas.dashboard import (
    CategoryExpenseListEnvelope,
    DashboardSummaryEnvelope,
    TrendPointListEnvelope,
)
from app.schemas.pagination import PaginationParams
from app.services.dashboard import (
    get_caller_dashboard_categories,
    get_caller_dashboard_summary,
    get_caller_dashboard_trends,
)

router = APIRouter(
    tags=["Dashboard"],
    dependencies=[Depends(require_student_principal)],
)


@router.get(
    "/dashboard/summary",
    response_model=DashboardSummaryEnvelope,
    response_model_exclude_unset=True,
)
async def get_dashboard_summary(
    period_id: UUID | None = Query(default=None),
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> DashboardSummaryEnvelope:
    summary = await get_caller_dashboard_summary(
        client,
        principal.user_id,
        period_id=period_id,
    )
    return DashboardSummaryEnvelope(
        success=True,
        message="Dashboard summary retrieved",
        data=summary,
    )


@router.get("/dashboard/categories", response_model=CategoryExpenseListEnvelope)
async def get_dashboard_categories(
    period_id: UUID | None = Query(default=None),
    start_date: date | None = Query(default=None),
    end_date: date | None = Query(default=None),
    pagination: PaginationParams = Depends(get_pagination_params),
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> CategoryExpenseListEnvelope:
    categories = await get_caller_dashboard_categories(
        client,
        principal.user_id,
        pagination,
        period_id=period_id,
        start_date=start_date,
        end_date=end_date,
    )
    return CategoryExpenseListEnvelope(
        message="Dashboard category expenses retrieved",
        data=categories,
    )


@router.get("/dashboard/trends", response_model=TrendPointListEnvelope)
async def get_dashboard_trends(
    period_id: UUID | None = Query(default=None),
    start_date: date | None = Query(default=None),
    end_date: date | None = Query(default=None),
    pagination: PaginationParams = Depends(get_pagination_params),
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> TrendPointListEnvelope:
    trends = await get_caller_dashboard_trends(
        client,
        principal.user_id,
        pagination,
        period_id=period_id,
        start_date=start_date,
        end_date=end_date,
    )
    return TrendPointListEnvelope(
        message="Dashboard trends retrieved",
        data=trends,
    )
