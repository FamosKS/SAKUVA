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
SYSTEM_INCOME_ALLOWANCE_ID = DEFAULT_SYSTEM_CATEGORIES[5]["id"]
SYSTEM_INCOME_BONUS_ID = DEFAULT_SYSTEM_CATEGORIES[6]["id"]


class IncomesEndpointTests(unittest.TestCase):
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

    def test_unauthenticated_incomes_requests_return_401(self) -> None:
        raw_app = create_app()
        raw_app.dependency_overrides[get_settings] = make_test_settings
        raw_client = TestClient(raw_app)

        for method, path in (
            ("GET", "/api/v1/incomes"),
            ("POST", "/api/v1/incomes"),
            ("GET", f"/api/v1/incomes/{uuid4()}"),
            ("PUT", f"/api/v1/incomes/{uuid4()}"),
            ("DELETE", f"/api/v1/incomes/{uuid4()}"),
        ):
            res = raw_client.request(method, path)
            self.assertEqual(res.status_code, 401, msg=f"{method} {path}")
            self.assertEqual(res.json()["error_code"], "UNAUTHORIZED")

    def test_income_crud_validation_filters_and_isolation(self) -> None:
        period_a = self._create_period()

        # Invalid Rupiah amounts (<=0, float, bool, string) -> 422
        for bad_amount in (0, -5000, 15000.5, True, "15000"):
            res = self.client.post(
                "/api/v1/incomes",
                json={
                    "period_id": period_a,
                    "category_id": SYSTEM_INCOME_ALLOWANCE_ID,
                    "amount": bad_amount,
                    "transaction_date": "2026-11-02",
                },
            )
            self.assertEqual(res.status_code, 422, msg=f"bad_amount={bad_amount!r}")
            self.assertEqual(res.json()["error_code"], "VALIDATION_ERROR")

        # Client-supplied user_id rejected (extra="forbid") -> 422
        spoofed = self.client.post(
            "/api/v1/incomes",
            json={
                "user_id": str(USER_B),
                "period_id": period_a,
                "category_id": SYSTEM_INCOME_ALLOWANCE_ID,
                "amount": 100000,
                "transaction_date": "2026-11-02",
            },
        )
        self.assertEqual(spoofed.status_code, 422)

        # Wrong category type (EXPENSE instead of INCOME) -> 422
        wrong_cat_type = self.client.post(
            "/api/v1/incomes",
            json={
                "period_id": period_a,
                "category_id": SYSTEM_EXPENSE_FOOD_ID,
                "amount": 100000,
                "transaction_date": "2026-11-02",
            },
        )
        self.assertEqual(wrong_cat_type.status_code, 422)
        self.assertEqual(wrong_cat_type.json()["error_code"], "VALIDATION_ERROR")

        # Inactive INCOME category -> 422
        cat_resp = self.client.post(
            "/api/v1/categories",
            json={"name": "Freelance Lama", "transaction_type": "INCOME"},
        )
        self.assertEqual(cat_resp.status_code, 201)
        inactive_income_cat = cat_resp.json()["data"]["id"]
        self.assertEqual(self.client.delete(f"/api/v1/categories/{inactive_income_cat}").status_code, 204)

        inactive_res = self.client.post(
            "/api/v1/incomes",
            json={
                "period_id": period_a,
                "category_id": inactive_income_cat,
                "amount": 50000,
                "transaction_date": "2026-11-02",
            },
        )
        self.assertEqual(inactive_res.status_code, 422)

        # Date outside period bounds -> 422
        for bad_date in ("2026-10-31", "2026-12-01"):
            out_of_bounds = self.client.post(
                "/api/v1/incomes",
                json={
                    "period_id": period_a,
                    "category_id": SYSTEM_INCOME_ALLOWANCE_ID,
                    "amount": 100000,
                    "transaction_date": bad_date,
                },
            )
            self.assertEqual(out_of_bounds.status_code, 422)

        # Unknown period or category -> 404
        missing_period = self.client.post(
            "/api/v1/incomes",
            json={
                "period_id": str(uuid4()),
                "category_id": SYSTEM_INCOME_ALLOWANCE_ID,
                "amount": 100000,
                "transaction_date": "2026-11-02",
            },
        )
        self.assertEqual(missing_period.status_code, 404)

        missing_cat = self.client.post(
            "/api/v1/incomes",
            json={
                "period_id": period_a,
                "category_id": str(uuid4()),
                "amount": 100000,
                "transaction_date": "2026-11-02",
            },
        )
        self.assertEqual(missing_cat.status_code, 404)

        # Valid income creations -> 201
        inc1 = self.client.post(
            "/api/v1/incomes",
            json={
                "period_id": period_a,
                "category_id": SYSTEM_INCOME_ALLOWANCE_ID,
                "amount": 1000000,
                "transaction_date": "2026-11-01",
                "note": "Monthly allowance",
            },
        )
        self.assertEqual(inc1.status_code, 201)
        data1 = inc1.json()["data"]
        self.assertEqual(
            set(data1),
            {"id", "period_id", "category_id", "amount", "transaction_date", "note", "created_at"},
        )
        self.assertEqual(data1["amount"], 1000000)
        self.assertEqual(data1["note"], "Monthly allowance")
        inc1_id = data1["id"]

        inc2 = self.client.post(
            "/api/v1/incomes",
            json={
                "period_id": period_a,
                "category_id": SYSTEM_INCOME_BONUS_ID,
                "amount": 250000,
                "transaction_date": "2026-11-15",
            },
        )
        self.assertEqual(inc2.status_code, 201)
        inc2_id = inc2.json()["data"]["id"]
        self.assertIsNone(inc2.json()["data"]["note"])

        # List with date range filter, period filter, and pagination
        filtered = self.client.get(
            f"/api/v1/incomes?period_id={period_a}&start_date=2026-11-10&end_date=2026-11-20"
        )
        self.assertEqual(filtered.status_code, 200)
        self.assertEqual([row["id"] for row in filtered.json()["data"]], [inc2_id])

        # Invalid list date range (end < start) -> 422
        bad_range = self.client.get("/api/v1/incomes?start_date=2026-11-20&end_date=2026-11-10")
        self.assertEqual(bad_range.status_code, 422)

        # Pagination + descending date ordering
        page1 = self.client.get("/api/v1/incomes?page=1&page_size=1")
        self.assertEqual(page1.status_code, 200)
        self.assertEqual([row["id"] for row in page1.json()["data"]], [inc2_id])

        # Get by ID -> 200
        fetched = self.client.get(f"/api/v1/incomes/{inc1_id}")
        self.assertEqual(fetched.status_code, 200)
        self.assertEqual(fetched.json()["data"]["id"], inc1_id)

        # Update amount, date, and clear note to null -> 200
        updated = self.client.put(
            f"/api/v1/incomes/{inc1_id}",
            json={"amount": 1100000, "transaction_date": "2026-11-03", "note": None},
        )
        self.assertEqual(updated.status_code, 200)
        self.assertEqual(updated.json()["data"]["amount"], 1100000)
        self.assertEqual(updated.json()["data"]["transaction_date"], "2026-11-03")
        self.assertIsNone(updated.json()["data"]["note"])

        # Reject explicit null for non-nullable update fields -> 422
        null_amount = self.client.put(f"/api/v1/incomes/{inc1_id}", json={"amount": None})
        self.assertEqual(null_amount.status_code, 422)

        # Reject update moving date outside period bounds -> 422
        bad_update_date = self.client.put(
            f"/api/v1/incomes/{inc1_id}",
            json={"transaction_date": "2026-12-05"},
        )
        self.assertEqual(bad_update_date.status_code, 422)

        # Reject update switching to EXPENSE category or incompatible period -> 422
        bad_update_cat = self.client.put(
            f"/api/v1/incomes/{inc1_id}",
            json={"category_id": SYSTEM_EXPENSE_FOOD_ID},
        )
        self.assertEqual(bad_update_cat.status_code, 422)

        period_dec = self._create_period(
            name="December 2026",
            start_date="2026-12-01",
            end_date="2026-12-31",
            opening_balance=0,
        )
        bad_update_period = self.client.put(
            f"/api/v1/incomes/{inc1_id}",
            json={"period_id": period_dec},
        )
        self.assertEqual(bad_update_period.status_code, 422)

        # Empty no-op update returns existing income unchanged -> 200
        noop = self.client.put(f"/api/v1/incomes/{inc1_id}", json={})
        self.assertEqual(noop.status_code, 200)
        self.assertEqual(noop.json()["data"]["amount"], 1100000)

        # Cross-user isolation: User B cannot use User A's period or access User A's incomes
        self._act_as(USER_B)
        self.assertEqual(self.client.get("/api/v1/incomes").json()["data"], [])
        self.assertEqual(self.client.get(f"/api/v1/incomes/{inc1_id}").status_code, 404)
        self.assertEqual(
            self.client.put(f"/api/v1/incomes/{inc1_id}", json={"amount": 999}).status_code,
            404,
        )
        self.assertEqual(self.client.delete(f"/api/v1/incomes/{inc1_id}").status_code, 404)
        foreign_period_post = self.client.post(
            "/api/v1/incomes",
            json={
                "period_id": period_a,
                "category_id": SYSTEM_INCOME_ALLOWANCE_ID,
                "amount": 50000,
                "transaction_date": "2026-11-05",
            },
        )
        self.assertEqual(foreign_period_post.status_code, 404)

        # Admin has zero access to personal income records
        self._act_as(ADMIN_USER, role="admin")
        self.assertEqual(self.client.get("/api/v1/incomes").json()["data"], [])
        self.assertEqual(self.client.get(f"/api/v1/incomes/{inc1_id}").status_code, 404)

        # Owner deletes income -> 204, second delete -> 404
        self._act_as(USER_A)
        deleted = self.client.delete(f"/api/v1/incomes/{inc2_id}")
        self.assertEqual(deleted.status_code, 204)
        self.assertEqual(deleted.content, b"")
        self.assertEqual(self.client.delete(f"/api/v1/incomes/{inc2_id}").status_code, 404)
