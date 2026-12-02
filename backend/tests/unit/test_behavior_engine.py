from __future__ import annotations

from datetime import date, datetime, timedelta, timezone
import json
from pathlib import Path
import unittest
from uuid import UUID, uuid4

from app.core.errors import ConflictError
from app.schemas.behavior import BehaviorRuleConfig
from app.schemas.budgets import Budget
from app.schemas.categories import Category
from app.schemas.periods import Period
from app.schemas.tracking import DailySummary, DailyTrackingRecord
from app.schemas.transactions import ExpenseTransaction
from app.services.behavior_engine import (
    RULE_BUDGET_EXCEEDED,
    RULE_CATEGORY_SPENDING_SPIKE,
    RULE_HIGH_SPENDING_PACE,
    build_insight_fingerprint,
    compute_elapsed_days,
    evaluate_behavior_rules,
)
from app.services.financial_aggregator import PeriodLedgerInput

USER_ID = UUID("10000000-0000-4000-8000-000000000001")
PERIOD_ID = UUID("30000000-0000-4000-8000-000000000001")
FOOD_ID = UUID("20000000-0000-4000-8000-000000000001")
TRANSPORT_ID = UUID("20000000-0000-4000-8000-000000000002")

RULE_ID_EXCEEDED = UUID("c1000000-0000-4000-8000-000000000001")
RULE_ID_PACE = UUID("c1000000-0000-4000-8000-000000000002")
RULE_ID_SPIKE = UUID("c1000000-0000-4000-8000-000000000003")


def _default_rules(
    *,
    exceeded_active: bool = True,
    pace_active: bool = True,
    spike_active: bool = True,
    threshold_gap: float = 0.20,
    minimum_elapsed_ratio: float = 0.20,
    increase_threshold: float = 0.30,
    min_previous_daily_average: float = 10000,
    min_current_spending_days: int = 2,
) -> list[BehaviorRuleConfig]:
    return [
        BehaviorRuleConfig(
            id=RULE_ID_EXCEEDED,
            rule_key=RULE_BUDGET_EXCEEDED,
            parameters={"threshold": 1.0, "severity": "CRITICAL"},
            version=1,
            is_active=exceeded_active,
        ),
        BehaviorRuleConfig(
            id=RULE_ID_PACE,
            rule_key=RULE_HIGH_SPENDING_PACE,
            parameters={
                "threshold_gap": threshold_gap,
                "minimum_elapsed_ratio": minimum_elapsed_ratio,
                "severity": "WARNING",
            },
            version=1,
            is_active=pace_active,
        ),
        BehaviorRuleConfig(
            id=RULE_ID_SPIKE,
            rule_key=RULE_CATEGORY_SPENDING_SPIKE,
            parameters={
                "increase_threshold": increase_threshold,
                "min_previous_daily_average": min_previous_daily_average,
                "min_current_spending_days": min_current_spending_days,
                "window_days": 7,
                "min_confirmed_days": 5,
                "severity": "WARNING",
            },
            version=1,
            is_active=spike_active,
        ),
    ]


def _make_period(start: date = date(2026, 11, 1), end: date = date(2026, 11, 30)) -> Period:
    return Period(
        id=PERIOD_ID,
        name="November 2026",
        start_date=start,
        end_date=end,
        opening_balance=500000,
        status="ACTIVE",
    )


def _make_expense(
    amount: int,
    tx_date: date,
    category_id: UUID = FOOD_ID,
) -> ExpenseTransaction:
    return ExpenseTransaction(
        id=uuid4(),
        period_id=PERIOD_ID,
        category_id=category_id,
        amount=amount,
        transaction_date=tx_date,
        note="Synthetic",
        entry_mode="QUICK_ADD",
        created_at=datetime(2026, 11, 1, 10, 0, tzinfo=timezone.utc),
    )


def _make_tracking(tx_date: date, status: str) -> DailyTrackingRecord:
    confirmed = (
        datetime(2026, 11, 1, 22, 0, tzinfo=timezone.utc)
        if status in ("COMPLETE", "NO_SPENDING", "DAILY_SUMMARY")
        else None
    )
    return DailyTrackingRecord(
        period_id=PERIOD_ID,
        tracking_date=tx_date,
        status=status,  # type: ignore[arg-type]
        confirmed_at=confirmed,
    )


def _categories_map() -> dict[UUID, Category]:
    return {
        FOOD_ID: Category(
            id=FOOD_ID,
            name="Makanan & Minuman",
            transaction_type="EXPENSE",
            is_active=True,
        ),
        TRANSPORT_ID: Category(
            id=TRANSPORT_ID,
            name="Transportasi",
            transaction_type="EXPENSE",
            is_active=True,
        ),
    }


class BehaviorEngineUnitTests(unittest.TestCase):
    def test_be01_be02_be03_budget_exceeded_boundaries_and_precedence(self) -> None:
        period = _make_period(date(2026, 11, 1), date(2026, 11, 30))
        budgets = [
            Budget(id=uuid4(), period_id=PERIOD_ID, category_id=FOOD_ID, budget_amount=200000)
        ]

        # BE-01: actual < budget -> no BUDGET_EXCEEDED
        ledger_under = PeriodLedgerInput(
            period=period,
            incomes=[],
            expenses=[_make_expense(199999, date(2026, 11, 25))],
            daily_summaries=[],
            daily_tracking=[],
            budgets=budgets,
            categories_by_id=_categories_map(),
        )
        res_under = evaluate_behavior_rules(
            user_id=USER_ID,
            ledger=ledger_under,
            rules=_default_rules(pace_active=False, spike_active=False),
            as_of_date=date(2026, 11, 25),
        )
        self.assertEqual(res_under, [])

        # BE-02: actual == budget -> triggers BUDGET_EXCEEDED (CRITICAL), NOT HIGH_SPENDING_PACE
        ledger_equal = PeriodLedgerInput(
            period=period,
            incomes=[],
            expenses=[_make_expense(200000, date(2026, 11, 10))],
            daily_summaries=[],
            daily_tracking=[],
            budgets=budgets,
            categories_by_id=_categories_map(),
        )
        res_equal = evaluate_behavior_rules(
            user_id=USER_ID,
            ledger=ledger_equal,
            rules=_default_rules(spike_active=False),
            as_of_date=date(2026, 11, 10),
        )
        self.assertEqual(len(res_equal), 1)
        self.assertEqual(res_equal[0].rule_key, RULE_BUDGET_EXCEEDED)
        self.assertEqual(res_equal[0].severity, "CRITICAL")
        self.assertEqual(
            res_equal[0].fingerprint,
            build_insight_fingerprint(USER_ID, PERIOD_ID, RULE_BUDGET_EXCEEDED, FOOD_ID),
        )

        # BE-03: actual > budget (total budget includes validated daily summary) -> triggers CRITICAL
        total_budget = [
            Budget(id=uuid4(), period_id=PERIOD_ID, category_id=None, budget_amount=100000)
        ]
        ledger_over = PeriodLedgerInput(
            period=period,
            incomes=[],
            expenses=[_make_expense(60000, date(2026, 11, 2))],
            daily_summaries=[
                DailySummary(
                    id=uuid4(),
                    period_id=PERIOD_ID,
                    tracking_date=date(2026, 11, 3),
                    total_amount=50000,
                    note="Rekap",
                )
            ],
            daily_tracking=[
                _make_tracking(date(2026, 11, 2), "COMPLETE"),
                _make_tracking(date(2026, 11, 3), "DAILY_SUMMARY"),
            ],
            budgets=total_budget,
            categories_by_id=_categories_map(),
        )
        res_over = evaluate_behavior_rules(
            user_id=USER_ID,
            ledger=ledger_over,
            rules=_default_rules(spike_active=False),
            as_of_date=date(2026, 11, 10),
        )
        self.assertEqual(len(res_over), 1)
        self.assertEqual(res_over[0].rule_key, RULE_BUDGET_EXCEEDED)
        self.assertEqual(res_over[0].metric_snapshot["scope"], "TOTAL")
        self.assertEqual(res_over[0].metric_snapshot["actual_spending"], 110000)
        self.assertEqual(
            res_over[0].fingerprint,
            build_insight_fingerprint(USER_ID, PERIOD_ID, RULE_BUDGET_EXCEEDED, None),
        )

    def test_be04_be05_high_spending_pace_and_elapsed_days(self) -> None:
        # 10-day period (Nov 1..10): as_of=Nov 3 -> elapsed=3, time_ratio=0.30 (>= 0.20)
        period = _make_period(date(2026, 11, 1), date(2026, 11, 10))
        self.assertEqual(compute_elapsed_days(period.start_date, period.end_date, date(2026, 10, 31)), (0, 10))
        self.assertEqual(compute_elapsed_days(period.start_date, period.end_date, date(2026, 11, 1)), (1, 10))
        self.assertEqual(compute_elapsed_days(period.start_date, period.end_date, date(2026, 11, 3)), (3, 10))
        self.assertEqual(compute_elapsed_days(period.start_date, period.end_date, date(2026, 11, 20)), (10, 10))

        budgets = [
            Budget(id=uuid4(), period_id=PERIOD_ID, category_id=None, budget_amount=100000)
        ]

        # BE-04: spending_ratio=0.49, time_ratio=0.30 -> pace_gap=0.19 < 0.20 -> no insight
        ledger_below = PeriodLedgerInput(
            period=period,
            incomes=[],
            expenses=[_make_expense(49000, date(2026, 11, 2))],
            daily_summaries=[],
            daily_tracking=[],
            budgets=budgets,
            categories_by_id=_categories_map(),
        )
        res_below = evaluate_behavior_rules(
            user_id=USER_ID,
            ledger=ledger_below,
            rules=_default_rules(spike_active=False),
            as_of_date=date(2026, 11, 3),
        )
        self.assertEqual(res_below, [])

        # BE-05: exact boundary spending_ratio=0.50, time_ratio=0.30 -> pace_gap=0.20 >= 0.20
        ledger_exact = PeriodLedgerInput(
            period=period,
            incomes=[],
            expenses=[_make_expense(50000, date(2026, 11, 2))],
            daily_summaries=[],
            daily_tracking=[],
            budgets=budgets,
            categories_by_id=_categories_map(),
        )
        res_exact = evaluate_behavior_rules(
            user_id=USER_ID,
            ledger=ledger_exact,
            rules=_default_rules(spike_active=False),
            as_of_date=date(2026, 11, 3),
        )
        self.assertEqual(len(res_exact), 1)
        self.assertEqual(res_exact[0].rule_key, RULE_HIGH_SPENDING_PACE)
        self.assertEqual(res_exact[0].severity, "WARNING")
        self.assertAlmostEqual(res_exact[0].metric_snapshot["pace_gap"], 0.20, places=6)

        # Early period guard: day 1 of 10 -> time_ratio=0.10 < 0.20 -> suppressed
        res_early = evaluate_behavior_rules(
            user_id=USER_ID,
            ledger=ledger_exact,
            rules=_default_rules(spike_active=False),
            as_of_date=date(2026, 11, 1),
        )
        self.assertEqual(res_early, [])

        # Before period start: elapsed_days=0 -> suppressed
        res_pre = evaluate_behavior_rules(
            user_id=USER_ID,
            ledger=ledger_exact,
            rules=_default_rules(spike_active=False),
            as_of_date=date(2026, 10, 31),
        )
        self.assertEqual(res_pre, [])

    def test_be06_be07_missing_budget_and_inactive_rules(self) -> None:
        period = _make_period(date(2026, 11, 1), date(2026, 11, 10))
        # BE-06: unconfigured / missing budget produces no division by zero
        ledger_no_budget = PeriodLedgerInput(
            period=period,
            incomes=[],
            expenses=[_make_expense(500000, date(2026, 11, 5))],
            daily_summaries=[],
            daily_tracking=[],
            budgets=[],
            categories_by_id=_categories_map(),
        )
        self.assertEqual(
            evaluate_behavior_rules(
                user_id=USER_ID,
                ledger=ledger_no_budget,
                rules=_default_rules(spike_active=False),
                as_of_date=date(2026, 11, 5),
            ),
            [],
        )

        # BE-07: inactive rules do not emit
        ledger_over = PeriodLedgerInput(
            period=period,
            incomes=[],
            expenses=[_make_expense(200000, date(2026, 11, 5))],
            daily_summaries=[],
            daily_tracking=[],
            budgets=[Budget(id=uuid4(), period_id=PERIOD_ID, category_id=None, budget_amount=100000)],
            categories_by_id=_categories_map(),
        )
        self.assertEqual(
            evaluate_behavior_rules(
                user_id=USER_ID,
                ledger=ledger_over,
                rules=_default_rules(exceeded_active=False, pace_active=False, spike_active=False),
                as_of_date=date(2026, 11, 5),
            ),
            [],
        )

    def test_both_total_and_category_budgets_emit_distinct_fingerprints(self) -> None:
        period = _make_period(date(2026, 11, 1), date(2026, 11, 10))
        ledger = PeriodLedgerInput(
            period=period,
            incomes=[],
            expenses=[_make_expense(120000, date(2026, 11, 4), FOOD_ID)],
            daily_summaries=[],
            daily_tracking=[],
            budgets=[
                Budget(id=uuid4(), period_id=PERIOD_ID, category_id=None, budget_amount=200000),
                Budget(id=uuid4(), period_id=PERIOD_ID, category_id=FOOD_ID, budget_amount=100000),
            ],
            categories_by_id=_categories_map(),
        )
        # as_of=Nov 4 -> time_ratio=0.40; TOTAL spending=0.60 -> gap=0.20 (HIGH_SPENDING_PACE)
        # FOOD spending=120000 >= 100000 (BUDGET_EXCEEDED)
        results = evaluate_behavior_rules(
            user_id=USER_ID,
            ledger=ledger,
            rules=_default_rules(spike_active=False),
            as_of_date=date(2026, 11, 4),
        )
        by_key = {r.rule_key: r for r in results}
        self.assertEqual(set(by_key.keys()), {RULE_HIGH_SPENDING_PACE, RULE_BUDGET_EXCEEDED})
        self.assertEqual(by_key[RULE_HIGH_SPENDING_PACE].metric_snapshot["scope"], "TOTAL")
        self.assertEqual(by_key[RULE_BUDGET_EXCEEDED].metric_snapshot["scope"], "CATEGORY")
        self.assertNotEqual(
            by_key[RULE_HIGH_SPENDING_PACE].fingerprint,
            by_key[RULE_BUDGET_EXCEEDED].fingerprint,
        )

    def test_category_spending_spike_windows_guards_and_exclusions(self) -> None:
        # Period covers Nov 1..Nov 30; as_of_date = Nov 15
        # Previous window: Nov 1..Nov 7 (7 days)
        # Current window:  Nov 8..Nov 14 (7 days)
        period = _make_period(date(2026, 11, 1), date(2026, 11, 30))

        # 5 confirmed previous days (Nov 1..5): 10,000 each -> prev_avg = 10,000
        # Nov 6 = DAILY_SUMMARY (excluded!), Nov 7 = UNKNOWN (excluded!)
        # 5 confirmed current days (Nov 8..12): 13,000 each on 5 days -> curr_avg = 13,000 (+30.0%)
        # Nov 13 = INCOMPLETE (excluded!), Nov 14 = unrecorded (excluded!)
        expenses = [
            *[_make_expense(10000, date(2026, 11, d), FOOD_ID) for d in range(1, 6)],
            *[_make_expense(13000, date(2026, 11, d), FOOD_ID) for d in range(8, 13)],
        ]
        tracking = [
            *[_make_tracking(date(2026, 11, d), "COMPLETE") for d in range(1, 6)],
            _make_tracking(date(2026, 11, 6), "DAILY_SUMMARY"),
            _make_tracking(date(2026, 11, 7), "UNKNOWN"),
            *[_make_tracking(date(2026, 11, d), "COMPLETE") for d in range(8, 13)],
            _make_tracking(date(2026, 11, 13), "INCOMPLETE"),
        ]
        summaries = [
            DailySummary(
                id=uuid4(),
                period_id=PERIOD_ID,
                tracking_date=date(2026, 11, 6),
                total_amount=99000,
                note="Summary excluded from category spike",
            )
        ]

        ledger = PeriodLedgerInput(
            period=period,
            incomes=[],
            expenses=expenses,
            daily_summaries=summaries,
            daily_tracking=tracking,
            budgets=[],
            categories_by_id=_categories_map(),
        )

        results = evaluate_behavior_rules(
            user_id=USER_ID,
            ledger=ledger,
            rules=_default_rules(exceeded_active=False, pace_active=False),
            as_of_date=date(2026, 11, 15),
        )
        self.assertEqual(len(results), 1)
        insight = results[0]
        self.assertEqual(insight.rule_key, RULE_CATEGORY_SPENDING_SPIKE)
        self.assertEqual(insight.severity, "WARNING")
        self.assertEqual(insight.metric_snapshot["current_confirmed_days"], 5)
        self.assertEqual(insight.metric_snapshot["previous_confirmed_days"], 5)
        self.assertEqual(insight.metric_snapshot["previous_daily_average"], 10000.0)
        self.assertEqual(insight.metric_snapshot["current_daily_average"], 13000.0)
        self.assertAlmostEqual(insight.metric_snapshot["relative_increase"], 0.30, places=6)
        self.assertEqual(insight.metric_snapshot["current_spending_days"], 5)

        # Single-transaction guard: same total (65,000) concentrated on ONLY 1 day -> suppressed!
        one_off_expenses = [
            *[_make_expense(10000, date(2026, 11, d), FOOD_ID) for d in range(1, 6)],
            _make_expense(65000, date(2026, 11, 8), FOOD_ID),
        ]
        one_off_ledger = PeriodLedgerInput(
            period=period,
            incomes=[],
            expenses=one_off_expenses,
            daily_summaries=summaries,
            daily_tracking=tracking,
            budgets=[],
            categories_by_id=_categories_map(),
        )
        self.assertEqual(
            evaluate_behavior_rules(
                user_id=USER_ID,
                ledger=one_off_ledger,
                rules=_default_rules(exceeded_active=False, pace_active=False),
                as_of_date=date(2026, 11, 15),
            ),
            [],
        )

        # Insufficient confirmed days (only 4 COMPLETE/NO_SPENDING in previous window) -> suppressed!
        tracking_only_4_prev = [
            *[_make_tracking(date(2026, 11, d), "COMPLETE") for d in range(1, 5)],
            _make_tracking(date(2026, 11, 5), "INCOMPLETE"),
            _make_tracking(date(2026, 11, 6), "DAILY_SUMMARY"),
            _make_tracking(date(2026, 11, 7), "UNKNOWN"),
            *[_make_tracking(date(2026, 11, d), "COMPLETE") for d in range(8, 13)],
        ]
        insufficient_ledger = PeriodLedgerInput(
            period=period,
            incomes=[],
            expenses=expenses,
            daily_summaries=summaries,
            daily_tracking=tracking_only_4_prev,
            budgets=[],
            categories_by_id=_categories_map(),
        )
        self.assertEqual(
            evaluate_behavior_rules(
                user_id=USER_ID,
                ledger=insufficient_ledger,
                rules=_default_rules(exceeded_active=False, pace_active=False),
                as_of_date=date(2026, 11, 15),
            ),
            [],
        )

    def test_category_spike_zero_baseline_and_below_min_average(self) -> None:
        period = _make_period(date(2026, 11, 1), date(2026, 11, 30))
        # Previous window all NO_SPENDING (prev_avg = 0) -> no division by zero, no insight
        tracking = [
            *[_make_tracking(date(2026, 11, d), "NO_SPENDING") for d in range(1, 8)],
            *[_make_tracking(date(2026, 11, d), "COMPLETE") for d in range(8, 15)],
        ]
        expenses = [_make_expense(50000, date(2026, 11, d), TRANSPORT_ID) for d in range(8, 12)]
        ledger_zero = PeriodLedgerInput(
            period=period,
            incomes=[],
            expenses=expenses,
            daily_summaries=[],
            daily_tracking=tracking,
            budgets=[],
            categories_by_id=_categories_map(),
        )
        self.assertEqual(
            evaluate_behavior_rules(
                user_id=USER_ID,
                ledger=ledger_zero,
                rules=_default_rules(exceeded_active=False, pace_active=False),
                as_of_date=date(2026, 11, 15),
            ),
            [],
        )

        # Previous average 9,000 (< 10,000 min_previous_daily_average) -> suppressed even at +100%
        tracking_low = [
            *[_make_tracking(date(2026, 11, d), "COMPLETE") for d in range(1, 15)],
        ]
        expenses_low = [
            *[_make_expense(9000, date(2026, 11, d), FOOD_ID) for d in range(1, 8)],
            *[_make_expense(18000, date(2026, 11, d), FOOD_ID) for d in range(8, 15)],
        ]
        ledger_low = PeriodLedgerInput(
            period=period,
            incomes=[],
            expenses=expenses_low,
            daily_summaries=[],
            daily_tracking=tracking_low,
            budgets=[],
            categories_by_id=_categories_map(),
        )
        self.assertEqual(
            evaluate_behavior_rules(
                user_id=USER_ID,
                ledger=ledger_low,
                rules=_default_rules(exceeded_active=False, pace_active=False),
                as_of_date=date(2026, 11, 15),
            ),
            [],
        )

    def test_fail_closed_on_summary_and_detail_conflict(self) -> None:
        period = _make_period(date(2026, 11, 1), date(2026, 11, 30))
        ledger = PeriodLedgerInput(
            period=period,
            incomes=[],
            expenses=[_make_expense(20000, date(2026, 11, 2))],
            daily_summaries=[
                DailySummary(
                    id=uuid4(),
                    period_id=PERIOD_ID,
                    tracking_date=date(2026, 11, 2),
                    total_amount=20000,
                    note="Conflict",
                )
            ],
            daily_tracking=[],
            budgets=[],
            categories_by_id=_categories_map(),
        )
        with self.assertRaises(ConflictError):
            evaluate_behavior_rules(
                user_id=USER_ID,
                ledger=ledger,
                rules=_default_rules(),
                as_of_date=date(2026, 11, 10),
            )

    def test_hand_calculated_f1_02_core_fixture_reconciliation(self) -> None:
        fixture_path = (
            Path(__file__).resolve().parents[3] / "contracts" / "fixtures" / "f1-02-core.json"
        )
        fixture = json.loads(fixture_path.read_text(encoding="utf-8"))
        user1_id = UUID(fixture["users"][0]["id"])
        p1_raw = fixture["periods"][0]
        period = Period.model_validate(
            {k: v for k, v in p1_raw.items() if k != "owner_id"}
        )

        categories = {
            UUID(c["id"]): Category.model_validate(
                {k: v for k, v in c.items() if k != "owner_id"}
            )
            for c in fixture["categories"]
            if c.get("owner_id") in (None, str(user1_id))
        }
        budgets = [
            Budget.model_validate({k: v for k, v in b.items() if k != "owner_id"})
            for b in fixture["budgets"]
            if b["owner_id"] == str(user1_id) and b["period_id"] == str(period.id)
        ]
        expenses = [
            ExpenseTransaction(
                id=UUID(e["id"]),
                period_id=UUID(e["period_id"]),
                category_id=UUID(e["category_id"]),
                amount=e["amount"],
                transaction_date=date.fromisoformat(e["transaction_date"]),
                note=e.get("note"),
                entry_mode=e.get("entry_mode", "QUICK_ADD"),
                created_at=datetime.fromisoformat(e["created_at"].replace("Z", "+00:00")),
            )
            for e in fixture["expense_transactions"]
            if e["owner_id"] == str(user1_id) and e["period_id"] == str(period.id)
        ]
        summaries = [
            DailySummary.model_validate(
                {k: v for k, v in s.items() if k != "owner_id"}
            )
            for s in fixture["daily_summaries"]
            if s["owner_id"] == str(user1_id) and s["period_id"] == str(period.id)
        ]
        tracking = [
            DailyTrackingRecord(
                period_id=UUID(t["period_id"]),
                tracking_date=date.fromisoformat(t["tracking_date"]),
                status=t["status"],
                confirmed_at=(
                    datetime.fromisoformat(t["confirmed_at"].replace("Z", "+00:00"))
                    if t.get("confirmed_at")
                    else None
                ),
            )
            for t in fixture["daily_tracking"]
            if t["owner_id"] == str(user1_id) and t["period_id"] == str(period.id)
        ]

        ledger = PeriodLedgerInput(
            period=period,
            incomes=[],
            expenses=expenses,
            daily_summaries=summaries,
            daily_tracking=tracking,
            budgets=budgets,
            categories_by_id=categories,
        )

        # User 1 period is 2026-10-28..2026-11-30 (34 days).
        # At as_of=2026-11-03 (day 7/34 -> time_ratio = 0.205882 >= 0.20):
        # Food budget=200,000, actual=71,000 -> spending_ratio = 0.355; pace_gap = 0.149118.
        # Under fixture's configurable threshold_gap=0.10, Food triggers HIGH_SPENDING_PACE;
        # under default threshold_gap=0.20, neither Total (0.27) nor Food (0.355) triggers.
        fixture_rule_raw = fixture["behavior_rules"][0]
        fixture_pace_rule = BehaviorRuleConfig.from_db_row(fixture_rule_raw)

        res_fixture_thresh = evaluate_behavior_rules(
            user_id=user1_id,
            ledger=ledger,
            rules=[fixture_pace_rule],
            as_of_date=date(2026, 11, 3),
        )
        self.assertEqual(len(res_fixture_thresh), 1)
        self.assertEqual(res_fixture_thresh[0].rule_key, RULE_HIGH_SPENDING_PACE)
        self.assertEqual(res_fixture_thresh[0].metric_snapshot["actual_spending"], 71000)
        self.assertEqual(res_fixture_thresh[0].metric_snapshot["budget_amount"], 200000)
        self.assertAlmostEqual(
            res_fixture_thresh[0].metric_snapshot["pace_gap"],
            (71000 / 200000) - (7 / 34),
            places=5,
        )

        res_default_thresh = evaluate_behavior_rules(
            user_id=user1_id,
            ledger=ledger,
            rules=_default_rules(spike_active=False),
            as_of_date=date(2026, 11, 3),
        )
        self.assertEqual(res_default_thresh, [])


if __name__ == "__main__":
    unittest.main()
