from uuid import UUID

from fastapi import APIRouter, Depends, Response, status

from app.api.deps import (
    get_pagination_params,
    get_postgrest_client,
    require_student_principal,
)
from app.core.auth import Principal
from app.core.postgrest import PostgRESTClient
from app.schemas.categories import (
    CategoryCreate,
    CategoryEnvelope,
    CategoryListEnvelope,
    CategoryUpdate,
)
from app.schemas.pagination import PaginationParams
from app.services.categories import (
    create_caller_category,
    deactivate_caller_category,
    list_caller_categories,
    update_caller_category,
)

router = APIRouter(
    tags=["Periods and categories"],
    dependencies=[Depends(require_student_principal)],
)


@router.get("/categories", response_model=CategoryListEnvelope)
async def list_categories(
    pagination: PaginationParams = Depends(get_pagination_params),
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> CategoryListEnvelope:
    categories = await list_caller_categories(client, principal.user_id, pagination)
    return CategoryListEnvelope(
        message="Categories retrieved",
        data=categories,
    )


@router.post(
    "/categories",
    response_model=CategoryEnvelope,
    status_code=status.HTTP_201_CREATED,
)
async def create_category(
    payload: CategoryCreate,
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> CategoryEnvelope:
    category = await create_caller_category(client, principal.user_id, payload)
    return CategoryEnvelope(
        message="Category created",
        data=category,
    )


@router.put("/categories/{category_id}", response_model=CategoryEnvelope)
async def update_category(
    category_id: UUID,
    payload: CategoryUpdate,
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> CategoryEnvelope:
    category = await update_caller_category(client, principal.user_id, category_id, payload)
    return CategoryEnvelope(
        message="Category updated",
        data=category,
    )


@router.delete(
    "/categories/{category_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    response_class=Response,
)
async def delete_category(
    category_id: UUID,
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> Response:
    await deactivate_caller_category(client, principal.user_id, category_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
