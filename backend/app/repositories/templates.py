from __future__ import annotations

from datetime import datetime
from typing import Any
from uuid import UUID

from app.core.errors import NotFoundError, UpstreamUnavailableError
from app.core.postgrest import PostgRESTClient
from app.schemas.pagination import PaginationParams
from app.schemas.templates import Template, TemplateCreate, normalize_template_name

_TEMPLATE_SELECT = "id,name,category_id,suggested_amount,last_used_at,use_count"


async def list_templates(
    client: PostgRESTClient,
    user_id: UUID,
    pagination: PaginationParams,
) -> list[Template]:
    response = await client.get(
        "/transaction_templates",
        params={
            "user_id": f"eq.{user_id}",
            "select": _TEMPLATE_SELECT,
            "order": "name.asc,id.asc",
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
    return [Template.model_validate(row) for row in rows]


async def list_template_suggestions(
    client: PostgRESTClient,
    user_id: UUID,
    pagination: PaginationParams,
) -> list[Template]:
    response = await client.get(
        "/transaction_templates",
        params={
            "user_id": f"eq.{user_id}",
            "select": _TEMPLATE_SELECT,
            "order": "use_count.desc,last_used_at.desc.nullslast,name.asc,id.asc",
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
    return [Template.model_validate(row) for row in rows]


async def get_template(
    client: PostgRESTClient,
    user_id: UUID,
    template_id: UUID,
) -> Template:
    response = await client.get(
        "/transaction_templates",
        params={
            "id": f"eq.{template_id}",
            "user_id": f"eq.{user_id}",
            "select": _TEMPLATE_SELECT,
        },
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list) or not rows:
        raise NotFoundError("Transaction template not found")
    return Template.model_validate(rows[0])


async def create_template(
    client: PostgRESTClient,
    user_id: UUID,
    payload: TemplateCreate,
) -> Template:
    body: dict[str, Any] = {
        "user_id": str(user_id),
        "name": payload.name,
        "normalized_name": normalize_template_name(payload.name),
        "category_id": str(payload.category_id),
        "use_count": 0,
    }
    if payload.suggested_amount is not None:
        body["suggested_amount"] = payload.suggested_amount

    response = await client.post(
        "/transaction_templates",
        params={"select": _TEMPLATE_SELECT},
        json=body,
        prefer="return=representation",
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list) or not rows:
        raise UpstreamUnavailableError()
    return Template.model_validate(rows[0])


async def update_template(
    client: PostgRESTClient,
    user_id: UUID,
    template_id: UUID,
    updates: dict[str, Any],
) -> Template:
    serialized: dict[str, Any] = {}
    for key, value in updates.items():
        if isinstance(value, UUID):
            serialized[key] = str(value)
        elif isinstance(value, datetime):
            serialized[key] = value.isoformat()
        else:
            serialized[key] = value
    if "name" in updates:
        serialized["normalized_name"] = normalize_template_name(updates["name"])

    response = await client.patch(
        "/transaction_templates",
        params={
            "id": f"eq.{template_id}",
            "user_id": f"eq.{user_id}",
            "select": _TEMPLATE_SELECT,
        },
        json=serialized,
        prefer="return=representation",
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list) or not rows:
        raise NotFoundError("Transaction template not found")
    return Template.model_validate(rows[0])


async def record_template_usage(
    client: PostgRESTClient,
    user_id: UUID,
    template: Template,
    *,
    used_at: datetime,
) -> Template:
    return await update_template(
        client,
        user_id,
        template.id,
        {
            "use_count": template.use_count + 1,
            "last_used_at": used_at,
        },
    )


async def delete_template(
    client: PostgRESTClient,
    user_id: UUID,
    template_id: UUID,
) -> None:
    response = await client.delete(
        "/transaction_templates",
        params={
            "id": f"eq.{template_id}",
            "user_id": f"eq.{user_id}",
            "select": "id",
        },
        prefer="return=representation",
    )
    try:
        rows = response.json()
    finally:
        await response.aclose()
    if not isinstance(rows, list) or not rows:
        raise NotFoundError("Transaction template not found")
