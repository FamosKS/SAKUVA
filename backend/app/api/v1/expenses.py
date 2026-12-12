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
    ExpenseCreate,
    ExpenseCreatedEnvelope,
    ExpenseEnvelope,
    ExpenseListEnvelope,
    TransactionUpdate,
)
from app.services.transactions import (
    create_caller_expense,
    delete_caller_expense,
    get_caller_expense,
    list_caller_expenses,
    update_caller_expense,
)

router = APIRouter(
    tags=["Transactions"],
    dependencies=[Depends(require_student_principal)],
)


@router.get("/expenses", response_model=ExpenseListEnvelope)
async def list_expenses(
    period_id: UUID | None = Query(default=None),
    start_date: date | None = Query(default=None),
    end_date: date | None = Query(default=None),
    pagination: PaginationParams = Depends(get_pagination_params),
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> ExpenseListEnvelope:
    expenses = await list_caller_expenses(
        client,
        principal.user_id,
        pagination,
        period_id=period_id,
        start_date=start_date,
        end_date=end_date,
    )
    return ExpenseListEnvelope(
        message="Expense transactions retrieved",
        data=expenses,
    )


@router.post(
    "/expenses",
    response_model=ExpenseCreatedEnvelope,
    status_code=status.HTTP_201_CREATED,
)
async def create_expense(
    payload: ExpenseCreate,
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> ExpenseCreatedEnvelope:
    created = await create_caller_expense(client, principal.user_id, payload)
    return ExpenseCreatedEnvelope(
        message="Expense transaction created",
        data=created,
    )


@router.get("/expenses/{expense_id}", response_model=ExpenseEnvelope)
async def get_expense(
    expense_id: UUID,
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> ExpenseEnvelope:
    expense = await get_caller_expense(client, principal.user_id, expense_id)
    return ExpenseEnvelope(
        message="Expense transaction retrieved",
        data=expense,
    )


@router.put("/expenses/{expense_id}", response_model=ExpenseEnvelope)
async def update_expense(
    expense_id: UUID,
    payload: TransactionUpdate,
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> ExpenseEnvelope:
    expense = await update_caller_expense(client, principal.user_id, expense_id, payload)
    return ExpenseEnvelope(
        message="Expense transaction updated",
        data=expense,
    )


@router.delete(
    "/expenses/{expense_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    response_class=Response,
)
async def delete_expense(
    expense_id: UUID,
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> Response:
    await delete_caller_expense(client, principal.user_id, expense_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
