from __future__ import annotations

from uuid import UUID

import httpx
import pytest

from app.core.postgrest import PostgRESTClient
from app.repositories.admin import _fetch_mappings_for_lessons
from tests.support.synthetic_postgrest import make_test_settings

LESSON_ONE = UUID("a0000000-0000-4000-8000-000000000001")
LESSON_TWO = UUID("a0000000-0000-4000-8000-000000000002")


@pytest.mark.anyio
async def test_fetch_mappings_for_lessons_scopes_query_with_in_filter_for_multiple_lessons() -> None:
    captured_urls: list[str] = []

    def handler(request: httpx.Request) -> httpx.Response:
        captured_urls.append(str(request.url))
        return httpx.Response(
            200,
            json=[
                {
                    "id": "d1000000-0000-4000-8000-000000000001",
                    "lesson_id": str(LESSON_ONE),
                    "context_type": "BEHAVIOR_RULE",
                    "context_key": "BUDGET_EXCEEDED",
                },
                {
                    "id": "d1000000-0000-4000-8000-000000000002",
                    "lesson_id": str(LESSON_TWO),
                    "context_type": "FORECAST_QUALITY",
                    "context_key": "INSUFFICIENT",
                },
            ],
        )

    transport = httpx.MockTransport(handler)
    async with PostgRESTClient(
        make_test_settings(),
        "synthetic-admin-jwt",
        transport=transport,
    ) as client:
        grouped = await _fetch_mappings_for_lessons(client, [LESSON_ONE, LESSON_TWO])

    assert len(captured_urls) == 1
    assert "lesson_id=in." in captured_urls[0]
    assert str(LESSON_ONE) in captured_urls[0]
    assert str(LESSON_TWO) in captured_urls[0]
    assert len(grouped[LESSON_ONE]) == 1
    assert len(grouped[LESSON_TWO]) == 1

