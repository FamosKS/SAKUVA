from __future__ import annotations

import unittest
from uuid import UUID, uuid4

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
ADMIN_USER = UUID("10000000-0000-4000-8000-000000000003")

SYSTEM_EXPENSE_FOOD_ID = DEFAULT_SYSTEM_CATEGORIES[0]["id"]
SYSTEM_EXPENSE_TRANSPORT_ID = DEFAULT_SYSTEM_CATEGORIES[1]["id"]
SYSTEM_INCOME_ALLOWANCE_ID = DEFAULT_SYSTEM_CATEGORIES[5]["id"]


class DashboardEndpointTests(unittest.TestCase):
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

    def test_unauthenticated_dashboard_requests_return_401(self) -> None:
        raw_app = create_app()
        raw_app.dependency_overrides[get_settings] = make_test_settings
        raw_client = TestClient(raw_app)

        for path in (
            "/api/v1/dashboard/summary",
            "/api/v1/dashboard/categories",
            "/api/v1/dashboard/trends",
        ):
            res = raw_client.get(path)
            self.assertEqual(res.status_code, 401, msg=path)
            self.assertEqual(res.json()["error_code"], "UNAUTHORIZED")

    def test_empty_dataset_filtering_pagination_conflict_and_isolation(self) -> None:
        # Empty user with 0 periods returns clean zero summary without period_id/opening_balance nulls
        empty_summary = self.client.get("/api/v1/dashboard/summary")
        self.assertEqual(empty_summary.status_code, 200)
        self.assertEqual(
            empty_summary.json()["data"],
            {
                "available_balance": 0,
                "total_income": 0,
                "total_expense": 0,
                "budget_status": [],
                "tracking_status": "UNKNOWN",
            },
        )
        self.assertEqual(self.client.get("/api/v1/dashboard/categories").json()["data"], [])
        self.assertEqual(self.client.get("/api/v1/dashboard/trends").json()["data"], [])

        # Invalid date range -> 422
        self.assertEqual(
            self.client.get("/api/v1/dashboard/categories?start_date=2026-11-20&end_date=2026-11-10").status_code,
            422,
        )
        self.assertEqual(
            self.client.get("/api/v1/dashboard/trends?start_date=2026-11-20&end_date=2026-11-10").status_code,
            422,
        )

        # Create period, income, expenses, daily summary, tracking, and budgets
        period_a = self.client.post(
            "/api/v1/periods",
            json={
                "name": "November 2026",
                "start_date": "2026-11-01",
                "end_date": "2026-11-30",
                "opening_balance": 200000,
            },
        ).json()["data"]["id"]

        self.assertEqual(
            self.client.post(
                "/api/v1/incomes",
                json={
                    "period_id": period_a,
                    "category_id": SYSTEM_INCOME_ALLOWANCE_ID,
                    "amount": 500000,
                    "transaction_date": "2026-11-01",
                },
            ).status_code,
            201,
        )
        self.assertEqual(
            self.client.post(
                "/api/v1/expenses",
                json={
                    "period_id": period_a,
                    "category_id": SYSTEM_EXPENSE_FOOD_ID,
                    "amount": 40000,
                    "transaction_date": "2026-11-02",
                },
            ).status_code,
            201,
        )
        self.assertEqual(
            self.client.put("/api/v1/tracking/days/2026-11-02", json={"status": "COMPLETE"}).status_code,
            200,
        )
        self.assertEqual(
            self.client.post(
                "/api/v1/expenses",
                json={
                    "period_id": period_a,
                    "category_id": SYSTEM_EXPENSE_TRANSPORT_ID,
                    "amount": 15000,
                    "transaction_date": "2026-11-05",
                },
            ).status_code,
            201,
        )
        self.assertEqual(
            self.client.put("/api/v1/tracking/days/2026-11-05", json={"status": "INCOMPLETE"}).status_code,
            200,
        )
        self.assertEqual(
            self.client.put("/api/v1/tracking/days/2026-11-06", json={"status": "NO_SPENDING"}).status_code,
            200,
        )
        self.assertEqual(
            self.client.post(
                "/api/v1/tracking/days/2026-11-07/summary",
                json={"period_id": period_a, "total_amount": 30000, "note": "Summary"},
            ).status_code,
            201,
        )

        # Dashboard summary without period_id selects active period automatically
        summary = self.client.get("/api/v1/dashboard/summary")
        self.assertEqual(summary.status_code, 200)
        sdata = summary.json()["data"]
        self.assertEqual(sdata["period_id"], period_a)
        self.assertEqual(sdata["opening_balance"], 200000)
        self.assertEqual(sdata["total_income"], 500000)
        self.assertEqual(sdata["total_expense"], 85000)  # 40k + 15k + 30k
        self.assertEqual(sdata["available_balance"], 615000)
        self.assertNotIn("safe_to_spend", sdata)  # P11-D03 Option B

        # Category filtering + pagination
        cats_all = self.client.get(f"/api/v1/dashboard/categories?period_id={period_a}").json()["data"]
        self.assertEqual(
            [(c["category_id"], c["total_amount"]) for c in cats_all],
            [(SYSTEM_EXPENSE_FOOD_ID, 40000), (SYSTEM_EXPENSE_TRANSPORT_ID, 15000)],
        )
        cats_filtered = self.client.get(
            f"/api/v1/dashboard/categories?period_id={period_a}&start_date=2026-11-04&end_date=2026-11-06"
        ).json()["data"]
        self.assertEqual([(c["category_id"], c["total_amount"]) for c in cats_filtered], [(SYSTEM_EXPENSE_TRANSPORT_ID, 15000)])

        # Trends omit INCOMPLETE (11-05) and include COMPLETE (11-02), NO_SPENDING (11-06=0), DAILY_SUMMARY (11-07=30k)
        trends = self.client.get(f"/api/v1/dashboard/trends?period_id={period_a}").json()["data"]
        self.assertEqual(
            trends,
            [
                {"date": "2026-11-02", "total_expense": 40000},
                {"date": "2026-11-06", "total_expense": 0},
                {"date": "2026-11-07", "total_expense": 30000},
            ],
        )
        trends_p2 = self.client.get(f"/api/v1/dashboard/trends?period_id={period_a}&page=2&page_size=2").json()["data"]
        self.assertEqual(trends_p2, [{"date": "2026-11-07", "total_expense": 30000}])

        # Cross-user & admin isolation
        self._act_as(USER_B)
        self.assertEqual(self.client.get(f"/api/v1/dashboard/summary?period_id={period_a}").status_code, 404)
        self.assertEqual(self.client.get(f"/api/v1/dashboard/categories?period_id={period_a}").status_code, 404)
        self.assertEqual(self.client.get(f"/api/v1/dashboard/trends?period_id={period_a}").status_code, 404)

        self._act_as(ADMIN_USER, role="admin")
        self.assertEqual(self.client.get(f"/api/v1/dashboard/summary?period_id={period_a}").status_code, 404)
        self.assertEqual(self.client.get("/api/v1/dashboard/summary").json()["data"]["total_expense"], 0)

        # Fail closed (409) if corrupted state has both detail expense and daily summary on 2026-11-02
        self._act_as(USER_A)
        self.store.daily_summaries[(str(USER_A), "2026-11-02")] = {
            "id": str(uuid4()),
            "user_id": str(USER_A),
            "period_id": period_a,
            "tracking_date": "2026-11-02",
            "total_amount": 99999,
            "note": "Corrupted conflict",
        }
        for ep in ("/api/v1/dashboard/summary", "/api/v1/dashboard/categories", "/api/v1/dashboard/trends"):
            conflict = self.client.get(f"{ep}?period_id={period_a}")
            self.assertEqual(conflict.status_code, 409, msg=ep)
            self.assertEqual(conflict.json()["error_code"], "CONFLICT")

    def test_dashboard_forwards_only_caller_jwt_and_publishable_key(self) -> None:
        observed_headers: list[dict[str, str]] = []
        original_handle = self.store._handle

        def spy_handle(request):
            observed_headers.append(
                {
                    "authorization": request.headers.get("Authorization", ""),
                    "apikey": request.headers.get("apikey", ""),
                }
            )
            return original_handle(request)

        self.store._handle = spy_handle  # type: ignore[method-assign]
        try:
            period_a = self.client.post(
                "/api/v1/periods",
                json={
                    "name": "Nov",
                    "start_date": "2026-11-01",
                    "end_date": "2026-11-30",
                    "opening_balance": 100000,
                },
            ).json()["data"]["id"]
            observed_headers.clear()
            res = self.client.get(f"/api/v1/dashboard/summary?period_id={period_a}")
            self.assertEqual(res.status_code, 200)
            self.assertGreaterEqual(len(observed_headers), 5)
            for h in observed_headers:
                self.assertEqual(h["authorization"], f"Bearer synthetic-jwt:{USER_A}")
                self.assertEqual(h["apikey"], "synthetic-publishable")
        finally:
            self.store._handle = original_handle  # type: ignore[method-assign]
