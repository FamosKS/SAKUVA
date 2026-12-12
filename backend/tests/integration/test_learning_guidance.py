from __future__ import annotations

from uuid import UUID

from fastapi.testclient import TestClient

from app.api.deps import get_postgrest_client, get_principal, get_settings
from app.core.auth import Principal
from app.main import create_app
from tests.support.synthetic_postgrest import SyntheticPostgRESTStore, make_test_settings

USER_A = UUID("10000000-0000-4000-8000-000000000001")
USER_B = UUID("10000000-0000-4000-8000-000000000002")
ADMIN_ID = UUID("10000000-0000-4000-8000-000000000003")

MOD_PUB = "90000000-0000-4000-8000-000000000001"
MOD_DRAFT = "90000000-0000-4000-8000-000000000002"
LESSON_BUDGET = "a0000000-0000-4000-8000-000000000001"
LESSON_TRACKING = "a0000000-0000-4000-8000-000000000002"
LESSON_DRAFT = "a0000000-0000-4000-8000-000000000003"
LESSON_BAD_TARGET = "a0000000-0000-4000-8000-000000000099"
PERIOD_A = "30000000-0000-4000-8000-000000000001"
PERIOD_B = "30000000-0000-4000-8000-000000000002"


def _seed_store() -> SyntheticPostgRESTStore:
    store = SyntheticPostgRESTStore()
    store.periods[PERIOD_A] = {
        "id": PERIOD_A,
        "user_id": str(USER_A),
        "name": "Periode A",
        "start_date": "2026-11-01",
        "end_date": "2026-11-30",
        "opening_balance": 1000000,
        "status": "ACTIVE",
    }
    store.periods[PERIOD_B] = {
        "id": PERIOD_B,
        "user_id": str(USER_B),
        "name": "Periode B",
        "start_date": "2026-11-01",
        "end_date": "2026-11-30",
        "opening_balance": 500000,
        "status": "ACTIVE",
    }
    store.learning_modules[MOD_PUB] = {
        "id": MOD_PUB,
        "title": "Dasar Mengatur Uang Saku",
        "description": "Panduan praktis memahami anggaran dan pencatatan harian.",
        "is_published": True,
        "created_at": "2026-11-20T08:00:00+00:00",
    }
    store.learning_modules[MOD_DRAFT] = {
        "id": MOD_DRAFT,
        "title": "Draf Modul Internal",
        "description": "Belum dipublikasikan.",
        "is_published": False,
        "created_at": "2026-11-21T08:00:00+00:00",
    }
    store.lessons[LESSON_BUDGET] = {
        "id": LESSON_BUDGET,
        "module_id": MOD_PUB,
        "title": "Menata Ulang Anggaran Saat Batas Tercapai",
        "content": "Tinjau kategori utama dan sesuaikan prioritas anggaran periode berjalan.",
        "sequence_number": 1,
        "action_target": "BUDGETS",
    }
    store.lessons[LESSON_TRACKING] = {
        "id": LESSON_TRACKING,
        "module_id": MOD_PUB,
        "title": "Menjaga Kelengkapan Check-in Harian",
        "content": "Konfirmasi minimal 5 hari terkonfirmasi agar proyeksi lebih akurat.",
        "sequence_number": 2,
        "action_target": "TRACKING",
    }
    store.lessons[LESSON_DRAFT] = {
        "id": LESSON_DRAFT,
        "module_id": MOD_DRAFT,
        "title": "Panduan Draf",
        "content": "Tidak boleh muncul ke pengguna biasa.",
        "sequence_number": 1,
        "action_target": "INSIGHTS",
    }
    store.guidance_context_mappings["d1000000-0000-4000-8000-000000000001"] = {
        "id": "d1000000-0000-4000-8000-000000000001",
        "lesson_id": LESSON_BUDGET,
        "context_type": "BEHAVIOR_RULE",
        "context_key": "BUDGET_EXCEEDED",
    }
    store.guidance_context_mappings["d1000000-0000-4000-8000-000000000002"] = {
        "id": "d1000000-0000-4000-8000-000000000002",
        "lesson_id": LESSON_TRACKING,
        "context_type": "FORECAST_QUALITY",
        "context_key": "INSUFFICIENT",
    }
    store.guidance_context_mappings["d1000000-0000-4000-8000-000000000003"] = {
        "id": "d1000000-0000-4000-8000-000000000003",
        "lesson_id": LESSON_DRAFT,
        "context_type": "BEHAVIOR_RULE",
        "context_key": "BUDGET_EXCEEDED",
    }
    store.behavior_insights["e1000000-0000-4000-8000-000000000001"] = {
        "id": "e1000000-0000-4000-8000-000000000001",
        "user_id": str(USER_A),
        "rule_id": "c1000000-0000-4000-8000-000000000001",
        "period_id": PERIOD_A,
        "severity": "CRITICAL",
        "status": "ACTIVE",
        "metric_snapshot": {"rule_key": "BUDGET_EXCEEDED", "actual_spending": 550000},
        "fingerprint": "fp-budget-a",
        "generated_at": "2026-11-24T10:00:00+00:00",
    }
    store.forecast_runs["f1000000-0000-4000-8000-000000000001"] = {
        "id": "f1000000-0000-4000-8000-000000000001",
        "user_id": str(USER_A),
        "period_id": PERIOD_A,
        "as_of_date": "2026-11-24",
        "data_quality": "INSUFFICIENT",
        "algorithm_version": "SMA7_TREND_V1",
        "calculated_at": "2026-11-24T11:00:00+00:00",
        "result": {
            "period_id": PERIOD_A,
            "as_of_date": "2026-11-24",
            "algorithm_version": "SMA7_TREND_V1",
            "data_quality": "INSUFFICIENT",
            "confirmed_days_current_window": 3,
            "confirmed_days_previous_window": 2,
            "current_ma7": None,
            "previous_ma7": None,
            "trend_change_percent": None,
            "trend_status": "INSUFFICIENT",
            "actual_expenses_to_date": 100000,
            "remaining_days": 6,
            "projected_period_expenses": None,
            "budget_total": 500000,
            "projected_budget_variance": None,
            "current_available_balance": 900000,
            "projected_ending_balance": None,
            "cash_runway_days": None,
            "assumptions": ["Data harian belum mencukupi."],
            "calculated_at": "2026-11-24T11:00:00+00:00",
        },
    }
    return store


def _make_client(
    store: SyntheticPostgRESTStore,
    *,
    user_id: UUID | None = USER_A,
    role: str = "user",
) -> TestClient:
    app = create_app()
    app.dependency_overrides[get_settings] = make_test_settings
    if user_id is not None:
        principal = Principal(
            user_id=user_id,
            role=role,
            access_token=f"synthetic-jwt:{user_id}",
        )

        def override_principal() -> Principal:
            return principal

        async def override_client():
            async with store.build_client(user_id) as client:
                yield client

        app.dependency_overrides[get_principal] = override_principal
        app.dependency_overrides[get_postgrest_client] = override_client
    return TestClient(app)


def test_learning_endpoints_require_authentication() -> None:
    store = _seed_store()
    client = _make_client(store, user_id=None)
    for method, url in [
        ("GET", "/api/v1/learning/modules"),
        ("GET", "/api/v1/learning/contextual"),
        ("GET", f"/api/v1/learning/lessons/{LESSON_BUDGET}"),
        ("POST", f"/api/v1/learning/lessons/{LESSON_BUDGET}/complete"),
        ("GET", "/api/v1/learning/progress"),
    ]:
        res = client.request(method, url)
        assert res.status_code == 401
        assert res.json()["error_code"] == "UNAUTHORIZED"


def test_list_modules_and_lesson_detail_hide_unpublished_and_exclude_quizzes() -> None:
    store = _seed_store()
    client = _make_client(store, user_id=USER_A)

    mod_res = client.get("/api/v1/learning/modules")
    assert mod_res.status_code == 200
    modules = mod_res.json()["data"]
    assert [m["id"] for m in modules] == [MOD_PUB]

    lesson_res = client.get(f"/api/v1/learning/lessons/{LESSON_BUDGET}")
    assert lesson_res.status_code == 200
    detail = lesson_res.json()["data"]
    assert detail["id"] == LESSON_BUDGET
    assert detail["action_target"] == "BUDGETS"
    assert "quiz_questions" not in detail
    assert len(detail["context_mappings"]) == 1
    assert detail["context_mappings"][0]["context_key"] == "BUDGET_EXCEEDED"

    draft_res = client.get(f"/api/v1/learning/lessons/{LESSON_DRAFT}")
    assert draft_res.status_code == 404
    assert draft_res.json()["error_code"] == "NOT_FOUND"

    # Quiz endpoint must not exist.
    quiz_res = client.post(f"/api/v1/learning/lessons/{LESSON_BUDGET}/quiz/submit", json={})
    assert quiz_res.status_code == 404


def test_invalid_action_target_fails_closed() -> None:
    store = _seed_store()
    store.lessons[LESSON_BAD_TARGET] = {
        "id": LESSON_BAD_TARGET,
        "module_id": MOD_PUB,
        "title": "Bad Target",
        "content": "Content",
        "sequence_number": 9,
        "action_target": "https://evil.invalid",
    }
    client = _make_client(store, user_id=USER_A)
    res = client.get(f"/api/v1/learning/lessons/{LESSON_BAD_TARGET}")
    assert res.status_code == 422
    assert res.json()["error_code"] == "VALIDATION_ERROR"


def test_contextual_guidance_matches_insights_and_forecast_without_leaking_financials() -> None:
    store = _seed_store()
    client_a = _make_client(store, user_id=USER_A)

    res = client_a.get("/api/v1/learning/contextual")
    assert res.status_code == 200
    items = res.json()["data"]
    assert [item["lesson_id"] for item in items] == [LESSON_BUDGET, LESSON_TRACKING]
    assert items[0]["matched_context"]["context_type"] == "BEHAVIOR_RULE"
    assert items[0]["matched_context"]["context_key"] == "BUDGET_EXCEEDED"
    assert items[0]["action_target"] == "BUDGETS"
    assert items[0]["completion_status"] is None
    assert "550000" not in items[0]["matched_context"]["reason"]
    assert items[1]["matched_context"]["context_type"] == "FORECAST_QUALITY"
    assert items[1]["matched_context"]["context_key"] == "INSUFFICIENT"
    assert items[1]["action_target"] == "TRACKING"

    # User B has no insights/forecasts and must not receive User A's contextual matches.
    client_b = _make_client(store, user_id=USER_B)
    res_b = client_b.get("/api/v1/learning/contextual")
    assert res_b.status_code == 200
    assert res_b.json()["data"] == []

    # Cross-user period_id fails closed with 404.
    cross_res = client_b.get(f"/api/v1/learning/contextual?period_id={PERIOD_A}")
    assert cross_res.status_code == 404


def test_progress_read_completed_idempotency_user_isolation_and_applied_rejected() -> None:
    store = _seed_store()
    client_a = _make_client(store, user_id=USER_A)
    client_b = _make_client(store, user_id=USER_B)

    # C-05: 'applied' is strictly rejected with 422.
    bad_res = client_a.post(
        f"/api/v1/learning/lessons/{LESSON_BUDGET}/complete",
        json={"completion_status": "applied"},
    )
    assert bad_res.status_code == 422
    assert bad_res.json()["error_code"] == "VALIDATION_ERROR"

    # Transition: null -> read
    read_res = client_a.post(
        f"/api/v1/learning/lessons/{LESSON_BUDGET}/complete",
        json={"completion_status": "read"},
    )
    assert read_res.status_code == 200
    assert read_res.json()["data"]["completion_status"] == "read"
    assert read_res.json()["data"]["completed_at"] is None

    # Transition: read -> completed (omitted body defaults to completed)
    done_res = client_a.post(f"/api/v1/learning/lessons/{LESSON_BUDGET}/complete")
    assert done_res.status_code == 200
    completed_at = done_res.json()["data"]["completed_at"]
    assert done_res.json()["data"]["completion_status"] == "completed"
    assert completed_at is not None

    # Completed does not downgrade to read on revisit.
    revisit_res = client_a.post(
        f"/api/v1/learning/lessons/{LESSON_BUDGET}/complete",
        json={"completion_status": "read"},
    )
    assert revisit_res.status_code == 200
    assert revisit_res.json()["data"]["completion_status"] == "completed"
    assert revisit_res.json()["data"]["completed_at"] == completed_at

    # Contextual guidance reflects updated completion_status.
    ctx_res = client_a.get("/api/v1/learning/contextual")
    assert ctx_res.status_code == 200
    assert ctx_res.json()["data"][0]["completion_status"] == "completed"

    # User isolation on /learning/progress.
    prog_a = client_a.get("/api/v1/learning/progress")
    prog_b = client_b.get("/api/v1/learning/progress")
    assert prog_a.status_code == 200 and len(prog_a.json()["data"]) == 1
    assert prog_b.status_code == 200 and prog_b.json()["data"] == []

    # Unpublished lesson cannot be marked complete.
    unpub_res = client_a.post(f"/api/v1/learning/lessons/{LESSON_DRAFT}/complete")
    assert unpub_res.status_code == 404


def test_admin_denied_on_personal_contextual_and_progress_endpoints() -> None:
    store = _seed_store()
    admin_client = _make_client(store, user_id=ADMIN_ID, role="admin")

    for method, url in [
        ("GET", "/api/v1/learning/modules"),
        ("GET", f"/api/v1/learning/modules/{MOD_PUB}/lessons"),
        ("GET", "/api/v1/learning/contextual"),
        ("GET", f"/api/v1/learning/lessons/{LESSON_BUDGET}"),
        ("POST", f"/api/v1/learning/lessons/{LESSON_BUDGET}/complete"),
        ("GET", "/api/v1/learning/progress"),
    ]:
        res = admin_client.request(method, url)
        assert res.status_code == 403
        assert res.json()["error_code"] == "FORBIDDEN"


def test_module_lessons_endpoint_returns_ordered_lessons_with_caller_progress_and_404_for_unpublished() -> None:
    store = _seed_store()
    client_a = _make_client(store, user_id=USER_A, role="user")
    client_b = _make_client(store, user_id=USER_B, role="user")

    # User A marks LESSON_BUDGET completed; User B has no progress
    done = client_a.post(
        f"/api/v1/learning/lessons/{LESSON_BUDGET}/complete",
        json={"completion_status": "completed"},
    )
    assert done.status_code == 200

    res_a = client_a.get(f"/api/v1/learning/modules/{MOD_PUB}/lessons")
    assert res_a.status_code == 200
    items_a = res_a.json()["data"]
    assert len(items_a) >= 2
    assert [item["sequence_number"] for item in items_a] == sorted(
        item["sequence_number"] for item in items_a
    )
    by_id_a = {item["id"]: item for item in items_a}
    assert by_id_a[LESSON_BUDGET]["completion_status"] == "completed"
    assert by_id_a[LESSON_TRACKING]["completion_status"] is None

    # Caller-specific progress: User B sees None for LESSON_BUDGET
    res_b = client_b.get(f"/api/v1/learning/modules/{MOD_PUB}/lessons")
    assert res_b.status_code == 200
    by_id_b = {item["id"]: item for item in res_b.json()["data"]}
    assert by_id_b[LESSON_BUDGET]["completion_status"] is None

    # Unpublished and missing modules return 404
    assert client_a.get(f"/api/v1/learning/modules/{MOD_DRAFT}/lessons").status_code == 404
    assert (
        client_a.get("/api/v1/learning/modules/99999999-0000-4000-8000-000000000099/lessons").status_code
        == 404
    )
