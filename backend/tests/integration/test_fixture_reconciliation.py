from __future__ import annotations

import json
from pathlib import Path
import unittest
from uuid import UUID

from fastapi.testclient import TestClient

from app.api.deps import get_postgrest_client, get_principal, get_settings
from app.core.auth import Principal
from app.main import create_app
from tests.support.synthetic_postgrest import SyntheticPostgRESTStore, make_test_settings

FIXTURE_PATH = Path(__file__).resolve().parents[3] / "contracts" / "fixtures" / "f1-02-core.json"

USER_1 = UUID("10000000-0000-4000-8000-000000000001")
USER_2 = UUID("10000000-0000-4000-8000-000000000002")
ADMIN_USER = UUID("10000000-0000-4000-8000-000000000003")

PERIOD_1 = "30000000-0000-4000-8000-000000000001"
PERIOD_2 = "30000000-0000-4000-8000-000000000002"


def _seed_store_from_fixture(store: SyntheticPostgRESTStore) -> dict:
    fixture = json.loads(FIXTURE_PATH.read_text(encoding="utf-8"))
    store.categories.clear()
    for c in fixture["categories"]:
        store.categories[c["id"]] = {
            "id": c["id"],
            "user_id": c["owner_id"],
            "name": c["name"],
            "transaction_type": c["transaction_type"],
            "is_active": c["is_active"],
        }
    for p in fixture["periods"]:
        store.periods[p["id"]] = {
            "id": p["id"],
            "user_id": p["owner_id"],
            "name": p["name"],
            "start_date": p["start_date"],
            "end_date": p["end_date"],
            "opening_balance": p["opening_balance"],
            "status": p["status"],
        }
    for inc in fixture["income_transactions"]:
        store.incomes[inc["id"]] = {
            "id": inc["id"],
            "user_id": inc["owner_id"],
            "period_id": inc["period_id"],
            "category_id": inc["category_id"],
            "amount": inc["amount"],
            "transaction_date": inc["transaction_date"],
            "note": inc.get("note"),
            "created_at": inc["created_at"],
        }
    for exp in fixture["expense_transactions"]:
        store.expenses[exp["id"]] = {
            "id": exp["id"],
            "user_id": exp["owner_id"],
            "period_id": exp["period_id"],
            "category_id": exp["category_id"],
            "amount": exp["amount"],
            "transaction_date": exp["transaction_date"],
            "note": exp.get("note"),
            "entry_mode": exp["entry_mode"],
            "created_at": exp["created_at"],
        }
    for b in fixture["budgets"]:
        store.budgets[b["id"]] = {
            "id": b["id"],
            "user_id": b["owner_id"],
            "period_id": b["period_id"],
            "category_id": b["category_id"],
            "budget_amount": b["budget_amount"],
        }
    for s in fixture["daily_summaries"]:
        store.daily_summaries[(s["owner_id"], s["tracking_date"])] = {
            "id": s["id"],
            "user_id": s["owner_id"],
            "period_id": s["period_id"],
            "tracking_date": s["tracking_date"],
            "total_amount": s["total_amount"],
            "note": s.get("note"),
        }
    for t in fixture["daily_tracking"]:
        store.daily_tracking[(t["owner_id"], t["tracking_date"])] = {
            "id": f"trk-{t['owner_id']}-{t['tracking_date']}",
            "user_id": t["owner_id"],
            "period_id": t["period_id"],
            "tracking_date": t["tracking_date"],
            "status": t["status"],
            "confirmed_at": t["confirmed_at"],
        }
    return fixture


class FixtureReconciliationTests(unittest.TestCase):
    def setUp(self) -> None:
        self.store = SyntheticPostgRESTStore()
        self.fixture = _seed_store_from_fixture(self.store)
        self.app = create_app()
        self.active_principal = Principal(
            user_id=USER_1,
            role="user",
            access_token=f"synthetic-jwt:{USER_1}",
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

    def test_cross_endpoint_reconciliation_matches_f1_02_core_fixture(self) -> None:
        # User 1
        summary = self.client.get(f"/api/v1/dashboard/summary?period_id={PERIOD_1}").json()["data"]
        categories = self.client.get(f"/api/v1/dashboard/categories?period_id={PERIOD_1}").json()["data"]
        trends = self.client.get(f"/api/v1/dashboard/trends?period_id={PERIOD_1}").json()["data"]
        budgets = self.client.get(f"/api/v1/budgets?period_id={PERIOD_1}").json()["data"]

        f_u1 = self.fixture["forecasts"][0]
        self.assertEqual(summary["opening_balance"], 500000)
        self.assertEqual(summary["total_income"], 1000000)
        self.assertEqual(summary["total_expense"], f_u1["actual_expenses_to_date"])
        self.assertEqual(summary["available_balance"], f_u1["current_available_balance"])

        # /budgets and /dashboard/summary.budget_status are identical (single aggregator source of truth)
        self.assertEqual(budgets, summary["budget_status"])
        self.assertEqual(len(budgets), 3)
        self.assertAlmostEqual(budgets[0]["utilization"], 0.27, places=6)
        self.assertAlmostEqual(budgets[1]["utilization"], 0.355, places=6)
        self.assertFalse(budgets[2]["configured"])
        self.assertIsNone(budgets[2]["budget_amount"])
        self.assertEqual(budgets[2]["actual_expense"], 12000)
        self.assertIsNone(budgets[2]["utilization"])

        # Category totals (83,000) + Daily summaries (52,000) == total_expense (135,000)
        self.assertEqual(
            [(c["category_name"], c["total_amount"]) for c in categories],
            [("Food", 71000), ("Transport", 12000)],
        )
        self.assertEqual(sum(c["total_amount"] for c in categories) + 52000, 135000)

        # 11 confirmed trend points; UNKNOWN (11-03) and INCOMPLETE (11-01, 11-10) excluded
        self.assertEqual(len(trends), 11)
        trend_dates = {t["date"] for t in trends}
        self.assertNotIn("2026-11-01", trend_dates)
        self.assertNotIn("2026-11-03", trend_dates)
        self.assertNotIn("2026-11-10", trend_dates)
        self.assertEqual(sum(t["total_expense"] for t in trends), 135000)

        # User 2 reconciliation + isolation from User 1
        self._act_as(USER_2)
        self.assertEqual(self.client.get(f"/api/v1/dashboard/summary?period_id={PERIOD_1}").status_code, 404)
        u2_summary = self.client.get(f"/api/v1/dashboard/summary?period_id={PERIOD_2}").json()["data"]
        u2_cats = self.client.get(f"/api/v1/dashboard/categories?period_id={PERIOD_2}").json()["data"]
        u2_trends = self.client.get(f"/api/v1/dashboard/trends?period_id={PERIOD_2}").json()["data"]

        f_u2 = self.fixture["forecasts"][1]
        self.assertEqual(u2_summary["total_expense"], f_u2["actual_expenses_to_date"])
        self.assertEqual(u2_summary["available_balance"], f_u2["current_available_balance"])
        self.assertEqual([(c["category_name"], c["total_amount"]) for c in u2_cats], [("Food", 8000)])
        self.assertEqual(u2_trends, [{"date": "2026-11-04", "total_expense": 8000}])

        # Admin cannot view User 1 or User 2 financial data
        self._act_as(ADMIN_USER, role="admin")
        self.assertEqual(self.client.get(f"/api/v1/dashboard/summary?period_id={PERIOD_1}").status_code, 403)
        self.assertEqual(self.client.get(f"/api/v1/dashboard/summary?period_id={PERIOD_2}").status_code, 403)
