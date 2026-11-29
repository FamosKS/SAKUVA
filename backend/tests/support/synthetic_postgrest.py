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
        self._tick = 0

    def _next_timestamp(self) -> str:
        self._tick += 1
        return datetime(2026, 11, 23, 12, 0, self._tick % 60, self._tick * 1000, timezone.utc).isoformat()

    def build_client(self, caller_user_id: UUID) -> PostgRESTClient:
        token = f"synthetic-jwt:{caller_user_id}"

        def handler(request: httpx.Request) -> httpx.Response:
            return self._handle(request)

        return PostgRESTClient(
            make_test_settings(),
            token,
            transport=httpx.MockTransport(handler),
        )

    def _caller_from_request(self, request: httpx.Request) -> str | None:
        auth = request.headers.get("Authorization", "")
        if not auth.startswith("Bearer synthetic-jwt:"):
            return None
        return auth.removeprefix("Bearer synthetic-jwt:")

    def _handle(self, request: httpx.Request) -> httpx.Response:
        caller_id = self._caller_from_request(request)
        if not caller_id:
            return httpx.Response(401, json={"message": "Unauthorized"})

        table = request.url.path.rstrip("/").split("/")[-1]
        params = parse_qs(request.url.query.decode("utf-8"))
        prefer = request.headers.get("Prefer", "")
        body = json.loads(request.content.decode("utf-8")) if request.content else None

        if "/rpc/" in request.url.path:
            return self._handle_rpc(table, request.method, caller_id, body)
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

        return httpx.Response(404, json={"message": f"Unknown rpc {fn_name}"})
