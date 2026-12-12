import os
import unittest
from unittest.mock import patch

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

    def test_d08_override_accepts_approved_loopback_http_in_development_and_test(self) -> None:
        for env in ("development", "test"):
            for base in (
                "http://127.0.0.1:55421",
                "http://localhost:55421",
                "http://[::1]:55421",
            ):
                cfg = Settings(
                    _env_file=None,
                    APP_ENV=env,
                    ALLOW_LOCAL_SUPABASE_HTTP_OVERRIDE=True,
                    SUPABASE_URL=base,
                    SUPABASE_PUBLISHABLE_KEY="synthetic-local-anon-key",
                    SUPABASE_JWKS_URL=f"{base}/auth/v1/.well-known/jwks.json",
                    SUPABASE_ISSUER=f"{base}/auth/v1",
                    SUPABASE_AUDIENCE="authenticated",
                )
                self.assertEqual(cfg.supabase_url, base)
                self.assertEqual(cfg.resolved_postgrest_url, f"{base}/rest/v1")
                self.assertEqual(cfg.allowed_jwt_algorithms, ("ES256", "RS256"))

    def test_d08_override_rejected_in_production_and_unknown_environments(self) -> None:
        for env in ("production", "staging", "prod", ""):
            with self.assertRaises(ValidationError, msg=env):
                Settings(
                    _env_file=None,
                    APP_ENV=env,
                    ALLOW_LOCAL_SUPABASE_HTTP_OVERRIDE=True,
                    SUPABASE_URL="http://127.0.0.1:55421",
                    SUPABASE_PUBLISHABLE_KEY="synthetic-local-anon-key",
                    SUPABASE_JWKS_URL="http://127.0.0.1:55421/auth/v1/.well-known/jwks.json",
                    SUPABASE_ISSUER="http://127.0.0.1:55421/auth/v1",
                    SUPABASE_AUDIENCE="authenticated",
                )

        # Even with valid production HTTPS URL, enabling the override in production fails closed.
        with self.assertRaises(ValidationError):
            Settings(
                _env_file=None,
                APP_ENV="production",
                ALLOW_LOCAL_SUPABASE_HTTP_OVERRIDE=True,
                SUPABASE_URL="https://zustwhsvmpxkqkzwmhva.supabase.co",
                SUPABASE_PUBLISHABLE_KEY="publishable",
                SUPABASE_JWKS_URL="https://zustwhsvmpxkqkzwmhva.supabase.co/auth/v1/.well-known/jwks.json",
                SUPABASE_ISSUER="https://zustwhsvmpxkqkzwmhva.supabase.co/auth/v1",
                SUPABASE_AUDIENCE="authenticated",
            )

    def test_d08_rejects_loopback_http_when_override_disabled(self) -> None:
        with self.assertRaises(ValidationError):
            Settings(
                _env_file=None,
                APP_ENV="development",
                ALLOW_LOCAL_SUPABASE_HTTP_OVERRIDE=False,
                SUPABASE_URL="http://127.0.0.1:55421",
                SUPABASE_PUBLISHABLE_KEY="synthetic-local-anon-key",
                SUPABASE_JWKS_URL="http://127.0.0.1:55421/auth/v1/.well-known/jwks.json",
                SUPABASE_ISSUER="http://127.0.0.1:55421/auth/v1",
                SUPABASE_AUDIENCE="authenticated",
            )

    def test_d08_override_rejects_lan_ips_public_http_ssrf_and_malformed_urls(self) -> None:
        bad_bases = [
            "http://192.168.1.10:55421",
            "http://10.0.2.2:55421",
            "http://10.0.0.5:55421",
            "http://172.16.0.12:55421",
            "http://0.0.0.0:55421",
            "http://zustwhsvmpxkqkzwmhva.supabase.co",
            "http://example.supabase.co",
            "http://localhost.evil.com:55421",
            "ftp://127.0.0.1:55421",
            "http://user:pass@127.0.0.1:55421",
            "http://127.0.0.1:55421?leak=1",
            "not-a-url",
            "https://other.supabase.co",
        ]
        for base in bad_bases:
            with self.assertRaises(ValidationError, msg=base):
                Settings(
                    _env_file=None,
                    APP_ENV="development",
                    ALLOW_LOCAL_SUPABASE_HTTP_OVERRIDE=True,
                    SUPABASE_URL=base,
                    SUPABASE_PUBLISHABLE_KEY="synthetic-local-anon-key",
                    SUPABASE_JWKS_URL=f"{base}/auth/v1/.well-known/jwks.json",
                    SUPABASE_ISSUER=f"{base}/auth/v1",
                    SUPABASE_AUDIENCE="authenticated",
                )

        # Reject mismatched JWKS host/port (SSRF guard)
        with self.assertRaises(ValidationError):
            Settings(
                _env_file=None,
                APP_ENV="test",
                ALLOW_LOCAL_SUPABASE_HTTP_OVERRIDE=True,
                SUPABASE_URL="http://127.0.0.1:55421",
                SUPABASE_PUBLISHABLE_KEY="synthetic-local-anon-key",
                SUPABASE_JWKS_URL="http://127.0.0.1:9999/auth/v1/.well-known/jwks.json",
                SUPABASE_ISSUER="http://127.0.0.1:55421/auth/v1",
                SUPABASE_AUDIENCE="authenticated",
            )

    def test_d08_preserves_production_https_and_hostname_lock(self) -> None:
        cfg = Settings(
            _env_file=None,
            APP_ENV="development",
            ALLOW_LOCAL_SUPABASE_HTTP_OVERRIDE=True,
            SUPABASE_URL="https://zustwhsvmpxkqkzwmhva.supabase.co",
            SUPABASE_PUBLISHABLE_KEY="publishable",
            SUPABASE_JWKS_URL="https://zustwhsvmpxkqkzwmhva.supabase.co/auth/v1/.well-known/jwks.json",
            SUPABASE_ISSUER="https://zustwhsvmpxkqkzwmhva.supabase.co/auth/v1",
            SUPABASE_AUDIENCE="authenticated",
        )
        self.assertEqual(cfg.supabase_url, "https://zustwhsvmpxkqkzwmhva.supabase.co")

        with self.assertRaises(ValidationError):
            Settings(
                _env_file=None,
                SUPABASE_URL="https://other.supabase.co",
                SUPABASE_PUBLISHABLE_KEY="publishable",
                SUPABASE_JWKS_URL="https://other.supabase.co/auth/v1/.well-known/jwks.json",
                SUPABASE_ISSUER="https://other.supabase.co/auth/v1",
                SUPABASE_AUDIENCE="authenticated",
            )

    def test_cors_env_var_parses_csv_json_blank_and_unset_without_nodecode_crash(self) -> None:
        base_env = {
            "SUPABASE_URL": "https://zustwhsvmpxkqkzwmhva.supabase.co",
            "SUPABASE_PUBLISHABLE_KEY": "publishable",
            "SUPABASE_JWKS_URL": "https://zustwhsvmpxkqkzwmhva.supabase.co/auth/v1/.well-known/jwks.json",
            "SUPABASE_ISSUER": "https://zustwhsvmpxkqkzwmhva.supabase.co/auth/v1",
            "SUPABASE_AUDIENCE": "authenticated",
        }
        # CSV env var (previously failed Pydantic v2 JSON decode before validator)
        with patch.dict(
            os.environ,
            {**base_env, "CORS_ALLOWED_ORIGINS": "http://localhost:3000, http://127.0.0.1:3000"},
            clear=True,
        ):
            cfg = Settings(_env_file=None)
            self.assertEqual(cfg.cors_allowed_origins, ("http://localhost:3000", "http://127.0.0.1:3000"))

        # JSON array string env var
        with patch.dict(
            os.environ,
            {**base_env, "CORS_ALLOWED_ORIGINS": '["http://localhost:3000", "https://app.sakuva.id/"]'},
            clear=True,
        ):
            cfg = Settings(_env_file=None)
            self.assertEqual(cfg.cors_allowed_origins, ("http://localhost:3000", "https://app.sakuva.id"))

        # Blank env var -> empty tuple
        with patch.dict(os.environ, {**base_env, "CORS_ALLOWED_ORIGINS": "   "}, clear=True):
            cfg = Settings(_env_file=None)
            self.assertEqual(cfg.cors_allowed_origins, ())

        # Unset env var -> empty tuple
        with patch.dict(os.environ, base_env, clear=True):
            cfg = Settings(_env_file=None)
            self.assertEqual(cfg.cors_allowed_origins, ())

        # Strict validation still rejects wildcard/malformed JSON
        for bad in ("*", '["*"]', "[invalid-json"):
            with patch.dict(os.environ, {**base_env, "CORS_ALLOWED_ORIGINS": bad}, clear=True):
                with self.assertRaises(ValidationError, msg=bad):
                    Settings(_env_file=None)
