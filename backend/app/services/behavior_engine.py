from __future__ import annotations

from collections.abc import Sequence
from dataclasses import dataclass
from datetime import date, timedelta
from typing import Any
from uuid import UUID

from app.schemas.behavior import BehaviorRuleConfig
from app.schemas.budgets import ConfiguredBudgetStatus
from app.services.financial_aggregator import (
    PeriodLedgerInput,
    _index_and_validate_ledger,
    compute_budget_statuses,
)

RULE_BUDGET_EXCEEDED = "BUDGET_EXCEEDED"
RULE_HIGH_SPENDING_PACE = "HIGH_SPENDING_PACE"
RULE_CATEGORY_SPENDING_SPIKE = "CATEGORY_SPENDING_SPIKE"

_FLOAT_EPSILON = 1e-12


@dataclass(frozen=True)
class EvaluatedInsight:
    rule_id: UUID
    rule_key: str
    rule_version: int
    severity: str
    fingerprint: str
    recommendation: str
    metric_snapshot: dict[str, Any]

    def to_sync_payload(self) -> dict[str, Any]:
        return {
            "rule_id": str(self.rule_id),
            "severity": self.severity,
            "fingerprint": self.fingerprint,
            "metric_snapshot": self.metric_snapshot,
        }


def build_insight_fingerprint(
    user_id: UUID,
    period_id: UUID,
    rule_key: str,
    category_id: UUID | None = None,
) -> str:
    """Build a deterministic fingerprint scoped by user, period, rule, and scope."""
    scope_token = str(category_id) if category_id is not None else "TOTAL"
    return f"{user_id}:{period_id}:{rule_key}:{scope_token}"


def compute_elapsed_days(
    start_date: date,
    end_date: date,
    as_of_date: date,
) -> tuple[int, int]:
    """Return (elapsed_days, total_days) using inclusive calendar-day rules.

    If as_of_date < start_date, elapsed_days is 0.
    """
    total_days = (end_date - start_date).days + 1
    if total_days <= 0:
        return 0, 0
    if as_of_date < start_date:
        return 0, total_days
    effective_date = min(as_of_date, end_date)
    elapsed_days = (effective_date - start_date).days + 1
    return elapsed_days, total_days


def _param_float(params: dict[str, Any], key: str, default: float) -> float:
    raw = params.get(key, default)
    if isinstance(raw, bool) or not isinstance(raw, (int, float)):
        return default
    return float(raw)


def _param_int(params: dict[str, Any], key: str, default: int) -> int:
    raw = params.get(key, default)
    if isinstance(raw, bool) or not isinstance(raw, int):
        return default
    return raw


def _param_severity(params: dict[str, Any], default: str) -> str:
    raw = params.get("severity")
    if isinstance(raw, str) and raw.strip():
        return raw.strip().upper()
    return default


def _format_rupiah(amount: int) -> str:
    return f"Rp{amount:,}".replace(",", ".")


def _budget_exceeded_recommendation(
    *,
    category_name: str | None,
    actual_spending: int,
    budget_amount: int,
) -> str:
    scope_label = (
        f"kategori {category_name}" if category_name else "total periode ini"
    )
    return (
        f"Pengeluaran untuk {scope_label} ({_format_rupiah(actual_spending)}) "
        f"sudah mencapai atau melampaui batas anggaran ({_format_rupiah(budget_amount)}). "
        "Coba tinjau kembali prioritas belanja hingga akhir periode."
    )


def _high_spending_pace_recommendation(
    *,
    category_name: str | None,
    spending_ratio: float,
    time_ratio: float,
) -> str:
    scope_label = (
        f"kategori {category_name}" if category_name else "periode ini"
    )
    spend_pct = round(spending_ratio * 100)
    time_pct = round(time_ratio * 100)
    return (
        f"Pengeluaran pada {scope_label} sudah mencapai {spend_pct}% dari anggaran, "
        f"sementara waktu periode baru berjalan {time_pct}%. "
        "Pertimbangkan meninjau pengeluaran fleksibel agar tetap selaras dengan rencanamu."
    )


def _category_spike_recommendation(
    *,
    category_name: str | None,
    relative_increase: float,
) -> str:
    label = category_name or "kategori ini"
    increase_pct = round(relative_increase * 100)
    return (
        f"Rata-rata pengeluaran harian pada {label} meningkat sekitar {increase_pct}% "
        "dibanding pekan sebelumnya berdasarkan hari yang terkonfirmasi. "
        "Catatan ini bersifat informatif—coba periksa apakah ada kebutuhan sementara "
        "atau perlu penyesuaian anggaran."
    )


def _evaluate_budget_rules(
    *,
    user_id: UUID,
    ledger: PeriodLedgerInput,
    as_of_date: date,
    budget_exceeded_rule: BehaviorRuleConfig | None,
    high_pace_rule: BehaviorRuleConfig | None,
) -> list[EvaluatedInsight]:
    if budget_exceeded_rule is None and high_pace_rule is None:
        return []

    period = ledger.period
    elapsed_days, total_days = compute_elapsed_days(
        period.start_date, period.end_date, as_of_date
    )
    time_ratio = (elapsed_days / total_days) if total_days > 0 else 0.0

    budget_statuses = compute_budget_statuses(ledger)
    insights: list[EvaluatedInsight] = []

    for status in budget_statuses:
        if not isinstance(status, ConfiguredBudgetStatus):
            continue
        if status.budget_amount <= 0:
            continue

        actual_spending = status.actual_expense
        budget_amount = status.budget_amount
        spending_ratio = actual_spending / budget_amount
        scope = "CATEGORY" if status.category_id is not None else "TOTAL"
        category = (
            ledger.categories_by_id.get(status.category_id)
            if status.category_id is not None
            else None
        )
        category_name = category.name if category is not None else None

        exceeded_triggered = False
        if budget_exceeded_rule is not None:
            threshold = _param_float(budget_exceeded_rule.parameters, "threshold", 1.0)
            if threshold > 0:
                if abs(threshold - 1.0) <= _FLOAT_EPSILON:
                    exceeded_triggered = actual_spending >= budget_amount
                else:
                    exceeded_triggered = spending_ratio + _FLOAT_EPSILON >= threshold

            if exceeded_triggered:
                severity = _param_severity(budget_exceeded_rule.parameters, "CRITICAL")
                recommendation = _budget_exceeded_recommendation(
                    category_name=category_name,
                    actual_spending=actual_spending,
                    budget_amount=budget_amount,
                )
                insights.append(
                    EvaluatedInsight(
                        rule_id=budget_exceeded_rule.id,
                        rule_key=RULE_BUDGET_EXCEEDED,
                        rule_version=budget_exceeded_rule.version,
                        severity=severity,
                        fingerprint=build_insight_fingerprint(
                            user_id,
                            period.id,
                            RULE_BUDGET_EXCEEDED,
                            status.category_id,
                        ),
                        recommendation=recommendation,
                        metric_snapshot={
                            "rule_key": RULE_BUDGET_EXCEEDED,
                            "rule_version": budget_exceeded_rule.version,
                            "scope": scope,
                            "category_id": (
                                str(status.category_id)
                                if status.category_id is not None
                                else None
                            ),
                            "category_name": category_name,
                            "actual_spending": actual_spending,
                            "budget_amount": budget_amount,
                            "utilization": round(spending_ratio, 6),
                            "threshold": threshold,
                            "as_of_date": as_of_date.isoformat(),
                            "period_start": period.start_date.isoformat(),
                            "period_end": period.end_date.isoformat(),
                            "recommendation": recommendation,
                        },
                    )
                )
                # BUDGET_EXCEEDED takes precedence over HIGH_SPENDING_PACE for the same scope.
                continue

        if high_pace_rule is not None and elapsed_days > 0:
            threshold_gap = _param_float(high_pace_rule.parameters, "threshold_gap", 0.20)
            min_elapsed_ratio = _param_float(
                high_pace_rule.parameters, "minimum_elapsed_ratio", 0.20
            )
            pace_gap = spending_ratio - time_ratio
            if (
                time_ratio + _FLOAT_EPSILON >= min_elapsed_ratio
                and pace_gap + _FLOAT_EPSILON >= threshold_gap
            ):
                severity = _param_severity(high_pace_rule.parameters, "WARNING")
                recommendation = _high_spending_pace_recommendation(
                    category_name=category_name,
                    spending_ratio=spending_ratio,
                    time_ratio=time_ratio,
                )
                insights.append(
                    EvaluatedInsight(
                        rule_id=high_pace_rule.id,
                        rule_key=RULE_HIGH_SPENDING_PACE,
                        rule_version=high_pace_rule.version,
                        severity=severity,
                        fingerprint=build_insight_fingerprint(
                            user_id,
                            period.id,
                            RULE_HIGH_SPENDING_PACE,
                            status.category_id,
                        ),
                        recommendation=recommendation,
                        metric_snapshot={
                            "rule_key": RULE_HIGH_SPENDING_PACE,
                            "rule_version": high_pace_rule.version,
                            "scope": scope,
                            "category_id": (
                                str(status.category_id)
                                if status.category_id is not None
                                else None
                            ),
                            "category_name": category_name,
                            "actual_spending": actual_spending,
                            "budget_amount": budget_amount,
                            "spending_ratio": round(spending_ratio, 6),
                            "time_ratio": round(time_ratio, 6),
                            "pace_gap": round(pace_gap, 6),
                            "threshold_gap": threshold_gap,
                            "minimum_elapsed_ratio": min_elapsed_ratio,
                            "elapsed_days": elapsed_days,
                            "total_days": total_days,
                            "as_of_date": as_of_date.isoformat(),
                            "period_start": period.start_date.isoformat(),
                            "period_end": period.end_date.isoformat(),
                            "recommendation": recommendation,
                        },
                    )
                )

    return insights


def _confirmed_category_dates_in_window(
    *,
    window_start: date,
    window_end: date,
    period_start: date,
    period_end: date,
    tracking_by_date: dict[date, Any],
) -> list[date]:
    """Return confirmed COMPLETE / NO_SPENDING dates strictly within the period.

    DAILY_SUMMARY, UNKNOWN, INCOMPLETE, and unrecorded dates are excluded from
    category-spike denominators.
    """
    confirmed: list[date] = []
    current = window_start
    while current <= window_end:
        if period_start <= current <= period_end:
            record = tracking_by_date.get(current)
            if record is not None and record.status in ("COMPLETE", "NO_SPENDING"):
                confirmed.append(current)
        current += timedelta(days=1)
    return confirmed


def _evaluate_category_spending_spike(
    *,
    user_id: UUID,
    ledger: PeriodLedgerInput,
    expenses_by_date: dict[date, list[Any]],
    tracking_by_date: dict[date, Any],
    as_of_date: date,
    spike_rule: BehaviorRuleConfig | None,
) -> list[EvaluatedInsight]:
    if spike_rule is None:
        return []

    period = ledger.period
    window_days = _param_int(spike_rule.parameters, "window_days", 7)
    min_confirmed_days = _param_int(spike_rule.parameters, "min_confirmed_days", 5)
    increase_threshold = _param_float(spike_rule.parameters, "increase_threshold", 0.30)
    min_prev_avg = _param_float(
        spike_rule.parameters, "min_previous_daily_average", 10000.0
    )
    min_current_spending_days = _param_int(
        spike_rule.parameters, "min_current_spending_days", 2
    )
    if window_days <= 0 or min_confirmed_days <= 0:
        return []

    current_end = as_of_date - timedelta(days=1)
    current_start = as_of_date - timedelta(days=window_days)
    previous_end = current_start - timedelta(days=1)
    previous_start = previous_end - timedelta(days=window_days - 1)

    current_confirmed = _confirmed_category_dates_in_window(
        window_start=current_start,
        window_end=current_end,
        period_start=period.start_date,
        period_end=period.end_date,
        tracking_by_date=tracking_by_date,
    )
    previous_confirmed = _confirmed_category_dates_in_window(
        window_start=previous_start,
        window_end=previous_end,
        period_start=period.start_date,
        period_end=period.end_date,
        tracking_by_date=tracking_by_date,
    )

    if (
        len(current_confirmed) < min_confirmed_days
        or len(previous_confirmed) < min_confirmed_days
    ):
        return []

    candidate_categories: set[UUID] = set()
    for d in (*current_confirmed, *previous_confirmed):
        for exp in expenses_by_date.get(d, ()):
            candidate_categories.add(exp.category_id)

    severity = _param_severity(spike_rule.parameters, "WARNING")
    insights: list[EvaluatedInsight] = []

    for category_id in sorted(candidate_categories, key=str):
        current_daily_totals = [
            sum(
                exp.amount
                for exp in expenses_by_date.get(d, ())
                if exp.category_id == category_id
            )
            for d in current_confirmed
        ]
        previous_daily_totals = [
            sum(
                exp.amount
                for exp in expenses_by_date.get(d, ())
                if exp.category_id == category_id
            )
            for d in previous_confirmed
        ]

        previous_total = sum(previous_daily_totals)
        previous_avg = previous_total / len(previous_confirmed)
        # Never divide by zero when previous_avg == 0 (NEW_BASELINE).
        if previous_avg <= 0 or previous_avg + _FLOAT_EPSILON < min_prev_avg:
            continue

        current_spending_days = sum(1 for amt in current_daily_totals if amt > 0)
        if current_spending_days < min_current_spending_days:
            continue

        current_total = sum(current_daily_totals)
        current_avg = current_total / len(current_confirmed)
        relative_increase = (current_avg - previous_avg) / previous_avg

        if relative_increase + _FLOAT_EPSILON < increase_threshold:
            continue

        category = ledger.categories_by_id.get(category_id)
        category_name = category.name if category is not None else None
        recommendation = _category_spike_recommendation(
            category_name=category_name,
            relative_increase=relative_increase,
        )

        insights.append(
            EvaluatedInsight(
                rule_id=spike_rule.id,
                rule_key=RULE_CATEGORY_SPENDING_SPIKE,
                rule_version=spike_rule.version,
                severity=severity,
                fingerprint=build_insight_fingerprint(
                    user_id,
                    period.id,
                    RULE_CATEGORY_SPENDING_SPIKE,
                    category_id,
                ),
                recommendation=recommendation,
                metric_snapshot={
                    "rule_key": RULE_CATEGORY_SPENDING_SPIKE,
                    "rule_version": spike_rule.version,
                    "scope": "CATEGORY",
                    "category_id": str(category_id),
                    "category_name": category_name,
                    "current_daily_average": round(current_avg, 2),
                    "previous_daily_average": round(previous_avg, 2),
                    "current_window_total": current_total,
                    "previous_window_total": previous_total,
                    "current_confirmed_days": len(current_confirmed),
                    "previous_confirmed_days": len(previous_confirmed),
                    "current_spending_days": current_spending_days,
                    "relative_increase": round(relative_increase, 6),
                    "increase_threshold": increase_threshold,
                    "min_previous_daily_average": min_prev_avg,
                    "min_current_spending_days": min_current_spending_days,
                    "current_window_start": current_start.isoformat(),
                    "current_window_end": current_end.isoformat(),
                    "previous_window_start": previous_start.isoformat(),
                    "previous_window_end": previous_end.isoformat(),
                    "as_of_date": as_of_date.isoformat(),
                    "period_start": period.start_date.isoformat(),
                    "period_end": period.end_date.isoformat(),
                    "recommendation": recommendation,
                },
            )
        )

    return insights


def evaluate_behavior_rules(
    *,
    user_id: UUID,
    ledger: PeriodLedgerInput,
    rules: Sequence[BehaviorRuleConfig],
    as_of_date: date,
) -> list[EvaluatedInsight]:
    """Evaluate all active behavior rules deterministically against a period ledger.

    Fails closed via _index_and_validate_ledger if daily summary and detail
    expenses conflict. Inactive rules are skipped.
    """
    expenses_by_date, _summaries_by_date, tracking_by_date = _index_and_validate_ledger(
        ledger
    )

    active_by_key: dict[str, BehaviorRuleConfig] = {
        rule.rule_key: rule for rule in rules if rule.is_active
    }

    insights: list[EvaluatedInsight] = []
    insights.extend(
        _evaluate_budget_rules(
            user_id=user_id,
            ledger=ledger,
            as_of_date=as_of_date,
            budget_exceeded_rule=active_by_key.get(RULE_BUDGET_EXCEEDED),
            high_pace_rule=active_by_key.get(RULE_HIGH_SPENDING_PACE),
        )
    )
    insights.extend(
        _evaluate_category_spending_spike(
            user_id=user_id,
            ledger=ledger,
            expenses_by_date=expenses_by_date,
            tracking_by_date=tracking_by_date,
            as_of_date=as_of_date,
            spike_rule=active_by_key.get(RULE_CATEGORY_SPENDING_SPIKE),
        )
    )
    return insights
