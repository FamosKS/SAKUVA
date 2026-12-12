from __future__ import annotations

from typing import Any
from uuid import UUID

from app.core.errors import (
    ConflictError,
    DomainValidationError,
    NotFoundError,
    TooManyRequestsError,
    UpstreamUnavailableError,
)
from app.core.postgrest import PostgRESTClient
from app.schemas.admin import (
    AdminAggregate,
    AdminAggregateMeta,
    AdminAnalyticsEndpoint,
    AdminAnalyticsResult,
    AdminAuditLog,
    AdminBehaviorRule,
    AdminTimeWindow,
    BehaviorRuleUpdate,
    GuidanceContextMappingWrite,
    LearningModuleWrite,
    LessonWrite,
)
from app.schemas.learning import (
    ALLOWED_ACTION_TARGETS,
    ALLOWED_BEHAVIOR_RULE_CONTEXT_KEYS,
    ALLOWED_FORECAST_QUALITY_CONTEXT_KEYS,
    GuidanceContextMapping,
    LearningModule,
    LessonDetail,
)
from app.schemas.pagination import PaginationParams

_MODULE_SELECT = "id,title,description,is_published,created_at"
_LESSON_SELECT = "id,module_id,title,content,sequence_number,action_target"
_MAPPING_SELECT = "id,lesson_id,context_type,context_key"
_AUDIT_SELECT = "id,admin_id,action,resource_type,resource_id,created_at"
_RULE_SELECT = "rule_key,parameters,version,is_active"


def _parse_mapping_row(row: dict[str, Any]) -> GuidanceContextMapping | None:
    context_type = str(row.get("context_type", "")).strip()
    context_key = str(row.get("context_key", "")).strip()
    if (
        context_type == "BEHAVIOR_RULE"
        and context_key not in ALLOWED_BEHAVIOR_RULE_CONTEXT_KEYS
    ):
        return None
    if (
        context_type == "FORECAST_QUALITY"
        and context_key not in ALLOWED_FORECAST_QUALITY_CONTEXT_KEYS
    ):
        return None
    if context_type not in ("BEHAVIOR_RULE", "FORECAST_QUALITY"):
        return None
    raw_id = row.get("id")
    return GuidanceContextMapping(
        id=UUID(str(raw_id)) if raw_id else None,
        context_type=context_type,  # type: ignore[arg-type]
        context_key=context_key,
    )


def _lesson_from_row(
    row: dict[str, Any],
    mappings: list[GuidanceContextMapping],
) -> LessonDetail:
    action_target = str(row.get("action_target") or "NONE").strip().upper()
    if action_target not in ALLOWED_ACTION_TARGETS:
        raise DomainValidationError("Invalid lesson action_target")
    return LessonDetail(
        id=UUID(str(row["id"])),
        module_id=UUID(str(row["module_id"])),
        title=str(row["title"]),
        content=str(row["content"]),
        sequence_number=int(row["sequence_number"]),
        action_target=action_target,  # type: ignore[arg-type]
        context_mappings=mappings,
    )


async def admin_list_learning_modules(
    client: PostgRESTClient,
    pagination: PaginationParams,
) -> list[LearningModule]:
    response = await client.get(
        "/learning_modules",
        params={
            "select": _MODULE_SELECT,
            "order": "created_at.desc,id.desc",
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


async def admin_module_exists(client: PostgRESTClient, module_id: UUID) -> bool:
    response = await client.get(
        "/learning_modules",
        params={
            "id": f"eq.{module_id}",
            "select": "id",
            "limit": "1",
        },
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()
    return bool(rows)


async def admin_create_learning_module(
    client: PostgRESTClient,
    payload: LearningModuleWrite,
) -> LearningModule:
    response = await client.post(
        "/learning_modules",
        params={"select": _MODULE_SELECT},
        json={
            "title": payload.title,
            "description": payload.description,
            "is_published": payload.is_published,
        },
        prefer="return=representation",
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list) or not rows or not isinstance(rows[0], dict):
        raise UpstreamUnavailableError()
    return LearningModule.model_validate(rows[0])


async def admin_update_learning_module(
    client: PostgRESTClient,
    module_id: UUID,
    payload: LearningModuleWrite,
) -> LearningModule:
    response = await client.patch(
        "/learning_modules",
        params={
            "id": f"eq.{module_id}",
            "select": _MODULE_SELECT,
        },
        json={
            "title": payload.title,
            "description": payload.description,
            "is_published": payload.is_published,
        },
        prefer="return=representation",
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()
    if not rows or not isinstance(rows[0], dict):
        raise NotFoundError("Learning module not found")
    return LearningModule.model_validate(rows[0])


async def admin_archive_learning_module(
    client: PostgRESTClient,
    module_id: UUID,
) -> None:
    """Archive a learning module non-destructively by unpublishing it.

    Preserves historical learner progress and audit logs while firing the
    existing `learning_modules_admin_audit` trigger.
    """
    response = await client.patch(
        "/learning_modules",
        params={
            "id": f"eq.{module_id}",
            "select": "id",
        },
        json={"is_published": False},
        prefer="return=representation",
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()
    if not rows:
        raise NotFoundError("Learning module not found")


async def _fetch_mappings_for_lessons(
    client: PostgRESTClient,
    lesson_ids: list[UUID],
) -> dict[UUID, list[GuidanceContextMapping]]:
    grouped: dict[UUID, list[GuidanceContextMapping]] = {lid: [] for lid in lesson_ids}
    if not lesson_ids:
        return grouped

    params: dict[str, str] = {
        "select": _MAPPING_SELECT,
        "order": "context_type.asc,context_key.asc",
    }
    if len(lesson_ids) == 1:
        params["lesson_id"] = f"eq.{lesson_ids[0]}"
    else:
        params["lesson_id"] = f"in.({','.join(str(lid) for lid in lesson_ids)})"

    response = await client.get("/guidance_context_mappings", params=params)
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()

    for row in rows:
        if not isinstance(row, dict) or not row.get("lesson_id"):
            continue
        lid = UUID(str(row["lesson_id"]))
        if lid not in grouped:
            continue
        parsed = _parse_mapping_row(row)
        if parsed is not None:
            grouped[lid].append(parsed)
    return grouped


async def admin_list_lessons(
    client: PostgRESTClient,
    pagination: PaginationParams,
) -> list[LessonDetail]:
    response = await client.get(
        "/lessons",
        params={
            "select": _LESSON_SELECT,
            "order": "module_id.asc,sequence_number.asc,id.asc",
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

    valid_rows = [row for row in rows if isinstance(row, dict)]
    lesson_ids = [UUID(str(row["id"])) for row in valid_rows]
    mappings_by_lesson = await _fetch_mappings_for_lessons(client, lesson_ids)
    return [
        _lesson_from_row(row, mappings_by_lesson.get(UUID(str(row["id"])), []))
        for row in valid_rows
    ]


async def _sync_lesson_context_mappings(
    client: PostgRESTClient,
    lesson_id: UUID,
    desired: list[GuidanceContextMappingWrite],
) -> list[GuidanceContextMapping]:
    existing_resp = await client.get(
        "/guidance_context_mappings",
        params={
            "lesson_id": f"eq.{lesson_id}",
            "select": _MAPPING_SELECT,
            "order": "context_type.asc,context_key.asc",
        },
    )
    try:
        existing_rows = existing_resp.json()
    finally:
        await existing_resp.aclose()
    if not isinstance(existing_rows, list):
        raise UpstreamUnavailableError()

    existing_by_pair: dict[tuple[str, str], str] = {}
    for row in existing_rows:
        if isinstance(row, dict) and row.get("id"):
            pair = (str(row["context_type"]), str(row["context_key"]))
            existing_by_pair[pair] = str(row["id"])

    desired_pairs: list[tuple[str, str]] = []
    seen: set[tuple[str, str]] = set()
    for item in desired:
        pair = (item.context_type, item.context_key)
        if pair not in seen:
            seen.add(pair)
            desired_pairs.append(pair)
    desired_set = set(desired_pairs)

    for pair, mapping_id in existing_by_pair.items():
        if pair not in desired_set:
            del_resp = await client.delete(
                "/guidance_context_mappings",
                params={"id": f"eq.{mapping_id}", "select": "id"},
                prefer="return=representation",
            )
            await del_resp.aclose()

    for context_type, context_key in desired_pairs:
        if (context_type, context_key) not in existing_by_pair:
            ins_resp = await client.post(
                "/guidance_context_mappings",
                params={"select": _MAPPING_SELECT},
                json={
                    "lesson_id": str(lesson_id),
                    "context_type": context_type,
                    "context_key": context_key,
                },
                prefer="return=representation",
            )
            await ins_resp.aclose()

    refreshed = await _fetch_mappings_for_lessons(client, [lesson_id])
    return refreshed.get(lesson_id, [])


async def admin_create_lesson(
    client: PostgRESTClient,
    payload: LessonWrite,
) -> LessonDetail:
    if not await admin_module_exists(client, payload.module_id):
        raise DomainValidationError("Referenced learning module does not exist")

    response = await client.post(
        "/lessons",
        params={"select": _LESSON_SELECT},
        json={
            "module_id": str(payload.module_id),
            "title": payload.title,
            "content": payload.content,
            "sequence_number": payload.sequence_number,
            "action_target": payload.action_target,
        },
        prefer="return=representation",
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list) or not rows or not isinstance(rows[0], dict):
        raise UpstreamUnavailableError()

    row = rows[0]
    lesson_id = UUID(str(row["id"]))
    mappings: list[GuidanceContextMapping] = []
    if payload.context_mappings:
        mappings = await _sync_lesson_context_mappings(
            client, lesson_id, payload.context_mappings
        )
    return _lesson_from_row(row, mappings)


async def admin_update_lesson(
    client: PostgRESTClient,
    lesson_id: UUID,
    payload: LessonWrite,
) -> LessonDetail:
    if not await admin_module_exists(client, payload.module_id):
        raise DomainValidationError("Referenced learning module does not exist")

    response = await client.patch(
        "/lessons",
        params={
            "id": f"eq.{lesson_id}",
            "select": _LESSON_SELECT,
        },
        json={
            "module_id": str(payload.module_id),
            "title": payload.title,
            "content": payload.content,
            "sequence_number": payload.sequence_number,
            "action_target": payload.action_target,
        },
        prefer="return=representation",
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()
    if not rows or not isinstance(rows[0], dict):
        raise NotFoundError("Lesson not found")

    if payload.context_mappings is not None:
        mappings = await _sync_lesson_context_mappings(
            client, lesson_id, payload.context_mappings
        )
    else:
        mappings = (await _fetch_mappings_for_lessons(client, [lesson_id])).get(
            lesson_id, []
        )
    return _lesson_from_row(rows[0], mappings)


async def admin_archive_lesson(
    client: PostgRESTClient,
    lesson_id: UUID,
) -> None:
    try:
        response = await client.delete(
            "/lessons",
            params={
                "id": f"eq.{lesson_id}",
                "select": "id",
            },
            prefer="return=representation",
        )
    except DomainValidationError:
        raise ConflictError(
            "Lesson cannot be archived because learner progress references it; unpublish its module instead"
        ) from None
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()
    if not rows:
        raise NotFoundError("Lesson not found")


async def admin_list_audit_logs(
    client: PostgRESTClient,
    pagination: PaginationParams,
) -> list[AdminAuditLog]:
    response = await client.get(
        "/admin_audit_logs",
        params={
            "select": _AUDIT_SELECT,
            "order": "created_at.desc,id.desc",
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
    return [AdminAuditLog.model_validate(row) for row in rows if isinstance(row, dict)]


async def admin_list_all_behavior_rules(
    client: PostgRESTClient,
) -> list[AdminBehaviorRule]:
    """Return ALL behavior rules (active and inactive) for trusted admins (WS-4 read-only)."""
    response = await client.get(
        "/behavior_rules",
        params={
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
    return [AdminBehaviorRule.from_db_row(row) for row in rows if isinstance(row, dict)]


async def admin_get_behavior_rule_by_key(
    client: PostgRESTClient,
    rule_key: str,
) -> AdminBehaviorRule:
    cleaned_key = rule_key.strip()
    if not cleaned_key:
        raise NotFoundError("Behavior rule not found")
    response = await client.get(
        "/behavior_rules",
        params={
            "rule_key": f"eq.{cleaned_key}",
            "select": _RULE_SELECT,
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
        raise NotFoundError("Behavior rule not found")
    return AdminBehaviorRule.from_db_row(rows[0])


async def admin_update_behavior_rule(
    client: PostgRESTClient,
    rule_key: str,
    payload: BehaviorRuleUpdate,
) -> AdminBehaviorRule:
    """Execute concurrency-safe, caller-scoped PostgreSQL RPC `admin_update_behavior_rule`."""
    rpc_payload: dict[str, Any] = {
        "p_rule_key": rule_key,
        "p_expected_version": payload.expected_version,
        "p_parameters": payload.parameters,
        "p_is_active": payload.is_active,
    }
    response = await client.rpc("admin_update_behavior_rule", payload=rpc_payload)
    try:
        row = response.json()
    finally:
        await response.aclose()
    if isinstance(row, list) and row and isinstance(row[0], dict):
        return AdminBehaviorRule.from_db_row(row[0])
    if isinstance(row, dict) and "rule_key" in row:
        return AdminBehaviorRule.from_db_row(row)
    raise UpstreamUnavailableError()


def _strict_int_field(mapping: dict[str, Any], key: str, *, minimum: int = 0) -> int:
    raw = mapping.get(key)
    if isinstance(raw, bool) or not isinstance(raw, int) or raw < minimum:
        raise UpstreamUnavailableError()
    return raw


async def admin_get_dashboard_analytics(
    client: PostgRESTClient,
    *,
    endpoint: AdminAnalyticsEndpoint,
    window: AdminTimeWindow,
    correlation_id: UUID,
) -> AdminAnalyticsResult:
    """Execute privacy-hardened SECURITY DEFINER analytics RPC fail-closed.

    Rate limiting (20 req / 60s per verified admin & endpoint) and immutable
    access auditing (ALLOWED / RATE_LIMITED) are enforced atomically in
    PostgreSQL before any aggregate data is computed or returned.
    """
    rpc_name = (
        "admin_get_dashboard_overview"
        if endpoint == "overview"
        else "admin_get_dashboard_learning"
    )
    response = await client.rpc(
        rpc_name,
        payload={
            "p_window": window,
            "p_correlation_id": str(correlation_id),
        },
    )
    try:
        payload = response.json()
    finally:
        await response.aclose()

    if not isinstance(payload, dict):
        raise UpstreamUnavailableError()

    allowed = payload.get("allowed")
    rate_limit = payload.get("rate_limit")
    if not isinstance(allowed, bool) or not isinstance(rate_limit, dict):
        raise UpstreamUnavailableError()

    limit = _strict_int_field(rate_limit, "limit", minimum=1)
    remaining = _strict_int_field(rate_limit, "remaining", minimum=0)
    retry_after = _strict_int_field(rate_limit, "retry_after_seconds", minimum=1)
    reset_epoch = _strict_int_field(rate_limit, "reset_epoch", minimum=1)

    raw_corr = payload.get("correlation_id")
    try:
        resolved_corr = UUID(str(raw_corr)) if raw_corr else correlation_id
    except ValueError as exc:
        raise UpstreamUnavailableError() from exc

    headers = {
        "X-RateLimit-Limit": str(limit),
        "X-RateLimit-Remaining": str(remaining),
        "X-RateLimit-Reset": str(reset_epoch),
        "X-Correlation-Id": str(resolved_corr),
    }

    if not allowed:
        raise TooManyRequestsError(
            headers={
                **headers,
                "Retry-After": str(retry_after),
            }
        )

    raw_data = payload.get("data")
    raw_meta = payload.get("meta")
    if not isinstance(raw_data, list) or not isinstance(raw_meta, dict):
        raise UpstreamUnavailableError()

    try:
        items = [AdminAggregate.model_validate(item) for item in raw_data]
        meta = AdminAggregateMeta.model_validate(raw_meta)
    except Exception as exc:
        raise UpstreamUnavailableError() from exc

    return AdminAnalyticsResult(
        data=items,
        meta=meta,
        rate_limit_headers=headers,
        correlation_id=resolved_corr,
    )
