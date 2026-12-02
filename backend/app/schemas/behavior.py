from __future__ import annotations

from datetime import datetime
from typing import Any, Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field

from app.schemas.pagination import ListEnvelope

InsightStatus = Literal["ACTIVE", "RESOLVED", "DISMISSED"]
InsightStatusUpdateValue = Literal["RESOLVED", "DISMISSED"]
BehaviorRuleKey = Literal[
    "BUDGET_EXCEEDED",
    "HIGH_SPENDING_PACE",
    "CATEGORY_SPENDING_SPIKE",
]


def parse_rule_version(raw: str | int) -> int:
    """Parse stored behavior_rules.version (text or int) into a positive int."""
    if isinstance(raw, bool):
        raise ValueError("Rule version must be an integer >= 1")
    if isinstance(raw, int):
        version = raw
    else:
        version = int(str(raw).strip())
    if version < 1:
        raise ValueError("Rule version must be >= 1")
    return version


class BehaviorRuleConfig(BaseModel):
    model_config = ConfigDict(extra="ignore")

    id: UUID
    rule_key: str
    parameters: dict[str, Any] = Field(default_factory=dict)
    version: int = Field(ge=1)
    is_active: bool = True

    @classmethod
    def from_db_row(cls, row: dict[str, Any]) -> "BehaviorRuleConfig":
        raw_params = row.get("parameters")
        params = dict(raw_params) if isinstance(raw_params, dict) else {}
        return cls(
            id=UUID(str(row["id"])),
            rule_key=str(row["rule_key"]),
            parameters=params,
            version=parse_rule_version(row["version"]),
            is_active=bool(row.get("is_active", True)),
        )


class Insight(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    rule_id: UUID | None = None
    rule_key: str
    period_id: UUID
    severity: str
    status: str
    metric_snapshot: dict[str, Any]
    rule_version: int | None = Field(default=None, ge=1)
    recommendation: str | None = None
    fingerprint: str | None = None
    generated_at: datetime

    @classmethod
    def from_db_row(
        cls,
        row: dict[str, Any],
        *,
        rules_by_id: dict[UUID, BehaviorRuleConfig] | None = None,
    ) -> "Insight":
        """Map a public.behavior_insights row onto the OpenAPI Insight schema.

        Reads rule_key, rule_version, and recommendation from metric_snapshot
        first so historical insights remain readable even if the rule is later
        deactivated under behavior_rules_active_read RLS.
        """
        raw_snapshot = row.get("metric_snapshot")
        snapshot: dict[str, Any] = (
            dict(raw_snapshot) if isinstance(raw_snapshot, dict) else {}
        )

        raw_rule_id = row.get("rule_id")
        rule_id = UUID(str(raw_rule_id)) if raw_rule_id is not None else None
        rule = rules_by_id.get(rule_id) if (rules_by_id and rule_id is not None) else None

        rule_key_val = snapshot.get("rule_key")
        if isinstance(rule_key_val, str) and rule_key_val.strip():
            rule_key = rule_key_val.strip()
        elif rule is not None:
            rule_key = rule.rule_key
        else:
            rule_key = "UNKNOWN_RULE"

        rule_version: int | None = None
        raw_version = snapshot.get("rule_version")
        if raw_version is not None:
            try:
                rule_version = parse_rule_version(raw_version)
            except (TypeError, ValueError):
                rule_version = None
        if rule_version is None and rule is not None:
            rule_version = rule.version

        raw_rec = snapshot.get("recommendation")
        recommendation = raw_rec if isinstance(raw_rec, str) else None

        return cls(
            id=UUID(str(row["id"])),
            rule_id=rule_id,
            rule_key=rule_key,
            period_id=UUID(str(row["period_id"])),
            severity=str(row["severity"]),
            status=str(row["status"]),
            metric_snapshot=snapshot,
            rule_version=rule_version,
            recommendation=recommendation,
            fingerprint=(
                str(row["fingerprint"]) if row.get("fingerprint") is not None else None
            ),
            generated_at=row["generated_at"],
        )


class BehaviorAnalysisRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    period_id: UUID


class InsightStatusUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    status: InsightStatusUpdateValue


class InsightEnvelope(BaseModel):
    model_config = ConfigDict(extra="forbid")

    success: Literal[True] = True
    message: str
    data: Insight


InsightListEnvelope = ListEnvelope[Insight]
