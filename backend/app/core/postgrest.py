from __future__ import annotations

import re
import ssl
from typing import Any

import httpx

from app.core.config import Settings
from app.core.errors import DomainValidationError, UpstreamUnavailableError, map_postgrest_error

_RPC_NAME_RE = re.compile(r"^[A-Za-z_][A-Za-z0-9_]*$")
_RESERVED_HEADER_NAMES = frozenset({"authorization", "apikey"})
_DEFAULT_POSTGREST_TIMEOUT = httpx.Timeout(10.0, connect=5.0)
_DEFAULT_POSTGREST_LIMITS = httpx.Limits(
    max_connections=100,
    max_keepalive_connections=20,
    keepalive_expiry=30.0,
)
_SHARED_SSL_CONTEXT: ssl.SSLContext | None = None


def _get_default_ssl_context() -> ssl.SSLContext:
    """Return a pre-initialized default SSLContext to avoid repeated CA-store blocking."""
    global _SHARED_SSL_CONTEXT
    if _SHARED_SSL_CONTEXT is None:
        _SHARED_SSL_CONTEXT = ssl.create_default_context()
    return _SHARED_SSL_CONTEXT


def create_shared_postgrest_http_client(
    settings: Settings,
    transport: httpx.AsyncBaseTransport | None = None,
) -> httpx.AsyncClient:
    """Create a lifespan-managed shared HTTPX pool with NO caller Authorization header."""
    client_kwargs: dict[str, Any] = {
        "base_url": settings.resolved_postgrest_url,
        "headers": {
            "apikey": settings.supabase_publishable_key.get_secret_value(),
        },
        "timeout": _DEFAULT_POSTGREST_TIMEOUT,
    }
    if transport is not None:
        client_kwargs["transport"] = transport
    else:
        client_kwargs["verify"] = _get_default_ssl_context()
        client_kwargs["limits"] = _DEFAULT_POSTGREST_LIMITS
    return httpx.AsyncClient(**client_kwargs)


def _assert_no_shared_authorization_header(client: httpx.AsyncClient) -> None:
    if any(key.lower() == "authorization" for key in client.headers.keys()):
        raise ValueError(
            "Shared PostgREST HTTP client must never store caller Authorization headers"
        )


class PostgRESTClient:
    """Request-scoped PostgREST HTTPX gateway forwarding only the verified caller JWT."""

    def __init__(
        self,
        settings: Settings,
        access_token: str,
        transport: httpx.AsyncBaseTransport | None = None,
        shared_client: httpx.AsyncClient | None = None,
    ) -> None:
        self._access_token = access_token
        self._closed = False
        if shared_client is not None:
            _assert_no_shared_authorization_header(shared_client)
            self._client = shared_client
            self._owns_client = False
        else:
            client_kwargs: dict[str, Any] = {
                "base_url": settings.resolved_postgrest_url,
                "headers": {
                    "apikey": settings.supabase_publishable_key.get_secret_value(),
                },
                "timeout": _DEFAULT_POSTGREST_TIMEOUT,
            }
            if transport is not None:
                client_kwargs["transport"] = transport
            else:
                client_kwargs["verify"] = _get_default_ssl_context()
            self._client = httpx.AsyncClient(**client_kwargs)
            self._owns_client = True

    async def __aenter__(self) -> "PostgRESTClient":
        return self

    async def __aexit__(self, exc_type: Any, exc: Any, traceback: Any) -> None:
        self._closed = True
        self._access_token = ""
        if self._owns_client:
            await self._client.aclose()

    def _build_headers(
        self,
        *,
        prefer: str | None = None,
        extra_headers: dict[str, str] | None = None,
    ) -> dict[str, str]:
        if self._closed or self._client.is_closed:
            raise RuntimeError("PostgRESTClient is closed")
        headers: dict[str, str] = {
            "Authorization": f"Bearer {self._access_token}",
        }
        if extra_headers:
            for key, value in extra_headers.items():
                if key.lower() in _RESERVED_HEADER_NAMES:
                    raise ValueError(f"Cannot override reserved auth header: {key}")
                headers[key] = value
        if prefer:
            headers["Prefer"] = prefer
        return headers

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
        return self._closed or self._client.is_closed
