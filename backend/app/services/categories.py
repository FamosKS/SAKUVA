from __future__ import annotations

from uuid import UUID

from app.core.errors import ForbiddenError, NotFoundError
from app.core.postgrest import PostgRESTClient
from app.repositories.categories import (
    create_category,
    deactivate_category,
    get_category_record,
    list_active_categories,
    update_category,
)
from app.schemas.categories import Category, CategoryCreate, CategoryUpdate
from app.schemas.pagination import PaginationParams


async def list_caller_categories(
    client: PostgRESTClient,
    user_id: UUID,
    pagination: PaginationParams,
) -> list[Category]:
    return await list_active_categories(client, user_id, pagination)


async def create_caller_category(
    client: PostgRESTClient,
    user_id: UUID,
    payload: CategoryCreate,
) -> Category:
    return await create_category(client, user_id, payload)


async def _ensure_mutable_owned_category(
    client: PostgRESTClient,
    user_id: UUID,
    category_id: UUID,
) -> Category:
    record = await get_category_record(client, category_id)
    if record is None:
        raise NotFoundError("Category not found")
    if record.owner_id is None:
        raise ForbiddenError("System categories cannot be modified")
    if record.owner_id != user_id:
        raise NotFoundError("Category not found")
    return record.category


async def update_caller_category(
    client: PostgRESTClient,
    user_id: UUID,
    category_id: UUID,
    payload: CategoryUpdate,
) -> Category:
    existing = await _ensure_mutable_owned_category(client, user_id, category_id)
    updates = payload.model_dump(exclude_unset=True)
    if not updates:
        return existing
    return await update_category(client, user_id, category_id, updates)


async def deactivate_caller_category(
    client: PostgRESTClient,
    user_id: UUID,
    category_id: UUID,
) -> Category:
    await _ensure_mutable_owned_category(client, user_id, category_id)
    return await deactivate_category(client, user_id, category_id)
