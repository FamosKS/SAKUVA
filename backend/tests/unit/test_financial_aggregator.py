from __future__ import annotations

from datetime import date, datetime, timezone
import json
from pathlib import Path
import unittest
from uuid import UUID, uuid4

from app.core.errors import ConflictError
from app.schemas.budgets import Budget, ConfiguredBudgetStatus, UnconfiguredBudgetStatus
from app.schemas.categories import Category
from app.schemas.periods import Period
from app.schemas.tracking import DailySummary, DailyTrackingRecord
from app.schemas.transactions import ExpenseTransaction, IncomeTransaction
from app.services.financial_aggregator import (
    PeriodLedgerInput,
    compute_budget_statuses,
    compute_category_expense_totals,
    compute_daily_trend_points,
    compute_dashboard_summary,
)

FIXTURE_PATH = Path(__file__).resolve().parents[3] / "contracts" / "fixtures" / "f1-02-core.json"


def _load_fixture_ledger(user_id: str, period_id: str) -> PeriodLedgerInput:
    fixture = json.loads(FIXTURE_PATH.read_text(encoding="utf-8"))
    period_raw = next(p for p in fixture["periods"] if p["id"] == period_id and p["owner_id"] == user_id)
    period = Period(
        id=UUID(period_raw["id"]),
        name=period_raw["name"],
        start_date=date.fromisoformat(period_raw["start_date"]),
        end_date=date.fromisoformat(period_raw["end_date"]),
        opening_balance=period_raw["opening_balance"],
        status=period_raw["status"],
    )
    categories_by_id = {
        UUID(c["id"]): Category(
            id=UUID(c["id"]),
            name=c["name"],
            transaction_type=c["transaction_type"],
            is_active=c["is_active"],
        )
        for c in fixture["categories"]
        if c["owner_id"] is None or c["owner_id"] == user_id
    }
    incomes = [
        IncomeTransaction(
            id=UUID(r["id"]),
            period_id=UUID(r["period_id"]),
            category_id=UUID(r["category_id"]),
            amount=r["amount"],
            transaction_date=date.fromisoformat(r["transaction_date"]),
            note=r.get("note"),
            created_at=datetime.fromisoformat(r["created_at"].replace("Z", "+00:00")),
        )
        for r in fixture["income_transactions"]
        if r["owner_id"] == user_id and r["period_id"] == period_id
    ]
    expenses = [
        ExpenseTransaction(
            id=UUID(r["id"]),
            period_id=UUID(r["period_id"]),
            category_id=UUID(r["category_id"]),
            amount=r["amount"],
            transaction_date=date.fromisoformat(r["transaction_date"]),
            note=r.get("note"),
            entry_mode=r["entry_mode"],
            created_at=datetime.fromisoformat(r["created_at"].replace("Z", "+00:00")),
        )
        for r in fixture["expense_transactions"]
        if r["owner_id"] == user_id and r["period_id"] == period_id
    ]
    summaries = [
        DailySummary(
            id=UUID(r["id"]),
            period_id=UUID(r["period_id"]),
            tracking_date=date.fromisoformat(r["tracking_date"]),
            total_amount=r["total_amount"],
            note=r.get("note"),
        )
        for r in fixture["daily_summaries"]
        if r["owner_id"] == user_id and r["period_id"] == period_id
    ]
    tracking = [
        DailyTrackingRecord(
            period_id=UUID(r["period_id"]),
            tracking_date=date.fromisoformat(r["tracking_date"]),
            status=r["status"],
            confirmed_at=(
                datetime.fromisoformat(r["confirmed_at"].replace("Z", "+00:00"))
                if r["confirmed_at"] is not None
                else None
            ),
        )
        for r in fixture["daily_tracking"]
        if r["owner_id"] == user_id and r["period_id"] == period_id
    ]
    budgets = [
        Budget(
            id=UUID(r["id"]),
            period_id=UUID(r["period_id"]),
            category_id=UUID(r["category_id"]) if r["category_id"] is not None else None,
            budget_amount=r["budget_amount"],
        )
        for r in fixture["budgets"]
        if r["owner_id"] == user_id and r["period_id"] == period_id
    ]
    return PeriodLedgerInput(
        period=period,
        incomes=incomes,
        expenses=expenses,
        daily_summaries=summaries,
        daily_tracking=tracking,
        budgets=budgets,
        categories_by_id=categories_by_id,
    )


class FinancialAggregatorTests(unittest.TestCase):
    def test_empty_ledger_returns_zero_summary_and_empty_lists(self) -> None:
        summary = compute_dashboard_summary(None, as_of_date=date(2026, 11, 11))
        dumped = summary.model_dump(exclude_unset=True)
        self.assertEqual(
            dumped,
            {
                "available_balance": 0,
                "total_income": 0,
                "total_expense": 0,
                "budget_status": [],
                "tracking_status": "UNKNOWN",
            },
        )
        self.assertEqual(compute_category_expense_totals(None), [])
        self.assertEqual(compute_daily_trend_points(None), [])

    def test_reconciles_f1_02_core_fixture_user1_and_user2_exactly(self) -> None:
        u1 = _load_fixture_ledger(
            "10000000-0000-4000-8000-000000000001",
            "30000000-0000-4000-8000-000000000001",
        )
        summary = compute_dashboard_summary(u1, as_of_date=date(2026, 11, 9))
        self.assertEqual(summary.opening_balance, 500000)
        self.assertEqual(summary.total_income, 1000000)
        self.assertEqual(summary.total_expense, 135000)
        self.assertEqual(summary.available_balance, 1365000)
        self.assertEqual(summary.tracking_status, "COMPLETE")

        # Missing as_of_date defaults to UNKNOWN
        summary_unknown = compute_dashboard_summary(u1, as_of_date=date(2026, 11, 11))
        self.assertEqual(summary_unknown.tracking_status, "UNKNOWN")

        # Budget statuses: Total (0.27), Food (0.355), Transport (unconfigured, 12000, null)
        statuses = compute_budget_statuses(u1)
        self.assertEqual(len(statuses), 3)
        total_st = statuses[0]
        self.assertIsInstance(total_st, ConfiguredBudgetStatus)
        self.assertIsNone(total_st.category_id)
        self.assertEqual(total_st.budget_amount, 500000)
        self.assertEqual(total_st.actual_expense, 135000)
        self.assertAlmostEqual(total_st.utilization, 0.27, places=6)

        food_st = statuses[1]
        self.assertIsInstance(food_st, ConfiguredBudgetStatus)
        self.assertEqual(str(food_st.category_id), "20000000-0000-4000-8000-000000000001")
        self.assertEqual(food_st.budget_amount, 200000)
        self.assertEqual(food_st.actual_expense, 71000)
        self.assertAlmostEqual(food_st.utilization, 0.355, places=6)

        transport_st = statuses[2]
        self.assertIsInstance(transport_st, UnconfiguredBudgetStatus)
        self.assertEqual(str(transport_st.category_id), "20000000-0000-4000-8000-000000000002")
        self.assertFalse(transport_st.configured)
        self.assertIsNone(transport_st.budget_amount)
        self.assertEqual(transport_st.actual_expense, 12000)
        self.assertIsNone(transport_st.utilization)

        # Category totals + summaries == total_expense
        cat_totals = compute_category_expense_totals(u1)
        self.assertEqual(
            [(c.category_name, c.total_amount) for c in cat_totals],
            [("Food", 71000), ("Transport", 12000)],
        )
        summary_total = sum(s.total_amount for s in u1.daily_summaries)
        self.assertEqual(sum(c.total_amount for c in cat_totals) + summary_total, summary.total_expense)

        # Trends: 11 confirmed days; excludes 11-01 (INCOMPLETE), 11-03 (UNKNOWN), 11-10 (INCOMPLETE)
        trends = compute_daily_trend_points(u1)
        self.assertEqual(
            [(t.date.isoformat(), t.total_expense) for t in trends],
            [
                ("2026-10-28", 10000),
                ("2026-10-29", 0),
                ("2026-10-30", 5000),
                ("2026-10-31", 22000),
                ("2026-11-02", 15000),
                ("2026-11-04", 12000),
                ("2026-11-05", 18000),
                ("2026-11-06", 0),
                ("2026-11-07", 30000),
                ("2026-11-08", 7000),
                ("2026-11-09", 16000),
            ],
        )

        # User 2 reconciliation
        u2 = _load_fixture_ledger(
            "10000000-0000-4000-8000-000000000002",
            "30000000-0000-4000-8000-000000000002",
        )
        u2_summary = compute_dashboard_summary(u2, as_of_date=date(2026, 11, 4))
        self.assertEqual(u2_summary.total_income, 0)
        self.assertEqual(u2_summary.total_expense, 8000)
        self.assertEqual(u2_summary.available_balance, 242000)
        self.assertEqual(
            [(t.date.isoformat(), t.total_expense) for t in compute_daily_trend_points(u2)],
            [("2026-11-04", 8000)],
        )

    def test_fails_closed_on_source_conflicts_and_supports_partial_incomplete_expenses(self) -> None:
        period = Period(
            id=uuid4(),
            name="Nov",
            start_date=date(2026, 11, 1),
            end_date=date(2026, 11, 30),
            opening_balance=100000,
            status="ACTIVE",
        )
        food_id = uuid4()
        cat = Category(id=food_id, name="Food", transaction_type="EXPENSE", is_active=True)
        now = datetime(2026, 11, 5, 12, 0, tzinfo=timezone.utc)
        exp = ExpenseTransaction(
            id=uuid4(),
            period_id=period.id,
            category_id=food_id,
            amount=15000,
            transaction_date=date(2026, 11, 5),
            note="Lunch",
            entry_mode="QUICK_ADD",
            created_at=now,
        )
        summary_row = DailySummary(
            id=uuid4(),
            period_id=period.id,
            tracking_date=date(2026, 11, 5),
            total_amount=20000,
            note="Summary",
        )

        # Conflict 1: detail + summary on same date -> ConflictError
        conflict_both = PeriodLedgerInput(
            period=period,
            incomes=[],
            expenses=[exp],
            daily_summaries=[summary_row],
            daily_tracking=[],
            budgets=[],
            categories_by_id={food_id: cat},
        )
        with self.assertRaises(ConflictError):
            compute_dashboard_summary(conflict_both, as_of_date=date(2026, 11, 5))

        # Conflict 2: NO_SPENDING with detail expense -> ConflictError
        conflict_no_spending = PeriodLedgerInput(
            period=period,
            incomes=[],
            expenses=[exp],
            daily_summaries=[],
            daily_tracking=[
                DailyTrackingRecord(
                    period_id=period.id,
                    tracking_date=date(2026, 11, 5),
                    status="NO_SPENDING",
                    confirmed_at=now,
                )
            ],
            budgets=[],
            categories_by_id={food_id: cat},
        )
        with self.assertRaises(ConflictError):
            compute_daily_trend_points(conflict_no_spending)

        # Conflict 3: DAILY_SUMMARY status without summary row -> ConflictError
        conflict_orphan_summary = PeriodLedgerInput(
            period=period,
            incomes=[],
            expenses=[],
            daily_summaries=[],
            daily_tracking=[
                DailyTrackingRecord(
                    period_id=period.id,
                    tracking_date=date(2026, 11, 5),
                    status="DAILY_SUMMARY",
                    confirmed_at=now,
                )
            ],
            budgets=[],
            categories_by_id={food_id: cat},
        )
        with self.assertRaises(ConflictError):
            compute_dashboard_summary(conflict_orphan_summary, as_of_date=date(2026, 11, 5))

        # Allowed (P11-D04 Option A): partial detail expense on INCOMPLETE day counts in balance/categories, omitted from trends
        partial_incomplete = PeriodLedgerInput(
            period=period,
            incomes=[],
            expenses=[exp],
            daily_summaries=[],
            daily_tracking=[
                DailyTrackingRecord(
                    period_id=period.id,
                    tracking_date=date(2026, 11, 5),
                    status="INCOMPLETE",
                    confirmed_at=None,
                )
            ],
            budgets=[
                Budget(id=uuid4(), period_id=period.id, category_id=food_id, budget_amount=100000),
            ],
            categories_by_id={food_id: cat},
        )
        res = compute_dashboard_summary(partial_incomplete, as_of_date=date(2026, 11, 5))
        self.assertEqual(res.total_expense, 15000)
        self.assertEqual(res.available_balance, 85000)
        self.assertEqual(res.tracking_status, "INCOMPLETE")
        self.assertEqual(compute_daily_trend_points(partial_incomplete), [])
        self.assertEqual(compute_category_expense_totals(partial_incomplete)[0].total_amount, 15000)
