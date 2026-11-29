from __future__ import annotations

import re
from typing import Any

import httpx

from app.core.config import Settings
from app.core.errors import DomainValidationError, UpstreamUnavailableError, map_postgrest_error

_RPC_NAME_RE = re.compile(r"^[A-Za-z_][A-Za-z0-9_]*$")
_RESERVED_HEADER_NAMES = frozenset({"authorization", "apikey"})


class PostgRESTClient:
    """Request-scoped PostgREST HTTPX gateway forwarding only the verified caller JWT."""

    def __init__(
        self,
        settings: Settings,
        access_token: str,
        transport: httpx.AsyncBaseTransport | None = None,
    ) -> None:
        self._client = httpx.AsyncClient(
            base_url=settings.resolved_postgrest_url,
            headers={
                "apikey": settings.supabase_publishable_key.get_secret_value(),
                "Authorization": f"Bearer {access_token}",
            },
            transport=transport,
        )

    async def __aenter__(self) -> "PostgRESTClient":
        return self

    async def __aexit__(self, exc_type: Any, exc: Any, traceback: Any) -> None:
        await self._client.aclose()

    def _build_headers(
        self,
        *,
        prefer: str | None = None,
        extra_headers: dict[str, str] | None = None,
    ) -> dict[str, str] | None:
        headers: dict[str, str] = {}
        if extra_headers:
            for key, value in extra_headers.items():
                if key.lower() in _RESERVED_HEADER_NAMES:
                    raise ValueError(f"Cannot override reserved auth header: {key}")
                headers[key] = value
        if prefer:
            headers["Prefer"] = prefer
        return headers or None

    async def _request(
        self,
        method: str,
        path: str,
        *,
        params: dict[str, str] | None = None,
        json: Any = None,
        prefer: str | None = None,
        extra_headers: dict[str, str] | None = None,
    ) -> httpx.Response:
        headers = self._build_headers(prefer=prefer, extra_headers=extra_headers)
        try:
            response = await self._client.request(
                method,
                path,
                params=params,
                json=json,
                headers=headers,
            )
        except httpx.HTTPError:
            raise UpstreamUnavailableError() from None

        if response.is_error:
            payload: Any = None
            try:
                payload = response.json()
            except ValueError:
                payload = None
            status_code = response.status_code
            await response.aclose()
            raise map_postgrest_error(status_code, payload)

        return response

    async def get(
        self,
        path: str,
        params: dict[str, str] | None = None,
        *,
        prefer: str | None = None,
        extra_headers: dict[str, str] | None = None,
    ) -> httpx.Response:
        return await self._request(
            "GET",
            path,
            params=params,
            prefer=prefer,
            extra_headers=extra_headers,
        )

    async def post(
        self,
        path: str,
        *,
        json: Any = None,
        params: dict[str, str] | None = None,
        prefer: str | None = "return=representation",
        extra_headers: dict[str, str] | None = None,
    ) -> httpx.Response:
        return await self._request(
            "POST",
            path,
            params=params,
            json=json,
            prefer=prefer,
            extra_headers=extra_headers,
        )

    async def patch(
        self,
        path: str,
        *,
        json: Any = None,
        params: dict[str, str] | None = None,
        prefer: str | None = "return=representation",
        extra_headers: dict[str, str] | None = None,
    ) -> httpx.Response:
        return await self._request(
            "PATCH",
            path,
            params=params,
            json=json,
            prefer=prefer,
            extra_headers=extra_headers,
        )

    async def put(
        self,
        path: str,
        *,
        json: Any = None,
        params: dict[str, str] | None = None,
        prefer: str | None = "return=representation",
        extra_headers: dict[str, str] | None = None,
    ) -> httpx.Response:
        return await self._request(
            "PUT",
            path,
            params=params,
            json=json,
            prefer=prefer,
            extra_headers=extra_headers,
        )

    async def delete(
        self,
        path: str,
        params: dict[str, str] | None = None,
        *,
        prefer: str | None = None,
        extra_headers: dict[str, str] | None = None,
    ) -> httpx.Response:
        return await self._request(
            "DELETE",
            path,
            params=params,
            prefer=prefer,
            extra_headers=extra_headers,
        )

    async def rpc(
        self,
        fn_name: str,
        payload: dict[str, Any] | None = None,
        *,
        prefer: str | None = None,
        extra_headers: dict[str, str] | None = None,
    ) -> httpx.Response:
        if not _RPC_NAME_RE.fullmatch(fn_name):
            raise DomainValidationError("Invalid RPC identifier")
        return await self._request(
            "POST",
            f"/rpc/{fn_name}",
            json=payload or {},
            prefer=prefer,
            extra_headers=extra_headers,
        )

    @property
    def is_closed(self) -> bool:
        return self._client.is_closed
