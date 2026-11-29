from __future__ import annotations

from uuid import UUID

from app.core.postgrest import PostgRESTClient
from app.repositories.templates import (
    create_template,
    delete_template,
    get_template,
    list_template_suggestions,
    list_templates,
    update_template,
)
from app.schemas.pagination import PaginationParams
from app.schemas.templates import Template, TemplateCreate, TemplateUpdate
from app.services.transactions import ensure_active_category


async def list_caller_templates(
    client: PostgRESTClient,
    user_id: UUID,
    pagination: PaginationParams,
) -> list[Template]:
    return await list_templates(client, user_id, pagination)


async def list_caller_template_suggestions(
    client: PostgRESTClient,
    user_id: UUID,
    pagination: PaginationParams,
) -> list[Template]:
    return await list_template_suggestions(client, user_id, pagination)


async def create_caller_template(
    client: PostgRESTClient,
    user_id: UUID,
    payload: TemplateCreate,
) -> Template:
    await ensure_active_category(client, user_id, payload.category_id, "EXPENSE")
    return await create_template(client, user_id, payload)


async def update_caller_template(
    client: PostgRESTClient,
    user_id: UUID,
    template_id: UUID,
    payload: TemplateUpdate,
) -> Template:
    existing = await get_template(client, user_id, template_id)
    updates = payload.model_dump(exclude_unset=True)
    if not updates:
        return existing

    if "category_id" in updates:
        await ensure_active_category(client, user_id, updates["category_id"], "EXPENSE")

    return await update_template(client, user_id, template_id, updates)


async def delete_caller_template(
    client: PostgRESTClient,
    user_id: UUID,
    template_id: UUID,
) -> None:
    await delete_template(client, user_id, template_id)
