from datetime import date
from uuid import UUID

from fastapi import APIRouter, Depends, Query, Response, status

from app.api.deps import (
    get_pagination_params,
    get_postgrest_client,
    require_student_principal,
)
from app.core.auth import Principal
from app.core.postgrest import PostgRESTClient
from app.schemas.pagination import PaginationParams
from app.schemas.transactions import (
    IncomeEnvelope,
    IncomeListEnvelope,
    TransactionCreate,
    TransactionUpdate,
)
from app.services.transactions import (
    create_caller_income,
    delete_caller_income,
    get_caller_income,
    list_caller_incomes,
    update_caller_income,
)

router = APIRouter(
    tags=["Transactions"],
    dependencies=[Depends(require_student_principal)],
)


@router.get("/incomes", response_model=IncomeListEnvelope)
async def list_incomes(
    period_id: UUID | None = Query(default=None),
    start_date: date | None = Query(default=None),
    end_date: date | None = Query(default=None),
    pagination: PaginationParams = Depends(get_pagination_params),
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> IncomeListEnvelope:
    incomes = await list_caller_incomes(
        client,
        principal.user_id,
        pagination,
        period_id=period_id,
        start_date=start_date,
        end_date=end_date,
    )
    return IncomeListEnvelope(
        message="Income transactions retrieved",
        data=incomes,
    )


@router.post(
    "/incomes",
    response_model=IncomeEnvelope,
    status_code=status.HTTP_201_CREATED,
)
async def create_income(
    payload: TransactionCreate,
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> IncomeEnvelope:
    income = await create_caller_income(client, principal.user_id, payload)
    return IncomeEnvelope(
        message="Income transaction created",
        data=income,
    )


@router.get("/incomes/{income_id}", response_model=IncomeEnvelope)
async def get_income(
    income_id: UUID,
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> IncomeEnvelope:
    income = await get_caller_income(client, principal.user_id, income_id)
    return IncomeEnvelope(
        message="Income transaction retrieved",
        data=income,
    )


@router.put("/incomes/{income_id}", response_model=IncomeEnvelope)
async def update_income(
    income_id: UUID,
    payload: TransactionUpdate,
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> IncomeEnvelope:
    income = await update_caller_income(client, principal.user_id, income_id, payload)
    return IncomeEnvelope(
        message="Income transaction updated",
        data=income,
    )


@router.delete(
    "/incomes/{income_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    response_class=Response,
)
async def delete_income(
    income_id: UUID,
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> Response:
    await delete_caller_income(client, principal.user_id, income_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
