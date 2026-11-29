from __future__ import annotations

from datetime import datetime, timezone
import unittest
from uuid import UUID, uuid4

from fastapi.testclient import TestClient

from app.api.deps import get_postgrest_client, get_principal, get_settings
from app.core.auth import Principal
from app.main import create_app
from app.schemas.identity import Profile
from app.schemas.profile import ConsentRecord, UNDER_18_POLICY_VALIDATION_NOTE
from app.services.profile import evaluate_consent_gate
from tests.support.synthetic_postgrest import SyntheticPostgRESTStore, make_test_settings

USER_A = UUID("10000000-0000-4000-8000-000000000001")
USER_B = UUID("10000000-0000-4000-8000-000000000002")
ADMIN_USER = UUID("10000000-0000-4000-8000-000000000003")


class ProfileAndConsentTests(unittest.TestCase):
    def setUp(self) -> None:
        self.store = SyntheticPostgRESTStore()
        self.app = create_app()
        self.active_principal = Principal(
            user_id=USER_A,
            role="user",
            access_token=f"synthetic-jwt:{USER_A}",
        )

        async def principal_override() -> Principal:
            return self.active_principal

        async def client_override():
            async with self.store.build_client(self.active_principal.user_id) as client:
                yield client

        self.app.dependency_overrides[get_principal] = principal_override
        self.app.dependency_overrides[get_postgrest_client] = client_override
        self.app.dependency_overrides[get_settings] = make_test_settings
        self.client = TestClient(self.app)

    def _act_as(self, user_id: UUID, role: str = "user") -> None:
        self.active_principal = Principal(
            user_id=user_id,
            role=role,
            access_token=f"synthetic-jwt:{user_id}",
        )

    def test_profile_lifecycle_404_then_upsert_and_partial_merge(self) -> None:
        before_profile = self.client.get("/api/v1/profile")
        self.assertEqual(before_profile.status_code, 404)
        self.assertEqual(before_profile.json()["error_code"], "PROFILE_NOT_FOUND")

        before_me = self.client.get("/api/v1/me")
        self.assertEqual(before_me.status_code, 404)
        self.assertEqual(before_me.json()["error_code"], "PROFILE_NOT_FOUND")

        created = self.client.put(
            "/api/v1/profile",
            json={
                "display_name": "Ayu Example",
                "education_level": "university",
                "age_group": "18-20",
            },
        )
        self.assertEqual(created.status_code, 200)
        body = created.json()
        self.assertEqual(set(body), {"success", "message", "data"})
        self.assertEqual(body["data"]["id"], str(USER_A))
        self.assertEqual(body["data"]["display_name"], "Ayu Example")
        self.assertEqual(body["data"]["education_level"], "university")
        self.assertEqual(body["data"]["age_group"], "18-20")

        # Partial update must preserve omitted fields
        updated = self.client.put(
            "/api/v1/profile",
            json={"display_name": "Ayu Updated"},
        )
        self.assertEqual(updated.status_code, 200)
        self.assertEqual(updated.json()["data"]["display_name"], "Ayu Updated")
        self.assertEqual(updated.json()["data"]["education_level"], "university")
        self.assertEqual(updated.json()["data"]["age_group"], "18-20")

        fetched_profile = self.client.get("/api/v1/profile")
        self.assertEqual(fetched_profile.status_code, 200)
        self.assertEqual(fetched_profile.json()["data"]["display_name"], "Ayu Updated")

        fetched_me = self.client.get("/api/v1/me")
        self.assertEqual(fetched_me.status_code, 200)
        self.assertEqual(fetched_me.json()["data"]["id"], str(USER_A))
        self.assertEqual(fetched_me.json()["data"]["profile"]["display_name"], "Ayu Updated")

    def test_profile_rejects_client_supplied_id_and_blank_strings(self) -> None:
        spoof = self.client.put(
            "/api/v1/profile",
            json={"id": str(USER_B), "display_name": "Spoof"},
        )
        self.assertEqual(spoof.status_code, 422)
        self.assertEqual(spoof.json()["error_code"], "VALIDATION_ERROR")

        blank = self.client.put("/api/v1/profile", json={"display_name": "   "})
        self.assertEqual(blank.status_code, 422)
        self.assertEqual(blank.json()["error_code"], "VALIDATION_ERROR")

    def test_unauthenticated_profile_and_consents_return_401(self) -> None:
        unauth_app = create_app()
        unauth_app.dependency_overrides[get_settings] = make_test_settings
        unauth = TestClient(unauth_app)
        for method, path in [
            ("GET", "/api/v1/profile"),
            ("PUT", "/api/v1/profile"),
            ("GET", "/api/v1/consents"),
            ("POST", "/api/v1/consents"),
        ]:
            resp = unauth.request(method, path, json={})
            self.assertEqual(resp.status_code, 401)
            self.assertEqual(resp.json()["error_code"], "UNAUTHORIZED")

    def test_consents_create_list_pagination_validation_and_isolation(self) -> None:
        r1 = self.client.post(
            "/api/v1/consents",
            json={
                "consent_type": "privacy_notice",
                "status": "accepted",
                "policy_version": "1.0",
            },
        )
        self.assertEqual(r1.status_code, 201)
        self.assertEqual(
            set(r1.json()["data"]),
            {"id", "consent_type", "status", "policy_version", "recorded_at"},
        )

        r2 = self.client.post(
            "/api/v1/consents",
            json={
                "consent_type": "guardian_acknowledgement",
                "status": "accepted",
                "policy_version": "1.0",
            },
        )
        self.assertEqual(r2.status_code, 201)

        # Invalid consent type / status / blank policy_version fail closed with 422
        for bad_payload in [
            {"consent_type": "marketing_spam", "status": "accepted", "policy_version": "1.0"},
            {"consent_type": "privacy_notice", "status": "maybe", "policy_version": "1.0"},
            {"consent_type": "privacy_notice", "status": "accepted", "policy_version": "   "},
            {
                "consent_type": "privacy_notice",
                "status": "accepted",
                "policy_version": "1.0",
                "user_id": str(USER_B),
            },
        ]:
            bad = self.client.post("/api/v1/consents", json=bad_payload)
            self.assertEqual(bad.status_code, 422)
            self.assertEqual(bad.json()["error_code"], "VALIDATION_ERROR")

        page1 = self.client.get("/api/v1/consents?page=1&page_size=1")
        self.assertEqual(page1.status_code, 200)
        self.assertEqual(len(page1.json()["data"]), 1)

        all_user_a = self.client.get("/api/v1/consents")
        self.assertEqual(all_user_a.status_code, 200)
        self.assertEqual(len(all_user_a.json()["data"]), 2)

        # User B and Admin cannot see User A's consent records
        self._act_as(USER_B)
        self.assertEqual(self.client.get("/api/v1/consents").json()["data"], [])

        self._act_as(ADMIN_USER, role="admin")
        self.assertEqual(self.client.get("/api/v1/consents").json()["data"], [])

    def test_p11_d08_fail_closed_consent_gate_and_under_18_policy(self) -> None:
        now = datetime(2026, 11, 23, 8, 0, tzinfo=timezone.utc)
        later = datetime(2026, 11, 23, 9, 0, tzinfo=timezone.utc)
        adult_profile = Profile(
            id=USER_A,
            display_name="Ayu",
            education_level="university",
            age_group="18-20",
            created_at=now,
        )
        minor_profile = Profile(
            id=USER_B,
            display_name="Bima",
            education_level="school",
            age_group="17-18",
            created_at=now,
        )
        privacy_accepted = ConsentRecord(
            id=uuid4(),
            consent_type="privacy_notice",
            status="accepted",
            policy_version="1.0",
            recorded_at=now,
        )
        privacy_revoked = ConsentRecord(
            id=uuid4(),
            consent_type="privacy_notice",
            status="revoked",
            policy_version="1.0",
            recorded_at=later,
        )
        guardian_accepted = ConsentRecord(
            id=uuid4(),
            consent_type="guardian_acknowledgement",
            status="accepted",
            policy_version="1.0",
            recorded_at=later,
        )

        # Missing profile fails closed
        no_profile_gate = evaluate_consent_gate(None, [privacy_accepted])
        self.assertFalse(no_profile_gate.is_satisfied)
        self.assertTrue(no_profile_gate.profile_missing)

        # Adult without privacy_notice fails closed
        adult_missing = evaluate_consent_gate(adult_profile, [])
        self.assertFalse(adult_missing.is_satisfied)
        self.assertEqual(adult_missing.missing_consents, ("privacy_notice",))

        # Adult with accepted privacy_notice passes
        adult_ok = evaluate_consent_gate(adult_profile, [privacy_accepted])
        self.assertTrue(adult_ok.is_satisfied)
        self.assertFalse(adult_ok.requires_guardian_acknowledgement)

        # Latest revoked consent re-closes the gate
        adult_revoked = evaluate_consent_gate(adult_profile, [privacy_accepted, privacy_revoked])
        self.assertFalse(adult_revoked.is_satisfied)
        self.assertEqual(adult_revoked.missing_consents, ("privacy_notice",))

        # Under-18 (17-18) with ONLY privacy_notice fails closed (requires guardian acknowledgement)
        minor_blocked = evaluate_consent_gate(minor_profile, [privacy_accepted])
        self.assertFalse(minor_blocked.is_satisfied)
        self.assertTrue(minor_blocked.requires_guardian_acknowledgement)
        self.assertEqual(minor_blocked.missing_consents, ("guardian_acknowledgement",))
        self.assertTrue(minor_blocked.requires_institutional_legal_validation)
        self.assertEqual(minor_blocked.validation_note, UNDER_18_POLICY_VALIDATION_NOTE)

        # Under-18 with both accepted consents satisfies the gate
        minor_ok = evaluate_consent_gate(minor_profile, [privacy_accepted, guardian_accepted])
        self.assertTrue(minor_ok.is_satisfied)
        self.assertEqual(minor_ok.missing_consents, ())
