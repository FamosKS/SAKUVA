from __future__ import annotations

import asyncio
from datetime import date
from uuid import UUID

from app.core.errors import UpstreamUnavailableError
from app.core.postgrest import PostgRESTClient
from app.repositories.budgets import list_budgets_for_period
from app.repositories.tracking import list_summaries_for_period, list_tracking_for_period
from app.schemas.budgets import Budget
from app.schemas.categories import Category
from app.schemas.periods import Period
from app.schemas.transactions import ExpenseTransaction, IncomeTransaction
from app.services.financial_aggregator import PeriodLedgerInput

_PERIOD_SELECT = "id,name,start_date,end_date,opening_balance,status"
_CATEGORY_SELECT = "id,name,transaction_type,is_active"
_INCOME_SELECT = "id,period_id,category_id,amount,transaction_date,note,created_at"
_EXPENSE_SELECT = "id,period_id,category_id,amount,transaction_date,note,entry_mode,created_at"


async def list_all_caller_periods(
    client: PostgRESTClient,
    user_id: UUID,
) -> list[Period]:
    response = await client.get(
        "/financial_periods",
        params={
            "user_id": f"eq.{user_id}",
            "select": _PERIOD_SELECT,
            "order": "start_date.desc,id.desc",
        },
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()
    return [Period.model_validate(row) for row in rows]


async def find_period_covering_date(
    client: PostgRESTClient,
    user_id: UUID,
    target_date: date,
) -> Period | None:
    response = await client.get(
        "/financial_periods",
        params={
            "user_id": f"eq.{user_id}",
            "start_date": f"lte.{target_date.isoformat()}",
            "end_date": f"gte.{target_date.isoformat()}",
            "select": _PERIOD_SELECT,
            "limit": "1",
        },
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()
    if not rows:
        return None
    return Period.model_validate(rows[0])


async def list_incomes_for_period(
    client: PostgRESTClient,
    user_id: UUID,
    period_id: UUID,
) -> list[IncomeTransaction]:
    response = await client.get(
        "/income_transactions",
        params={
            "user_id": f"eq.{user_id}",
            "period_id": f"eq.{period_id}",
            "select": _INCOME_SELECT,
            "order": "transaction_date.asc,id.asc",
        },
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()
    return [IncomeTransaction.model_validate(row) for row in rows]


async def list_expenses_for_period(
    client: PostgRESTClient,
    user_id: UUID,
    period_id: UUID,
) -> list[ExpenseTransaction]:
    response = await client.get(
        "/expense_transactions",
        params={
            "user_id": f"eq.{user_id}",
            "period_id": f"eq.{period_id}",
            "select": _EXPENSE_SELECT,
            "order": "transaction_date.asc,id.asc",
        },
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()
    return [ExpenseTransaction.model_validate(row) for row in rows]


async def list_accessible_categories_map(
    client: PostgRESTClient,
    user_id: UUID,
) -> dict[UUID, Category]:
    response = await client.get(
        "/categories",
        params={
            "or": f"(user_id.is.null,user_id.eq.{user_id})",
            "select": _CATEGORY_SELECT,
            "order": "id.asc",
        },
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()
    categories = [Category.model_validate(row) for row in rows]
    return {cat.id: cat for cat in categories}


async def load_period_ledger(
    client: PostgRESTClient,
    user_id: UUID,
    period: Period,
    *,
    include_incomes: bool = True,
    include_budgets: bool = True,
    include_categories: bool = True,
) -> PeriodLedgerInput:
    """Fetch only the required period tables concurrently under the caller JWT."""
    expenses_task = list_expenses_for_period(client, user_id, period.id)
    summaries_task = list_summaries_for_period(client, user_id, period.id)
    tracking_task = list_tracking_for_period(client, user_id, period.id)

    async def _empty_list() -> list:
        return []

    async def _empty_dict() -> dict[UUID, Category]:
        return {}

    incomes_task = (
        list_incomes_for_period(client, user_id, period.id) if include_incomes else _empty_list()
    )
    budgets_task = (
        list_budgets_for_period(client, user_id, period.id) if include_budgets else _empty_list()
    )
    categories_task = (
        list_accessible_categories_map(client, user_id) if include_categories else _empty_dict()
    )

    incomes, expenses, summaries, tracking, budgets, categories_by_id = await asyncio.gather(
        incomes_task,
        expenses_task,
        summaries_task,
        tracking_task,
        budgets_task,
        categories_task,
    )

    typed_budgets: list[Budget] = budgets
    return PeriodLedgerInput(
        period=period,
        incomes=incomes,
        expenses=expenses,
        daily_summaries=summaries,
        daily_tracking=tracking,
        budgets=typed_budgets,
        categories_by_id=categories_by_id,
    )
