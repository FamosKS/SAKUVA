from __future__ import annotations

from uuid import UUID

from fastapi import APIRouter, Body, Depends, Query

from app.api.deps import (
    get_pagination_params,
    get_postgrest_client,
    require_student_principal,
)
from app.core.auth import Principal
from app.core.postgrest import PostgRESTClient
from app.schemas.learning import (
    ContextualGuidanceListEnvelope,
    LearningModuleListEnvelope,
    LearningProgressEnvelope,
    LearningProgressListEnvelope,
    LearningProgressWrite,
    LessonDetailEnvelope,
    ModuleLessonListEnvelope,
)
from app.schemas.pagination import PaginationParams
from app.services.learning import (
    get_contextual_guidance_for_caller,
    get_lesson_detail_for_caller,
    list_learning_modules_for_caller,
    list_module_lessons_for_caller,
    list_progress_for_caller,
    record_lesson_progress_for_caller,
)

router = APIRouter(
    tags=["Learning"],
    dependencies=[Depends(require_student_principal)],
)


@router.get("/learning/modules", response_model=LearningModuleListEnvelope)
async def list_learning_modules(
    pagination: PaginationParams = Depends(get_pagination_params),
    _: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> LearningModuleListEnvelope:
    modules = await list_learning_modules_for_caller(client, pagination)
    return LearningModuleListEnvelope(
        message="Learning modules retrieved",
        data=modules,
    )


@router.get(
    "/learning/modules/{module_id}/lessons",
    response_model=ModuleLessonListEnvelope,
)
async def list_learning_module_lessons(
    module_id: UUID,
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> ModuleLessonListEnvelope:
    lessons = await list_module_lessons_for_caller(client, principal.user_id, module_id)
    return ModuleLessonListEnvelope(
        message="Module lessons retrieved",
        data=lessons,
    )


@router.get("/learning/contextual", response_model=ContextualGuidanceListEnvelope)
async def get_contextual_learning(
    period_id: UUID | None = Query(default=None),
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> ContextualGuidanceListEnvelope:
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
    _: Principal = Depends(require_student_principal),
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
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> LearningProgressEnvelope:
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
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> LearningProgressListEnvelope:
    progress = await list_progress_for_caller(
        client,
        principal.user_id,
        pagination,
    )
    return LearningProgressListEnvelope(
        message="Learning progress retrieved",
        data=progress,
    )
