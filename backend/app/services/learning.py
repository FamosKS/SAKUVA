from __future__ import annotations

from datetime import datetime, timezone
from uuid import UUID

from app.core.errors import NotFoundError
from app.core.postgrest import PostgRESTClient
from app.repositories.behavior import (
    list_active_behavior_rules,
    list_caller_insights_page,
)
from app.repositories.forecast import get_latest_forecast_run
from app.repositories.learning import (
    get_caller_lesson_progress,
    get_published_lesson_detail,
    list_caller_learning_progress,
    list_context_mappings,
    list_published_learning_modules,
    list_published_lessons,
    list_published_module_lessons,
    upsert_caller_lesson_progress,
)
from app.repositories.periods import get_period, list_periods
from app.schemas.learning import (
    ContextualGuidanceItem,
    LearningCompletionStatus,
    LearningModule,
    LearningProgress,
    LearningProgressWrite,
    LessonDetail,
    ModuleLessonItem,
)
from app.schemas.pagination import PaginationParams
from app.services.guidance_matcher import (
    build_active_contexts,
    resolve_contextual_guidance,
    resolve_next_progress_status,
)


async def list_learning_modules_for_caller(
    client: PostgRESTClient,
    pagination: PaginationParams,
) -> list[LearningModule]:
    return await list_published_learning_modules(client, pagination)


async def list_module_lessons_for_caller(
    client: PostgRESTClient,
    user_id: UUID,
    module_id: UUID,
) -> list[ModuleLessonItem]:
    lessons = await list_published_module_lessons(client, module_id)
    progress_rows = await list_caller_learning_progress(
        client,
        user_id,
        pagination=None,
    )
    progress_by_lesson: dict[UUID, LearningCompletionStatus] = {
        item.lesson_id: item.completion_status for item in progress_rows
    }
    return [
        ModuleLessonItem(
            id=lesson.id,
            module_id=lesson.module_id,
            title=lesson.title,
            sequence_number=lesson.sequence_number,
            action_target=lesson.action_target,  # type: ignore[arg-type]
            completion_status=progress_by_lesson.get(lesson.id),
        )
        for lesson in lessons
    ]


async def get_lesson_detail_for_caller(
    client: PostgRESTClient,
    lesson_id: UUID,
) -> LessonDetail:
    return await get_published_lesson_detail(client, lesson_id)


async def record_lesson_progress_for_caller(
    client: PostgRESTClient,
    user_id: UUID,
    lesson_id: UUID,
    payload: LearningProgressWrite,
) -> LearningProgress:
    # Ensure target lesson exists and belongs to a published module (404 otherwise).
    await get_published_lesson_detail(client, lesson_id)

    existing = await get_caller_lesson_progress(client, user_id, lesson_id)
    next_status = resolve_next_progress_status(
        existing.completion_status if existing is not None else None,
        payload.completion_status,
    )

    if next_status == "completed":
        completed_at = (
            existing.completed_at
            if existing is not None and existing.completed_at is not None
            else datetime.now(timezone.utc)
        )
    else:
        completed_at = None

    return await upsert_caller_lesson_progress(
        client,
        user_id,
        lesson_id,
        next_status,
        completed_at,
    )


async def list_progress_for_caller(
    client: PostgRESTClient,
    user_id: UUID,
    pagination: PaginationParams,
) -> list[LearningProgress]:
    return await list_caller_learning_progress(client, user_id, pagination)


async def _resolve_target_period_id(
    client: PostgRESTClient,
    user_id: UUID,
    period_id: UUID | None,
) -> UUID | None:
    if period_id is not None:
        period = await get_period(client, user_id, period_id)
        return period.id

    periods = await list_periods(client, user_id, PaginationParams(page=1, page_size=50))
    if not periods:
        return None
    for period in periods:
        if period.status == "ACTIVE":
            return period.id
    return periods[0].id


async def get_contextual_guidance_for_caller(
    client: PostgRESTClient,
    user_id: UUID,
    *,
    period_id: UUID | None = None,
) -> list[ContextualGuidanceItem]:
    target_period_id = await _resolve_target_period_id(client, user_id, period_id)
    if target_period_id is None:
        return []

    # 1. Gather caller's active behavior insights for target period (server-side only).
    insights = await list_caller_insights_page(
        client,
        user_id,
        PaginationParams(page=1, page_size=100),
        period_id=target_period_id,
    )
    active_rule_keys: list[str] = []
    unresolved_rule_ids: set[UUID] = set()
    for insight in insights:
        if insight.status != "ACTIVE":
            continue
        snap_key = insight.rule_key
        if not snap_key and isinstance(insight.metric_snapshot, dict):
            raw_key = insight.metric_snapshot.get("rule_key")
            if isinstance(raw_key, str) and raw_key.strip():
                snap_key = raw_key.strip()
        if snap_key:
            active_rule_keys.append(snap_key)
        elif insight.rule_id is not None:
            unresolved_rule_ids.add(insight.rule_id)

    if unresolved_rule_ids:
        rules = await list_active_behavior_rules(client)
        key_by_id = {rule.id: rule.rule_key for rule in rules}
        for rid in unresolved_rule_ids:
            if rid in key_by_id:
                active_rule_keys.append(key_by_id[rid])

    # 2. Gather caller's latest forecast run for target period (if any).
    latest_quality: str | None = None
    latest_variance: int | None = None
    try:
        latest_forecast = await get_latest_forecast_run(
            client,
            user_id,
            period_id=target_period_id,
        )
        latest_quality = latest_forecast.data_quality
        latest_variance = latest_forecast.projected_budget_variance
    except NotFoundError:
        latest_quality = None
        latest_variance = None

    active_contexts = build_active_contexts(
        active_rule_keys=active_rule_keys,
        latest_forecast_data_quality=latest_quality,
        latest_projected_budget_variance=latest_variance,
    )
    if not active_contexts:
        return []

    # 3. Resolve matching published guides & attach caller's progress.
    published_lessons = await list_published_lessons(client)
    if not published_lessons:
        return []

    mappings = await list_context_mappings(client)
    progress_rows = await list_caller_learning_progress(client, user_id)
    progress_by_lesson: dict[UUID, LearningCompletionStatus] = {
        row.lesson_id: row.completion_status for row in progress_rows
    }

    return resolve_contextual_guidance(
        active_contexts=active_contexts,
        published_lessons=published_lessons,
        mappings=mappings,
        progress_by_lesson=progress_by_lesson,
    )
