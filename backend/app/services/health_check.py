from __future__ import annotations

from datetime import date
from uuid import UUID

from app.core.postgrest import PostgRESTClient
from app.repositories.dashboard import load_period_ledger
from app.schemas.health_check import HealthCheckResult
from app.services.dashboard import _resolve_target_period
from app.services.financial_aggregator import jakarta_today
from app.services.health_check_engine import compute_financial_health_check


async def get_caller_health_check(
    client: PostgRESTClient,
    user_id: UUID,
    *,
    period_id: UUID | None = None,
    as_of_date: date | None = None,
) -> HealthCheckResult:
    """Resolve the caller's target period and compute a stateless Health Check."""
    effective_as_of_date = as_of_date or jakarta_today()
    period = await _resolve_target_period(
        client,
        user_id,
        period_id=period_id,
        as_of_date=effective_as_of_date,
    )
    if period is None:
        return compute_financial_health_check(None, as_of_date=effective_as_of_date)

    ledger = await load_period_ledger(
        client,
        user_id,
        period,
        include_incomes=True,
        include_budgets=True,
        include_categories=True,
    )
    return compute_financial_health_check(ledger, as_of_date=effective_as_of_date)
