from __future__ import annotations

from collections.abc import AsyncIterator

from fastapi import Depends, Query, Request
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

from app.core.auth import (
    ADMIN_ROLE,
    ALLOWED_ROLES,
    STUDENT_ROLE,
    JWTVerifier,
    Principal,
)
from app.core.config import Settings
from app.core.errors import ForbiddenError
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


def _normalize_principal_role(principal: Principal) -> str | None:
    if not isinstance(principal.role, str):
        return None
    normalized = principal.role.strip().lower()
    return normalized or None


def require_student_principal(
    principal: Principal = Depends(get_principal),
) -> Principal:
    """Enforce fail-closed student (`user`) role authorization."""
    if _normalize_principal_role(principal) != STUDENT_ROLE:
        raise ForbiddenError("Student role required")
    return principal


def require_admin_principal(
    principal: Principal = Depends(get_principal),
) -> Principal:
    """Enforce trusted `app_metadata.role == 'admin'` authorization."""
    if _normalize_principal_role(principal) != ADMIN_ROLE:
        raise ForbiddenError("Trusted admin role required")
    return principal


def require_known_principal(
    principal: Principal = Depends(get_principal),
) -> Principal:
    """Enforce fail-closed allowlist of recognized roles (`user` or `admin`)."""
    if _normalize_principal_role(principal) not in ALLOWED_ROLES:
        raise ForbiddenError("Recognized application role required")
    return principal


async def get_postgrest_client(
    request: Request,
    principal: Principal = Depends(get_principal),
    settings: Settings = Depends(get_settings),
) -> AsyncIterator[PostgRESTClient]:
    shared_http_client = getattr(
        request.app.state, "postgrest_http_client", None
    )
    if shared_http_client is not None:
        base_url_matches = (
            str(shared_http_client.base_url).rstrip("/")
            == settings.resolved_postgrest_url.rstrip("/")
        )
        apikey_matches = (
            shared_http_client.headers.get("apikey")
            == settings.supabase_publishable_key.get_secret_value()
        )
        if shared_http_client.is_closed or not base_url_matches or not apikey_matches:
            shared_http_client = None

    async with PostgRESTClient(
        settings,
        principal.access_token,
        shared_client=shared_http_client,
    ) as client:
        yield client


def get_pagination_params(
    page: int = Query(default=1, ge=1),
    page_size: int = Query(default=20, ge=1, le=100),
) -> PaginationParams:
    return PaginationParams(page=page, page_size=page_size)
