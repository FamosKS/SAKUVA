from __future__ import annotations

import asyncio
from datetime import date
from uuid import UUID

from app.core.postgrest import PostgRESTClient
from app.repositories.behavior import (
    list_active_behavior_rules,
    list_caller_insights_page,
    sync_period_behavior_insights,
    update_caller_insight_status,
)
from app.repositories.dashboard import load_period_ledger
from app.repositories.periods import get_period
from app.schemas.behavior import Insight, InsightStatusUpdate
from app.schemas.pagination import PaginationParams
from app.services.behavior_engine import evaluate_behavior_rules
from app.services.financial_aggregator import jakarta_today


async def analyze_caller_behavior(
    client: PostgRESTClient,
    user_id: UUID,
    period_id: UUID,
    *,
    as_of_date: date | None = None,
) -> list[Insight]:
    period = await get_period(client, user_id, period_id)

    ledger, active_rules = await asyncio.gather(
        load_period_ledger(
            client,
            user_id,
            period,
            include_incomes=False,
            include_budgets=True,
            include_categories=True,
        ),
        list_active_behavior_rules(client),
    )

    target_date = as_of_date or jakarta_today()
    evaluated = evaluate_behavior_rules(
        user_id=user_id,
        ledger=ledger,
        rules=active_rules,
        as_of_date=target_date,
    )

    return await sync_period_behavior_insights(
        client,
        period_id=period.id,
        evaluated=evaluated,
        rules_by_id={rule.id: rule for rule in active_rules},
    )


async def list_caller_insights(
    client: PostgRESTClient,
    user_id: UUID,
    pagination: PaginationParams,
    *,
    period_id: UUID | None = None,
) -> list[Insight]:
    return await list_caller_insights_page(
        client,
        user_id,
        pagination,
        period_id=period_id,
    )


async def update_caller_insight(
    client: PostgRESTClient,
    user_id: UUID,
    insight_id: UUID,
    payload: InsightStatusUpdate,
) -> Insight:
    return await update_caller_insight_status(
        client,
        user_id,
        insight_id,
        payload.status,
    )
