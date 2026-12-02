from __future__ import annotations

import asyncio
from datetime import date
import unittest
from unittest.mock import patch
from uuid import UUID

from fastapi.testclient import TestClient

from app.api.deps import get_postgrest_client, get_principal, get_settings
from app.core.auth import Principal
from app.main import create_app
from app.services.behavior import analyze_caller_behavior
from tests.support.synthetic_postgrest import SyntheticPostgRESTStore, make_test_settings

USER_A = UUID("10000000-0000-4000-8000-000000000001")
USER_B = UUID("10000000-0000-4000-8000-000000000002")
ADMIN_USER = UUID("10000000-0000-4000-8000-000000000003")
FOOD_CAT = "21000000-0000-4000-8000-000000000001"
TRANSPORT_CAT = "21000000-0000-4000-8000-000000000002"


class BehaviorInsightsIntegrationTests(unittest.TestCase):
    def setUp(self) -> None:
        self.store = SyntheticPostgRESTStore()
        self.app = create_app()
        self.active_principal = Principal(
            user_id=USER_A,
            role="user",
            access_token=f"synthetic-jwt:{USER_A}",
        )

        def override_principal() -> Principal:
            return self.active_principal

        async def override_client():
            async with self.store.build_client(self.active_principal.user_id) as client:
                yield client

        self.app.dependency_overrides[get_settings] = make_test_settings
        self.app.dependency_overrides[get_principal] = override_principal
        self.app.dependency_overrides[get_postgrest_client] = override_client
        self.client = TestClient(self.app)

    def _as(self, user_id: UUID, role: str = "user") -> None:
        self.active_principal = Principal(
            user_id=user_id,
            role=role,
            access_token=f"synthetic-jwt:{user_id}",
        )

    def _create_period(self, start: str = "2026-11-01", end: str = "2026-11-30") -> str:
        resp = self.client.post(
            "/api/v1/periods",
            json={
                "name": "Periode Nov",
                "start_date": start,
                "end_date": end,
                "opening_balance": 1000000,
            },
        )
        self.assertEqual(resp.status_code, 201)
        return resp.json()["data"]["id"]

    def test_analyze_lifecycle_resolve_reactivate_dismiss_and_idempotency(self) -> None:
        period_id = self._create_period("2026-11-01", "2026-11-10")

        # Configure total budget (200k) and Food category budget (100k)
        b_total = self.client.post(
            "/api/v1/budgets",
            json={"period_id": period_id, "category_id": None, "budget_amount": 200000},
        )
        self.assertEqual(b_total.status_code, 201)
        b_food = self.client.post(
            "/api/v1/budgets",
            json={"period_id": period_id, "category_id": FOOD_CAT, "budget_amount": 100000},
        )
        self.assertEqual(b_food.status_code, 201)
        food_budget_id = b_food.json()["data"]["id"]

        # Record 120k Food expense on Nov 2 -> Food BUDGET_EXCEEDED (120k >= 100k)
        # At as_of=Nov 4 (4/10=0.40): Total spending=120k/200k=0.60 -> pace_gap=0.20 (HIGH_SPENDING_PACE)
        exp = self.client.post(
            "/api/v1/expenses",
            json={
                "period_id": period_id,
                "category_id": FOOD_CAT,
                "amount": 120000,
                "transaction_date": "2026-11-02",
                "description": "Makan bareng",
            },
        )
        self.assertEqual(exp.status_code, 201)

        with patch("app.services.behavior.jakarta_today", return_value=date(2026, 11, 4)):
            first_run = self.client.post(
                "/api/v1/intelligence/behavior/analyze",
                json={"period_id": period_id},
            )
            self.assertEqual(first_run.status_code, 200)
            body = first_run.json()
            self.assertTrue(body["success"])
            insights = {item["rule_key"]: item for item in body["data"]}
            self.assertEqual(set(insights.keys()), {"BUDGET_EXCEEDED", "HIGH_SPENDING_PACE"})
            self.assertEqual(insights["BUDGET_EXCEEDED"]["severity"], "CRITICAL")
            self.assertEqual(insights["BUDGET_EXCEEDED"]["status"], "ACTIVE")
            self.assertEqual(insights["BUDGET_EXCEEDED"]["rule_version"], 1)
            self.assertTrue(insights["BUDGET_EXCEEDED"]["recommendation"])
            self.assertEqual(insights["HIGH_SPENDING_PACE"]["severity"], "WARNING")

            pace_id = insights["HIGH_SPENDING_PACE"]["id"]
            exceeded_id = insights["BUDGET_EXCEEDED"]["id"]

            # Re-analyze is idempotent: same IDs, 0 duplicates
            second_run = self.client.post(
                "/api/v1/intelligence/behavior/analyze",
                json={"period_id": period_id},
            )
            self.assertEqual(second_run.status_code, 200)
            self.assertEqual(len(second_run.json()["data"]), 2)
            self.assertEqual(
                {item["id"] for item in second_run.json()["data"]},
                {pace_id, exceeded_id},
            )

            # User dismisses HIGH_SPENDING_PACE via PATCH
            dismissed = self.client.patch(
                f"/api/v1/intelligence/behavior/insights/{pace_id}",
                json={"status": "DISMISSED"},
            )
            self.assertEqual(dismissed.status_code, 200)
            self.assertEqual(dismissed.json()["data"]["status"], "DISMISSED")

            # Re-analyze preserves DISMISSED and returns only ACTIVE insights (BUDGET_EXCEEDED)
            after_dismiss = self.client.post(
                "/api/v1/intelligence/behavior/analyze",
                json={"period_id": period_id},
            )
            self.assertEqual(after_dismiss.status_code, 200)
            self.assertEqual(
                [item["rule_key"] for item in after_dismiss.json()["data"]],
                ["BUDGET_EXCEEDED"],
            )

            # Raise Food budget to 150k -> BUDGET_EXCEEDED clears -> auto-transitions to RESOLVED
            raise_budget = self.client.put(
                f"/api/v1/budgets/{food_budget_id}",
                json={"budget_amount": 150000},
            )
            self.assertEqual(raise_budget.status_code, 200)

            after_clear = self.client.post(
                "/api/v1/intelligence/behavior/analyze",
                json={"period_id": period_id},
            )
            self.assertEqual(after_clear.status_code, 200)
            # Total HIGH_SPENDING_PACE is DISMISSED, Food BUDGET_EXCEEDED cleared,
            # while Food pace is 120k/150k=0.80 vs 0.40 -> Food HIGH_SPENDING_PACE triggers!
            active_keys = [
                (i["rule_key"], i["metric_snapshot"]["scope"])
                for i in after_clear.json()["data"]
            ]
            self.assertEqual(active_keys, [("HIGH_SPENDING_PACE", "CATEGORY")])

            # Verify GET /insights returns full history including RESOLVED & DISMISSED
            listed = self.client.get(
                "/api/v1/intelligence/behavior/insights",
                params={"period_id": period_id, "page": 1, "page_size": 20},
            )
            self.assertEqual(listed.status_code, 200)
            by_id = {i["id"]: i for i in listed.json()["data"]}
            self.assertEqual(by_id[exceeded_id]["status"], "RESOLVED")
            self.assertEqual(by_id[pace_id]["status"], "DISMISSED")

            # Add 40k more Food expense (total Food 160k >= 150k) -> RESOLVED reactivates to ACTIVE
            exp2 = self.client.post(
                "/api/v1/expenses",
                json={
                    "period_id": period_id,
                    "category_id": FOOD_CAT,
                    "amount": 40000,
                    "transaction_date": "2026-11-03",
                    "description": "Makan malam",
                },
            )
            self.assertEqual(exp2.status_code, 201)

            reactivated = self.client.post(
                "/api/v1/intelligence/behavior/analyze",
                json={"period_id": period_id},
            )
            self.assertEqual(reactivated.status_code, 200)
            reactivated_by_id = {i["id"]: i for i in reactivated.json()["data"]}
            self.assertIn(exceeded_id, reactivated_by_id)
            self.assertEqual(reactivated_by_id[exceeded_id]["status"], "ACTIVE")
            self.assertEqual(
                reactivated_by_id[exceeded_id]["metric_snapshot"]["actual_spending"],
                160000,
            )

    def test_pagination_filtering_inactive_rule_readability_and_isolation(self) -> None:
        period_a = self._create_period("2026-11-01", "2026-11-10")
        self.client.post(
            "/api/v1/budgets",
            json={"period_id": period_a, "category_id": None, "budget_amount": 100000},
        )
        self.client.post(
            "/api/v1/budgets",
            json={"period_id": period_a, "category_id": FOOD_CAT, "budget_amount": 50000},
        )
        self.client.post(
            "/api/v1/expenses",
            json={
                "period_id": period_a,
                "category_id": FOOD_CAT,
                "amount": 120000,
                "transaction_date": "2026-11-02",
            },
        )

        with patch("app.services.behavior.jakarta_today", return_value=date(2026, 11, 5)):
            res = self.client.post(
                "/api/v1/intelligence/behavior/analyze",
                json={"period_id": period_a},
            )
            self.assertEqual(res.status_code, 200)
            self.assertEqual(len(res.json()["data"]), 2)
            first_id = res.json()["data"][0]["id"]

        # Pagination limit works
        page1 = self.client.get(
            "/api/v1/intelligence/behavior/insights",
            params={"period_id": period_a, "page": 1, "page_size": 1},
        )
        self.assertEqual(page1.status_code, 200)
        self.assertEqual(len(page1.json()["data"]), 1)

        # Deactivate BUDGET_EXCEEDED rule -> historical insight remains 100% readable!
        self.store.behavior_rules["c1000000-0000-4000-8000-000000000001"]["is_active"] = False
        listed_after_deactivate = self.client.get(
            "/api/v1/intelligence/behavior/insights",
            params={"period_id": period_a},
        )
        self.assertEqual(listed_after_deactivate.status_code, 200)
        for item in listed_after_deactivate.json()["data"]:
            self.assertEqual(item["rule_key"], "BUDGET_EXCEEDED")
            self.assertEqual(item["rule_version"], 1)
            self.assertTrue(item["recommendation"])

        # User B isolation: cannot list, analyze, or patch User A's insights/period
        self._as(USER_B, "user")
        self.assertEqual(
            self.client.get("/api/v1/intelligence/behavior/insights").json()["data"],
            [],
        )
        b_analyze = self.client.post(
            "/api/v1/intelligence/behavior/analyze",
            json={"period_id": period_a},
        )
        self.assertEqual(b_analyze.status_code, 404)
        self.assertEqual(b_analyze.json()["error_code"], "NOT_FOUND")
        b_patch = self.client.patch(
            f"/api/v1/intelligence/behavior/insights/{first_id}",
            json={"status": "RESOLVED"},
        )
        self.assertEqual(b_patch.status_code, 404)

        # Admin denial on personal user insights & period
        self._as(ADMIN_USER, "admin")
        self.assertEqual(
            self.client.get("/api/v1/intelligence/behavior/insights").json()["data"],
            [],
        )
        admin_analyze = self.client.post(
            "/api/v1/intelligence/behavior/analyze",
            json={"period_id": period_a},
        )
        self.assertEqual(admin_analyze.status_code, 404)
        admin_patch = self.client.patch(
            f"/api/v1/intelligence/behavior/insights/{first_id}",
            json={"status": "DISMISSED"},
        )
        self.assertEqual(admin_patch.status_code, 404)

    def test_error_envelopes_401_404_409_422(self) -> None:
        # 401 on fresh app without get_principal override (settings overridden for test env)
        fresh_app = create_app()
        fresh_app.dependency_overrides[get_settings] = make_test_settings
        fresh_client = TestClient(fresh_app)
        for method, path, payload in (
            ("POST", "/api/v1/intelligence/behavior/analyze", {"period_id": "30000000-0000-4000-8000-000000000001"}),
            ("GET", "/api/v1/intelligence/behavior/insights", None),
            ("PATCH", "/api/v1/intelligence/behavior/insights/90000000-0000-4000-8000-000000000001", {"status": "RESOLVED"}),
        ):
            r = fresh_client.request(method, path, json=payload)
            self.assertEqual(r.status_code, 401)
            self.assertEqual(r.json()["error_code"], "UNAUTHORIZED")

        # 422 on invalid status
        bad_status = self.client.patch(
            "/api/v1/intelligence/behavior/insights/90000000-0000-4000-8000-000000000001",
            json={"status": "ACTIVE"},
        )
        self.assertEqual(bad_status.status_code, 422)
        self.assertEqual(bad_status.json()["error_code"], "VALIDATION_ERROR")

        # 409 fail-closed when corrupted detail + daily_summary exist on same date
        period_id = self._create_period("2026-11-01", "2026-11-10")
        self.client.post(
            "/api/v1/expenses",
            json={
                "period_id": period_id,
                "category_id": TRANSPORT_CAT,
                "amount": 20000,
                "transaction_date": "2026-11-02",
            },
        )
        self.store.seed_daily_summary(
            user_id=USER_A,
            period_id=period_id,
            tracking_date="2026-11-02",
            total_amount=20000,
        )
        conflict_resp = self.client.post(
            "/api/v1/intelligence/behavior/analyze",
            json={"period_id": period_id},
        )
        self.assertEqual(conflict_resp.status_code, 409)
        self.assertEqual(conflict_resp.json()["error_code"], "CONFLICT")

    def test_concurrent_analyze_produces_zero_duplicate_active_insights(self) -> None:
        period_id = self._create_period("2026-11-01", "2026-11-10")
        self.client.post(
            "/api/v1/budgets",
            json={"period_id": period_id, "category_id": None, "budget_amount": 100000},
        )
        self.client.post(
            "/api/v1/expenses",
            json={
                "period_id": period_id,
                "category_id": FOOD_CAT,
                "amount": 150000,
                "transaction_date": "2026-11-02",
            },
        )

        async def _run_concurrent() -> list[list]:
            async with (
                self.store.build_client(USER_A) as c1,
                self.store.build_client(USER_A) as c2,
                self.store.build_client(USER_A) as c3,
            ):
                return await asyncio.gather(
                    analyze_caller_behavior(c1, USER_A, UUID(period_id), as_of_date=date(2026, 11, 5)),
                    analyze_caller_behavior(c2, USER_A, UUID(period_id), as_of_date=date(2026, 11, 5)),
                    analyze_caller_behavior(c3, USER_A, UUID(period_id), as_of_date=date(2026, 11, 5)),
                )

        r1, r2, r3 = asyncio.run(_run_concurrent())
        self.assertEqual(len(r1), 1)
        self.assertEqual(len(r2), 1)
        self.assertEqual(len(r3), 1)
        self.assertEqual(len(self.store.behavior_insights), 1)
        self.assertEqual(r1[0].id, r2[0].id)
        self.assertEqual(r2[0].id, r3[0].id)


if __name__ == "__main__":
    unittest.main()
