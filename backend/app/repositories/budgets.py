from __future__ import annotations

from typing import Any
from uuid import UUID

from app.core.errors import NotFoundError, UpstreamUnavailableError
from app.core.postgrest import PostgRESTClient
from app.schemas.budgets import Budget, BudgetCreate

_BUDGET_SELECT = "id,period_id,category_id,budget_amount"


async def list_budgets_for_period(
    client: PostgRESTClient,
    user_id: UUID,
    period_id: UUID,
) -> list[Budget]:
    response = await client.get(
        "/budgets",
        params={
            "user_id": f"eq.{user_id}",
            "period_id": f"eq.{period_id}",
            "select": _BUDGET_SELECT,
            "order": "category_id.asc.nullsfirst,id.asc",
        },
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()
    return [Budget.model_validate(row) for row in rows]


async def get_budget(
    client: PostgRESTClient,
    user_id: UUID,
    budget_id: UUID,
) -> Budget:
    response = await client.get(
        "/budgets",
        params={
            "id": f"eq.{budget_id}",
            "user_id": f"eq.{user_id}",
            "select": _BUDGET_SELECT,
        },
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list) or not rows:
        raise NotFoundError("Budget not found")
    return Budget.model_validate(rows[0])


async def create_budget(
    client: PostgRESTClient,
    user_id: UUID,
    payload: BudgetCreate,
) -> Budget:
    response = await client.post(
        "/budgets",
        params={"select": _BUDGET_SELECT},
        json={
            "user_id": str(user_id),
            "period_id": str(payload.period_id),
            "category_id": str(payload.category_id) if payload.category_id is not None else None,
            "budget_amount": payload.budget_amount,
        },
        prefer="return=representation",
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list) or not rows:
        raise UpstreamUnavailableError()
    return Budget.model_validate(rows[0])


async def update_budget(
    client: PostgRESTClient,
    user_id: UUID,
    budget_id: UUID,
    updates: dict[str, Any],
) -> Budget:
    serialized: dict[str, Any] = {}
    for key, value in updates.items():
        if isinstance(value, UUID):
            serialized[key] = str(value)
        else:
            serialized[key] = value

    response = await client.patch(
        "/budgets",
        params={
            "id": f"eq.{budget_id}",
            "user_id": f"eq.{user_id}",
            "select": _BUDGET_SELECT,
        },
        json=serialized,
        prefer="return=representation",
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list) or not rows:
        raise NotFoundError("Budget not found")
    return Budget.model_validate(rows[0])


async def delete_budget(
    client: PostgRESTClient,
    user_id: UUID,
    budget_id: UUID,
) -> None:
    response = await client.delete(
        "/budgets",
        params={
            "id": f"eq.{budget_id}",
            "user_id": f"eq.{user_id}",
            "select": "id",
        },
        prefer="return=representation",
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list) or not rows:
        raise NotFoundError("Budget not found")
