from __future__ import annotations

from dataclasses import dataclass
from typing import Any
from uuid import UUID

from app.core.errors import NotFoundError, UpstreamUnavailableError
from app.core.postgrest import PostgRESTClient
from app.schemas.categories import Category, CategoryCreate
from app.schemas.pagination import PaginationParams

_CATEGORY_INTERNAL_SELECT = "id,user_id,name,transaction_type,is_active"


def _to_category(raw: dict[str, Any]) -> Category:
    return Category.model_validate(
        {
            "id": raw["id"],
            "name": raw["name"],
            "transaction_type": raw["transaction_type"],
            "is_active": raw["is_active"],
            "is_system": raw.get("user_id") is None,
        }
    )


@dataclass(frozen=True)
class CategoryRecordRow:
    category: Category
    owner_id: UUID | None


async def list_active_categories(
    client: PostgRESTClient,
    user_id: UUID,
    pagination: PaginationParams,
) -> list[Category]:
    response = await client.get(
        "/categories",
        params={
            "is_active": "eq.true",
            "or": f"(user_id.is.null,user_id.eq.{user_id})",
            "select": _CATEGORY_INTERNAL_SELECT,
            "order": "transaction_type.asc,name.asc,id.asc",
            "offset": str(pagination.offset),
            "limit": str(pagination.limit),
        },
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()
    return [_to_category(row) for row in rows]


async def get_category_record(
    client: PostgRESTClient,
    category_id: UUID,
) -> CategoryRecordRow | None:
    response = await client.get(
        "/categories",
        params={
            "id": f"eq.{category_id}",
            "select": _CATEGORY_INTERNAL_SELECT,
        },
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list):
        raise UpstreamUnavailableError()
    if not rows:
        return None
    raw = rows[0]
    raw_owner = raw.get("user_id")
    owner_id = UUID(str(raw_owner)) if raw_owner is not None else None
    category = _to_category(raw)
    return CategoryRecordRow(category=category, owner_id=owner_id)


async def create_category(
    client: PostgRESTClient,
    user_id: UUID,
    payload: CategoryCreate,
) -> Category:
    response = await client.post(
        "/categories",
        params={"select": _CATEGORY_INTERNAL_SELECT},
        json={
            "user_id": str(user_id),
            "name": payload.name,
            "transaction_type": payload.transaction_type,
            "is_active": True,
        },
        prefer="return=representation",
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list) or not rows:
        raise UpstreamUnavailableError()
    return _to_category(rows[0])


async def update_category(
    client: PostgRESTClient,
    user_id: UUID,
    category_id: UUID,
    updates: dict[str, Any],
) -> Category:
    response = await client.patch(
        "/categories",
        params={
            "id": f"eq.{category_id}",
            "user_id": f"eq.{user_id}",
            "select": _CATEGORY_INTERNAL_SELECT,
        },
        json=updates,
        prefer="return=representation",
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list) or not rows:
        raise NotFoundError("Category not found")
    return _to_category(rows[0])


async def deactivate_category(
    client: PostgRESTClient,
    user_id: UUID,
    category_id: UUID,
) -> Category:
    return await update_category(
        client,
        user_id,
        category_id,
        {"is_active": False},
    )
