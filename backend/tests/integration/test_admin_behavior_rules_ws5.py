from __future__ import annotations

from datetime import date, datetime, timezone
from uuid import UUID, uuid4

from fastapi.testclient import TestClient

from app.api.deps import get_postgrest_client, get_principal, get_settings
from app.core.auth import Principal
from app.main import create_app
from app.schemas.behavior import BehaviorRuleConfig
from app.schemas.budgets import Budget
from app.schemas.categories import Category
from app.schemas.periods import Period
from app.schemas.transactions import ExpenseTransaction
from app.services.behavior_engine import RULE_BUDGET_EXCEEDED, evaluate_behavior_rules
from app.services.financial_aggregator import PeriodLedgerInput
from tests.support.synthetic_postgrest import SyntheticPostgRESTStore, make_test_settings

ADMIN_ID = UUID("10000000-0000-4000-8000-000000000099")
ADMIN2_ID = UUID("10000000-0000-4000-8000-000000000098")
USER_ID = UUID("10000000-0000-4000-8000-000000000001")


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
            access_token=(
                f"synthetic-jwt:{user_id}:admin"
                if role == "admin"
                else f"synthetic-jwt:{user_id}"
            ),
        )

        def override_principal() -> Principal:
            return principal

        async def override_client():
            async with store.build_client(user_id, role=role) as client:
                yield client

        app.dependency_overrides[get_principal] = override_principal
        app.dependency_overrides[get_postgrest_client] = override_client
    return TestClient(app)


def test_ws5_patch_behavior_rule_requires_auth_and_trusted_admin() -> None:
    store = SyntheticPostgRESTStore()
    anon = _make_client(store, user_id=None)
    learner = _make_client(store, user_id=USER_ID, role="user")

    payload = {"expected_version": 1, "parameters": {"threshold": 1.10}}
    r_anon = anon.patch("/api/v1/admin/behavior-rules/BUDGET_EXCEEDED", json=payload)
    assert r_anon.status_code == 401
    assert r_anon.json()["error_code"] == "UNAUTHORIZED"

    r_user = learner.patch("/api/v1/admin/behavior-rules/BUDGET_EXCEEDED", json=payload)
    assert r_user.status_code == 403
    assert r_user.json()["error_code"] == "FORBIDDEN"


def test_ws5_valid_updates_boundaries_version_increment_and_audit() -> None:
    store = SyntheticPostgRESTStore()
    admin = _make_client(store, user_id=ADMIN_ID, role="admin")

    # BUDGET_EXCEEDED: max boundary 1.25 -> version 1 -> 2; min boundary 1.00 -> version 2 -> 3
    r1 = admin.patch(
        "/api/v1/admin/behavior-rules/BUDGET_EXCEEDED",
        json={"expected_version": 1, "parameters": {"threshold": 1.25}},
    )
    assert r1.status_code == 200
    d1 = r1.json()["data"]
    assert d1["version"] == 2
    assert d1["parameters"]["threshold"] == 1.25
    assert d1["parameters"]["severity"] == "CRITICAL"
    assert d1["is_active"] is True

    r2 = admin.patch(
        "/api/v1/admin/behavior-rules/BUDGET_EXCEEDED",
        json={"expected_version": 2, "parameters": {"threshold": 1.00, "severity": "CRITICAL"}, "is_active": True},
    )
    assert r2.status_code == 200
    assert r2.json()["data"]["version"] == 3

    # HIGH_SPENDING_PACE: max corner (0.45, 0.45) sum=0.90 + deactivate -> min corner (0.10, 0.15) + activate
    r3 = admin.patch(
        "/api/v1/admin/behavior-rules/HIGH_SPENDING_PACE",
        json={
            "expected_version": 1,
            "parameters": {"threshold_gap": 0.45, "minimum_elapsed_ratio": 0.45},
            "is_active": False,
        },
    )
    assert r3.status_code == 200
    assert r3.json()["data"]["version"] == 2
    assert r3.json()["data"]["is_active"] is False

    r4 = admin.patch(
        "/api/v1/admin/behavior-rules/HIGH_SPENDING_PACE",
        json={
            "expected_version": 2,
            "parameters": {"threshold_gap": 0.10, "minimum_elapsed_ratio": 0.15},
            "is_active": True,
        },
    )
    assert r4.status_code == 200
    assert r4.json()["data"]["version"] == 3
    assert r4.json()["data"]["is_active"] is True

    # CATEGORY_SPENDING_SPIKE: min bounds (0.15, 5000, 2) + deactivate -> max bounds (1.50, 100000, 5) + activate
    r5 = admin.patch(
        "/api/v1/admin/behavior-rules/CATEGORY_SPENDING_SPIKE",
        json={
            "expected_version": 1,
            "parameters": {
                "increase_threshold": 0.15,
                "min_previous_daily_average": 5000,
                "min_current_spending_days": 2,
            },
            "is_active": False,
        },
    )
    assert r5.status_code == 200
    assert r5.json()["data"]["version"] == 2
    assert r5.json()["data"]["is_active"] is False
    assert r5.json()["data"]["parameters"]["window_days"] == 7
    assert r5.json()["data"]["parameters"]["min_confirmed_days"] == 5

    r6 = admin.patch(
        "/api/v1/admin/behavior-rules/CATEGORY_SPENDING_SPIKE",
        json={
            "expected_version": 2,
            "parameters": {
                "increase_threshold": 1.50,
                "min_previous_daily_average": 100000,
                "min_current_spending_days": 5,
            },
            "is_active": True,
        },
    )
    assert r6.status_code == 200
    assert r6.json()["data"]["version"] == 3
    assert r6.json()["data"]["is_active"] is True

    # Immutable audit records created for all 6 mutations
    audit_logs = [
        log for log in store.admin_audit_logs
        if log["resource_type"] == "behavior_rules" and log["action"] == "UPDATE"
    ]
    assert len(audit_logs) == 6
    assert all(log["admin_id"] == str(ADMIN_ID) for log in audit_logs)


def test_ws5_rejects_out_of_range_and_cross_parameter_and_type_spoofing() -> None:
    store = SyntheticPostgRESTStore()
    admin = _make_client(store, user_id=ADMIN_ID, role="admin")

    invalid_cases = [
        # Out of bounds immediately outside [min, max]
        ("BUDGET_EXCEEDED", {"expected_version": 1, "parameters": {"threshold": 0.99}}),
        ("BUDGET_EXCEEDED", {"expected_version": 1, "parameters": {"threshold": 1.26}}),
        ("HIGH_SPENDING_PACE", {"expected_version": 1, "parameters": {"threshold_gap": 0.09, "minimum_elapsed_ratio": 0.20}}),
        ("HIGH_SPENDING_PACE", {"expected_version": 1, "parameters": {"threshold_gap": 0.46, "minimum_elapsed_ratio": 0.20}}),
        ("HIGH_SPENDING_PACE", {"expected_version": 1, "parameters": {"threshold_gap": 0.20, "minimum_elapsed_ratio": 0.14}}),
        ("HIGH_SPENDING_PACE", {"expected_version": 1, "parameters": {"threshold_gap": 0.20, "minimum_elapsed_ratio": 0.46}}),
        # Cross-parameter sum > 0.90
        ("HIGH_SPENDING_PACE", {"expected_version": 1, "parameters": {"threshold_gap": 0.46, "minimum_elapsed_ratio": 0.45}}),
        ("HIGH_SPENDING_PACE", {"expected_version": 1, "parameters": {"threshold_gap": 0.50, "minimum_elapsed_ratio": 0.50}}),
        # CATEGORY_SPENDING_SPIKE out of bounds
        ("CATEGORY_SPENDING_SPIKE", {"expected_version": 1, "parameters": {"increase_threshold": 0.14}}),
        ("CATEGORY_SPENDING_SPIKE", {"expected_version": 1, "parameters": {"increase_threshold": 1.51}}),
        ("CATEGORY_SPENDING_SPIKE", {"expected_version": 1, "parameters": {"min_previous_daily_average": 4999}}),
        ("CATEGORY_SPENDING_SPIKE", {"expected_version": 1, "parameters": {"min_previous_daily_average": 100001}}),
        ("CATEGORY_SPENDING_SPIKE", {"expected_version": 1, "parameters": {"min_current_spending_days": 1}}),
        ("CATEGORY_SPENDING_SPIKE", {"expected_version": 1, "parameters": {"min_current_spending_days": 6}}),
        # Invalid integer Rupiah (float / decimal)
        ("CATEGORY_SPENDING_SPIKE", {"expected_version": 1, "parameters": {"min_previous_daily_average": 10000.5}}),
        ("CATEGORY_SPENDING_SPIKE", {"expected_version": 1, "parameters": {"min_previous_daily_average": 10000.0}}),
        ("CATEGORY_SPENDING_SPIKE", {"expected_version": 1, "parameters": {"min_current_spending_days": 2.5}}),
        # Boolean numeric spoofing
        ("BUDGET_EXCEEDED", {"expected_version": 1, "parameters": {"threshold": True}}),
        ("BUDGET_EXCEEDED", {"expected_version": True, "parameters": {"threshold": 1.10}}),
        ("HIGH_SPENDING_PACE", {"expected_version": 1, "parameters": {"threshold_gap": False}}),
        ("CATEGORY_SPENDING_SPIKE", {"expected_version": 1, "parameters": {"min_current_spending_days": True}}),
        # Unknown JSON keys
        ("BUDGET_EXCEEDED", {"expected_version": 1, "parameters": {"threshold": 1.10, "unknown_key": 1}}),
        ("HIGH_SPENDING_PACE", {"expected_version": 1, "parameters": {"threshold_gap": 0.25, "foo": "bar"}}),
        ("CATEGORY_SPENDING_SPIKE", {"expected_version": 1, "parameters": {"increase_threshold": 0.40, "extra": 2}}),
        # Immutable fields
        ("BUDGET_EXCEEDED", {"expected_version": 1, "parameters": {"severity": "WARNING"}}),
        ("HIGH_SPENDING_PACE", {"expected_version": 1, "parameters": {"severity": "CRITICAL"}}),
        ("CATEGORY_SPENDING_SPIKE", {"expected_version": 1, "parameters": {"severity": "CRITICAL"}}),
        ("CATEGORY_SPENDING_SPIKE", {"expected_version": 1, "parameters": {"window_days": 14}}),
        ("CATEGORY_SPENDING_SPIKE", {"expected_version": 1, "parameters": {"min_confirmed_days": 4}}),
        # BUDGET_EXCEEDED deactivation forbidden
        ("BUDGET_EXCEEDED", {"expected_version": 1, "is_active": False}),
        # Missing expected_version or empty payload
        ("BUDGET_EXCEEDED", {"parameters": {"threshold": 1.10}}),
        ("BUDGET_EXCEEDED", {"expected_version": 1}),
        ("BUDGET_EXCEEDED", {"expected_version": 1, "parameters": {}}),
    ]

    for rule_key, payload in invalid_cases:
        res = admin.patch(f"/api/v1/admin/behavior-rules/{rule_key}", json=payload)
        assert res.status_code == 422, (rule_key, payload, res.status_code, res.text)
        assert res.json()["error_code"] == "VALIDATION_ERROR"

    # Raw JSON NaN / Infinity rejection
    for raw_body in (
        '{"expected_version": 1, "parameters": {"threshold": NaN}}',
        '{"expected_version": 1, "parameters": {"threshold": Infinity}}',
    ):
        res = admin.patch(
            "/api/v1/admin/behavior-rules/BUDGET_EXCEEDED",
            content=raw_body,
            headers={"Content-Type": "application/json"},
        )
        assert res.status_code == 422, (raw_body, res.status_code, res.text)

    # Unknown rule_key returns 404
    res_nf = admin.patch(
        "/api/v1/admin/behavior-rules/UNKNOWN_RULE",
        json={"expected_version": 1, "is_active": False},
    )
    assert res_nf.status_code == 404

    # Zero audit entries written for rejected updates
    assert store.admin_audit_logs == []


def test_ws5_concurrent_update_conflict_returns_409_without_overwriting() -> None:
    store = SyntheticPostgRESTStore()
    admin1 = _make_client(store, user_id=ADMIN_ID, role="admin")
    admin2 = _make_client(store, user_id=ADMIN2_ID, role="admin")

    # Both admins read version 1
    assert admin1.get("/api/v1/admin/behavior-rules/BUDGET_EXCEEDED").json()["data"]["version"] == 1
    assert admin2.get("/api/v1/admin/behavior-rules/BUDGET_EXCEEDED").json()["data"]["version"] == 1

    # Admin 1 succeeds (v1 -> v2)
    r1 = admin1.patch(
        "/api/v1/admin/behavior-rules/BUDGET_EXCEEDED",
        json={"expected_version": 1, "parameters": {"threshold": 1.15}},
    )
    assert r1.status_code == 200
    assert r1.json()["data"]["version"] == 2

    # Admin 2 submits stale expected_version=1 -> 409 Conflict; Admin 1's value preserved
    r2 = admin2.patch(
        "/api/v1/admin/behavior-rules/BUDGET_EXCEEDED",
        json={"expected_version": 1, "parameters": {"threshold": 1.20}},
    )
    assert r2.status_code == 409
    assert r2.json()["error_code"] == "CONFLICT"

    latest = admin2.get("/api/v1/admin/behavior-rules/BUDGET_EXCEEDED").json()["data"]
    assert latest["version"] == 2
    assert latest["parameters"]["threshold"] == 1.15


def test_ws5_updated_rule_preserves_behavior_engine_precedence() -> None:
    """Updated BUDGET_EXCEEDED threshold (e.g. 1.10) preserves engine precedence over HIGH_SPENDING_PACE."""
    store = SyntheticPostgRESTStore()
    admin = _make_client(store, user_id=ADMIN_ID, role="admin")

    upd = admin.patch(
        "/api/v1/admin/behavior-rules/BUDGET_EXCEEDED",
        json={"expected_version": 1, "parameters": {"threshold": 1.10}},
    )
    assert upd.status_code == 200

    rules = [BehaviorRuleConfig.from_db_row(row) for row in store.behavior_rules.values()]
    period = Period(
        id=UUID("30000000-0000-4000-8000-000000000001"),
        name="Desember 2026",
        start_date=date(2026, 12, 1),
        end_date=date(2026, 12, 30),
        opening_balance=500000,
        status="ACTIVE",
    )
    cat_id = UUID("20000000-0000-4000-8000-000000000001")
    ledger = PeriodLedgerInput(
        period=period,
        incomes=[],
        expenses=[
            ExpenseTransaction(
                id=uuid4(),
                period_id=period.id,
                category_id=cat_id,
                amount=110000,
                transaction_date=date(2026, 12, 10),
                note="Synthetic",
                entry_mode="QUICK_ADD",
                created_at=datetime(2026, 12, 10, 10, 0, tzinfo=timezone.utc),
            )
        ],
        daily_summaries=[],
        daily_tracking=[],
        budgets=[Budget(id=uuid4(), period_id=period.id, category_id=cat_id, budget_amount=100000)],
        categories_by_id={
            cat_id: Category(id=cat_id, name="Makanan", transaction_type="EXPENSE", is_active=True)
        },
    )
    insights = evaluate_behavior_rules(
        user_id=USER_ID,
        ledger=ledger,
        rules=rules,
        as_of_date=date(2026, 12, 10),
    )
    assert len(insights) == 1
    assert insights[0].rule_key == RULE_BUDGET_EXCEEDED
    assert insights[0].severity == "CRITICAL"
    assert insights[0].rule_version == 2
