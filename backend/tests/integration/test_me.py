import unittest
from datetime import datetime, timezone
from uuid import uuid4

from fastapi.testclient import TestClient

from app.api.v1.me import get_postgrest_client, get_principal, get_settings
from app.core.auth import Principal
from app.core.config import Settings
from app.main import app

user_id = uuid4()


class FakeClient:
    async def get(self, path: str, params: dict[str, str] | None = None):
        class Response:
            def json(self):
                return [
                    {
                        "id": str(user_id),
                        "display_name": "Ari",
                        "education_level": None,
                        "age_group": "17-20",
                        "created_at": datetime.now(timezone.utc).isoformat(),
                    }
                ]

            async def aclose(self):
                return None

        return Response()


async def principal_override() -> Principal:
    return Principal(user_id=user_id, role="user", access_token="synthetic")


async def client_override():
    yield FakeClient()


def settings_override() -> Settings:
    return Settings(
        SUPABASE_URL="https://zustwhsvmpxkqkzwmhva.supabase.co",
        SUPABASE_PUBLISHABLE_KEY="publishable",
        SUPABASE_JWKS_URL="https://zustwhsvmpxkqkzwmhva.supabase.co/auth/v1/.well-known/jwks.json",
        SUPABASE_ISSUER="https://zustwhsvmpxkqkzwmhva.supabase.co/auth/v1",
        SUPABASE_AUDIENCE="authenticated",
    )


class MeEndpointTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        app.dependency_overrides[get_principal] = principal_override
        app.dependency_overrides[get_postgrest_client] = client_override
        app.dependency_overrides[get_settings] = settings_override

    @classmethod
    def tearDownClass(cls) -> None:
        app.dependency_overrides.clear()

    def test_returns_contract_identity_envelope(self) -> None:
        response = TestClient(app).get("/api/v1/me")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(set(response.json()), {"success", "message", "data"})
        self.assertEqual(response.json()["data"]["id"], str(user_id))
        self.assertEqual(
            set(response.json()["data"]["profile"]),
            {"id", "display_name", "education_level", "age_group", "created_at"},
        )

    def test_missing_auth_returns_contract_error(self) -> None:
        app.dependency_overrides.pop(get_principal)
        response = TestClient(app).get("/api/v1/me")
        app.dependency_overrides[get_principal] = principal_override
        self.assertEqual(response.status_code, 401)
        self.assertEqual(
            response.json(),
            {
                "success": False,
                "message": "Unauthorized",
                "error_code": "UNAUTHORIZED",
            },
        )

    def test_missing_profile_returns_profile_not_found_envelope(self) -> None:
        class EmptyClient:
            async def get(self, path: str, params: dict[str, str] | None = None):
                class Response:
                    def json(self):
                        return []

                    async def aclose(self):
                        return None

                return Response()

        async def empty_client_override():
            yield EmptyClient()

        app.dependency_overrides[get_postgrest_client] = empty_client_override
        try:
            response = TestClient(app).get("/api/v1/me")
        finally:
            app.dependency_overrides[get_postgrest_client] = client_override

        self.assertEqual(response.status_code, 404)
        self.assertEqual(
            response.json(),
            {
                "success": False,
                "message": "Profile not found",
                "error_code": "PROFILE_NOT_FOUND",
            },
        )

    def test_other_not_found_resource_preserves_not_found_code(self) -> None:
        response = TestClient(app).get("/api/v1/nonexistent-resource")
        self.assertEqual(response.status_code, 404)
        self.assertEqual(
            response.json(),
            {
                "success": False,
                "message": "Resource not found",
                "error_code": "NOT_FOUND",
            },
        )

    def test_validation_error_returns_contract_error_envelope(self) -> None:
        from app.main import create_app

        test_app = create_app()

        @test_app.get("/api/v1/_validation-probe")
        async def _probe(count: int) -> dict[str, int]:
            return {"count": count}

        response = TestClient(test_app).get("/api/v1/_validation-probe?count=not-an-int")
        self.assertEqual(response.status_code, 422)
        self.assertEqual(
            response.json(),
            {
                "success": False,
                "message": "Validation error",
                "error_code": "VALIDATION_ERROR",
            },
        )
