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

USER_A = UUID("10000000-0000-4000-8000-000000000001")
USER_B = UUID("10000000-0000-4000-8000-000000000002")
ADMIN_USER = UUID("10000000-0000-4000-8000-000000000003")
FOOD_CAT = "21000000-0000-4000-8000-000000000001"
INCOME_CAT = "21000000-0000-4000-8000-000000000006"
FIXTURE_PATH = Path(__file__).resolve().parents[3] / "contracts" / "fixtures" / "f1-02-core.json"


class ForecastApiIntegrationTests(unittest.TestCase):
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

    def _seed_user_a_fixture_period(self) -> str:
        """Seed User A's f1-02-core.json period, income, budget, expenses, tracking & summaries via API."""
        fixture = json.loads(FIXTURE_PATH.read_text(encoding="utf-8"))
        p = self.client.post(
            "/api/v1/periods",
            json={
                "name": "November 2026",
                "start_date": "2026-10-28",
                "end_date": "2026-11-30",
                "opening_balance": 500000,
            },
        )
        self.assertEqual(p.status_code, 201)
        period_id = p.json()["data"]["id"]

        self.assertEqual(
            self.client.post(
                "/api/v1/budgets",
                json={"period_id": period_id, "category_id": None, "budget_amount": 500000},
            ).status_code,
            201,
        )
        self.assertEqual(
            self.client.post(
                "/api/v1/incomes",
                json={
                    "period_id": period_id,
                    "category_id": INCOME_CAT,
                    "amount": 1000000,
                    "transaction_date": "2026-11-01",
                    "note": "Uang saku",
                },
            ).status_code,
            201,
        )

        # Replay User 1 expenses, daily summaries, and tracking statuses
        for exp in fixture["expense_transactions"]:
            if exp["owner_id"] == str(USER_A):
                r = self.client.post(
                    "/api/v1/expenses",
                    json={
                        "period_id": period_id,
                        "category_id": FOOD_CAT,
                        "amount": exp["amount"],
                        "transaction_date": exp["transaction_date"],
                        "description": exp.get("description", "Belanja"),
                    },
                )
                self.assertEqual(r.status_code, 201)

        for sm in fixture["daily_summaries"]:
            if sm["owner_id"] == str(USER_A):
                r = self.client.post(
                    f"/api/v1/tracking/days/{sm['tracking_date']}/summary",
                    json={
                        "period_id": period_id,
                        "total_amount": sm["total_amount"],
                        "note": sm.get("note"),
                    },
                )
                self.assertEqual(r.status_code, 201)

        for trk in fixture["daily_tracking"]:
            if trk["owner_id"] == str(USER_A) and trk["status"] != "DAILY_SUMMARY":
                r = self.client.put(
                    f"/api/v1/tracking/days/{trk['tracking_date']}",
                    json={"status": trk["status"]},
                )
                self.assertEqual(r.status_code, 200)

        return period_id

    def test_run_latest_history_and_trends_ordering_and_filters(self) -> None:
        period_id = self._seed_user_a_fixture_period()

        # Before any run, /forecast/latest returns 404 NOT_FOUND
        empty_latest = self.client.get("/api/v1/forecast/latest")
        self.assertEqual(empty_latest.status_code, 404)
        self.assertEqual(empty_latest.json()["error_code"], "NOT_FOUND")

        # Run 1: as_of_date = 2026-11-05 (Forecast 3 dataset -> REM-01 / OBS-02 suppresses projections & trend)
        run_nov05 = self.client.post(
            "/api/v1/forecast/run",
            json={"period_id": period_id, "as_of_date": "2026-11-05"},
        )
        self.assertEqual(run_nov05.status_code, 200)
        d_nov05 = run_nov05.json()["data"]
        self.assertEqual(d_nov05["confirmed_days_current_window"], 5)
        self.assertEqual(d_nov05["confirmed_days_previous_window"], 1)
        self.assertEqual(d_nov05["current_ma7"], 10800)
        self.assertIsNone(d_nov05["previous_ma7"])
        self.assertEqual(d_nov05["data_quality"], "LOW")
        self.assertEqual(d_nov05["trend_status"], "INSUFFICIENT_HISTORY")
        self.assertIsNone(d_nov05["trend_change_percent"])
        self.assertEqual(d_nov05["actual_expenses_to_date"], 64000)
        self.assertEqual(d_nov05["current_available_balance"], 1436000)
        self.assertEqual(d_nov05["budget_total"], 500000)
        self.assertEqual(d_nov05["remaining_days"], 25)
        self.assertIsNone(d_nov05["projected_period_expenses"])
        self.assertIsNone(d_nov05["projected_budget_variance"])
        self.assertIsNone(d_nov05["projected_ending_balance"])
        self.assertIsNone(d_nov05["cash_runway_days"])

        # Run 2: as_of_date = 2026-11-11 (Forecast 1 dataset -> eligible, exact 10-decimal reconciliation)
        run_nov11 = self.client.post(
            "/api/v1/forecast/run",
            json={"period_id": period_id, "as_of_date": "2026-11-11"},
        )
        self.assertEqual(run_nov11.status_code, 200)
        d_nov11 = run_nov11.json()["data"]
        self.assertEqual(d_nov11["data_quality"], "MEDIUM")
        self.assertIsNone(d_nov11["trend_status"])
        self.assertEqual(d_nov11["current_ma7"], 13833)
        self.assertEqual(d_nov11["previous_ma7"], 10400)
        self.assertEqual(d_nov11["trend_change_percent"], 33.0128205128)
        self.assertEqual(d_nov11["projected_period_expenses"], 397833)
        self.assertEqual(d_nov11["projected_budget_variance"], -102167)
        self.assertEqual(d_nov11["projected_ending_balance"], 1102167)
        self.assertEqual(d_nov11["cash_runway_days"], 98.6746987952)

        # GET /forecast/latest (with and without optional period_id per P4-D05) returns latest run (Nov 11)
        latest_all = self.client.get("/api/v1/forecast/latest")
        self.assertEqual(latest_all.status_code, 200)
        self.assertEqual(latest_all.json()["data"]["as_of_date"], "2026-11-11")

        latest_scoped = self.client.get(f"/api/v1/forecast/latest?period_id={period_id}")
        self.assertEqual(latest_scoped.status_code, 200)
        self.assertEqual(latest_scoped.json()["data"]["as_of_date"], "2026-11-11")

        # GET /forecast/history returns newest-first (P4-D06 Option A)
        history = self.client.get(f"/api/v1/forecast/history?period_id={period_id}")
        self.assertEqual(history.status_code, 200)
        self.assertEqual(
            [item["as_of_date"] for item in history.json()["data"]],
            ["2026-11-11", "2026-11-05"],
        )

        # GET /forecast/trends returns chronological order (P4-D06 Option A)
        trends = self.client.get(f"/api/v1/forecast/trends?period_id={period_id}")
        self.assertEqual(trends.status_code, 200)
        self.assertEqual(
            [item["as_of_date"] for item in trends.json()["data"]],
            ["2026-11-05", "2026-11-11"],
        )

        # Date range filters & pagination work on both history and trends
        filtered = self.client.get(
            f"/api/v1/forecast/trends?start_date=2026-11-10&end_date=2026-11-12&page=1&page_size=1"
        )
        self.assertEqual(filtered.status_code, 200)
        self.assertEqual([item["as_of_date"] for item in filtered.json()["data"]], ["2026-11-11"])

        # Invalid date range start_date > end_date returns 422
        bad_range = self.client.get("/api/v1/forecast/history?start_date=2026-11-20&end_date=2026-11-01")
        self.assertEqual(bad_range.status_code, 422)
        self.assertEqual(bad_range.json()["error_code"], "VALIDATION_ERROR")

    def test_conflict_409_does_not_persist_forecast_run(self) -> None:
        p = self.client.post(
            "/api/v1/periods",
            json={
                "name": "Periode Konflik",
                "start_date": "2026-11-01",
                "end_date": "2026-11-30",
                "opening_balance": 500000,
            },
        )
        period_id = p.json()["data"]["id"]

        # Create detail expense then inject corrupted daily_summary on same date
        self.assertEqual(
            self.client.post(
                "/api/v1/expenses",
                json={
                    "period_id": period_id,
                    "category_id": FOOD_CAT,
                    "amount": 25000,
                    "transaction_date": "2026-11-02",
                },
            ).status_code,
            201,
        )
        self.store.seed_daily_summary(
            user_id=USER_A,
            period_id=period_id,
            tracking_date="2026-11-02",
            total_amount=25000,
        )

        before_count = len(self.store.forecast_runs)
        resp = self.client.post(
            "/api/v1/forecast/run",
            json={"period_id": period_id, "as_of_date": "2026-11-15"},
        )
        self.assertEqual(resp.status_code, 409)
        self.assertEqual(resp.json()["error_code"], "CONFLICT")
        self.assertEqual(len(self.store.forecast_runs), before_count)

    def test_cross_owner_isolation_admin_403_and_unauthenticated_401(self) -> None:
        period_a = self._seed_user_a_fixture_period()
        self.assertEqual(
            self.client.post(
                "/api/v1/forecast/run",
                json={"period_id": period_a, "as_of_date": "2026-11-11"},
            ).status_code,
            200,
        )

        # User B cannot access User A's period or forecasts
        self._as(USER_B, "user")
        self.assertEqual(
            self.client.post(
                "/api/v1/forecast/run",
                json={"period_id": period_a, "as_of_date": "2026-11-11"},
            ).status_code,
            404,
        )
        self.assertEqual(self.client.get("/api/v1/forecast/latest").status_code, 404)
        self.assertEqual(self.client.get("/api/v1/forecast/history").json()["data"], [])
        self.assertEqual(self.client.get("/api/v1/forecast/trends").json()["data"], [])

        # Admin is explicitly denied (403 FORBIDDEN) on all 4 personal forecast endpoints
        self._as(ADMIN_USER, "admin")
        for method, path, payload in (
            ("POST", "/api/v1/forecast/run", {"period_id": period_a, "as_of_date": "2026-11-11"}),
            ("GET", "/api/v1/forecast/latest", None),
            ("GET", "/api/v1/forecast/history", None),
            ("GET", "/api/v1/forecast/trends", None),
        ):
            r = self.client.request(method, path, json=payload)
            self.assertEqual(r.status_code, 403, f"Admin should receive 403 on {method} {path}")
            self.assertEqual(r.json()["error_code"], "FORBIDDEN")

        # Unauthenticated requests receive 401 UNAUTHORIZED across all 4 endpoints
        fresh_app = create_app()
        fresh_app.dependency_overrides[get_settings] = make_test_settings
        fresh_client = TestClient(fresh_app)
        for method, path, payload in (
            ("POST", "/api/v1/forecast/run", {"period_id": period_a, "as_of_date": "2026-11-11"}),
            ("GET", "/api/v1/forecast/latest", None),
            ("GET", "/api/v1/forecast/history", None),
            ("GET", "/api/v1/forecast/trends", None),
        ):
            r = fresh_client.request(method, path, json=payload)
            self.assertEqual(r.status_code, 401, f"Unauthenticated should receive 401 on {method} {path}")
            self.assertEqual(r.json()["error_code"], "UNAUTHORIZED")

        # Invalid period UUID / as_of_date before period start -> 422
        self._as(USER_A, "user")
        self.assertEqual(
            self.client.post(
                "/api/v1/forecast/run",
                json={"period_id": "not-a-uuid", "as_of_date": "2026-11-11"},
            ).status_code,
            422,
        )
        self.assertEqual(
            self.client.post(
                "/api/v1/forecast/run",
                json={"period_id": period_a, "as_of_date": "2026-10-01"},
            ).status_code,
            422,
        )

    def test_insufficient_data_and_zero_baseline_http_contracts(self) -> None:
        # 1) INSUFFICIENT current window (< 5 confirmed days) over HTTP
        p_insuff = self.client.post(
            "/api/v1/periods",
            json={
                "name": "Periode Minim",
                "start_date": "2026-09-01",
                "end_date": "2026-09-30",
                "opening_balance": 250000,
            },
        )
        self.assertEqual(p_insuff.status_code, 201)
        pid_insuff = p_insuff.json()["data"]["id"]
        self.assertEqual(
            self.client.post(
                "/api/v1/expenses",
                json={
                    "period_id": pid_insuff,
                    "category_id": FOOD_CAT,
                    "amount": 10000,
                    "transaction_date": "2026-09-04",
                },
            ).status_code,
            201,
        )
        self.assertEqual(
            self.client.put(
                "/api/v1/tracking/days/2026-09-04",
                json={"status": "COMPLETE"},
            ).status_code,
            200,
        )
        r_insuff = self.client.post(
            "/api/v1/forecast/run",
            json={"period_id": pid_insuff, "as_of_date": "2026-09-11"},
        )
        self.assertEqual(r_insuff.status_code, 200)
        d_insuff = r_insuff.json()["data"]
        self.assertEqual(d_insuff["data_quality"], "INSUFFICIENT")
        self.assertEqual(d_insuff["trend_status"], "INSUFFICIENT")
        self.assertIsNone(d_insuff["current_ma7"])
        self.assertIsNone(d_insuff["previous_ma7"])
        self.assertIsNone(d_insuff["trend_change_percent"])
        self.assertIsNone(d_insuff["projected_period_expenses"])
        self.assertIsNone(d_insuff["projected_budget_variance"])
        self.assertIsNone(d_insuff["projected_ending_balance"])
        self.assertIsNone(d_insuff["cash_runway_days"])
        self.assertEqual(d_insuff["actual_expenses_to_date"], 10000)
        self.assertEqual(d_insuff["current_available_balance"], 240000)

        # 2) Zero-baseline Case B (both current & previous MA7 == 0, 5 NO_SPENDING days each)
        p_zero = self.client.post(
            "/api/v1/periods",
            json={
                "name": "Periode Nol",
                "start_date": "2026-10-01",
                "end_date": "2026-10-31",
                "opening_balance": 400000,
            },
        )
        self.assertEqual(p_zero.status_code, 201)
        pid_zero = p_zero.json()["data"]["id"]
        self.assertEqual(
            self.client.post(
                "/api/v1/budgets",
                json={"period_id": pid_zero, "category_id": None, "budget_amount": 300000},
            ).status_code,
            201,
        )
        for day in (1, 2, 3, 4, 5, 8, 9, 10, 11, 12):
            self.assertEqual(
                self.client.put(
                    f"/api/v1/tracking/days/2026-10-{day:02d}",
                    json={"status": "NO_SPENDING"},
                ).status_code,
                200,
            )

        r_both0 = self.client.post(
            "/api/v1/forecast/run",
            json={"period_id": pid_zero, "as_of_date": "2026-10-15"},
        )
        self.assertEqual(r_both0.status_code, 200)
        d_both0 = r_both0.json()["data"]
        self.assertEqual(d_both0["data_quality"], "LOW")
        self.assertEqual(d_both0["current_ma7"], 0)
        self.assertEqual(d_both0["previous_ma7"], 0)
        self.assertEqual(d_both0["trend_status"], "NEW_BASELINE")
        self.assertIsNone(d_both0["trend_change_percent"])
        self.assertIsNone(d_both0["projected_period_expenses"])
        self.assertIsNone(d_both0["projected_budget_variance"])
        self.assertIsNone(d_both0["projected_ending_balance"])
        self.assertIsNone(d_both0["cash_runway_days"])
        self.assertEqual(d_both0["actual_expenses_to_date"], 0)
        self.assertEqual(d_both0["current_available_balance"], 400000)
        self.assertTrue(any("Rp0" in item and "projection" in item.lower() for item in d_both0["assumptions"]))

        # 3) Zero-baseline Case A (previous MA7 == 0, current MA7 > 0, both windows eligible -> NEW_BASELINE)
        for day in (15, 16, 17, 18, 19):
            self.assertEqual(
                self.client.post(
                    "/api/v1/expenses",
                    json={
                        "period_id": pid_zero,
                        "category_id": FOOD_CAT,
                        "amount": 20000,
                        "transaction_date": f"2026-10-{day:02d}",
                    },
                ).status_code,
                201,
            )
            self.assertEqual(
                self.client.put(
                    f"/api/v1/tracking/days/2026-10-{day:02d}",
                    json={"status": "COMPLETE"},
                ).status_code,
                200,
            )

        r_newbase = self.client.post(
            "/api/v1/forecast/run",
            json={"period_id": pid_zero, "as_of_date": "2026-10-22"},
        )
        self.assertEqual(r_newbase.status_code, 200)
        d_newbase = r_newbase.json()["data"]
        self.assertEqual(d_newbase["data_quality"], "LOW")
        self.assertEqual(d_newbase["previous_ma7"], 0)
        self.assertEqual(d_newbase["current_ma7"], 20000)
        self.assertEqual(d_newbase["trend_status"], "NEW_BASELINE")
        self.assertIsNone(d_newbase["trend_change_percent"])
        self.assertEqual(d_newbase["remaining_days"], 9)
        self.assertEqual(d_newbase["projected_period_expenses"], 100000 + 20000 * 9)
        self.assertEqual(d_newbase["projected_budget_variance"], 280000 - 300000)
        self.assertEqual(d_newbase["projected_ending_balance"], 300000 - 20000 * 9)
        self.assertEqual(d_newbase["cash_runway_days"], 15.0)

        # 4) Zero-baseline Case B2 (current MA7 == 0, previous MA7 > 0 -> -100.0%, projections null)
        for day in (22, 23, 24, 25, 26):
            self.assertEqual(
                self.client.put(
                    f"/api/v1/tracking/days/2026-10-{day:02d}",
                    json={"status": "NO_SPENDING"},
                ).status_code,
                200,
            )
        r_cur0 = self.client.post(
            "/api/v1/forecast/run",
            json={"period_id": pid_zero, "as_of_date": "2026-10-29"},
        )
        self.assertEqual(r_cur0.status_code, 200)
        d_cur0 = r_cur0.json()["data"]
        self.assertEqual(d_cur0["data_quality"], "LOW")
        self.assertEqual(d_cur0["current_ma7"], 0)
        self.assertEqual(d_cur0["previous_ma7"], 20000)
        self.assertIsNone(d_cur0["trend_status"])
        self.assertEqual(d_cur0["trend_change_percent"], -100.0)
        self.assertIsNone(d_cur0["projected_period_expenses"])
        self.assertIsNone(d_cur0["projected_budget_variance"])
        self.assertIsNone(d_cur0["projected_ending_balance"])
        self.assertIsNone(d_cur0["cash_runway_days"])
        self.assertTrue(any("Rp0" in item and "suppressed" in item.lower() for item in d_cur0["assumptions"]))


if __name__ == "__main__":
    unittest.main()
