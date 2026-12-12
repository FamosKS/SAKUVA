from __future__ import annotations

from datetime import datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field

from app.schemas.common import SuccessEnvelope

ActionTarget = Literal[
    "BUDGETS",
    "TRACKING",
    "TRANSACTIONS",
    "FORECAST",
    "INSIGHTS",
    "NONE",
]

GuidanceContextType = Literal["BEHAVIOR_RULE", "FORECAST_QUALITY"]

LearningCompletionStatus = Literal["read", "completed"]

ALLOWED_ACTION_TARGETS: frozenset[str] = frozenset(
    {"BUDGETS", "TRACKING", "TRANSACTIONS", "FORECAST", "INSIGHTS", "NONE"}
)
ALLOWED_BEHAVIOR_RULE_CONTEXT_KEYS: frozenset[str] = frozenset(
    {"BUDGET_EXCEEDED", "HIGH_SPENDING_PACE", "CATEGORY_SPENDING_SPIKE"}
)
ALLOWED_FORECAST_QUALITY_CONTEXT_KEYS: frozenset[str] = frozenset(
    {"INSUFFICIENT", "LOW", "OVER_BUDGET_PROJECTION"}
)


class LearningModule(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    title: str
    description: str | None = None
    is_published: bool
    created_at: datetime | None = None


class GuidanceContextMapping(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID | None = None
    context_type: GuidanceContextType
    context_key: str = Field(min_length=1)


class LessonDetail(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    module_id: UUID
    title: str
    content: str
    sequence_number: int = Field(ge=1)
    action_target: ActionTarget
    context_mappings: list[GuidanceContextMapping] = Field(default_factory=list)


class ModuleLessonItem(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    module_id: UUID
    title: str
    sequence_number: int = Field(ge=1)
    action_target: ActionTarget
    completion_status: LearningCompletionStatus | None = None


class LearningProgressWrite(BaseModel):
    model_config = ConfigDict(extra="forbid")

    completion_status: LearningCompletionStatus = "completed"


class LearningProgress(BaseModel):
    model_config = ConfigDict(extra="forbid")

    lesson_id: UUID
    completion_status: LearningCompletionStatus
    completed_at: datetime | None = None


class ContextualGuidanceMatch(BaseModel):
    model_config = ConfigDict(extra="forbid")

    context_type: GuidanceContextType
    context_key: str = Field(min_length=1)
    reason: str = Field(min_length=1)


class ContextualGuidanceItem(BaseModel):
    model_config = ConfigDict(extra="forbid")

    lesson_id: UUID
    module_id: UUID
    title: str
    summary: str
    matched_context: ContextualGuidanceMatch
    action_target: ActionTarget
    completion_status: LearningCompletionStatus | None = None


class LearningModuleListEnvelope(SuccessEnvelope):
    data: list[LearningModule]


class ModuleLessonListEnvelope(SuccessEnvelope):
    data: list[ModuleLessonItem]


class LessonDetailEnvelope(SuccessEnvelope):
    data: LessonDetail


class LearningProgressEnvelope(SuccessEnvelope):
    data: LearningProgress


class LearningProgressListEnvelope(SuccessEnvelope):
    data: list[LearningProgress]


class ContextualGuidanceListEnvelope(SuccessEnvelope):
    data: list[ContextualGuidanceItem]
