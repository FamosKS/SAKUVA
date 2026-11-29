from __future__ import annotations

import json
from pathlib import Path
import unittest
from uuid import UUID

from fastapi.testclient import TestClient

from app.api.deps import get_postgrest_client, get_principal, get_settings
from app.core.auth import Principal
from app.main import create_app
from app.schemas.identity import Profile
from app.schemas.profile import ConsentRecord
from app.services.profile import evaluate_consent_gate
from tests.support.synthetic_postgrest import (
    DEFAULT_SYSTEM_CATEGORIES,
    SyntheticPostgRESTStore,
    make_test_settings,
)

FIXTURE_PATH = Path(__file__).resolve().parents[3] / "contracts" / "fixtures" / "f1-02-core.json"

USER_A = UUID("10000000-0000-4000-8000-000000000001")
USER_B = UUID("10000000-0000-4000-8000-000000000002")
ADMIN_USER = UUID("10000000-0000-4000-8000-000000000003")
USER_C = UUID("10000000-0000-4000-8000-000000000004")

FIXTURE_PERIOD_1 = "30000000-0000-4000-8000-000000000001"
FIXTURE_PERIOD_2 = "30000000-0000-4000-8000-000000000002"

SYSTEM_EXPENSE_FOOD_ID = DEFAULT_SYSTEM_CATEGORIES[0]["id"]
SYSTEM_EXPENSE_TRANSPORT_ID = DEFAULT_SYSTEM_CATEGORIES[1]["id"]
SYSTEM_INCOME_ALLOWANCE_ID = DEFAULT_SYSTEM_CATEGORIES[5]["id"]


def _seed_store_from_core_fixture(store: SyntheticPostgRESTStore) -> dict:
    fixture = json.loads(FIXTURE_PATH.read_text(encoding="utf-8"))
    for category in fixture["categories"]:
        store.categories[category["id"]] = {
            "id": category["id"],
            "user_id": category["owner_id"],
            "name": category["name"],
            "transaction_type": category["transaction_type"],
            "is_active": category["is_active"],
        }
    for period in fixture["periods"]:
        store.periods[period["id"]] = {
            "id": period["id"],
            "user_id": period["owner_id"],
            "name": period["name"],
            "start_date": period["start_date"],
            "end_date": period["end_date"],
            "opening_balance": period["opening_balance"],
            "status": period["status"],
        }
    for income in fixture["income_transactions"]:
        store.incomes[income["id"]] = {
            "id": income["id"],
            "user_id": income["owner_id"],
            "period_id": income["period_id"],
            "category_id": income["category_id"],
            "amount": income["amount"],
            "transaction_date": income["transaction_date"],
            "note": income.get("note"),
            "created_at": income["created_at"],
        }
    for expense in fixture["expense_transactions"]:
        store.expenses[expense["id"]] = {
            "id": expense["id"],
            "user_id": expense["owner_id"],
            "period_id": expense["period_id"],
            "category_id": expense["category_id"],
            "amount": expense["amount"],
            "transaction_date": expense["transaction_date"],
            "note": expense.get("note"),
            "entry_mode": expense["entry_mode"],
            "created_at": expense["created_at"],
        }
    for budget in fixture["budgets"]:
        store.budgets[budget["id"]] = {
            "id": budget["id"],
            "user_id": budget["owner_id"],
            "period_id": budget["period_id"],
            "category_id": budget["category_id"],
            "budget_amount": budget["budget_amount"],
        }
    for summary in fixture["daily_summaries"]:
        store.daily_summaries[(summary["owner_id"], summary["tracking_date"])] = {
            "id": summary["id"],
            "user_id": summary["owner_id"],
            "period_id": summary["period_id"],
            "tracking_date": summary["tracking_date"],
            "total_amount": summary["total_amount"],
            "note": summary.get("note"),
        }
    for tracking in fixture["daily_tracking"]:
        store.daily_tracking[(tracking["owner_id"], tracking["tracking_date"])] = {
            "id": f"trk-{tracking['owner_id']}-{tracking['tracking_date']}",
            "user_id": tracking["owner_id"],
            "period_id": tracking["period_id"],
            "tracking_date": tracking["tracking_date"],
            "status": tracking["status"],
            "confirmed_at": tracking["confirmed_at"],
        }
    return fixture


class Ph02CoreJourneyIntegrationTests(unittest.TestCase):
    """End-to-end PH-02 + F3-01 integration tests over SyntheticPostgRESTStore."""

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

    def _assert_error_envelope(
        self,
        response,
        expected_status: int,
        expected_code: str,
    ) -> dict:
        self.assertEqual(response.status_code, expected_status)
        body = response.json()
        self.assertIs(body.get("success"), False)
        self.assertEqual(body.get("error_code"), expected_code)
        self.assertIsInstance(body.get("message"), str)
        self.assertTrue(body["message"].strip())
        return body

    def _create_november_period(self, opening_balance: int = 500000) -> str:
        res = self.client.post(
            "/api/v1/periods",
            json={
                "name": "November 2026",
                "start_date": "2026-11-01",
                "end_date": "2026-11-30",
                "opening_balance": opening_balance,
            },
        )
        self.assertEqual(res.status_code, 201)
        return res.json()["data"]["id"]

    def test_full_end_to_end_core_financial_journey_adult_user(self) -> None:
        # 1. Pre-onboarding /me returns 404 PROFILE_NOT_FOUND
        self._assert_error_envelope(
            self.client.get("/api/v1/me"),
            404,
            "PROFILE_NOT_FOUND",
        )

        # 2. Idempotent profile upsert for adult student ('19-20')
        profile_payload = {
            "display_name": "Nadia Mahasiswa",
            "education_level": "Mahasiswa",
            "age_group": "19-20",
        }
        profile_create = self.client.put("/api/v1/profile", json=profile_payload)
        self.assertEqual(profile_create.status_code, 200)
        profile_data = profile_create.json()["data"]
        self.assertEqual(profile_data["id"], str(USER_A))
        self.assertEqual(profile_data["display_name"], "Nadia Mahasiswa")
        self.assertEqual(profile_data["education_level"], "Mahasiswa")
        self.assertEqual(profile_data["age_group"], "19-20")

        profile_repeat = self.client.put("/api/v1/profile", json=profile_payload)
        self.assertEqual(profile_repeat.status_code, 200)
        self.assertEqual(profile_repeat.json()["data"]["id"], profile_data["id"])

        me_res = self.client.get("/api/v1/me")
        self.assertEqual(me_res.status_code, 200)
        self.assertEqual(me_res.json()["data"]["profile"]["display_name"], "Nadia Mahasiswa")

        # 3. Record privacy_notice consent and verify list
        consent_res = self.client.post(
            "/api/v1/consents",
            json={
                "consent_type": "privacy_notice",
                "status": "accepted",
                "policy_version": "1.0",
            },
        )
        self.assertEqual(consent_res.status_code, 201)
        consents_list = self.client.get("/api/v1/consents")
        self.assertEqual(consents_list.status_code, 200)
        self.assertEqual(len(consents_list.json()["data"]), 1)
        self.assertEqual(consents_list.json()["data"][0]["consent_type"], "privacy_notice")
        self.assertEqual(consents_list.json()["data"][0]["status"], "accepted")

        # 4. Create financial period and verify overlapping period fails with 409 CONFLICT
        period_id = self._create_november_period(opening_balance=500000)
        overlap_res = self.client.post(
            "/api/v1/periods",
            json={
                "name": "Overlapping Mid-Nov",
                "start_date": "2026-11-15",
                "end_date": "2026-12-15",
                "opening_balance": 100000,
            },
        )
        self._assert_error_envelope(overlap_res, 409, "CONFLICT")

        # 5. Record allowance income using Uang Saku system category
        income_res = self.client.post(
            "/api/v1/incomes",
            json={
                "period_id": period_id,
                "category_id": SYSTEM_INCOME_ALLOWANCE_ID,
                "amount": 1000000,
                "transaction_date": "2026-11-01",
                "note": "Uang saku bulanan",
            },
        )
        self.assertEqual(income_res.status_code, 201)
        self.assertEqual(income_res.json()["data"]["amount"], 1000000)

        # 6. Configure total period budget (400,000) and Food category budget (200,000)
        total_budget_res = self.client.post(
            "/api/v1/budgets",
            json={
                "period_id": period_id,
                "category_id": None,
                "budget_amount": 400000,
            },
        )
        self.assertEqual(total_budget_res.status_code, 201)
        food_budget_res = self.client.post(
            "/api/v1/budgets",
            json={
                "period_id": period_id,
                "category_id": SYSTEM_EXPENSE_FOOD_ID,
                "budget_amount": 200000,
            },
        )
        self.assertEqual(food_budget_res.status_code, 201)

        # 7. Create transaction template (suggestion only: zero expenses created)
        template_res = self.client.post(
            "/api/v1/transaction-templates",
            json={
                "name": "Kopi Kampus",
                "category_id": SYSTEM_EXPENSE_FOOD_ID,
                "suggested_amount": 25000,
            },
        )
        self.assertEqual(template_res.status_code, 201)
        template_data = template_res.json()["data"]
        template_id = template_data["id"]
        self.assertEqual(template_data["use_count"], 0)
        self.assertIsNone(template_data["last_used_at"])
        self.assertEqual(self.client.get("/api/v1/expenses").json()["data"], [])

        suggestions_res = self.client.get("/api/v1/transaction-templates/suggestions")
        self.assertEqual(suggestions_res.status_code, 200)
        self.assertEqual([t["id"] for t in suggestions_res.json()["data"]], [template_id])

        # 8. Confirm QUICK_ADD expense using template_id (description -> note) and verify template telemetry
        exp_1_res = self.client.post(
            "/api/v1/expenses",
            json={
                "period_id": period_id,
                "category_id": SYSTEM_EXPENSE_FOOD_ID,
                "amount": 25000,
                "transaction_date": "2026-11-05",
                "description": "Kopi susu kampus",
                "entry_mode": "QUICK_ADD",
                "template_id": template_id,
            },
        )
        self.assertEqual(exp_1_res.status_code, 201)
        exp_1_id = exp_1_res.json()["data"]["transaction_id"]
        self.assertEqual(exp_1_res.json()["data"]["entry_mode"], "QUICK_ADD")

        templates_after = self.client.get("/api/v1/transaction-templates").json()["data"]
        self.assertEqual(templates_after[0]["use_count"], 1)
        self.assertIsNotNone(templates_after[0]["last_used_at"])

        expenses_after_1 = self.client.get(f"/api/v1/expenses?period_id={period_id}").json()["data"]
        self.assertEqual(len(expenses_after_1), 1)
        self.assertEqual(expenses_after_1[0]["id"], exp_1_id)
        self.assertEqual(expenses_after_1[0]["note"], "Kopi susu kampus")

        # Add second categorized expense (Transport — unconfigured budget category) and confirm both days
        exp_2_res = self.client.post(
            "/api/v1/expenses",
            json={
                "period_id": period_id,
                "category_id": SYSTEM_EXPENSE_TRANSPORT_ID,
                "amount": 12000,
                "transaction_date": "2026-11-06",
                "description": "Ojek ke kampus",
                "entry_mode": "QUICK_ADD",
            },
        )
        self.assertEqual(exp_2_res.status_code, 201)

        self.assertEqual(
            self.client.put("/api/v1/tracking/days/2026-11-05", json={"status": "COMPLETE"}).status_code,
            200,
        )
        self.assertEqual(
            self.client.put("/api/v1/tracking/days/2026-11-06", json={"status": "COMPLETE"}).status_code,
            200,
        )

        # 9. Cross-endpoint dashboard & budget reconciliation (single aggregator parity)
        summary = self.client.get(f"/api/v1/dashboard/summary?period_id={period_id}").json()["data"]
        categories = self.client.get(f"/api/v1/dashboard/categories?period_id={period_id}").json()["data"]
        trends = self.client.get(f"/api/v1/dashboard/trends?period_id={period_id}").json()["data"]
        budgets = self.client.get(f"/api/v1/budgets?period_id={period_id}").json()["data"]

        self.assertEqual(summary["period_id"], period_id)
        self.assertEqual(summary["opening_balance"], 500000)
        self.assertEqual(summary["total_income"], 1000000)
        self.assertEqual(summary["total_expense"], 37000)
        self.assertEqual(summary["available_balance"], 1463000)
        self.assertNotIn("safe_to_spend", summary)
        self.assertEqual(budgets, summary["budget_status"])

        by_category = {item["category_id"]: item for item in budgets}
        self.assertTrue(by_category[None]["configured"])
        self.assertEqual(by_category[None]["budget_amount"], 400000)
        self.assertEqual(by_category[None]["actual_expense"], 37000)
        self.assertAlmostEqual(by_category[None]["utilization"], 37000 / 400000, places=6)

        self.assertTrue(by_category[SYSTEM_EXPENSE_FOOD_ID]["configured"])
        self.assertEqual(by_category[SYSTEM_EXPENSE_FOOD_ID]["budget_amount"], 200000)
        self.assertEqual(by_category[SYSTEM_EXPENSE_FOOD_ID]["actual_expense"], 25000)
        self.assertAlmostEqual(by_category[SYSTEM_EXPENSE_FOOD_ID]["utilization"], 0.125, places=6)

        self.assertFalse(by_category[SYSTEM_EXPENSE_TRANSPORT_ID]["configured"])
        self.assertIsNone(by_category[SYSTEM_EXPENSE_TRANSPORT_ID]["budget_amount"])
        self.assertEqual(by_category[SYSTEM_EXPENSE_TRANSPORT_ID]["actual_expense"], 12000)
        self.assertIsNone(by_category[SYSTEM_EXPENSE_TRANSPORT_ID]["utilization"])

        self.assertEqual(
            [(c["category_id"], c["total_amount"]) for c in categories],
            [(SYSTEM_EXPENSE_FOOD_ID, 25000), (SYSTEM_EXPENSE_TRANSPORT_ID, 12000)],
        )
        self.assertEqual(
            trends,
            [
                {"date": "2026-11-05", "total_expense": 25000},
                {"date": "2026-11-06", "total_expense": 12000},
            ],
        )

    def test_f3_01_daily_tracking_and_anti_double_counting_conflict_safeguards(self) -> None:
        period_id = self._create_november_period(opening_balance=500000)
        self.assertEqual(
            self.client.post(
                "/api/v1/incomes",
                json={
                    "period_id": period_id,
                    "category_id": SYSTEM_INCOME_ALLOWANCE_ID,
                    "amount": 1000000,
                    "transaction_date": "2026-11-01",
                },
            ).status_code,
            201,
        )

        # Detail expenses: 2026-11-05 (COMPLETE) and 2026-11-06 (INCOMPLETE); 2026-11-04 remains UNKNOWN
        self.assertEqual(
            self.client.post(
                "/api/v1/expenses",
                json={
                    "period_id": period_id,
                    "category_id": SYSTEM_EXPENSE_FOOD_ID,
                    "amount": 25000,
                    "transaction_date": "2026-11-05",
                    "description": "Makan siang",
                },
            ).status_code,
            201,
        )
        self.assertEqual(
            self.client.put("/api/v1/tracking/days/2026-11-05", json={"status": "COMPLETE"}).status_code,
            200,
        )
        self.assertEqual(
            self.client.post(
                "/api/v1/expenses",
                json={
                    "period_id": period_id,
                    "category_id": SYSTEM_EXPENSE_TRANSPORT_ID,
                    "amount": 12000,
                    "transaction_date": "2026-11-06",
                    "description": "Bus kota",
                },
            ).status_code,
            201,
        )
        self.assertEqual(
            self.client.put("/api/v1/tracking/days/2026-11-06", json={"status": "INCOMPLETE"}).status_code,
            200,
        )

        # Mark 2026-11-07 NO_SPENDING -> 200; adding expense on 2026-11-07 -> 409 CONFLICT
        ns_res = self.client.put("/api/v1/tracking/days/2026-11-07", json={"status": "NO_SPENDING"})
        self.assertEqual(ns_res.status_code, 200)
        self.assertEqual(ns_res.json()["data"]["status"], "NO_SPENDING")

        exp_on_ns = self.client.post(
            "/api/v1/expenses",
            json={
                "period_id": period_id,
                "category_id": SYSTEM_EXPENSE_FOOD_ID,
                "amount": 10000,
                "transaction_date": "2026-11-07",
            },
        )
        self._assert_error_envelope(exp_on_ns, 409, "CONFLICT")

        # Attempting NO_SPENDING on 2026-11-05 (has detail expense) -> 409 CONFLICT
        ns_on_detail = self.client.put("/api/v1/tracking/days/2026-11-05", json={"status": "NO_SPENDING"})
        self._assert_error_envelope(ns_on_detail, 409, "CONFLICT")

        # Create DAILY_SUMMARY on 2026-11-08 -> 201 and verify GET payload
        summary_create = self.client.post(
            "/api/v1/tracking/days/2026-11-08/summary",
            json={
                "period_id": period_id,
                "total_amount": 52000,
                "note": "Ringkasan harian",
            },
        )
        self.assertEqual(summary_create.status_code, 201)
        summary_id = summary_create.json()["data"]["id"]

        day_8 = self.client.get("/api/v1/tracking/days/2026-11-08")
        self.assertEqual(day_8.status_code, 200)
        day_8_data = day_8.json()["data"]
        self.assertEqual(day_8_data["status"], "DAILY_SUMMARY")
        self.assertEqual(day_8_data["summary"]["id"], summary_id)
        self.assertEqual(day_8_data["summary"]["total_amount"], 52000)
        self.assertEqual(day_8_data["summary"]["note"], "Ringkasan harian")

        # Anti-double-counting: expense on summary date -> 409; summary on detail date -> 409
        exp_on_summary = self.client.post(
            "/api/v1/expenses",
            json={
                "period_id": period_id,
                "category_id": SYSTEM_EXPENSE_FOOD_ID,
                "amount": 15000,
                "transaction_date": "2026-11-08",
            },
        )
        self._assert_error_envelope(exp_on_summary, 409, "CONFLICT")

        summary_on_detail = self.client.post(
            "/api/v1/tracking/days/2026-11-05/summary",
            json={
                "period_id": period_id,
                "total_amount": 25000,
                "note": "Should conflict with detail expense",
            },
        )
        self._assert_error_envelope(summary_on_detail, 409, "CONFLICT")

        # Dashboard totals & trends: details (37k) + summary (52k) = 89k; categories = details only; UNKNOWN/INCOMPLETE excluded
        dash_summary = self.client.get(f"/api/v1/dashboard/summary?period_id={period_id}").json()["data"]
        dash_categories = self.client.get(f"/api/v1/dashboard/categories?period_id={period_id}").json()["data"]
        dash_trends = self.client.get(f"/api/v1/dashboard/trends?period_id={period_id}").json()["data"]

        self.assertEqual(dash_summary["total_expense"], 89000)
        self.assertEqual(dash_summary["available_balance"], 1411000)
        self.assertEqual(sum(c["total_amount"] for c in dash_categories), 37000)
        self.assertEqual(
            dash_trends,
            [
                {"date": "2026-11-05", "total_expense": 25000},
                {"date": "2026-11-07", "total_expense": 0},
                {"date": "2026-11-08", "total_expense": 52000},
            ],
        )
        trend_dates = {point["date"] for point in dash_trends}
        self.assertNotIn("2026-11-04", trend_dates)
        self.assertNotIn("2026-11-06", trend_dates)

    def test_under_18_consent_recording_and_ordering_p11_d08(self) -> None:
        self._act_as(USER_B)
        profile_res = self.client.put(
            "/api/v1/profile",
            json={
                "display_name": "Bima Pelajar",
                "education_level": "SMA",
                "age_group": "17-18",
            },
        )
        self.assertEqual(profile_res.status_code, 200)
        profile = Profile.model_validate(profile_res.json()["data"])

        privacy_res = self.client.post(
            "/api/v1/consents",
            json={
                "consent_type": "privacy_notice",
                "status": "accepted",
                "policy_version": "1.0",
            },
        )
        self.assertEqual(privacy_res.status_code, 201)
        privacy_record = ConsentRecord.model_validate(privacy_res.json()["data"])

        # Under-18 gate fails closed with only privacy_notice
        partial_gate = evaluate_consent_gate(profile, [privacy_record])
        self.assertFalse(partial_gate.is_satisfied)
        self.assertTrue(partial_gate.requires_guardian_acknowledgement)
        self.assertEqual(partial_gate.missing_consents, ("guardian_acknowledgement",))

        guardian_res = self.client.post(
            "/api/v1/consents",
            json={
                "consent_type": "guardian_acknowledgement",
                "status": "accepted",
                "policy_version": "1.0",
            },
        )
        self.assertEqual(guardian_res.status_code, 201)

        consents_res = self.client.get("/api/v1/consents")
        self.assertEqual(consents_res.status_code, 200)
        items = consents_res.json()["data"]
        self.assertEqual(len(items), 2)
        self.assertEqual(
            [item["consent_type"] for item in items],
            ["guardian_acknowledgement", "privacy_notice"],
        )
        self.assertGreaterEqual(
            (items[0]["recorded_at"], items[0]["id"]),
            (items[1]["recorded_at"], items[1]["id"]),
        )

        satisfied_gate = evaluate_consent_gate(
            profile,
            [ConsentRecord.model_validate(item) for item in items],
        )
        self.assertTrue(satisfied_gate.is_satisfied)
        self.assertEqual(satisfied_gate.missing_consents, ())

    def test_user_isolation_system_category_protection_and_admin_financial_denial(self) -> None:
        # Seed User A resources
        period_a = self._create_november_period(opening_balance=500000)
        income_a = self.client.post(
            "/api/v1/incomes",
            json={
                "period_id": period_a,
                "category_id": SYSTEM_INCOME_ALLOWANCE_ID,
                "amount": 750000,
                "transaction_date": "2026-11-01",
            },
        ).json()["data"]["id"]
        expense_a = self.client.post(
            "/api/v1/expenses",
            json={
                "period_id": period_a,
                "category_id": SYSTEM_EXPENSE_FOOD_ID,
                "amount": 20000,
                "transaction_date": "2026-11-05",
                "description": "Private User A expense",
            },
        ).json()["data"]["transaction_id"]
        template_a = self.client.post(
            "/api/v1/transaction-templates",
            json={
                "name": "Sarapan Rutin",
                "category_id": SYSTEM_EXPENSE_FOOD_ID,
                "suggested_amount": 15000,
            },
        ).json()["data"]["id"]
        budget_a = self.client.post(
            "/api/v1/budgets",
            json={
                "period_id": period_a,
                "category_id": SYSTEM_EXPENSE_FOOD_ID,
                "budget_amount": 150000,
            },
        ).json()["data"]["id"]
        self.assertEqual(
            self.client.put("/api/v1/tracking/days/2026-11-07", json={"status": "NO_SPENDING"}).status_code,
            200,
        )

        # User A cannot mutate or delete system categories (403 FORBIDDEN)
        self._assert_error_envelope(
            self.client.put(
                f"/api/v1/categories/{SYSTEM_EXPENSE_FOOD_ID}",
                json={"name": "Renamed System"},
            ),
            403,
            "FORBIDDEN",
        )
        self._assert_error_envelope(
            self.client.delete(f"/api/v1/categories/{SYSTEM_EXPENSE_FOOD_ID}"),
            403,
            "FORBIDDEN",
        )

        # User B cannot read or mutate any of User A's resources
        self._act_as(USER_B)
        self.assertEqual(self.client.get("/api/v1/periods").json()["data"], [])
        self.assertEqual(self.client.get(f"/api/v1/periods/{period_a}").status_code, 404)
        self.assertEqual(
            self.client.put(f"/api/v1/periods/{period_a}", json={"name": "Hijack"}).status_code,
            404,
        )
        self.assertEqual(self.client.delete(f"/api/v1/periods/{period_a}").status_code, 404)

        self.assertEqual(self.client.get("/api/v1/incomes").json()["data"], [])
        self.assertEqual(
            self.client.put(f"/api/v1/incomes/{income_a}", json={"amount": 1}).status_code,
            404,
        )
        self.assertEqual(self.client.delete(f"/api/v1/incomes/{income_a}").status_code, 404)

        self.assertEqual(self.client.get("/api/v1/expenses").json()["data"], [])
        self.assertEqual(
            self.client.put(f"/api/v1/expenses/{expense_a}", json={"amount": 1}).status_code,
            404,
        )
        self.assertEqual(self.client.delete(f"/api/v1/expenses/{expense_a}").status_code, 404)

        self.assertEqual(self.client.get("/api/v1/transaction-templates").json()["data"], [])
        self.assertEqual(
            self.client.patch(
                f"/api/v1/transaction-templates/{template_a}",
                json={"name": "Hijack"},
            ).status_code,
            404,
        )
        self.assertEqual(
            self.client.delete(f"/api/v1/transaction-templates/{template_a}").status_code,
            404,
        )

        self.assertEqual(self.client.get(f"/api/v1/budgets?period_id={period_a}").status_code, 404)
        self.assertEqual(
            self.client.put(f"/api/v1/budgets/{budget_a}", json={"budget_amount": 1}).status_code,
            404,
        )
        self.assertEqual(self.client.delete(f"/api/v1/budgets/{budget_a}").status_code, 404)

        self.assertEqual(self.client.get("/api/v1/tracking/days/2026-11-07").status_code, 404)
        self.assertEqual(
            self.client.post(
                "/api/v1/tracking/days/2026-11-08/summary",
                json={"period_id": period_a, "total_amount": 10000},
            ).status_code,
            404,
        )
        for endpoint in (
            "/api/v1/dashboard/summary",
            "/api/v1/dashboard/categories",
            "/api/v1/dashboard/trends",
        ):
            self.assertEqual(
                self.client.get(f"{endpoint}?period_id={period_a}").status_code,
                404,
                msg=endpoint,
            )

        # Admin cannot access User A's personal financial details
        self._act_as(ADMIN_USER, role="admin")
        for list_endpoint in (
            "/api/v1/periods",
            "/api/v1/incomes",
            "/api/v1/expenses",
            "/api/v1/transaction-templates",
            "/api/v1/consents",
        ):
            res = self.client.get(list_endpoint)
            self.assertEqual(res.status_code, 200, msg=list_endpoint)
            self.assertEqual(res.json()["data"], [], msg=list_endpoint)

        for scoped_endpoint in (
            f"/api/v1/periods/{period_a}",
            f"/api/v1/budgets?period_id={period_a}",
            f"/api/v1/dashboard/summary?period_id={period_a}",
            f"/api/v1/dashboard/categories?period_id={period_a}",
            f"/api/v1/dashboard/trends?period_id={period_a}",
            "/api/v1/tracking/days/2026-11-07",
        ):
            self.assertEqual(
                self.client.get(scoped_endpoint).status_code,
                404,
                msg=scoped_endpoint,
            )

    def test_authentication_and_error_envelope_consistency(self) -> None:
        unauth_app = create_app()
        unauth_app.dependency_overrides[get_settings] = make_test_settings
        unauth_client = TestClient(unauth_app)

        for method, path in (
            ("GET", "/api/v1/profile"),
            ("GET", "/api/v1/periods"),
            ("GET", "/api/v1/expenses"),
            ("GET", "/api/v1/dashboard/summary"),
            ("GET", "/api/v1/tracking/days/2026-11-05"),
        ):
            res = unauth_client.request(method, path)
            self._assert_error_envelope(res, 401, "UNAUTHORIZED")

        period_id = self._create_november_period(opening_balance=100000)
        invalid_expense = self.client.post(
            "/api/v1/expenses",
            json={
                "period_id": period_id,
                "category_id": SYSTEM_EXPENSE_FOOD_ID,
                "amount": 0,
                "transaction_date": "2026-11-05",
            },
        )
        self._assert_error_envelope(invalid_expense, 422, "VALIDATION_ERROR")

    def test_deterministic_f1_02_core_fixture_cross_check(self) -> None:
        fixture = _seed_store_from_core_fixture(self.store)

        # User 1 reconciliation against f1-02-core.json
        self._act_as(USER_A)
        u1_summary = self.client.get(f"/api/v1/dashboard/summary?period_id={FIXTURE_PERIOD_1}").json()["data"]
        u1_categories = self.client.get(f"/api/v1/dashboard/categories?period_id={FIXTURE_PERIOD_1}").json()["data"]
        u1_trends = self.client.get(f"/api/v1/dashboard/trends?period_id={FIXTURE_PERIOD_1}").json()["data"]
        u1_budgets = self.client.get(f"/api/v1/budgets?period_id={FIXTURE_PERIOD_1}").json()["data"]

        f_u1 = fixture["forecasts"][0]
        self.assertEqual(u1_summary["total_expense"], 135000)
        self.assertEqual(u1_summary["total_expense"], f_u1["actual_expenses_to_date"])
        self.assertEqual(u1_summary["available_balance"], 1365000)
        self.assertEqual(u1_summary["available_balance"], f_u1["current_available_balance"])
        self.assertEqual(sum(c["total_amount"] for c in u1_categories), 83000)
        self.assertEqual(sum(c["total_amount"] for c in u1_categories) + 52000, u1_summary["total_expense"])
        self.assertEqual(len(u1_trends), 11)
        self.assertEqual(u1_budgets, u1_summary["budget_status"])

        # User 2 reconciliation against f1-02-core.json
        self._act_as(USER_B)
        u2_summary = self.client.get(f"/api/v1/dashboard/summary?period_id={FIXTURE_PERIOD_2}").json()["data"]
        u2_trends = self.client.get(f"/api/v1/dashboard/trends?period_id={FIXTURE_PERIOD_2}").json()["data"]

        f_u2 = fixture["forecasts"][1]
        self.assertEqual(u2_summary["total_expense"], 8000)
        self.assertEqual(u2_summary["total_expense"], f_u2["actual_expenses_to_date"])
        self.assertEqual(u2_summary["available_balance"], 242000)
        self.assertEqual(u2_summary["available_balance"], f_u2["current_available_balance"])
        self.assertEqual(u2_trends, [{"date": "2026-11-04", "total_expense": 8000}])

        # Independent live journey user (User C) coexists without fixture cross-contamination
        self._act_as(USER_C)
        c_period = self._create_november_period(opening_balance=100000)
        self.assertEqual(
            self.client.post(
                "/api/v1/expenses",
                json={
                    "period_id": c_period,
                    "category_id": SYSTEM_EXPENSE_FOOD_ID,
                    "amount": 15000,
                    "transaction_date": "2026-11-02",
                },
            ).status_code,
            201,
        )
        c_summary = self.client.get(f"/api/v1/dashboard/summary?period_id={c_period}").json()["data"]
        self.assertEqual(c_summary["total_expense"], 15000)
        self.assertEqual(c_summary["available_balance"], 85000)
        self.assertEqual(
            self.client.get(f"/api/v1/dashboard/summary?period_id={FIXTURE_PERIOD_1}").status_code,
            404,
        )


if __name__ == "__main__":
    unittest.main()
