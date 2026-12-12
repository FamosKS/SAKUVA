from __future__ import annotations

from datetime import datetime
from typing import Any
from uuid import UUID

from app.core.errors import DomainValidationError, NotFoundError, UpstreamUnavailableError
from app.core.postgrest import PostgRESTClient
from app.schemas.learning import (
    ALLOWED_ACTION_TARGETS,
    ALLOWED_BEHAVIOR_RULE_CONTEXT_KEYS,
    ALLOWED_FORECAST_QUALITY_CONTEXT_KEYS,
    GuidanceContextMapping,
    LearningCompletionStatus,
    LearningModule,
    LearningProgress,
    LessonDetail,
)
from app.schemas.pagination import PaginationParams
from app.services.guidance_matcher import ContextMappingRecord, PublishedLessonRecord

_MODULE_SELECT = "id,title,description,is_published,created_at"
_LESSON_SELECT = "id,module_id,title,content,sequence_number,action_target"
_MAPPING_SELECT = "id,lesson_id,context_type,context_key"
_PROGRESS_SELECT = "lesson_id,completion_status,completed_at"


def _parse_mapping_row(row: dict[str, Any]) -> GuidanceContextMapping | None:
    context_type = str(row.get("context_type", "")).strip()
    context_key = str(row.get("context_key", "")).strip()
    if context_type == "BEHAVIOR_RULE" and context_key not in ALLOWED_BEHAVIOR_RULE_CONTEXT_KEYS:
        return None
    if context_type == "FORECAST_QUALITY" and context_key not in ALLOWED_FORECAST_QUALITY_CONTEXT_KEYS:
        return None
    if context_type not in ("BEHAVIOR_RULE", "FORECAST_QUALITY"):
        return None
    raw_id = row.get("id")
    return GuidanceContextMapping(
        id=UUID(str(raw_id)) if raw_id else None,
        context_type=context_type,  # type: ignore[arg-type]
        context_key=context_key,
    )


async def list_published_learning_modules(
    client: PostgRESTClient,
    pagination: PaginationParams,
) -> list[LearningModule]:
    response = await client.get(
        "/learning_modules",
        params={
            "select": _MODULE_SELECT,
            "is_published": "eq.true",
            "order": "created_at.asc,id.asc",
            "limit": str(pagination.limit),
            "offset": str(pagination.offset),
        },
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()
    return [LearningModule.model_validate(row) for row in rows if isinstance(row, dict)]


async def list_all_published_module_ids(client: PostgRESTClient) -> set[UUID]:
    response = await client.get(
        "/learning_modules",
        params={
            "select": "id",
            "is_published": "eq.true",
        },
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()
    return {
        UUID(str(row["id"]))
        for row in rows
        if isinstance(row, dict) and row.get("id")
    }


async def list_published_lessons(client: PostgRESTClient) -> list[PublishedLessonRecord]:
    published_module_ids = await list_all_published_module_ids(client)
    if not published_module_ids:
        return []

    response = await client.get(
        "/lessons",
        params={
            "select": _LESSON_SELECT,
            "order": "sequence_number.asc,id.asc",
        },
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()

    lessons: list[PublishedLessonRecord] = []
    for row in rows:
        if not isinstance(row, dict):
            continue
        module_id = UUID(str(row["module_id"]))
        if module_id not in published_module_ids:
            continue
        action_target = str(row.get("action_target") or "NONE").strip().upper()
        lessons.append(
            PublishedLessonRecord(
                id=UUID(str(row["id"])),
                module_id=module_id,
                title=str(row["title"]),
                content=str(row["content"]),
                sequence_number=int(row["sequence_number"]),
                action_target=action_target,
            )
        )
    return lessons


async def list_published_module_lessons(
    client: PostgRESTClient,
    module_id: UUID,
) -> list[PublishedLessonRecord]:
    mod_resp = await client.get(
        "/learning_modules",
        params={
            "select": "id",
            "id": f"eq.{module_id}",
            "is_published": "eq.true",
        },
    )
    try:
        mod_rows = mod_resp.json()
    finally:
        await mod_resp.aclose()
    if not isinstance(mod_rows, list):
        raise UpstreamUnavailableError()
    if not mod_rows:
        raise NotFoundError("Learning module not found")

    response = await client.get(
        "/lessons",
        params={
            "select": _LESSON_SELECT,
            "module_id": f"eq.{module_id}",
            "order": "sequence_number.asc,id.asc",
        },
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()

    lessons: list[PublishedLessonRecord] = []
    for row in rows:
        if not isinstance(row, dict):
            continue
        action_target = str(row.get("action_target") or "NONE").strip().upper()
        if action_target not in ALLOWED_ACTION_TARGETS:
            action_target = "NONE"
        lessons.append(
            PublishedLessonRecord(
                id=UUID(str(row["id"])),
                module_id=UUID(str(row["module_id"])),
                title=str(row["title"]),
                content=str(row["content"]),
                sequence_number=int(row["sequence_number"]),
                action_target=action_target,
            )
        )
    return lessons


async def list_context_mappings(
    client: PostgRESTClient,
    *,
    lesson_id: UUID | None = None,
) -> list[ContextMappingRecord]:
    params: dict[str, str] = {"select": _MAPPING_SELECT}
    if lesson_id is not None:
        params["lesson_id"] = f"eq.{lesson_id}"

    response = await client.get("/guidance_context_mappings", params=params)
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()

    records: list[ContextMappingRecord] = []
    for row in rows:
        if not isinstance(row, dict) or not row.get("lesson_id"):
            continue
        records.append(
            ContextMappingRecord(
                lesson_id=UUID(str(row["lesson_id"])),
                context_type=str(row.get("context_type", "")),
                context_key=str(row.get("context_key", "")),
            )
        )
    return records


async def get_published_lesson_detail(
    client: PostgRESTClient,
    lesson_id: UUID,
) -> LessonDetail:
    response = await client.get(
        "/lessons",
        params={
            "id": f"eq.{lesson_id}",
            "select": _LESSON_SELECT,
            "limit": "1",
        },
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()
    if not rows or not isinstance(rows[0], dict):
        raise NotFoundError("Lesson not found")

    row = rows[0]
    module_id = UUID(str(row["module_id"]))
    published_module_ids = await list_all_published_module_ids(client)
    if module_id not in published_module_ids:
        raise NotFoundError("Lesson not found")

    action_target = str(row.get("action_target") or "NONE").strip().upper()
    if action_target not in ALLOWED_ACTION_TARGETS:
        raise DomainValidationError("Invalid lesson action_target")

    mapping_resp = await client.get(
        "/guidance_context_mappings",
        params={
            "lesson_id": f"eq.{lesson_id}",
            "select": _MAPPING_SELECT,
            "order": "context_type.asc,context_key.asc",
        },
    )
    try:
        mapping_rows = mapping_resp.json()
    finally:
        await mapping_resp.aclose()
    if not isinstance(mapping_rows, list):
        raise UpstreamUnavailableError()

    mappings: list[GuidanceContextMapping] = []
    for mrow in mapping_rows:
        if isinstance(mrow, dict):
            parsed = _parse_mapping_row(mrow)
            if parsed is not None:
                mappings.append(parsed)

    return LessonDetail(
        id=UUID(str(row["id"])),
        module_id=module_id,
        title=str(row["title"]),
        content=str(row["content"]),
        sequence_number=int(row["sequence_number"]),
        action_target=action_target,  # type: ignore[arg-type]
        context_mappings=mappings,
    )


async def list_caller_learning_progress(
    client: PostgRESTClient,
    user_id: UUID,
    pagination: PaginationParams | None = None,
) -> list[LearningProgress]:
    params: dict[str, str] = {
        "user_id": f"eq.{user_id}",
        "select": _PROGRESS_SELECT,
        "order": "completed_at.desc.nullslast,lesson_id.asc",
    }
    if pagination is not None:
        params["limit"] = str(pagination.limit)
        params["offset"] = str(pagination.offset)

    response = await client.get("/learning_progress", params=params)
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()
    return [LearningProgress.model_validate(row) for row in rows if isinstance(row, dict)]


async def get_caller_lesson_progress(
    client: PostgRESTClient,
    user_id: UUID,
    lesson_id: UUID,
) -> LearningProgress | None:
    response = await client.get(
        "/learning_progress",
        params={
            "user_id": f"eq.{user_id}",
            "lesson_id": f"eq.{lesson_id}",
            "select": _PROGRESS_SELECT,
            "limit": "1",
        },
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()
    if not rows or not isinstance(rows[0], dict):
        return None
    return LearningProgress.model_validate(rows[0])


async def upsert_caller_lesson_progress(
    client: PostgRESTClient,
    user_id: UUID,
    lesson_id: UUID,
    completion_status: LearningCompletionStatus,
    completed_at: datetime | None,
) -> LearningProgress:
    payload: dict[str, Any] = {
        "user_id": str(user_id),
        "lesson_id": str(lesson_id),
        "completion_status": completion_status,
        "completed_at": completed_at.isoformat() if completed_at is not None else None,
    }
    response = await client.post(
        "/learning_progress",
        params={
            "on_conflict": "user_id,lesson_id",
            "select": _PROGRESS_SELECT,
        },
        json=payload,
        prefer="resolution=merge-duplicates,return=representation",
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list) or not rows or not isinstance(rows[0], dict):
        raise UpstreamUnavailableError()
    return LearningProgress.model_validate(rows[0])
