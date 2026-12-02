from __future__ import annotations

from uuid import UUID, uuid4

from fastapi import APIRouter, Depends, Query, Request, Response, status

from app.api.deps import get_pagination_params, get_postgrest_client, get_principal
from app.core.auth import Principal
from app.core.errors import ForbiddenError
from app.core.postgrest import PostgRESTClient
from app.schemas.admin import (
    AdminAggregateListEnvelope,
    AdminAuditLogListEnvelope,
    AdminTimeWindow,
    BehaviorRuleEnvelope,
    BehaviorRuleListEnvelope,
    BehaviorRuleUpdate,
    LearningModuleEnvelope,
    LearningModuleWrite,
    LessonEnvelope,
    LessonListEnvelope,
    LessonWrite,
)
from app.schemas.learning import LearningModuleListEnvelope
from app.schemas.pagination import PaginationParams
from app.services.admin import (
    archive_admin_lesson,
    archive_admin_module,
    create_admin_lesson,
    create_admin_module,
    get_admin_behavior_rule_readonly,
    get_admin_dashboard_learning,
    get_admin_dashboard_overview,
    list_admin_audit_logs_for_admin,
    list_admin_behavior_rules_readonly,
    list_admin_lessons,
    list_admin_modules,
    update_admin_behavior_rule,
    update_admin_lesson,
    update_admin_module,
)

router = APIRouter(tags=["Admin"])


def require_admin_principal(
    principal: Principal = Depends(get_principal),
) -> Principal:
    """Enforce trusted `app_metadata.role == 'admin'` authorization."""
    if principal.role.strip().lower() != "admin":
        raise ForbiddenError("Trusted admin role required")
    return principal


# ---------------------------------------------------------------------------
# WS-3 / F5-02: Admin Guidance CMS (Non-Quiz)
# ---------------------------------------------------------------------------


@router.get("/admin/learning/modules", response_model=LearningModuleListEnvelope)
async def admin_list_learning_modules_endpoint(
    pagination: PaginationParams = Depends(get_pagination_params),
    _: Principal = Depends(require_admin_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> LearningModuleListEnvelope:
    modules = await list_admin_modules(client, pagination)
    return LearningModuleListEnvelope(
        message="Learning modules retrieved",
        data=modules,
    )


@router.post(
    "/admin/learning/modules",
    response_model=LearningModuleEnvelope,
    status_code=status.HTTP_201_CREATED,
)
async def admin_create_learning_module_endpoint(
    payload: LearningModuleWrite,
    _: Principal = Depends(require_admin_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> LearningModuleEnvelope:
    module = await create_admin_module(client, payload)
    return LearningModuleEnvelope(
        message="Learning module created",
        data=module,
    )


@router.put(
    "/admin/learning/modules/{module_id}",
    response_model=LearningModuleEnvelope,
)
async def admin_update_learning_module_endpoint(
    module_id: UUID,
    payload: LearningModuleWrite,
    _: Principal = Depends(require_admin_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> LearningModuleEnvelope:
    module = await update_admin_module(client, module_id, payload)
    return LearningModuleEnvelope(
        message="Learning module updated",
        data=module,
    )


@router.delete(
    "/admin/learning/modules/{module_id}",
    status_code=status.HTTP_204_NO_CONTENT,
)
async def admin_archive_learning_module_endpoint(
    module_id: UUID,
    _: Principal = Depends(require_admin_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> Response:
    await archive_admin_module(client, module_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.get("/admin/learning/lessons", response_model=LessonListEnvelope)
async def admin_list_lessons_endpoint(
    pagination: PaginationParams = Depends(get_pagination_params),
    _: Principal = Depends(require_admin_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> LessonListEnvelope:
    lessons = await list_admin_lessons(client, pagination)
    return LessonListEnvelope(
        message="Lessons retrieved",
        data=lessons,
    )


@router.post(
    "/admin/learning/lessons",
    response_model=LessonEnvelope,
    status_code=status.HTTP_201_CREATED,
)
async def admin_create_lesson_endpoint(
    payload: LessonWrite,
    _: Principal = Depends(require_admin_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> LessonEnvelope:
    lesson = await create_admin_lesson(client, payload)
    return LessonEnvelope(
        message="Lesson created",
        data=lesson,
    )


@router.put("/admin/learning/lessons/{lesson_id}", response_model=LessonEnvelope)
async def admin_update_lesson_endpoint(
    lesson_id: UUID,
    payload: LessonWrite,
    _: Principal = Depends(require_admin_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> LessonEnvelope:
    lesson = await update_admin_lesson(client, lesson_id, payload)
    return LessonEnvelope(
        message="Lesson updated",
        data=lesson,
    )


@router.delete(
    "/admin/learning/lessons/{lesson_id}",
    status_code=status.HTTP_204_NO_CONTENT,
)
async def admin_archive_lesson_endpoint(
    lesson_id: UUID,
    _: Principal = Depends(require_admin_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> Response:
    await archive_admin_lesson(client, lesson_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


# ---------------------------------------------------------------------------
# WS-3 / F5-02: Immutable Admin Audit Viewer (Read-Only)
# ---------------------------------------------------------------------------


@router.get("/admin/audit-logs", response_model=AdminAuditLogListEnvelope)
async def admin_list_audit_logs_endpoint(
    pagination: PaginationParams = Depends(get_pagination_params),
    _: Principal = Depends(require_admin_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> AdminAuditLogListEnvelope:
    logs = await list_admin_audit_logs_for_admin(client, pagination)
    return AdminAuditLogListEnvelope(
        message="Admin audit logs retrieved",
        data=logs,
    )


# ---------------------------------------------------------------------------
# WS-4 & WS-5: Behavior Rules Viewer & Concurrency-Safe Governance (P5-D06)
# ---------------------------------------------------------------------------


@router.get("/admin/behavior-rules", response_model=BehaviorRuleListEnvelope)
async def admin_list_behavior_rules_endpoint(
    _: Principal = Depends(require_admin_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> BehaviorRuleListEnvelope:
    rules = await list_admin_behavior_rules_readonly(client)
    return BehaviorRuleListEnvelope(
        message="Behavior rules retrieved",
        data=rules,
    )


@router.get("/admin/behavior-rules/{key}", response_model=BehaviorRuleEnvelope)
async def admin_get_behavior_rule_endpoint(
    key: str,
    _: Principal = Depends(require_admin_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> BehaviorRuleEnvelope:
    rule = await get_admin_behavior_rule_readonly(client, key)
    return BehaviorRuleEnvelope(
        message="Behavior rule retrieved",
        data=rule,
    )


@router.patch("/admin/behavior-rules/{key}", response_model=BehaviorRuleEnvelope)
async def admin_update_behavior_rule_endpoint(
    key: str,
    payload: BehaviorRuleUpdate,
    _: Principal = Depends(require_admin_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> BehaviorRuleEnvelope:
    rule = await update_admin_behavior_rule(client, key, payload)
    return BehaviorRuleEnvelope(
        message="Behavior rule updated",
        data=rule,
    )


# ---------------------------------------------------------------------------
# WS-6 / F5-03: Privacy-Hardened Admin Aggregate Analytics (C-02 / P5-D05)
# ---------------------------------------------------------------------------


def _parse_correlation_id_header(request: Request) -> UUID:
    raw = request.headers.get("X-Correlation-Id", "").strip()
    if raw:
        try:
            return UUID(raw)
        except ValueError:
            pass
    return uuid4()


@router.get("/admin/dashboard/overview", response_model=AdminAggregateListEnvelope)
async def admin_dashboard_overview_endpoint(
    request: Request,
    response: Response,
    window: AdminTimeWindow = Query(default="LAST_30_DAYS"),
    _: Principal = Depends(require_admin_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> AdminAggregateListEnvelope:
    result = await get_admin_dashboard_overview(
        client,
        window=window,
        correlation_id=_parse_correlation_id_header(request),
    )
    for header_name, header_val in result.rate_limit_headers.items():
        response.headers[header_name] = header_val
    return AdminAggregateListEnvelope(
        message="Aggregate overview retrieved",
        data=result.data,
        meta=result.meta,
    )


@router.get("/admin/dashboard/learning", response_model=AdminAggregateListEnvelope)
async def admin_dashboard_learning_endpoint(
    request: Request,
    response: Response,
    window: AdminTimeWindow = Query(default="LAST_30_DAYS"),
    _: Principal = Depends(require_admin_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> AdminAggregateListEnvelope:
    result = await get_admin_dashboard_learning(
        client,
        window=window,
        correlation_id=_parse_correlation_id_header(request),
    )
    for header_name, header_val in result.rate_limit_headers.items():
        response.headers[header_name] = header_val
    return AdminAggregateListEnvelope(
        message="Aggregate capability and guidance analytics retrieved",
        data=result.data,
        meta=result.meta,
    )
