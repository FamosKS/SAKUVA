from __future__ import annotations

from datetime import date, datetime, timezone
import json
from typing import Any
from urllib.parse import parse_qs
from uuid import UUID, uuid4

import httpx

from app.core.config import Settings
from app.core.postgrest import PostgRESTClient

DEFAULT_SYSTEM_CATEGORIES: tuple[dict[str, Any], ...] = (
    {
        "id": "21000000-0000-4000-8000-000000000001",
        "user_id": None,
        "name": "Makanan & Minuman",
        "transaction_type": "EXPENSE",
        "is_active": True,
    },
    {
        "id": "21000000-0000-4000-8000-000000000002",
        "user_id": None,
        "name": "Transportasi",
        "transaction_type": "EXPENSE",
        "is_active": True,
    },
    {
        "id": "21000000-0000-4000-8000-000000000003",
        "user_id": None,
        "name": "Kebutuhan Kuliah & Sekolah",
        "transaction_type": "EXPENSE",
        "is_active": True,
    },
    {
        "id": "21000000-0000-4000-8000-000000000004",
        "user_id": None,
        "name": "Hiburan & Sosial",
        "transaction_type": "EXPENSE",
        "is_active": True,
    },
    {
        "id": "21000000-0000-4000-8000-000000000005",
        "user_id": None,
        "name": "Pengeluaran Lainnya",
        "transaction_type": "EXPENSE",
        "is_active": True,
    },
    {
        "id": "21000000-0000-4000-8000-000000000006",
        "user_id": None,
        "name": "Uang Saku",
        "transaction_type": "INCOME",
        "is_active": True,
    },
    {
        "id": "21000000-0000-4000-8000-000000000007",
        "user_id": None,
        "name": "Beasiswa & Bonus",
        "transaction_type": "INCOME",
        "is_active": True,
    },
    {
        "id": "21000000-0000-4000-8000-000000000008",
        "user_id": None,
        "name": "Pemasukan Lainnya",
        "transaction_type": "INCOME",
        "is_active": True,
    },
)

DEFAULT_BEHAVIOR_RULES: tuple[dict[str, Any], ...] = (
    {
        "id": "c1000000-0000-4000-8000-000000000001",
        "rule_key": "BUDGET_EXCEEDED",
        "parameters": {"threshold": 1.0, "severity": "CRITICAL"},
        "version": "1",
        "is_active": True,
    },
    {
        "id": "c1000000-0000-4000-8000-000000000002",
        "rule_key": "HIGH_SPENDING_PACE",
        "parameters": {
            "threshold_gap": 0.20,
            "minimum_elapsed_ratio": 0.20,
            "severity": "WARNING",
        },
        "version": "1",
        "is_active": True,
    },
    {
        "id": "c1000000-0000-4000-8000-000000000003",
        "rule_key": "CATEGORY_SPENDING_SPIKE",
        "parameters": {
            "increase_threshold": 0.30,
            "min_previous_daily_average": 10000,
            "min_current_spending_days": 2,
            "window_days": 7,
            "min_confirmed_days": 5,
            "severity": "WARNING",
        },
        "version": "1",
        "is_active": True,
    },
)


def make_test_settings() -> Settings:
    return Settings(
        SUPABASE_URL="https://zustwhsvmpxkqkzwmhva.supabase.co",
        SUPABASE_PUBLISHABLE_KEY="synthetic-publishable",
        SUPABASE_JWKS_URL="https://zustwhsvmpxkqkzwmhva.supabase.co/auth/v1/.well-known/jwks.json",
        SUPABASE_ISSUER="https://zustwhsvmpxkqkzwmhva.supabase.co/auth/v1",
        SUPABASE_AUDIENCE="authenticated",
        POSTGREST_URL="http://127.0.0.1:55421/rest/v1",
    )


def _select_columns(row: dict[str, Any], select_expr: str | None) -> dict[str, Any]:
    if not select_expr or select_expr == "*":
        return dict(row)
    cols = [c.strip() for c in select_expr.split(",") if c.strip()]
    return {col: row.get(col) for col in cols}


def _apply_order(rows: list[dict[str, Any]], order_expr: str | None) -> list[dict[str, Any]]:
    if not order_expr:
        return rows
    result = list(rows)
    parts = [p.strip() for p in order_expr.split(",") if p.strip()]
    for part in reversed(parts):
        pieces = part.split(".")
        col = pieces[0]
        desc = len(pieces) > 1 and pieces[1] == "desc"
        if "nullslast" in pieces:
            nulls_last = True
        elif "nullsfirst" in pieces:
            nulls_last = False
        else:
            nulls_last = not desc
        non_null = [item for item in result if item.get(col) is not None]
        nulls = [item for item in result if item.get(col) is None]
        non_null.sort(key=lambda item: item.get(col), reverse=desc)
        result = non_null + nulls if nulls_last else nulls + non_null
    return result


def _apply_slice(rows: list[dict[str, Any]], params: dict[str, list[str]]) -> list[dict[str, Any]]:
    offset = int(params.get("offset", ["0"])[0])
    limit_raw = params.get("limit", [None])[0]
    if limit_raw is None:
        return rows[offset:]
    limit = int(limit_raw)
    return rows[offset : offset + limit]


def _matches_filter(value: Any, expr: str) -> bool:
    if expr.startswith("eq."):
        expected = expr[3:]
        if isinstance(value, bool):
            return str(value).lower() == expected.lower()
        return str(value) == expected
    if expr.startswith("neq."):
        return str(value) != expr[4:]
    if expr.startswith("lte."):
        return str(value) <= expr[4:]
    if expr.startswith("gte."):
        return str(value) >= expr[4:]
    if expr == "is.null":
        return value is None
    if expr.startswith("in.(") and expr.endswith(")"):
        allowed = {item.strip() for item in expr[4:-1].split(",") if item.strip()}
        return value is not None and str(value) in allowed
    raise ValueError(f"Unsupported synthetic filter: {expr}")


def _apply_and_filters(
    rows: list[dict[str, Any]],
    and_exprs: list[str],
) -> list[dict[str, Any]]:
    filtered = list(rows)
    for raw in and_exprs:
        inner = raw.strip()
        if inner.startswith("(") and inner.endswith(")"):
            inner = inner[1:-1]
        for clause in [c.strip() for c in inner.split(",") if c.strip()]:
            col, expr = clause.split(".", 1)
            filtered = [r for r in filtered if _matches_filter(r.get(col), expr)]
    return filtered


class SyntheticPostgRESTStore:
    """In-memory PostgREST simulator enforcing RLS, M-01 exclusion, M-03 triggers, and M-04 categories."""

    def __init__(self) -> None:
        self.profiles: dict[str, dict[str, Any]] = {}
        self.consents: list[dict[str, Any]] = []
        self.periods: dict[str, dict[str, Any]] = {}
        self.categories: dict[str, dict[str, Any]] = {
            row["id"]: dict(row) for row in DEFAULT_SYSTEM_CATEGORIES
        }
        self.incomes: dict[str, dict[str, Any]] = {}
        self.expenses: dict[str, dict[str, Any]] = {}
        self.templates: dict[str, dict[str, Any]] = {}
        self.budgets: dict[str, dict[str, Any]] = {}
        self.daily_summaries: dict[tuple[str, str], dict[str, Any]] = {}
        self.daily_tracking: dict[tuple[str, str], dict[str, Any]] = {}
        self.behavior_rules: dict[str, dict[str, Any]] = {
            r["id"]: {
                **r,
                "parameters": dict(r["parameters"]),
            }
            for r in DEFAULT_BEHAVIOR_RULES
        }
        self.behavior_insights: dict[str, dict[str, Any]] = {}
        self.forecast_runs: dict[str, dict[str, Any]] = {}
        self.learning_modules: dict[str, dict[str, Any]] = {}
        self.lessons: dict[str, dict[str, Any]] = {}
        self.guidance_context_mappings: dict[str, dict[str, Any]] = {}
        self.learning_progress: dict[tuple[str, str], dict[str, Any]] = {}
        self.admin_audit_logs: list[dict[str, Any]] = []
        self.admin_analytics_rate_limits: dict[tuple[str, str, int], int] = {}
        self.admin_analytics_access_logs: list[dict[str, Any]] = []
        self.analytics_rate_limit_window_id: int = 1
        self.fail_analytics_rpc: bool = False
        self.malformed_analytics_rpc: bool = False
        self._tick = 0

    def _next_timestamp(self) -> str:
        self._tick += 1
        return datetime(2026, 11, 23, 12, 0, self._tick % 60, self._tick * 1000, timezone.utc).isoformat()

    def _record_admin_audit(
        self,
        *,
        admin_id: str,
        action: str,
        resource_type: str,
        resource_id: str | None,
    ) -> None:
        self.admin_audit_logs.append(
            {
                "id": str(uuid4()),
                "admin_id": admin_id,
                "action": action,
                "resource_type": resource_type,
                "resource_id": resource_id,
                "created_at": self._next_timestamp(),
            }
        )

    def build_client(self, caller_user_id: UUID, *, role: str = "user") -> PostgRESTClient:
        token = (
            f"synthetic-jwt:{caller_user_id}:admin"
            if role.strip().lower() == "admin"
            else f"synthetic-jwt:{caller_user_id}"
        )

        def handler(request: httpx.Request) -> httpx.Response:
            return self._handle(request)

        return PostgRESTClient(
            make_test_settings(),
            token,
            transport=httpx.MockTransport(handler),
        )

    def _caller_from_request(self, request: httpx.Request) -> tuple[str, bool] | None:
        auth = request.headers.get("Authorization", "")
        if not auth.startswith("Bearer synthetic-jwt:"):
            return None
        raw = auth.removeprefix("Bearer synthetic-jwt:")
        if raw.endswith(":admin"):
            return raw.removesuffix(":admin"), True
        return raw, False

    def _handle(self, request: httpx.Request) -> httpx.Response:
        parsed_caller = self._caller_from_request(request)
        if not parsed_caller:
            return httpx.Response(401, json={"message": "Unauthorized"})
        caller_id, is_admin = parsed_caller

        table = request.url.path.rstrip("/").split("/")[-1]
        params = parse_qs(request.url.query.decode("utf-8"))
        prefer = request.headers.get("Prefer", "")
        body = json.loads(request.content.decode("utf-8")) if request.content else None

        if "/rpc/" in request.url.path:
            return self._handle_rpc(
                table, request.method, caller_id, body, is_admin=is_admin
            )
        if table == "profiles":
            return self._handle_profiles(request.method, caller_id, params, prefer, body)
        if table == "consent_records":
            return self._handle_consents(request.method, caller_id, params, body)
        if table == "financial_periods":
            return self._handle_periods(request.method, caller_id, params, body)
        if table == "categories":
            return self._handle_categories(request.method, caller_id, params, body)
        if table == "income_transactions":
            return self._handle_incomes(request.method, caller_id, params, body)
        if table == "expense_transactions":
            return self._handle_expenses(request.method, caller_id, params, body)
        if table == "transaction_templates":
            return self._handle_templates(request.method, caller_id, params, body)
        if table == "budgets":
            return self._handle_budgets(request.method, caller_id, params, body)
        if table == "daily_tracking_status":
            return self._handle_daily_tracking_table(request.method, caller_id, params)
        if table == "daily_expense_summaries":
            return self._handle_daily_summaries_table(request.method, caller_id, params)
        if table == "behavior_rules":
            return self._handle_behavior_rules(request.method, params, is_admin=is_admin)
        if table == "behavior_insights":
            return self._handle_behavior_insights(request.method, caller_id, params, body)
        if table == "forecast_runs":
            return self._handle_forecast_runs(request.method, caller_id, params, body)
        if table == "learning_modules":
            return self._handle_learning_modules(
                request.method, caller_id, params, body, is_admin=is_admin
            )
        if table == "lessons":
            return self._handle_lessons(
                request.method, caller_id, params, body, is_admin=is_admin
            )
        if table == "guidance_context_mappings":
            return self._handle_guidance_context_mappings(
                request.method, caller_id, params, body, is_admin=is_admin
            )
        if table == "learning_progress":
            return self._handle_learning_progress(request.method, caller_id, params, prefer, body)
        if table == "admin_audit_logs":
            return self._handle_admin_audit_logs(request.method, params, is_admin=is_admin)
        return httpx.Response(404, json={"message": f"Unknown table {table}"})

    def seed_daily_summary(
        self,
        *,
        user_id: UUID | str,
        period_id: UUID | str,
        tracking_date: str,
        total_amount: int,
        note: str | None = None,
    ) -> dict[str, Any]:
        uid = str(user_id)
        pid = str(period_id)
        row = {
            "id": str(uuid4()),
            "user_id": uid,
            "period_id": pid,
            "tracking_date": tracking_date,
            "total_amount": total_amount,
            "note": note,
        }
        self.daily_summaries[(uid, tracking_date)] = row
        self.daily_tracking[(uid, tracking_date)] = {
            "id": str(uuid4()),
            "user_id": uid,
            "period_id": pid,
            "tracking_date": tracking_date,
            "status": "DAILY_SUMMARY",
            "confirmed_at": self._next_timestamp(),
        }
        return row

    def seed_daily_tracking(
        self,
        *,
        user_id: UUID | str,
        period_id: UUID | str,
        tracking_date: str,
        status: str,
    ) -> dict[str, Any]:
        uid = str(user_id)
        pid = str(period_id)
        confirmed_at = None if status in ("INCOMPLETE", "UNKNOWN") else self._next_timestamp()
        row = {
            "id": str(uuid4()),
            "user_id": uid,
            "period_id": pid,
            "tracking_date": tracking_date,
            "status": status,
            "confirmed_at": confirmed_at,
        }
        self.daily_tracking[(uid, tracking_date)] = row
        return row

    def _handle_profiles(
        self,
        method: str,
        caller_id: str,
        params: dict[str, list[str]],
        prefer: str,
        body: dict[str, Any] | None,
    ) -> httpx.Response:
        select_expr = params.get("select", [None])[0]
        if method == "GET":
            rows = [r for r in self.profiles.values() if r["id"] == caller_id]
            for col in ("id",):
                for expr in params.get(col, []):
                    rows = [r for r in rows if _matches_filter(r.get(col), expr)]
            return httpx.Response(200, json=[_select_columns(r, select_expr) for r in rows])

        if method == "POST":
            assert isinstance(body, dict)
            target_id = body.get("id")
            if target_id != caller_id:
                return httpx.Response(403, json={"code": "42501", "message": "new row violates row-level security policy"})
            merge = "resolution=merge-duplicates" in prefer
            existing = self.profiles.get(caller_id)
            if existing is not None:
                if not merge:
                    return httpx.Response(409, json={"code": "23505", "message": "duplicate key value"})
                updated = dict(existing)
                for key in ("display_name", "education_level", "age_group"):
                    if key in body:
                        updated[key] = body[key]
                self.profiles[caller_id] = updated
                row = updated
            else:
                row = {
                    "id": caller_id,
                    "display_name": body.get("display_name"),
                    "education_level": body.get("education_level"),
                    "age_group": body.get("age_group"),
                    "created_at": self._next_timestamp(),
                }
                self.profiles[caller_id] = row
            return httpx.Response(201, json=[_select_columns(row, select_expr)])

        return httpx.Response(405)

    def _handle_consents(
        self,
        method: str,
        caller_id: str,
        params: dict[str, list[str]],
        body: dict[str, Any] | None,
    ) -> httpx.Response:
        select_expr = params.get("select", [None])[0]
        if method == "GET":
            rows = [r for r in self.consents if r["user_id"] == caller_id]
            for col in ("user_id", "consent_type", "status"):
                for expr in params.get(col, []):
                    rows = [r for r in rows if _matches_filter(r.get(col), expr)]
            rows = _apply_order(rows, params.get("order", [None])[0])
            rows = _apply_slice(rows, params)
            return httpx.Response(200, json=[_select_columns(r, select_expr) for r in rows])

        if method == "POST":
            assert isinstance(body, dict)
            if body.get("user_id") != caller_id:
                return httpx.Response(403, json={"code": "42501", "message": "row-level security violation"})
            row = {
                "id": str(uuid4()),
                "user_id": caller_id,
                "consent_type": body["consent_type"],
                "status": body["status"],
                "policy_version": body["policy_version"],
                "recorded_at": self._next_timestamp(),
            }
            self.consents.append(row)
            return httpx.Response(201, json=[_select_columns(row, select_expr)])

        return httpx.Response(405)

    def _period_overlaps(
        self,
        owner_id: str,
        start_s: str,
        end_s: str,
        *,
        exclude_id: str | None = None,
    ) -> bool:
        new_start = date.fromisoformat(start_s)
        new_end = date.fromisoformat(end_s)
        for row in self.periods.values():
            if row["user_id"] != owner_id or row["id"] == exclude_id:
                continue
            cur_start = date.fromisoformat(row["start_date"])
            cur_end = date.fromisoformat(row["end_date"])
            if cur_start <= new_end and cur_end >= new_start:
                return True
        return False

    def _handle_periods(
        self,
        method: str,
        caller_id: str,
        params: dict[str, list[str]],
        body: dict[str, Any] | None,
    ) -> httpx.Response:
        select_expr = params.get("select", [None])[0]
        if method == "GET":
            rows = [r for r in self.periods.values() if r["user_id"] == caller_id]
            for col in ("id", "user_id", "start_date", "end_date", "status"):
                for expr in params.get(col, []):
                    rows = [r for r in rows if _matches_filter(r.get(col), expr)]
            rows = _apply_order(rows, params.get("order", [None])[0])
            rows = _apply_slice(rows, params)
            return httpx.Response(200, json=[_select_columns(r, select_expr) for r in rows])

        if method == "POST":
            assert isinstance(body, dict)
            if body.get("user_id") != caller_id:
                return httpx.Response(403, json={"code": "42501", "message": "row-level security violation"})
            if date.fromisoformat(body["end_date"]) < date.fromisoformat(body["start_date"]):
                return httpx.Response(400, json={"code": "23514", "message": "financial_period_dates_check"})
            if self._period_overlaps(caller_id, body["start_date"], body["end_date"]):
                return httpx.Response(
                    409,
                    json={
                        "code": "23P01",
                        "message": 'conflicting key value violates exclusion constraint "financial_periods_no_overlap"',
                    },
                )
            row = {
                "id": str(uuid4()),
                "user_id": caller_id,
                "name": body["name"],
                "start_date": body["start_date"],
                "end_date": body["end_date"],
                "opening_balance": body.get("opening_balance", 0),
                "status": body.get("status", "ACTIVE"),
            }
            self.periods[row["id"]] = row
            return httpx.Response(201, json=[_select_columns(row, select_expr)])

        if method == "PATCH":
            assert isinstance(body, dict)
            rows = [r for r in self.periods.values() if r["user_id"] == caller_id]
            for col in ("id", "user_id"):
                for expr in params.get(col, []):
                    rows = [r for r in rows if _matches_filter(r.get(col), expr)]
            updated_rows = []
            for row in rows:
                candidate = {**row, **body}
                if date.fromisoformat(candidate["end_date"]) < date.fromisoformat(candidate["start_date"]):
                    return httpx.Response(400, json={"code": "23514", "message": "financial_period_dates_check"})
                if self._period_overlaps(
                    caller_id,
                    candidate["start_date"],
                    candidate["end_date"],
                    exclude_id=row["id"],
                ):
                    return httpx.Response(
                        409,
                        json={
                            "code": "23P01",
                            "message": 'conflicting key value violates exclusion constraint "financial_periods_no_overlap"',
                        },
                    )
                self.periods[row["id"]] = candidate
                updated_rows.append(_select_columns(candidate, select_expr))
            return httpx.Response(200, json=updated_rows)

        if method == "DELETE":
            rows = [r for r in self.periods.values() if r["user_id"] == caller_id]
            for col in ("id", "user_id"):
                for expr in params.get(col, []):
                    rows = [r for r in rows if _matches_filter(r.get(col), expr)]
            deleted = []
            for row in rows:
                self.periods.pop(row["id"], None)
                deleted.append(_select_columns(row, select_expr))
            return httpx.Response(200, json=deleted)

        return httpx.Response(405)

    def _handle_categories(
        self,
        method: str,
        caller_id: str,
        params: dict[str, list[str]],
        body: dict[str, Any] | None,
    ) -> httpx.Response:
        select_expr = params.get("select", [None])[0]
        if method == "GET":
            # RLS categories_read: user_id IS NULL OR auth.uid() = user_id
            rows = [
                r
                for r in self.categories.values()
                if r["user_id"] is None or r["user_id"] == caller_id
            ]
            for col in ("id", "user_id", "is_active", "transaction_type"):
                for expr in params.get(col, []):
                    rows = [r for r in rows if _matches_filter(r.get(col), expr)]
            if "or" in params:
                # Filter (user_id.is.null,user_id.eq.<uid>) already satisfied by RLS above
                pass
            rows = _apply_order(rows, params.get("order", [None])[0])
            rows = _apply_slice(rows, params)
            return httpx.Response(200, json=[_select_columns(r, select_expr) for r in rows])

        if method == "POST":
            assert isinstance(body, dict)
            if body.get("user_id") != caller_id:
                return httpx.Response(403, json={"code": "42501", "message": "row-level security violation"})
            if body.get("transaction_type") not in ("INCOME", "EXPENSE"):
                return httpx.Response(400, json={"code": "23514", "message": "categories_transaction_type_check"})
            row = {
                "id": str(uuid4()),
                "user_id": caller_id,
                "name": body["name"],
                "transaction_type": body["transaction_type"],
                "is_active": body.get("is_active", True),
            }
            self.categories[row["id"]] = row
            return httpx.Response(201, json=[_select_columns(row, select_expr)])

        if method == "PATCH":
            assert isinstance(body, dict)
            # RLS categories_owner_update: auth.uid() = user_id (never system user_id IS NULL)
            rows = [r for r in self.categories.values() if r["user_id"] == caller_id]
            for col in ("id", "user_id"):
                for expr in params.get(col, []):
                    rows = [r for r in rows if _matches_filter(r.get(col), expr)]
            updated = []
            for row in rows:
                candidate = {**row, **body}
                if candidate["transaction_type"] not in ("INCOME", "EXPENSE"):
                    return httpx.Response(400, json={"code": "23514", "message": "categories_transaction_type_check"})
                self.categories[row["id"]] = candidate
                updated.append(_select_columns(candidate, select_expr))
            return httpx.Response(200, json=updated)

        if method == "DELETE":
            return httpx.Response(403, json={"message": "Hard delete of categories should not be invoked"})

        return httpx.Response(405)

    def _validate_period_owner(self, caller_id: str, period_id: str | None) -> httpx.Response | None:
        if not period_id or period_id not in self.periods:
            return httpx.Response(
                409,
                json={"code": "23503", "message": "insert or update violates foreign key constraint"},
            )
        if self.periods[period_id]["user_id"] != caller_id:
            return httpx.Response(
                409,
                json={"code": "23503", "message": "period ownership mismatch"},
            )
        return None

    def _validate_category_owner(self, caller_id: str, category_id: str | None) -> httpx.Response | None:
        if not category_id or category_id not in self.categories:
            return httpx.Response(400, json={"code": "P0001", "message": "category not found"})
        cat = self.categories[category_id]
        if cat["user_id"] is not None and cat["user_id"] != caller_id:
            return httpx.Response(400, json={"code": "P0001", "message": "category ownership mismatch"})
        return None

    def _check_expense_tracking_conflict(self, caller_id: str, tx_date: str) -> httpx.Response | None:
        if (caller_id, tx_date) in self.daily_summaries:
            return httpx.Response(
                400,
                json={"code": "P0001", "message": "daily_summary_and_detail_conflict"},
            )
        tracking = self.daily_tracking.get((caller_id, tx_date))
        if tracking is not None:
            if tracking["status"] == "DAILY_SUMMARY":
                return httpx.Response(
                    400,
                    json={"code": "P0001", "message": "daily_summary_and_detail_conflict"},
                )
            if tracking["status"] == "NO_SPENDING":
                return httpx.Response(
                    400,
                    json={"code": "P0001", "message": "no_spending_and_detail_conflict"},
                )
        return None

    def _handle_incomes(
        self,
        method: str,
        caller_id: str,
        params: dict[str, list[str]],
        body: dict[str, Any] | None,
    ) -> httpx.Response:
        select_expr = params.get("select", [None])[0]
        if method == "GET":
            rows = [r for r in self.incomes.values() if r["user_id"] == caller_id]
            for col in ("id", "user_id", "period_id", "category_id", "transaction_date"):
                for expr in params.get(col, []):
                    rows = [r for r in rows if _matches_filter(r.get(col), expr)]
            if "and" in params:
                rows = _apply_and_filters(rows, params["and"])
            rows = _apply_order(rows, params.get("order", [None])[0])
            rows = _apply_slice(rows, params)
            return httpx.Response(200, json=[_select_columns(r, select_expr) for r in rows])

        if method == "POST":
            assert isinstance(body, dict)
            if body.get("user_id") != caller_id:
                return httpx.Response(403, json={"code": "42501", "message": "row-level security violation"})
            if not isinstance(body.get("amount"), int) or isinstance(body.get("amount"), bool) or body["amount"] <= 0:
                return httpx.Response(400, json={"code": "23514", "message": "income_transactions_amount_check"})
            err = self._validate_period_owner(caller_id, body.get("period_id"))
            if err is not None:
                return err
            err = self._validate_category_owner(caller_id, body.get("category_id"))
            if err is not None:
                return err
            row = {
                "id": str(uuid4()),
                "user_id": caller_id,
                "period_id": body["period_id"],
                "category_id": body["category_id"],
                "amount": body["amount"],
                "transaction_date": body["transaction_date"],
                "note": body.get("note"),
                "created_at": self._next_timestamp(),
            }
            self.incomes[row["id"]] = row
            return httpx.Response(201, json=[_select_columns(row, select_expr)])

        if method == "PATCH":
            assert isinstance(body, dict)
            rows = [r for r in self.incomes.values() if r["user_id"] == caller_id]
            for col in ("id", "user_id"):
                for expr in params.get(col, []):
                    rows = [r for r in rows if _matches_filter(r.get(col), expr)]
            updated = []
            for row in rows:
                candidate = {**row, **body}
                if (
                    not isinstance(candidate.get("amount"), int)
                    or isinstance(candidate.get("amount"), bool)
                    or candidate["amount"] <= 0
                ):
                    return httpx.Response(400, json={"code": "23514", "message": "income_transactions_amount_check"})
                err = self._validate_period_owner(caller_id, candidate.get("period_id"))
                if err is not None:
                    return err
                err = self._validate_category_owner(caller_id, candidate.get("category_id"))
                if err is not None:
                    return err
                self.incomes[row["id"]] = candidate
                updated.append(_select_columns(candidate, select_expr))
            return httpx.Response(200, json=updated)

        if method == "DELETE":
            rows = [r for r in self.incomes.values() if r["user_id"] == caller_id]
            for col in ("id", "user_id"):
                for expr in params.get(col, []):
                    rows = [r for r in rows if _matches_filter(r.get(col), expr)]
            deleted = []
            for row in rows:
                self.incomes.pop(row["id"], None)
                deleted.append(_select_columns(row, select_expr))
            return httpx.Response(200, json=deleted)

        return httpx.Response(405)

    def _handle_expenses(
        self,
        method: str,
        caller_id: str,
        params: dict[str, list[str]],
        body: dict[str, Any] | None,
    ) -> httpx.Response:
        select_expr = params.get("select", [None])[0]
        if method == "GET":
            rows = [r for r in self.expenses.values() if r["user_id"] == caller_id]
            for col in ("id", "user_id", "period_id", "category_id", "transaction_date"):
                for expr in params.get(col, []):
                    rows = [r for r in rows if _matches_filter(r.get(col), expr)]
            if "and" in params:
                rows = _apply_and_filters(rows, params["and"])
            rows = _apply_order(rows, params.get("order", [None])[0])
            rows = _apply_slice(rows, params)
            return httpx.Response(200, json=[_select_columns(r, select_expr) for r in rows])

        if method == "POST":
            assert isinstance(body, dict)
            if body.get("user_id") != caller_id:
                return httpx.Response(403, json={"code": "42501", "message": "row-level security violation"})
            if not isinstance(body.get("amount"), int) or isinstance(body.get("amount"), bool) or body["amount"] <= 0:
                return httpx.Response(400, json={"code": "23514", "message": "expense_transactions_amount_check"})
            err = self._validate_period_owner(caller_id, body.get("period_id"))
            if err is not None:
                return err
            err = self._validate_category_owner(caller_id, body.get("category_id"))
            if err is not None:
                return err
            err = self._check_expense_tracking_conflict(caller_id, body["transaction_date"])
            if err is not None:
                return err
            row = {
                "id": str(uuid4()),
                "user_id": caller_id,
                "period_id": body["period_id"],
                "category_id": body["category_id"],
                "amount": body["amount"],
                "transaction_date": body["transaction_date"],
                "note": body.get("note"),
                "entry_mode": body.get("entry_mode", "QUICK_ADD"),
                "created_at": self._next_timestamp(),
            }
            self.expenses[row["id"]] = row
            return httpx.Response(201, json=[_select_columns(row, select_expr)])

        if method == "PATCH":
            assert isinstance(body, dict)
            rows = [r for r in self.expenses.values() if r["user_id"] == caller_id]
            for col in ("id", "user_id"):
                for expr in params.get(col, []):
                    rows = [r for r in rows if _matches_filter(r.get(col), expr)]
            updated = []
            for row in rows:
                candidate = {**row, **body}
                if (
                    not isinstance(candidate.get("amount"), int)
                    or isinstance(candidate.get("amount"), bool)
                    or candidate["amount"] <= 0
                ):
                    return httpx.Response(400, json={"code": "23514", "message": "expense_transactions_amount_check"})
                err = self._validate_period_owner(caller_id, candidate.get("period_id"))
                if err is not None:
                    return err
                err = self._validate_category_owner(caller_id, candidate.get("category_id"))
                if err is not None:
                    return err
                err = self._check_expense_tracking_conflict(caller_id, candidate["transaction_date"])
                if err is not None:
                    return err
                self.expenses[row["id"]] = candidate
                updated.append(_select_columns(candidate, select_expr))
            return httpx.Response(200, json=updated)

        if method == "DELETE":
            rows = [r for r in self.expenses.values() if r["user_id"] == caller_id]
            for col in ("id", "user_id"):
                for expr in params.get(col, []):
                    rows = [r for r in rows if _matches_filter(r.get(col), expr)]
            deleted = []
            for row in rows:
                self.expenses.pop(row["id"], None)
                deleted.append(_select_columns(row, select_expr))
            return httpx.Response(200, json=deleted)

        return httpx.Response(405)

    def _template_name_exists(
        self,
        caller_id: str,
        normalized_name: str,
        *,
        exclude_id: str | None = None,
    ) -> bool:
        for row in self.templates.values():
            if row["user_id"] == caller_id and row["id"] != exclude_id:
                if row["normalized_name"] == normalized_name:
                    return True
        return False

    def _handle_templates(
        self,
        method: str,
        caller_id: str,
        params: dict[str, list[str]],
        body: dict[str, Any] | None,
    ) -> httpx.Response:
        select_expr = params.get("select", [None])[0]
        if method == "GET":
            rows = [r for r in self.templates.values() if r["user_id"] == caller_id]
            for col in ("id", "user_id", "normalized_name", "category_id"):
                for expr in params.get(col, []):
                    rows = [r for r in rows if _matches_filter(r.get(col), expr)]
            rows = _apply_order(rows, params.get("order", [None])[0])
            rows = _apply_slice(rows, params)
            return httpx.Response(200, json=[_select_columns(r, select_expr) for r in rows])

        if method == "POST":
            assert isinstance(body, dict)
            if body.get("user_id") != caller_id:
                return httpx.Response(403, json={"code": "42501", "message": "row-level security violation"})
            err = self._validate_category_owner(caller_id, body.get("category_id"))
            if err is not None:
                return err
            suggested = body.get("suggested_amount")
            if suggested is not None and (
                not isinstance(suggested, int) or isinstance(suggested, bool) or suggested <= 0
            ):
                return httpx.Response(400, json={"code": "23514", "message": "transaction_templates_suggested_amount_check"})
            norm = body["normalized_name"]
            if self._template_name_exists(caller_id, norm):
                return httpx.Response(
                    409,
                    json={
                        "code": "23505",
                        "message": 'duplicate key value violates unique constraint "transaction_template_owner_name_unique"',
                    },
                )
            row = {
                "id": str(uuid4()),
                "user_id": caller_id,
                "name": body["name"],
                "normalized_name": norm,
                "category_id": body["category_id"],
                "suggested_amount": suggested,
                "last_used_at": body.get("last_used_at"),
                "use_count": body.get("use_count", 0),
            }
            self.templates[row["id"]] = row
            return httpx.Response(201, json=[_select_columns(row, select_expr)])

        if method == "PATCH":
            assert isinstance(body, dict)
            rows = [r for r in self.templates.values() if r["user_id"] == caller_id]
            for col in ("id", "user_id"):
                for expr in params.get(col, []):
                    rows = [r for r in rows if _matches_filter(r.get(col), expr)]
            updated = []
            for row in rows:
                candidate = {**row, **body}
                err = self._validate_category_owner(caller_id, candidate.get("category_id"))
                if err is not None:
                    return err
                suggested = candidate.get("suggested_amount")
                if suggested is not None and (
                    not isinstance(suggested, int) or isinstance(suggested, bool) or suggested <= 0
                ):
                    return httpx.Response(
                        400,
                        json={"code": "23514", "message": "transaction_templates_suggested_amount_check"},
                    )
                if candidate.get("use_count", 0) < 0:
                    return httpx.Response(400, json={"code": "23514", "message": "transaction_templates_use_count_check"})
                if self._template_name_exists(caller_id, candidate["normalized_name"], exclude_id=row["id"]):
                    return httpx.Response(
                        409,
                        json={
                            "code": "23505",
                            "message": 'duplicate key value violates unique constraint "transaction_template_owner_name_unique"',
                        },
                    )
                self.templates[row["id"]] = candidate
                updated.append(_select_columns(candidate, select_expr))
            return httpx.Response(200, json=updated)

        if method == "DELETE":
            rows = [r for r in self.templates.values() if r["user_id"] == caller_id]
            for col in ("id", "user_id"):
                for expr in params.get(col, []):
                    rows = [r for r in rows if _matches_filter(r.get(col), expr)]
            deleted = []
            for row in rows:
                self.templates.pop(row["id"], None)
                deleted.append(_select_columns(row, select_expr))
            return httpx.Response(200, json=deleted)

        return httpx.Response(405)

    def _budget_conflict(
        self,
        period_id: str,
        category_id: str | None,
        *,
        exclude_id: str | None = None,
    ) -> bool:
        for row in self.budgets.values():
            if row["id"] == exclude_id:
                continue
            if row["period_id"] == period_id and row["category_id"] == category_id:
                return True
        return False

    def _handle_budgets(
        self,
        method: str,
        caller_id: str,
        params: dict[str, list[str]],
        body: dict[str, Any] | None,
    ) -> httpx.Response:
        select_expr = params.get("select", [None])[0]
        if method == "GET":
            rows = [r for r in self.budgets.values() if r["user_id"] == caller_id]
            for col in ("id", "user_id", "period_id", "category_id"):
                for expr in params.get(col, []):
                    rows = [r for r in rows if _matches_filter(r.get(col), expr)]
            rows = _apply_order(rows, params.get("order", [None])[0])
            rows = _apply_slice(rows, params)
            return httpx.Response(200, json=[_select_columns(r, select_expr) for r in rows])

        if method == "POST":
            assert isinstance(body, dict)
            if body.get("user_id") != caller_id:
                return httpx.Response(403, json={"code": "42501", "message": "row-level security violation"})
            amount = body.get("budget_amount")
            if not isinstance(amount, int) or isinstance(amount, bool) or amount <= 0:
                return httpx.Response(400, json={"code": "23514", "message": "budgets_budget_amount_check"})
            err = self._validate_period_owner(caller_id, body.get("period_id"))
            if err is not None:
                return err
            cat_id = body.get("category_id")
            if cat_id is not None:
                err = self._validate_category_owner(caller_id, cat_id)
                if err is not None:
                    return err
            if self._budget_conflict(body["period_id"], cat_id):
                return httpx.Response(
                    409,
                    json={"code": "23505", "message": "duplicate key value violates unique constraint"},
                )
            row = {
                "id": str(uuid4()),
                "user_id": caller_id,
                "period_id": body["period_id"],
                "category_id": cat_id,
                "budget_amount": amount,
            }
            self.budgets[row["id"]] = row
            return httpx.Response(201, json=[_select_columns(row, select_expr)])

        if method == "PATCH":
            assert isinstance(body, dict)
            rows = [r for r in self.budgets.values() if r["user_id"] == caller_id]
            for col in ("id", "user_id"):
                for expr in params.get(col, []):
                    rows = [r for r in rows if _matches_filter(r.get(col), expr)]
            updated = []
            for row in rows:
                candidate = {**row, **body}
                amount = candidate.get("budget_amount")
                if not isinstance(amount, int) or isinstance(amount, bool) or amount <= 0:
                    return httpx.Response(400, json={"code": "23514", "message": "budgets_budget_amount_check"})
                err = self._validate_period_owner(caller_id, candidate.get("period_id"))
                if err is not None:
                    return err
                cat_id = candidate.get("category_id")
                if cat_id is not None:
                    err = self._validate_category_owner(caller_id, cat_id)
                    if err is not None:
                        return err
                if self._budget_conflict(candidate["period_id"], cat_id, exclude_id=row["id"]):
                    return httpx.Response(
                        409,
                        json={"code": "23505", "message": "duplicate key value violates unique constraint"},
                    )
                self.budgets[row["id"]] = candidate
                updated.append(_select_columns(candidate, select_expr))
            return httpx.Response(200, json=updated)

        if method == "DELETE":
            rows = [r for r in self.budgets.values() if r["user_id"] == caller_id]
            for col in ("id", "user_id"):
                for expr in params.get(col, []):
                    rows = [r for r in rows if _matches_filter(r.get(col), expr)]
            deleted = []
            for row in rows:
                self.budgets.pop(row["id"], None)
                deleted.append(_select_columns(row, select_expr))
            return httpx.Response(200, json=deleted)

        return httpx.Response(405)

    def _handle_daily_tracking_table(
        self,
        method: str,
        caller_id: str,
        params: dict[str, list[str]],
    ) -> httpx.Response:
        if method != "GET":
            return httpx.Response(405)
        select_expr = params.get("select", [None])[0]
        rows = [r for r in self.daily_tracking.values() if r["user_id"] == caller_id]
        for col in ("id", "user_id", "period_id", "tracking_date", "status"):
            for expr in params.get(col, []):
                rows = [r for r in rows if _matches_filter(r.get(col), expr)]
        if "and" in params:
            rows = _apply_and_filters(rows, params["and"])
        rows = _apply_order(rows, params.get("order", [None])[0])
        rows = _apply_slice(rows, params)
        return httpx.Response(200, json=[_select_columns(r, select_expr) for r in rows])

    def _handle_daily_summaries_table(
        self,
        method: str,
        caller_id: str,
        params: dict[str, list[str]],
    ) -> httpx.Response:
        if method != "GET":
            return httpx.Response(405)
        select_expr = params.get("select", [None])[0]
        rows = [r for r in self.daily_summaries.values() if r["user_id"] == caller_id]
        for col in ("id", "user_id", "period_id", "tracking_date"):
            for expr in params.get(col, []):
                rows = [r for r in rows if _matches_filter(r.get(col), expr)]
        if "and" in params:
            rows = _apply_and_filters(rows, params["and"])
        rows = _apply_order(rows, params.get("order", [None])[0])
        rows = _apply_slice(rows, params)
        return httpx.Response(200, json=[_select_columns(r, select_expr) for r in rows])

    def _has_detail_expenses(self, caller_id: str, tx_date: str) -> bool:
        return any(
            row["user_id"] == caller_id and row["transaction_date"] == tx_date
            for row in self.expenses.values()
        )

    def _handle_rpc(
        self,
        fn_name: str,
        method: str,
        caller_id: str,
        body: dict[str, Any] | None,
        *,
        is_admin: bool = False,
    ) -> httpx.Response:
        if method != "POST":
            return httpx.Response(405)
        assert isinstance(body, dict)

        if fn_name == "transition_daily_tracking_status":
            period_id = body.get("p_period_id")
            tracking_date = body.get("p_tracking_date")
            status = body.get("p_status")
            if not period_id or period_id not in self.periods or self.periods[period_id]["user_id"] != caller_id:
                return httpx.Response(400, json={"code": "P0001", "message": "period ownership mismatch"})
            if status not in ("COMPLETE", "NO_SPENDING", "DAILY_SUMMARY", "INCOMPLETE", "UNKNOWN"):
                return httpx.Response(400, json={"code": "22P02", "message": "invalid tracking_status"})

            key = (caller_id, tracking_date)
            has_expenses = self._has_detail_expenses(caller_id, tracking_date)
            has_summary = key in self.daily_summaries

            if status == "DAILY_SUMMARY":
                if has_expenses:
                    return httpx.Response(
                        400,
                        json={"code": "P0001", "message": "detail_to_summary_requires_separate_archival_approval"},
                    )
                if not has_summary:
                    return httpx.Response(
                        400,
                        json={"code": "P0001", "message": "daily_summary_requires_summary_record"},
                    )
            elif status == "NO_SPENDING":
                if has_expenses:
                    return httpx.Response(
                        400,
                        json={"code": "P0001", "message": "tracking_status_has_financial_detail"},
                    )
                self.daily_summaries.pop(key, None)
            else:
                # COMPLETE, INCOMPLETE, UNKNOWN: atomically remove daily summary (M-03 / 0003)
                self.daily_summaries.pop(key, None)

            existing = self.daily_tracking.get(key)
            confirmed_at = None if status in ("INCOMPLETE", "UNKNOWN") else self._next_timestamp()
            row = {
                "id": existing["id"] if existing else str(uuid4()),
                "user_id": caller_id,
                "period_id": period_id,
                "tracking_date": tracking_date,
                "status": status,
                "confirmed_at": confirmed_at,
            }
            self.daily_tracking[key] = row
            return httpx.Response(200, json=row)

        if fn_name == "create_daily_summary":
            period_id = body.get("p_period_id")
            tracking_date = body.get("p_tracking_date")
            total_amount = body.get("p_total_amount")
            note = body.get("p_note")
            if not period_id or period_id not in self.periods or self.periods[period_id]["user_id"] != caller_id:
                return httpx.Response(400, json={"code": "P0001", "message": "period ownership mismatch"})
            if not isinstance(total_amount, int) or isinstance(total_amount, bool) or total_amount < 0:
                return httpx.Response(400, json={"code": "23514", "message": "daily_expense_summaries_total_amount_check"})

            key = (caller_id, tracking_date)
            if self._has_detail_expenses(caller_id, tracking_date):
                return httpx.Response(
                    400,
                    json={"code": "P0001", "message": "daily_summary_and_detail_conflict"},
                )

            existing_summary = self.daily_summaries.get(key)
            summary_row = {
                "id": existing_summary["id"] if existing_summary else str(uuid4()),
                "user_id": caller_id,
                "period_id": period_id,
                "tracking_date": tracking_date,
                "total_amount": total_amount,
                "note": note,
            }
            self.daily_summaries[key] = summary_row

            existing_tracking = self.daily_tracking.get(key)
            self.daily_tracking[key] = {
                "id": existing_tracking["id"] if existing_tracking else str(uuid4()),
                "user_id": caller_id,
                "period_id": period_id,
                "tracking_date": tracking_date,
                "status": "DAILY_SUMMARY",
                "confirmed_at": self._next_timestamp(),
            }
            return httpx.Response(200, json=summary_row)

        if fn_name == "sync_period_behavior_insights":
            period_id = body.get("p_period_id")
            items = body.get("p_insights")
            if (
                not period_id
                or period_id not in self.periods
                or self.periods[period_id]["user_id"] != caller_id
            ):
                return httpx.Response(
                    400,
                    json={"code": "P0001", "message": "period ownership mismatch"},
                )
            if not isinstance(items, list):
                return httpx.Response(
                    400,
                    json={"code": "P0001", "message": "invalid behavior insights payload"},
                )

            triggered_fps: set[str] = set()
            for item in items:
                if (
                    not isinstance(item, dict)
                    or not isinstance(item.get("rule_id"), str)
                    or not item["rule_id"].strip()
                    or not isinstance(item.get("severity"), str)
                    or not item["severity"].strip()
                    or not isinstance(item.get("fingerprint"), str)
                    or not item["fingerprint"].strip()
                    or not isinstance(item.get("metric_snapshot"), dict)
                ):
                    return httpx.Response(
                        400,
                        json={"code": "P0001", "message": "invalid behavior insights payload"},
                    )
                triggered_fps.add(item["fingerprint"].strip())

            # Auto-resolve cleared ACTIVE insights; leave DISMISSED/RESOLVED untouched.
            for row in self.behavior_insights.values():
                if (
                    row["user_id"] == caller_id
                    and row["period_id"] == period_id
                    and row["status"] == "ACTIVE"
                    and row["fingerprint"] not in triggered_fps
                ):
                    row["status"] = "RESOLVED"

            status_priority = {"ACTIVE": 1, "DISMISSED": 2, "RESOLVED": 3}
            for item in items:
                fp = item["fingerprint"].strip()
                rule_id = item["rule_id"].strip()
                severity = item["severity"].strip()
                snapshot = dict(item["metric_snapshot"])

                matches = [
                    row
                    for row in self.behavior_insights.values()
                    if row["user_id"] == caller_id
                    and row["period_id"] == period_id
                    and row["fingerprint"] == fp
                ]
                matches.sort(
                    key=lambda r: (
                        status_priority.get(r["status"], 4),
                        r["generated_at"],
                        r["id"],
                    )
                )
                if not matches:
                    new_row = {
                        "id": str(uuid4()),
                        "user_id": caller_id,
                        "rule_id": rule_id,
                        "period_id": period_id,
                        "severity": severity,
                        "status": "ACTIVE",
                        "metric_snapshot": snapshot,
                        "fingerprint": fp,
                        "generated_at": self._next_timestamp(),
                    }
                    self.behavior_insights[new_row["id"]] = new_row
                else:
                    existing = matches[0]
                    if existing["status"] == "ACTIVE":
                        existing["rule_id"] = rule_id
                        existing["severity"] = severity
                        existing["metric_snapshot"] = snapshot
                        existing["generated_at"] = self._next_timestamp()
                    elif existing["status"] == "RESOLVED":
                        existing["rule_id"] = rule_id
                        existing["severity"] = severity
                        existing["status"] = "ACTIVE"
                        existing["metric_snapshot"] = snapshot
                        existing["generated_at"] = self._next_timestamp()
                    elif existing["status"] == "DISMISSED":
                        pass

            active_rows = [
                dict(row)
                for row in self.behavior_insights.values()
                if row["user_id"] == caller_id
                and row["period_id"] == period_id
                and row["status"] == "ACTIVE"
            ]
            active_rows = _apply_order(active_rows, "generated_at.desc,id.desc")
            return httpx.Response(200, json=active_rows)

        if fn_name == "admin_update_behavior_rule":
            from decimal import Decimal

            if not is_admin:
                return httpx.Response(
                    403, json={"code": "42501", "message": "trusted admin role required"}
                )
            rule_key = str(body.get("p_rule_key") or "").strip()
            expected_version = body.get("p_expected_version")
            p_parameters = body.get("p_parameters")
            p_is_active = body.get("p_is_active")

            if not rule_key:
                return httpx.Response(400, json={"code": "22023", "message": "rule_key is required"})
            if isinstance(expected_version, bool) or not isinstance(expected_version, int) or expected_version < 1:
                return httpx.Response(
                    400, json={"code": "22023", "message": "expected_version must be an integer >= 1"}
                )
            if p_parameters is None and p_is_active is None:
                return httpx.Response(
                    400, json={"code": "22023", "message": "at least one of parameters or is_active is required"}
                )

            target_row = next(
                (row for row in self.behavior_rules.values() if row["rule_key"] == rule_key),
                None,
            )
            if target_row is None:
                return httpx.Response(404, json={"code": "P0002", "message": "behavior rule not found"})

            current_version = int(str(target_row["version"]).strip())
            if current_version != expected_version:
                return httpx.Response(
                    400, json={"code": "P0001", "message": "behavior_rule_version_conflict"}
                )

            next_is_active = target_row["is_active"] if p_is_active is None else bool(p_is_active)
            if rule_key == "BUDGET_EXCEEDED" and next_is_active is not True:
                return httpx.Response(
                    400, json={"code": "22023", "message": "BUDGET_EXCEEDED cannot be deactivated"}
                )

            next_parameters = dict(target_row["parameters"])
            if p_parameters is not None:
                if not isinstance(p_parameters, dict) or len(p_parameters) == 0:
                    return httpx.Response(
                        400, json={"code": "22023", "message": "parameters must specify at least one parameter"}
                    )
                if "severity" in p_parameters and p_parameters["severity"] != target_row["parameters"].get("severity"):
                    return httpx.Response(
                        400, json={"code": "22023", "message": "severity cannot be modified"}
                    )
                next_parameters.update(p_parameters)

                if rule_key == "BUDGET_EXCEEDED":
                    val = next_parameters.get("threshold")
                    if isinstance(val, bool) or not isinstance(val, (int, float)):
                        return httpx.Response(400, json={"code": "22023", "message": "threshold must be a finite number > 0"})
                    d = Decimal(str(val))
                    if d < Decimal("1.00") or d > Decimal("1.25"):
                        return httpx.Response(400, json={"code": "22023", "message": "threshold must be between 1.00 and 1.25"})
                elif rule_key == "HIGH_SPENDING_PACE":
                    gap = next_parameters.get("threshold_gap")
                    me = next_parameters.get("minimum_elapsed_ratio")
                    if isinstance(gap, bool) or not isinstance(gap, (int, float)) or isinstance(me, bool) or not isinstance(me, (int, float)):
                        return httpx.Response(400, json={"code": "22023", "message": "invalid HIGH_SPENDING_PACE parameter"})
                    d_gap, d_me = Decimal(str(gap)), Decimal(str(me))
                    if d_gap + d_me > Decimal("0.90"):
                        return httpx.Response(400, json={"code": "22023", "message": "threshold_gap + minimum_elapsed_ratio must be <= 0.90"})
                    if d_gap < Decimal("0.10") or d_gap > Decimal("0.45"):
                        return httpx.Response(400, json={"code": "22023", "message": "threshold_gap must be between 0.10 and 0.45"})
                    if d_me < Decimal("0.15") or d_me > Decimal("0.45"):
                        return httpx.Response(400, json={"code": "22023", "message": "minimum_elapsed_ratio must be between 0.15 and 0.45"})
                elif rule_key == "CATEGORY_SPENDING_SPIKE":
                    inc = next_parameters.get("increase_threshold")
                    mp = next_parameters.get("min_previous_daily_average")
                    mc = next_parameters.get("min_current_spending_days")
                    wd = next_parameters.get("window_days")
                    mcd = next_parameters.get("min_confirmed_days")
                    if isinstance(inc, bool) or not isinstance(inc, (int, float)):
                        return httpx.Response(400, json={"code": "22023", "message": "increase_threshold must be between 0.15 and 1.50"})
                    d_inc = Decimal(str(inc))
                    if d_inc < Decimal("0.15") or d_inc > Decimal("1.50"):
                        return httpx.Response(400, json={"code": "22023", "message": "increase_threshold must be between 0.15 and 1.50"})
                    if type(mp) is not int or mp < 5000 or mp > 100000:
                        return httpx.Response(400, json={"code": "22023", "message": "min_previous_daily_average must be an integer between 5000 and 100000"})
                    if type(wd) is not int or wd != 7:
                        return httpx.Response(400, json={"code": "22023", "message": "locked structural parameter window_days must remain 7"})
                    if type(mcd) is not int or mcd != 5:
                        return httpx.Response(400, json={"code": "22023", "message": "locked structural parameter min_confirmed_days must remain 5"})
                    if type(mc) is not int or mc < 2 or mc > 5:
                        return httpx.Response(400, json={"code": "22023", "message": "min_current_spending_days must be an integer between 2 and 5"})

            if next_parameters == target_row["parameters"] and next_is_active == target_row["is_active"]:
                return httpx.Response(200, json=dict(target_row))

            target_row["parameters"] = next_parameters
            target_row["is_active"] = next_is_active
            target_row["version"] = str(current_version + 1)
            self._record_admin_audit(
                admin_id=caller_id,
                action="UPDATE",
                resource_type="behavior_rules",
                resource_id=target_row["id"],
            )
            return httpx.Response(200, json=dict(target_row))

        if fn_name in ("admin_get_dashboard_overview", "admin_get_dashboard_learning"):
            return self._handle_admin_analytics_rpc(
                endpoint="overview" if fn_name == "admin_get_dashboard_overview" else "learning",
                caller_id=caller_id,
                body=body,
                is_admin=is_admin,
            )

        return httpx.Response(404, json={"message": f"Unknown rpc {fn_name}"})

    @staticmethod
    def _build_aggregate_metric(
        metric: str,
        count: int,
        window: str,
        *,
        force_complementary: bool = False,
    ) -> dict[str, Any]:
        cohort = max(0, int(count))
        if force_complementary:
            return {
                "metric": metric,
                "value": None,
                "cohort_size": None,
                "suppressed": True,
                "suppression_reason": "COMPLEMENTARY_SUPPRESSION",
                "window": window,
            }
        if cohort < 5:
            return {
                "metric": metric,
                "value": None,
                "cohort_size": None,
                "suppressed": True,
                "suppression_reason": "COHORT_BELOW_THRESHOLD",
                "window": window,
            }
        return {
            "metric": metric,
            "value": cohort,
            "cohort_size": cohort,
            "suppressed": False,
            "suppression_reason": None,
            "window": window,
        }

    def _apply_aggregate_partition(
        self,
        parent_metric: str,
        parent_count: int,
        buckets: list[tuple[str, int]],
        window: str,
    ) -> list[dict[str, Any]]:
        out = [self._build_aggregate_metric(parent_metric, parent_count, window)]
        primary_suppressed = [name for name, cnt in buckets if cnt < 5]
        visible = [(name, cnt) for name, cnt in buckets if cnt >= 5]
        victim: str | None = None
        if parent_count >= 5 and len(primary_suppressed) == 1 and len(visible) >= 1:
            visible.sort(key=lambda item: (item[1], item[0]))
            victim = visible[0][0]
        for name, cnt in buckets:
            out.append(
                self._build_aggregate_metric(
                    name,
                    cnt,
                    window,
                    force_complementary=(victim is not None and name == victim),
                )
            )
        return out

    def _handle_admin_analytics_rpc(
        self,
        *,
        endpoint: str,
        caller_id: str,
        body: dict[str, Any],
        is_admin: bool,
    ) -> httpx.Response:
        if not is_admin:
            return httpx.Response(
                403, json={"code": "42501", "message": "trusted admin role required"}
            )
        if self.fail_analytics_rpc:
            return httpx.Response(
                500, json={"code": "XX000", "message": "simulated analytics db failure"}
            )
        if self.malformed_analytics_rpc:
            return httpx.Response(200, json={"unexpected": True})

        window = str(body.get("p_window") or "LAST_30_DAYS").strip()
        if window not in ("ALL_TIME", "LAST_7_DAYS", "LAST_30_DAYS"):
            return httpx.Response(
                400, json={"code": "22023", "message": "invalid analytics time window"}
            )
        raw_corr = body.get("p_correlation_id")
        corr_id = str(raw_corr) if raw_corr else str(uuid4())

        rl_key = (caller_id, endpoint, self.analytics_rate_limit_window_id)
        count = self.admin_analytics_rate_limits.get(rl_key, 0) + 1
        self.admin_analytics_rate_limits[rl_key] = count
        allowed = count <= 20
        remaining = max(0, 20 - count)
        reset_epoch = 1796131260 + (self.analytics_rate_limit_window_id * 60)

        self.admin_analytics_access_logs.append(
            {
                "id": str(uuid4()),
                "admin_id": caller_id,
                "endpoint": endpoint,
                "action": "READ_ANALYTICS",
                "time_window": window,
                "outcome": "ALLOWED" if allowed else "RATE_LIMITED",
                "http_status": 200 if allowed else 429,
                "correlation_id": corr_id,
                "created_at": self._next_timestamp(),
            }
        )

        rate_limit_block = {
            "limit": 20,
            "remaining": remaining,
            "retry_after_seconds": 45,
            "reset_epoch": reset_epoch,
        }
        if not allowed:
            return httpx.Response(
                200,
                json={
                    "allowed": False,
                    "rate_limit": rate_limit_block,
                    "correlation_id": corr_id,
                    "data": [],
                    "meta": {"has_suppressed_buckets": False, "window": window},
                },
            )

        has_suppressed_buckets = False
        metrics: list[dict[str, Any]] = []

        # Guidance learner state shared across overview & learning
        learner_has_completed: dict[str, bool] = {}
        for (uid, _lid), row in self.learning_progress.items():
            st = row.get("completion_status")
            if st in ("read", "completed"):
                learner_has_completed[uid] = learner_has_completed.get(uid, False) or (
                    st == "completed"
                )
        guidance_total = len(learner_has_completed)
        guidance_completed = sum(1 for v in learner_has_completed.values() if v)
        guidance_read_only = guidance_total - guidance_completed

        if endpoint == "overview":
            total_accounts = len(self.profiles)
            active_users = set()
            for r in self.expenses.values():
                active_users.add(r["user_id"])
            for r in self.incomes.values():
                active_users.add(r["user_id"])
            for (uid, _) in self.daily_summaries:
                active_users.add(uid)
            for (uid, _) in self.daily_tracking:
                active_users.add(uid)
            for r in self.behavior_insights.values():
                active_users.add(r["user_id"])
            for r in self.forecast_runs.values():
                active_users.add(r["user_id"])
            for uid in learner_has_completed:
                active_users.add(uid)

            tracking_users = {
                uid
                for (uid, _), row in self.daily_tracking.items()
                if row.get("status") in ("COMPLETE", "NO_SPENDING", "DAILY_SUMMARY")
            }
            budget_users = {r["user_id"] for r in self.budgets.values()}
            insight_users = {r["user_id"] for r in self.behavior_insights.values()}
            forecast_users = {r["user_id"] for r in self.forecast_runs.values()}

            metrics.extend(
                [
                    self._build_aggregate_metric("total_accounts", total_accounts, window),
                    self._build_aggregate_metric("active_users", len(active_users), window),
                    self._build_aggregate_metric("feature_adoption_tracking", len(tracking_users), window),
                    self._build_aggregate_metric("feature_adoption_budgets", len(budget_users), window),
                    self._build_aggregate_metric("feature_adoption_insights", len(insight_users), window),
                    self._build_aggregate_metric("feature_adoption_forecasts", len(forecast_users), window),
                ]
            )
            metrics.extend(
                self._apply_aggregate_partition(
                    "feature_adoption_guidance",
                    guidance_total,
                    [
                        ("guidance_progress_completed", guidance_completed),
                        ("guidance_progress_read_only", guidance_read_only),
                    ],
                    window,
                )
            )

            # Dynamic age_group top-N with complementary omission safeguard
            age_groups: dict[str, set[str]] = {}
            null_age_count = 0
            for uid, prof in self.profiles.items():
                ag = str(prof.get("age_group") or "").strip().lower()
                if not ag:
                    null_age_count += 1
                else:
                    age_groups.setdefault(ag, set()).add(uid)
            omitted = [g for g, users in age_groups.items() if len(users) < 5]
            visible = [(g, len(users)) for g, users in age_groups.items() if len(users) >= 5]
            if omitted:
                has_suppressed_buckets = True
            victim_group: str | None = None
            if total_accounts >= 5 and null_age_count == 0 and len(omitted) == 1 and len(visible) >= 1:
                visible_sorted = sorted(visible, key=lambda x: (x[1], x[0]))
                victim_group = visible_sorted[0][0]
            for g, cnt in sorted(visible, key=lambda x: (-x[1], x[0]))[:10]:
                if victim_group is not None and g == victim_group:
                    has_suppressed_buckets = True
                    continue
                metrics.append(
                    self._build_aggregate_metric(f"account_age_group:{g}", cnt, window)
                )
        else:
            # endpoint == "learning"
            metrics.extend(
                self._apply_aggregate_partition(
                    "guidance_learners_total",
                    guidance_total,
                    [
                        ("guidance_learners_completed", guidance_completed),
                        ("guidance_learners_read_only", guidance_read_only),
                    ],
                    window,
                )
            )

            rules_by_id = {rid: r["rule_key"] for rid, r in self.behavior_rules.items()}
            rule_users: dict[str, set[str]] = {
                "BUDGET_EXCEEDED": set(),
                "HIGH_SPENDING_PACE": set(),
                "CATEGORY_SPENDING_SPIKE": set(),
            }
            latest_insight_by_user: dict[str, dict[str, Any]] = {}
            for row in self.behavior_insights.values():
                rk = rules_by_id.get(row.get("rule_id"))
                if rk in rule_users:
                    rule_users[rk].add(row["user_id"])
                prev = latest_insight_by_user.get(row["user_id"])
                if prev is None or (row["generated_at"], row["id"]) > (
                    prev["generated_at"],
                    prev["id"],
                ):
                    latest_insight_by_user[row["user_id"]] = row

            metrics.extend(
                [
                    self._build_aggregate_metric(
                        "insight_rule_budget_exceeded",
                        len(rule_users["BUDGET_EXCEEDED"]),
                        window,
                    ),
                    self._build_aggregate_metric(
                        "insight_rule_high_spending_pace",
                        len(rule_users["HIGH_SPENDING_PACE"]),
                        window,
                    ),
                    self._build_aggregate_metric(
                        "insight_rule_category_spending_spike",
                        len(rule_users["CATEGORY_SPENDING_SPIKE"]),
                        window,
                    ),
                ]
            )

            status_counts = {"ACTIVE": 0, "RESOLVED": 0, "DISMISSED": 0}
            for row in latest_insight_by_user.values():
                st = str(row.get("status", "")).strip().upper()
                if st in status_counts:
                    status_counts[st] += 1
            metrics.extend(
                self._apply_aggregate_partition(
                    "insight_users_total",
                    sum(status_counts.values()),
                    [
                        ("insight_status_active", status_counts["ACTIVE"]),
                        ("insight_status_resolved", status_counts["RESOLVED"]),
                        ("insight_status_dismissed", status_counts["DISMISSED"]),
                    ],
                    window,
                )
            )

            tracking_has_confirmed: dict[str, bool] = {}
            for (uid, _), row in self.daily_tracking.items():
                is_conf = row.get("status") in ("COMPLETE", "NO_SPENDING", "DAILY_SUMMARY")
                tracking_has_confirmed[uid] = tracking_has_confirmed.get(uid, False) or is_conf
            t_total = len(tracking_has_confirmed)
            t_conf = sum(1 for v in tracking_has_confirmed.values() if v)
            metrics.extend(
                self._apply_aggregate_partition(
                    "tracking_users_total",
                    t_total,
                    [
                        ("tracking_quality_confirmed", t_conf),
                        ("tracking_quality_unconfirmed_only", t_total - t_conf),
                    ],
                    window,
                )
            )

            latest_fc_by_user: dict[str, dict[str, Any]] = {}
            for row in self.forecast_runs.values():
                prev = latest_fc_by_user.get(row["user_id"])
                if prev is None or (row["calculated_at"], row["id"]) > (
                    prev["calculated_at"],
                    prev["id"],
                ):
                    latest_fc_by_user[row["user_id"]] = row
            fc_counts = {"HIGH": 0, "MEDIUM": 0, "LOW": 0, "INSUFFICIENT": 0}
            for row in latest_fc_by_user.values():
                dq = str(row.get("data_quality", "")).strip().upper()
                if dq in fc_counts:
                    fc_counts[dq] += 1
            metrics.extend(
                self._apply_aggregate_partition(
                    "forecast_users_total",
                    sum(fc_counts.values()),
                    [
                        ("forecast_quality_high", fc_counts["HIGH"]),
                        ("forecast_quality_medium", fc_counts["MEDIUM"]),
                        ("forecast_quality_low", fc_counts["LOW"]),
                        ("forecast_quality_insufficient", fc_counts["INSUFFICIENT"]),
                    ],
                    window,
                )
            )

            published_ids = self._published_module_ids()
            mod_users: dict[str, set[str]] = {}
            for (uid, lid), row in self.learning_progress.items():
                if row.get("completion_status") not in ("read", "completed"):
                    continue
                lesson = self.lessons.get(lid)
                if not lesson:
                    continue
                mid = str(lesson["module_id"])
                if mid not in published_ids:
                    continue
                mod_users.setdefault(mid, set()).add(uid)
            omitted_mods = [mid for mid, us in mod_users.items() if len(us) < 5]
            if omitted_mods:
                has_suppressed_buckets = True
            visible_mods = [(mid, len(us)) for mid, us in mod_users.items() if len(us) >= 5]
            for mid, cnt in sorted(visible_mods, key=lambda x: (-x[1], x[0]))[:10]:
                metrics.append(
                    self._build_aggregate_metric(
                        f"guidance_module_learners:{mid}", cnt, window
                    )
                )

        return httpx.Response(
            200,
            json={
                "allowed": True,
                "rate_limit": rate_limit_block,
                "correlation_id": corr_id,
                "data": metrics,
                "meta": {
                    "has_suppressed_buckets": has_suppressed_buckets,
                    "window": window,
                },
            },
        )

    def _handle_behavior_rules(
        self,
        method: str,
        params: dict[str, list[str]],
        *,
        is_admin: bool = False,
    ) -> httpx.Response:
        if method != "GET":
            return httpx.Response(
                403, json={"code": "42501", "message": "row-level security violation"}
            )
        select_expr = params.get("select", [None])[0]
        # RLS: active rules for learners; active + inactive rules for trusted admins.
        rows = (
            list(self.behavior_rules.values())
            if is_admin
            else [r for r in self.behavior_rules.values() if r.get("is_active") is True]
        )
        for col in ("id", "rule_key", "is_active"):
            for expr in params.get(col, []):
                rows = [r for r in rows if _matches_filter(r.get(col), expr)]
        rows = _apply_order(rows, params.get("order", [None])[0])
        rows = _apply_slice(rows, params)
        return httpx.Response(200, json=[_select_columns(r, select_expr) for r in rows])

    def _handle_behavior_insights(
        self,
        method: str,
        caller_id: str,
        params: dict[str, list[str]],
        body: dict[str, Any] | None,
    ) -> httpx.Response:
        select_expr = params.get("select", [None])[0]
        if method == "GET":
            rows = [
                r for r in self.behavior_insights.values() if r["user_id"] == caller_id
            ]
            for col in ("id", "user_id", "period_id", "rule_id", "status", "fingerprint"):
                for expr in params.get(col, []):
                    rows = [r for r in rows if _matches_filter(r.get(col), expr)]
            rows = _apply_order(rows, params.get("order", [None])[0])
            rows = _apply_slice(rows, params)
            return httpx.Response(200, json=[_select_columns(r, select_expr) for r in rows])

        if method == "PATCH":
            assert isinstance(body, dict)
            rows = [
                r for r in self.behavior_insights.values() if r["user_id"] == caller_id
            ]
            for col in ("id", "user_id"):
                for expr in params.get(col, []):
                    rows = [r for r in rows if _matches_filter(r.get(col), expr)]
            updated = []
            for row in rows:
                candidate = {**row, **body}
                if candidate.get("status") == "ACTIVE":
                    dup = any(
                        other["id"] != row["id"]
                        and other["user_id"] == caller_id
                        and other["fingerprint"] == candidate["fingerprint"]
                        and other["status"] == "ACTIVE"
                        for other in self.behavior_insights.values()
                    )
                    if dup:
                        return httpx.Response(
                            409,
                            json={"code": "23505", "message": "duplicate active fingerprint"},
                        )
                self.behavior_insights[row["id"]] = candidate
                updated.append(_select_columns(candidate, select_expr))
            return httpx.Response(200, json=updated)

        return httpx.Response(405)

    def _handle_forecast_runs(
        self,
        method: str,
        caller_id: str,
        params: dict[str, list[str]],
        body: dict[str, Any] | None,
    ) -> httpx.Response:
        select_expr = params.get("select", [None])[0]
        if method == "GET":
            rows = [
                r for r in self.forecast_runs.values() if r["user_id"] == caller_id
            ]
            for col in ("id", "user_id", "period_id", "as_of_date", "data_quality", "algorithm_version"):
                for expr in params.get(col, []):
                    rows = [r for r in rows if _matches_filter(r.get(col), expr)]
            if "and" in params:
                rows = _apply_and_filters(rows, params["and"])
            rows = _apply_order(rows, params.get("order", [None])[0])
            rows = _apply_slice(rows, params)
            return httpx.Response(200, json=[_select_columns(r, select_expr) for r in rows])

        if method == "POST":
            assert isinstance(body, dict)
            if body.get("user_id") != caller_id:
                return httpx.Response(403, json={"code": "42501", "message": "row-level security policy violation"})
            period_id = str(body.get("period_id", ""))
            period = self.periods.get(period_id)
            if period is None or period["user_id"] != caller_id:
                return httpx.Response(400, json={"code": "23503", "message": "period ownership mismatch"})
            row = {
                "id": str(body.get("id") or uuid4()),
                "user_id": caller_id,
                "period_id": period_id,
                "as_of_date": str(body["as_of_date"]),
                "result": dict(body["result"]),
                "data_quality": str(body["data_quality"]),
                "algorithm_version": str(body["algorithm_version"]),
                "calculated_at": str(body.get("calculated_at") or self._next_timestamp()),
            }
            self.forecast_runs[row["id"]] = row
            return httpx.Response(201, json=[_select_columns(row, select_expr)])

        return httpx.Response(405)

    def _published_module_ids(self) -> set[str]:
        return {
            mid
            for mid, row in self.learning_modules.items()
            if bool(row.get("is_published"))
        }

    def _handle_learning_modules(
        self,
        method: str,
        caller_id: str,
        params: dict[str, list[str]],
        body: dict[str, Any] | None,
        *,
        is_admin: bool = False,
    ) -> httpx.Response:
        select_expr = params.get("select", [None])[0]
        if method == "GET":
            rows = (
                list(self.learning_modules.values())
                if is_admin
                else [r for r in self.learning_modules.values() if bool(r.get("is_published"))]
            )
            for col in ("id", "is_published"):
                for expr in params.get(col, []):
                    rows = [r for r in rows if _matches_filter(r.get(col), expr)]
            rows = _apply_order(rows, params.get("order", [None])[0])
            rows = _apply_slice(rows, params)
            return httpx.Response(200, json=[_select_columns(r, select_expr) for r in rows])

        if not is_admin:
            return httpx.Response(403, json={"code": "42501", "message": "trusted admin role required"})

        if method == "POST":
            assert isinstance(body, dict)
            row = {
                "id": str(uuid4()),
                "title": str(body["title"]),
                "description": body.get("description"),
                "is_published": bool(body.get("is_published", False)),
                "created_at": self._next_timestamp(),
            }
            self.learning_modules[row["id"]] = row
            self._record_admin_audit(
                admin_id=caller_id,
                action="INSERT",
                resource_type="learning_modules",
                resource_id=row["id"],
            )
            return httpx.Response(201, json=[_select_columns(row, select_expr)])

        if method == "PATCH":
            assert isinstance(body, dict)
            rows = list(self.learning_modules.values())
            for col in ("id",):
                for expr in params.get(col, []):
                    rows = [r for r in rows if _matches_filter(r.get(col), expr)]
            updated = []
            for row in rows:
                candidate = {**row, **body}
                self.learning_modules[row["id"]] = candidate
                self._record_admin_audit(
                    admin_id=caller_id,
                    action="UPDATE",
                    resource_type="learning_modules",
                    resource_id=row["id"],
                )
                updated.append(_select_columns(candidate, select_expr))
            return httpx.Response(200, json=updated)

        if method == "DELETE":
            rows = list(self.learning_modules.values())
            for col in ("id",):
                for expr in params.get(col, []):
                    rows = [r for r in rows if _matches_filter(r.get(col), expr)]
            deleted = []
            for row in rows:
                self.learning_modules.pop(row["id"], None)
                self._record_admin_audit(
                    admin_id=caller_id,
                    action="DELETE",
                    resource_type="learning_modules",
                    resource_id=row["id"],
                )
                deleted.append(_select_columns(row, select_expr))
            return httpx.Response(200, json=deleted)

        return httpx.Response(405)

    def _handle_lessons(
        self,
        method: str,
        caller_id: str,
        params: dict[str, list[str]],
        body: dict[str, Any] | None,
        *,
        is_admin: bool = False,
    ) -> httpx.Response:
        select_expr = params.get("select", [None])[0]
        if method == "GET":
            if is_admin:
                rows = list(self.lessons.values())
            else:
                published_ids = self._published_module_ids()
                rows = [
                    r for r in self.lessons.values() if str(r.get("module_id")) in published_ids
                ]
            for col in ("id", "module_id", "action_target"):
                for expr in params.get(col, []):
                    rows = [r for r in rows if _matches_filter(r.get(col), expr)]
            rows = _apply_order(rows, params.get("order", [None])[0])
            rows = _apply_slice(rows, params)
            return httpx.Response(200, json=[_select_columns(r, select_expr) for r in rows])

        if not is_admin:
            return httpx.Response(403, json={"code": "42501", "message": "trusted admin role required"})

        allowed_targets = {"BUDGETS", "TRACKING", "TRANSACTIONS", "FORECAST", "INSIGHTS", "NONE"}

        if method == "POST":
            assert isinstance(body, dict)
            if str(body.get("module_id", "")) not in self.learning_modules:
                return httpx.Response(400, json={"code": "23503", "message": "module not found"})
            target = str(body.get("action_target") or "NONE")
            if target not in allowed_targets:
                return httpx.Response(400, json={"code": "23514", "message": "lessons_action_target_check"})
            row = {
                "id": str(uuid4()),
                "module_id": str(body["module_id"]),
                "title": str(body["title"]),
                "content": str(body["content"]),
                "sequence_number": int(body["sequence_number"]),
                "action_target": target,
            }
            self.lessons[row["id"]] = row
            self._record_admin_audit(
                admin_id=caller_id,
                action="INSERT",
                resource_type="lessons",
                resource_id=row["id"],
            )
            return httpx.Response(201, json=[_select_columns(row, select_expr)])

        if method == "PATCH":
            assert isinstance(body, dict)
            rows = list(self.lessons.values())
            for col in ("id",):
                for expr in params.get(col, []):
                    rows = [r for r in rows if _matches_filter(r.get(col), expr)]
            updated = []
            for row in rows:
                candidate = {**row, **body}
                if str(candidate.get("module_id", "")) not in self.learning_modules:
                    return httpx.Response(400, json={"code": "23503", "message": "module not found"})
                if str(candidate.get("action_target") or "NONE") not in allowed_targets:
                    return httpx.Response(400, json={"code": "23514", "message": "lessons_action_target_check"})
                self.lessons[row["id"]] = candidate
                self._record_admin_audit(
                    admin_id=caller_id,
                    action="UPDATE",
                    resource_type="lessons",
                    resource_id=row["id"],
                )
                updated.append(_select_columns(candidate, select_expr))
            return httpx.Response(200, json=updated)

        if method == "DELETE":
            rows = list(self.lessons.values())
            for col in ("id",):
                for expr in params.get(col, []):
                    rows = [r for r in rows if _matches_filter(r.get(col), expr)]
            deleted = []
            for row in rows:
                if any(lid == row["id"] for (_, lid) in self.learning_progress):
                    return httpx.Response(
                        400,
                        json={"code": "23503", "message": "learning_progress references lesson"},
                    )
                self.lessons.pop(row["id"], None)
                # Cascade-delete mappings for this lesson
                for mid in [
                    k
                    for k, m in self.guidance_context_mappings.items()
                    if str(m.get("lesson_id")) == row["id"]
                ]:
                    self.guidance_context_mappings.pop(mid, None)
                self._record_admin_audit(
                    admin_id=caller_id,
                    action="DELETE",
                    resource_type="lessons",
                    resource_id=row["id"],
                )
                deleted.append(_select_columns(row, select_expr))
            return httpx.Response(200, json=deleted)

        return httpx.Response(405)

    def _handle_guidance_context_mappings(
        self,
        method: str,
        caller_id: str,
        params: dict[str, list[str]],
        body: dict[str, Any] | None,
        *,
        is_admin: bool = False,
    ) -> httpx.Response:
        select_expr = params.get("select", [None])[0]
        if method == "GET":
            if is_admin:
                rows = list(self.guidance_context_mappings.values())
            else:
                published_ids = self._published_module_ids()
                published_lesson_ids = {
                    lid
                    for lid, row in self.lessons.items()
                    if str(row.get("module_id")) in published_ids
                }
                rows = [
                    r
                    for r in self.guidance_context_mappings.values()
                    if str(r.get("lesson_id")) in published_lesson_ids
                ]
            for col in ("id", "lesson_id", "context_type", "context_key"):
                for expr in params.get(col, []):
                    rows = [r for r in rows if _matches_filter(r.get(col), expr)]
            rows = _apply_order(rows, params.get("order", [None])[0])
            rows = _apply_slice(rows, params)
            return httpx.Response(200, json=[_select_columns(r, select_expr) for r in rows])

        if not is_admin:
            return httpx.Response(403, json={"code": "42501", "message": "trusted admin role required"})

        if method == "POST":
            assert isinstance(body, dict)
            lesson_id = str(body.get("lesson_id", ""))
            if lesson_id not in self.lessons:
                return httpx.Response(400, json={"code": "23503", "message": "lesson not found"})
            ctype = str(body.get("context_type", ""))
            ckey = str(body.get("context_key", ""))
            valid_behavior = ctype == "BEHAVIOR_RULE" and ckey in {
                "BUDGET_EXCEEDED",
                "HIGH_SPENDING_PACE",
                "CATEGORY_SPENDING_SPIKE",
            }
            valid_forecast = ctype == "FORECAST_QUALITY" and ckey in {
                "INSUFFICIENT",
                "LOW",
                "OVER_BUDGET_PROJECTION",
            }
            if not (valid_behavior or valid_forecast):
                return httpx.Response(
                    400, json={"code": "23514", "message": "guidance_context_mappings_type_key_check"}
                )
            for existing in self.guidance_context_mappings.values():
                if (
                    existing["lesson_id"] == lesson_id
                    and existing["context_type"] == ctype
                    and existing["context_key"] == ckey
                ):
                    return httpx.Response(
                        409, json={"code": "23505", "message": "guidance_context_mappings_lesson_context_unique"}
                    )
            row = {
                "id": str(uuid4()),
                "lesson_id": lesson_id,
                "context_type": ctype,
                "context_key": ckey,
                "created_at": self._next_timestamp(),
            }
            self.guidance_context_mappings[row["id"]] = row
            self._record_admin_audit(
                admin_id=caller_id,
                action="INSERT",
                resource_type="guidance_context_mappings",
                resource_id=row["id"],
            )
            return httpx.Response(201, json=[_select_columns(row, select_expr)])

        if method == "DELETE":
            rows = list(self.guidance_context_mappings.values())
            for col in ("id", "lesson_id"):
                for expr in params.get(col, []):
                    rows = [r for r in rows if _matches_filter(r.get(col), expr)]
            deleted = []
            for row in rows:
                self.guidance_context_mappings.pop(row["id"], None)
                self._record_admin_audit(
                    admin_id=caller_id,
                    action="DELETE",
                    resource_type="guidance_context_mappings",
                    resource_id=row["id"],
                )
                deleted.append(_select_columns(row, select_expr))
            return httpx.Response(200, json=deleted)

        return httpx.Response(405)

    def _handle_admin_audit_logs(
        self,
        method: str,
        params: dict[str, list[str]],
        *,
        is_admin: bool = False,
    ) -> httpx.Response:
        if not is_admin:
            return httpx.Response(403, json={"code": "42501", "message": "trusted admin role required"})
        if method != "GET":
            return httpx.Response(403, json={"code": "P0001", "message": "admin_audit_logs is immutable"})
        select_expr = params.get("select", [None])[0]
        rows = list(self.admin_audit_logs)
        for col in ("id", "admin_id", "action", "resource_type", "resource_id"):
            for expr in params.get(col, []):
                rows = [r for r in rows if _matches_filter(r.get(col), expr)]
        rows = _apply_order(rows, params.get("order", [None])[0])
        rows = _apply_slice(rows, params)
        return httpx.Response(200, json=[_select_columns(r, select_expr) for r in rows])

    def _handle_learning_progress(
        self,
        method: str,
        caller_id: str,
        params: dict[str, list[str]],
        prefer: str,
        body: dict[str, Any] | None,
    ) -> httpx.Response:
        select_expr = params.get("select", [None])[0]
        if method == "GET":
            rows = [
                r for r in self.learning_progress.values() if r["user_id"] == caller_id
            ]
            for col in ("user_id", "lesson_id", "completion_status"):
                for expr in params.get(col, []):
                    rows = [r for r in rows if _matches_filter(r.get(col), expr)]
            rows = _apply_order(rows, params.get("order", [None])[0])
            rows = _apply_slice(rows, params)
            return httpx.Response(200, json=[_select_columns(r, select_expr) for r in rows])

        if method == "POST":
            assert isinstance(body, dict)
            if body.get("user_id") != caller_id:
                return httpx.Response(403, json={"code": "42501", "message": "row-level security policy violation"})
            lesson_id = str(body.get("lesson_id", ""))
            if lesson_id not in self.lessons:
                return httpx.Response(400, json={"code": "23503", "message": "lesson not found"})
            status = str(body.get("completion_status", ""))
            if status not in ("read", "completed"):
                return httpx.Response(400, json={"code": "23514", "message": "invalid completion_status"})
            key = (caller_id, lesson_id)
            if key in self.learning_progress and "merge-duplicates" not in prefer:
                return httpx.Response(409, json={"code": "23505", "message": "duplicate progress"})
            existing = self.learning_progress.get(key)
            row = {
                "id": existing["id"] if existing else str(uuid4()),
                "user_id": caller_id,
                "lesson_id": lesson_id,
                "completion_status": status,
                "completed_at": body.get("completed_at"),
            }
            self.learning_progress[key] = row
            return httpx.Response(201, json=[_select_columns(row, select_expr)])

        return httpx.Response(405)
