from __future__ import annotations

from collections import defaultdict
from collections.abc import Mapping, Sequence
from dataclasses import dataclass
from datetime import date, datetime, timedelta, timezone
from uuid import UUID

from app.core.errors import ConflictError
from app.schemas.budgets import (
    Budget,
    BudgetStatus,
    ConfiguredBudgetStatus,
    UnconfiguredBudgetStatus,
)
from app.schemas.categories import Category
from app.schemas.dashboard import CategoryExpenseTotal, DashboardSummary, TrendPoint
from app.schemas.periods import Period
from app.schemas.tracking import DailySummary, DailyTrackingRecord
from app.schemas.transactions import ExpenseTransaction, IncomeTransaction

_JAKARTA_TZ = timezone(timedelta(hours=7))


def jakarta_today() -> date:
    """Return the current calendar date in Asia/Jakarta (UTC+07:00)."""
    return datetime.now(_JAKARTA_TZ).date()


@dataclass(frozen=True)
class PeriodLedgerInput:
    period: Period
    incomes: Sequence[IncomeTransaction]
    expenses: Sequence[ExpenseTransaction]
    daily_summaries: Sequence[DailySummary]
    daily_tracking: Sequence[DailyTrackingRecord]
    budgets: Sequence[Budget]
    categories_by_id: Mapping[UUID, Category]


def _index_and_validate_ledger(
    ledger: PeriodLedgerInput,
) -> tuple[
    dict[date, list[ExpenseTransaction]],
    dict[date, DailySummary],
    dict[date, DailyTrackingRecord],
]:
    """Fail-closed source conflict gate preventing detail vs. summary double counting."""
    expenses_by_date: dict[date, list[ExpenseTransaction]] = defaultdict(list)
    for exp in ledger.expenses:
        expenses_by_date[exp.transaction_date].append(exp)

    summaries_by_date: dict[date, DailySummary] = {}
    for summary in ledger.daily_summaries:
        if summary.tracking_date in summaries_by_date:
            raise ConflictError("Duplicate daily expense summary for the same date")
        summaries_by_date[summary.tracking_date] = summary

    tracking_by_date: dict[date, DailyTrackingRecord] = {}
    for record in ledger.daily_tracking:
        if record.tracking_date in tracking_by_date:
            raise ConflictError("Duplicate daily tracking record for the same date")
        tracking_by_date[record.tracking_date] = record

    for summary_date in summaries_by_date:
        if summary_date in expenses_by_date:
            raise ConflictError("Daily summary and detailed expenses cannot exist on the same date")

    for tracking_date, record in tracking_by_date.items():
        has_detail = tracking_date in expenses_by_date
        has_summary = tracking_date in summaries_by_date
        if record.status == "NO_SPENDING" and (has_detail or has_summary):
            raise ConflictError("Tracking status conflicts with existing financial records for this date")
        if record.status == "DAILY_SUMMARY" and (not has_summary or has_detail):
            raise ConflictError("Daily summary status is inconsistent with daily records")
        if record.status in ("COMPLETE", "INCOMPLETE", "UNKNOWN") and has_summary:
            raise ConflictError("Daily summary and detailed expenses cannot exist on the same date")

    return expenses_by_date, summaries_by_date, tracking_by_date


def compute_budget_statuses(ledger: PeriodLedgerInput) -> list[BudgetStatus]:
    """Compute configured and unconfigured budget statuses without division by zero."""
    _index_and_validate_ledger(ledger)

    detail_by_category: dict[UUID, int] = defaultdict(int)
    detail_total = 0
    for exp in ledger.expenses:
        detail_total += exp.amount
        detail_by_category[exp.category_id] += exp.amount

    summary_total = sum(s.total_amount for s in ledger.daily_summaries)
    total_expense = detail_total + summary_total

    configured_categories: set[UUID] = set()
    configured_total: list[ConfiguredBudgetStatus] = []
    configured_by_cat: list[ConfiguredBudgetStatus] = []

    for budget in ledger.budgets:
        if budget.category_id is None:
            actual = total_expense
            configured_total.append(
                ConfiguredBudgetStatus(
                    id=budget.id,
                    period_id=budget.period_id,
                    category_id=None,
                    configured=True,
                    budget_amount=budget.budget_amount,
                    actual_expense=actual,
                    utilization=actual / budget.budget_amount,
                )
            )
        else:
            configured_categories.add(budget.category_id)
            actual = detail_by_category.get(budget.category_id, 0)
            configured_by_cat.append(
                ConfiguredBudgetStatus(
                    id=budget.id,
                    period_id=budget.period_id,
                    category_id=budget.category_id,
                    configured=True,
                    budget_amount=budget.budget_amount,
                    actual_expense=actual,
                    utilization=actual / budget.budget_amount,
                )
            )

    configured_by_cat.sort(key=lambda item: str(item.category_id))

    unconfigured: list[UnconfiguredBudgetStatus] = [
        UnconfiguredBudgetStatus(
            period_id=ledger.period.id,
            category_id=category_id,
            configured=False,
            budget_amount=None,
            actual_expense=actual,
            utilization=None,
        )
        for category_id, actual in sorted(detail_by_category.items(), key=lambda kv: str(kv[0]))
        if category_id not in configured_categories
    ]

    return [*configured_total, *configured_by_cat, *unconfigured]


def compute_dashboard_summary(
    ledger: PeriodLedgerInput | None,
    *,
    as_of_date: date | None = None,
) -> DashboardSummary:
    """Compute canonical period totals, budget statuses, and as-of tracking status."""
    if ledger is None:
        return DashboardSummary(
            total_income=0,
            total_expense=0,
            available_balance=0,
            budget_status=[],
            tracking_status="UNKNOWN",
        )

    _, _, tracking_by_date = _index_and_validate_ledger(ledger)

    total_income = sum(inc.amount for inc in ledger.incomes)
    detail_expense = sum(exp.amount for exp in ledger.expenses)
    summary_expense = sum(s.total_amount for s in ledger.daily_summaries)
    total_expense = detail_expense + summary_expense
    available_balance = ledger.period.opening_balance + total_income - total_expense
    budget_status = compute_budget_statuses(ledger)

    target_date = as_of_date or jakarta_today()
    tracking_record = tracking_by_date.get(target_date)
    tracking_status = tracking_record.status if tracking_record is not None else "UNKNOWN"

    return DashboardSummary(
        period_id=ledger.period.id,
        opening_balance=ledger.period.opening_balance,
        total_income=total_income,
        total_expense=total_expense,
        available_balance=available_balance,
        budget_status=budget_status,
        tracking_status=tracking_status,
    )


def compute_category_expense_totals(
    ledger: PeriodLedgerInput | None,
    *,
    start_date: date | None = None,
    end_date: date | None = None,
) -> list[CategoryExpenseTotal]:
    """Aggregate detail expense totals by category within optional [start_date, end_date]."""
    if ledger is None:
        return []

    _index_and_validate_ledger(ledger)

    totals_by_category: dict[UUID, int] = defaultdict(int)
    for exp in ledger.expenses:
        if start_date is not None and exp.transaction_date < start_date:
            continue
        if end_date is not None and exp.transaction_date > end_date:
            continue
        totals_by_category[exp.category_id] += exp.amount

    results: list[CategoryExpenseTotal] = []
    for category_id, amount in totals_by_category.items():
        category = ledger.categories_by_id.get(category_id)
        category_name = category.name if category is not None else "Uncategorized"
        results.append(
            CategoryExpenseTotal(
                category_id=category_id,
                category_name=category_name,
                total_amount=amount,
            )
        )

    results.sort(key=lambda item: (-item.total_amount, item.category_name.lower(), str(item.category_id)))
    return results


def compute_daily_trend_points(
    ledger: PeriodLedgerInput | None,
    *,
    start_date: date | None = None,
    end_date: date | None = None,
) -> list[TrendPoint]:
    """Build confirmed daily expense series ordered by date ASC.

    UNKNOWN and INCOMPLETE days are omitted so unconfirmed days are never coerced to zero.
    """
    if ledger is None:
        return []

    expenses_by_date, summaries_by_date, tracking_by_date = _index_and_validate_ledger(ledger)

    points: list[TrendPoint] = []
    for tracking_date in sorted(tracking_by_date):
        if start_date is not None and tracking_date < start_date:
            continue
        if end_date is not None and tracking_date > end_date:
            continue
        record = tracking_by_date[tracking_date]
        if record.status == "COMPLETE":
            day_total = sum(exp.amount for exp in expenses_by_date.get(tracking_date, ()))
            points.append(TrendPoint(date=tracking_date, total_expense=day_total))
        elif record.status == "NO_SPENDING":
            points.append(TrendPoint(date=tracking_date, total_expense=0))
        elif record.status == "DAILY_SUMMARY":
            points.append(
                TrendPoint(
                    date=tracking_date,
                    total_expense=summaries_by_date[tracking_date].total_amount,
                )
            )
        # UNKNOWN and INCOMPLETE remain missing observations and are omitted.

    return points
