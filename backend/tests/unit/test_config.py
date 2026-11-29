import unittest

from fastapi.testclient import TestClient
from pydantic import ValidationError

from app.core.config import Settings
from app.main import create_app


def settings(**overrides: str) -> Settings:
    values = {
        "SUPABASE_URL": "https://zustwhsvmpxkqkzwmhva.supabase.co",
        "SUPABASE_PUBLISHABLE_KEY": "publishable",
        "SUPABASE_JWKS_URL": (
            "https://zustwhsvmpxkqkzwmhva.supabase.co/auth/v1/.well-known/jwks.json"
        ),
        "SUPABASE_ISSUER": "https://zustwhsvmpxkqkzwmhva.supabase.co/auth/v1",
        "SUPABASE_AUDIENCE": "authenticated",
    }
    values.update(overrides)
    return Settings(**values)


class SettingsTests(unittest.TestCase):
    def test_derives_postgrest_url_for_supabase_project(self) -> None:
        self.assertEqual(
            settings().resolved_postgrest_url,
            "https://zustwhsvmpxkqkzwmhva.supabase.co/rest/v1",
        )

    def test_rejects_postgrest_on_different_project(self) -> None:
        with self.assertRaises(ValidationError):
            settings(POSTGREST_URL="https://other.supabase.co/rest/v1")

    def test_rejects_non_postgrest_path(self) -> None:
        with self.assertRaises(ValidationError):
            settings(POSTGREST_URL="https://project.supabase.co/api")

    def test_allows_http_only_for_localhost(self) -> None:
        local = settings(POSTGREST_URL="http://localhost:3000/rest/v1")
        self.assertEqual(local.resolved_postgrest_url, "http://localhost:3000/rest/v1")

        with self.assertRaises(ValidationError):
            settings(POSTGREST_URL="http://project.supabase.co/rest/v1")

    def test_cors_disabled_by_default_and_accepts_explicit_allowlist(self) -> None:
        self.assertEqual(settings().cors_allowed_origins, ())
        configured = settings(
            CORS_ALLOWED_ORIGINS="http://localhost:3000, https://app.sakuva.id/, http://localhost:3000"
        )
        self.assertEqual(
            configured.cors_allowed_origins,
            ("http://localhost:3000", "https://app.sakuva.id"),
        )

    def test_cors_rejects_wildcard_and_malformed_origins(self) -> None:
        for invalid in [
            "*",
            "https://*.sakuva.id",
            "ftp://example.com",
            "https://app.sakuva.id/path",
            "https://user:pass@app.sakuva.id",
            "http://localhost:3000,",
        ]:
            with self.assertRaises(ValidationError, msg=invalid):
                settings(CORS_ALLOWED_ORIGINS=invalid)

    def test_allowed_jwt_algorithms_includes_verified_es256_and_never_symmetric(self) -> None:
        algos = settings().allowed_jwt_algorithms
        self.assertEqual(algos, ("ES256", "RS256"))
        self.assertNotIn("HS256", algos)
        self.assertNotIn("none", algos)

    def test_cors_middleware_mounts_only_when_explicit_origins_configured(self) -> None:
        disabled_app = create_app(cors_allowed_origins=())
        disabled_resp = TestClient(disabled_app).options(
            "/api/v1/me",
            headers={
                "Origin": "http://localhost:3000",
                "Access-Control-Request-Method": "GET",
            },
        )
        self.assertNotIn("access-control-allow-origin", disabled_resp.headers)

        enabled_app = create_app(cors_allowed_origins=("http://localhost:3000",))
        allowed_resp = TestClient(enabled_app).options(
            "/api/v1/me",
            headers={
                "Origin": "http://localhost:3000",
                "Access-Control-Request-Method": "GET",
            },
        )
        self.assertEqual(
            allowed_resp.headers.get("access-control-allow-origin"),
            "http://localhost:3000",
        )
        self.assertNotEqual(
            allowed_resp.headers.get("access-control-allow-credentials"),
            "true",
        )

        rejected_resp = TestClient(enabled_app).options(
            "/api/v1/me",
            headers={
                "Origin": "https://evil.example.com",
                "Access-Control-Request-Method": "GET",
            },
        )
        self.assertNotIn("access-control-allow-origin", rejected_resp.headers)
