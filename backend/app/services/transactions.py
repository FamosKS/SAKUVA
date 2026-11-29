from __future__ import annotations

from datetime import date, datetime, timezone
from uuid import UUID

from app.core.errors import DomainValidationError, NotFoundError
from app.core.postgrest import PostgRESTClient
from app.repositories.categories import get_category_record
from app.repositories.periods import get_period
from app.repositories.templates import get_template, record_template_usage
from app.repositories.transactions import (
    create_expense,
    create_income,
    delete_expense,
    delete_income,
    get_expense,
    get_income,
    list_expenses,
    list_incomes,
    update_expense,
    update_income,
)
from app.schemas.categories import Category, CategoryTransactionType
from app.schemas.pagination import PaginationParams
from app.schemas.transactions import (
    ExpenseCreate,
    ExpenseCreated,
    ExpenseTransaction,
    IncomeTransaction,
    TransactionCreate,
    TransactionUpdate,
)


def validate_date_range(start_date: date | None, end_date: date | None) -> None:
    if start_date is not None and end_date is not None and end_date < start_date:
        raise DomainValidationError("end_date must be greater than or equal to start_date")


async def ensure_period_contains_date(
    client: PostgRESTClient,
    user_id: UUID,
    period_id: UUID,
    transaction_date: date,
) -> None:
    period = await get_period(client, user_id, period_id)
    if not (period.start_date <= transaction_date <= period.end_date):
        raise DomainValidationError("transaction_date must fall within the financial period")


async def ensure_active_category(
    client: PostgRESTClient,
    user_id: UUID,
    category_id: UUID,
    expected_type: CategoryTransactionType,
) -> Category:
    record = await get_category_record(client, category_id)
    if record is None:
        raise NotFoundError("Category not found")
    if record.owner_id is not None and record.owner_id != user_id:
        raise NotFoundError("Category not found")
    if not record.category.is_active:
        raise DomainValidationError("Category is inactive")
    if record.category.transaction_type != expected_type:
        raise DomainValidationError(f"Category must have transaction_type {expected_type}")
    return record.category


async def list_caller_incomes(
    client: PostgRESTClient,
    user_id: UUID,
    pagination: PaginationParams,
    *,
    period_id: UUID | None = None,
    start_date: date | None = None,
    end_date: date | None = None,
) -> list[IncomeTransaction]:
    validate_date_range(start_date, end_date)
    return await list_incomes(
        client,
        user_id,
        pagination,
        period_id=period_id,
        start_date=start_date,
        end_date=end_date,
    )


async def get_caller_income(
    client: PostgRESTClient,
    user_id: UUID,
    income_id: UUID,
) -> IncomeTransaction:
    return await get_income(client, user_id, income_id)


async def create_caller_income(
    client: PostgRESTClient,
    user_id: UUID,
    payload: TransactionCreate,
) -> IncomeTransaction:
    await ensure_period_contains_date(client, user_id, payload.period_id, payload.transaction_date)
    await ensure_active_category(client, user_id, payload.category_id, "INCOME")
    return await create_income(client, user_id, payload)


async def update_caller_income(
    client: PostgRESTClient,
    user_id: UUID,
    income_id: UUID,
    payload: TransactionUpdate,
) -> IncomeTransaction:
    existing = await get_income(client, user_id, income_id)
    updates = payload.model_dump(exclude_unset=True)
    if not updates:
        return existing

    if "period_id" in updates or "transaction_date" in updates:
        target_period_id = updates.get("period_id", existing.period_id)
        target_date = updates.get("transaction_date", existing.transaction_date)
        await ensure_period_contains_date(client, user_id, target_period_id, target_date)

    if "category_id" in updates:
        await ensure_active_category(client, user_id, updates["category_id"], "INCOME")

    return await update_income(client, user_id, income_id, updates)


async def delete_caller_income(
    client: PostgRESTClient,
    user_id: UUID,
    income_id: UUID,
) -> None:
    await delete_income(client, user_id, income_id)


async def list_caller_expenses(
    client: PostgRESTClient,
    user_id: UUID,
    pagination: PaginationParams,
    *,
    period_id: UUID | None = None,
    start_date: date | None = None,
    end_date: date | None = None,
) -> list[ExpenseTransaction]:
    validate_date_range(start_date, end_date)
    return await list_expenses(
        client,
        user_id,
        pagination,
        period_id=period_id,
        start_date=start_date,
        end_date=end_date,
    )


async def get_caller_expense(
    client: PostgRESTClient,
    user_id: UUID,
    expense_id: UUID,
) -> ExpenseTransaction:
    return await get_expense(client, user_id, expense_id)


async def create_caller_expense(
    client: PostgRESTClient,
    user_id: UUID,
    payload: ExpenseCreate,
) -> ExpenseCreated:
    await ensure_period_contains_date(client, user_id, payload.period_id, payload.transaction_date)
    category = await ensure_active_category(client, user_id, payload.category_id, "EXPENSE")

    template = None
    if payload.template_id is not None:
        template = await get_template(client, user_id, payload.template_id)

    expense = await create_expense(client, user_id, payload)

    if template is not None:
        await record_template_usage(
            client,
            user_id,
            template,
            used_at=datetime.now(timezone.utc),
        )

    return ExpenseCreated(
        transaction_id=expense.id,
        amount=expense.amount,
        category=category,
        transaction_date=expense.transaction_date,
        entry_mode=expense.entry_mode,
        created_at=expense.created_at,
    )


async def update_caller_expense(
    client: PostgRESTClient,
    user_id: UUID,
    expense_id: UUID,
    payload: TransactionUpdate,
) -> ExpenseTransaction:
    existing = await get_expense(client, user_id, expense_id)
    updates = payload.model_dump(exclude_unset=True)
    if not updates:
        return existing

    if "period_id" in updates or "transaction_date" in updates:
        target_period_id = updates.get("period_id", existing.period_id)
        target_date = updates.get("transaction_date", existing.transaction_date)
        await ensure_period_contains_date(client, user_id, target_period_id, target_date)

    if "category_id" in updates:
        await ensure_active_category(client, user_id, updates["category_id"], "EXPENSE")

    return await update_expense(client, user_id, expense_id, updates)


async def delete_caller_expense(
    client: PostgRESTClient,
    user_id: UUID,
    expense_id: UUID,
) -> None:
    await delete_expense(client, user_id, expense_id)
