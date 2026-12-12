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
SYSTEM_FOOD_ID = DEFAULT_SYSTEM_CATEGORIES[0]["id"]


class CategoriesEndpointTests(unittest.TestCase):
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

    def test_lists_default_system_categories_without_exposing_user_id(self) -> None:
        resp = self.client.get("/api/v1/categories")
        self.assertEqual(resp.status_code, 200)
        items = resp.json()["data"]
        self.assertEqual(len(items), 8)
        for item in items:
            self.assertEqual(
                set(item),
                {"id", "name", "transaction_type", "is_active", "is_system"},
            )
            self.assertNotIn("user_id", item)
            self.assertTrue(item["is_active"])
            self.assertTrue(item["is_system"])

    def test_create_update_and_soft_deactivate_owned_category(self) -> None:
        # Invalid transaction_type / blank name -> 422
        for bad in [
            {"name": "Jajan", "transaction_type": "TRANSFER"},
            {"name": "   ", "transaction_type": "EXPENSE"},
        ]:
            res = self.client.post("/api/v1/categories", json=bad)
            self.assertEqual(res.status_code, 422)
            self.assertEqual(res.json()["error_code"], "VALIDATION_ERROR")

        created = self.client.post(
            "/api/v1/categories",
            json={"name": "Kopi Kampus", "transaction_type": "EXPENSE"},
        )
        self.assertEqual(created.status_code, 201)
        cat_id = created.json()["data"]["id"]
        self.assertEqual(created.json()["data"]["name"], "Kopi Kampus")
        self.assertTrue(created.json()["data"]["is_active"])
        self.assertFalse(created.json()["data"]["is_system"])
        self.assertNotIn("user_id", created.json()["data"])

        # Visible to User A (9 active categories: 8 system + 1 user-owned), NOT visible to User B (8 active)
        user_a_categories = self.client.get("/api/v1/categories").json()["data"]
        self.assertEqual(len(user_a_categories), 9)
        owned_entry = next(item for item in user_a_categories if item["id"] == cat_id)
        self.assertFalse(owned_entry["is_system"])
        system_entries = [item for item in user_a_categories if item["id"] != cat_id]
        self.assertTrue(all(item["is_system"] is True for item in system_entries))
        self._act_as(USER_B)
        self.assertEqual(len(self.client.get("/api/v1/categories").json()["data"]), 8)

        # User B cannot update or deactivate User A's category -> 404
        self.assertEqual(
            self.client.put(f"/api/v1/categories/{cat_id}", json={"name": "Hijack"}).status_code,
            404,
        )
        self.assertEqual(self.client.delete(f"/api/v1/categories/{cat_id}").status_code, 404)

        # Owner updates category -> 200
        self._act_as(USER_A)
        updated = self.client.put(
            f"/api/v1/categories/{cat_id}",
            json={"name": "Ngopi Santai"},
        )
        self.assertEqual(updated.status_code, 200)
        self.assertEqual(updated.json()["data"]["name"], "Ngopi Santai")
        self.assertFalse(updated.json()["data"]["is_system"])

        # Owner soft-deactivates category -> 204, row remains in DB with is_active=False
        deactivated = self.client.delete(f"/api/v1/categories/{cat_id}")
        self.assertEqual(deactivated.status_code, 204)
        self.assertEqual(deactivated.content, b"")
        self.assertIn(cat_id, self.store.categories)
        self.assertFalse(self.store.categories[cat_id]["is_active"])
        # No longer returned in active list
        self.assertEqual(len(self.client.get("/api/v1/categories").json()["data"]), 8)

    def test_system_categories_cannot_be_modified_or_deactivated(self) -> None:
        put_sys = self.client.put(
            f"/api/v1/categories/{SYSTEM_FOOD_ID}",
            json={"name": "Renamed System"},
        )
        self.assertEqual(put_sys.status_code, 403)
        self.assertEqual(put_sys.json()["error_code"], "FORBIDDEN")

        del_sys = self.client.delete(f"/api/v1/categories/{SYSTEM_FOOD_ID}")
        self.assertEqual(del_sys.status_code, 403)
        self.assertEqual(del_sys.json()["error_code"], "FORBIDDEN")

        missing = self.client.delete(f"/api/v1/categories/{uuid4()}")
        self.assertEqual(missing.status_code, 404)
        self.assertEqual(missing.json()["error_code"], "NOT_FOUND")
