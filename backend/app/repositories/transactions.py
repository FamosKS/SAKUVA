from __future__ import annotations

from datetime import date
from typing import Any
from uuid import UUID

from app.core.errors import NotFoundError, UpstreamUnavailableError
from app.core.postgrest import PostgRESTClient
from app.schemas.pagination import PaginationParams
from app.schemas.transactions import (
    ExpenseCreate,
    ExpenseTransaction,
    IncomeTransaction,
    TransactionCreate,
)

_INCOME_SELECT = "id,period_id,category_id,amount,transaction_date,note,created_at"
_EXPENSE_SELECT = "id,period_id,category_id,amount,transaction_date,note,entry_mode,created_at"


def _apply_transaction_filters(
    params: dict[str, str],
    *,
    period_id: UUID | None,
    start_date: date | None,
    end_date: date | None,
) -> None:
    if period_id is not None:
        params["period_id"] = f"eq.{period_id}"
    if start_date is not None and end_date is not None:
        params["and"] = (
            f"(transaction_date.gte.{start_date.isoformat()},"
            f"transaction_date.lte.{end_date.isoformat()})"
        )
    elif start_date is not None:
        params["transaction_date"] = f"gte.{start_date.isoformat()}"
    elif end_date is not None:
        params["transaction_date"] = f"lte.{end_date.isoformat()}"


def _serialize_transaction_updates(updates: dict[str, Any]) -> dict[str, Any]:
    serialized: dict[str, Any] = {}
    for key, value in updates.items():
        if isinstance(value, date):
            serialized[key] = value.isoformat()
        elif isinstance(value, UUID):
            serialized[key] = str(value)
        else:
            serialized[key] = value
    return serialized


async def list_incomes(
    client: PostgRESTClient,
    user_id: UUID,
    pagination: PaginationParams,
    *,
    period_id: UUID | None = None,
    start_date: date | None = None,
    end_date: date | None = None,
) -> list[IncomeTransaction]:
    params: dict[str, str] = {
        "user_id": f"eq.{user_id}",
        "select": _INCOME_SELECT,
        "order": "transaction_date.desc,created_at.desc,id.desc",
        "offset": str(pagination.offset),
        "limit": str(pagination.limit),
    }
    _apply_transaction_filters(
        params,
        period_id=period_id,
        start_date=start_date,
        end_date=end_date,
    )
    response = await client.get("/income_transactions", params=params)
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()
    return [IncomeTransaction.model_validate(row) for row in rows]


async def get_income(
    client: PostgRESTClient,
    user_id: UUID,
    income_id: UUID,
) -> IncomeTransaction:
    response = await client.get(
        "/income_transactions",
        params={
            "id": f"eq.{income_id}",
            "user_id": f"eq.{user_id}",
            "select": _INCOME_SELECT,
        },
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list) or not rows:
        raise NotFoundError("Income transaction not found")
    return IncomeTransaction.model_validate(rows[0])


async def create_income(
    client: PostgRESTClient,
    user_id: UUID,
    payload: TransactionCreate,
) -> IncomeTransaction:
    response = await client.post(
        "/income_transactions",
        params={"select": _INCOME_SELECT},
        json={
            "user_id": str(user_id),
            "period_id": str(payload.period_id),
            "category_id": str(payload.category_id),
            "amount": payload.amount,
            "transaction_date": payload.transaction_date.isoformat(),
            "note": payload.note,
        },
        prefer="return=representation",
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list) or not rows:
        raise UpstreamUnavailableError()
    return IncomeTransaction.model_validate(rows[0])


async def update_income(
    client: PostgRESTClient,
    user_id: UUID,
    income_id: UUID,
    updates: dict[str, Any],
) -> IncomeTransaction:
    response = await client.patch(
        "/income_transactions",
        params={
            "id": f"eq.{income_id}",
            "user_id": f"eq.{user_id}",
            "select": _INCOME_SELECT,
        },
        json=_serialize_transaction_updates(updates),
        prefer="return=representation",
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list) or not rows:
        raise NotFoundError("Income transaction not found")
    return IncomeTransaction.model_validate(rows[0])


async def delete_income(
    client: PostgRESTClient,
    user_id: UUID,
    income_id: UUID,
) -> None:
    response = await client.delete(
        "/income_transactions",
        params={
            "id": f"eq.{income_id}",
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
        raise NotFoundError("Income transaction not found")


async def list_expenses(
    client: PostgRESTClient,
    user_id: UUID,
    pagination: PaginationParams,
    *,
    period_id: UUID | None = None,
    start_date: date | None = None,
    end_date: date | None = None,
) -> list[ExpenseTransaction]:
    params: dict[str, str] = {
        "user_id": f"eq.{user_id}",
        "select": _EXPENSE_SELECT,
        "order": "transaction_date.desc,created_at.desc,id.desc",
        "offset": str(pagination.offset),
        "limit": str(pagination.limit),
    }
    _apply_transaction_filters(
        params,
        period_id=period_id,
        start_date=start_date,
        end_date=end_date,
    )
    response = await client.get("/expense_transactions", params=params)
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()
    return [ExpenseTransaction.model_validate(row) for row in rows]


async def get_expense(
    client: PostgRESTClient,
    user_id: UUID,
    expense_id: UUID,
) -> ExpenseTransaction:
    response = await client.get(
        "/expense_transactions",
        params={
            "id": f"eq.{expense_id}",
            "user_id": f"eq.{user_id}",
            "select": _EXPENSE_SELECT,
        },
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list) or not rows:
        raise NotFoundError("Expense transaction not found")
    return ExpenseTransaction.model_validate(rows[0])


async def create_expense(
    client: PostgRESTClient,
    user_id: UUID,
    payload: ExpenseCreate,
) -> ExpenseTransaction:
    response = await client.post(
        "/expense_transactions",
        params={"select": _EXPENSE_SELECT},
        json={
            "user_id": str(user_id),
            "period_id": str(payload.period_id),
            "category_id": str(payload.category_id),
            "amount": payload.amount,
            "transaction_date": payload.transaction_date.isoformat(),
            "note": payload.description,
            "entry_mode": payload.entry_mode,
        },
        prefer="return=representation",
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list) or not rows:
        raise UpstreamUnavailableError()
    return ExpenseTransaction.model_validate(rows[0])


async def update_expense(
    client: PostgRESTClient,
    user_id: UUID,
    expense_id: UUID,
    updates: dict[str, Any],
) -> ExpenseTransaction:
    response = await client.patch(
        "/expense_transactions",
        params={
            "id": f"eq.{expense_id}",
            "user_id": f"eq.{user_id}",
            "select": _EXPENSE_SELECT,
        },
        json=_serialize_transaction_updates(updates),
        prefer="return=representation",
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list) or not rows:
        raise NotFoundError("Expense transaction not found")
    return ExpenseTransaction.model_validate(rows[0])


async def delete_expense(
    client: PostgRESTClient,
    user_id: UUID,
    expense_id: UUID,
) -> None:
    response = await client.delete(
        "/expense_transactions",
        params={
            "id": f"eq.{expense_id}",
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
        raise NotFoundError("Expense transaction not found")
