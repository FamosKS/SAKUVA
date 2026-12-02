from __future__ import annotations

from uuid import UUID

from fastapi import APIRouter, Body, Depends, Query

from app.api.deps import get_pagination_params, get_postgrest_client, get_principal
from app.core.auth import Principal
from app.core.errors import ForbiddenError
from app.core.postgrest import PostgRESTClient
from app.schemas.learning import (
    ContextualGuidanceListEnvelope,
    LearningModuleListEnvelope,
    LearningProgressEnvelope,
    LearningProgressListEnvelope,
    LearningProgressWrite,
    LessonDetailEnvelope,
)
from app.schemas.pagination import PaginationParams
from app.services.learning import (
    get_contextual_guidance_for_caller,
    get_lesson_detail_for_caller,
    list_learning_modules_for_caller,
    list_progress_for_caller,
    record_lesson_progress_for_caller,
)

router = APIRouter(tags=["Learning"])


def _require_non_admin(principal: Principal) -> None:
    if principal.role.strip().lower() == "admin":
        raise ForbiddenError(
            "Admin accounts cannot access personal learning progress or contextual endpoints"
        )


@router.get("/learning/modules", response_model=LearningModuleListEnvelope)
async def list_learning_modules(
    pagination: PaginationParams = Depends(get_pagination_params),
    _: Principal = Depends(get_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> LearningModuleListEnvelope:
    modules = await list_learning_modules_for_caller(client, pagination)
    return LearningModuleListEnvelope(
        message="Learning modules retrieved",
        data=modules,
    )


@router.get("/learning/contextual", response_model=ContextualGuidanceListEnvelope)
async def get_contextual_learning(
    period_id: UUID | None = Query(default=None),
    principal: Principal = Depends(get_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> ContextualGuidanceListEnvelope:
    _require_non_admin(principal)
    items = await get_contextual_guidance_for_caller(
        client,
        principal.user_id,
        period_id=period_id,
    )
    return ContextualGuidanceListEnvelope(
        message="Contextual guidance retrieved",
        data=items,
    )


@router.get("/learning/lessons/{lesson_id}", response_model=LessonDetailEnvelope)
async def get_learning_lesson(
    lesson_id: UUID,
    _: Principal = Depends(get_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> LessonDetailEnvelope:
    lesson = await get_lesson_detail_for_caller(client, lesson_id)
    return LessonDetailEnvelope(
        message="Lesson retrieved",
        data=lesson,
    )


@router.post(
    "/learning/lessons/{lesson_id}/complete",
    response_model=LearningProgressEnvelope,
)
async def complete_learning_lesson(
    lesson_id: UUID,
    payload: LearningProgressWrite | None = Body(default=None),
    principal: Principal = Depends(get_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> LearningProgressEnvelope:
    _require_non_admin(principal)
    effective_payload = payload if payload is not None else LearningProgressWrite()
    progress = await record_lesson_progress_for_caller(
        client,
        principal.user_id,
        lesson_id,
        effective_payload,
    )
    return LearningProgressEnvelope(
        message="Learning progress recorded",
        data=progress,
    )


@router.get("/learning/progress", response_model=LearningProgressListEnvelope)
async def get_learning_progress(
    pagination: PaginationParams = Depends(get_pagination_params),
    principal: Principal = Depends(get_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> LearningProgressListEnvelope:
    _require_non_admin(principal)
    progress = await list_progress_for_caller(
        client,
        principal.user_id,
        pagination,
    )
    return LearningProgressListEnvelope(
        message="Learning progress retrieved",
        data=progress,
    )
