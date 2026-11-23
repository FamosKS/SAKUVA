import unittest

import httpx

from app.core.config import Settings
from app.core.postgrest import PostgRESTClient


def make_settings() -> Settings:
    return Settings(
        SUPABASE_URL="https://zustwhsvmpxkqkzwmhva.supabase.co",
        SUPABASE_PUBLISHABLE_KEY="publishable",
        SUPABASE_JWKS_URL="https://zustwhsvmpxkqkzwmhva.supabase.co/auth/v1/.well-known/jwks.json",
        SUPABASE_ISSUER="https://zustwhsvmpxkqkzwmhva.supabase.co/auth/v1",
        SUPABASE_AUDIENCE="authenticated",
    )


class PostgRESTClientTests(unittest.IsolatedAsyncioTestCase):
    async def test_each_client_has_only_its_caller_authorization(self) -> None:
        requests: list[httpx.Request] = []

        async def handler(request: httpx.Request) -> httpx.Response:
            requests.append(request)
            return httpx.Response(200, json=[])

        transport = httpx.MockTransport(handler)
        async with PostgRESTClient(make_settings(), "token-a", transport) as first:
            response = await first.get("/profiles")
            await response.aclose()
        async with PostgRESTClient(make_settings(), "token-b", transport) as second:
            response = await second.get("/profiles")
            await response.aclose()

        self.assertEqual(requests[0].headers["authorization"], "Bearer token-a")
        self.assertEqual(requests[1].headers["authorization"], "Bearer token-b")
        self.assertEqual(requests[0].headers["apikey"], "publishable")

    async def test_client_closes_after_exception(self) -> None:
        async def handler(_: httpx.Request) -> httpx.Response:
            raise RuntimeError("transport failure")

        client = PostgRESTClient(make_settings(), "token", httpx.MockTransport(handler))
        with self.assertRaises(RuntimeError):
            async with client:
                await client.get("/profiles")
        self.assertTrue(client.is_closed)
