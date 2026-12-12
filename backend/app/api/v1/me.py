from fastapi import APIRouter, Depends

from app.api.deps import (
    bearer,
    get_postgrest_client,
    get_principal,
    get_settings,
    get_verifier,
    require_known_principal,
)
from app.core.auth import Principal
from app.core.postgrest import PostgRESTClient
from app.repositories.profiles import get_profile
from app.schemas.common import IdentityEnvelope
from app.services.identity import compose_identity

router = APIRouter()

__all__ = [
    "bearer",
    "get_postgrest_client",
    "get_principal",
    "get_settings",
    "get_verifier",
    "require_known_principal",
    "router",
]


@router.get("/me", response_model=IdentityEnvelope)
async def get_me(
    principal: Principal = Depends(require_known_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> IdentityEnvelope:
    profile = await get_profile(client, principal.user_id)
    return IdentityEnvelope(
        message="Identity retrieved",
        data=compose_identity(principal, profile),
    )
