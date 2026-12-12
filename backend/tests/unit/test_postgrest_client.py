import asyncio
import unittest

import httpx

from app.core.config import Settings
from app.core.errors import (
    ConflictError,
    DomainValidationError,
    ForbiddenError,
    NotFoundError,
    UpstreamUnavailableError,
)
from app.core.postgrest import PostgRESTClient, create_shared_postgrest_http_client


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

    async def test_write_and_rpc_methods_send_expected_verbs_and_headers(self) -> None:
        recorded: list[tuple[str, str, str | None, str | None]] = []

        async def handler(request: httpx.Request) -> httpx.Response:
            recorded.append(
                (
                    request.method,
                    request.url.path,
                    request.headers.get("prefer"),
                    request.headers.get("range"),
                )
            )
            return httpx.Response(200, json={"ok": True})

        transport = httpx.MockTransport(handler)
        async with PostgRESTClient(make_settings(), "caller-jwt", transport) as client:
            for resp in [
                await client.get(
                    "/periods",
                    prefer="count=exact",
                    extra_headers={"Range": "0-19"},
                ),
                await client.post("/periods", json={"name": "Nov"}),
                await client.patch("/periods", params={"id": "eq.1"}, json={"name": "Dec"}),
                await client.put("/profiles", json={"display_name": "Ari"}),
                await client.delete("/periods", params={"id": "eq.1"}),
                await client.rpc(
                    "transition_daily_tracking_status",
                    {"p_status": "COMPLETE"},
                ),
            ]:
                await resp.aclose()

        self.assertEqual(
            recorded,
            [
                ("GET", "/rest/v1/periods", "count=exact", "0-19"),
                ("POST", "/rest/v1/periods", "return=representation", None),
                ("PATCH", "/rest/v1/periods", "return=representation", None),
                ("PUT", "/rest/v1/profiles", "return=representation", None),
                ("DELETE", "/rest/v1/periods", None, None),
                ("POST", "/rest/v1/rpc/transition_daily_tracking_status", None, None),
            ],
        )

    async def test_concurrent_write_clients_isolate_caller_tokens(self) -> None:
        observed: dict[str, str] = {}

        async def handler(request: httpx.Request) -> httpx.Response:
            if request.headers["authorization"] == "Bearer token-a":
                await asyncio.sleep(0.02)
            body = request.read().decode("utf-8")
            observed[body] = request.headers["authorization"]
            return httpx.Response(201, json=[{"ok": True}])

        transport = httpx.MockTransport(handler)

        async def do_write(token: str, label: str) -> None:
            async with PostgRESTClient(make_settings(), token, transport) as client:
                resp = await client.post("/incomes", json={"note": label})
                await resp.aclose()

        await asyncio.gather(
            do_write("token-a", "user-a"),
            do_write("token-b", "user-b"),
        )
        self.assertEqual(observed['{"note":"user-a"}'], "Bearer token-a")
        self.assertEqual(observed['{"note":"user-b"}'], "Bearer token-b")

    async def test_rejects_overriding_reserved_auth_headers(self) -> None:
        async def handler(_: httpx.Request) -> httpx.Response:
            return httpx.Response(200, json=[])

        async with PostgRESTClient(
            make_settings(), "token", httpx.MockTransport(handler)
        ) as client:
            with self.assertRaises(ValueError):
                await client.get("/profiles", extra_headers={"Authorization": "Bearer evil"})
            with self.assertRaises(ValueError):
                await client.post("/profiles", extra_headers={"apikey": "service-role"})

    async def test_rejects_invalid_rpc_name(self) -> None:
        async def handler(_: httpx.Request) -> httpx.Response:
            return httpx.Response(200, json={})

        async with PostgRESTClient(
            make_settings(), "token", httpx.MockTransport(handler)
        ) as client:
            with self.assertRaises(DomainValidationError):
                await client.rpc("../profiles")

    async def test_maps_postgrest_errors_to_safe_domain_errors(self) -> None:
        cases = [
            (
                409,
                {"code": "23P01", "message": "conflicting key value violates exclusion constraint"},
                ConflictError,
            ),
            (
                400,
                {"code": "P0001", "message": "daily_summary_and_detail_conflict"},
                ConflictError,
            ),
            (
                403,
                {"code": "42501", "message": "permission denied for table admin_audit_logs"},
                ForbiddenError,
            ),
            (
                406,
                {"code": "PGRST116", "message": "The result contains 0 rows"},
                NotFoundError,
            ),
            (
                500,
                {"code": "XX000", "message": "internal postgres stack detail"},
                UpstreamUnavailableError,
            ),
        ]
        for status_code, payload, expected_exc in cases:
            async def handler(_: httpx.Request, sc: int = status_code, pl: dict = payload) -> httpx.Response:
                return httpx.Response(sc, json=pl)

            async with PostgRESTClient(
                make_settings(), "token", httpx.MockTransport(handler)
            ) as client:
                with self.assertRaises(expected_exc) as ctx:
                    await client.post("/periods", json={})
                self.assertNotIn("postgres", ctx.exception.message.lower())
                self.assertNotIn("exclusion constraint", ctx.exception.message.lower())

    async def test_maps_httpx_transport_error_to_upstream_unavailable(self) -> None:
        async def handler(request: httpx.Request) -> httpx.Response:
            raise httpx.ConnectError("connection refused", request=request)

        async with PostgRESTClient(
            make_settings(), "token", httpx.MockTransport(handler)
        ) as client:
            with self.assertRaises(UpstreamUnavailableError):
                await client.get("/profiles")

    async def test_shared_http_client_never_stores_caller_authorization(self) -> None:
        settings = make_settings()
        shared = create_shared_postgrest_http_client(
            settings,
            transport=httpx.MockTransport(lambda _: httpx.Response(200, json=[])),
        )
        try:
            header_names = {k.lower() for k in shared.headers.keys()}
            self.assertNotIn("authorization", header_names)
            self.assertEqual(shared.headers.get("apikey"), "publishable")
        finally:
            await shared.aclose()

        poisoned = httpx.AsyncClient(
            base_url=settings.resolved_postgrest_url,
            headers={"apikey": "publishable", "Authorization": "Bearer leaked"},
            transport=httpx.MockTransport(lambda _: httpx.Response(200, json=[])),
        )
        try:
            with self.assertRaises(ValueError):
                PostgRESTClient(settings, "token-a", shared_client=poisoned)
        finally:
            await poisoned.aclose()

    async def test_shared_http_client_concurrent_multi_user_isolation(self) -> None:
        settings = make_settings()
        observed: list[tuple[str, str, str]] = []

        async def handler(request: httpx.Request) -> httpx.Response:
            auth = request.headers.get("authorization", "")
            # Interleave execution across users to catch any shared-state leakage
            await asyncio.sleep(0.015 if auth == "Bearer token-user-a" else 0.002)
            label = request.url.params.get("user_label", "")
            observed.append((request.method, label, auth))
            return httpx.Response(200, json=[{"owner": label}])

        shared = create_shared_postgrest_http_client(
            settings,
            transport=httpx.MockTransport(handler),
        )
        try:
            async def run_caller(idx: int, token: str, label: str) -> None:
                async with PostgRESTClient(
                    settings, token, shared_client=shared
                ) as client:
                    resp = await client.get(
                        "/expenses",
                        params={"user_label": f"{label}-{idx}"},
                    )
                    await resp.aclose()
                # Request-scoped wrapper closes cleanly without closing shared pool
                self.assertTrue(client.is_closed)

            tasks = [
                run_caller(i, "token-user-a", "user-a")
                if i % 2 == 0
                else run_caller(i, "token-user-b", "user-b")
                for i in range(20)
            ]
            await asyncio.gather(*tasks)

            self.assertEqual(len(observed), 20)
            for method, label, auth in observed:
                self.assertEqual(method, "GET")
                if label.startswith("user-a"):
                    self.assertEqual(auth, "Bearer token-user-a")
                else:
                    self.assertEqual(auth, "Bearer token-user-b")

            # Shared pool remains open and free of caller Authorization headers
            self.assertFalse(shared.is_closed)
            self.assertNotIn("authorization", {k.lower() for k in shared.headers.keys()})
        finally:
            await shared.aclose()
        self.assertTrue(shared.is_closed)
