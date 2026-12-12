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


class ExpensesEndpointTests(unittest.TestCase):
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

    def test_unauthenticated_expenses_requests_return_401(self) -> None:
        raw_app = create_app()
        raw_app.dependency_overrides[get_settings] = make_test_settings
        raw_client = TestClient(raw_app)

        for method, path in (
            ("GET", "/api/v1/expenses"),
            ("POST", "/api/v1/expenses"),
            ("GET", f"/api/v1/expenses/{uuid4()}"),
            ("PUT", f"/api/v1/expenses/{uuid4()}"),
            ("DELETE", f"/api/v1/expenses/{uuid4()}"),
        ):
            res = raw_client.request(method, path)
            self.assertEqual(res.status_code, 401, msg=f"{method} {path}")
            self.assertEqual(res.json()["error_code"], "UNAUTHORIZED")

    def test_quick_add_description_mapping_validation_and_crud_isolation(self) -> None:
        period_a = self._create_period()

        # Invalid amounts, entry_mode, extra user_id -> 422
        for bad_payload in (
            {
                "period_id": period_a,
                "category_id": SYSTEM_EXPENSE_FOOD_ID,
                "amount": 0,
                "transaction_date": "2026-11-04",
            },
            {
                "period_id": period_a,
                "category_id": SYSTEM_EXPENSE_FOOD_ID,
                "amount": -100,
                "transaction_date": "2026-11-04",
            },
            {
                "period_id": period_a,
                "category_id": SYSTEM_EXPENSE_FOOD_ID,
                "amount": 15000.5,
                "transaction_date": "2026-11-04",
            },
            {
                "period_id": period_a,
                "category_id": SYSTEM_EXPENSE_FOOD_ID,
                "amount": True,
                "transaction_date": "2026-11-04",
            },
            {
                "period_id": period_a,
                "category_id": SYSTEM_EXPENSE_FOOD_ID,
                "amount": 15000,
                "transaction_date": "2026-11-04",
                "entry_mode": "DAILY_SUMMARY",
            },
            {
                "period_id": period_a,
                "category_id": SYSTEM_EXPENSE_FOOD_ID,
                "amount": 15000,
                "transaction_date": "2026-11-04",
                "entry_mode": None,
            },
            {
                "period_id": period_a,
                "category_id": SYSTEM_EXPENSE_FOOD_ID,
                "amount": 15000,
                "transaction_date": "2026-11-04",
                "user_id": str(USER_B),
            },
        ):
            res = self.client.post("/api/v1/expenses", json=bad_payload)
            self.assertEqual(res.status_code, 422, msg=f"bad_payload={bad_payload!r}")
            self.assertEqual(res.json()["error_code"], "VALIDATION_ERROR")

        # INCOME category rejected for expense -> 422
        wrong_cat = self.client.post(
            "/api/v1/expenses",
            json={
                "period_id": period_a,
                "category_id": SYSTEM_INCOME_ALLOWANCE_ID,
                "amount": 15000,
                "transaction_date": "2026-11-04",
            },
        )
        self.assertEqual(wrong_cat.status_code, 422)

        # Inactive EXPENSE category rejected -> 422
        custom_cat = self.client.post(
            "/api/v1/categories",
            json={"name": "Kantin Lama", "transaction_type": "EXPENSE"},
        ).json()["data"]["id"]
        self.assertEqual(self.client.delete(f"/api/v1/categories/{custom_cat}").status_code, 204)
        inactive_res = self.client.post(
            "/api/v1/expenses",
            json={
                "period_id": period_a,
                "category_id": custom_cat,
                "amount": 12000,
                "transaction_date": "2026-11-04",
            },
        )
        self.assertEqual(inactive_res.status_code, 422)

        # Date outside period bounds -> 422
        oob = self.client.post(
            "/api/v1/expenses",
            json={
                "period_id": period_a,
                "category_id": SYSTEM_EXPENSE_FOOD_ID,
                "amount": 12000,
                "transaction_date": "2026-12-01",
            },
        )
        self.assertEqual(oob.status_code, 422)

        # Quick Add minimum fields (defaults entry_mode to QUICK_ADD) -> 201 ExpenseCreated
        quick = self.client.post(
            "/api/v1/expenses",
            json={
                "period_id": period_a,
                "category_id": SYSTEM_EXPENSE_FOOD_ID,
                "amount": 15000,
                "transaction_date": "2026-11-04",
                "description": "Ayam geprek",
            },
        )
        self.assertEqual(quick.status_code, 201)
        created_data = quick.json()["data"]
        self.assertEqual(
            set(created_data),
            {"transaction_id", "amount", "category", "transaction_date", "entry_mode", "created_at"},
        )
        self.assertEqual(created_data["amount"], 15000)
        self.assertEqual(created_data["entry_mode"], "QUICK_ADD")
        self.assertEqual(
            created_data["category"],
            {
                "id": SYSTEM_EXPENSE_FOOD_ID,
                "name": "Makanan & Minuman",
                "transaction_type": "EXPENSE",
                "is_active": True,
                "is_system": True,
            },
        )
        exp1_id = created_data["transaction_id"]

        # Verify description mapped to expense_transactions.note on GET
        fetched = self.client.get(f"/api/v1/expenses/{exp1_id}")
        self.assertEqual(fetched.status_code, 200)
        exp1_detail = fetched.json()["data"]
        self.assertEqual(
            set(exp1_detail),
            {
                "id",
                "period_id",
                "category_id",
                "amount",
                "transaction_date",
                "note",
                "entry_mode",
                "created_at",
            },
        )
        self.assertEqual(exp1_detail["note"], "Ayam geprek")
        self.assertEqual(exp1_detail["entry_mode"], "QUICK_ADD")

        # Partial expense allowed on INCOMPLETE day (P11-D04 Option A) -> 201
        self.store.seed_daily_tracking(
            user_id=USER_A,
            period_id=period_a,
            tracking_date="2026-11-08",
            status="INCOMPLETE",
        )
        exp2 = self.client.post(
            "/api/v1/expenses",
            json={
                "period_id": period_a,
                "category_id": SYSTEM_EXPENSE_TRANSPORT_ID,
                "amount": 7000,
                "transaction_date": "2026-11-08",
                "entry_mode": "MANUAL",
            },
        )
        self.assertEqual(exp2.status_code, 201)
        exp2_id = exp2.json()["data"]["transaction_id"]
        self.assertEqual(exp2.json()["data"]["entry_mode"], "MANUAL")

        # List filtering + pagination + invalid range -> 422
        filtered = self.client.get(
            f"/api/v1/expenses?period_id={period_a}&start_date=2026-11-05&end_date=2026-11-10"
        )
        self.assertEqual(filtered.status_code, 200)
        self.assertEqual([r["id"] for r in filtered.json()["data"]], [exp2_id])
        self.assertEqual(
            self.client.get("/api/v1/expenses?start_date=2026-11-10&end_date=2026-11-05").status_code,
            422,
        )

        # Update expense amount, category, and clear note -> 200
        updated = self.client.put(
            f"/api/v1/expenses/{exp1_id}",
            json={"amount": 18000, "category_id": SYSTEM_EXPENSE_TRANSPORT_ID, "note": None},
        )
        self.assertEqual(updated.status_code, 200)
        self.assertEqual(updated.json()["data"]["amount"], 18000)
        self.assertEqual(updated.json()["data"]["category_id"], SYSTEM_EXPENSE_TRANSPORT_ID)
        self.assertIsNone(updated.json()["data"]["note"])

        # Cross-user isolation: User B & Admin cannot read/mutate/delete User A's expenses
        self._act_as(USER_B)
        self.assertEqual(self.client.get("/api/v1/expenses").json()["data"], [])
        self.assertEqual(self.client.get(f"/api/v1/expenses/{exp1_id}").status_code, 404)
        self.assertEqual(
            self.client.put(f"/api/v1/expenses/{exp1_id}", json={"amount": 1000}).status_code,
            404,
        )
        self.assertEqual(self.client.delete(f"/api/v1/expenses/{exp1_id}").status_code, 404)
        self.assertEqual(
            self.client.post(
                "/api/v1/expenses",
                json={
                    "period_id": period_a,
                    "category_id": SYSTEM_EXPENSE_FOOD_ID,
                    "amount": 5000,
                    "transaction_date": "2026-11-04",
                },
            ).status_code,
            404,
        )

        self._act_as(ADMIN_USER, role="admin")
        self.assertEqual(self.client.get("/api/v1/expenses").status_code, 403)
        self.assertEqual(self.client.get(f"/api/v1/expenses/{exp1_id}").status_code, 403)

        # Delete expense -> 204, second delete -> 404
        self._act_as(USER_A)
        deleted = self.client.delete(f"/api/v1/expenses/{exp2_id}")
        self.assertEqual(deleted.status_code, 204)
        self.assertEqual(deleted.content, b"")
        self.assertEqual(self.client.delete(f"/api/v1/expenses/{exp2_id}").status_code, 404)

    def test_confirmed_template_usage_and_daily_tracking_conflicts(self) -> None:
        period_a = self._create_period()

        # Create owned template (must NOT create any expense)
        tpl = self.client.post(
            "/api/v1/transaction-templates",
            json={
                "name": "Ayam Geprek",
                "category_id": SYSTEM_EXPENSE_FOOD_ID,
                "suggested_amount": 15000,
            },
        )
        self.assertEqual(tpl.status_code, 201)
        tpl_id = tpl.json()["data"]["id"]
        self.assertEqual(len(self.store.expenses), 0)

        # Create a second user's template and verify User A cannot reference it -> 404, no expense saved
        self._act_as(USER_B)
        foreign_tpl_id = self.client.post(
            "/api/v1/transaction-templates",
            json={
                "name": "Kopi Bima",
                "category_id": SYSTEM_EXPENSE_FOOD_ID,
                "suggested_amount": 10000,
            },
        ).json()["data"]["id"]

        self._act_as(USER_A)
        foreign_use = self.client.post(
            "/api/v1/expenses",
            json={
                "period_id": period_a,
                "category_id": SYSTEM_EXPENSE_FOOD_ID,
                "amount": 10000,
                "transaction_date": "2026-11-05",
                "template_id": foreign_tpl_id,
            },
        )
        self.assertEqual(foreign_use.status_code, 404)
        self.assertEqual(len(self.store.expenses), 0)
        self.assertEqual(self.store.templates[foreign_tpl_id]["use_count"], 0)

        # Confirmed expense with owned template_id (user edits amount from 15000 -> 18000) -> 201
        confirmed = self.client.post(
            "/api/v1/expenses",
            json={
                "period_id": period_a,
                "category_id": SYSTEM_EXPENSE_FOOD_ID,
                "amount": 18000,
                "transaction_date": "2026-11-05",
                "description": "Ayam geprek jumbo",
                "template_id": tpl_id,
            },
        )
        self.assertEqual(confirmed.status_code, 201)
        exp_id = confirmed.json()["data"]["transaction_id"]
        self.assertEqual(confirmed.json()["data"]["amount"], 18000)

        # Verify template use_count incremented and last_used_at set; suggested_amount unchanged
        suggestions = self.client.get("/api/v1/transaction-templates/suggestions").json()["data"]
        self.assertEqual(suggestions[0]["id"], tpl_id)
        self.assertEqual(suggestions[0]["use_count"], 1)
        self.assertIsNotNone(suggestions[0]["last_used_at"])
        self.assertEqual(suggestions[0]["suggested_amount"], 15000)

        # Seed DAILY_SUMMARY on 2026-11-07 and NO_SPENDING on 2026-11-06
        self.store.seed_daily_summary(
            user_id=USER_A,
            period_id=period_a,
            tracking_date="2026-11-07",
            total_amount=30000,
            note="Daily summary note preserved",
        )
        self.store.seed_daily_tracking(
            user_id=USER_A,
            period_id=period_a,
            tracking_date="2026-11-06",
            status="NO_SPENDING",
        )

        # POST expense on DAILY_SUMMARY date -> 409 CONFLICT; template use_count must NOT increment
        summary_conflict = self.client.post(
            "/api/v1/expenses",
            json={
                "period_id": period_a,
                "category_id": SYSTEM_EXPENSE_FOOD_ID,
                "amount": 15000,
                "transaction_date": "2026-11-07",
                "description": "Should not touch summary note",
                "template_id": tpl_id,
            },
        )
        self.assertEqual(summary_conflict.status_code, 409)
        self.assertEqual(summary_conflict.json()["error_code"], "CONFLICT")
        self.assertEqual(self.store.templates[tpl_id]["use_count"], 1)
        self.assertEqual(
            self.store.daily_summaries[(str(USER_A), "2026-11-07")]["note"],
            "Daily summary note preserved",
        )

        # POST expense on NO_SPENDING date -> 409 CONFLICT; template use_count must NOT increment
        no_spending_conflict = self.client.post(
            "/api/v1/expenses",
            json={
                "period_id": period_a,
                "category_id": SYSTEM_EXPENSE_FOOD_ID,
                "amount": 10000,
                "transaction_date": "2026-11-06",
                "template_id": tpl_id,
            },
        )
        self.assertEqual(no_spending_conflict.status_code, 409)
        self.assertEqual(no_spending_conflict.json()["error_code"], "CONFLICT")
        self.assertEqual(self.store.templates[tpl_id]["use_count"], 1)

        # PUT moving an existing expense date onto DAILY_SUMMARY or NO_SPENDING -> 409 CONFLICT
        for conflict_date in ("2026-11-07", "2026-11-06"):
            move_conflict = self.client.put(
                f"/api/v1/expenses/{exp_id}",
                json={"transaction_date": conflict_date},
            )
            self.assertEqual(move_conflict.status_code, 409, msg=f"date={conflict_date}")
            self.assertEqual(move_conflict.json()["error_code"], "CONFLICT")

        # PUT switching expense to INCOME category -> 422
        wrong_cat_update = self.client.put(
            f"/api/v1/expenses/{exp_id}",
            json={"category_id": SYSTEM_INCOME_ALLOWANCE_ID},
        )
        self.assertEqual(wrong_cat_update.status_code, 422)

        # PUT explicit null on non-nullable field -> 422
        null_update = self.client.put(
            f"/api/v1/expenses/{exp_id}",
            json={"amount": None},
        )
        self.assertEqual(null_update.status_code, 422)

        # Empty no-op update returns existing expense unchanged -> 200
        noop = self.client.put(f"/api/v1/expenses/{exp_id}", json={})
        self.assertEqual(noop.status_code, 200)
        self.assertEqual(noop.json()["data"]["id"], exp_id)

    def test_expenses_postgrest_client_forwards_only_caller_jwt_and_publishable_key(self) -> None:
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
            period_a = self._create_period()
            observed_headers.clear()
            res = self.client.post(
                "/api/v1/expenses",
                json={
                    "period_id": period_a,
                    "category_id": SYSTEM_EXPENSE_FOOD_ID,
                    "amount": 12000,
                    "transaction_date": "2026-11-04",
                    "description": "Bakso",
                },
            )
            self.assertEqual(res.status_code, 201)
            self.assertGreaterEqual(len(observed_headers), 3)
            for headers in observed_headers:
                self.assertEqual(headers["authorization"], f"Bearer synthetic-jwt:{USER_A}")
                self.assertEqual(headers["apikey"], "synthetic-publishable")
        finally:
            self.store._handle = original_handle  # type: ignore[method-assign]
