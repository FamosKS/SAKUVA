from uuid import UUID

from fastapi import APIRouter, Depends, Query, Response, status

from app.api.deps import (
    get_pagination_params,
    get_postgrest_client,
    require_student_principal,
)
from app.core.auth import Principal
from app.core.postgrest import PostgRESTClient
from app.schemas.budgets import (
    BudgetCreate,
    BudgetEnvelope,
    BudgetListEnvelope,
    BudgetUpdate,
)
from app.schemas.pagination import PaginationParams
from app.services.budgets import (
    create_caller_budget,
    delete_caller_budget,
    list_caller_budgets,
    update_caller_budget,
)

router = APIRouter(
    tags=["Budgets"],
    dependencies=[Depends(require_student_principal)],
)


@router.get("/budgets", response_model=BudgetListEnvelope)
async def list_budgets(
    period_id: UUID | None = Query(default=None),
    pagination: PaginationParams = Depends(get_pagination_params),
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> BudgetListEnvelope:
    statuses = await list_caller_budgets(
        client,
        principal.user_id,
        pagination,
        period_id=period_id,
    )
    return BudgetListEnvelope(
        message="Budgets retrieved",
        data=statuses,
    )


@router.post(
    "/budgets",
    response_model=BudgetEnvelope,
    status_code=status.HTTP_201_CREATED,
)
async def create_budget(
    payload: BudgetCreate,
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> BudgetEnvelope:
    budget = await create_caller_budget(client, principal.user_id, payload)
    return BudgetEnvelope(
        message="Budget created",
        data=budget,
    )


@router.put("/budgets/{budget_id}", response_model=BudgetEnvelope)
async def update_budget(
    budget_id: UUID,
    payload: BudgetUpdate,
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> BudgetEnvelope:
    budget = await update_caller_budget(client, principal.user_id, budget_id, payload)
    return BudgetEnvelope(
        message="Budget updated",
        data=budget,
    )


@router.delete(
    "/budgets/{budget_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    response_class=Response,
)
async def delete_budget(
    budget_id: UUID,
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> Response:
    await delete_caller_budget(client, principal.user_id, budget_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
