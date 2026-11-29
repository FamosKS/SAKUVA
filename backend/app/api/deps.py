from __future__ import annotations

from collections.abc import AsyncIterator

from fastapi import Depends, Query, Request
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

from app.core.auth import JWTVerifier, Principal
from app.core.config import Settings
from app.core.postgrest import PostgRESTClient
from app.schemas.pagination import PaginationParams

bearer = HTTPBearer(auto_error=False)


def get_settings() -> Settings:
    return Settings()


def get_verifier(
    request: Request,
    settings: Settings = Depends(get_settings),
) -> JWTVerifier:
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


def get_pagination_params(
    page: int = Query(default=1, ge=1),
    page_size: int = Query(default=20, ge=1, le=100),
) -> PaginationParams:
    return PaginationParams(page=page, page_size=page_size)
