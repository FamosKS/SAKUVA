from __future__ import annotations

import unittest
from uuid import UUID

from fastapi.testclient import TestClient

from app.api.deps import get_postgrest_client, get_principal, get_settings
from app.core.auth import Principal
from app.main import create_app
from tests.support.synthetic_postgrest import (
    SyntheticPostgRESTStore,
    make_test_settings,
)

USER_A = UUID("10000000-0000-4000-8000-000000000001")
USER_B = UUID("10000000-0000-4000-8000-000000000002")
ADMIN_ID = UUID("10000000-0000-4000-8000-000000000003")

STUDENT_ROUTES: list[tuple[str, str]] = [
    ("GET", "/api/v1/periods"),
    ("GET", "/api/v1/categories"),
    ("GET", "/api/v1/incomes"),
    ("GET", "/api/v1/expenses"),
    ("GET", "/api/v1/budgets"),
    ("GET", "/api/v1/transaction-templates"),
    ("GET", "/api/v1/tracking/days/2026-12-03"),
    ("GET", "/api/v1/dashboard/summary"),
    ("GET", "/api/v1/intelligence/behavior/insights"),
    ("GET", "/api/v1/profile"),
    ("GET", "/api/v1/consents"),
    ("GET", "/api/v1/forecast/latest"),
    ("GET", "/api/v1/intelligence/health-check"),
    ("GET", "/api/v1/learning/modules"),
    ("GET", "/api/v1/learning/modules/90000000-0000-4000-8000-000000000001/lessons"),
    ("GET", "/api/v1/learning/contextual"),
    ("GET", "/api/v1/learning/lessons/a0000000-0000-4000-8000-000000000001"),
    ("POST", "/api/v1/learning/lessons/a0000000-0000-4000-8000-000000000001/complete"),
    ("GET", "/api/v1/learning/progress"),
]


class RoleIsolationIntegrationTests(unittest.TestCase):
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

        # Seed User A, User B, Admin profiles and a period owned by User A
        self._act_as(USER_A, "user")
        self.client.put(
            "/api/v1/profile",
            json={"display_name": "Student A", "education_level": "university", "age_group": "18-20"},
        )
        p_resp = self.client.post(
            "/api/v1/periods",
            json={
                "name": "Student A Period",
                "start_date": "2026-11-18",
                "end_date": "2026-12-17",
                "opening_balance": 200000,
            },
        )
        self.assertEqual(p_resp.status_code, 201)
        self.period_a = p_resp.json()["data"]["id"]

        self._act_as(USER_B, "user")
        self.client.put(
            "/api/v1/profile",
            json={"display_name": "Student B", "education_level": "university", "age_group": "18-20"},
        )

        # Seed admin profile directly in store for /api/v1/me check
        self.store.profiles[str(ADMIN_ID)] = {
            "id": str(ADMIN_ID),
            "display_name": "Admin User",
            "education_level": None,
            "age_group": None,
            "created_at": "2026-11-01T00:00:00+00:00",
        }

    def _act_as(self, user_id: UUID, role: object) -> None:
        self.active_principal = Principal(
            user_id=user_id,
            role=role,  # type: ignore[arg-type]
            access_token=f"synthetic-jwt:{user_id}",
        )

    def test_admin_and_non_student_roles_rejected_across_all_student_routers(self) -> None:
        forbidden_roles: list[object] = [
            "admin",
            "ADMIN",
            " admin ",
            "moderator",
            "superadmin",
            "",
            "   ",
            None,
        ]
        for role in forbidden_roles:
            self._act_as(ADMIN_ID, role)
            for method, path in STUDENT_ROUTES:
                with self.subTest(role=role, method=method, path=path):
                    resp = self.client.request(method, path)
                    self.assertEqual(
                        resp.status_code,
                        403,
                        f"{method} {path} for role={role!r}: {resp.text}",
                    )
                    self.assertEqual(resp.json()["error_code"], "FORBIDDEN")

    def test_me_allows_user_and_admin_but_rejects_unknown_blank_or_null_roles(self) -> None:
        self._act_as(USER_A, "user")
        self.assertEqual(self.client.get("/api/v1/me").status_code, 200)

        self._act_as(ADMIN_ID, "admin")
        self.assertEqual(self.client.get("/api/v1/me").status_code, 200)

        for role in ("moderator", "superadmin", "", "   ", None):
            with self.subTest(role=role):
                self._act_as(USER_A, role)
                resp = self.client.get("/api/v1/me")
                self.assertEqual(resp.status_code, 403)

    def test_admin_routes_allow_admin_and_reject_student_and_unknown_roles(self) -> None:
        self._act_as(ADMIN_ID, "admin")
        self.assertEqual(self.client.get("/api/v1/admin/learning/modules").status_code, 200)

        for role in ("user", "moderator", "", "   ", None):
            with self.subTest(role=role):
                self._act_as(USER_A, role)
                resp = self.client.get("/api/v1/admin/learning/modules")
                self.assertEqual(resp.status_code, 403)

    def test_cross_user_isolation_blocks_student_b_from_student_a_period(self) -> None:
        self._act_as(USER_B, "user")

        self.assertEqual(self.client.get(f"/api/v1/periods/{self.period_a}").status_code, 404)
        self.assertEqual(
            self.client.get(f"/api/v1/intelligence/health-check?period_id={self.period_a}").status_code,
            404,
        )
        self.assertEqual(
            self.client.get(f"/api/v1/dashboard/summary?period_id={self.period_a}").status_code,
            404,
        )
