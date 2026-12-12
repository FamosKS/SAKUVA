from datetime import date

from fastapi import APIRouter, Depends, status

from app.api.deps import get_postgrest_client, require_student_principal
from app.core.auth import Principal
from app.core.postgrest import PostgRESTClient
from app.schemas.tracking import (
    DailySummaryCreate,
    DailySummaryEnvelope,
    DailyTrackingEnvelope,
    DailyTrackingUpdate,
)
from app.services.tracking import (
    create_caller_daily_summary,
    get_caller_daily_tracking,
    update_caller_daily_tracking,
)

router = APIRouter(
    tags=["Tracking"],
    dependencies=[Depends(require_student_principal)],
)


@router.get("/tracking/days/{tracking_date}", response_model=DailyTrackingEnvelope)
async def get_daily_tracking(
    tracking_date: date,
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> DailyTrackingEnvelope:
    tracking = await get_caller_daily_tracking(client, principal.user_id, tracking_date)
    return DailyTrackingEnvelope(
        message="Daily tracking retrieved",
        data=tracking,
    )


@router.put("/tracking/days/{tracking_date}", response_model=DailyTrackingEnvelope)
async def update_daily_tracking(
    tracking_date: date,
    payload: DailyTrackingUpdate,
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> DailyTrackingEnvelope:
    tracking = await update_caller_daily_tracking(client, principal.user_id, tracking_date, payload)
    return DailyTrackingEnvelope(
        message="Daily tracking updated",
        data=tracking,
    )


@router.post(
    "/tracking/days/{tracking_date}/summary",
    response_model=DailySummaryEnvelope,
    status_code=status.HTTP_201_CREATED,
)
async def create_daily_expense_summary(
    tracking_date: date,
    payload: DailySummaryCreate,
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> DailySummaryEnvelope:
    summary = await create_caller_daily_summary(client, principal.user_id, tracking_date, payload)
    return DailySummaryEnvelope(
        message="Daily expense summary recorded",
        data=summary,
    )
