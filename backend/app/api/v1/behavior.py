from uuid import UUID

from fastapi import APIRouter, Depends, Query

from app.api.deps import (
    get_pagination_params,
    get_postgrest_client,
    require_student_principal,
)
from app.core.auth import Principal
from app.core.postgrest import PostgRESTClient
from app.schemas.behavior import (
    BehaviorAnalysisRequest,
    InsightEnvelope,
    InsightListEnvelope,
    InsightStatusUpdate,
)
from app.schemas.pagination import PaginationParams
from app.services.behavior import (
    analyze_caller_behavior,
    list_caller_insights,
    update_caller_insight,
)

router = APIRouter(
    tags=["Insights"],
    dependencies=[Depends(require_student_principal)],
)


@router.post("/intelligence/behavior/analyze", response_model=InsightListEnvelope)
async def analyze_behavior(
    payload: BehaviorAnalysisRequest,
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> InsightListEnvelope:
    insights = await analyze_caller_behavior(
        client,
        principal.user_id,
        payload.period_id,
    )
    return InsightListEnvelope(
        message="Behavior analysis completed",
        data=insights,
    )


@router.get("/intelligence/behavior/insights", response_model=InsightListEnvelope)
async def list_insights(
    period_id: UUID | None = Query(default=None),
    pagination: PaginationParams = Depends(get_pagination_params),
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> InsightListEnvelope:
    insights = await list_caller_insights(
        client,
        principal.user_id,
        pagination,
        period_id=period_id,
    )
    return InsightListEnvelope(
        message="Behavior insights retrieved",
        data=insights,
    )


@router.patch(
    "/intelligence/behavior/insights/{insight_id}",
    response_model=InsightEnvelope,
)
async def update_insight_status(
    insight_id: UUID,
    payload: InsightStatusUpdate,
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> InsightEnvelope:
    insight = await update_caller_insight(
        client,
        principal.user_id,
        insight_id,
        payload,
    )
    return InsightEnvelope(
        message="Behavior insight status updated",
        data=insight,
    )
