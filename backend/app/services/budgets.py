from __future__ import annotations

from uuid import UUID

from app.core.postgrest import PostgRESTClient
from app.repositories.budgets import (
    create_budget,
    delete_budget,
    get_budget,
    update_budget,
)
from app.repositories.dashboard import list_all_caller_periods, load_period_ledger
from app.repositories.periods import get_period
from app.schemas.budgets import Budget, BudgetCreate, BudgetStatus, BudgetUpdate
from app.schemas.pagination import PaginationParams
from app.services.financial_aggregator import compute_budget_statuses
from app.services.transactions import ensure_active_category


async def list_caller_budgets(
    client: PostgRESTClient,
    user_id: UUID,
    pagination: PaginationParams,
    *,
    period_id: UUID | None = None,
) -> list[BudgetStatus]:
    if period_id is not None:
        periods = [await get_period(client, user_id, period_id)]
    else:
        periods = await list_all_caller_periods(client, user_id)

    all_statuses: list[BudgetStatus] = []
    for period in periods:
        ledger = await load_period_ledger(
            client,
            user_id,
            period,
            include_incomes=False,
            include_budgets=True,
            include_categories=False,
        )
        all_statuses.extend(compute_budget_statuses(ledger))

    start = pagination.offset
    end = start + pagination.limit
    return all_statuses[start:end]


async def create_caller_budget(
    client: PostgRESTClient,
    user_id: UUID,
    payload: BudgetCreate,
) -> Budget:
    await get_period(client, user_id, payload.period_id)
    if payload.category_id is not None:
        await ensure_active_category(client, user_id, payload.category_id, "EXPENSE")
    return await create_budget(client, user_id, payload)


async def update_caller_budget(
    client: PostgRESTClient,
    user_id: UUID,
    budget_id: UUID,
    payload: BudgetUpdate,
) -> Budget:
    existing = await get_budget(client, user_id, budget_id)
    updates = payload.model_dump(exclude_unset=True)
    if not updates:
        return existing

    if "period_id" in updates:
        await get_period(client, user_id, updates["period_id"])

    if "category_id" in updates and updates["category_id"] is not None:
        await ensure_active_category(client, user_id, updates["category_id"], "EXPENSE")

    return await update_budget(client, user_id, budget_id, updates)


async def delete_caller_budget(
    client: PostgRESTClient,
    user_id: UUID,
    budget_id: UUID,
) -> None:
    await delete_budget(client, user_id, budget_id)
