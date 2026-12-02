from __future__ import annotations

import json
from datetime import date, datetime, timedelta, timezone
from pathlib import Path
import unittest
from uuid import UUID, uuid4

from app.core.errors import ConflictError, DomainValidationError
from app.schemas.budgets import Budget
from app.schemas.periods import Period
from app.schemas.tracking import DailySummary, DailyTrackingRecord, TrackingStatus
from app.schemas.transactions import ExpenseTransaction, IncomeTransaction
from app.services.financial_aggregator import PeriodLedgerInput
from app.services.forecast_engine import ALGORITHM_VERSION, compute_period_forecast

FIXTURE_PATH = Path(__file__).resolve().parents[3] / "contracts" / "fixtures" / "f1-02-core.json"
DEFAULT_CATEGORY_ID = UUID("20000000-0000-4000-8000-000000000001")
FIXED_NOW = datetime(2026, 11, 11, 0, 5, 0, tzinfo=timezone.utc)


def _make_period(
    *,
    period_id: UUID | None = None,
    start_date: date = date(2026, 10, 28),
    end_date: date = date(2026, 11, 30),
    opening_balance: int = 500000,
) -> Period:
    return Period(
        id=period_id or UUID("30000000-0000-4000-8000-000000000001"),
        name="Periode Uji",
        start_date=start_date,
        end_date=end_date,
        opening_balance=opening_balance,
        status="ACTIVE",
    )


def _build_ledger(
    *,
    period: Period | None = None,
    incomes: list[tuple[date, int]] | None = None,
    day_entries: list[tuple[date, TrackingStatus, int | None]] | None = None,
    extra_expenses: list[tuple[date, int]] | None = None,
    extra_summaries: list[tuple[date, int]] | None = None,
    extra_tracking: list[tuple[date, TrackingStatus]] | None = None,
    total_budget: int | None = 500000,
) -> PeriodLedgerInput:
    """Build synthetic PeriodLedgerInput cleanly from per-day specs.

    day_entries: (date, status, amount)
      - COMPLETE with amount > 0 creates an expense transaction + COMPLETE tracking row
      - COMPLETE with amount == 0 creates a COMPLETE tracking row with zero expenses
      - NO_SPENDING creates a NO_SPENDING tracking row
      - DAILY_SUMMARY creates a DailySummary (if amount is not None) + DAILY_SUMMARY tracking row
      - INCOMPLETE / UNKNOWN creates the tracking row (and optional expense if amount > 0)
    """
    p = period or _make_period()
    inc_rows = [
        IncomeTransaction(
            id=uuid4(),
            period_id=p.id,
            category_id=DEFAULT_CATEGORY_ID,
            amount=amt,
            transaction_date=d,
            note=None,
            created_at=FIXED_NOW,
        )
        for d, amt in (incomes or [])
    ]
    exp_rows: list[ExpenseTransaction] = []
    sum_rows: list[DailySummary] = []
    trk_rows: list[DailyTrackingRecord] = []

    for d, st, amt in day_entries or []:
        trk_rows.append(
            DailyTrackingRecord(
                period_id=p.id,
                tracking_date=d,
                status=st,
                confirmed_at=FIXED_NOW if st in ("COMPLETE", "NO_SPENDING", "DAILY_SUMMARY") else None,
            )
        )
        if st == "COMPLETE" and amt and amt > 0:
            exp_rows.append(
                ExpenseTransaction(
                    id=uuid4(),
                    period_id=p.id,
                    category_id=DEFAULT_CATEGORY_ID,
                    amount=amt,
                    transaction_date=d,
                    note="Detail",
                    entry_mode="NORMAL",
                    created_at=FIXED_NOW,
                )
            )
        elif st == "DAILY_SUMMARY" and amt is not None:
            sum_rows.append(
                DailySummary(
                    id=uuid4(),
                    period_id=p.id,
                    tracking_date=d,
                    total_amount=amt,
                    note="Ringkasan",
                )
            )
        elif st in ("INCOMPLETE", "UNKNOWN") and amt and amt > 0:
            exp_rows.append(
                ExpenseTransaction(
                    id=uuid4(),
                    period_id=p.id,
                    category_id=DEFAULT_CATEGORY_ID,
                    amount=amt,
                    transaction_date=d,
                    note="Parsial",
                    entry_mode="NORMAL",
                    created_at=FIXED_NOW,
                )
            )

    for d, amt in extra_expenses or []:
        exp_rows.append(
            ExpenseTransaction(
                id=uuid4(),
                period_id=p.id,
                category_id=DEFAULT_CATEGORY_ID,
                amount=amt,
                transaction_date=d,
                note="Extra detail",
                entry_mode="NORMAL",
                created_at=FIXED_NOW,
            )
        )
    for d, amt in extra_summaries or []:
        sum_rows.append(
            DailySummary(
                id=uuid4(),
                period_id=p.id,
                tracking_date=d,
                total_amount=amt,
                note="Extra summary",
            )
        )
    for d, st in extra_tracking or []:
        trk_rows.append(
            DailyTrackingRecord(
                period_id=p.id,
                tracking_date=d,
                status=st,
                confirmed_at=FIXED_NOW,
            )
        )

    budgets = (
        [
            Budget(
                id=UUID("60000000-0000-4000-8000-000000000002"),
                period_id=p.id,
                category_id=None,
                budget_amount=total_budget,
            )
        ]
        if total_budget is not None
        else []
    )
    return PeriodLedgerInput(
        period=p,
        incomes=inc_rows,
        expenses=exp_rows,
        daily_summaries=sum_rows,
        daily_tracking=trk_rows,
        budgets=budgets,
        categories_by_id={},
    )


def _load_fixture_ledger(fixture: dict, owner_id: str, period_id: str) -> PeriodLedgerInput:
    raw_period = next(p for p in fixture["periods"] if p["id"] == period_id)
    period = Period(
        id=UUID(raw_period["id"]),
        name=raw_period["name"],
        start_date=date.fromisoformat(raw_period["start_date"]),
        end_date=date.fromisoformat(raw_period["end_date"]),
        opening_balance=raw_period["opening_balance"],
        status=raw_period["status"],
    )
    incomes = [
        IncomeTransaction(
            id=UUID(x["id"]),
            period_id=UUID(x["period_id"]),
            category_id=UUID(x["category_id"]),
            amount=x["amount"],
            transaction_date=date.fromisoformat(x["transaction_date"]),
            note=x.get("note"),
            created_at=FIXED_NOW,
        )
        for x in fixture["income_transactions"]
        if x["period_id"] == period_id
    ]
    expenses = [
        ExpenseTransaction(
            id=UUID(x["id"]),
            period_id=UUID(x["period_id"]),
            category_id=UUID(x["category_id"]),
            amount=x["amount"],
            transaction_date=date.fromisoformat(x["transaction_date"]),
            note=x.get("description"),
            entry_mode=x.get("entry_mode", "NORMAL"),
            created_at=FIXED_NOW,
        )
        for x in fixture["expense_transactions"]
        if x["period_id"] == period_id
    ]
    summaries = [
        DailySummary(
            id=UUID(x["id"]),
            period_id=UUID(x["period_id"]),
            tracking_date=date.fromisoformat(x["tracking_date"]),
            total_amount=x["total_amount"],
            note=x.get("note"),
        )
        for x in fixture["daily_summaries"]
        if x["owner_id"] == owner_id and x["period_id"] == period_id
    ]
    tracking = [
        DailyTrackingRecord(
            period_id=UUID(x["period_id"]),
            tracking_date=date.fromisoformat(x["tracking_date"]),
            status=x["status"],
            confirmed_at=FIXED_NOW if x["status"] in ("COMPLETE", "NO_SPENDING", "DAILY_SUMMARY") else None,
        )
        for x in fixture["daily_tracking"]
        if x["owner_id"] == owner_id and x["period_id"] == period_id
    ]
    budgets = [
        Budget(
            id=UUID(x["id"]),
            period_id=UUID(x["period_id"]),
            category_id=UUID(x["category_id"]) if x["category_id"] else None,
            budget_amount=x["budget_amount"],
        )
        for x in fixture["budgets"]
        if x["period_id"] == period_id
    ]
    return PeriodLedgerInput(
        period=period,
        incomes=incomes,
        expenses=expenses,
        daily_summaries=summaries,
        daily_tracking=tracking,
        budgets=budgets,
        categories_by_id={},
    )


class ForecastEngineFixtureAndEligibilityTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.fixture = json.loads(FIXTURE_PATH.read_text(encoding="utf-8"))

    def test_fixture_forecast_1_exact_10_decimal_reconciliation(self) -> None:
        expected = self.fixture["forecasts"][0]
        ledger = _load_fixture_ledger(
            self.fixture, expected["owner_id"], expected["period_id"]
        )
        actual = compute_period_forecast(
            ledger,
            as_of_date=date.fromisoformat(expected["as_of_date"]),
            calculated_at=datetime.fromisoformat(expected["calculated_at"].replace("Z", "+00:00")),
        )

        self.assertEqual(actual.algorithm_version, ALGORITHM_VERSION)
        self.assertEqual(actual.data_quality, "MEDIUM")
        self.assertEqual(actual.confirmed_days_current_window, 6)
        self.assertEqual(actual.confirmed_days_previous_window, 5)
        self.assertIsNone(actual.trend_status)
        self.assertEqual(actual.current_ma7, 13833)
        self.assertEqual(actual.previous_ma7, 10400)
        self.assertEqual(actual.trend_change_percent, 33.0128205128)
        self.assertEqual(actual.actual_expenses_to_date, 135000)
        self.assertEqual(actual.remaining_days, 19)
        self.assertEqual(actual.projected_period_expenses, 397833)
        self.assertEqual(actual.budget_total, 500000)
        self.assertEqual(actual.projected_budget_variance, -102167)
        self.assertEqual(actual.current_available_balance, 1365000)
        self.assertEqual(actual.projected_ending_balance, 1102167)
        self.assertEqual(actual.cash_runway_days, 98.6746987952)

    def test_fixture_forecast_2_insufficient_current_window(self) -> None:
        expected = self.fixture["forecasts"][1]
        ledger = _load_fixture_ledger(
            self.fixture, expected["owner_id"], expected["period_id"]
        )
        actual = compute_period_forecast(
            ledger,
            as_of_date=date.fromisoformat(expected["as_of_date"]),
            calculated_at=datetime.fromisoformat(expected["calculated_at"].replace("Z", "+00:00")),
        )

        self.assertEqual(actual.data_quality, "INSUFFICIENT")
        self.assertEqual(actual.confirmed_days_current_window, 1)
        self.assertEqual(actual.confirmed_days_previous_window, 0)
        self.assertEqual(actual.trend_status, "INSUFFICIENT")
        self.assertIsNone(actual.current_ma7)
        self.assertIsNone(actual.previous_ma7)
        self.assertIsNone(actual.trend_change_percent)
        self.assertEqual(actual.actual_expenses_to_date, 8000)
        self.assertEqual(actual.remaining_days, 19)
        self.assertIsNone(actual.budget_total)
        self.assertEqual(actual.current_available_balance, 242000)
        self.assertIsNone(actual.projected_period_expenses)
        self.assertIsNone(actual.projected_budget_variance)
        self.assertIsNone(actual.projected_ending_balance)
        self.assertIsNone(actual.cash_runway_days)

    def test_rem03_regression_forecast_3_cur5_prev1_suppresses_projections_and_trend(self) -> None:
        """REM-01 / REM-03 mandatory regression: cur >= 5, prev < 5 suppresses all projections & trend."""
        fc3 = self.fixture["forecasts"][2]
        ledger = _load_fixture_ledger(self.fixture, fc3["owner_id"], fc3["period_id"])
        actual = compute_period_forecast(
            ledger,
            as_of_date=date.fromisoformat(fc3["as_of_date"]),
            calculated_at=FIXED_NOW,
        )

        # Data quality & confirmed counts preserved
        self.assertEqual(actual.data_quality, "LOW")
        self.assertEqual(actual.confirmed_days_current_window, 5)
        self.assertEqual(actual.confirmed_days_previous_window, 1)

        # Valid actual values strictly before as_of_date=2026-11-05 remain available
        self.assertEqual(actual.actual_expenses_to_date, 64000)
        self.assertEqual(actual.current_available_balance, 1436000)
        self.assertEqual(actual.budget_total, 500000)
        self.assertEqual(actual.remaining_days, 25)
        self.assertEqual(actual.current_ma7, 10800)

        # Strict two-window eligibility: trend and ALL FOUR projection fields suppressed
        self.assertEqual(actual.trend_status, "INSUFFICIENT_HISTORY")
        self.assertIsNone(actual.previous_ma7)
        self.assertIsNone(actual.trend_change_percent)
        self.assertIsNone(actual.projected_period_expenses)
        self.assertIsNone(actual.projected_budget_variance)
        self.assertIsNone(actual.projected_ending_balance)
        self.assertIsNone(actual.cash_runway_days)

    def test_eligibility_boundaries_cur_0_to_4_and_prev_0_to_4_and_5_5_and_7_7(self) -> None:
        as_of = date(2026, 11, 15)
        period = _make_period(start_date=date(2026, 11, 1), end_date=date(2026, 11, 30), opening_balance=1000000)

        # 1) cur = 4, prev = 7 -> INSUFFICIENT, all projections & trend suppressed
        entries_4_7 = [
            (as_of - timedelta(days=d), "COMPLETE", 10000) for d in range(8, 15)
        ] + [
            (as_of - timedelta(days=d), "COMPLETE", 15000) for d in range(1, 5)
        ] + [
            (as_of - timedelta(days=5), "INCOMPLETE", 9000),
            (as_of - timedelta(days=6), "UNKNOWN", None),
        ]
        res_4_7 = compute_period_forecast(_build_ledger(period=period, day_entries=entries_4_7), as_of_date=as_of)
        self.assertEqual(res_4_7.data_quality, "INSUFFICIENT")
        self.assertEqual(res_4_7.confirmed_days_current_window, 4)
        self.assertEqual(res_4_7.confirmed_days_previous_window, 7)
        self.assertEqual(res_4_7.trend_status, "INSUFFICIENT")
        self.assertIsNone(res_4_7.current_ma7)
        self.assertIsNone(res_4_7.projected_period_expenses)
        self.assertIsNone(res_4_7.projected_budget_variance)
        self.assertIsNone(res_4_7.projected_ending_balance)
        self.assertIsNone(res_4_7.cash_runway_days)

        # 2) cur = 7, prev = 4 -> HIGH quality preserved, projections & trend suppressed
        entries_7_4 = [
            (as_of - timedelta(days=d), "COMPLETE", 10000) for d in range(8, 12)
        ] + [
            (as_of - timedelta(days=d), "COMPLETE", 20000) for d in range(1, 8)
        ]
        res_7_4 = compute_period_forecast(_build_ledger(period=period, day_entries=entries_7_4), as_of_date=as_of)
        self.assertEqual(res_7_4.data_quality, "HIGH")
        self.assertEqual(res_7_4.confirmed_days_current_window, 7)
        self.assertEqual(res_7_4.confirmed_days_previous_window, 4)
        self.assertEqual(res_7_4.trend_status, "INSUFFICIENT_HISTORY")
        self.assertEqual(res_7_4.current_ma7, 20000)
        self.assertIsNone(res_7_4.previous_ma7)
        self.assertIsNone(res_7_4.trend_change_percent)
        self.assertIsNone(res_7_4.projected_period_expenses)
        self.assertIsNone(res_7_4.projected_budget_variance)
        self.assertIsNone(res_7_4.projected_ending_balance)
        self.assertIsNone(res_7_4.cash_runway_days)

        # 3) Exact boundary cur = 5, prev = 5 -> LOW quality, eligible!
        # Explicit denominator proof: 5 confirmed days (sum=50000 -> MA7=10000, NOT 50000/7=7143)
        # Includes NO_SPENDING (counts as 0 in numerator and +1 in denominator) & excludes UNKNOWN/INCOMPLETE
        entries_5_5 = [
            (as_of - timedelta(days=14), "COMPLETE", 10000),
            (as_of - timedelta(days=13), "COMPLETE", 10000),
            (as_of - timedelta(days=12), "DAILY_SUMMARY", 20000),
            (as_of - timedelta(days=11), "NO_SPENDING", None),
            (as_of - timedelta(days=10), "COMPLETE", 10000),  # sum=50000 / 5 = 10000
            (as_of - timedelta(days=9), "INCOMPLETE", 5000),  # excluded from MA7 denominator
            (as_of - timedelta(days=8), "UNKNOWN", None),     # excluded from MA7 denominator
            (as_of - timedelta(days=7), "COMPLETE", 20000),
            (as_of - timedelta(days=6), "COMPLETE", 20000),
            (as_of - timedelta(days=5), "DAILY_SUMMARY", 20000),
            (as_of - timedelta(days=4), "NO_SPENDING", None),
            (as_of - timedelta(days=3), "COMPLETE", 15000),   # sum=75000 / 5 = 15000
            (as_of - timedelta(days=2), "INCOMPLETE", 1000),  # excluded from MA7 denominator
        ]
        res_5_5 = compute_period_forecast(_build_ledger(period=period, day_entries=entries_5_5), as_of_date=as_of)
        self.assertEqual(res_5_5.data_quality, "LOW")
        self.assertEqual(res_5_5.confirmed_days_current_window, 5)
        self.assertEqual(res_5_5.confirmed_days_previous_window, 5)
        self.assertEqual(res_5_5.previous_ma7, 10000)
        self.assertEqual(res_5_5.current_ma7, 15000)
        self.assertIsNone(res_5_5.trend_status)
        self.assertEqual(res_5_5.trend_change_percent, 50.0)
        self.assertEqual(res_5_5.remaining_days, 15)
        self.assertEqual(res_5_5.actual_expenses_to_date, 50000 + 5000 + 75000 + 1000)
        self.assertEqual(res_5_5.projected_period_expenses, 131000 + 15000 * 15)
        self.assertEqual(res_5_5.projected_budget_variance, (131000 + 15000 * 15) - 500000)

        # 4) cur = 7, prev = 7 -> HIGH quality, eligible
        entries_7_7 = [
            (as_of - timedelta(days=d), "COMPLETE", 10000) for d in range(8, 15)
        ] + [
            (as_of - timedelta(days=d), "COMPLETE", 12000) for d in range(1, 8)
        ]
        res_7_7 = compute_period_forecast(_build_ledger(period=period, day_entries=entries_7_7), as_of_date=as_of)
        self.assertEqual(res_7_7.data_quality, "HIGH")
        self.assertEqual(res_7_7.confirmed_days_current_window, 7)
        self.assertEqual(res_7_7.confirmed_days_previous_window, 7)
        self.assertEqual(res_7_7.current_ma7, 12000)
        self.assertEqual(res_7_7.previous_ma7, 10000)
        self.assertEqual(res_7_7.trend_change_percent, 20.0)
        self.assertIsNotNone(res_7_7.projected_period_expenses)

    def test_zero_baseline_all_four_cases(self) -> None:
        as_of = date(2026, 11, 15)
        period = _make_period(start_date=date(2026, 11, 1), end_date=date(2026, 11, 30), opening_balance=600000)

        # Case A: prev MA7 == 0, cur MA7 > 0, both windows eligible -> NEW_BASELINE + projections permitted
        entries_prev0_curpos = [
            (as_of - timedelta(days=d), "NO_SPENDING", None) for d in range(8, 13)
        ] + [
            (as_of - timedelta(days=d), "COMPLETE", 20000) for d in range(1, 6)
        ]
        res_a = compute_period_forecast(_build_ledger(period=period, day_entries=entries_prev0_curpos), as_of_date=as_of)
        self.assertEqual(res_a.data_quality, "LOW")
        self.assertEqual(res_a.previous_ma7, 0)
        self.assertEqual(res_a.current_ma7, 20000)
        self.assertEqual(res_a.trend_status, "NEW_BASELINE")
        self.assertIsNone(res_a.trend_change_percent)
        self.assertEqual(res_a.projected_period_expenses, 100000 + 20000 * 15)
        self.assertEqual(res_a.projected_budget_variance, 400000 - 500000)
        self.assertEqual(res_a.projected_ending_balance, 500000 - 20000 * 15)
        self.assertEqual(res_a.cash_runway_days, 25.0)

        # Case B1 (S3): BOTH cur MA7 == 0 and prev MA7 == 0 -> trend_status == NEW_BASELINE, projections null
        entries_both0 = [
            (as_of - timedelta(days=d), "NO_SPENDING", None) for d in range(8, 14)
        ] + [
            (as_of - timedelta(days=d), "NO_SPENDING", None) for d in range(1, 7)
        ]
        res_b1 = compute_period_forecast(_build_ledger(period=period, day_entries=entries_both0), as_of_date=as_of)
        self.assertEqual(res_b1.data_quality, "MEDIUM")
        self.assertEqual(res_b1.current_ma7, 0)
        self.assertEqual(res_b1.previous_ma7, 0)
        self.assertEqual(res_b1.trend_status, "NEW_BASELINE")
        self.assertIsNone(res_b1.trend_change_percent)
        self.assertIsNone(res_b1.projected_period_expenses)
        self.assertIsNone(res_b1.projected_budget_variance)
        self.assertIsNone(res_b1.projected_ending_balance)
        self.assertIsNone(res_b1.cash_runway_days)
        self.assertEqual(res_b1.actual_expenses_to_date, 0)
        self.assertEqual(res_b1.current_available_balance, 600000)
        self.assertTrue(any("Rp0" in item and "projection" in item.lower() for item in res_b1.assumptions))

        # Case B2 (S4): cur MA7 == 0, prev MA7 > 0, both eligible -> trend_change_percent == -100.0, projections null
        entries_cur0_prevpos = [
            (as_of - timedelta(days=d), "COMPLETE", 10000) for d in range(8, 13)
        ] + [
            (as_of - timedelta(days=d), "NO_SPENDING", None) for d in range(1, 8)
        ]
        res_b2 = compute_period_forecast(_build_ledger(period=period, day_entries=entries_cur0_prevpos), as_of_date=as_of)
        self.assertEqual(res_b2.data_quality, "HIGH")
        self.assertEqual(res_b2.current_ma7, 0)
        self.assertEqual(res_b2.previous_ma7, 10000)
        self.assertIsNone(res_b2.trend_status)
        self.assertEqual(res_b2.trend_change_percent, -100.0)
        self.assertIsNone(res_b2.projected_period_expenses)
        self.assertIsNone(res_b2.projected_budget_variance)
        self.assertIsNone(res_b2.projected_ending_balance)
        self.assertIsNone(res_b2.cash_runway_days)
        self.assertEqual(res_b2.actual_expenses_to_date, 50000)
        self.assertEqual(res_b2.current_available_balance, 550000)
        self.assertTrue(any("Rp0" in item and "suppressed" in item.lower() for item in res_b2.assumptions))

        # Case B3: cur MA7 == 0 while prev window ineligible (< 5) -> eligibility gate takes precedence!
        entries_cur0_previnelig = [
            (as_of - timedelta(days=d), "NO_SPENDING", None) for d in range(8, 11)
        ] + [
            (as_of - timedelta(days=d), "NO_SPENDING", None) for d in range(1, 6)
        ]
        res_b3 = compute_period_forecast(_build_ledger(period=period, day_entries=entries_cur0_previnelig), as_of_date=as_of)
        self.assertEqual(res_b3.data_quality, "LOW")
        self.assertEqual(res_b3.trend_status, "INSUFFICIENT_HISTORY")
        self.assertEqual(res_b3.current_ma7, 0)
        self.assertIsNone(res_b3.previous_ma7)
        self.assertIsNone(res_b3.trend_change_percent)
        self.assertIsNone(res_b3.projected_period_expenses)
        self.assertIsNone(res_b3.projected_budget_variance)
        self.assertIsNone(res_b3.projected_ending_balance)
        self.assertIsNone(res_b3.cash_runway_days)

    def test_edge_cases_negative_balance_runway_clamp_zero_remaining_days_no_budget_and_invalid_as_of(self) -> None:
        as_of = date(2026, 11, 15)
        period = _make_period(start_date=date(2026, 11, 1), end_date=date(2026, 11, 15), opening_balance=50000)

        # as_of_date earlier than period start_date -> 422 DomainValidationError
        with self.assertRaises(DomainValidationError):
            compute_period_forecast(_build_ledger(period=period), as_of_date=date(2026, 10, 31))

        # Negative current_available_balance clamps cash_runway_days to 0.0 (OpenAPI minimum: 0)
        # remaining_days == 0 on period.end_date, budget_total == None -> projected_budget_variance == None
        entries = [
            (as_of - timedelta(days=d), "COMPLETE", 10000) for d in range(8, 13)
        ] + [
            (as_of - timedelta(days=d), "COMPLETE", 20000) for d in range(1, 6)
        ]
        res = compute_period_forecast(
            _build_ledger(period=period, day_entries=entries, total_budget=None),
            as_of_date=as_of,
        )
        self.assertEqual(res.actual_expenses_to_date, 150000)
        self.assertEqual(res.current_available_balance, -100000)
        self.assertEqual(res.remaining_days, 0)
        self.assertIsNone(res.budget_total)
        self.assertIsNone(res.projected_budget_variance)
        self.assertEqual(res.projected_period_expenses, 150000)
        self.assertEqual(res.projected_ending_balance, -100000)
        self.assertEqual(res.cash_runway_days, 0.0)

    def test_ledger_integrity_conflicts_fail_closed_409(self) -> None:
        as_of = date(2026, 11, 15)
        d = date(2026, 11, 10)
        period = _make_period(start_date=date(2026, 11, 1), end_date=date(2026, 11, 30))

        conflict_ledgers = [
            ("missing_daily_summary", _build_ledger(period=period, day_entries=[(d, "DAILY_SUMMARY", None)])),
            (
                "complete_with_summary",
                _build_ledger(period=period, day_entries=[(d, "COMPLETE", 10000)], extra_summaries=[(d, 10000)]),
            ),
            (
                "no_spending_with_detail",
                _build_ledger(period=period, day_entries=[(d, "NO_SPENDING", None)], extra_expenses=[(d, 5000)]),
            ),
            (
                "no_spending_with_summary",
                _build_ledger(period=period, day_entries=[(d, "NO_SPENDING", None)], extra_summaries=[(d, 5000)]),
            ),
            (
                "daily_summary_with_detail",
                _build_ledger(period=period, day_entries=[(d, "DAILY_SUMMARY", 10000)], extra_expenses=[(d, 10000)]),
            ),
            (
                "unknown_with_summary",
                _build_ledger(period=period, day_entries=[(d, "UNKNOWN", None)], extra_summaries=[(d, 10000)]),
            ),
            (
                "incomplete_with_summary",
                _build_ledger(period=period, day_entries=[(d, "INCOMPLETE", None)], extra_summaries=[(d, 10000)]),
            ),
            (
                "duplicate_daily_summary",
                _build_ledger(
                    period=period,
                    day_entries=[(d, "DAILY_SUMMARY", 10000)],
                    extra_summaries=[(d, 20000)],
                ),
            ),
            (
                "duplicate_daily_tracking",
                _build_ledger(
                    period=period,
                    day_entries=[(d, "NO_SPENDING", None)],
                    extra_tracking=[(d, "COMPLETE")],
                ),
            ),
        ]

        for label, bad_ledger in conflict_ledgers:
            with self.subTest(conflict=label):
                with self.assertRaises(ConflictError) as ctx:
                    compute_period_forecast(bad_ledger, as_of_date=as_of)
                self.assertEqual(ctx.exception.status_code, 409)


if __name__ == "__main__":
    unittest.main()
