from __future__ import annotations

import asyncio
from datetime import date
import unittest
from uuid import UUID, uuid4

from fastapi.testclient import TestClient

from app.api.deps import get_postgrest_client, get_principal, get_settings
from app.core.auth import Principal
from app.core.errors import ConflictError
from app.main import create_app
from app.repositories.tracking import call_create_daily_summary
from app.repositories.transactions import create_expense as repo_create_expense
from app.schemas.transactions import ExpenseCreate
from tests.support.synthetic_postgrest import (
    DEFAULT_SYSTEM_CATEGORIES,
    SyntheticPostgRESTStore,
    make_test_settings,
)

USER_A = UUID("10000000-0000-4000-8000-000000000001")
USER_B = UUID("10000000-0000-4000-8000-000000000002")
ADMIN_USER = UUID("10000000-0000-4000-8000-000000000003")

SYSTEM_EXPENSE_FOOD_ID = DEFAULT_SYSTEM_CATEGORIES[0]["id"]


class DailyTrackingAndSummaryTests(unittest.TestCase):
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

    def _create_period(self) -> str:
        resp = self.client.post(
            "/api/v1/periods",
            json={
                "name": "November 2026",
                "start_date": "2026-11-01",
                "end_date": "2026-11-30",
                "opening_balance": 500000,
            },
        )
        self.assertEqual(resp.status_code, 201)
        return resp.json()["data"]["id"]

    def test_unauthenticated_tracking_requests_return_401(self) -> None:
        raw_app = create_app()
        raw_app.dependency_overrides[get_settings] = make_test_settings
        raw_client = TestClient(raw_app)

        for method, path in (
            ("GET", "/api/v1/tracking/days/2026-11-04"),
            ("PUT", "/api/v1/tracking/days/2026-11-04"),
            ("POST", "/api/v1/tracking/days/2026-11-04/summary"),
        ):
            res = raw_client.request(method, path)
            self.assertEqual(res.status_code, 401, msg=f"{method} {path}")
            self.assertEqual(res.json()["error_code"], "UNAUTHORIZED")

    def test_full_state_transition_matrix_validation_and_isolation(self) -> None:
        period_a = self._create_period()

        # Outside all periods: GET -> 404, PUT -> 422, POST summary -> 422
        self.assertEqual(self.client.get("/api/v1/tracking/days/2026-12-15").status_code, 404)
        self.assertEqual(
            self.client.put("/api/v1/tracking/days/2026-12-15", json={"status": "COMPLETE"}).status_code,
            422,
        )
        self.assertEqual(
            self.client.post(
                "/api/v1/tracking/days/2026-12-15/summary",
                json={"period_id": period_a, "total_amount": 20000},
            ).status_code,
            422,
        )

        # Unrecorded day inside period returns UNKNOWN with confirmed_at=None (never coerced to zero)
        unknown_day = self.client.get("/api/v1/tracking/days/2026-11-03")
        self.assertEqual(unknown_day.status_code, 200)
        self.assertEqual(
            unknown_day.json()["data"],
            {"tracking_date": "2026-11-03", "status": "UNKNOWN", "confirmed_at": None},
        )

        # Validation errors: invalid status, extra user_id, bad summary amounts -> 422
        self.assertEqual(
            self.client.put("/api/v1/tracking/days/2026-11-03", json={"status": "BOGUS"}).status_code,
            422,
        )
        self.assertEqual(
            self.client.put(
                "/api/v1/tracking/days/2026-11-03",
                json={"status": "COMPLETE", "user_id": str(USER_B)},
            ).status_code,
            422,
        )
        for bad_amount in (0, -5000, 10000.5, True, "10000"):
            res = self.client.post(
                "/api/v1/tracking/days/2026-11-03/summary",
                json={"period_id": period_a, "total_amount": bad_amount},
            )
            self.assertEqual(res.status_code, 422, msg=f"bad_amount={bad_amount!r}")

        # Direct PUT to DAILY_SUMMARY without summary record -> 409 CONFLICT
        direct_summary_status = self.client.put(
            "/api/v1/tracking/days/2026-11-03",
            json={"status": "DAILY_SUMMARY"},
        )
        self.assertEqual(direct_summary_status.status_code, 409)
        self.assertEqual(direct_summary_status.json()["error_code"], "CONFLICT")

        # UNKNOWN -> NO_SPENDING -> 200 DailyDetailTracking
        no_spend = self.client.put(
            "/api/v1/tracking/days/2026-11-03",
            json={"status": "NO_SPENDING"},
        )
        self.assertEqual(no_spend.status_code, 200)
        ns_data = no_spend.json()["data"]
        self.assertEqual(ns_data["status"], "NO_SPENDING")
        self.assertIsNotNone(ns_data["confirmed_at"])
        self.assertEqual(ns_data["detail_transaction_ids"], [])

        # M-03: direct expense insert onto NO_SPENDING day rejected -> 409 CONFLICT
        exp_on_ns = self.client.post(
            "/api/v1/expenses",
            json={
                "period_id": period_a,
                "category_id": SYSTEM_EXPENSE_FOOD_ID,
                "amount": 10000,
                "transaction_date": "2026-11-03",
            },
        )
        self.assertEqual(exp_on_ns.status_code, 409)

        # M-03: NO_SPENDING -> DAILY_SUMMARY via POST .../summary -> 201
        sum1 = self.client.post(
            "/api/v1/tracking/days/2026-11-03/summary",
            json={
                "period_id": period_a,
                "total_amount": 25000,
                "note": "Daily summary aggregate note",
            },
        )
        self.assertEqual(sum1.status_code, 201)
        sum1_data = sum1.json()["data"]
        self.assertEqual(
            set(sum1_data),
            {"id", "period_id", "tracking_date", "total_amount", "note"},
        )
        self.assertEqual(sum1_data["total_amount"], 25000)
        self.assertEqual(sum1_data["note"], "Daily summary aggregate note")

        # GET /tracking/days/2026-11-03 returns DailySummaryTracking
        get_sum = self.client.get("/api/v1/tracking/days/2026-11-03")
        self.assertEqual(get_sum.status_code, 200)
        get_sum_data = get_sum.json()["data"]
        self.assertEqual(get_sum_data["status"], "DAILY_SUMMARY")
        self.assertEqual(get_sum_data["summary"]["id"], sum1_data["id"])
        self.assertEqual(get_sum_data["summary"]["note"], "Daily summary aggregate note")

        # Update existing DAILY_SUMMARY amount & note via POST .../summary -> preserves ID
        sum2 = self.client.post(
            "/api/v1/tracking/days/2026-11-03/summary",
            json={"period_id": period_a, "total_amount": 32000, "note": "Revised daily total"},
        )
        self.assertEqual(sum2.status_code, 201)
        self.assertEqual(sum2.json()["data"]["id"], sum1_data["id"])
        self.assertEqual(sum2.json()["data"]["total_amount"], 32000)

        # Direct expense on DAILY_SUMMARY date -> 409 CONFLICT
        self.assertEqual(
            self.client.post(
                "/api/v1/expenses",
                json={
                    "period_id": period_a,
                    "category_id": SYSTEM_EXPENSE_FOOD_ID,
                    "amount": 12000,
                    "transaction_date": "2026-11-03",
                    "description": "Blocked detail",
                },
            ).status_code,
            409,
        )

        # DAILY_SUMMARY -> COMPLETE atomically deletes summary, then detail expense succeeds
        to_complete = self.client.put(
            "/api/v1/tracking/days/2026-11-03",
            json={"status": "COMPLETE"},
        )
        self.assertEqual(to_complete.status_code, 200)
        self.assertEqual(to_complete.json()["data"]["status"], "COMPLETE")
        self.assertEqual(to_complete.json()["data"]["detail_transaction_ids"], [])
        self.assertNotIn((str(USER_A), "2026-11-03"), self.store.daily_summaries)

        exp_ok = self.client.post(
            "/api/v1/expenses",
            json={
                "period_id": period_a,
                "category_id": SYSTEM_EXPENSE_FOOD_ID,
                "amount": 15000,
                "transaction_date": "2026-11-03",
                "description": "Ayam geprek detail note",
            },
        )
        self.assertEqual(exp_ok.status_code, 201)
        exp_id = exp_ok.json()["data"]["transaction_id"]

        # COMPLETE with detail expense cannot switch to NO_SPENDING or DAILY_SUMMARY -> 409 (expense preserved)
        self.assertEqual(
            self.client.put("/api/v1/tracking/days/2026-11-03", json={"status": "NO_SPENDING"}).status_code,
            409,
        )
        self.assertEqual(
            self.client.put("/api/v1/tracking/days/2026-11-03", json={"status": "DAILY_SUMMARY"}).status_code,
            409,
        )
        self.assertEqual(
            self.client.post(
                "/api/v1/tracking/days/2026-11-03/summary",
                json={"period_id": period_a, "total_amount": 15000},
            ).status_code,
            409,
        )
        self.assertIn(exp_id, self.store.expenses)

        # P11-D04 Option A: COMPLETE with detail expense -> INCOMPLETE allowed (partial expense preserved)
        to_inc = self.client.put(
            "/api/v1/tracking/days/2026-11-03",
            json={"status": "INCOMPLETE"},
        )
        self.assertEqual(to_inc.status_code, 200)
        self.assertEqual(
            to_inc.json()["data"],
            {"tracking_date": "2026-11-03", "status": "INCOMPLETE", "confirmed_at": None},
        )
        self.assertIn(exp_id, self.store.expenses)

        # INCOMPLETE -> COMPLETE shows detail_transaction_ids=[exp_id]
        back_complete = self.client.put(
            "/api/v1/tracking/days/2026-11-03",
            json={"status": "COMPLETE"},
        )
        self.assertEqual(back_complete.status_code, 200)
        self.assertEqual(back_complete.json()["data"]["detail_transaction_ids"], [exp_id])

        # COMPLETE (0 expenses) -> DAILY_SUMMARY -> UNKNOWN (atomically clears summary)
        self.assertEqual(
            self.client.put("/api/v1/tracking/days/2026-11-10", json={"status": "COMPLETE"}).status_code,
            200,
        )
        self.assertEqual(
            self.client.post(
                "/api/v1/tracking/days/2026-11-10/summary",
                json={"period_id": period_a, "total_amount": 19000, "note": "Rekap 10 Nov"},
            ).status_code,
            201,
        )
        to_unknown = self.client.put(
            "/api/v1/tracking/days/2026-11-10",
            json={"status": "UNKNOWN"},
        )
        self.assertEqual(to_unknown.status_code, 200)
        self.assertEqual(to_unknown.json()["data"]["status"], "UNKNOWN")
        self.assertIsNone(to_unknown.json()["data"]["confirmed_at"])
        self.assertNotIn((str(USER_A), "2026-11-10"), self.store.daily_summaries)

        # Cross-user & admin isolation
        self._act_as(USER_B)
        self.assertEqual(self.client.get("/api/v1/tracking/days/2026-11-03").status_code, 404)
        self.assertEqual(
            self.client.put("/api/v1/tracking/days/2026-11-03", json={"status": "NO_SPENDING"}).status_code,
            422,
        )
        self.assertEqual(
            self.client.post(
                "/api/v1/tracking/days/2026-11-05/summary",
                json={"period_id": period_a, "total_amount": 10000},
            ).status_code,
            404,
        )

        self._act_as(ADMIN_USER, role="admin")
        self.assertEqual(self.client.get("/api/v1/tracking/days/2026-11-03").status_code, 404)
        self.assertEqual(
            self.client.post(
                "/api/v1/tracking/days/2026-11-05/summary",
                json={"period_id": period_a, "total_amount": 10000},
            ).status_code,
            404,
        )

    def test_concurrent_summary_and_expense_preserve_mutual_exclusion(self) -> None:
        period_id = UUID(self._create_period())

        async def race() -> list[object]:
            async def create_sum():
                async with self.store.build_client(USER_A) as client:
                    return await call_create_daily_summary(
                        client,
                        period_id=period_id,
                        tracking_date=date(2026, 11, 12),
                        total_amount=40000,
                        note="Concurrent summary",
                    )

            async def create_exp():
                async with self.store.build_client(USER_A) as client:
                    return await repo_create_expense(
                        client,
                        USER_A,
                        ExpenseCreate(
                            period_id=period_id,
                            category_id=UUID(SYSTEM_EXPENSE_FOOD_ID),
                            amount=15000,
                            transaction_date=date(2026, 11, 12),
                            description="Concurrent detail",
                        ),
                    )

            return await asyncio.gather(create_sum(), create_exp(), return_exceptions=True)

        results = asyncio.run(race())
        successes = [r for r in results if not isinstance(r, Exception)]
        conflicts = [r for r in results if isinstance(r, ConflictError)]
        self.assertEqual(len(successes), 1)
        self.assertEqual(len(conflicts), 1)
        self.assertEqual(conflicts[0].status_code, 409)
        has_sum = (str(USER_A), "2026-11-12") in self.store.daily_summaries
        has_exp = self.store._has_detail_expenses(str(USER_A), "2026-11-12")
        self.assertNotEqual(has_sum, has_exp)
