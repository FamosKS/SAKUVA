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
from app.repositories.periods import create_period as repo_create_period
from app.schemas.periods import PeriodCreate
from tests.support.synthetic_postgrest import SyntheticPostgRESTStore, make_test_settings

USER_A = UUID("10000000-0000-4000-8000-000000000001")
USER_B = UUID("10000000-0000-4000-8000-000000000002")
ADMIN_USER = UUID("10000000-0000-4000-8000-000000000003")


class PeriodsEndpointTests(unittest.TestCase):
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

    def test_period_crud_validation_overlap_and_isolation(self) -> None:
        # Invalid date order -> 422
        invalid_dates = self.client.post(
            "/api/v1/periods",
            json={
                "name": "Invalid",
                "start_date": "2026-11-30",
                "end_date": "2026-11-01",
                "opening_balance": 100000,
            },
        )
        self.assertEqual(invalid_dates.status_code, 422)
        self.assertEqual(invalid_dates.json()["error_code"], "VALIDATION_ERROR")

        # Non-integer Rupiah (float / bool) -> 422
        for bad_balance in (100000.5, True, "100000"):
            bad = self.client.post(
                "/api/v1/periods",
                json={
                    "name": "Bad Balance",
                    "start_date": "2026-11-01",
                    "end_date": "2026-11-30",
                    "opening_balance": bad_balance,
                },
            )
            self.assertEqual(bad.status_code, 422)

        # Create valid November period -> 201
        created = self.client.post(
            "/api/v1/periods",
            json={
                "name": "November 2026",
                "start_date": "2026-11-01",
                "end_date": "2026-11-30",
                "opening_balance": 500000,
            },
        )
        self.assertEqual(created.status_code, 201)
        nov_id = created.json()["data"]["id"]
        self.assertEqual(
            set(created.json()["data"]),
            {"id", "name", "start_date", "end_date", "opening_balance", "status"},
        )
        self.assertEqual(created.json()["data"]["status"], "ACTIVE")

        # Overlapping period -> 409 CONFLICT
        overlap = self.client.post(
            "/api/v1/periods",
            json={
                "name": "Mid Nov",
                "start_date": "2026-11-15",
                "end_date": "2026-12-10",
                "opening_balance": 0,
            },
        )
        self.assertEqual(overlap.status_code, 409)
        self.assertEqual(overlap.json()["error_code"], "CONFLICT")

        # Touching boundary (end == start) -> 409 CONFLICT
        touching = self.client.post(
            "/api/v1/periods",
            json={
                "name": "Touching",
                "start_date": "2026-11-30",
                "end_date": "2026-12-15",
                "opening_balance": 0,
            },
        )
        self.assertEqual(touching.status_code, 409)
        self.assertEqual(touching.json()["error_code"], "CONFLICT")

        # Adjacent next-day period -> 201
        dec = self.client.post(
            "/api/v1/periods",
            json={
                "name": "December 2026",
                "start_date": "2026-12-01",
                "end_date": "2026-12-31",
                "opening_balance": 250000,
            },
        )
        self.assertEqual(dec.status_code, 201)
        dec_id = dec.json()["data"]["id"]

        # Self-update (same period dates adjusted safely) -> 200
        self_update = self.client.put(
            f"/api/v1/periods/{nov_id}",
            json={"name": "November Updated", "end_date": "2026-11-29", "status": "CLOSED"},
        )
        self.assertEqual(self_update.status_code, 200)
        self.assertEqual(self_update.json()["data"]["name"], "November Updated")
        self.assertEqual(self_update.json()["data"]["status"], "CLOSED")

        # Update causing overlap with December -> 409
        bad_expand = self.client.put(
            f"/api/v1/periods/{nov_id}",
            json={"end_date": "2026-12-01"},
        )
        self.assertEqual(bad_expand.status_code, 409)
        self.assertEqual(bad_expand.json()["error_code"], "CONFLICT")

        # Partial update causing end_date < start_date -> 422
        bad_partial = self.client.put(
            f"/api/v1/periods/{nov_id}",
            json={"end_date": "2026-10-15"},
        )
        self.assertEqual(bad_partial.status_code, 422)
        self.assertEqual(bad_partial.json()["error_code"], "VALIDATION_ERROR")

        # Pagination
        page1 = self.client.get("/api/v1/periods?page=1&page_size=1")
        self.assertEqual(page1.status_code, 200)
        self.assertEqual(len(page1.json()["data"]), 1)

        # User B can create identical dates (per-user isolation) and cannot access User A's periods
        self._act_as(USER_B)
        b_same = self.client.post(
            "/api/v1/periods",
            json={
                "name": "Bima November",
                "start_date": "2026-11-01",
                "end_date": "2026-11-30",
                "opening_balance": 100000,
            },
        )
        self.assertEqual(b_same.status_code, 201)
        self.assertEqual(self.client.get(f"/api/v1/periods/{nov_id}").status_code, 404)
        self.assertEqual(
            self.client.put(f"/api/v1/periods/{nov_id}", json={"name": "Hijack"}).status_code,
            404,
        )
        self.assertEqual(self.client.delete(f"/api/v1/periods/{nov_id}").status_code, 404)

        # Admin cannot see User A's financial periods
        self._act_as(ADMIN_USER, role="admin")
        self.assertEqual(self.client.get("/api/v1/periods").json()["data"], [])
        self.assertEqual(self.client.get(f"/api/v1/periods/{nov_id}").status_code, 404)

        # Owner deletes December period -> 204, second delete -> 404
        self._act_as(USER_A)
        deleted = self.client.delete(f"/api/v1/periods/{dec_id}")
        self.assertEqual(deleted.status_code, 204)
        self.assertEqual(deleted.content, b"")
        self.assertEqual(self.client.delete(f"/api/v1/periods/{dec_id}").status_code, 404)
        self.assertEqual(self.client.get(f"/api/v1/periods/{uuid4()}").status_code, 404)

    def test_concurrent_overlapping_inserts_map_db_23p01_to_conflict_error(self) -> None:
        async def race() -> list[object]:
            payload_1 = PeriodCreate(
                name="Concurrent A",
                start_date=date(2026, 11, 1),
                end_date=date(2026, 11, 15),
                opening_balance=100000,
            )
            payload_2 = PeriodCreate(
                name="Concurrent B",
                start_date=date(2026, 11, 10),
                end_date=date(2026, 11, 25),
                opening_balance=100000,
            )

            async def worker(payload: PeriodCreate):
                async with self.store.build_client(USER_A) as client:
                    return await repo_create_period(client, USER_A, payload)

            return await asyncio.gather(
                worker(payload_1),
                worker(payload_2),
                return_exceptions=True,
            )

        results = asyncio.run(race())
        successes = [r for r in results if not isinstance(r, Exception)]
        conflicts = [r for r in results if isinstance(r, ConflictError)]
        self.assertEqual(len(successes), 1)
        self.assertEqual(len(conflicts), 1)
        self.assertEqual(conflicts[0].status_code, 409)
        self.assertEqual(conflicts[0].error_code, "CONFLICT")
