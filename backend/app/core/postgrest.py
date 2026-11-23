from __future__ import annotations

from typing import Any

import httpx

from app.core.config import Settings


class PostgRESTClient:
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

    async def get(self, path: str, params: dict[str, str] | None = None) -> httpx.Response:
        response = await self._client.get(path, params=params)
        try:
            response.raise_for_status()
        except httpx.HTTPStatusError:
            await response.aclose()
            raise
        return response

    @property
    def is_closed(self) -> bool:
        return self._client.is_closed
