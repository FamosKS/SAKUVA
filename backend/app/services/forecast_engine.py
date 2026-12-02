from __future__ import annotations

from datetime import date, datetime, timedelta, timezone
from fractions import Fraction

from app.core.errors import DomainValidationError
from app.schemas.forecast import Forecast, ForecastDataQuality, ForecastTrendStatus
from app.services.financial_aggregator import (
    PeriodLedgerInput,
    _index_and_validate_ledger,
)

ALGORITHM_VERSION = "SMA7_TREND_V1"
MIN_CONFIRMED_DAYS_PER_WINDOW = 5
WINDOW_LENGTH_DAYS = 7

_ASSUMPTION_NO_FUTURE_INCOME = "No future income is included unless recorded."
_ASSUMPTION_RECENT_PACE = "Projection assumes recent average spending continues."
_ASSUMPTION_INSUFFICIENT_CURRENT = (
    "Insufficient confirmed days in the current window; no forecast numbers are available."
)
_ASSUMPTION_INSUFFICIENT_PREVIOUS = (
    "Previous window has fewer than five confirmed days; forecast projections and trend comparison are unavailable."
)
_ASSUMPTION_NEW_BASELINE = (
    "Previous window confirmed spending average is Rp0; trend comparison is marked as a new baseline without a percentage change."
)
_ASSUMPTION_ZERO_CURRENT_BASELINE = (
    "Current window confirmed spending average is Rp0; period forecast projections are suppressed."
)
_ASSUMPTION_BOTH_ZERO_BASELINE = (
    "Both current and previous window confirmed spending averages are Rp0; period forecast projections and percentage trend are unavailable."
)


def _classify_data_quality(confirmed_days_current: int) -> ForecastDataQuality:
    if confirmed_days_current < MIN_CONFIRMED_DAYS_PER_WINDOW:
        return "INSUFFICIENT"
    if confirmed_days_current == 5:
        return "LOW"
    if confirmed_days_current == 6:
        return "MEDIUM"
    return "HIGH"


def _round_fraction_to_int(value: Fraction) -> int:
    return int(round(value))


def _round_fraction_to_float(value: Fraction, ndigits: int = 10) -> float:
    return float(round(value, ndigits))


def _collect_window_confirmed_expenses(
    *,
    window_start: date,
    window_end: date,
    expenses_by_date: dict[date, list],
    summaries_by_date: dict[date, object],
    tracking_by_date: dict[date, object],
) -> list[int]:
    """Collect confirmed daily expenses in [window_start, window_end].

    Only COMPLETE, NO_SPENDING, and DAILY_SUMMARY are confirmed observations.
    INCOMPLETE, UNKNOWN, and absent tracking records are excluded from both
    numerator and denominator (never treated as Rp0).
    """
    confirmed_values: list[int] = []
    cursor = window_start
    while cursor <= window_end:
        record = tracking_by_date.get(cursor)
        status = getattr(record, "status", "UNKNOWN") if record is not None else "UNKNOWN"
        if status == "COMPLETE":
            day_total = sum(exp.amount for exp in expenses_by_date.get(cursor, ()))
            confirmed_values.append(day_total)
        elif status == "NO_SPENDING":
            confirmed_values.append(0)
        elif status == "DAILY_SUMMARY":
            summary = summaries_by_date[cursor]
            confirmed_values.append(getattr(summary, "total_amount"))
        cursor += timedelta(days=1)
    return confirmed_values


def compute_period_forecast(
    ledger: PeriodLedgerInput,
    *,
    as_of_date: date,
    calculated_at: datetime | None = None,
) -> Forecast:
    """Compute a deterministic SMA7_TREND_V1 forecast for an owned financial period.

    Enforces:
    - Fail-closed daily ledger conflict validation via `_index_and_validate_ledger`.
    - Strict `< as_of_date` cutoff for actual income and expenses.
    - Strict two-window eligibility (`>= 5` confirmed days in BOTH current and previous
      7-day windows before emitting any projections or trend calculations).
    - Exact `fractions.Fraction` intermediate arithmetic with explicit confirmed-day
      denominators and output-boundary rounding only.
    - Binding zero-baseline semantics (Plan 013 Revision 1 + §4.2 clarifications).
    """
    if as_of_date < ledger.period.start_date:
        raise DomainValidationError("as_of_date cannot be earlier than period start_date")

    expenses_by_date, summaries_by_date, tracking_by_date = _index_and_validate_ledger(ledger)

    # Actuals strictly before as_of_date within the period bounds
    actual_expenses_to_date = 0
    for summary_date, summary in summaries_by_date.items():
        if ledger.period.start_date <= summary_date < as_of_date and summary_date <= ledger.period.end_date:
            actual_expenses_to_date += summary.total_amount
    for exp_date, day_expenses in expenses_by_date.items():
        if (
            ledger.period.start_date <= exp_date < as_of_date
            and exp_date <= ledger.period.end_date
            and exp_date not in summaries_by_date
        ):
            actual_expenses_to_date += sum(exp.amount for exp in day_expenses)

    actual_incomes_to_date = sum(
        inc.amount
        for inc in ledger.incomes
        if ledger.period.start_date <= inc.transaction_date < as_of_date
        and inc.transaction_date <= ledger.period.end_date
    )

    current_available_balance = (
        ledger.period.opening_balance + actual_incomes_to_date - actual_expenses_to_date
    )
    remaining_days = max(0, (ledger.period.end_date - as_of_date).days)

    total_budget_record = next(
        (b for b in ledger.budgets if b.category_id is None),
        None,
    )
    budget_total = total_budget_record.budget_amount if total_budget_record is not None else None

    # Two consecutive completed 7-day calendar windows strictly before as_of_date
    current_window_start = as_of_date - timedelta(days=WINDOW_LENGTH_DAYS)
    current_window_end = as_of_date - timedelta(days=1)
    previous_window_start = as_of_date - timedelta(days=WINDOW_LENGTH_DAYS * 2)
    previous_window_end = as_of_date - timedelta(days=WINDOW_LENGTH_DAYS + 1)

    current_confirmed = _collect_window_confirmed_expenses(
        window_start=current_window_start,
        window_end=current_window_end,
        expenses_by_date=expenses_by_date,
        summaries_by_date=summaries_by_date,
        tracking_by_date=tracking_by_date,
    )
    previous_confirmed = _collect_window_confirmed_expenses(
        window_start=previous_window_start,
        window_end=previous_window_end,
        expenses_by_date=expenses_by_date,
        summaries_by_date=summaries_by_date,
        tracking_by_date=tracking_by_date,
    )

    confirmed_days_current = len(current_confirmed)
    confirmed_days_previous = len(previous_confirmed)
    data_quality = _classify_data_quality(confirmed_days_current)
    timestamp = calculated_at or datetime.now(timezone.utc)

    # Strict two-window eligibility gate (REM-01)
    if confirmed_days_current < MIN_CONFIRMED_DAYS_PER_WINDOW:
        return Forecast(
            period_id=ledger.period.id,
            as_of_date=as_of_date,
            algorithm_version=ALGORITHM_VERSION,
            data_quality=data_quality,
            confirmed_days_current_window=confirmed_days_current,
            confirmed_days_previous_window=confirmed_days_previous,
            trend_status="INSUFFICIENT",
            current_ma7=None,
            previous_ma7=None,
            trend_change_percent=None,
            actual_expenses_to_date=actual_expenses_to_date,
            remaining_days=remaining_days,
            projected_period_expenses=None,
            budget_total=budget_total,
            projected_budget_variance=None,
            current_available_balance=current_available_balance,
            projected_ending_balance=None,
            cash_runway_days=None,
            assumptions=[_ASSUMPTION_INSUFFICIENT_CURRENT],
            calculated_at=timestamp,
        )

    cur_exact = Fraction(sum(current_confirmed), confirmed_days_current)
    current_ma7 = _round_fraction_to_int(cur_exact)

    if confirmed_days_previous < MIN_CONFIRMED_DAYS_PER_WINDOW:
        return Forecast(
            period_id=ledger.period.id,
            as_of_date=as_of_date,
            algorithm_version=ALGORITHM_VERSION,
            data_quality=data_quality,
            confirmed_days_current_window=confirmed_days_current,
            confirmed_days_previous_window=confirmed_days_previous,
            trend_status="INSUFFICIENT_HISTORY",
            current_ma7=current_ma7,
            previous_ma7=None,
            trend_change_percent=None,
            actual_expenses_to_date=actual_expenses_to_date,
            remaining_days=remaining_days,
            projected_period_expenses=None,
            budget_total=budget_total,
            projected_budget_variance=None,
            current_available_balance=current_available_balance,
            projected_ending_balance=None,
            cash_runway_days=None,
            assumptions=[_ASSUMPTION_INSUFFICIENT_PREVIOUS],
            calculated_at=timestamp,
        )

    # Both windows satisfy >= 5 confirmed days
    prev_exact = Fraction(sum(previous_confirmed), confirmed_days_previous)
    previous_ma7 = _round_fraction_to_int(prev_exact)

    # Zero-baseline semantics (REM-02 / Plan 013 Rev 1 §3.3.D & Scenarios S3/S4/S5)
    if cur_exact == 0:
        if prev_exact == 0:
            # S3: Both current and previous MA7 == 0 -> NEW_BASELINE, projections suppressed
            return Forecast(
                period_id=ledger.period.id,
                as_of_date=as_of_date,
                algorithm_version=ALGORITHM_VERSION,
                data_quality=data_quality,
                confirmed_days_current_window=confirmed_days_current,
                confirmed_days_previous_window=confirmed_days_previous,
                trend_status="NEW_BASELINE",
                current_ma7=0,
                previous_ma7=0,
                trend_change_percent=None,
                actual_expenses_to_date=actual_expenses_to_date,
                remaining_days=remaining_days,
                projected_period_expenses=None,
                budget_total=budget_total,
                projected_budget_variance=None,
                current_available_balance=current_available_balance,
                projected_ending_balance=None,
                cash_runway_days=None,
                assumptions=[_ASSUMPTION_BOTH_ZERO_BASELINE],
                calculated_at=timestamp,
            )

        # Current MA7 == 0 and Previous MA7 > 0: valid -100.0% trend, projections suppressed
        return Forecast(
            period_id=ledger.period.id,
            as_of_date=as_of_date,
            algorithm_version=ALGORITHM_VERSION,
            data_quality=data_quality,
            confirmed_days_current_window=confirmed_days_current,
            confirmed_days_previous_window=confirmed_days_previous,
            trend_status=None,
            current_ma7=0,
            previous_ma7=previous_ma7,
            trend_change_percent=-100.0,
            actual_expenses_to_date=actual_expenses_to_date,
            remaining_days=remaining_days,
            projected_period_expenses=None,
            budget_total=budget_total,
            projected_budget_variance=None,
            current_available_balance=current_available_balance,
            projected_ending_balance=None,
            cash_runway_days=None,
            assumptions=[_ASSUMPTION_ZERO_CURRENT_BASELINE],
            calculated_at=timestamp,
        )

    # cur_exact > 0 and both windows eligible -> projections permitted
    assumptions = [_ASSUMPTION_NO_FUTURE_INCOME, _ASSUMPTION_RECENT_PACE]
    trend_status: ForecastTrendStatus | None
    trend_change_percent: float | None

    if prev_exact == 0:
        trend_status = "NEW_BASELINE"
        trend_change_percent = None
        assumptions.append(_ASSUMPTION_NEW_BASELINE)
    else:
        trend_status = None
        trend_ratio = ((cur_exact - prev_exact) / prev_exact) * 100
        trend_change_percent = _round_fraction_to_float(trend_ratio, 10)

    projected_remaining_spend = cur_exact * remaining_days
    projected_period_expenses = _round_fraction_to_int(
        Fraction(actual_expenses_to_date) + projected_remaining_spend
    )
    projected_budget_variance = (
        projected_period_expenses - budget_total if budget_total is not None else None
    )
    projected_ending_balance = _round_fraction_to_int(
        Fraction(current_available_balance) - projected_remaining_spend
    )
    cash_runway_days = (
        _round_fraction_to_float(Fraction(current_available_balance) / cur_exact, 10)
        if current_available_balance > 0
        else 0.0
    )

    return Forecast(
        period_id=ledger.period.id,
        as_of_date=as_of_date,
        algorithm_version=ALGORITHM_VERSION,
        data_quality=data_quality,
        confirmed_days_current_window=confirmed_days_current,
        confirmed_days_previous_window=confirmed_days_previous,
        trend_status=trend_status,
        current_ma7=current_ma7,
        previous_ma7=previous_ma7,
        trend_change_percent=trend_change_percent,
        actual_expenses_to_date=actual_expenses_to_date,
        remaining_days=remaining_days,
        projected_period_expenses=projected_period_expenses,
        budget_total=budget_total,
        projected_budget_variance=projected_budget_variance,
        current_available_balance=current_available_balance,
        projected_ending_balance=projected_ending_balance,
        cash_runway_days=cash_runway_days,
        assumptions=assumptions,
        calculated_at=timestamp,
    )
