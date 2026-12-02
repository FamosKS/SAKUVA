from __future__ import annotations

from uuid import UUID

from app.core.postgrest import PostgRESTClient
from app.repositories.admin import (
    admin_archive_learning_module,
    admin_archive_lesson,
    admin_create_learning_module,
    admin_create_lesson,
    admin_get_behavior_rule_by_key,
    admin_get_dashboard_analytics,
    admin_list_all_behavior_rules,
    admin_list_audit_logs,
    admin_list_learning_modules,
    admin_list_lessons,
    admin_update_behavior_rule,
    admin_update_learning_module,
    admin_update_lesson,
)
from app.schemas.admin import (
    AdminAnalyticsResult,
    AdminAuditLog,
    AdminBehaviorRule,
    AdminTimeWindow,
    BehaviorRuleUpdate,
    LearningModuleWrite,
    LessonWrite,
    validate_behavior_rule_update,
)
from app.schemas.learning import LearningModule, LessonDetail
from app.schemas.pagination import PaginationParams


async def list_admin_modules(
    client: PostgRESTClient,
    pagination: PaginationParams,
) -> list[LearningModule]:
    return await admin_list_learning_modules(client, pagination)


async def create_admin_module(
    client: PostgRESTClient,
    payload: LearningModuleWrite,
) -> LearningModule:
    return await admin_create_learning_module(client, payload)


async def update_admin_module(
    client: PostgRESTClient,
    module_id: UUID,
    payload: LearningModuleWrite,
) -> LearningModule:
    return await admin_update_learning_module(client, module_id, payload)


async def archive_admin_module(
    client: PostgRESTClient,
    module_id: UUID,
) -> None:
    await admin_archive_learning_module(client, module_id)


async def list_admin_lessons(
    client: PostgRESTClient,
    pagination: PaginationParams,
) -> list[LessonDetail]:
    return await admin_list_lessons(client, pagination)


async def create_admin_lesson(
    client: PostgRESTClient,
    payload: LessonWrite,
) -> LessonDetail:
    return await admin_create_lesson(client, payload)


async def update_admin_lesson(
    client: PostgRESTClient,
    lesson_id: UUID,
    payload: LessonWrite,
) -> LessonDetail:
    return await admin_update_lesson(client, lesson_id, payload)


async def archive_admin_lesson(
    client: PostgRESTClient,
    lesson_id: UUID,
) -> None:
    await admin_archive_lesson(client, lesson_id)


async def list_admin_audit_logs_for_admin(
    client: PostgRESTClient,
    pagination: PaginationParams,
) -> list[AdminAuditLog]:
    return await admin_list_audit_logs(client, pagination)


async def list_admin_behavior_rules_readonly(
    client: PostgRESTClient,
) -> list[AdminBehaviorRule]:
    return await admin_list_all_behavior_rules(client)


async def get_admin_behavior_rule_readonly(
    client: PostgRESTClient,
    rule_key: str,
) -> AdminBehaviorRule:
    return await admin_get_behavior_rule_by_key(client, rule_key)


async def update_admin_behavior_rule(
    client: PostgRESTClient,
    rule_key: str,
    payload: BehaviorRuleUpdate,
) -> AdminBehaviorRule:
    cleaned_key = validate_behavior_rule_update(rule_key, payload)
    return await admin_update_behavior_rule(client, cleaned_key, payload)


async def get_admin_dashboard_overview(
    client: PostgRESTClient,
    *,
    window: AdminTimeWindow,
    correlation_id: UUID,
) -> AdminAnalyticsResult:
    return await admin_get_dashboard_analytics(
        client,
        endpoint="overview",
        window=window,
        correlation_id=correlation_id,
    )


async def get_admin_dashboard_learning(
    client: PostgRESTClient,
    *,
    window: AdminTimeWindow,
    correlation_id: UUID,
) -> AdminAnalyticsResult:
    return await admin_get_dashboard_analytics(
        client,
        endpoint="learning",
        window=window,
        correlation_id=correlation_id,
    )
