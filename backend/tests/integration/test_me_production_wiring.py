import json
import os
import unittest
from datetime import datetime, timedelta, timezone
from unittest.mock import patch
from uuid import uuid4

import httpx
import jwt
from cryptography.hazmat.primitives.asymmetric import rsa
from fastapi.testclient import TestClient

from app.main import create_app


PROJECT_URL = "https://zustwhsvmpxkqkzwmhva.supabase.co"


class ProductionWiringTests(unittest.TestCase):
    def test_me_uses_production_dependencies_with_synthetic_services(self) -> None:
        user_id = uuid4()
        private_key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
        jwk = json.loads(jwt.algorithms.RSAAlgorithm.to_jwk(private_key.public_key()))
        jwk["kid"] = "synthetic-key"
        token = jwt.encode(
            {
                "sub": str(user_id),
                "iss": f"{PROJECT_URL}/auth/v1",
                "aud": "authenticated",
                "exp": datetime.now(timezone.utc) + timedelta(minutes=5),
                "app_metadata": {"role": "user"},
            },
            private_key,
            algorithm="RS256",
            headers={"kid": "synthetic-key"},
        )
        observed: list[httpx.Request] = []

        async def handler(request: httpx.Request) -> httpx.Response:
            observed.append(request)
            if request.url.path.endswith("/jwks.json"):
                return httpx.Response(200, json={"keys": [jwk]})
            return httpx.Response(
                200,
                json=[
                    {
                        "id": str(user_id),
                        "display_name": "Ari",
                        "education_level": None,
                        "age_group": "17-20",
                        "created_at": "2026-11-19T00:00:00Z",
                    }
                ],
            )

        real_async_client = httpx.AsyncClient

        def client_factory(**kwargs: object) -> httpx.AsyncClient:
            kwargs.pop("transport", None)
            return real_async_client(
                transport=httpx.MockTransport(handler),
                **kwargs,
            )

        environment = {
            "SUPABASE_URL": PROJECT_URL,
            "SUPABASE_PUBLISHABLE_KEY": "synthetic-publishable-key",
            "SUPABASE_JWKS_URL": f"{PROJECT_URL}/auth/v1/.well-known/jwks.json",
            "SUPABASE_ISSUER": f"{PROJECT_URL}/auth/v1",
            "SUPABASE_AUDIENCE": "authenticated",
        }
        with patch.dict(os.environ, environment, clear=False):
            with patch("httpx.AsyncClient", side_effect=client_factory):
                with TestClient(create_app()) as client:
                    response = client.get(
                        "/api/v1/me",
                        headers={"Authorization": f"Bearer {token}"},
                    )

        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()["data"]["id"], str(user_id))
        postgrest_request = next(
            request for request in observed if request.url.path.endswith("/rest/v1/profiles")
        )
        self.assertEqual(
            postgrest_request.headers["authorization"],
            f"Bearer {token}",
        )
        self.assertEqual(
            postgrest_request.headers["apikey"],
            "synthetic-publishable-key",
        )
