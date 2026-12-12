import unittest
from datetime import datetime, timedelta, timezone
import json
from unittest.mock import AsyncMock, patch
from uuid import UUID, uuid4

import httpx
import jwt
from cryptography.hazmat.primitives.asymmetric import ec, rsa
from fastapi import HTTPException

from app.core.auth import JWTVerifier
from app.core.config import Settings
from app.core.errors import UpstreamUnavailableError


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

    async def _verify_with_claims(self, extra_claims: dict) -> object:
        private_key = ec.generate_private_key(ec.SECP256R1())
        public_jwk = json.loads(jwt.algorithms.ECAlgorithm.to_jwk(private_key.public_key()))
        now = datetime.now(timezone.utc)
        user_id = uuid4()
        claims = {
            "sub": str(user_id),
            "iss": make_settings().supabase_issuer,
            "aud": make_settings().supabase_audience,
            "exp": now + timedelta(minutes=5),
            **extra_claims,
        }
        token = jwt.encode(
            claims,
            private_key,
            algorithm="ES256",
            headers={"kid": "ec-role-key"},
        )
        verifier = JWTVerifier(make_settings())
        with patch.object(
            verifier,
            "_fetch_jwks",
            new=AsyncMock(
                return_value={
                    "ec-role-key": {**public_jwk, "kid": "ec-role-key", "alg": "ES256", "use": "sig"}
                }
            ),
        ):
            return await verifier.verify(token)

    async def test_absent_or_roleless_app_metadata_defaults_to_user(self) -> None:
        p_absent = await self._verify_with_claims({})
        self.assertEqual(p_absent.role, "user")

        p_empty_obj = await self._verify_with_claims({"app_metadata": {"provider": "email"}})
        self.assertEqual(p_empty_obj.role, "user")

    async def test_malformed_app_metadata_and_role_fail_closed_with_401(self) -> None:
        invalid_payloads = [
            {"app_metadata": None},
            {"app_metadata": ["admin"]},
            {"app_metadata": 123},
            {"app_metadata": "admin"},
            {"app_metadata": True},
            {"app_metadata": {"role": None}},
            {"app_metadata": {"role": ""}},
            {"app_metadata": {"role": "   "}},
            {"app_metadata": {"role": 42}},
            {"app_metadata": {"role": True}},
            {"app_metadata": {"role": ["user"]}},
        ]
        for extra in invalid_payloads:
            with self.subTest(extra=extra):
                with self.assertRaises(HTTPException) as err:
                    await self._verify_with_claims(extra)
                self.assertEqual(err.exception.status_code, 401)

    async def test_explicit_roles_are_normalized_and_unknown_role_preserved(self) -> None:
        p_admin = await self._verify_with_claims({"app_metadata": {"role": "  ADMIN  "}})
        self.assertEqual(p_admin.role, "admin")

        p_user = await self._verify_with_claims({"app_metadata": {"role": " User "}})
        self.assertEqual(p_user.role, "user")

        p_unknown = await self._verify_with_claims({"app_metadata": {"role": " Moderator "}})
        self.assertEqual(p_unknown.role, "moderator")

    async def test_jwks_connection_timeout_raises_upstream_unavailable_502(self) -> None:
        private_key = ec.generate_private_key(ec.SECP256R1())
        token = jwt.encode(
            {
                "sub": str(uuid4()),
                "iss": make_settings().supabase_issuer,
                "aud": make_settings().supabase_audience,
                "exp": datetime.now(timezone.utc) + timedelta(minutes=5),
            },
            private_key,
            algorithm="ES256",
            headers={"kid": "timeout-key"},
        )
        verifier = JWTVerifier(make_settings())
        with patch(
            "app.core.auth.httpx.AsyncClient.get",
            new=AsyncMock(side_effect=httpx.ConnectTimeout("timed out")),
        ):
            with self.assertRaises(UpstreamUnavailableError) as err:
                await verifier.verify(token)
        self.assertEqual(err.exception.status_code, 502)
        self.assertEqual(err.exception.error_code, "UPSTREAM_UNAVAILABLE")

    async def test_jwks_http_failure_raises_upstream_unavailable_502(self) -> None:
        private_key = ec.generate_private_key(ec.SECP256R1())
        token = jwt.encode(
            {
                "sub": str(uuid4()),
                "iss": make_settings().supabase_issuer,
                "aud": make_settings().supabase_audience,
                "exp": datetime.now(timezone.utc) + timedelta(minutes=5),
            },
            private_key,
            algorithm="ES256",
            headers={"kid": "http-err-key"},
        )
        verifier = JWTVerifier(make_settings())
        failed_response = httpx.Response(
            503,
            request=httpx.Request("GET", make_settings().supabase_jwks_url),
        )
        with patch(
            "app.core.auth.httpx.AsyncClient.get",
            new=AsyncMock(return_value=failed_response),
        ):
            with self.assertRaises(UpstreamUnavailableError) as err:
                await verifier.verify(token)
        self.assertEqual(err.exception.status_code, 502)
        self.assertEqual(err.exception.error_code, "UPSTREAM_UNAVAILABLE")

    async def test_clock_skew_leeway_accepts_within_30s_and_rejects_beyond(self) -> None:
        private_key = ec.generate_private_key(ec.SECP256R1())
        public_jwk = json.loads(jwt.algorithms.ECAlgorithm.to_jwk(private_key.public_key()))
        now = datetime.now(timezone.utc)
        user_id = uuid4()
        verifier = JWTVerifier(make_settings())
        jwks_mock = AsyncMock(
            return_value={
                "skew-key": {**public_jwk, "kid": "skew-key", "alg": "ES256", "use": "sig"}
            }
        )

        # Expired 15s ago (within 30s clock-skew leeway) -> accepted
        within_leeway_token = jwt.encode(
            {
                "sub": str(user_id),
                "iss": make_settings().supabase_issuer,
                "aud": make_settings().supabase_audience,
                "exp": now - timedelta(seconds=15),
            },
            private_key,
            algorithm="ES256",
            headers={"kid": "skew-key"},
        )
        # Expired 60s ago (beyond 30s clock-skew leeway) -> rejected with 401
        beyond_leeway_token = jwt.encode(
            {
                "sub": str(user_id),
                "iss": make_settings().supabase_issuer,
                "aud": make_settings().supabase_audience,
                "exp": now - timedelta(seconds=60),
            },
            private_key,
            algorithm="ES256",
            headers={"kid": "skew-key"},
        )

        with patch.object(verifier, "_fetch_jwks", new=jwks_mock):
            principal = await verifier.verify(within_leeway_token)
            self.assertEqual(principal.user_id, user_id)

            with self.assertRaises(HTTPException) as err:
                await verifier.verify(beyond_leeway_token)
            self.assertEqual(err.exception.status_code, 401)

    async def test_invalid_signature_issuer_and_audience_remain_401(self) -> None:
        signing_key = ec.generate_private_key(ec.SECP256R1())
        other_key = ec.generate_private_key(ec.SECP256R1())
        public_jwk = json.loads(jwt.algorithms.ECAlgorithm.to_jwk(signing_key.public_key()))
        now = datetime.now(timezone.utc)
        verifier = JWTVerifier(make_settings())
        jwks_mock = AsyncMock(
            return_value={
                "sig-key": {**public_jwk, "kid": "sig-key", "alg": "ES256", "use": "sig"}
            }
        )

        bad_sig = jwt.encode(
            {
                "sub": str(uuid4()),
                "iss": make_settings().supabase_issuer,
                "aud": make_settings().supabase_audience,
                "exp": now + timedelta(minutes=5),
            },
            other_key,
            algorithm="ES256",
            headers={"kid": "sig-key"},
        )
        bad_iss = jwt.encode(
            {
                "sub": str(uuid4()),
                "iss": "https://evil.example/auth/v1",
                "aud": make_settings().supabase_audience,
                "exp": now + timedelta(minutes=5),
            },
            signing_key,
            algorithm="ES256",
            headers={"kid": "sig-key"},
        )
        bad_aud = jwt.encode(
            {
                "sub": str(uuid4()),
                "iss": make_settings().supabase_issuer,
                "aud": "wrong-audience",
                "exp": now + timedelta(minutes=5),
            },
            signing_key,
            algorithm="ES256",
            headers={"kid": "sig-key"},
        )

        with patch.object(verifier, "_fetch_jwks", new=jwks_mock):
            for label, bad_token in (
                ("bad_signature", bad_sig),
                ("bad_issuer", bad_iss),
                ("bad_audience", bad_aud),
            ):
                with self.subTest(case=label):
                    with self.assertRaises(HTTPException) as err:
                        await verifier.verify(bad_token)
                    self.assertEqual(err.exception.status_code, 401)
