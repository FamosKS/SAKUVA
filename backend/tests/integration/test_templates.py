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


class TemplatesEndpointTests(unittest.TestCase):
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

    def test_unauthenticated_template_requests_return_401(self) -> None:
        raw_app = create_app()
        raw_app.dependency_overrides[get_settings] = make_test_settings
        raw_client = TestClient(raw_app)

        for method, path in (
            ("GET", "/api/v1/transaction-templates"),
            ("POST", "/api/v1/transaction-templates"),
            ("GET", "/api/v1/transaction-templates/suggestions"),
            ("PATCH", f"/api/v1/transaction-templates/{uuid4()}"),
            ("DELETE", f"/api/v1/transaction-templates/{uuid4()}"),
        ):
            res = raw_client.request(method, path)
            self.assertEqual(res.status_code, 401, msg=f"{method} {path}")
            self.assertEqual(res.json()["error_code"], "UNAUTHORIZED")

    def test_template_crud_dedup_validation_and_never_creates_transactions(self) -> None:
        # Invalid inputs: blank name, bad suggested_amount, client-supplied user_id -> 422
        for bad_payload in (
            {"name": "   ", "category_id": SYSTEM_EXPENSE_FOOD_ID},
            {"name": "Kopi", "category_id": SYSTEM_EXPENSE_FOOD_ID, "suggested_amount": 0},
            {"name": "Kopi", "category_id": SYSTEM_EXPENSE_FOOD_ID, "suggested_amount": -1000},
            {"name": "Kopi", "category_id": SYSTEM_EXPENSE_FOOD_ID, "suggested_amount": 12000.5},
            {"name": "Kopi", "category_id": SYSTEM_EXPENSE_FOOD_ID, "suggested_amount": True},
            {"name": "Kopi", "category_id": SYSTEM_EXPENSE_FOOD_ID, "suggested_amount": None},
            {"name": "Kopi", "category_id": SYSTEM_EXPENSE_FOOD_ID, "user_id": str(USER_B)},
        ):
            res = self.client.post("/api/v1/transaction-templates", json=bad_payload)
            self.assertEqual(res.status_code, 422, msg=f"payload={bad_payload!r}")
            self.assertEqual(res.json()["error_code"], "VALIDATION_ERROR")

        # Income category rejected for expense template -> 422
        income_cat = self.client.post(
            "/api/v1/transaction-templates",
            json={
                "name": "Uang Saku",
                "category_id": SYSTEM_INCOME_ALLOWANCE_ID,
                "suggested_amount": 100000,
            },
        )
        self.assertEqual(income_cat.status_code, 422)

        # Inactive EXPENSE category rejected -> 422
        cat_resp = self.client.post(
            "/api/v1/categories",
            json={"name": "Jajan Lama", "transaction_type": "EXPENSE"},
        )
        inactive_cat_id = cat_resp.json()["data"]["id"]
        self.assertEqual(self.client.delete(f"/api/v1/categories/{inactive_cat_id}").status_code, 204)
        inactive_tpl = self.client.post(
            "/api/v1/transaction-templates",
            json={"name": "Cilok", "category_id": inactive_cat_id, "suggested_amount": 5000},
        )
        self.assertEqual(inactive_tpl.status_code, 422)

        # Unknown category -> 404
        missing_cat = self.client.post(
            "/api/v1/transaction-templates",
            json={"name": "Bakso", "category_id": str(uuid4()), "suggested_amount": 15000},
        )
        self.assertEqual(missing_cat.status_code, 404)

        # Valid create -> 201 (with suggested_amount)
        created = self.client.post(
            "/api/v1/transaction-templates",
            json={
                "name": "  Ayam Geprek  ",
                "category_id": SYSTEM_EXPENSE_FOOD_ID,
                "suggested_amount": 15000,
            },
        )
        self.assertEqual(created.status_code, 201)
        tpl1 = created.json()["data"]
        self.assertEqual(
            set(tpl1),
            {"id", "name", "category_id", "suggested_amount", "last_used_at", "use_count"},
        )
        self.assertEqual(tpl1["name"], "Ayam Geprek")
        self.assertEqual(tpl1["suggested_amount"], 15000)
        self.assertEqual(tpl1["use_count"], 0)
        self.assertIsNone(tpl1["last_used_at"])
        tpl1_id = tpl1["id"]

        # Confirmed-only guarantee: creating templates NEVER creates income or expense transactions
        self.assertEqual(self.store.expenses, {})
        self.assertEqual(self.store.incomes, {})

        # Normalized-name duplicate (different casing + whitespace) -> 409 CONFLICT
        dup = self.client.post(
            "/api/v1/transaction-templates",
            json={
                "name": "  ayam geprek ",
                "category_id": SYSTEM_EXPENSE_FOOD_ID,
                "suggested_amount": 18000,
            },
        )
        self.assertEqual(dup.status_code, 409)
        self.assertEqual(dup.json()["error_code"], "CONFLICT")

        # Create second template without suggested_amount -> 201
        created2 = self.client.post(
            "/api/v1/transaction-templates",
            json={"name": "Bus Kampus", "category_id": SYSTEM_EXPENSE_TRANSPORT_ID},
        )
        self.assertEqual(created2.status_code, 201)
        tpl2_id = created2.json()["data"]["id"]
        self.assertIsNone(created2.json()["data"]["suggested_amount"])

        # PATCH template: update name/amount -> 200
        patched = self.client.patch(
            f"/api/v1/transaction-templates/{tpl2_id}",
            json={"name": "TransJakarta", "suggested_amount": 3500},
        )
        self.assertEqual(patched.status_code, 200)
        self.assertEqual(patched.json()["data"]["name"], "TransJakarta")
        self.assertEqual(patched.json()["data"]["suggested_amount"], 3500)

        # PATCH colliding normalized_name with existing template -> 409 CONFLICT
        dup_patch = self.client.patch(
            f"/api/v1/transaction-templates/{tpl2_id}",
            json={"name": "AYAM GEPREK"},
        )
        self.assertEqual(dup_patch.status_code, 409)
        self.assertEqual(dup_patch.json()["error_code"], "CONFLICT")

        # PATCH explicit null rejected -> 422
        null_patch = self.client.patch(
            f"/api/v1/transaction-templates/{tpl2_id}",
            json={"suggested_amount": None},
        )
        self.assertEqual(null_patch.status_code, 422)

        # Cross-user isolation: User B can use the same normalized_name and cannot touch User A's templates
        self._act_as(USER_B)
        b_same_name = self.client.post(
            "/api/v1/transaction-templates",
            json={
                "name": "Ayam Geprek",
                "category_id": SYSTEM_EXPENSE_FOOD_ID,
                "suggested_amount": 20000,
            },
        )
        self.assertEqual(b_same_name.status_code, 201)
        self.assertEqual(len(self.client.get("/api/v1/transaction-templates").json()["data"]), 1)
        self.assertEqual(
            self.client.patch(f"/api/v1/transaction-templates/{tpl1_id}", json={"name": "Hijack"}).status_code,
            404,
        )
        self.assertEqual(self.client.delete(f"/api/v1/transaction-templates/{tpl1_id}").status_code, 404)

        # Admin has zero access to personal templates
        self._act_as(ADMIN_USER, role="admin")
        self.assertEqual(self.client.get("/api/v1/transaction-templates").json()["data"], [])
        self.assertEqual(self.client.get("/api/v1/transaction-templates/suggestions").json()["data"], [])

        # Hard delete owned template -> 204, row removed, second delete -> 404
        self._act_as(USER_A)
        deleted = self.client.delete(f"/api/v1/transaction-templates/{tpl2_id}")
        self.assertEqual(deleted.status_code, 204)
        self.assertEqual(deleted.content, b"")
        self.assertNotIn(tpl2_id, self.store.templates)
        self.assertEqual(self.client.delete(f"/api/v1/transaction-templates/{tpl2_id}").status_code, 404)

        # Still zero transactions created by any template operation
        self.assertEqual(self.store.expenses, {})
        self.assertEqual(self.store.incomes, {})

    def test_suggestions_sort_by_use_count_desc_then_last_used_at_desc_and_paginate(self) -> None:
        t_unused = self.client.post(
            "/api/v1/transaction-templates",
            json={"name": "Unused", "category_id": SYSTEM_EXPENSE_FOOD_ID, "suggested_amount": 10000},
        ).json()["data"]["id"]
        t_older = self.client.post(
            "/api/v1/transaction-templates",
            json={"name": "Older Tie", "category_id": SYSTEM_EXPENSE_FOOD_ID, "suggested_amount": 12000},
        ).json()["data"]["id"]
        t_newer = self.client.post(
            "/api/v1/transaction-templates",
            json={"name": "Newer Tie", "category_id": SYSTEM_EXPENSE_FOOD_ID, "suggested_amount": 14000},
        ).json()["data"]["id"]
        t_top = self.client.post(
            "/api/v1/transaction-templates",
            json={"name": "Most Frequent", "category_id": SYSTEM_EXPENSE_TRANSPORT_ID, "suggested_amount": 5000},
        ).json()["data"]["id"]

        # Seed usage metadata directly to verify deterministic suggestion sorting
        self.store.templates[t_older]["use_count"] = 3
        self.store.templates[t_older]["last_used_at"] = "2026-11-10T08:00:00+00:00"
        self.store.templates[t_newer]["use_count"] = 3
        self.store.templates[t_newer]["last_used_at"] = "2026-11-12T09:00:00+00:00"
        self.store.templates[t_top]["use_count"] = 5
        self.store.templates[t_top]["last_used_at"] = "2026-11-09T07:00:00+00:00"

        resp = self.client.get("/api/v1/transaction-templates/suggestions")
        self.assertEqual(resp.status_code, 200)
        ordered_ids = [row["id"] for row in resp.json()["data"]]
        self.assertEqual(ordered_ids, [t_top, t_newer, t_older, t_unused])

        # Pagination
        page2 = self.client.get("/api/v1/transaction-templates/suggestions?page=2&page_size=2")
        self.assertEqual(page2.status_code, 200)
        self.assertEqual([row["id"] for row in page2.json()["data"]], [t_older, t_unused])

        # Suggestions never create transactions
        self.assertEqual(self.store.expenses, {})
