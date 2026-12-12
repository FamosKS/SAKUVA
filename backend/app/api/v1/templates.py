from uuid import UUID

from fastapi import APIRouter, Depends, Response, status

from app.api.deps import (
    get_pagination_params,
    get_postgrest_client,
    require_student_principal,
)
from app.core.auth import Principal
from app.core.postgrest import PostgRESTClient
from app.schemas.pagination import PaginationParams
from app.schemas.templates import (
    TemplateCreate,
    TemplateEnvelope,
    TemplateListEnvelope,
    TemplateUpdate,
)
from app.services.templates import (
    create_caller_template,
    delete_caller_template,
    list_caller_template_suggestions,
    list_caller_templates,
    update_caller_template,
)

router = APIRouter(
    tags=["Transactions"],
    dependencies=[Depends(require_student_principal)],
)


@router.get("/transaction-templates", response_model=TemplateListEnvelope)
async def list_transaction_templates(
    pagination: PaginationParams = Depends(get_pagination_params),
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> TemplateListEnvelope:
    templates = await list_caller_templates(client, principal.user_id, pagination)
    return TemplateListEnvelope(
        message="Transaction templates retrieved",
        data=templates,
    )


@router.get("/transaction-templates/suggestions", response_model=TemplateListEnvelope)
async def suggest_transaction_templates(
    pagination: PaginationParams = Depends(get_pagination_params),
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> TemplateListEnvelope:
    suggestions = await list_caller_template_suggestions(client, principal.user_id, pagination)
    return TemplateListEnvelope(
        message="Transaction template suggestions retrieved",
        data=suggestions,
    )


@router.post(
    "/transaction-templates",
    response_model=TemplateEnvelope,
    status_code=status.HTTP_201_CREATED,
)
async def create_transaction_template(
    payload: TemplateCreate,
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> TemplateEnvelope:
    template = await create_caller_template(client, principal.user_id, payload)
    return TemplateEnvelope(
        message="Transaction template created",
        data=template,
    )


@router.patch("/transaction-templates/{template_id}", response_model=TemplateEnvelope)
async def update_transaction_template(
    template_id: UUID,
    payload: TemplateUpdate,
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> TemplateEnvelope:
    template = await update_caller_template(client, principal.user_id, template_id, payload)
    return TemplateEnvelope(
        message="Transaction template updated",
        data=template,
    )


@router.delete(
    "/transaction-templates/{template_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    response_class=Response,
)
async def delete_transaction_template(
    template_id: UUID,
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> Response:
    await delete_caller_template(client, principal.user_id, template_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
