import unittest
from datetime import datetime, timedelta, timezone
import json
from unittest.mock import AsyncMock, patch
from uuid import UUID, uuid4

import jwt
from cryptography.hazmat.primitives.asymmetric import ec, rsa
from fastapi import HTTPException

from app.core.auth import JWTVerifier
from app.core.config import Settings


def make_settings() -> Settings:
    return Settings(
        SUPABASE_URL="https://zustwhsvmpxkqkzwmhva.supabase.co",
        SUPABASE_PUBLISHABLE_KEY="publishable",
        SUPABASE_JWKS_URL="https://zustwhsvmpxkqkzwmhva.supabase.co/auth/v1/.well-known/jwks.json",
        SUPABASE_ISSUER="https://zustwhsvmpxkqkzwmhva.supabase.co/auth/v1",
        SUPABASE_AUDIENCE="authenticated",
    )


class AuthTests(unittest.IsolatedAsyncioTestCase):
    async def test_malformed_token_is_unauthorized(self) -> None:
        with self.assertRaises(HTTPException) as error:
            await JWTVerifier(make_settings()).verify("not-a-jwt")
        self.assertEqual(error.exception.status_code, 401)

    async def test_valid_token_uses_trusted_role_and_uuid_subject(self) -> None:
        private_key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
        public_jwk = json.loads(jwt.algorithms.RSAAlgorithm.to_jwk(private_key.public_key()))
        now = datetime.now(timezone.utc)
        user_id = uuid4()
        token = jwt.encode(
            {
                "sub": str(user_id),
                "iss": make_settings().supabase_issuer,
                "aud": make_settings().supabase_audience,
                "exp": now + timedelta(minutes=5),
                "app_metadata": {"role": "admin"},
                "user_metadata": {"role": "admin"},
            },
            private_key,
            algorithm="RS256",
            headers={"kid": "key-1"},
        )
        verifier = JWTVerifier(make_settings())
        with patch.object(
            verifier,
            "_fetch_jwks",
            new=AsyncMock(return_value={"key-1": {**public_jwk, "kid": "key-1"}}),
        ):
            principal = await verifier.verify(token)

        self.assertEqual(principal.user_id, UUID(str(user_id)))
        self.assertEqual(principal.role, "admin")

    async def test_unknown_key_refreshes_once_then_rejects(self) -> None:
        verifier = JWTVerifier(make_settings())
        fetch = AsyncMock(return_value={})
        private_key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
        with patch.object(verifier, "_fetch_jwks", new=fetch):
            with self.assertRaises(HTTPException):
                await verifier.verify(
                    jwt.encode(
                        {"sub": str(uuid4())},
                        private_key,
                        algorithm="RS256",
                        headers={"kid": "missing"},
                    )
                )
        self.assertEqual(fetch.await_count, 2)

    async def test_rejects_algorithm_key_type_mismatch(self) -> None:
        verifier = JWTVerifier(make_settings())
        private_key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
        with patch.object(
            verifier,
            "_fetch_jwks",
            new=AsyncMock(return_value={"key-1": {"kid": "key-1", "kty": "EC", "crv": "P-256", "x": "x", "y": "y"}}),
        ):
            with self.assertRaises(HTTPException):
                await verifier.verify(
                    jwt.encode(
                        {"sub": str(uuid4())},
                        private_key,
                        algorithm="RS256",
                        headers={"kid": "key-1"},
                    )
                )

    async def test_valid_es256_ec_p256_token_matches_verified_supabase_jwks(self) -> None:
        private_key = ec.generate_private_key(ec.SECP256R1())
        public_jwk = json.loads(jwt.algorithms.ECAlgorithm.to_jwk(private_key.public_key()))
        now = datetime.now(timezone.utc)
        user_id = uuid4()
        token = jwt.encode(
            {
                "sub": str(user_id),
                "iss": make_settings().supabase_issuer,
                "aud": make_settings().supabase_audience,
                "exp": now + timedelta(minutes=5),
                "app_metadata": {"role": "user"},
            },
            private_key,
            algorithm="ES256",
            headers={"kid": "ec-key-1"},
        )
        verifier = JWTVerifier(make_settings())
        with patch.object(
            verifier,
            "_fetch_jwks",
            new=AsyncMock(
                return_value={
                    "ec-key-1": {**public_jwk, "kid": "ec-key-1", "alg": "ES256", "use": "sig"}
                }
            ),
        ):
            principal = await verifier.verify(token)

        self.assertEqual(principal.user_id, UUID(str(user_id)))
        self.assertEqual(principal.role, "user")

    async def test_rejects_es256_with_rsa_jwk_and_symmetric_hs256_tokens(self) -> None:
        verifier = JWTVerifier(make_settings())
        ec_private = ec.generate_private_key(ec.SECP256R1())
        rsa_private = rsa.generate_private_key(public_exponent=65537, key_size=2048)
        rsa_jwk = json.loads(jwt.algorithms.RSAAlgorithm.to_jwk(rsa_private.public_key()))

        with patch.object(
            verifier,
            "_fetch_jwks",
            new=AsyncMock(return_value={"ec-mismatch": {**rsa_jwk, "kid": "ec-mismatch"}}),
        ):
            with self.assertRaises(HTTPException) as mismatch_err:
                await verifier.verify(
                    jwt.encode(
                        {
                            "sub": str(uuid4()),
                            "iss": make_settings().supabase_issuer,
                            "aud": make_settings().supabase_audience,
                            "exp": datetime.now(timezone.utc) + timedelta(minutes=5),
                        },
                        ec_private,
                        algorithm="ES256",
                        headers={"kid": "ec-mismatch"},
                    )
                )
        self.assertEqual(mismatch_err.exception.status_code, 401)

        hs_token = jwt.encode(
            {
                "sub": str(uuid4()),
                "iss": make_settings().supabase_issuer,
                "aud": make_settings().supabase_audience,
                "exp": datetime.now(timezone.utc) + timedelta(minutes=5),
            },
            "synthetic-not-allowed-hmac-test-secret-32b",
            algorithm="HS256",
            headers={"kid": "hs-key"},
        )
        with self.assertRaises(HTTPException) as hs_err:
            await verifier.verify(hs_token)
        self.assertEqual(hs_err.exception.status_code, 401)
