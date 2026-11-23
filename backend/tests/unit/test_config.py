import unittest

from pydantic import ValidationError

from app.core.config import Settings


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
