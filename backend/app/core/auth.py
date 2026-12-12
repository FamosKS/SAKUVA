from __future__ import annotations

from dataclasses import dataclass
from typing import Any
from uuid import UUID

import httpx
import jwt
from fastapi import HTTPException, status

from app.core.config import Settings
from app.core.errors import UpstreamUnavailableError

STUDENT_ROLE = "user"
ADMIN_ROLE = "admin"
ALLOWED_ROLES: frozenset[str] = frozenset({STUDENT_ROLE, ADMIN_ROLE})
JWT_CLOCK_SKEW_LEEWAY_SECONDS = 30
_JWKS_TIMEOUT = httpx.Timeout(10.0, connect=5.0)


@dataclass(frozen=True)
class Principal:
    user_id: UUID
    role: str
    access_token: str


class JWTVerifier:
    def __init__(self, settings: Settings) -> None:
        self._settings = settings
        self._jwks: dict[str, dict[str, Any]] | None = None

    async def verify(self, token: str) -> Principal:
        try:
            header = jwt.get_unverified_header(token)
        except jwt.PyJWTError:
            raise self._unauthorized() from None
        algorithm = header.get("alg")
        kid = header.get("kid")
        if not isinstance(algorithm, str) or algorithm not in self._settings.allowed_jwt_algorithms:
            raise self._unauthorized()
        if not isinstance(kid, str):
            raise self._unauthorized()

        key_data = await self._find_key(kid)
        if not self._compatible_key(algorithm, key_data.get("kty")):
            raise self._unauthorized()
        key = jwt.PyJWK.from_dict(key_data)
        if not self._compatible_key(algorithm, key.key_type):
            raise self._unauthorized()

        try:
            claims = jwt.decode(
                token,
                key.key,
                algorithms=list(self._settings.allowed_jwt_algorithms),
                audience=self._settings.supabase_audience,
                issuer=self._settings.supabase_issuer,
                leeway=JWT_CLOCK_SKEW_LEEWAY_SECONDS,
                options={"require": ["exp", "sub"]},
            )
            user_id = UUID(claims["sub"])
        except (jwt.PyJWTError, ValueError, TypeError, KeyError):
            raise self._unauthorized() from None

        if "app_metadata" not in claims:
            resolved_role = STUDENT_ROLE
        else:
            metadata = claims["app_metadata"]
            if not isinstance(metadata, dict):
                raise self._unauthorized()
            if "role" not in metadata:
                resolved_role = STUDENT_ROLE
            else:
                raw_role = metadata["role"]
                if not isinstance(raw_role, str):
                    raise self._unauthorized()
                normalized_role = raw_role.strip().lower()
                if not normalized_role:
                    raise self._unauthorized()
                resolved_role = normalized_role

        return Principal(
            user_id=user_id,
            role=resolved_role,
            access_token=token,
        )

    async def _find_key(self, kid: str) -> dict[str, Any]:
        for refresh in (False, True):
            if self._jwks is None or refresh:
                self._jwks = await self._fetch_jwks()
            key = self._jwks.get(kid)
            if key is not None:
                return key
        raise self._unauthorized()

    async def _fetch_jwks(self) -> dict[str, dict[str, Any]]:
        try:
            async with httpx.AsyncClient(timeout=_JWKS_TIMEOUT) as client:
                response = await client.get(self._settings.supabase_jwks_url)
                response.raise_for_status()
                keys = response.json()["keys"]
                return {item["kid"]: item for item in keys if isinstance(item, dict)}
        except (httpx.HTTPError, KeyError, TypeError, ValueError):
            raise UpstreamUnavailableError(
                "Authentication service temporarily unavailable"
            ) from None

    @staticmethod
    def _compatible_key(algorithm: str, key_type: str | None) -> bool:
        return (
            (algorithm.startswith(("RS", "PS")) and key_type == "RSA")
            or (algorithm.startswith("ES") and key_type == "EC")
            or (algorithm == "EdDSA" and key_type == "OKP")
        )

    @staticmethod
    def _unauthorized() -> HTTPException:
        return HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid authentication credentials",
            headers={"WWW-Authenticate": "Bearer"},
        )
