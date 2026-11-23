from collections.abc import AsyncIterator

from fastapi import APIRouter, Depends, Request
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

from app.core.auth import JWTVerifier, Principal
from app.core.config import Settings
from app.core.postgrest import PostgRESTClient
from app.repositories.profiles import get_profile
from app.schemas.common import IdentityEnvelope
from app.services.identity import compose_identity

router = APIRouter()
bearer = HTTPBearer(auto_error=False)


def get_settings() -> Settings:
    return Settings()


def get_verifier(request: Request, settings: Settings = Depends(get_settings)) -> JWTVerifier:
    verifier = getattr(request.app.state, "jwt_verifier", None)
    if verifier is None:
        verifier = JWTVerifier(settings)
    return verifier


async def get_principal(
    credentials: HTTPAuthorizationCredentials | None = Depends(bearer),
    verifier: JWTVerifier = Depends(get_verifier),
) -> Principal:
    if credentials is None or credentials.scheme.lower() != "bearer":
        raise JWTVerifier._unauthorized()
    return await verifier.verify(credentials.credentials)


async def get_postgrest_client(
    principal: Principal = Depends(get_principal),
    settings: Settings = Depends(get_settings),
) -> AsyncIterator[PostgRESTClient]:
    async with PostgRESTClient(settings, principal.access_token) as client:
        yield client


@router.get("/me", response_model=IdentityEnvelope)
async def get_me(
    principal: Principal = Depends(get_principal),
    client: PostgRESTClient = Depends(get_postgrest_client),
) -> IdentityEnvelope:
    profile = await get_profile(client, principal.user_id)
    return IdentityEnvelope(
        message="Identity retrieved",
        data=compose_identity(principal, profile),
    )
