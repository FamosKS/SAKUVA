from __future__ import annotations

from uuid import UUID

from fastapi.testclient import TestClient

from app.api.deps import get_postgrest_client, get_principal, get_settings
from app.core.auth import Principal
from app.main import create_app
from tests.support.synthetic_postgrest import SyntheticPostgRESTStore, make_test_settings

ADMIN_ID = UUID("10000000-0000-4000-8000-000000000099")
USER_ID = UUID("10000000-0000-4000-8000-000000000001")
MISSING_UUID = "99999999-9999-4999-8999-999999999999"


def _make_client(
    store: SyntheticPostgRESTStore,
    *,
    user_id: UUID | None = ADMIN_ID,
    role: str = "admin",
) -> TestClient:
    app = create_app()
    app.dependency_overrides[get_settings] = make_test_settings
    if user_id is not None:
        principal = Principal(
            user_id=user_id,
            role=role,
            access_token=f"synthetic-jwt:{user_id}:admin"
            if role == "admin"
            else f"synthetic-jwt:{user_id}",
        )

        def override_principal() -> Principal:
            return principal

        async def override_client():
            async with store.build_client(user_id, role=role) as client:
                yield client

        app.dependency_overrides[get_principal] = override_principal
        app.dependency_overrides[get_postgrest_client] = override_client
    return TestClient(app)


def test_admin_endpoints_require_authentication_and_reject_non_admin() -> None:
    store = SyntheticPostgRESTStore()
    anon = _make_client(store, user_id=None)
    user = _make_client(store, user_id=USER_ID, role="user")

    endpoints = [
        ("GET", "/api/v1/admin/learning/modules", None),
        (
            "POST",
            "/api/v1/admin/learning/modules",
            {"title": "T", "description": None, "is_published": False},
        ),
        (
            "PUT",
            f"/api/v1/admin/learning/modules/{MISSING_UUID}",
            {"title": "T", "description": None, "is_published": True},
        ),
        ("DELETE", f"/api/v1/admin/learning/modules/{MISSING_UUID}", None),
        ("GET", "/api/v1/admin/learning/lessons", None),
        (
            "POST",
            "/api/v1/admin/learning/lessons",
            {
                "module_id": MISSING_UUID,
                "title": "L",
                "content": "Body",
                "sequence_number": 1,
                "action_target": "BUDGETS",
            },
        ),
        (
            "PUT",
            f"/api/v1/admin/learning/lessons/{MISSING_UUID}",
            {
                "module_id": MISSING_UUID,
                "title": "L",
                "content": "Body",
                "sequence_number": 1,
                "action_target": "BUDGETS",
            },
        ),
        ("DELETE", f"/api/v1/admin/learning/lessons/{MISSING_UUID}", None),
        ("GET", "/api/v1/admin/audit-logs", None),
        ("GET", "/api/v1/admin/behavior-rules", None),
        ("GET", "/api/v1/admin/behavior-rules/BUDGET_EXCEEDED", None),
    ]

    for method, url, payload in endpoints:
        r_anon = anon.request(method, url, json=payload)
        assert r_anon.status_code == 401, (method, url, r_anon.status_code)
        assert r_anon.json()["error_code"] == "UNAUTHORIZED"

        r_user = user.request(method, url, json=payload)
        assert r_user.status_code == 403, (method, url, r_user.status_code)
        assert r_user.json()["error_code"] == "FORBIDDEN"


def test_admin_module_crud_publish_archive_pagination_and_audit_logs() -> None:
    store = SyntheticPostgRESTStore()
    admin = _make_client(store, user_id=ADMIN_ID, role="admin")
    learner = _make_client(store, user_id=USER_ID, role="user")

    # Create draft module
    create_res = admin.post(
        "/api/v1/admin/learning/modules",
        json={
            "title": "Mengatur Uang Saku Mingguan",
            "description": "Langkah praktis menjaga anggaran pelajar.",
            "is_published": False,
        },
    )
    assert create_res.status_code == 201
    mod = create_res.json()["data"]
    mod_id = mod["id"]
    assert mod["is_published"] is False

    # Learner cannot see unpublished draft; admin sees it.
    assert learner.get("/api/v1/learning/modules").json()["data"] == []
    admin_list = admin.get("/api/v1/admin/learning/modules?page=1&page_size=10")
    assert admin_list.status_code == 200
    assert [m["id"] for m in admin_list.json()["data"]] == [mod_id]

    # Publish module via PUT
    pub_res = admin.put(
        f"/api/v1/admin/learning/modules/{mod_id}",
        json={
            "title": "Mengatur Uang Saku Mingguan",
            "description": "Versi terpublikasi.",
            "is_published": True,
        },
    )
    assert pub_res.status_code == 200
    assert pub_res.json()["data"]["is_published"] is True
    assert [m["id"] for m in learner.get("/api/v1/learning/modules").json()["data"]] == [mod_id]

    # Archive module via DELETE -> 204, hides from learner, stays in DB for audit integrity
    arch_res = admin.delete(f"/api/v1/admin/learning/modules/{mod_id}")
    assert arch_res.status_code == 204
    assert learner.get("/api/v1/learning/modules").json()["data"] == []

    # Not-found returns 404
    assert admin.delete(f"/api/v1/admin/learning/modules/{MISSING_UUID}").status_code == 404

    # Audit logs record INSERT + UPDATE (publish) + UPDATE (archive) in DESC order
    audit_res = admin.get("/api/v1/admin/audit-logs?page=1&page_size=2")
    assert audit_res.status_code == 200
    page1 = audit_res.json()["data"]
    assert len(page1) == 2
    assert all(row["admin_id"] == str(ADMIN_ID) for row in page1)
    assert all(row["resource_type"] == "learning_modules" for row in page1)
    assert all(row["resource_id"] == mod_id for row in page1)

    audit_page2 = admin.get("/api/v1/admin/audit-logs?page=2&page_size=2").json()["data"]
    assert len(audit_page2) == 1
    assert audit_page2[0]["action"] == "INSERT"


def test_admin_lesson_crud_mappings_allowlist_archive_and_progress_conflict() -> None:
    store = SyntheticPostgRESTStore()
    admin = _make_client(store, user_id=ADMIN_ID, role="admin")
    learner = _make_client(store, user_id=USER_ID, role="user")

    mod_id = admin.post(
        "/api/v1/admin/learning/modules",
        json={"title": "Modul Inti", "description": None, "is_published": True},
    ).json()["data"]["id"]

    # Reject unlisted external URL action_target (422)
    bad_target = admin.post(
        "/api/v1/admin/learning/lessons",
        json={
            "module_id": mod_id,
            "title": "Bad",
            "content": "Isi",
            "sequence_number": 1,
            "action_target": "https://evil.invalid",
        },
    )
    assert bad_target.status_code == 422

    # Reject unlisted context mapping key (422)
    bad_mapping = admin.post(
        "/api/v1/admin/learning/lessons",
        json={
            "module_id": mod_id,
            "title": "Bad Mapping",
            "content": "Isi",
            "sequence_number": 1,
            "action_target": "BUDGETS",
            "context_mappings": [
                {"context_type": "BEHAVIOR_RULE", "context_key": "UNKNOWN_RULE"}
            ],
        },
    )
    assert bad_mapping.status_code == 422

    # Reject non-existent module_id (422)
    bad_mod = admin.post(
        "/api/v1/admin/learning/lessons",
        json={
            "module_id": MISSING_UUID,
            "title": "Orphan",
            "content": "Isi",
            "sequence_number": 1,
            "action_target": "NONE",
        },
    )
    assert bad_mod.status_code == 422

    # Create valid lesson with deduplicated context mappings (no quiz fields!)
    create_res = admin.post(
        "/api/v1/admin/learning/lessons",
        json={
            "module_id": mod_id,
            "title": "Menata Ulang Anggaran",
            "content": "Tinjau kategori utama secara berkala.",
            "sequence_number": 1,
            "action_target": "BUDGETS",
            "context_mappings": [
                {"context_type": "BEHAVIOR_RULE", "context_key": "BUDGET_EXCEEDED"},
                {"context_type": "BEHAVIOR_RULE", "context_key": "BUDGET_EXCEEDED"},
                {"context_type": "FORECAST_QUALITY", "context_key": "OVER_BUDGET_PROJECTION"},
            ],
        },
    )
    assert create_res.status_code == 201
    lesson = create_res.json()["data"]
    lesson_id = lesson["id"]
    assert "quiz_questions" not in lesson
    assert lesson["action_target"] == "BUDGETS"
    assert len(lesson["context_mappings"]) == 2

    # Update lesson & reconcile context_mappings
    upd_res = admin.put(
        f"/api/v1/admin/learning/lessons/{lesson_id}",
        json={
            "module_id": mod_id,
            "title": "Menata Ulang Anggaran (Revisi)",
            "content": "Isi diperbarui.",
            "sequence_number": 2,
            "action_target": "TRACKING",
            "context_mappings": [
                {"context_type": "FORECAST_QUALITY", "context_key": "INSUFFICIENT"}
            ],
        },
    )
    assert upd_res.status_code == 200
    updated = upd_res.json()["data"]
    assert updated["action_target"] == "TRACKING"
    assert [(m["context_type"], m["context_key"]) for m in updated["context_mappings"]] == [
        ("FORECAST_QUALITY", "INSUFFICIENT")
    ]

    # Admin lists lessons with pagination
    list_res = admin.get("/api/v1/admin/learning/lessons?page=1&page_size=10")
    assert list_res.status_code == 200
    assert len(list_res.json()["data"]) == 1

    # Record learner progress -> archiving lesson now fails cleanly with 409 Conflict
    prog_res = learner.post(
        f"/api/v1/learning/lessons/{lesson_id}/complete",
        json={"completion_status": "read"},
    )
    assert prog_res.status_code == 200
    conflict_del = admin.delete(f"/api/v1/admin/learning/lessons/{lesson_id}")
    assert conflict_del.status_code == 409
    assert conflict_del.json()["error_code"] == "CONFLICT"

    # Unreferenced lesson archives cleanly with 204 and logs DELETE audit
    lesson2_id = admin.post(
        "/api/v1/admin/learning/lessons",
        json={
            "module_id": mod_id,
            "title": "Panduan Sementara",
            "content": "Isi sementara.",
            "sequence_number": 3,
            "action_target": "NONE",
        },
    ).json()["data"]["id"]
    del_ok = admin.delete(f"/api/v1/admin/learning/lessons/{lesson2_id}")
    assert del_ok.status_code == 204
    assert any(
        log["resource_type"] == "lessons"
        and log["action"] == "DELETE"
        and log["resource_id"] == lesson2_id
        for log in store.admin_audit_logs
    )


def test_ws4_readonly_behavior_rules_includes_inactive_and_blocks_ws5_ws6_and_audit_mutations() -> None:
    store = SyntheticPostgRESTStore()
    # Mark one rule inactive to confirm WS-4 exposes both active and inactive rules to admins
    for row in store.behavior_rules.values():
        if row["rule_key"] == "CATEGORY_SPENDING_SPIKE":
            row["is_active"] = False
            row["version"] = "2"

    admin = _make_client(store, user_id=ADMIN_ID, role="admin")

    rules_res = admin.get("/api/v1/admin/behavior-rules")
    assert rules_res.status_code == 200
    rules = rules_res.json()["data"]
    assert len(rules) == 3
    by_key = {r["rule_key"]: r for r in rules}
    assert by_key["BUDGET_EXCEEDED"]["is_active"] is True
    assert by_key["CATEGORY_SPENDING_SPIKE"]["is_active"] is False
    assert by_key["CATEGORY_SPENDING_SPIKE"]["version"] == 2

    one_res = admin.get("/api/v1/admin/behavior-rules/CATEGORY_SPENDING_SPIKE")
    assert one_res.status_code == 200
    assert one_res.json()["data"]["is_active"] is False

    assert admin.get("/api/v1/admin/behavior-rules/UNKNOWN_KEY").status_code == 404

    # WS-5 unlocked (P5-D06): BUDGET_EXCEEDED deactivation is rejected with 422
    patch_rule = admin.patch(
        "/api/v1/admin/behavior-rules/BUDGET_EXCEEDED",
        json={"expected_version": 1, "is_active": False},
    )
    assert patch_rule.status_code == 422

    # WS-6 unlocked (F5-03): Analytics endpoints return 200 with privacy-hardened aggregate envelopes
    overview_res = admin.get("/api/v1/admin/dashboard/overview")
    assert overview_res.status_code == 200
    assert overview_res.json()["meta"]["window"] == "LAST_30_DAYS"
    learning_res = admin.get("/api/v1/admin/dashboard/learning")
    assert learning_res.status_code == 200
    assert learning_res.json()["meta"]["window"] == "LAST_30_DAYS"

    # Audit logs must be strictly read-only
    assert admin.post("/api/v1/admin/audit-logs", json={}).status_code == 405
    assert admin.delete("/api/v1/admin/audit-logs").status_code == 405

    # Admin remains isolated from personal user learning/financial endpoints
    assert admin.get("/api/v1/learning/contextual").status_code == 403
    assert admin.get("/api/v1/learning/progress").status_code == 403
