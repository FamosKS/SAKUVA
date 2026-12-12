from __future__ import annotations

from datetime import date, datetime, timedelta, timezone
import unittest
from uuid import UUID

from app.core.errors import ConflictError
from app.schemas.budgets import Budget
from app.schemas.categories import Category
from app.schemas.periods import Period
from app.schemas.tracking import DailySummary, DailyTrackingRecord
from app.schemas.transactions import ExpenseTransaction, IncomeTransaction
from app.services.financial_aggregator import PeriodLedgerInput
from app.services.health_check_engine import (
    ALGORITHM_VERSION,
    compute_financial_health_check,
)

USER_ID = UUID("10000000-0000-4000-8000-000000000001")
PERIOD_ID = UUID("30000000-0000-4000-8000-000000000001")
FOOD_CAT_ID = UUID("20000000-0000-4000-8000-000000000001")
ALLOWANCE_CAT_ID = UUID("20000000-0000-4000-8000-000000000006")
BUDGET_TOTAL_ID = UUID("40000000-0000-4000-8000-000000000001")
BUDGET_FOOD_ID = UUID("40000000-0000-4000-8000-000000000002")

ALLOWED_ACTION_TARGETS = {
    "TRACKING",
    "BUDGETS",
    "TRANSACTIONS",
    "FORECAST",
    "INSIGHTS",
    "GUIDANCE",
    "WHAT_IF",
    "SCENARIO_LAB",
    "NONE",
}

_CREATED_AT = datetime(2026, 11, 1, 10, 0, tzinfo=timezone.utc)


def _make_period(
    *,
    start_date: date = date(2026, 11, 1),
    end_date: date = date(2026, 11, 30),
    opening_balance: int = 0,
    period_id: UUID = PERIOD_ID,
) -> Period:
    return Period(
        id=period_id,
        name="Periode Uji",
        start_date=start_date,
        end_date=end_date,
        opening_balance=opening_balance,
        status="ACTIVE",
    )


def _make_expense(day: date, amount: int, idx: int, category_id: UUID = FOOD_CAT_ID) -> ExpenseTransaction:
    return ExpenseTransaction(
        id=UUID(f"50000000-0000-4000-8000-{idx:012d}"),
        period_id=PERIOD_ID,
        category_id=category_id,
        amount=amount,
        transaction_date=day,
        note="Uji pengeluaran",
        entry_mode="QUICK_ADD",
        created_at=_CREATED_AT,
    )


def _make_income(day: date, amount: int, idx: int = 1) -> IncomeTransaction:
    return IncomeTransaction(
        id=UUID(f"60000000-0000-4000-8000-{idx:012d}"),
        period_id=PERIOD_ID,
        category_id=ALLOWANCE_CAT_ID,
        amount=amount,
        transaction_date=day,
        note="Uang saku",
        created_at=_CREATED_AT,
    )


def _make_tracking(day: date, status: str) -> DailyTrackingRecord:
    confirmed = _CREATED_AT if status in ("COMPLETE", "NO_SPENDING", "DAILY_SUMMARY") else None
    return DailyTrackingRecord(
        period_id=PERIOD_ID,
        tracking_date=day,
        status=status,  # type: ignore[arg-type]
        confirmed_at=confirmed,
    )


def _make_summary(day: date, amount: int, idx: int) -> DailySummary:
    return DailySummary(
        id=UUID(f"80000000-0000-4000-8000-{idx:012d}"),
        period_id=PERIOD_ID,
        tracking_date=day,
        total_amount=amount,
        note="Ringkasan harian",
    )


def _make_ledger(
    *,
    period: Period | None = None,
    incomes: list[IncomeTransaction] | None = None,
    expenses: list[ExpenseTransaction] | None = None,
    daily_summaries: list[DailySummary] | None = None,
    daily_tracking: list[DailyTrackingRecord] | None = None,
    budgets: list[Budget] | None = None,
    categories_by_id: dict[UUID, Category] | None = None,
) -> PeriodLedgerInput:
    return PeriodLedgerInput(
        period=period or _make_period(),
        incomes=incomes or [],
        expenses=expenses or [],
        daily_summaries=daily_summaries or [],
        daily_tracking=daily_tracking or [],
        budgets=budgets or [],
        categories_by_id=categories_by_id or {},
    )


def _indicator_map(result) -> dict[str, object]:
    return {ind.key: ind for ind in result.indicators}


class HealthCheckEngineTests(unittest.TestCase):
    def test_unknown_when_ledger_is_none_or_future_or_zero_confirmed(self) -> None:
        res_none = compute_financial_health_check(None, as_of_date=date(2026, 11, 10))
        self.assertEqual(res_none.algorithm_version, ALGORITHM_VERSION)
        self.assertEqual(res_none.readiness_status, "UNKNOWN")
        self.assertIsNone(res_none.overall_score)
        self.assertIsNone(res_none.score_band)
        self.assertTrue(res_none.score_suppressed)
        self.assertFalse(res_none.has_limitation_banner)
        self.assertTrue(all(ind.status == "UNAVAILABLE" for ind in res_none.indicators))

        ledger_future = _make_ledger(period=_make_period(start_date=date(2026, 11, 10)))
        res_future = compute_financial_health_check(ledger_future, as_of_date=date(2026, 11, 5))
        self.assertEqual(res_future.readiness_status, "UNKNOWN")
        self.assertEqual(res_future.elapsed_days, 0)
        self.assertTrue(res_future.score_suppressed)

        ledger_only_unknown = _make_ledger(
            daily_tracking=[
                _make_tracking(date(2026, 11, 1) + timedelta(days=i), "UNKNOWN")
                for i in range(5)
            ],
        )
        res_zero_confirmed = compute_financial_health_check(
            ledger_only_unknown,
            as_of_date=date(2026, 11, 5),
        )
        self.assertEqual(res_zero_confirmed.readiness_status, "UNKNOWN")
        self.assertEqual(res_zero_confirmed.confirmed_days, 0)
        self.assertEqual(res_zero_confirmed.unconfirmed_days, 5)
        self.assertTrue(res_zero_confirmed.score_suppressed)
        self.assertIsNone(res_zero_confirmed.overall_score)

    def test_insufficient_suppresses_score_and_shows_consistency_diagnostic(self) -> None:
        # Case 2: 4/4 confirmed days -> INSUFFICIENT (< 5 confirmed days)
        start = date(2026, 11, 1)
        ledger_4 = _make_ledger(
            incomes=[_make_income(start, 300000)],
            expenses=[_make_expense(start + timedelta(days=i), 15000, i + 1) for i in range(4)],
            daily_tracking=[
                _make_tracking(start + timedelta(days=i), "COMPLETE")
                for i in range(4)
            ],
            budgets=[Budget(id=BUDGET_TOTAL_ID, period_id=PERIOD_ID, category_id=None, budget_amount=200000)],
            categories_by_id={
                FOOD_CAT_ID: Category(
                    id=FOOD_CAT_ID,
                    name="Makan",
                    transaction_type="EXPENSE",
                    is_active=True,
                )
            },
        )
        res_4 = compute_financial_health_check(ledger_4, as_of_date=date(2026, 11, 4))
        self.assertEqual(res_4.readiness_status, "INSUFFICIENT")
        self.assertIsNone(res_4.overall_score)
        self.assertIsNone(res_4.score_band)
        self.assertTrue(res_4.score_suppressed)
        self.assertFalse(res_4.has_limitation_banner)
        inds_4 = _indicator_map(res_4)
        self.assertEqual(inds_4["FINANCIAL_CONSISTENCY"].status, "EVALUATED")
        self.assertEqual(inds_4["FINANCIAL_CONSISTENCY"].score, 100)
        self.assertIsNone(inds_4["FINANCIAL_CONSISTENCY"].effective_weight)
        for key in ("SPENDING_AWARENESS", "BUDGET_DISCIPLINE", "SAVING_HABIT", "EMERGENCY_READINESS"):
            self.assertEqual(inds_4[key].status, "INSUFFICIENT_DATA")
            self.assertIsNone(inds_4[key].score)

        # Case 3a: 5/13 = 38.5% (< 40% floor) -> INSUFFICIENT
        ledger_low_cov = _make_ledger(
            expenses=[_make_expense(start + timedelta(days=i), 10000, i + 1) for i in range(5)],
            daily_tracking=[
                _make_tracking(start + timedelta(days=i), "COMPLETE")
                for i in range(5)
            ],
        )
        res_3a = compute_financial_health_check(ledger_low_cov, as_of_date=date(2026, 11, 13))
        self.assertEqual(res_3a.readiness_status, "INSUFFICIENT")
        self.assertTrue(res_3a.score_suppressed)
        self.assertIsNone(res_3a.overall_score)

    def test_exhaustive_limited_fallback_5_and_6_days_above_70_percent(self) -> None:
        start = date(2026, 11, 1)
        # Boundary Case 4: 5 confirmed on 7 elapsed (71.4%), >= 3 indicators, <= 50% summary -> LIMITED
        ledger_5_of_7 = _make_ledger(
            incomes=[_make_income(start, 300000)],
            expenses=[_make_expense(start + timedelta(days=i), 20000, i + 1) for i in range(5)],
            daily_tracking=[
                _make_tracking(start + timedelta(days=i), "COMPLETE")
                for i in range(5)
            ],
            budgets=[Budget(id=BUDGET_TOTAL_ID, period_id=PERIOD_ID, category_id=None, budget_amount=200000)],
        )
        res_5 = compute_financial_health_check(ledger_5_of_7, as_of_date=date(2026, 11, 7))
        self.assertEqual(res_5.readiness_status, "LIMITED")
        self.assertFalse(res_5.score_suppressed)
        self.assertTrue(res_5.has_limitation_banner)
        self.assertIsNotNone(res_5.overall_score)
        self.assertIsNotNone(res_5.score_band)

        # Boundary Case 5: 6 confirmed on 8 elapsed (75.0%), >= 3 indicators, <= 50% summary -> LIMITED
        ledger_6_of_8 = _make_ledger(
            incomes=[_make_income(start, 300000)],
            expenses=[_make_expense(start + timedelta(days=i), 20000, i + 1) for i in range(6)],
            daily_tracking=[
                _make_tracking(start + timedelta(days=i), "COMPLETE")
                for i in range(6)
            ],
            budgets=[Budget(id=BUDGET_TOTAL_ID, period_id=PERIOD_ID, category_id=None, budget_amount=200000)],
        )
        res_6 = compute_financial_health_check(ledger_6_of_8, as_of_date=date(2026, 11, 8))
        self.assertEqual(res_6.readiness_status, "LIMITED")
        self.assertFalse(res_6.score_suppressed)
        self.assertTrue(res_6.has_limitation_banner)
        self.assertIsNotNone(res_6.overall_score)

    def test_sufficient_full_evaluation_exact_formulas_and_determinism(self) -> None:
        start = date(2026, 11, 1)
        expenses = [
            _make_expense(start + timedelta(days=i), 30000, i + 1) for i in range(6)
        ]  # 180.000 in Food across 6 COMPLETE days
        summaries = [_make_summary(start + timedelta(days=7), 75000, 1)]  # 75.000 on Nov 8
        tracking = [
            *[_make_tracking(start + timedelta(days=i), "COMPLETE") for i in range(6)],
            _make_tracking(start + timedelta(days=6), "NO_SPENDING"),
            _make_tracking(start + timedelta(days=7), "DAILY_SUMMARY"),
            _make_tracking(start + timedelta(days=8), "INCOMPLETE"),
        ]
        ledger = _make_ledger(
            period=_make_period(opening_balance=0),
            incomes=[_make_income(start, 300000)],
            expenses=expenses,
            daily_summaries=summaries,
            daily_tracking=tracking,
            budgets=[
                Budget(id=BUDGET_FOOD_ID, period_id=PERIOD_ID, category_id=FOOD_CAT_ID, budget_amount=200000),
            ],
            categories_by_id={
                FOOD_CAT_ID: Category(
                    id=FOOD_CAT_ID,
                    name="Makan",
                    transaction_type="EXPENSE",
                    is_active=True,
                )
            },
        )
        res1 = compute_financial_health_check(ledger, as_of_date=date(2026, 11, 10))
        res2 = compute_financial_health_check(ledger, as_of_date=date(2026, 11, 10))
        self.assertEqual(res1.model_dump(), res2.model_dump())

        self.assertEqual(res1.algorithm_version, "HEALTH_CHECK_V1")
        self.assertEqual(res1.readiness_status, "SUFFICIENT")
        self.assertFalse(res1.score_suppressed)
        self.assertFalse(res1.has_limitation_banner)
        self.assertEqual(res1.confirmed_days, 8)
        self.assertEqual(res1.elapsed_days, 10)
        self.assertEqual(res1.detail_confirmed_days, 7)
        self.assertEqual(res1.summary_confirmed_days, 1)
        self.assertEqual(res1.unconfirmed_days, 2)

        inds = _indicator_map(res1)
        self.assertEqual(inds["FINANCIAL_CONSISTENCY"].score, 80)
        self.assertEqual(inds["SPENDING_AWARENESS"].score, 95)
        self.assertEqual(inds["BUDGET_DISCIPLINE"].score, 100)
        self.assertEqual(inds["SAVING_HABIT"].score, 88)
        self.assertEqual(inds["EMERGENCY_READINESS"].score, 28)
        self.assertEqual(res1.overall_score, 78)
        self.assertEqual(res1.score_band, "Cukup Terarah")
        for rec in res1.recommendations:
            self.assertIn(rec.action_target, ALLOWED_ACTION_TARGETS)

    def test_small_allowance_fairness_scale_invariance(self) -> None:
        start = date(2026, 11, 1)

        def _build_scaled(scale: int) -> PeriodLedgerInput:
            return _make_ledger(
                period=_make_period(opening_balance=0),
                incomes=[_make_income(start, 250000 * scale)],
                expenses=[
                    _make_expense(start + timedelta(days=i), 25000 * scale, i + 1)
                    for i in range(7)
                ],
                daily_tracking=[
                    _make_tracking(start + timedelta(days=i), "COMPLETE")
                    for i in range(7)
                ],
                budgets=[
                    Budget(
                        id=BUDGET_TOTAL_ID,
                        period_id=PERIOD_ID,
                        category_id=None,
                        budget_amount=200000 * scale,
                    )
                ],
            )

        res_small = compute_financial_health_check(_build_scaled(1), as_of_date=date(2026, 11, 8))
        res_large = compute_financial_health_check(_build_scaled(10), as_of_date=date(2026, 11, 8))
        self.assertEqual(res_small.overall_score, res_large.overall_score)
        self.assertEqual(res_small.score_band, res_large.score_band)
        self.assertEqual(
            [i.score for i in res_small.indicators],
            [i.score for i in res_large.indicators],
        )

    def test_zero_spending_confirmed_vs_unknown_and_no_expense_baseline(self) -> None:
        start = date(2026, 11, 1)
        ledger_no_spend = _make_ledger(
            daily_tracking=[
                _make_tracking(start + timedelta(days=i), "NO_SPENDING")
                for i in range(7)
            ],
        )
        res = compute_financial_health_check(ledger_no_spend, as_of_date=date(2026, 11, 8))
        self.assertEqual(res.readiness_status, "LIMITED")
        self.assertFalse(res.score_suppressed)
        self.assertTrue(res.has_limitation_banner)
        inds = _indicator_map(res)
        self.assertEqual(inds["FINANCIAL_CONSISTENCY"].score, 88)
        self.assertEqual(inds["SPENDING_AWARENESS"].score, 100)
        self.assertEqual(inds["BUDGET_DISCIPLINE"].status, "NOT_CONFIGURED")
        self.assertEqual(inds["SAVING_HABIT"].status, "UNAVAILABLE_NO_INCOME_BASELINE")
        self.assertEqual(inds["EMERGENCY_READINESS"].status, "NO_EXPENSE_BASELINE")
        self.assertEqual(res.overall_score, 94)

    def test_budget_discipline_exact_boundary_and_p22_d04_disclosure(self) -> None:
        start = date(2026, 11, 1)
        ledger_exact = _make_ledger(
            incomes=[_make_income(start, 500000)],
            expenses=[_make_expense(start + timedelta(days=i), 20000, i + 1) for i in range(5)],
            daily_tracking=[
                _make_tracking(start + timedelta(days=i), "COMPLETE")
                for i in range(5)
            ],
            budgets=[Budget(id=BUDGET_FOOD_ID, period_id=PERIOD_ID, category_id=FOOD_CAT_ID, budget_amount=100000)],
        )
        res = compute_financial_health_check(ledger_exact, as_of_date=date(2026, 11, 5))
        budget_ind = _indicator_map(res)["BUDGET_DISCIPLINE"]
        self.assertEqual(budget_ind.status, "EVALUATED")
        self.assertEqual(budget_ind.score, 100)
        self.assertTrue(any("BUDGET_EXCEEDED" in note for note in budget_ind.limitations))

    def test_daily_summary_majority_forces_limited(self) -> None:
        start = date(2026, 11, 1)
        ledger = _make_ledger(
            incomes=[_make_income(start, 500000)],
            expenses=[
                _make_expense(start, 20000, 1),
                _make_expense(start + timedelta(days=1), 20000, 2),
            ],
            daily_summaries=[
                _make_summary(start + timedelta(days=i), 20000, i)
                for i in range(2, 7)
            ],
            daily_tracking=[
                _make_tracking(start, "COMPLETE"),
                _make_tracking(start + timedelta(days=1), "COMPLETE"),
                *[_make_tracking(start + timedelta(days=i), "DAILY_SUMMARY") for i in range(2, 7)],
            ],
            budgets=[Budget(id=BUDGET_TOTAL_ID, period_id=PERIOD_ID, category_id=None, budget_amount=300000)],
        )
        res = compute_financial_health_check(ledger, as_of_date=date(2026, 11, 7))
        self.assertEqual(res.readiness_status, "LIMITED")
        self.assertTrue(res.has_limitation_banner)
        self.assertEqual(_indicator_map(res)["SPENDING_AWARENESS"].score, 71)

    def test_conflict_daily_summary_with_detail_raises_conflict_error(self) -> None:
        start = date(2026, 11, 1)
        ledger = _make_ledger(
            expenses=[_make_expense(start, 25000, 1)],
            daily_summaries=[_make_summary(start, 25000, 1)],
            daily_tracking=[_make_tracking(start, "DAILY_SUMMARY")],
        )
        with self.assertRaises(ConflictError):
            compute_financial_health_check(ledger, as_of_date=date(2026, 11, 10))

    def test_as_of_date_excludes_future_transactions_beyond_eval_end(self) -> None:
        start = date(2026, 11, 1)
        # Period 2026-11-01..30 evaluated at 2026-11-07, while 2026-11-15 holds future records.
        ledger = _make_ledger(
            incomes=[
                _make_income(start, 200000, idx=1),
                _make_income(date(2026, 11, 15), 500000, idx=2),
            ],
            expenses=[
                *[_make_expense(start + timedelta(days=i), 10000, i + 1) for i in range(7)],
                _make_expense(date(2026, 11, 15), 90000, 99),
            ],
            daily_tracking=[
                _make_tracking(start + timedelta(days=i), "COMPLETE") for i in range(7)
            ],
            budgets=[
                Budget(id=BUDGET_FOOD_ID, period_id=PERIOD_ID, category_id=FOOD_CAT_ID, budget_amount=100000),
            ],
        )
        res = compute_financial_health_check(ledger, as_of_date=date(2026, 11, 7))
        inds = _indicator_map(res)
        # Only 70.000 expense & 200.000 income through 2026-11-07 count -> budget 70/100=100,
        # saving 65%=100, available_balance=130.000 (13 days -> 20 + round(13/14*80) = 94).
        self.assertEqual(inds["BUDGET_DISCIPLINE"].score, 100)
        self.assertEqual(inds["BUDGET_DISCIPLINE"].metric_value, 70.0)
        self.assertEqual(inds["SAVING_HABIT"].score, 100)
        self.assertEqual(inds["SAVING_HABIT"].metric_value, 65.0)
        self.assertEqual(inds["EMERGENCY_READINESS"].score, 94)

    def test_remaining_boundary_cases_3b_7a_7b_curves_and_all_bands(self) -> None:
        start = date(2026, 11, 1)

        def _make_days(days: int, *, exp: int = 10000, inc: int = 300000, bgt: int = 200000) -> PeriodLedgerInput:
            return _make_ledger(
                incomes=[_make_income(start, inc)] if inc > 0 else [],
                expenses=[
                    _make_expense(start + timedelta(days=i), exp, i + 1)
                    for i in range(days)
                ]
                if exp > 0
                else [],
                daily_tracking=[
                    _make_tracking(start + timedelta(days=i), "COMPLETE")
                    for i in range(days)
                ],
                budgets=[
                    Budget(id=BUDGET_TOTAL_ID, period_id=PERIOD_ID, category_id=None, budget_amount=bgt)
                ]
                if bgt > 0
                else [],
            )

        # Case 3b: exact 40.0% (6/15) and 41.7% (5/12) -> LIMITED
        res_6_15 = compute_financial_health_check(_make_days(6), as_of_date=date(2026, 11, 15))
        self.assertEqual(res_6_15.readiness_status, "LIMITED")
        res_5_12 = compute_financial_health_check(_make_days(5), as_of_date=date(2026, 11, 12))
        self.assertEqual(res_5_12.readiness_status, "LIMITED")

        # Case 7a: 7/20 = 35.0% (<40%) -> INSUFFICIENT
        res_7_20 = compute_financial_health_check(_make_days(7), as_of_date=date(2026, 11, 20))
        self.assertEqual(res_7_20.readiness_status, "INSUFFICIENT")
        self.assertTrue(res_7_20.score_suppressed)

        # Case 7b: 7/14 = 50.0% -> LIMITED
        res_7_14 = compute_financial_health_check(_make_days(7), as_of_date=date(2026, 11, 14))
        self.assertEqual(res_7_14.readiness_status, "LIMITED")

        # BUDGET_DISCIPLINE curves: 1.15 -> 82, 1.50 -> 40, > 1.50 -> 20
        self.assertEqual(
            _indicator_map(compute_financial_health_check(_make_days(5, exp=23000, bgt=100000), as_of_date=date(2026, 11, 5)))["BUDGET_DISCIPLINE"].score,
            82,
        )
        self.assertEqual(
            _indicator_map(compute_financial_health_check(_make_days(5, exp=30000, bgt=100000), as_of_date=date(2026, 11, 5)))["BUDGET_DISCIPLINE"].score,
            40,
        )
        self.assertEqual(
            _indicator_map(compute_financial_health_check(_make_days(5, exp=40000, bgt=100000), as_of_date=date(2026, 11, 5)))["BUDGET_DISCIPLINE"].score,
            20,
        )

        # SAVING_HABIT negative retention & EMERGENCY_READINESS <= 0 -> 20 floor
        # exp=18000*5=90000, inc=80000 -> retention=-0.125 -> 25 + round(0.5*25)=37; balance=-10000 -> emergency=20
        res_neg = compute_financial_health_check(_make_days(5, exp=18000, inc=80000, bgt=0), as_of_date=date(2026, 11, 5))
        neg_inds = _indicator_map(res_neg)
        self.assertEqual(neg_inds["SAVING_HABIT"].score, 37)
        self.assertEqual(neg_inds["EMERGENCY_READINESS"].score, 20)
        # exp=24000*5=120000, inc=80000 -> retention=-0.50 -> 20; 5/10 days consistency=50, awareness=100, budget=20 -> (50+100+20+20+20)/5=42
        res_mid = compute_financial_health_check(_make_days(5, exp=24000, inc=80000, bgt=60000), as_of_date=date(2026, 11, 10))
        self.assertEqual(_indicator_map(res_mid)["SAVING_HABIT"].score, 20)
        self.assertEqual(res_mid.overall_score, 42)
        self.assertEqual(res_mid.score_band, "Perlu Penyesuaian Ringan")

        # Score < 40 band -> Fokus Membangun Dasar (5/12=42, summary=5*0.6->60 awareness, budget 20, saving 20, emergency 20 -> (42+60+20+20+20)/5=32)
        res_low = compute_financial_health_check(
            _make_ledger(
                incomes=[_make_income(start, 80000)],
                daily_summaries=[_make_summary(start + timedelta(days=i), 30000, i + 1) for i in range(5)],
                daily_tracking=[_make_tracking(start + timedelta(days=i), "DAILY_SUMMARY") for i in range(5)],
                budgets=[Budget(id=BUDGET_TOTAL_ID, period_id=PERIOD_ID, category_id=None, budget_amount=60000)],
            ),
            as_of_date=date(2026, 11, 12),
        )
        self.assertEqual(res_low.overall_score, 32)
        self.assertEqual(res_low.score_band, "Fokus Membangun Dasar")
