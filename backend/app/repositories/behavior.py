from __future__ import annotations

from uuid import UUID

from app.core.errors import NotFoundError, UpstreamUnavailableError
from app.core.postgrest import PostgRESTClient
from app.schemas.behavior import (
    BehaviorRuleConfig,
    Insight,
    InsightStatusUpdateValue,
)
from app.schemas.pagination import PaginationParams
from app.services.behavior_engine import EvaluatedInsight

_RULE_SELECT = "id,rule_key,parameters,version,is_active"
_INSIGHT_SELECT = (
    "id,rule_id,period_id,severity,status,metric_snapshot,fingerprint,generated_at"
)


async def list_active_behavior_rules(
    client: PostgRESTClient,
) -> list[BehaviorRuleConfig]:
    response = await client.get(
        "/behavior_rules",
        params={
            "is_active": "eq.true",
            "select": _RULE_SELECT,
            "order": "rule_key.asc",
        },
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()
    return [BehaviorRuleConfig.from_db_row(row) for row in rows]


async def sync_period_behavior_insights(
    client: PostgRESTClient,
    *,
    period_id: UUID,
    evaluated: list[EvaluatedInsight],
    rules_by_id: dict[UUID, BehaviorRuleConfig],
) -> list[Insight]:
    response = await client.rpc(
        "sync_period_behavior_insights",
        {
            "p_period_id": str(period_id),
            "p_insights": [item.to_sync_payload() for item in evaluated],
        },
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()
    return [
        Insight.from_db_row(row, rules_by_id=rules_by_id)
        for row in rows
        if isinstance(row, dict)
    ]


async def list_caller_insights_page(
    client: PostgRESTClient,
    user_id: UUID,
    pagination: PaginationParams,
    *,
    period_id: UUID | None = None,
) -> list[Insight]:
    params: dict[str, str] = {
        "user_id": f"eq.{user_id}",
        "select": _INSIGHT_SELECT,
        "order": "generated_at.desc,id.desc",
        "limit": str(pagination.limit),
        "offset": str(pagination.offset),
    }
    if period_id is not None:
        params["period_id"] = f"eq.{period_id}"

    response = await client.get("/behavior_insights", params=params)
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()
    return [Insight.from_db_row(row) for row in rows if isinstance(row, dict)]


async def update_caller_insight_status(
    client: PostgRESTClient,
    user_id: UUID,
    insight_id: UUID,
    status: InsightStatusUpdateValue,
) -> Insight:
    response = await client.patch(
        "/behavior_insights",
        params={
            "id": f"eq.{insight_id}",
            "user_id": f"eq.{user_id}",
            "select": _INSIGHT_SELECT,
        },
        json={"status": status},
        prefer="return=representation",
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()
    if not rows:
        raise NotFoundError("Insight not found")
    return Insight.from_db_row(rows[0])
