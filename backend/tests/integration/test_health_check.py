from __future__ import annotations

import unittest
from uuid import UUID

from fastapi.testclient import TestClient

from app.api.deps import get_postgrest_client, get_principal, get_settings
from app.core.auth import Principal
from app.main import create_app
from tests.support.synthetic_postgrest import (
    DEFAULT_SYSTEM_CATEGORIES,
    SyntheticPostgRESTStore,
    make_test_settings,
)

USER_A = UUID("10000000-0000-4000-8000-000000000001")
USER_B = UUID("10000000-0000-4000-8000-000000000002")
ADMIN_ID = UUID("10000000-0000-4000-8000-000000000003")

FOOD_CAT_ID = DEFAULT_SYSTEM_CATEGORIES[0]["id"]
ALLOWANCE_CAT_ID = DEFAULT_SYSTEM_CATEGORIES[5]["id"]


class HealthCheckIntegrationTests(unittest.TestCase):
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

    def _seed_sufficient_period_for_a(self) -> str:
        period_resp = self.client.post(
            "/api/v1/periods",
            json={
                "name": "November 2026",
                "start_date": "2026-11-01",
                "end_date": "2026-11-30",
                "opening_balance": 100000,
            },
        )
        self.assertEqual(period_resp.status_code, 201)
        period_id = period_resp.json()["data"]["id"]

        inc_resp = self.client.post(
            "/api/v1/incomes",
            json={
                "period_id": period_id,
                "category_id": ALLOWANCE_CAT_ID,
                "amount": 500000,
                "transaction_date": "2026-11-01",
            },
        )
        self.assertEqual(inc_resp.status_code, 201)

        for day in range(1, 8):
            date_str = f"2026-11-0{day}"
            exp_resp = self.client.post(
                "/api/v1/expenses",
                json={
                    "period_id": period_id,
                    "category_id": FOOD_CAT_ID,
                    "amount": 25000,
                    "transaction_date": date_str,
                },
            )
            self.assertEqual(exp_resp.status_code, 201)
            trk_resp = self.client.put(
                f"/api/v1/tracking/days/{date_str}",
                json={"status": "COMPLETE"},
            )
            self.assertEqual(trk_resp.status_code, 200)

        b_resp = self.client.post(
            "/api/v1/budgets",
            json={
                "period_id": period_id,
                "category_id": FOOD_CAT_ID,
                "budget_amount": 300000,
            },
        )
        self.assertEqual(b_resp.status_code, 201)
        return period_id

    def test_unauthenticated_returns_401(self) -> None:
        raw_app = create_app()
        raw_app.dependency_overrides[get_settings] = make_test_settings
        raw_client = TestClient(raw_app)
        resp = raw_client.get("/api/v1/intelligence/health-check")
        self.assertEqual(resp.status_code, 401)
        self.assertEqual(resp.json()["error_code"], "UNAUTHORIZED")

    def test_admin_caller_returns_403_forbidden(self) -> None:
        self._seed_sufficient_period_for_a()
        self._act_as(ADMIN_ID, role="admin")
        resp = self.client.get("/api/v1/intelligence/health-check")
        self.assertEqual(resp.status_code, 403)
        self.assertEqual(resp.json()["error_code"], "FORBIDDEN")

    def test_empty_user_returns_unknown_and_suppresses_score(self) -> None:
        resp = self.client.get("/api/v1/intelligence/health-check?as_of_date=2026-11-10")
        self.assertEqual(resp.status_code, 200)
        body = resp.json()
        self.assertTrue(body["success"])
        data = body["data"]
        self.assertEqual(data["algorithm_version"], "HEALTH_CHECK_V1")
        self.assertEqual(data["readiness_status"], "UNKNOWN")
        self.assertTrue(data["score_suppressed"])
        self.assertIsNone(data["overall_score"])
        self.assertIsNone(data["score_band"])

    def test_sufficient_readiness_and_cross_user_isolation(self) -> None:
        period_a = self._seed_sufficient_period_for_a()
        resp_a = self.client.get(
            f"/api/v1/intelligence/health-check?period_id={period_a}&as_of_date=2026-11-08"
        )
        self.assertEqual(resp_a.status_code, 200)
        data = resp_a.json()["data"]
        self.assertEqual(data["readiness_status"], "SUFFICIENT")
        self.assertFalse(data["score_suppressed"])
        self.assertFalse(data["has_limitation_banner"])
        self.assertIsInstance(data["overall_score"], int)
        self.assertEqual(len(data["indicators"]), 5)

        # Verify stateless read-only behavior (no forecasts or insights written)
        self.assertEqual(len(self.store.forecast_runs), 0)
        self.assertEqual(len(self.store.behavior_insights), 0)

        # User B requesting User A's explicit period_id fails closed with 404
        self._act_as(USER_B, role="user")
        resp_b = self.client.get(
            f"/api/v1/intelligence/health-check?period_id={period_a}&as_of_date=2026-11-08"
        )
        self.assertEqual(resp_b.status_code, 404)
        self.assertEqual(resp_b.json()["error_code"], "NOT_FOUND")

    def test_insufficient_and_conflict_409_guards(self) -> None:
        self._act_as(USER_B, role="user")
        p_resp = self.client.post(
            "/api/v1/periods",
            json={
                "name": "Periode B",
                "start_date": "2026-11-01",
                "end_date": "2026-11-30",
                "opening_balance": 200000,
            },
        )
        self.assertEqual(p_resp.status_code, 201)
        period_b = p_resp.json()["data"]["id"]

        for day in range(1, 4):
            date_str = f"2026-11-0{day}"
            r = self.client.put(
                f"/api/v1/tracking/days/{date_str}",
                json={"status": "NO_SPENDING"},
            )
            self.assertEqual(r.status_code, 200)

        resp_ins = self.client.get("/api/v1/intelligence/health-check?as_of_date=2026-11-04")
        self.assertEqual(resp_ins.status_code, 200)
        d_ins = resp_ins.json()["data"]
        self.assertEqual(d_ins["readiness_status"], "INSUFFICIENT")
        self.assertTrue(d_ins["score_suppressed"])
        self.assertIsNone(d_ins["overall_score"])
        self.assertEqual(d_ins["indicators"][0]["key"], "FINANCIAL_CONSISTENCY")
        self.assertEqual(d_ins["indicators"][0]["status"], "EVALUATED")

        # Inject detail + summary conflict on 2026-11-05 -> 409 CONFLICT
        self.store.expenses["51000000-0000-4000-8000-000000000001"] = {
            "id": "51000000-0000-4000-8000-000000000001",
            "user_id": str(USER_B),
            "period_id": period_b,
            "category_id": FOOD_CAT_ID,
            "amount": 15000,
            "transaction_date": "2026-11-05",
            "note": "Konflik",
            "entry_mode": "QUICK_ADD",
            "created_at": "2026-11-05T10:00:00+00:00",
        }
        self.store.daily_summaries["81000000-0000-4000-8000-000000000001"] = {
            "id": "81000000-0000-4000-8000-000000000001",
            "user_id": str(USER_B),
            "period_id": period_b,
            "tracking_date": "2026-11-05",
            "total_amount": 15000,
            "note": "Konflik",
        }
        self.store.daily_tracking[(str(USER_B), "2026-11-05")] = {
            "user_id": str(USER_B),
            "period_id": period_b,
            "tracking_date": "2026-11-05",
            "status": "DAILY_SUMMARY",
            "confirmed_at": "2026-11-05T10:00:00+00:00",
        }
        resp_conflict = self.client.get("/api/v1/intelligence/health-check?as_of_date=2026-11-05")
        self.assertEqual(resp_conflict.status_code, 409)
        self.assertEqual(resp_conflict.json()["error_code"], "CONFLICT")
