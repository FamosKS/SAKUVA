from fastapi import APIRouter, Depends, status

from app.api.deps import (
    get_pagination_params,
    get_postgrest_client,
    require_student_principal,
)
from app.core.auth import Principal
from app.core.postgrest import PostgRESTClient
from app.schemas.pagination import PaginationParams
from app.schemas.profile import ConsentCreate, ConsentEnvelope, ConsentListEnvelope
from app.services.profile import list_caller_consents, record_caller_consent

router = APIRouter(
    tags=["Profile and consent"],
    dependencies=[Depends(require_student_principal)],
)


@router.get("/consents", response_model=ConsentListEnvelope)
async def list_consents(
    pagination: PaginationParams = Depends(get_pagination_params),
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> ConsentListEnvelope:
    consents = await list_caller_consents(client, principal.user_id, pagination)
    return ConsentListEnvelope(
        message="Consent records retrieved",
        data=consents,
    )


@router.post(
    "/consents",
    response_model=ConsentEnvelope,
    status_code=status.HTTP_201_CREATED,
)
async def create_consent(
    payload: ConsentCreate,
    principal: Principal = Depends(require_student_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> ConsentEnvelope:
    record = await record_caller_consent(client, principal.user_id, payload)
    return ConsentEnvelope(
        message="Consent recorded",
        data=record,
    )
