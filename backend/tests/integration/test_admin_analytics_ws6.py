from __future__ import annotations

import json
import logging
from pathlib import Path
import re
from uuid import UUID

import pytest
from fastapi.testclient import TestClient

from app.api.deps import get_postgrest_client, get_principal, get_settings
from app.core.auth import Principal
from app.main import create_app
from tests.support.synthetic_postgrest import SyntheticPostgRESTStore, make_test_settings

ADMIN_1 = UUID("10000000-0000-4000-8000-000000000091")
ADMIN_2 = UUID("10000000-0000-4000-8000-000000000092")
USER_1 = UUID("10000000-0000-4000-8000-000000000001")


def _make_client(
    store: SyntheticPostgRESTStore,
    *,
    user_id: UUID | None = ADMIN_1,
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


def _seed_cohort(store: SyntheticPostgRESTStore, count: int) -> tuple[str, str]:
    """Seed synthetic learner profiles, guidance progress, tracking, and forecasts."""
    mod1_id = "90000000-0000-4000-8000-000000000011"
    mod2_id = "90000000-0000-4000-8000-000000000012"
    les1_id = "a0000000-0000-4000-8000-000000000011"
    les2_id = "a0000000-0000-4000-8000-000000000012"
    store.learning_modules[mod1_id] = {
        "id": mod1_id,
        "title": "Modul Inti",
        "description": "Publik",
        "is_published": True,
        "created_at": store._next_timestamp(),
    }
    store.learning_modules[mod2_id] = {
        "id": mod2_id,
        "title": "Modul Kecil",
        "description": "Publik kecil",
        "is_published": True,
        "created_at": store._next_timestamp(),
    }
    store.lessons[les1_id] = {
        "id": les1_id,
        "module_id": mod1_id,
        "title": "Panduan 1",
        "content": "Isi 1",
        "sequence_number": 1,
        "action_target": "BUDGETS",
    }
    store.lessons[les2_id] = {
        "id": les2_id,
        "module_id": mod2_id,
        "title": "Panduan 2",
        "content": "Isi 2",
        "sequence_number": 1,
        "action_target": "TRACKING",
    }

    for i in range(1, count + 1):
        uid = f"20000000-0000-4000-8000-{i:012d}"
        pid = f"30000000-0000-4000-8000-{i:012d}"
        age_group = "17-20" if i <= 5 else "21-24"
        store.profiles[uid] = {
            "id": uid,
            "display_name": f"Learner {i}",
            "education_level": "MAHASISWA",
            "age_group": age_group,
            "created_at": store._next_timestamp(),
        }
        store.periods[pid] = {
            "id": pid,
            "user_id": uid,
            "name": f"P{i}",
            "start_date": "2026-11-01",
            "end_date": "2026-12-31",
            "opening_balance": 500000,
            "status": "ACTIVE",
        }
        # First 5 completed in mod1; 6th read-only in mod2
        if i <= 5:
            store.learning_progress[(uid, les1_id)] = {
                "id": f"40000000-0000-4000-8000-{i:012d}",
                "user_id": uid,
                "lesson_id": les1_id,
                "completion_status": "completed",
                "completed_at": store._next_timestamp(),
            }
            store.daily_tracking[(uid, "2026-12-01")] = {
                "id": f"50000000-0000-4000-8000-{i:012d}",
                "user_id": uid,
                "period_id": pid,
                "tracking_date": "2026-12-01",
                "status": "COMPLETE",
                "confirmed_at": store._next_timestamp(),
            }
            store.forecast_runs[f"60000000-0000-4000-8000-{i:012d}"] = {
                "id": f"60000000-0000-4000-8000-{i:012d}",
                "user_id": uid,
                "period_id": pid,
                "as_of_date": "2026-12-01",
                "result": {},
                "data_quality": "HIGH",
                "algorithm_version": "sma7-v1",
                "calculated_at": store._next_timestamp(),
            }
        else:
            store.learning_progress[(uid, les2_id)] = {
                "id": f"40000000-0000-4000-8000-{i:012d}",
                "user_id": uid,
                "lesson_id": les2_id,
                "completion_status": "read",
                "completed_at": None,
            }
            store.daily_tracking[(uid, "2026-12-01")] = {
                "id": f"50000000-0000-4000-8000-{i:012d}",
                "user_id": uid,
                "period_id": pid,
                "tracking_date": "2026-12-01",
                "status": "INCOMPLETE",
                "confirmed_at": None,
            }
            store.forecast_runs[f"60000000-0000-4000-8000-{i:012d}"] = {
                "id": f"60000000-0000-4000-8000-{i:012d}",
                "user_id": uid,
                "period_id": pid,
                "as_of_date": "2026-12-01",
                "result": {},
                "data_quality": "LOW",
                "algorithm_version": "sma7-v1",
                "calculated_at": store._next_timestamp(),
            }
    return mod1_id, mod2_id


def test_ws6_auth_401_403_emit_structured_security_logs_without_tokens_or_db_denied(
    caplog: pytest.LogCaptureFixture,
) -> None:
    store = SyntheticPostgRESTStore()
    anon = _make_client(store, user_id=None)
    user = _make_client(store, user_id=USER_1, role="user")

    with caplog.at_level(logging.WARNING, logger="sakuva.security.admin_analytics"):
        r401_o = anon.get(
            "/api/v1/admin/dashboard/overview",
            headers={"Authorization": "Bearer secret-token-must-never-be-logged"},
        )
        r403_l = user.get("/api/v1/admin/dashboard/learning")

    assert r401_o.status_code == 401
    assert r401_o.json()["error_code"] == "UNAUTHORIZED"
    assert r403_l.status_code == 403
    assert r403_l.json()["error_code"] == "FORBIDDEN"

    # G2-D2: Zero DENIED rows written to PostgreSQL access logs; 401/403 captured in structured FastAPI logs
    assert store.admin_analytics_access_logs == []
    assert len(caplog.records) == 2

    parsed_events = [json.loads(rec.getMessage()) for rec in caplog.records]
    assert {e["http_status"] for e in parsed_events} == {401, 403}
    assert all(e["event"] == "admin_analytics_access_denied" for e in parsed_events)
    assert all(e["outcome"] == "DENIED" for e in parsed_events)
    for rec in caplog.records:
        raw = rec.getMessage()
        assert "secret-token-must-never-be-logged" not in raw
        assert "synthetic-jwt" not in raw
        assert str(USER_1) not in raw


def test_ws6_uniform_suppression_complementary_suppression_and_zero_quiz_metrics() -> None:
    store = SyntheticPostgRESTStore()
    admin = _make_client(store, user_id=ADMIN_1, role="admin")

    # 1. Invalid window fails with HTTP 422 before hitting DB audit/rate-limit
    bad_win = admin.get("/api/v1/admin/dashboard/overview?window=LAST_90_DAYS")
    assert bad_win.status_code == 422
    assert bad_win.json()["error_code"] == "VALIDATION_ERROR"
    assert store.admin_analytics_access_logs == []

    # 2. n = 0 uniform suppression (G2-D3)
    zero_res = admin.get("/api/v1/admin/dashboard/overview?window=LAST_7_DAYS")
    assert zero_res.status_code == 200
    assert zero_res.headers["X-RateLimit-Limit"] == "20"
    assert zero_res.headers["X-RateLimit-Remaining"] == "19"
    assert "X-RateLimit-Reset" in zero_res.headers
    assert "X-Correlation-Id" in zero_res.headers
    zero_body = zero_res.json()
    assert zero_body["meta"] == {"has_suppressed_buckets": False, "window": "LAST_7_DAYS"}
    assert all(
        item["suppressed"] is True
        and item["value"] is None
        and item["cohort_size"] is None
        and item["suppression_reason"] == "COHORT_BELOW_THRESHOLD"
        for item in zero_body["data"]
    )

    # 3. Seed 6 learners: tests n=5, n=6, COMPLEMENTARY_SUPPRESSION, and dynamic top-N omission
    mod1_id, mod2_id = _seed_cohort(store, 6)

    ov_res = admin.get("/api/v1/admin/dashboard/overview?window=ALL_TIME")
    assert ov_res.status_code == 200
    ov_body = ov_res.json()
    ov_by_metric = {item["metric"]: item for item in ov_body["data"]}
    assert ov_by_metric["total_accounts"]["value"] == 6
    assert ov_by_metric["total_accounts"]["suppressed"] is False
    assert ov_by_metric["feature_adoption_tracking"]["value"] == 5
    assert ov_by_metric["feature_adoption_guidance"]["value"] == 6
    assert ov_by_metric["guidance_progress_read_only"]["suppression_reason"] == "COHORT_BELOW_THRESHOLD"
    assert ov_by_metric["guidance_progress_completed"]["suppression_reason"] == "COMPLEMENTARY_SUPPRESSION"
    assert ov_body["meta"]["has_suppressed_buckets"] is True

    lr_res = admin.get("/api/v1/admin/dashboard/learning?window=LAST_30_DAYS")
    assert lr_res.status_code == 200
    lr_body = lr_res.json()
    lr_by_metric = {item["metric"]: item for item in lr_body["data"]}
    assert not any("quiz" in m.lower() for m in lr_by_metric)
    assert lr_by_metric["guidance_learners_total"]["value"] == 6
    assert lr_by_metric["guidance_learners_completed"]["suppression_reason"] == "COMPLEMENTARY_SUPPRESSION"
    assert lr_by_metric["tracking_quality_confirmed"]["suppression_reason"] == "COMPLEMENTARY_SUPPRESSION"
    assert lr_by_metric["forecast_quality_high"]["value"] == 5
    assert lr_by_metric[f"guidance_module_learners:{mod1_id}"]["value"] == 5
    assert f"guidance_module_learners:{mod2_id}" not in lr_by_metric
    assert lr_body["meta"]["has_suppressed_buckets"] is True


def test_ws6_rate_limit_20_per_60s_atomic_audit_isolation_and_fail_closed() -> None:
    store = SyntheticPostgRESTStore()
    admin1 = _make_client(store, user_id=ADMIN_1, role="admin")
    admin2 = _make_client(store, user_id=ADMIN_2, role="admin")

    # Requests 1..20 succeed; 20th has remaining=0
    last_ok = None
    for idx in range(20):
        resp = admin1.get("/api/v1/admin/dashboard/overview?window=LAST_30_DAYS")
        assert resp.status_code == 200, f"call {idx + 1} failed with {resp.status_code}"
        last_ok = resp
    assert last_ok is not None
    assert last_ok.headers["X-RateLimit-Limit"] == "20"
    assert last_ok.headers["X-RateLimit-Remaining"] == "0"

    # 21st request returns HTTP 429 with Retry-After + X-RateLimit-* + RATE_LIMITED error envelope
    limited = admin1.get("/api/v1/admin/dashboard/overview?window=LAST_30_DAYS")
    assert limited.status_code == 429
    assert limited.json()["error_code"] == "RATE_LIMITED"
    assert int(limited.headers["Retry-After"]) >= 1
    assert limited.headers["X-RateLimit-Limit"] == "20"
    assert limited.headers["X-RateLimit-Remaining"] == "0"
    assert "X-RateLimit-Reset" in limited.headers
    assert "X-Correlation-Id" in limited.headers

    # Audit log recorded 20 ALLOWED + 1 RATE_LIMITED (strictly zero DENIED DB rows)
    outcomes = [row["outcome"] for row in store.admin_analytics_access_logs]
    assert outcomes.count("ALLOWED") == 20
    assert outcomes.count("RATE_LIMITED") == 1
    assert "DENIED" not in outcomes

    # Independent endpoint bucket (admin1 learning) and independent admin bucket (admin2 overview) succeed
    assert admin1.get("/api/v1/admin/dashboard/learning").status_code == 200
    assert admin2.get("/api/v1/admin/dashboard/overview").status_code == 200

    # Window rollover resets admin1 overview bucket
    store.analytics_rate_limit_window_id += 1
    assert admin1.get("/api/v1/admin/dashboard/overview").status_code == 200

    # Fail-closed on upstream DB failure or malformed RPC payload (never serve unthrottled data)
    store.fail_analytics_rpc = True
    assert admin1.get("/api/v1/admin/dashboard/overview").status_code == 502
    store.fail_analytics_rpc = False

    store.malformed_analytics_rpc = True
    assert admin1.get("/api/v1/admin/dashboard/learning").status_code == 502
    store.malformed_analytics_rpc = False


def test_ws6_openapi_contract_achieves_full_65_of_65_parity_with_429_and_422() -> None:
    repo_root = Path(__file__).resolve().parents[3]
    spec = json.loads((repo_root / "contracts" / "openapi.json").read_text(encoding="utf-8"))

    # Verify additive 429 & 422 contract entries on both analytics paths
    for path in ("/admin/dashboard/overview", "/admin/dashboard/learning"):
        op = spec["paths"][path]["get"]
        assert "422" in op["responses"]
        assert "429" in op["responses"]
        assert op["responses"]["429"]["$ref"] == "#/components/responses/TooManyRequests"
    assert "TooManyRequests" in spec["components"]["responses"]

    # Verify full 65/65 FastAPI-to-OpenAPI route/method parity (normalizing path param names)
    def _normalize_path(raw_path: str) -> str:
        return re.sub(r"\{[^}]+\}", "{param}", raw_path)

    app = create_app()
    runtime_paths = app.openapi()["paths"]
    contract_ops: set[tuple[str, str]] = set()
    for path, methods in spec["paths"].items():
        for method in methods:
            if method.lower() in ("get", "post", "put", "patch", "delete"):
                contract_ops.add((_normalize_path(f"/api/v1{path}"), method.lower()))
    runtime_ops: set[tuple[str, str]] = set()
    for path, methods in runtime_paths.items():
        for method in methods:
            if method.lower() in ("get", "post", "put", "patch", "delete"):
                runtime_ops.add((_normalize_path(path), method.lower()))

    assert len(contract_ops) == 67
    missing = contract_ops - runtime_ops
    assert missing == set(), f"Missing OpenAPI operations in FastAPI runtime: {missing}"
    extra = runtime_ops - contract_ops
    assert extra == set(), f"Undocumented FastAPI runtime operations missing in OpenAPI: {extra}"

