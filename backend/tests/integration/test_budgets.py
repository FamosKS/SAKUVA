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


class BudgetsEndpointTests(unittest.TestCase):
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

    def _create_period(
        self,
        *,
        name: str = "November 2026",
        start_date: str = "2026-11-01",
        end_date: str = "2026-11-30",
        opening_balance: int = 500000,
    ) -> str:
        resp = self.client.post(
            "/api/v1/periods",
            json={
                "name": name,
                "start_date": start_date,
                "end_date": end_date,
                "opening_balance": opening_balance,
            },
        )
        self.assertEqual(resp.status_code, 201)
        return resp.json()["data"]["id"]

    def test_unauthenticated_budget_requests_return_401(self) -> None:
        raw_app = create_app()
        raw_app.dependency_overrides[get_settings] = make_test_settings
        raw_client = TestClient(raw_app)

        for method, path in (
            ("GET", "/api/v1/budgets"),
            ("POST", "/api/v1/budgets"),
            ("PUT", f"/api/v1/budgets/{uuid4()}"),
            ("DELETE", f"/api/v1/budgets/{uuid4()}"),
        ):
            res = raw_client.request(method, path)
            self.assertEqual(res.status_code, 401, msg=f"{method} {path}")
            self.assertEqual(res.json()["error_code"], "UNAUTHORIZED")

    def test_budget_crud_validation_utilization_and_isolation(self) -> None:
        # Empty user with zero periods returns empty budget list
        empty = self.client.get("/api/v1/budgets")
        self.assertEqual(empty.status_code, 200)
        self.assertEqual(empty.json()["data"], [])

        period_a = self._create_period()

        # Invalid amounts & extra client-supplied user_id -> 422
        for bad_payload in (
            {"period_id": period_a, "budget_amount": 0},
            {"period_id": period_a, "budget_amount": -10000},
            {"period_id": period_a, "budget_amount": 50000.5},
            {"period_id": period_a, "budget_amount": True},
            {"period_id": period_a, "budget_amount": "50000"},
            {"period_id": period_a, "budget_amount": 50000, "user_id": str(USER_B)},
        ):
            res = self.client.post("/api/v1/budgets", json=bad_payload)
            self.assertEqual(res.status_code, 422, msg=f"payload={bad_payload!r}")
            self.assertEqual(res.json()["error_code"], "VALIDATION_ERROR")

        # INCOME category and inactive EXPENSE category rejected -> 422
        self.assertEqual(
            self.client.post(
                "/api/v1/budgets",
                json={
                    "period_id": period_a,
                    "category_id": SYSTEM_INCOME_ALLOWANCE_ID,
                    "budget_amount": 200000,
                },
            ).status_code,
            422,
        )
        custom_cat = self.client.post(
            "/api/v1/categories",
            json={"name": "Arsip", "transaction_type": "EXPENSE"},
        ).json()["data"]["id"]
        self.assertEqual(self.client.delete(f"/api/v1/categories/{custom_cat}").status_code, 204)
        self.assertEqual(
            self.client.post(
                "/api/v1/budgets",
                json={"period_id": period_a, "category_id": custom_cat, "budget_amount": 100000},
            ).status_code,
            422,
        )

        # Missing period or missing category -> 404
        self.assertEqual(
            self.client.post(
                "/api/v1/budgets",
                json={"period_id": str(uuid4()), "budget_amount": 500000},
            ).status_code,
            404,
        )
        self.assertEqual(
            self.client.post(
                "/api/v1/budgets",
                json={"period_id": period_a, "category_id": str(uuid4()), "budget_amount": 100000},
            ).status_code,
            404,
        )

        # Create total-period budget (category_id=None) -> 201
        total_b = self.client.post(
            "/api/v1/budgets",
            json={"period_id": period_a, "category_id": None, "budget_amount": 500000},
        )
        self.assertEqual(total_b.status_code, 201)
        total_data = total_b.json()["data"]
        self.assertEqual(set(total_data), {"id", "period_id", "category_id", "budget_amount"})
        self.assertIsNone(total_data["category_id"])
        total_id = total_data["id"]

        # Duplicate total budget for same period -> 409 CONFLICT
        dup_total = self.client.post(
            "/api/v1/budgets",
            json={"period_id": period_a, "budget_amount": 600000},
        )
        self.assertEqual(dup_total.status_code, 409)
        self.assertEqual(dup_total.json()["error_code"], "CONFLICT")

        # Create Food category budget -> 201, duplicate -> 409
        food_b = self.client.post(
            "/api/v1/budgets",
            json={
                "period_id": period_a,
                "category_id": SYSTEM_EXPENSE_FOOD_ID,
                "budget_amount": 200000,
            },
        )
        self.assertEqual(food_b.status_code, 201)
        food_budget_id = food_b.json()["data"]["id"]
        self.assertEqual(
            self.client.post(
                "/api/v1/budgets",
                json={
                    "period_id": period_a,
                    "category_id": SYSTEM_EXPENSE_FOOD_ID,
                    "budget_amount": 250000,
                },
            ).status_code,
            409,
        )

        # Add detail expenses (Food 50,000 + Transport 12,000 unconfigured) + daily summary 38,000
        self.assertEqual(
            self.client.post(
                "/api/v1/expenses",
                json={
                    "period_id": period_a,
                    "category_id": SYSTEM_EXPENSE_FOOD_ID,
                    "amount": 50000,
                    "transaction_date": "2026-11-04",
                },
            ).status_code,
            201,
        )
        self.assertEqual(
            self.client.post(
                "/api/v1/expenses",
                json={
                    "period_id": period_a,
                    "category_id": SYSTEM_EXPENSE_TRANSPORT_ID,
                    "amount": 12000,
                    "transaction_date": "2026-11-05",
                },
            ).status_code,
            201,
        )
        self.store.seed_daily_summary(
            user_id=USER_A,
            period_id=period_a,
            tracking_date="2026-11-07",
            total_amount=38000,
            note="Rekap harian",
        )

        # GET /api/v1/budgets?period_id=... returns configured + unconfigured read models
        listed = self.client.get(f"/api/v1/budgets?period_id={period_a}")
        self.assertEqual(listed.status_code, 200)
        items = listed.json()["data"]
        self.assertEqual(len(items), 3)

        # Total: actual = 50000 + 12000 + 38000 = 100000 / 500000 = 0.2
        self.assertEqual(items[0]["id"], total_id)
        self.assertIsNone(items[0]["category_id"])
        self.assertTrue(items[0]["configured"])
        self.assertEqual(items[0]["actual_expense"], 100000)
        self.assertAlmostEqual(items[0]["utilization"], 0.2, places=6)

        # Food: actual = 50000 / 200000 = 0.25
        self.assertEqual(items[1]["id"], food_budget_id)
        self.assertEqual(items[1]["category_id"], SYSTEM_EXPENSE_FOOD_ID)
        self.assertTrue(items[1]["configured"])
        self.assertEqual(items[1]["actual_expense"], 50000)
        self.assertAlmostEqual(items[1]["utilization"], 0.25, places=6)

        # Transport (unconfigured): configured=False, budget_amount=None, utilization=None
        self.assertEqual(
            items[2],
            {
                "period_id": period_a,
                "category_id": SYSTEM_EXPENSE_TRANSPORT_ID,
                "configured": False,
                "budget_amount": None,
                "actual_expense": 12000,
                "utilization": None,
            },
        )

        # Pagination
        p2 = self.client.get(f"/api/v1/budgets?period_id={period_a}&page=2&page_size=2")
        self.assertEqual(p2.status_code, 200)
        self.assertEqual(len(p2.json()["data"]), 1)

        # PUT updates budget_amount -> 200; switching food budget to total -> 409; explicit null budget_amount -> 422
        upd = self.client.put(f"/api/v1/budgets/{food_budget_id}", json={"budget_amount": 250000})
        self.assertEqual(upd.status_code, 200)
        self.assertEqual(upd.json()["data"]["budget_amount"], 250000)
        self.assertEqual(
            self.client.put(f"/api/v1/budgets/{food_budget_id}", json={"category_id": None}).status_code,
            409,
        )
        self.assertEqual(
            self.client.put(f"/api/v1/budgets/{food_budget_id}", json={"budget_amount": None}).status_code,
            422,
        )
        self.assertEqual(
            self.client.put(
                f"/api/v1/budgets/{food_budget_id}",
                json={"category_id": SYSTEM_INCOME_ALLOWANCE_ID},
            ).status_code,
            422,
        )

        # Cross-user & admin isolation
        self._act_as(USER_B)
        self.assertEqual(self.client.get("/api/v1/budgets").json()["data"], [])
        self.assertEqual(self.client.get(f"/api/v1/budgets?period_id={period_a}").status_code, 404)
        self.assertEqual(
            self.client.post(
                "/api/v1/budgets",
                json={"period_id": period_a, "budget_amount": 100000},
            ).status_code,
            404,
        )
        self.assertEqual(
            self.client.put(f"/api/v1/budgets/{food_budget_id}", json={"budget_amount": 1}).status_code,
            404,
        )
        self.assertEqual(self.client.delete(f"/api/v1/budgets/{food_budget_id}").status_code, 404)

        self._act_as(ADMIN_USER, role="admin")
        self.assertEqual(self.client.get("/api/v1/budgets").json()["data"], [])
        self.assertEqual(self.client.get(f"/api/v1/budgets?period_id={period_a}").status_code, 404)

        # Owner deletes budget -> 204, second delete -> 404
        self._act_as(USER_A)
        deleted = self.client.delete(f"/api/v1/budgets/{food_budget_id}")
        self.assertEqual(deleted.status_code, 204)
        self.assertEqual(deleted.content, b"")
        self.assertEqual(self.client.delete(f"/api/v1/budgets/{food_budget_id}").status_code, 404)
