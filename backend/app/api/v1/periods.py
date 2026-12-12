from uuid import UUID

from fastapi import APIRouter, Depends, Response, status

from app.api.deps import (
    get_pagination_params,
    get_postgrest_client,
    require_student_principal,
)
from app.core.auth import Principal
from app.core.postgrest import PostgRESTClient
from app.schemas.pagination import PaginationParams
from app.schemas.periods import (
    PeriodCreate,
    PeriodEnvelope,
    PeriodListEnvelope,
    PeriodUpdate,
)
from app.services.periods import (
    create_caller_period,
    delete_caller_period,
    get_caller_period,
    list_caller_periods,
    update_caller_period,
)

router = APIRouter(
    tags=["Periods and categories"],
    dependencies=[Depends(require_student_principal)],
)


@router.get("/periods", response_model=PeriodListEnvelope)
async def list_periods(
    pagination: PaginationParams = Depends(get_pagination_params),
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> PeriodListEnvelope:
    periods = await list_caller_periods(client, principal.user_id, pagination)
    return PeriodListEnvelope(
        message="Financial periods retrieved",
        data=periods,
    )


@router.post(
    "/periods",
    response_model=PeriodEnvelope,
    status_code=status.HTTP_201_CREATED,
)
async def create_period(
    payload: PeriodCreate,
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> PeriodEnvelope:
    period = await create_caller_period(client, principal.user_id, payload)
    return PeriodEnvelope(
        message="Financial period created",
        data=period,
    )


@router.get("/periods/{period_id}", response_model=PeriodEnvelope)
async def get_period(
    period_id: UUID,
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> PeriodEnvelope:
    period = await get_caller_period(client, principal.user_id, period_id)
    return PeriodEnvelope(
        message="Financial period retrieved",
        data=period,
    )


@router.put("/periods/{period_id}", response_model=PeriodEnvelope)
async def update_period(
    period_id: UUID,
    payload: PeriodUpdate,
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> PeriodEnvelope:
    period = await update_caller_period(client, principal.user_id, period_id, payload)
    return PeriodEnvelope(
        message="Financial period updated",
        data=period,
    )


@router.delete(
    "/periods/{period_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    response_class=Response,
)
async def delete_period(
    period_id: UUID,
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> Response:
    await delete_caller_period(client, principal.user_id, period_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
