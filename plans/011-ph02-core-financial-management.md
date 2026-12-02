# Plan 011 — PH-02 Core Financial Management Implementation Plan

## 1. Plan Metadata

- **Plan ID:** `011`
- **Revision:** `2`
- **Status:** `COMPLETED` *(closeout synchronized `2026-11-30` with documented limitations: `PH-02A`/`CP-01`, `P11-O02`, `PH-02B`, `PH-02C`, `PH-02D`/`CP-02`, `P11-O04`/`PH-02E`/`CP-03`, `PH-02F`/`CP-04`, `PH-02G`/`CP-05` [separate CP-05 closeout report explicitly waived by Project Owner], `PH-02H` [accepted Row 4 local Uvicorn `401` probe `7/7 PASS`], `PH-02`, and `F3-01` `COMPLETED`; preserves `P11-O05` `NOT_AUTHORIZED` per `DEC-PH02H-01` Option B, `P11-O07` `NOT_AUTHORIZED`, `A02-02` `OPEN`, `REM-03 Tier 2` `NOT_AUTHORIZED`, `A06-01` `DEFERRED`, PH-02 Next.js observations `UNRESOLVED`, and `P11-D08` pre-pilot legal gate)*
- **Date:** `2026-11-23`
- **Related phase:** `PH-02 — Core financial management` *(with `F3-01` Daily Tracking & Daily Summary included per approved `P11-D01` Option A)*
- **Related roadmap tasks:** `F2-01`, `F2-02`, `F2-03`, `F3-01` *(preserving stable task ID `F3-01`)*
- **Priority:** `P0` (six-week MVP critical path)
- **Approval required from:** Project owner
- **Implementation authorization:** `GRANTED — PH-02A through PH-02H` (`2026-11-23 20:54:51 +07:00`, subject to separate operational gates below)
- **Operational authorization:** `P11-O01 COMPLETED (commit 72a85371776b2bd5aa55210ce303016f0c560772)`; `P11-O02 COMPLETED (public JWKS verified: ES256/EC/P-256)`; `P11-O03 COMPLETED (M-01, M-03, M-04 created)`; `P11-O04 COMPLETED (Tailwind CSS v4 + minimal shadcn/ui installed in frontend/)`; `P11-O06 COMPLETED (local reset, 70/70 pgTAP, db lint, concurrency passed)`; `P11-O05` and `P11-O07` remain strictly **`NOT_AUTHORIZED`**

---

## 2. Objective, Architectural Alignment & SAKUVA Differentiation

### Objective

Implement SAKUVA's **PH-02 — Core Financial Management** vertical slices across the locked modular-monolith architecture (**FastAPI**, **Next.js 16**, **Flutter Android**, and **Supabase PostgreSQL + Auth + RLS**), prioritizing:

1. **Onboarding & Core Setup (`F2-01`):** Minimum application profile (`PUT /api/v1/profile` upsert), consent recording (including under-18 considerations), database-enforced non-overlapping financial periods, and system + user-owned categories (`INCOME` / `EXPENSE`).
2. **Low-Friction Income & Expense Tracking (`F2-02`):** Manual income/expense CRUD, Quick Expense Input (target median ≤10s, minimum fields: amount + category), and Smart Transaction Memory (recent/frequent templates that **prefill suggestions only** and require explicit user confirmation).
3. **Budgets, Daily Summary (Conditional `P11-D01`) & Financial Dashboard (`F2-03` / Conditional `F3-01`):** Total and per-category budgets, anti-double-counting daily tracking/daily summary integration, a single reusable dashboard aggregation engine, and strictly backend-computed conditional Safe-to-Spend ("Batas Aman").

### Preserving SAKUVA's Core Differentiation (Ritme Saku & Prediksi Saku)

**Behavior Engine rule evaluation (`F3-02`, Ritme Saku)** remains in `PH-03` and **Forecast Engine SMA-7/trend projections (`F4-01`/`F4-02`, Prediksi Saku)** remain in `PH-04`. Because `PH-02` produces the authoritative ledger consumed by both engines, every PH-02 endpoint, migration, and UI must preserve these invariants:

| Differentiation Pillar | Non-Negotiable PH-02 Data & UX Invariant | Why It Protects PH-03 / PH-04 |
|---|---|---|
| **Precision & Calendar Fidelity** | Integer Rupiah (`BIGINT`, `amount > 0`); transaction/tracking dates as `DATE` (`Asia/Jakarta` business day); system timestamps as `TIMESTAMPTZ`. | Prevents rounding drift in budget utilization (`Ritme Saku`) and 7-day calendar window slicing (`Prediksi Saku`). |
| **User-Confirmed Transactions Only** | `transaction_templates` only prefill Quick Add fields; every expense requires explicit user confirmation and save (`POST /api/v1/expenses`). | Prevents ghost transactions from corrupting spending pace and SMA-7 averages. |
| **Anti-Double-Counting (Detail vs. Daily Summary)** | For any `(user_id, tracking_date)`, detail expenses and `DAILY_SUMMARY` are mutually exclusive at both DB trigger/RPC and aggregator layers. | Guarantees `Ritme Saku` actual spending and `Prediksi Saku` daily series never double-count a day. |
| **Honest Missing-Data Semantics** | `UNKNOWN` and `INCOMPLETE` days remain missing observations and are **never** coerced to `Rp0` (`NO_SPENDING` requires explicit confirmation and zero expenses/summaries). | Protects the ≥5/7 confirmed-day eligibility gate in `Prediksi Saku` and prevents false downward trends. |
| **Safe Budget Math & Backend-Only Safe-to-Spend** | Absent or zero budgets return `configured: false, utilization: null` (zero division-by-zero). Safe-to-Spend is computed **solely in backend** from explicitly configured flexible budgets—never total balance or mandatory expenses. | Preserves `BUDGET_EXCEEDED` / `HIGH_SPENDING_PACE` guards and cross-client calculation parity. |
| **Actual vs. Estimate Separation & Tone** | Label all PH-02 charts and balances explicitly as **actual recorded data**; use supportive, non-judgmental Indonesian microcopy; reserve forecast labels strictly for `PH-04`. | Prevents user confusion between actuals and projections. |
| **Privacy & Caller-Scoped RLS** | Every domain query goes through FastAPI with verified caller `sub` forwarding caller JWT + publishable key to PostgREST; admin never receives `SELECT` on personal financial tables. | Preserves multi-tenant user isolation and aggregate-only admin analytics (`PH-05`). |

### Explicit Scope Exclusions (Out of Scope for Plan 011)

- **No `PH-03` Behavior Intelligence Engine (`F3-02`):** No `/intelligence/behavior/*` rule evaluation, insight persistence, or rule threshold implementation.
- **No `PH-04` Forecasting Engine (`F4-01`/`F4-02`):** No `/forecast/*`, SMA-7 calculation, trend projections, or cash runway implementation.
- **No `PH-05` Learning, Quizzes, or Admin CMS/Analytics (`F5-01`–`F5-03`):** No `/learning/*` or `/admin/*` domain endpoints or admin dashboard CRUD.
- **No P1/P2 Features:** No savings goals (`FR-24`), what-if simulation (`FR-25`), OCR/voice/import (`FR-26`), bank/e-wallet integration (`FR-27`), ML/GenAI advice, or payments/transfers.
- **No Editing of Deployed Migrations:** Never modify `supabase/migrations/202611190001`–`0006`; any approved schema change must be a new forward-only migration file.
- **No Architecture Boundary Changes:** Keep Supabase Auth, FastAPI modular monolith, Supabase CLI migrations (no Alembic), Flutter `ChangeNotifier` + `go_router`, and Next.js 16 `@supabase/ssr` + server-only FastAPI client (`web/` untouched).

---

## 3. Verified PH-01 Conceptual Baseline, Git State & Open Technical Debt

Re-verified via read-only inspection on `2026-11-23` across `docs/BRD.md`, `docs/PRD.md`, `docs/TDD.md`, `docs/ARCHITECTURE_TECH_STACK_SAKUVA_v1.2.md`, `docs/DEVELOPMENT_ROADMAP.md`, `contracts/openapi.json`, `contracts/fixtures/f1-02-core.json`, `supabase/config.toml`, `supabase/migrations/202611190001`–`0006`, `supabase/seed.sql`, `supabase/tests/database_foundation_behavior_test.sql`, `backend/`, `frontend/`, and `lib/`.

### Critical Git Baseline Warning (Do Not Assume PH-01 Is Committed)

- **Current branch:** `feature/f1-03-database-foundation`
- **Current `HEAD`:** `2aa090cf0d36a8566a6b6e0397e37b203af89437` (`Complete F1-02 core contract and fixtures`, matching `master`).
- **Working tree state:** **All `PH-01` deliverables (`F1-03`–`F1-06` and `Plan 010`) remain UNCOMMITTED** (`11` modified tracked files, `100+` untracked files, `0` staged files; `D-12` was deferred in Plan 010).
- **Governance implication:** Starting `PH-02` edits on an uncommitted `PH-01` working tree blends two phases into one uncheckpointed diff. **A separate pre-PH-02 Git checkpoint (`P11-O01`) is strongly recommended before starting `PH-02A`.**

### Open PH-01 Technical Debt & Limitations Carried Forward

| ID | Open PH-01 Technical Debt / Limitation | Impact on PH-02 | Handling / Gate |
|---|---|---|---|
| **TD-01** | **`D-12` Uncommitted PH-01 Baseline:** All F1-03–F1-06 + Plan 010 changes are uncommitted. | High — mixes PH-01/PH-02 diffs and complicates rollback. | Recommended separate pre-PH-02 Git checkpoint (`P11-O01`). |
| **TD-02** | **`D-06` `UNVERIFIED_LIVE_JWKS`:** `backend/app/core/config.py` defaults to `allowed_jwt_algorithms = ("RS256",)`; live `zustwhsvmpxkqkzwmhva.supabase.co` JWKS `alg`/`kty` is unverified. | High for live E2E — if live Supabase signs with `ES256`, real tokens fail with `401`. | Optional read-only JWKS check (`P11-O02`) before live E2E. |
| **TD-03** | **`D-04` Temporary `ARCHITECTURE §1` Deviation:** Tailwind CSS v4 + shadcn/ui deferred from PH-01. | Medium — determines PH-02 web styling foundation. | Resolve in `PH-02E` via `P11-D06` + `P11-O04`. |
| **TD-04** | **`D-05` Approved `ARCHITECTURE §10` Divergence:** `frontend/` retains server-only `FASTAPI_BASE_URL` instead of `NEXT_PUBLIC_API_BASE_URL`. | Low (safer for SSR) — keeps browser decoupled from backend origin and avoids CORS need. | Preserve server-only `FASTAPI_BASE_URL`. |
| **TD-05** | **`D-07` Option B Temporary API Contract Deviation:** `GET /api/v1/me` returns `404 PROFILE_NOT_FOUND` (not in OpenAPI) and `PUT /api/v1/profile` lacks explicit upsert semantics. | High — blocks clean new-user onboarding until synchronized in `F2-01`. | Resolve in `PH-02A`/`PH-02B` via `P11-D02`. |
| **TD-06** | **Remote System Categories Unseeded:** `supabase/seed.sql` was not deployed remotely (`0` system categories in remote DB). | High — new users on remote DB have no starter categories. | Resolve via `P11-D07` + `P11-O03` (`M-04`). |
| **TD-07** | **`D-09`/`D-10` Supabase CLI Unre-verified since Plan 006:** Local reset/pgTAP not re-run in Plan 010; remote migration list is `REPORTED_UNVERIFIED`. | Medium — mandatory to run local `supabase db reset` + pgTAP whenever any migration is added. | Gate behind `P11-O03` & `P11-O06`. |
| **TD-08** | **`D-01` Secondary Worktree (`INSPECTION_BLOCKED`) & `D-02` Local Artifacts (`.github/modernize/`, `batch-report.yaml`):** Preserved untouched. | None for PH-02 runtime. | Continue preserving untouched. |
| **TD-09** | **Hardware / OS Limits:** No Android device/emulator attached; Windows Flutter desktop blocked by Developer Mode symlink policy. | Limits physical-device UAT only; automated Flutter unit/widget/analyzer checks run normally. | Record explicitly in PH-02 verification evidence. |

---

## 4. Technical Architecture, Integrity Invariants & Contract Precision

### 4.1 Financial Period Non-Overlap Integrity (Service vs. Database Separation)

PRD FR-03 mandates that a user's financial periods must not overlap (*"Periode pengguna tidak tumpang tindih pada akun utama"*). Service-only overlap checks suffer from a classic TOCTOU race condition under concurrent `POST /api/v1/periods` or `PUT /api/v1/periods/{id}` requests. Plan 011 enforces non-overlap at **two clearly separated layers**:

1. **Application Service Layer (`backend/app/services/periods.py`) — Fast Validation & Clear UX Errors:**
   - Validates `end_date >= start_date`, non-blank `name`, integer Rupiah `opening_balance`, and valid `status`.
   - Performs an explicit pre-write overlap query for the caller's existing periods (`existing.start_date <= req.end_date AND existing.end_date >= req.start_date`, excluding `id` on `PUT`) to return an immediate deterministic HTTP `409 CONFLICT` (`error_code = "PERIOD_OVERLAP"`) before DB write.
2. **Database Integrity Layer (`M-01`, forward-only migration — Authoritative Concurrency Guarantee):**
   - **Primary mechanism (PostgreSQL 15 native exclusion constraint):**
     - PostgreSQL 10+ `btree_gist` natively provides `gist_uuid_ops` for `uuid` equality (`=`), while core PostgreSQL provides GiST `range_ops` for `daterange` overlap (`&&`). Supabase PostgreSQL 15 (`supabase/config.toml` `major_version = 15`, `extra_search_path = ["public", "extensions"]`) ships `btree_gist`.
     - Install `btree_gist` in the `extensions` schema (`create extension if not exists btree_gist with schema extensions;`) and set `set local search_path = public, extensions;` during constraint creation so `gist_uuid_ops` resolves cleanly whether pre-installed or newly enabled and avoids `supabase db lint` `extension_in_public` warnings:
       ```sql
       create extension if not exists btree_gist with schema extensions;
       set local search_path = public, extensions;
       alter table public.financial_periods
         add constraint financial_periods_no_overlap
         exclude using gist (
           user_id with =,
           daterange(start_date, end_date, '[]') with &&
         );
       ```
     - Inclusive bounds `'[]'` reject shared boundary dates (`[2026-11-01, 2026-11-30]` vs `[2026-11-30, 2026-12-31]` → **REJECTED** with PostgreSQL `SQLSTATE '23P01'` `exclusion_violation`), while permitting adjacent periods (`[2026-11-01, 2026-11-30]` vs `[2026-12-01, 2026-12-31]` → **ALLOWED**) and permitting different users to have identical date ranges (matching `f1-02-core.json` User 1 & User 2). PostgreSQL enforces exclusion locks atomically on both `INSERT` and `UPDATE`.
     - *Verification note:* Because local Docker/Supabase execution (`P11-O06`) and remote inspection (`D-10`) remain `NOT_AUTHORIZED`, runtime verification of `btree_gist` + `supabase db lint` is gated at **`CP-01`** under `P11-O06`.
   - **Fallback mechanism (if `btree_gist` were unavailable in a target environment):** `BEFORE INSERT OR UPDATE` trigger acquiring `pg_advisory_xact_lock(hashtextextended('period:' || new.user_id::text, 0))` and checking overlap via `daterange(start_date, end_date, '[]') && daterange(new.start_date, new.end_date, '[]')`, raising `period_date_overlap` (`SQLSTATE '23P01'`).
   - FastAPI maps PostgREST/PostgreSQL `23P01` (`exclusion_violation`) deterministically to HTTP `409 CONFLICT` (`error_code = "CONFLICT"` / `"PERIOD_OVERLAP"` per `P11-D02`).
   - **Required concurrency tests:**
     - Dual-connection PostgreSQL concurrency test (and pgTAP constraint tests): two simultaneous overlapping inserts/updates for User A → exactly one succeeds, one fails with `23P01`.
     - Boundary test: touching same day fails; next-day adjacent period succeeds; identical dates for User A and User B both succeed.
     - FastAPI concurrent `asyncio.gather` test: racing requests yield one `201` and one `409` `ErrorEnvelope(error_code="PERIOD_OVERLAP")`.

---

### 4.2 Daily Tracking State Transition Matrix & Invariants (`P11-D01` / `P11-D04`)

Verified directly against `202611190001` (`daily_tracking_confirmed_check`), `202611190003` (`transition_daily_tracking_status`, `create_daily_summary`, `prevent_expense_summary_conflict`, `prevent_summary_detail_conflict`), and `202611190005` (`prevent_tracking_status_conflict`).

#### State Semantics & Data Rules

| Status | `confirmed_at` | Allowed `expense_transactions` | Allowed `daily_expense_summaries` | Dashboard / SMA-7 Contribution |
|---|---|---|---|---|
| **`UNKNOWN`** | `NULL` | 0 *(existing `0005`)* or ≥0 *(if `P11-D04` Opt A)* | **0 (forbidden)** | Unconfirmed — **never** coerced to `0`; excluded from SMA-7 & trend chart; any detail expenses still count in period actual balance. |
| **`INCOMPLETE`** | `NULL` | 0 *(existing `0005`)*; **≥0 partial expenses allowed if `P11-D04` Opt A** | **0 (forbidden)** | Unconfirmed — **never** coerced to `0`; excluded from SMA-7 & trend chart; partial detail expenses count in period actual balance without marking day complete. |
| **`NO_SPENDING`** | `NOT NULL` | **0 (strictly forbidden)** | **0 (strictly forbidden)** | Confirmed `Rp0` spending (`0` included in SMA-7 & trend chart). |
| **`COMPLETE`** | `NOT NULL` | **≥0 (detail mode)** | **0 (strictly forbidden)** | Confirmed detail sum (`sum(expense_transactions)` on date; `0` if confirmed with 0 expenses). |
| **`DAILY_SUMMARY`** | `NOT NULL` | **0 (strictly forbidden)** | **Exactly 1 row (`total_amount >= 1` via API)** | Confirmed aggregate (`daily_expense_summaries.total_amount`). |

#### Verified State Transition Matrix (`From → To`, serialized via `tracking_advisory_lock(user_id, tracking_date)`)

| From \ To | `UNKNOWN` | `INCOMPLETE` | `NO_SPENDING` | `COMPLETE` | `DAILY_SUMMARY` |
|---|---|---|---|---|---|
| **`(none)` / `UNKNOWN`** | Idempotent no-op (`confirmed_at = NULL`) | Allowed (`confirmed_at = NULL`; partial expenses allowed only under `P11-D04` Opt A) | Allowed **only if** 0 expenses & 0 summaries; else `409` (`tracking_status_has_financial_detail`) | Allowed (0 summaries; ≥0 expenses; sets `confirmed_at = now()`) | Allowed via `POST /tracking/days/{date}/summary` **only if** 0 expenses (`create_daily_summary` creates summary + status atomically); direct status without summary → `409` (`daily_summary_requires_summary_record`) |
| **`INCOMPLETE`** | Allowed (`confirmed_at = NULL`) | Idempotent no-op | Allowed **only if** 0 expenses & 0 summaries; else `409` | Allowed (upgrades partial expenses to confirmed detail mode; sets `confirmed_at = now()`) | Allowed via `POST .../summary` **only if** 0 expenses; if partial expenses exist → **FAIL CLOSED `409`** (`detail_to_summary_requires_separate_archival_approval` / `daily_summary_and_detail_conflict`; never deletes expenses) |
| **`NO_SPENDING`** | Allowed (`confirmed_at = NULL`) | Allowed (`confirmed_at = NULL`) | Idempotent no-op | Allowed (`confirmed_at = now()`; enables subsequent detail inserts) | Allowed via `POST .../summary` (0 expenses exist; inserts summary + switches status atomically) |
| **`COMPLETE`** | Allowed under `P11-D04` Opt A *(blocked by `0005` if expenses exist)* | Allowed under `P11-D04` Opt A *(blocked by `0005` if expenses exist)* | Allowed **only if** 0 expenses; if expenses exist → **REJECT `409`** (`tracking_status_has_financial_detail`) | Idempotent refresh of `confirmed_at` | If 0 expenses: allowed via `POST .../summary`. If ≥1 expense exists: **FAIL CLOSED `409`** (`detail_to_summary_requires_separate_archival_approval`; never deletes/archives expenses) |
| **`DAILY_SUMMARY`** | Atomic via `transition_daily_tracking_status`: **deletes summary**, sets `UNKNOWN`, `confirmed_at = NULL` | Atomic via `transition_daily_tracking_status`: **deletes summary**, sets `INCOMPLETE`, `confirmed_at = NULL` | Atomic via `transition_daily_tracking_status`: **deletes summary**, sets `NO_SPENDING`, `confirmed_at = now()` | Atomic via `transition_daily_tracking_status`: **deletes summary**, sets `COMPLETE`, `confirmed_at = now()` | Updating summary amount/note allowed via `POST .../summary` (`ON CONFLICT DO UPDATE` when 0 expenses) |

#### Critical `tracking_advisory_lock` & Trigger Audit Findings in Existing Migrations (`0003` + `0005`)

Line-by-line audit of `202611190003_add_database_mechanisms.sql` and `202611190005_harden_database_validation.sql` identified **four consistency gaps** across Daily Tracking write paths that forward-only migration **`M-03`** resolves (without editing `0003` or `0005`):

1. **`NO_SPENDING` Direct Expense Guard Gap (`0003` lines 162–201):** `prevent_expense_summary_conflict()` blocks direct `expense_transactions` writes when a `daily_expense_summaries` row exists or `status = 'DAILY_SUMMARY'`, but does **not** block direct expense inserts when `status = 'NO_SPENDING'`. **`M-03` fix:** Reject direct `INSERT`/`UPDATE` on `expense_transactions` when `status = 'NO_SPENDING'` (`raise exception 'no_spending_and_detail_conflict'`), protecting the `NO_SPENDING == Rp0` invariant until explicit status transition.
2. **`create_daily_summary` Ordering Conflict on `NO_SPENDING` / `COMPLETE` (0 expenses) (`0003` lines 131–156):** `create_daily_summary` currently inserts into `daily_expense_summaries` *before* updating `daily_tracking_status`; if the existing status is `NO_SPENDING` or `COMPLETE` (even with 0 expenses), `summary_detail_conflict_trigger` fires and raises `daily_summary_and_detail_conflict`. **`M-03` fix:** Inside `create_daily_summary` (already serialized under `tracking_advisory_lock(v_user_id, p_tracking_date)` and verified to have 0 expenses), clear/transition any 0-expense `NO_SPENDING`/`COMPLETE` status cleanly before/atomically with the summary upsert so `NO_SPENDING → DAILY_SUMMARY` and `COMPLETE (0 expenses) → DAILY_SUMMARY` succeed atomically while direct PostgREST inserts outside the RPC remain blocked.
3. **Date-Change `UPDATE` Lock Coverage & Lock Ordering (`0003` lines 173, 218; `0005` line 109):** `prevent_expense_summary_conflict()`, `prevent_summary_detail_conflict()`, and `prevent_tracking_status_conflict()` currently lock only `coalesce(new.<date>, old.<date>)` and use slightly different `v_user_id` expressions (`coalesce(auth.uid(), coalesce(new.user_id, old.user_id))` vs `coalesce(new.user_id, old.user_id)`). If an `UPDATE` moves an expense or summary from `old_date` to `new_date`, `old_date` is unlocked and could race with a concurrent tracking transition. **`M-03` fix:** Standardize `v_user_id := coalesce(new.user_id, old.user_id)` across all three triggers and, whenever `tg_op = 'UPDATE'` with `old.<date> <> new.<date>`, acquire `tracking_advisory_lock(v_user_id, least(old_date, new_date))` then `tracking_advisory_lock(v_user_id, greatest(old_date, new_date))` in deterministic ascending date order (deadlock-free).
4. **Orphan `DAILY_SUMMARY` Protection on Direct Summary `DELETE` & Partial-Expense `INCOMPLETE` (`0003` line 221; `0005` lines 139–153):**
   - Direct `DELETE` on `daily_expense_summaries` currently returns `old` unconditionally, which could leave an orphan `DAILY_SUMMARY` row in `daily_tracking_status` if called outside `transition_daily_tracking_status`; **`M-03` fix:** ensure `transition_daily_tracking_status` clears status/summary atomically and block orphan direct deletes when status remains `DAILY_SUMMARY` (or clear via `transition_daily_tracking_status` exclusively in FastAPI).
   - Under `P11-D04` Option A, **`M-03`** updates `prevent_tracking_status_conflict()` so `INCOMPLETE` and `UNKNOWN` still forbid `daily_expense_summaries` (`daily_summary_and_detail_conflict`) while allowing partial `expense_transactions`, whereas `NO_SPENDING` strictly forbids both `daily_expense_summaries` and `expense_transactions`.
- **Period resolution on `PUT /tracking/days/{date}`:** Because OpenAPI `DailyTrackingUpdate` sends `{status}` without `period_id` while DB RPC `transition_daily_tracking_status(p_period_id, p_tracking_date, p_status)` requires `p_period_id`, FastAPI deterministically resolves the unique non-overlapping caller period containing `{date}` (returning `422 VALIDATION_ERROR` if no caller period covers `{date}`).
- **Required transition & concurrency tests:**
  - All valid transitions + all conflict rejections (`DAILY_SUMMARY` + detail, `COMPLETE` with expenses → `DAILY_SUMMARY`, `COMPLETE` with expenses → `NO_SPENDING`, `NO_SPENDING` → `DAILY_SUMMARY`, direct expense insert on `NO_SPENDING`, orphan `DAILY_SUMMARY` without summary row, partial expenses → `INCOMPLETE` under `P11-D04` Opt A, and `UPDATE` moving an expense date onto a `DAILY_SUMMARY` or `NO_SPENDING` date).
  - Concurrency tests verifying `tracking_advisory_lock`: simultaneous `create_daily_summary` vs `INSERT/UPDATE expense_transactions`; simultaneous `DAILY_SUMMARY → COMPLETE` vs `create_daily_summary`; simultaneous first-time status writes on the same `(user_id, tracking_date)`; simultaneous date-moving `UPDATE` across two dates (deadlock freedom).

---

### 4.3 Safe-to-Spend ("Batas Aman") — Operational Specification & Recommendation

Per `docs/TDD.md` §7.6, `docs/PRD.md` FR-17, and `AGENTS.md` §7, Safe-to-Spend is **never** the user's account balance and **never** includes mandatory expenses or savings.

#### Explicit Operational Formula (Single Backend Source of Truth)

Computed **exclusively** in `backend/app/services/financial_aggregator.py` and returned in `GET /api/v1/dashboard/summary` (neither Next.js nor Flutter may compute or override these values):

1. **Flexible budget scope (when `P11-D03` Option A is approved):**
   - `flexible_budgets = { b in period_budgets | b.is_flexible == True AND b.category_id IS NOT NULL }` (restricted to category-scoped `EXPENSE` budgets so a total-period budget and category budgets can never double-count flexible capacity).
   - `flexible_budget_configured = len(flexible_budgets) > 0`.
   - `flexible_budget_amount = sum(b.budget_amount for b in flexible_budgets)` (integer Rupiah).
   - `actual_flexible_expenses = sum(e.amount for e in period_detail_expenses if e.category_id in flexible_category_ids)` (integer Rupiah; note: uncategorized `DAILY_SUMMARY` rows lack `category_id` and cannot be attributed to specific flexible categories—disclosed explicitly in response assumptions/notes).
2. **Remaining amount (clamped at zero, overflow surfaced explicitly):**
   - `raw_remaining = flexible_budget_amount - actual_flexible_expenses`
   - `remaining_flexible_budget = max(0, raw_remaining)`
   - `is_over_flexible_budget = raw_remaining < 0`
3. **Remaining days (`as_of_date` = current calendar date in `Asia/Jakarta`):**
   - If `as_of_date > period.end_date`: `remaining_days = 0` (period ended).
   - If `as_of_date < period.start_date`: `remaining_days = (period.end_date - period.start_date).days + 1` (period not yet started; `safe_to_spend_per_day = None` until period begins, or full period average if owner prefers—explicitly unavailable before `start_date` is safest).
   - If `period.start_date <= as_of_date <= period.end_date`: `remaining_days = (period.end_date - as_of_date).days + 1` (inclusive of today, so on `end_date` itself `remaining_days = 1`).
4. **Daily Safe-to-Spend output:**
   - If `not flexible_budget_configured` OR `remaining_days <= 0` OR `as_of_date < period.start_date`:
     `safe_to_spend_per_day = None` (`configured = flexible_budget_configured`).
   - Else if `remaining_flexible_budget == 0`:
     `safe_to_spend_per_day = 0` (explicitly `Rp0` with `is_over_flexible_budget` indicator when overspent).
   - Else:
     `safe_to_spend_per_day = remaining_flexible_budget // remaining_days` (integer floor Rupiah—conservative so displayed daily allowance never overshoots remaining flexible budget).

#### Honest Recommendation on `P11-D03`

Because (a) `public.budgets` currently has no `is_flexible` column, (b) `contracts/openapi.json` has no `is_flexible` or `safe_to_spend` schema, and (c) uncategorized `DAILY_SUMMARY` days create an open product semantics question when combined with category-scoped flexible budgets, **Plan 011 Revision 2 recommends `P11-D03` Option B for initial PH-02**:
- Keep `public.budgets` and `DashboardSummary` aligned with the locked F1-02 contract in initial `PH-02`, and render Safe-to-Spend explicitly as *"Belum tersedia — anggaran fleksibel belum dikonfigurasi"* across Web and Flutter until the project owner approves Option A's flexible-budget schema, OpenAPI extension, and `DAILY_SUMMARY` interaction rule.

---

### 4.4 Single Reusable Dashboard Aggregation Layer & Fixture Reconciliation

Verified against `contracts/openapi.json`: `GET /api/v1/budgets` returns `BudgetListEnvelope` (`array<BudgetStatus>`), which shares the exact `BudgetStatus` contract used inside `DashboardSummary.budget_status`, and both `GET /api/v1/dashboard/categories` and `GET /api/v1/dashboard/trends` accept `period_id`, `start_date`, `end_date`, `page`, and `page_size`.

Therefore, **all four read endpoints** (`GET /api/v1/dashboard/summary`, `GET /api/v1/dashboard/categories`, `GET /api/v1/dashboard/trends`, and `GET /api/v1/budgets`) **must delegate to one pure reusable aggregation module**: `backend/app/services/financial_aggregator.py` (which also becomes the canonical daily-series producer for `PH-03` Ritme Saku and `PH-04` Prediksi Saku). Neither routers, Next.js, nor Flutter may duplicate balance, budget-utilization, trend, or Safe-to-Spend calculations.

*(Contract detail noted for `P11-D02`: `ConfiguredBudgetStatus` in `contracts/openapi.json` currently omits a budget `id` field; adding `id` to `ConfiguredBudgetStatus` under `P11-D02` allows Web and Flutter clients reading `GET /api/v1/budgets` to target `PUT/DELETE /api/v1/budgets/{id}` cleanly.)*

#### Aggregation Invariants

1. **Single-Pass Source Conflict Gate (Fail Closed):** Before computing any total, verify that no calendar date `d` has both `expense_transactions` rows and a `daily_expense_summaries` row (and no `NO_SPENDING` date has expenses or summaries). Any conflicting source fails closed with `DataIntegrityConflictError` → HTTP `409 CONFLICT` (never double-counting).
2. **Canonical Period Totals (`GET /dashboard/summary`) & Budget Status (`GET /budgets`):**
   - `total_income = sum(income_transactions.amount)`
   - `detail_expense_total = sum(expense_transactions.amount)` *(mutually exclusive dates)*
   - `summary_expense_total = sum(daily_expense_summaries.total_amount)` *(mutually exclusive dates)*
   - `total_expense = detail_expense_total + summary_expense_total`
   - `available_balance = period.opening_balance + total_income - total_expense`
   - `budget_status` (identical computation returned by both `GET /budgets` and `GET /dashboard/summary`): Total budget (`category_id is None`) compares `total_expense / budget_amount`; category budget (`category_id is not None`) compares `category_detail_expense / budget_amount`; categories with expenses but no configured budget emit `UnconfiguredBudgetStatus(configured=False, budget_amount=None, actual_expense=..., utilization=None)` (never dividing by zero).
   - `tracking_status`: caller's `daily_tracking_status.status` for `as_of_date` (`Asia/Jakarta`), defaulting to `UNKNOWN` when unrecorded.
3. **Category Breakdown (`GET /dashboard/categories`):**
   - Aggregates `expense_transactions.amount` grouped by `category_id` (`CategoryExpenseTotal`), applying optional `[start_date, end_date]` filter and pagination (`page`, `page_size`) over the same canonical period ledger.
   - **Invariant documented & tested:** For an unfiltered period, `sum(dashboard/categories.total_amount) + sum(daily_expense_summaries.total_amount) == dashboard/summary.total_expense` (because `daily_expense_summaries` are aggregate daily totals without a category).
4. **Daily Trend Series (`GET /dashboard/trends`):**
   - Produces `TrendPoint(date, total_expense)` ordered by `date ASC` (with optional `[start_date, end_date]` filter and pagination) **only for confirmed daily observations**:
     - `COMPLETE` → `sum(detail expenses on date)`
     - `NO_SPENDING` → `0`
     - `DAILY_SUMMARY` → `summary.total_amount`
   - **`UNKNOWN` and `INCOMPLETE` dates are omitted** so unconfirmed days are never plotted or averaged as `Rp0`.

#### Deterministic Cross-Endpoint Reconciliation Against `contracts/fixtures/f1-02-core.json` (Verified)

| Fixture Subject | Expected `GET /dashboard/summary` | Expected `GET /dashboard/categories` | Expected `GET /dashboard/trends` | Cross-Check vs. Fixture |
|---|---|---|---|---|
| **User 1 (`10000000-...-0001`, Period `30000000-...-0001`)** | `opening_balance = 500,000`, `total_income = 1,000,000`, `total_expense = 135,000` (`83,000` detail + `52,000` summary), `available_balance = 1,365,000`; `budget_status`: Total `135,000/500,000 = 0.27`, Food `71,000/200,000 = 0.355`, Transport `configured=false, actual=12,000, utilization=null` | `Food: 71,000`, `Transport: 12,000` (`sum = 83,000`; `83,000 + 52,000 summaries = 135,000`) | **11 confirmed points:** `10-28: 10,000`, `10-29: 0`, `10-30: 5,000`, `10-31: 22,000`, `11-02: 15,000`, `11-04: 12,000`, `11-05: 18,000`, `11-06: 0`, `11-07: 30,000`, `11-08: 7,000`, `11-09: 16,000`. **Excludes:** `11-01 (INCOMPLETE)`, `11-03 (UNKNOWN)`, `11-10 (INCOMPLETE)` | Exact match to `forecasts[0].actual_expenses_to_date (135000)`, `forecasts[0].current_available_balance (1365000)`, and `budget_status_examples[0..1]` |
| **User 2 (`10000000-...-0002`, Period `30000000-...-0002`)** | `opening_balance = 250,000`, `total_income = 0`, `total_expense = 8,000`, `available_balance = 242,000` | `Food: 8,000` (`sum = 8,000`) | **1 confirmed point:** `11-04: 8,000` | Exact match to `forecasts[1]` |

---

### 4.5 Exact OpenAPI Endpoint Count & Verified Error Code Matrix

#### Verified OpenAPI Operation Breakdown (`contracts/openapi.json` — Total = `67` Operations)

| Classification | OpenAPI Tags & Exact Endpoints | Count |
|---|---|---:|
| **Already Implemented in `PH-01`** | `Identity`: `GET /me` | **1** |
| **New Core `PH-02` (`F2-01`–`F2-03`)** | `Profile and consent` (`4`: `GET/PUT /profile`, `GET/POST /consents`), `Periods and categories` (`9`: `GET/POST /periods`, `GET/PUT/DELETE /periods/{id}`, `GET/POST /categories`, `PUT/DELETE /categories/{id}`), `Transactions` (`15`: `GET/POST /incomes`, `GET/PUT/DELETE /incomes/{id}`, `GET/POST /expenses`, `GET/PUT/DELETE /expenses/{id}`, `GET/POST /transaction-templates`, `GET /transaction-templates/suggestions`, `PATCH/DELETE /transaction-templates/{id}`), `Budgets` (`4`: `GET/POST /budgets`, `PUT/DELETE /budgets/{id}`), `Dashboard` (`3`: `GET /dashboard/summary`, `/categories`, `/trends`) | **35** |
| **Conditional `F3-01` (`P11-D01` Opt A)** | `Tracking` (`3`: `GET/PUT /tracking/days/{date}`, `POST /tracking/days/{date}/summary`) | **3** |
| **Out of Scope (`PH-03`, `PH-04`, `PH-05`)** | `Insights` (`3`), `Forecasts` (`4`), `Learning` (`5`), `Admin` (`16`) | **28** |
| **TOTAL IN `contracts/openapi.json`** | `1 + 35 + 3 + 28` | **67** |

#### Verified Error Code & Database Exception Mapping (Cross-Checked Against `main.py` & Migrations `0001`–`0006`)

| HTTP Status | `ErrorEnvelope.error_code` | OpenAPI Response Ref | Verified Actual Source (FastAPI / PostgreSQL SQLSTATE / Migration `RAISE EXCEPTION`) |
|---:|---|---|---|
| `401` | `UNAUTHORIZED` | `Unauthorized` | `backend/app/main.py` + `JWTVerifier._unauthorized()`; DB `P0001: 'authentication required'` (`0003`/`0005`). |
| `403` | `FORBIDDEN` | `Forbidden` | `backend/app/main.py` `_HTTP_ERROR_MAP`; DB `42501` (`insufficient_privilege`), `P0001: 'trusted admin role required'` / `'authenticated admin required'` (`0003`), mutating system category (`user_id IS NULL`). |
| `404` | `PROFILE_NOT_FOUND` | *(Add in `P11-D02`)* | `backend/app/main.py` `profile_not_found_handler` + `ProfileNotFoundError` (`GET /me`, `GET /profile`). |
| `404` | `NOT_FOUND` | `NotFound` | `backend/app/main.py` `_HTTP_ERROR_MAP`; missing/non-owned resource IDs; DB `P0001: 'category not found'`, `'period ownership mismatch'`, `'category ownership mismatch'` (`0003`). |
| `409` | `CONFLICT` *(or specific sub-codes if `P11-D02` approves; default `CONFLICT`)* | `Conflict` | `backend/app/main.py` `_HTTP_ERROR_MAP`; DB `23505` (`unique_violation` on budgets/templates/tracking), `23P01` (`exclusion_violation` on `M-01` period overlap), `P0001: 'daily_summary_and_detail_conflict'`, `'detail_to_summary_requires_separate_archival_approval'`, `'daily_summary_requires_summary_record'`, `'tracking_status_has_financial_detail'` (`0003`/`0005`), and `'no_spending_and_detail_conflict'` (`M-03`). |
| `422` | `VALIDATION_ERROR` | `ValidationError` | `backend/app/main.py` `RequestValidationError`; Pydantic constraints (`amount >= 1`, `end_date >= start_date`, `transaction_date` within period bounds, `category.transaction_type` mismatch, inactive category, no period covering tracking date); DB `23514` (`check_violation`), `23503` (`foreign_key_violation`). |
| `502` / `500` | `UPSTREAM_UNAVAILABLE` / `INTERNAL_ERROR` | Safe generic `ErrorEnvelope` | Unexpected PostgREST network/5xx failure — **never** exposes raw SQL, stack traces, or PostgREST response bodies. |

*(Note: `contracts/openapi.json` `ErrorEnvelope.error_code` is a `string` without a closed enum, so keeping `UNAUTHORIZED`, `FORBIDDEN`, `PROFILE_NOT_FOUND`, `NOT_FOUND`, `CONFLICT`, and `VALIDATION_ERROR` is 100% schema-compatible and matches `backend/app/main.py`.)*

---

### 4.6 Proposed Forward-Only Database Migrations (Strict Precision & Rollback)

All migrations below are **new forward-only files** (`202611190001`–`0006` are **never edited**), gated by **separate explicit operational authorization `P11-O03`**, and **mandatory local verification `P11-O06`** (`supabase db reset` + pgTAP + `supabase db lint`). Remote `supabase db push` remains out of scope for Plan 011 unless separately authorized.

| Migration ID | Triggering Decision | Purpose & Exact Schema Change | Invariant Enforced | Test Plan (`pgTAP` + Concurrency) | Rollback Mitigation |
|---|---|---|---|---|---|
| **`M-01`** *(Recommended)* `202611230001_enforce_financial_period_non_overlap.sql` | Required for `PH-02B` DB-level non-overlap (`PRD FR-03`) | `create extension if not exists btree_gist with schema extensions;` + `set local search_path = public, extensions;` + `alter table public.financial_periods add constraint financial_periods_no_overlap exclude using gist (user_id with =, daterange(start_date, end_date, '[]') with &&);` *(advisory-lock trigger fallback if `btree_gist` unavailable)* | Zero overlapping date ranges per user on `INSERT` and `UPDATE` even under simultaneous concurrent requests; adjacent days and cross-user overlaps permitted; avoids `extension_in_public` lint warning. | pgTAP: overlapping insert/update throws `23P01`, touching end=start throws `23P01`, adjacent day succeeds, User B same dates succeeds; dual-connection concurrency test; `supabase db lint` clean. | Forward-only compensating migration `alter table public.financial_periods drop constraint if exists financial_periods_no_overlap;` (zero data loss). |
| **`M-02`** *(Conditional — NOT recommended initially)* `202611230002_add_budget_is_flexible.sql` | Only if `P11-D03` selects **Option A** | `alter table public.budgets add column is_flexible boolean not null default false;` + `check (not is_flexible or category_id is not null)` | Safe-to-Spend flexible budget flag restricted to explicit category-scoped budgets; prevents double counting with total budget; existing rows default `false`. | pgTAP: default `false`, category budget accepts `true`, total budget (`category_id IS NULL`) rejects `is_flexible = true` (`23514`), RLS unchanged. | Forward-only compensating migration dropping check constraint and column (zero impact on existing budget amounts). |
| **`M-03`** *(Conditional)* `202611230003_refine_daily_tracking_triggers.sql` | Only if `P11-D01` **Opt A** AND `P11-D04` **Opt A** | Forward-only `create or replace function` for: (1) `prevent_tracking_status_conflict()` (keep `NO_SPENDING` rejecting expenses & summaries; allow `INCOMPLETE`/`UNKNOWN` with partial expenses while rejecting summaries; ascending dual-date lock on `UPDATE` date changes); (2) `prevent_expense_summary_conflict()` (also reject direct expense `INSERT`/`UPDATE` on `NO_SPENDING` raising `'no_spending_and_detail_conflict'`; ascending dual-date lock on `UPDATE` date changes); (3) `prevent_summary_detail_conflict()` (ascending dual-date lock + guard orphan summary delete while status is `DAILY_SUMMARY`); (4) `create_daily_summary()` (atomically handle 0-expense `NO_SPENDING`/`COMPLETE` → `DAILY_SUMMARY` under `tracking_advisory_lock`). | Consistent `tracking_advisory_lock` coverage across all write/update/delete paths; deadlock-free dual-date locking; partial expenses allowed in `INCOMPLETE`; `NO_SPENDING` protected from silent expenses; zero orphan `DAILY_SUMMARY`; detail vs. `DAILY_SUMMARY` mutually exclusive. | pgTAP: all 50 existing tests pass + full state-transition tests (`NO_SPENDING → DAILY_SUMMARY`, `COMPLETE(0) → DAILY_SUMMARY`, partial expense → `INCOMPLETE`, expense on `NO_SPENDING` rejected, expense date-move onto `DAILY_SUMMARY`/`NO_SPENDING` rejected, orphan summary delete rejected) + dual-connection concurrency tests. | Forward-only compensating migration restoring exact `0003`/`0005` function definitions (no table schema change). |
| **`M-04`** *(Conditional)* `202611230004_seed_default_system_categories.sql` | Only if `P11-D07` selects **Option A** | Idempotent `insert into public.categories (id, user_id, name, transaction_type, is_active)` with fixed deterministic UUIDs and `user_id = null` (`on conflict (id) do nothing`) for starter Indonesian student categories (`EXPENSE`: Makanan & Minuman, Transportasi, Kebutuhan Kuliah/Sekolah, Hiburan, Lainnya; `INCOME`: Uang Saku, Bonus/Beasiswa, Pemasukan Lain). | Every new user (local or remote) immediately sees read-only system categories without deploying synthetic `seed.sql` users/transactions. | pgTAP: `authenticated` can `SELECT` system categories, cannot `UPDATE`/`DELETE` them (`RLS`), `supabase db reset` idempotency verified. | Forward-only compensating migration setting `is_active = false` on seeded IDs (preserves FK integrity if referenced). |

---

### 4.7 CORS Policy (Explicit Least-Privilege)

- **Default posture: CORS disabled (`CORS_ORIGINS` unset/empty).**
  - Next.js calls FastAPI exclusively server-to-server via server-only `FASTAPI_BASE_URL` (`D-05`); browser CORS is **not required** for Next.js.
  - Flutter Android is a native mobile client and does not enforce browser CORS.
- **Conditional allowlist:** Add optional `cors_allowed_origins: list[str] = []` in `backend/app/core/config.py`. Mount FastAPI `CORSMiddleware` **only when `cors_allowed_origins` is non-empty**, rejecting `"*"` wildcard origins, setting `allow_credentials=False` (Bearer tokens only, never cookies), and restricting methods/headers explicitly to `["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"]` and `["Authorization", "Content-Type"]`.

---

### 4.8 Local Synthetic Integration Testing (Zero Remote Supabase Access)

All automated integration tests run **100% locally with synthetic identities and data**, never contacting remote `zustwhsvmpxkqkzwmhva.supabase.co`:

1. **Tier 1 — Fast Deterministic Local Suite (Zero Docker Required; Mandatory on Every Checkpoint):**
   - Uses synthetic ephemeral RSA keypair + mocked JWKS endpoint (`JWTVerifier`) and a stateful synthetic PostgREST HTTPX mock transport implementing caller-`sub` filtering, composite ownership, unique/exclusion constraints, and trigger error codes (`23P01`, `23505`, `daily_summary_and_detail_conflict`, etc.).
   - Reconciles FastAPI responses deterministically against `contracts/fixtures/f1-02-core.json` (User 1, User 2, Admin).
2. **Tier 2 — Full Local PostgreSQL + PostgREST + RLS Suite (Requires `P11-O06` Local Docker/Supabase):**
   - Runs local Supabase (`supabase start` → `http://127.0.0.1:55421` per `supabase/config.toml` line 5) reset cleanly with synthetic `supabase/seed.sql` (`ayu@example.invalid`, `bima@example.invalid`, `admin@example.invalid` — zero real credentials).
   - Executes pgTAP RLS, trigger, RPC, and concurrency tests via `supabase test db`.
   - Note: `backend/app/core/config.py` lines 83–87 **already allow** `POSTGREST_URL=http://127.0.0.1:55421/rest/v1` for local loopback testing while keeping `SUPABASE_URL` validated; FastAPI integration tests can pair local `POSTGREST_URL` with local synthetic JWTs signed by the test JWKS fixture (or local GoTrue) **without ever issuing a network call to remote Supabase**.

---

## 5. Implementation Work Packages & Mandatory Execution Checkpoints

Official execution order is strictly sequential:
**`PH-02A` → `[CP-01]` → `PH-02B` → `PH-02C` → `PH-02D` → `[CP-02]` → `PH-02E` → `[CP-03]` → `PH-02F` → `[CP-04]` → `PH-02G` → `[CP-05]` → `PH-02H`**.

> **Checkpoint Governance Rule:** Reaching or passing any checkpoint (`CP-01`–`CP-05`) **requires** recorded command output, exit codes, and scope/security audit before starting the next work package. **No checkpoint grants Git staging, commit, push, or remote deployment authorization.**

---

### `PH-02A` — Baseline Readiness, Contract Sync & FastAPI Data Gateway Foundation

- **Objective:** Apply owner-approved OpenAPI/DB alignments and extend FastAPI's request-scoped PostgREST gateway for full CRUD + RPC operations and safe error mapping.
- **Expected files:**
  - Modify: `backend/app/core/postgrest.py` (request-scoped `post`, `patch`, `put`, `delete`, `rpc`, `Prefer` headers, `Content-Range` count parsing, PostgREST error parser), `backend/app/core/config.py` (optional strict `CORS_ALLOWED_ORIGINS`, default empty), `backend/app/main.py` (domain exception handlers + conditional explicit-allowlist CORS)
  - Create: `backend/app/core/errors.py`, `backend/app/schemas/pagination.py`
  - Modify (conditional `P11-D02`/`P11-D03`): `contracts/openapi.json`
  - Create (conditional ONLY on `P11-O03` + relevant `P11-D*`): `M-01` (and optional `M-02`–`M-04`) under `supabase/migrations/` + pgTAP tests under `supabase/tests/`
  - Tests: `backend/tests/unit/test_postgrest_client.py`, `backend/tests/unit/test_error_mapping.py`, `backend/tests/unit/test_config.py`
- **Dependencies:** Plan 011 approval; recommended pre-PH-02 Git checkpoint (`P11-O01`); `P11-D02`, `P11-D03`, `P11-D04`, `P11-D07`; separate `P11-O03` & `P11-O06` for any migration.
- **Acceptance criteria:**
  1. `PostgRESTClient` supports `get`/`post`/`patch`/`put`/`delete`/`rpc` with request-scoped caller JWT + publishable key only (zero shared mutable headers, zero service-role key).
  2. All verified DB SQLSTATEs (`23505`, `23503`, `23514`, `23P01`, `42501`, `P0001`) map deterministically to safe `ErrorEnvelope` responses without leaking SQL/internals.
  3. CORS remains disabled when `CORS_ALLOWED_ORIGINS` is unset and rejects `*` when configured.

> **CHECKPOINT `CP-01` (After `PH-02A`):**
> - **Required evidence:** `python -m json.tool contracts\openapi.json > $null` (exit `0`), `$env:PYTHONPATH="backend"; python -m pytest backend\tests -q` (exit `0`), plus local `supabase db reset` + pgTAP + `supabase db lint` (exit `0`) if any migration (`M-01`–`M-04`) was created under `P11-O03`/`P11-O06`.
> - **Audit gate:** Confirm `202611190001`–`0006` unmodified, zero service-role key references, zero Git writes.

---

### `PH-02B` — Backend Profile, Consent, Financial Periods & Categories (`F2-01` API)

- **Objective:** Implement `GET/PUT /profile` (upsert), `GET/POST /consents`, `GET/POST/PUT/DELETE /periods` (service + DB non-overlap), and `GET/POST/PUT/DELETE /categories`.
- **Expected files:**
  - Create: `backend/app/schemas/{profile,periods,categories}.py`, `backend/app/repositories/{consents,periods,categories}.py`, `backend/app/services/{profile,periods,categories}.py`, `backend/app/api/v1/{profile,consents,periods,categories}.py`
  - Modify: `backend/app/repositories/profiles.py` (add upsert), `backend/app/main.py` (include routers)
  - Tests: `backend/tests/integration/{test_profile_consents,test_periods,test_categories}.py` (including concurrent period-overlap tests)
- **Dependencies:** `CP-01` passed; `P11-D08` (under-18 consent rules).
- **Acceptance criteria:**
  1. `PUT /api/v1/profile` upserts caller's profile (`id = verified sub`); `GET /api/v1/me` and `GET /api/v1/profile` return `200` once created and `404 PROFILE_NOT_FOUND` before creation.
  2. `POST /api/v1/consents` enforces `P11-D08` consent metadata; `GET /api/v1/consents` returns caller-owned paginated records.
  3. `POST/PUT /api/v1/periods` enforces `end_date >= start_date`, service overlap check + DB `23P01` mapping (`409`), and passes concurrent-request overlap tests.
  4. `GET/POST/PUT/DELETE /api/v1/categories` exposes active system + caller categories, rejects modifying system/foreign categories (`403`/`404`), and soft-deactivates via `is_active = false`.

---

### `PH-02C` — Backend Income, Expense, Quick Add & Transaction Templates (`F2-02` API)

- **Objective:** Implement income/expense CRUD, Quick Expense Input (`POST /api/v1/expenses`), and confirmed-only Transaction Memory (`transaction-templates` + `/suggestions`).
- **Expected files:**
  - Create: `backend/app/schemas/{transactions,templates}.py`, `backend/app/repositories/{transactions,templates}.py`, `backend/app/services/{transactions,templates}.py`, `backend/app/api/v1/{incomes,expenses,templates}.py`
  - Modify: `backend/app/main.py`
  - Tests: `backend/tests/integration/{test_incomes,test_expenses,test_templates}.py`
- **Dependencies:** `PH-02B`.
- **Acceptance criteria:**
  1. Incomes enforce `amount >= 1` (`int`), active `INCOME` category, owned `period_id`, and `transaction_date` within `[period.start_date, period.end_date]`.
  2. Expenses enforce `amount >= 1` (`int`), active `EXPENSE` category, owned `period_id`, `transaction_date` within period bounds, `description` ↔ DB `note` mapping, `entry_mode` (default `QUICK_ADD`), `409 CONFLICT` on `DAILY_SUMMARY`/`NO_SPENDING` conflict, and return `201 ExpenseCreated`.
  3. Template endpoints **never** create expenses; passing an owned `template_id` on confirmed `POST /api/v1/expenses` increments `use_count` and sets `last_used_at = now()`.
  4. `GET /api/v1/transaction-templates/suggestions` sorts by `use_count DESC, last_used_at DESC`; `normalized_name = name.strip().lower()` prevents duplicates (`409`).

---

### `PH-02D` — Backend Budgets, Reusable Dashboard Aggregator & Conditional Daily Summary (`F2-03` / Conditional `F3-01` API)

- **Objective:** Implement budgets, the single reusable `financial_aggregator.py`, dashboard endpoints (`/summary`, `/categories`, `/trends`), backend-only Safe-to-Spend policy (`P11-D03`), and—if `P11-D01` Option A—daily tracking & daily summary endpoints.
- **Expected files:**
  - Create: `backend/app/services/financial_aggregator.py`, `backend/app/schemas/{budgets,dashboard}.py`, `backend/app/repositories/{budgets,tracking,dashboard}.py`, `backend/app/services/{budgets,dashboard}.py`, `backend/app/api/v1/{budgets,dashboard}.py`
  - Conditional (`P11-D01` Option A): `backend/app/schemas/tracking.py`, `backend/app/services/tracking.py`, `backend/app/api/v1/tracking.py`
  - Modify: `backend/app/main.py`
  - Tests: `backend/tests/unit/test_financial_aggregator.py`, `backend/tests/integration/{test_budgets,test_dashboard,test_fixture_reconciliation}.py`, and conditional `test_tracking_daily_summary.py` (including transition & concurrency tests)
- **Dependencies:** `PH-02C`; `P11-D01`, `P11-D03`, `P11-D04`.
- **Acceptance criteria:**
  1. `financial_aggregator.py` is the single source of truth for `/dashboard/summary`, `/dashboard/categories`, `/dashboard/trends`, and budget utilization; fails closed (`409`) on any summary/detail date conflict.
  2. Cross-endpoint reconciliation tests match `contracts/fixtures/f1-02-core.json` User 1 (`135,000` expense, `1,365,000` balance, `83,000` categorized + `52,000` summaries, `0.355` Food utilization, `11` confirmed trend points excluding `UNKNOWN`/`INCOMPLETE`) and User 2 (`8,000` expense, `242,000` balance) exactly.
  3. Safe-to-Spend follows `P11-D03` strictly in backend only (Option B default: explicitly unavailable; Option A: exact floor formula from flexible category budgets only).
  4. *(If `P11-D01` Option A)* `PUT /tracking/days/{date}` and `POST /tracking/days/{date}/summary` invoke DB RPCs under caller JWT, enforce the full Section 4.2 state matrix, and pass transition & concurrency tests.

> **CHECKPOINT `CP-02` (After `PH-02D` — Backend Complete):**
> - **Required evidence:** `$env:PYTHONPATH="backend"; python -m pytest backend\tests -q` (exit `0`, all 35 or 38 new endpoints + concurrency + `f1-02-core.json` reconciliation + user A/B isolation + admin-denial tests passing); post-edit local Uvicorn smoke probe (exit `0`).
> - **Audit gate:** Verify zero service-role key, zero raw SQL leaks in `ErrorEnvelope`, zero `PH-03`/`PH-04` engine creep, zero Git writes.

---

### `PH-02E` — Next.js Styling Foundation (`D-04`) & Generalized Server-Only API Client

- **Objective:** Resolve Next.js styling (`P11-D06` / `D-04`) and generalize `frontend/lib/api/` into a full typed server-only FastAPI client (`GET`/`POST`/`PUT`/`PATCH`/`DELETE`, `cache: "no-store"`, verified same-request token snapshot).
- **Expected files:**
  - Conditional (`P11-D06` install + `P11-O04`): `frontend/package.json`, `frontend/package-lock.json`, `frontend/postcss.config.mjs`, `frontend/app/globals.css`, `frontend/components/ui/*`
  - Modify: `frontend/lib/api/client.ts`, `frontend/lib/api/server.ts`
  - Create: `frontend/schemas/financial.ts`, `frontend/lib/format/rupiah.ts`
  - Tests: `frontend/tests/fastapi-client.test.mjs`, `frontend/tests/rupiah-format.test.mjs`
- **Dependencies:** `CP-02` passed; `P11-D06` (+ `P11-O04` if installing Tailwind CSS v4 / shadcn/ui).
- **Acceptance criteria:**
  1. Every authenticated FastAPI request forwards the identical verified access-token snapshot with `cache: "no-store"`, isolates concurrent callers (including failed requests), and keeps `FASTAPI_BASE_URL` server-only.
  2. Locked SAKUVA HEX tokens (`#143D35`, `#64D8A3`, `#F2B95E`, `#172B27`) are preserved.

> **CHECKPOINT `CP-03` (After `PH-02E`):**
> - **Required evidence:** `Set-Location frontend; npm test; npm run typecheck; npm run lint; npm run build` (all 4 commands exit `0`).
> - **Audit gate:** Confirm `web/` untouched, zero browser token exposure, lockfile diff strictly scoped if `P11-O04` authorized (or zero lockfile diff if deferred), zero Git writes.

---

### `PH-02F` — Next.js User Portal Core Financial UI (`F2-01`–`F2-03` + Conditional `F3-01` Web)

- **Objective:** Deliver responsive Next.js user portal screens for onboarding/profile/consent, periods/categories, income/expense tracking + Quick Add + template chips, budgets, financial dashboard, and (if `P11-D01` Option A) daily check-in/summary.
- **Expected files:**
  - Modify: `frontend/components/app-shell.tsx`, `frontend/app/(user)/page.tsx`
  - Create under `frontend/app/(user)/`: `onboarding/`, `transactions/`, `budgets/`, `settings/`, and conditional `tracking/` (`page.tsx` + `actions.ts`)
  - Tests: `frontend/tests/financial-actions.test.mjs`, `frontend/tests/dashboard-view.test.mjs`
- **Dependencies:** `CP-03` passed.
- **Acceptance criteria:**
  1. All user routes remain under fail-closed `app/(user)/layout.tsx` (`force-dynamic`); all mutations use verified Server Actions + `revalidatePath`.
  2. Clicking a transaction template prefills form inputs only and **never** auto-saves.
  3. Dashboard renders backend-computed values only (no duplicate Safe-to-Spend/balance math in client), clearly labels all figures as **actuals**, formats integer Rupiah (`Rp...`), uses supportive non-judgmental Indonesian copy, and preserves ≥44px touch targets.

> **CHECKPOINT `CP-04` (After `PH-02F` — Web Complete):**
> - **Required evidence:** `Set-Location frontend; npm test; npm run typecheck; npm run lint; npm run build` (all 4 commands exit `0`; all `(user)` routes rendered as `ƒ (Dynamic)`).
> - **Audit gate:** Confirm Admin portal isolation intact, zero browser-side direct FastAPI/PostgREST calls, zero Git writes.

---

### `PH-02G` — Flutter Android FastAPI Client & Core Financial Flows (`F2-01`–`F2-03` + Conditional `F3-01` Mobile)

- **Objective:** Add request-scoped Flutter FastAPI client and core Android financial screens using `ChangeNotifier`, `go_router`, and `SakuvaTheme` Material 3 tokens.
- **Expected files:**
  - Create: `lib/core/config/api_config.dart`, `lib/core/network/sakuva_api_client.dart`
  - Conditional (`P11-D05` `package:http` + `P11-O05`): `pubspec.yaml`, `pubspec.lock`
  - Modify: `lib/app/router.dart` (`ShellRoute` under `/app/*`, preserving `SessionController` as sole auth owner)
  - Create under `lib/features/`: `profile/`, `periods/`, `categories/`, `transactions/` (Quick Add + template chips + history), `budgets/`, `dashboard/`, and conditional `tracking/`
  - Tests under `test/`: `api_config_test.dart`, `sakuva_api_client_test.dart`, `dashboard_controller_test.dart`, `quick_add_page_test.dart`, `budgets_page_test.dart`, `router_test.dart`
- **Dependencies:** `CP-02` passed (sequential after `CP-04` per official order); `P11-D05` (+ `P11-O05` if adding `package:http`).
- **Acceptance criteria:**
  1. `SakuvaApiClient` reads `SessionController.validAccessToken` per request, refuses missing/expired tokens, holds zero global mutable headers, and never queries domain tables directly via PostgREST.
  2. Quick Add requires only nominal (>0 integer Rupiah) and category (today default, optional note); template chips prefill only and require explicit user confirm.
  3. Dashboard renders backend-computed values only (no client-side Safe-to-Spend math), distinguishes actuals clearly, reuses `SakuvaTheme` tokens, and meets ≥44dp touch targets.

> **CHECKPOINT `CP-05` (After `PH-02G` — Mobile Complete):**
> - **Required evidence:** `dart format --output=none --set-exit-if-changed lib test`, `flutter analyze`, `flutter test` (all exit `0`), plus optional `flutter build apk --debug`.
> - **Audit gate:** Confirm `SessionController` remains sole auth state owner, HTTPS enforced in production, zero secrets in `--dart-define` defaults/tests, zero Git writes.

---

### `PH-02H` — Cross-Stack Integration Verification, Security Audit & PH-02 Closeout

- **Objective:** Execute full end-to-end journey & fixture reconciliation across FastAPI, Next.js, and Flutter, verify security/privacy boundaries, and close out `docs/DEVELOPMENT_ROADMAP.md` and Plan 011.
- **Expected files:**
  - Create: `backend/tests/integration/test_ph02_core_journey.py`
  - Modify (only after all mandatory checks exit `0`): `docs/DEVELOPMENT_ROADMAP.md`, `plans/011-ph02-core-financial-management.md`
- **Dependencies:** `CP-01` through `CP-05` passed; optional `P11-O06` (local Supabase) and `P11-O07` (PH-02 Git checkpoint).
- **Acceptance criteria:**
  1. Complete journey (`PUT /profile` → `POST /consents` → `POST /periods` → `POST /incomes` → `POST /budgets` → `POST /expenses` + template confirm → `GET /dashboard/summary`/`/categories`/`/trends`, plus daily summary conflict check if `P11-D01` Opt A) passes deterministically and reconciles with `f1-02-core.json`.
  2. User A vs B isolation and admin-denied-financial-detail tests pass.
  3. All mandatory local suites re-run clean after final edits (`contracts` JSON, `pytest`, Uvicorn probe, `frontend/` `test`/`typecheck`/`lint`/`build`, Flutter `format`/`analyze`/`test`, and local `supabase db reset` + pgTAP if any migration was added).
  4. Roadmap and Plan 011 closeout accurately record commands, exit codes, counts, deviations, and limitations.

---

## 6. Roadmap Synchronization Proposal (`P11-D01` Impact — Proposal Only)

> **Governance Note:** `docs/DEVELOPMENT_ROADMAP.md` is **NOT modified** during Plan 011 Revision 2. The adjustments below are proposed for execution **only during `PH-02H` closeout if and only if the project owner approves `P11-D01` Option A**.

| Roadmap Area | If `P11-D01` Option A Approved (Pull `F3-01` into `PH-02`) | If `P11-D01` Option B Approved (Strict Existing Roadmap) |
|---|---|---|
| **`PH-02` Section 3** | Update implementation tasks to `F2-01`, `F2-02`, `F2-03`, and `F3-01` (preserving stable ID `F3-01` per Roadmap §4); note Daily Tracking & Daily Summary pulled forward so `GET /dashboard/summary` uses live daily-completeness data. | Unchanged (`F2-01`–`F2-03` only). |
| **`PH-03` Section 3** | Retitled/scoped to **Behavior insights (`F3-02` — Ritme Saku)**; depends on completed `PH-02` (`F2-03`, `F3-01`). Reduces `PH-03` delivery risk with zero broken dependencies. | Unchanged (`F3-01` + `F3-02`). |
| **`PH-04` Section 3 & Tracker** | Dependencies (`F3-01`, `F3-02`) remain **100% consistent and valid** (`F3-01` already satisfied by `PH-02`, `F3-02` satisfied by `PH-03`). | Unchanged. |
| **`PH-05` & `PH-06`** | Unaffected; all dependency IDs remain intact. | Unaffected. |

---

## 7. Security, Privacy & Financial Invariants

1. **Ownership & Auth:** `user_id` / `profiles.id` derived exclusively from verified JWT `sub`; client-supplied ownership IDs ignored/rejected.
2. **Caller-Scoped PostgREST + RLS:** Every FastAPI query uses request-scoped `PostgRESTClient` with `apikey: <publishable_key>` and `Authorization: Bearer <caller_jwt>`; `SUPABASE_SECRET_KEY` strictly prohibited.
3. **Admin Privacy:** `app_metadata.role = 'admin'` has zero access to personal financial tables or PH-02 user endpoints.
4. **Transport & CORS:** Production URLs strictly HTTPS; Next.js keeps `FASTAPI_BASE_URL` server-only; FastAPI CORS disabled by default and allowlist-only when explicitly enabled.
5. **Under-18 Consent & Minimization:** Minimal profile fields (`display_name`, `education_level`, `age_group`) + versioned consent records (`P11-D08`) before real-user pilots.
6. **Zero Secret Exposure:** Never commit, log, or print `.env`, `supabase/.temp/`, tokens, passwords, or real personal data.
7. **Financial Integrity:** Integer Rupiah (`BIGINT`), DB-enforced non-overlapping periods (`M-01`), no auto-save templates, zero double-counting detail vs. `DAILY_SUMMARY`, strict `NO_SPENDING` protection, zero division-by-zero on absent budgets, and backend-only Safe-to-Spend.

---

## 8. Execution Order & Four-Layer Authorization Model

```text
[Gate 1: Explicit Plan Approval & Implementation Authorization — Plan 011 Revision 2]
[Gate 2: Relevant Owner Design Decisions — P11-D01 .. P11-D08]
[Gate 3 (Recommended First): Separate Operational Authorization P11-O01 — PH-01 Git Checkpoint]
                                       │
                                       ▼
      PH-02A ──► [CP-01] ──► PH-02B ──► PH-02C ──► PH-02D ──► [CP-02]
                                                                 │
      PH-02H ◄── [CP-05] ◄── PH-02G ◄── [CP-04] ◄── PH-02F ◄── [CP-03] ◄── PH-02E
```

Per `AGENTS.md` §16 and `plans/001-plan-approval-governance.md`, **Plan Approval**, **Implementation Authorization**, **Owner Design Decisions (`P11-D*`)**, and **Separate Explicit Operational Authorizations (`P11-O*`)** are strictly separate gates. Approving a design decision never implies operational permission.

---

## 9. Risk Register & Unresolved Technical Risks

| Risk | Severity | Status | Mitigation |
|---|---|---|---|
| **Uncommitted PH-01 baseline mixed with PH-02 (`TD-01`)** | High | Open (`P11-O01`) | Execute separate PH-01 Git checkpoint before `PH-02A`. |
| **Live Supabase JWT algorithm mismatch (`TD-02`, `P11-O02`)** | High | Resolved (`P11-O02` verified `2026-11-23`) | Read-only public JWKS GET returned `HTTP 200` with `1` `EC` `P-256` `ES256` signing key; aligned `Settings.allowed_jwt_algorithms` from `("RS256",)` to `("ES256", "RS256")` and added `ES256` + mismatch + `HS256` rejection unit tests. |
| **Concurrent overlapping financial periods** | High | Mitigated by `M-01` (pending `P11-O03`) | Separate service check + DB `EXCLUDE USING gist` (`23P01`) + concurrency tests. |
| **Direct expense insert onto `NO_SPENDING` date (`0003` gap)** | High | Open (`M-03` pending `P11-O03`) | Harden `prevent_expense_summary_conflict()` in forward-only `M-03` + validate in FastAPI `POST /expenses`. |
| **Summary/detail double counting on Dashboard** | High | Mitigated by `financial_aggregator.py` | Single reusable aggregator with fail-closed source conflict gate + `f1-02-core.json` reconciliation tests. |
| **Safe-to-Spend vs. uncategorized `DAILY_SUMMARY` ambiguity** | Medium | Open (`P11-D03`) | Recommend `P11-D03` Option B (explicitly unavailable) until flexible-budget scope & summary interaction are approved. |
| **Local/remote schema drift if `M-01`–`M-04` are added** | Medium | Open (`P11-O03`/`O06`) | Test every new migration via local `supabase db reset` + pgTAP; track unpushed local migrations clearly until separate remote push authorization. |
| **`btree_gist` extension availability in target Postgres** | Low | Open until `P11-O06` | Verify on local Supabase Postgres 15 (`supabase db reset`); advisory-lock trigger fallback defined in Section 4.1. |
| **Template auto-save regression** | Medium | Mitigated in `PH-02F`/`PH-02G` | Templates only prefill UI fields; tested in Next.js action tests and Flutter widget tests. |
| **Android hardware / Windows Developer Mode limits (`TD-09`)** | Low | Environment limit | Automated `flutter analyze` + `flutter test` + optional debug APK build; record physical device UAT as unrun. |

---

## 10. Owner Design Decisions & Required Operational Authorizations

Owner design decisions `P11-D01` through `P11-D08` were recorded explicitly by the project owner on `2026-11-23 20:42 +07:00`. **Plan 011 Revision 2 implementation authorization (`PH-02A`–`PH-02H`) was explicitly GRANTED on `2026-11-23 20:54:51 +07:00`, `P11-O01`, `P11-O02`, `P11-O03`, `P11-O04`, and `P11-O06` are `COMPLETED`, and operational authorizations `P11-O05` and `P11-O07` remain strictly `NOT_AUTHORIZED`.**

### A. Owner Design Decisions (Design Choices Only — Never Operational Authorization)

> **Governance Rule:** Design decisions recorded below lock the architectural direction for Plan 011 Revision 2 only. They **do not** authorize implementation of Plan 011 (`Status: PENDING_APPROVAL`) and **never** grant operational authorization for Git, dependency installation, Docker/Supabase execution, database migrations, remote database actions, or deployment.

| Decision ID | Area | Owner Decision & Notes (Recorded `2026-11-23 20:42 +07:00`) | Operational Gates Still Required (`NOT_AUTHORIZED`) | Status |
|---|---|---|---|---|
| **P11-D01** | **Daily Summary Scope (`PH-02` vs `PH-03`)** | **Option A:** Pull `F3-01` Daily Tracking & Daily Summary API + minimal UI into `PH-02` (`PH-02D`/`PH-02F`/`PH-02G`), keeping Behavior Engine (`F3-02`) in `PH-03` and Forecast Engine (`F4-01`/`F4-02`) in `PH-04`. **Mandatory sync note:** `docs/DEVELOPMENT_ROADMAP.md` (`F3-01` placement and `PH-02`/`PH-03` task alignment) **must be synchronized per Section 6** during authorized `PH-02H` closeout (roadmap remains unmodified prior to implementation approval). | Plan 011 implementation approval | `APPROVED — Option A` |
| **P11-D02** | **OpenAPI Contract Sync (`contracts/openapi.json`)** | **Approved:** Targeted additive OpenAPI sync in `PH-02A` (`404 PROFILE_NOT_FOUND` on `GET /me` & `GET /profile`, explicit upsert semantics on `PUT /profile`, `409 Conflict` on `POST/PUT /expenses`, `POST/PUT /periods`, and `POST /budgets`, typed `ExpenseCreated.category`, budget `id` on `ConfiguredBudgetStatus`, and hard-delete semantics on `DELETE /transaction-templates/{id}`). | Plan 011 implementation approval | `APPROVED` |
| **P11-D03** | **Flexible Budgets & Safe-to-Spend (`FR-17`)** | **Option B:** Keep `public.budgets` & OpenAPI aligned with F1-02 (`M-02` not created); render Safe-to-Spend explicitly as *"Belum tersedia — anggaran fleksibel belum dikonfigurasi"* across Web and Flutter until flexible-budget scope & `DAILY_SUMMARY` interaction are finalized in a future plan. | Plan 011 implementation approval *(no `M-02` migration needed)* | `APPROVED — Option B` |
| **P11-D04** | **Daily Tracking Triggers & Lock Hardening (`M-03`)** | **Option A:** Add forward-only migration `M-03` allowing partial expenses under `INCOMPLETE`/`UNKNOWN`, blocking direct expenses on `NO_SPENDING`, fixing `create_daily_summary` ordering from 0-expense `NO_SPENDING`/`COMPLETE`, enforcing ascending dual-date `tracking_advisory_lock` on `UPDATE`, guarding orphan summary delete, and verifying all transitions + concurrency via pgTAP/FastAPI state-transition tests. | Plan 011 implementation approval + separate **`P11-O03`** (migration creation) + **`P11-O06`** (local Docker/Supabase reset & pgTAP) | `APPROVED — Option A` |
| **P11-D05** | **Flutter HTTP Transport & API URL Policy** | **Use `package:http`:** Add `package:http` directly to `pubspec.yaml` for `SakuvaApiClient` with per-request `validAccessToken` Bearer forwarding and HTTPS-only production `API_BASE_URL` default (no dev HTTP exception granted unless separately specified). | Plan 011 implementation approval + separate **`P11-O05`** (`flutter pub add http`) | `APPROVED — package:http` |
| **P11-D06** | **Next.js Styling (`D-04` Handoff)** | **Tailwind CSS v4 + shadcn/ui:** Adopt Tailwind CSS v4 + shadcn/ui in `PH-02E` to close the temporary `ARCHITECTURE §1` deviation while preserving exact SAKUVA HEX tokens (`#143D35`, `#64D8A3`, `#F2B95E`, `#172B27`). | Plan 011 implementation approval + separate **`P11-O04`** (Next.js npm dependency install) | `APPROVED — Tailwind CSS v4 + shadcn/ui` |
| **P11-D07** | **Default System Categories (`M-04`)** | **Option A:** Add idempotent forward-only migration `M-04` inserting starter Indonesian student system categories (`user_id IS NULL`). | Plan 011 implementation approval + separate **`P11-O03`** (migration creation) + **`P11-O06`** (local Docker/Supabase reset & pgTAP) | `APPROVED — Option A` |
| **P11-D08** | **Under-18 Consent Policy (`F2-01` / `FR-02`)** | **Fail-closed consent with mandatory pre-pilot condition:** Enforce fail-closed onboarding consent (`privacy_notice` mandatory for all users + `guardian_acknowledgement` / under-18 gate for `age_group = "17-18"` / minors, initial `policy_version = "1.0"`). **Condition:** Under-18 policy and consent flow **must be validated institutionally and legally prior to any real-user pilot** (per `docs/TDD.md` §10 & `AGENTS.md` §9). | Plan 011 implementation approval + institutional/legal validation before real-user pilot | `APPROVED WITH CONDITIONS` |

### B. Separate Explicit Operational Authorizations

| Auth ID | Operation | Scope & Boundary | Status |
|---|---|---|---|
| **P11-O01** | **Pre-PH-02 Git Checkpoint (`D-12`)** | Explicitly staged and committed the verified `114`-file `PH-01` baseline on `feature/f1-03-database-foundation` (`72a85371776b2bd5aa55210ce303016f0c560772`, `chore: checkpoint completed PH-01 baseline`); excluded `batch-report.yaml`, `plans/002`, and `plans/011`; zero `git push`. | `COMPLETED` |
| **P11-O02** | **Public JWKS Read-Only Check (`D-06`)** | Explicitly authorized `2026-11-23`; read-only HTTP GET to `https://zustwhsvmpxkqkzwmhva.supabase.co/auth/v1/.well-known/jwks.json` returned `HTTP 200`, `application/json`, `top_level_keys: ["keys"]`, `key_count: 1`, metadata `{kty: "EC", alg: "ES256", crv: "P-256", use: "sig", has_kid: true}`. Aligned `Settings.allowed_jwt_algorithms` to `("ES256", "RS256")`; zero secret retrieval or remote modification. | `COMPLETED` |
| **P11-O03** | **Forward-Only Database Migrations (`M-01`, `M-03`, `M-04`)** | Explicitly authorized `2026-11-23 21:04 +07:00`; created `202611230001` (`M-01`), `202611230003` (`M-03`), `202611230004` (`M-04`), and `supabase/tests/ph02_migrations_test.sql` without modifying `202611190001`–`0006`; zero remote DB push. | `COMPLETED` |
| **P11-O04** | **Next.js Dependency Installation** | Explicitly authorized `2026-11-23`; installed minimal Tailwind CSS v4 + shadcn/ui packages in `frontend/` (`tailwindcss@4.3.5`, `@tailwindcss/postcss@4.3.5` devDependencies; `clsx@2.1.1`, `tailwind-merge@3.7.1`, `class-variance-authority@0.7.1`, `lucide-react@1.78.0` dependencies; `@radix-ui/react-slot` omitted; `0` vulnerabilities; lockfile synced). | `COMPLETED` |
| **P11-O05** | **Flutter Dependency Addition** | Run `flutter pub add http` in root workspace (required **only** if `P11-D05` selects `package:http`). *Binding `DEC-PH02H-01` Option B audit note:* `http: ^1.6.0` is historically present in `pubspec.yaml` and `pubspec.lock` since `PH-02G` Stage 1 without written `P11-O05` ratification; preserved transparently as an unratified historical discrepancy (not retroactively authorized; `pubspec.*` untouched; pending written owner ratification prior to `P11-O07`). | `NOT_AUTHORIZED` |
| **P11-O06** | **Local Docker/Supabase Reset & pgTAP** | Explicitly authorized `2026-11-23 21:04 +07:00`; verified local stack (`127.0.0.1:55422`), passed `supabase db reset` (`exit 0`), `supabase test db` (`70/70` pgTAP passed, `exit 0`), `supabase db lint --schema public` (`0` errors, `exit 0`), and dual-connection `M-01`/`M-03` concurrency tests (`exit 0`); zero remote DB access. | `COMPLETED` |
| **P11-O07** | **PH-02 Git Checkpoint** | Scoped Git staging/commit after `PH-02H` verification completes (no `git add .`, no `git push`). | `NOT_AUTHORIZED` |

---

## 11. Definition of Done

Plan 011 (`PH-02`) is `COMPLETED` only when all of the following are evidenced:

1. All approved work packages (`PH-02A`–`PH-02H`) and mandatory checkpoints (`CP-01`–`CP-05`) have passed with recorded command output, exit codes, and scope/security audits.
2. Core financial flows—profile/consent onboarding, DB-enforced non-overlapping periods, system/private categories, incomes, expenses, Quick Add, confirmed-only templates, budgets, single-aggregator dashboard (and daily check-in/summary if `P11-D01` Opt A)—work consistently across FastAPI, Next.js, and Flutter.
3. Cross-endpoint reconciliation matches `contracts/fixtures/f1-02-core.json` exactly; concurrency tests (period overlap + daily tracking), user A/B isolation tests, and admin-privacy tests pass.
4. All mandatory final suites exit `0` after the last edit (`contracts` JSON, `pytest`, local Uvicorn probe, `frontend/` `test`/`typecheck`/`lint`/`build`, Flutter `format`/`analyze`/`test`, and local `supabase db reset` + pgTAP if any migration was added).
5. `docs/DEVELOPMENT_ROADMAP.md` and `plans/011-ph02-core-financial-management.md` are updated with verified evidence, deviations, and limitations; zero unauthorized Git writes or remote database operations occurred.

---

## 12. Approval Record & Revision History

### Approval Record

- **Plan ID:** `011`
- **Revision:** `2`
- **Decision:** `APPROVED`
- **Status:** `COMPLETED` *(closeout synchronized `2026-11-30` with documented limitations: `PH-02A`/`CP-01`, `P11-O02`, `PH-02B`, `PH-02C`, `PH-02D`/`CP-02`, `P11-O04`/`PH-02E`/`CP-03`, `PH-02F`/`CP-04`, `PH-02G`/`CP-05` [separate CP-05 closeout report explicitly waived by Project Owner], `PH-02H` [accepted Row 4 local Uvicorn `401` probe `7/7 PASS`], `PH-02`, and `F3-01` `COMPLETED`; preserves `P11-O05` `NOT_AUTHORIZED` per `DEC-PH02H-01` Option B, `P11-O07` `NOT_AUTHORIZED`, `A02-02` `OPEN`, `REM-03 Tier 2` `NOT_AUTHORIZED`, `A06-01` `DEFERRED`, PH-02 Next.js observations `UNRESOLVED`, and `P11-D08` pre-pilot legal gate)*
- **Approver:** Project owner
- **Recorded:** `2026-11-23 20:54:51 +07:00`
- **Evidence:** “I explicitly APPROVE Plan 011 Revision 2 — PH-02 Core Financial Management as the implementation baseline for all stages PH-02A through PH-02H. Implementation authorization is GRANTED within the exact scope, technical decisions, constraints, and acceptance criteria of Plan 011 Revision 2.” / “Project Owner Decision: APPROVED — Plan 011 Revision 2. Implementation Authorization: GRANTED — PH-02A through PH-02H, subject to the operational gates above.”
- **Git Baseline Recorded:** Worktree `D:/Flutter/sakuva`, branch `feature/f1-03-database-foundation`, commit `72a85371776b2bd5aa55210ce303016f0c560772` (`chore: checkpoint completed PH-01 baseline`)
- **Implementation authorization:** `GRANTED — PH-02A through PH-02H` (bounded by Plan 011 Revision 2 and approved `P11-D01`–`P11-D08`)
- **Operational authorization:** `P11-O01 COMPLETED`; `P11-O02 GRANTED & COMPLETED` (`2026-11-23`: “The project owner explicitly approves P11-O02.”); `P11-O03 & P11-O06 GRANTED & COMPLETED` (`2026-11-23 21:04:27 +07:00`: “Project Owner Authorization: P11-O03 and P11-O06 — APPROVED.”); `P11-O04 GRANTED & COMPLETED` (`2026-11-23`: explicit owner approval for minimal Tailwind CSS v4 + shadcn/ui install in `frontend/`); `P11-O05` and `P11-O07` remain explicitly **`NOT_AUTHORIZED`**

### Revision History

| Revision | Date | Status | Summary |
|---:|---|---|---|
| 0 | 2026-11-23 | `PENDING_APPROVAL` | Initial PH-02 Core Financial Management Implementation Plan drafted from read-only inspection of BRD, PRD, TDD, Architecture, Roadmap, OpenAPI, fixtures, Supabase migrations `0001`–`0006`, and actual PH-01 codebases across FastAPI, Next.js, and Flutter. |
| 1 | 2026-11-23 | `PENDING_APPROVAL` | Technical-review revision: separated Financial Period service validation from DB-level `EXCLUDE USING gist` non-overlap integrity (`M-01`) with concurrent-request tests; added full 5×5 Daily Tracking state transition matrix, caught `0003` missing `NO_SPENDING` direct-expense guard, and defined forward-only `M-03` + concurrency tests; defined explicit backend-only Safe-to-Spend operational formula and recommended `P11-D03` Option B for initial PH-02; specified single reusable `financial_aggregator.py` with exact `f1-02-core.json` cross-endpoint reconciliation (`135,000` total = `83,000` categorized + `52,000` summaries, `1,365,000` balance, `11` confirmed trend points); added mandatory checkpoints `CP-01`–`CP-05` (non-Git-authorizing); verified exact `67`-operation OpenAPI breakdown (`1` existing + `35` core + `3` conditional + `28` deferred), exact DB exception/error-code matrix, structured migration proposals `M-01`–`M-04` with rollback mitigations, default-disabled explicit-allowlist CORS policy, two-tier zero-remote local integration test architecture, and Section 6 roadmap synchronization proposal without modifying `docs/DEVELOPMENT_ROADMAP.md`. |
| 2 | 2026-11-23 | `PENDING_APPROVAL` | Final-review precision revision: specified `btree_gist` installation in `extensions` schema with `set local search_path = public, extensions` to avoid `extension_in_public` lint warnings and ensure `gist_uuid_ops` resolution (`M-01`); documented four audited `tracking_advisory_lock` & trigger consistency gaps in `0003`/`0005` (`create_daily_summary` ordering conflict on 0-expense `NO_SPENDING`/`COMPLETE`, missing dual-date ascending lock on `UPDATE` date changes, `v_user_id` alignment, and orphan summary delete guard) consolidated into forward-only `M-03`; verified `GET /api/v1/budgets` (`BudgetListEnvelope` → `array<BudgetStatus>`) and `[start_date, end_date]` + pagination parameters on `/dashboard/categories` and `/dashboard/trends` against `contracts/openapi.json` so `financial_aggregator.py` is 100% consistent across all four read endpoints (plus flagging `id` on `ConfiguredBudgetStatus` in `P11-D02`); explicitly recorded all 8 recommended owner directions (`P11-D01`–`P11-D08`) strictly as recommendations (`REQUIRES_USER_DECISION`, never automatic approval) with all operational authorizations (`P11-O01`–`P11-O07`) remaining `NOT_AUTHORIZED`. |
| 2 (design record) | 2026-11-23 | `PENDING_APPROVAL` | Recorded explicit project owner design decisions (`P11-D01` Option A with Section 6 `F3-01` roadmap sync note, `P11-D02` Approved, `P11-D03` Option B, `P11-D04` Option A, `P11-D05` `package:http`, `P11-D06` Tailwind CSS v4 + shadcn/ui, `P11-D07` Option A, `P11-D08` Approved With Conditions for institutional/legal under-18 validation prior to real-user pilot). Overall Plan 011 status remains `PENDING_APPROVAL`; implementation authorization remains `Not granted`; all operational authorizations (`P11-O01`–`P11-O07`) remain `NOT_AUTHORIZED`. |
| 2 (PH-02A execution) | 2026-11-23 | `APPROVED` | Project owner explicitly approved Plan 011 Revision 2 and granted implementation authorization for `PH-02A`–`PH-02H` (subject to operational gates `P11-O02`–`P11-O07`). Implemented authorized `PH-02A` code & contract scope: `P11-D02` additive OpenAPI sync (`67` ops preserved, `P11-D03` Option B preserved), `errors.py`, `pagination.py`, extended request-scoped `PostgRESTClient` (`get`/`post`/`patch`/`put`/`delete`/`rpc`), explicit-allowlist opt-in CORS (`config.py`, `main.py`), and `35/35` passing pytest tests. Database migrations `M-01`, `M-03`, `M-04` and local `supabase db reset`/pgTAP remain deferred pending `P11-O03` & `P11-O06`. |
| 2 (P11-O03 & P11-O06 / CP-01) | 2026-11-23 | `APPROVED` | Project owner explicitly granted `P11-O03` & `P11-O06`. Created forward-only migrations `202611230001` (`M-01`), `202611230003` (`M-03`), `202611230004` (`M-04`), and `supabase/tests/ph02_migrations_test.sql` (`20` assertions) without touching `202611190001`–`0006`. Verified conclusively against local stack (`127.0.0.1:55422` only; zero remote access): `supabase db reset` (`exit 0`), `supabase test db` (`70/70` pgTAP passed, `exit 0`), `supabase db lint --schema public` (`0` errors, `exit 0`), and dual-connection `M-01`/`M-03` concurrency tests (`exit 0`). Marked **`PH-02A` and Checkpoint `CP-01` `COMPLETED`**. |
| 2 (P11-O02 & PH-02B) | 2026-11-23 | `APPROVED` | Project owner explicitly granted `P11-O02` and authorized proceeding to `PH-02B`. Verified public JWKS (`HTTP 200`, `1` `EC`/`P-256`/`ES256` key) and aligned `Settings.allowed_jwt_algorithms` to `("ES256", "RS256")` (with `ES256`, mismatch, and `HS256` rejection tests). Implemented all `13` `PH-02B` (`F2-01`) endpoints (`GET/PUT /profile`, `GET/POST /consents` + fail-closed `P11-D08` under-18 gate, `GET/POST/PUT/DELETE /periods` with service + `23P01` non-overlap, `GET/POST/PUT/DELETE /categories` with system protection & soft deactivation). Verified `48/48` pytest tests (`2.02s`, `0` warnings) and local Uvicorn `401` smoke probe. Marked **`P11-O02` and `PH-02B` `COMPLETED`**; stopped before `PH-02C`. |
| 2 (PH-02C) | 2026-11-23 | `APPROVED` | Implemented all `15` `PH-02C` (`F2-02`) backend endpoints using RED → GREEN → REFACTOR TDD (`GET/POST/GET/PUT/DELETE /incomes`, `GET/POST/GET/PUT/DELETE /expenses` including Quick Add default `QUICK_ADD` and `description` ↔ `note` mapping, `GET/POST/PATCH/DELETE /transaction-templates` + `/suggestions` sorted by `use_count DESC, last_used_at DESC`). Enforced strict positive integer Rupiah, active typed categories, owned period bounds, confirmed-only template usage (`use_count`/`last_used_at` updated only on confirmed `POST /expenses`), normalized-name deduplication (`409`), and `DAILY_SUMMARY`/`NO_SPENDING` conflict rejection (`409`). Verified `57/57` pytest tests (`3.39s`, `0` warnings), OpenAPI `15`-op compatibility (`67` total contract ops), `0` service-role key references, and local Uvicorn `401` smoke probe (`4` routes). Marked **`PH-02C` `COMPLETED`**; stopped before `PH-02D`. |
| 2 (PH-02D / CP-02) | 2026-11-23 | `APPROVED` | Implemented all `10` `PH-02D` (`F2-03` + `F3-01` per approved `P11-D01` Option A, `P11-D03` Option B, `P11-D04` Option A) backend endpoints using RED → GREEN → REFACTOR TDD: `GET/POST /budgets`, `PUT/DELETE /budgets/{budget_id}`, single reusable `financial_aggregator.py`, `GET /dashboard/summary`, `GET /dashboard/categories`, `GET /dashboard/trends`, `GET/PUT /tracking/days/{tracking_date}`, and `POST /tracking/days/{tracking_date}/summary`. Reconciled deterministically against `contracts/fixtures/f1-02-core.json` (User 1 `135,000` expense / `1,365,000` balance / `11` confirmed trend points; User 2 `8,000` / `242,000`), verified full 5×5 tracking transition matrix + `M-03` conflict/concurrency guards, `69/69` pytest tests (`4.64s`, `0` warnings), OpenAPI `39`-op live compatibility (`67` total contract ops, `0` PH-03/PH-04 creep), `0` service-role key references, and local `127.0.0.1` Uvicorn `401` smoke probe (`5` routes). Marked **`PH-02D` and Checkpoint `CP-02` `COMPLETED`**; stopped before `PH-02E`. |
| 2 (P11-O04 & PH-02E / CP-03) | 2026-11-24 | `APPROVED` | Project owner explicitly approved `P11-O04` and PH-02E Rev. 13 (`"build": "next build --webpack"`). Installed Tailwind CSS v4 (`tailwindcss@4.3.5`, `@tailwindcss/postcss@4.3.5`) and minimal shadcn/ui packages (`clsx@2.1.1`, `tailwind-merge@3.7.1`, `class-variance-authority@0.7.1`, `lucide-react@1.78.0`; `@radix-ui/react-slot` and `zod` omitted). Hand-authored `postcss.config.mjs`, `components.json`, `lib/utils.ts`, Tailwind CSS v4 `@theme inline` in `app/globals.css` preserving exact locked SAKUVA HEX tokens (`#143D35`, `#64D8A3`, `#F2B95E`, `#172B27`), and six UI primitives (`Button`, `Card`, `Input`, `Label`, `Badge`, `Alert`); implemented `schemas/financial.ts`, `lib/format/rupiah.ts`, and generalized server-only FastAPI client (`lib/api/client.ts`, `lib/api/server.ts`). Standardized `frontend/package.json` `"build"` to `"next build --webpack"` on Next.js `16.4.6` (recording unresolved Windows Turbopack `ChildProcessPool` failure and recurring Standard Sandbox `EPERM mkdir` observations). Verified `npm test` (`34/34`, exit `0`), `npm run typecheck` (exit `0`), `npm run lint` (exit `0`), and `npm run build` (`next build --webpack`, exit `0`, `3/3` static pages, dynamic `/` & `/admin`, `ƒ Proxy`). Marked **`P11-O04`, `PH-02E`, and Checkpoint `CP-03` `COMPLETED`**; stopped before `PH-02F`. |
| 2 (PH-02F / CP-04) | 2026-11-24 | `APPROVED` | Project owner explicitly authorized PH-02F Execution Plan Revision 3 in two stages: Stage 1 (`BypassSandbox: false`) and single-attempt Stage 2 production build (`BypassSandbox: true`, restored to `false`). Implemented the full Next.js User Portal (`24` new files, `4` modified files strictly inside `frontend/`, `0` new npm dependencies): fail-closed `P11-D08` consent gate (`GET /api/v1/profile` + bounded 5-page `GET /api/v1/consents` preserving backend `recorded_at DESC, id DESC` without `Date.parse()` re-sorting), independently authenticated two-tier Server Actions with zero-trust `FormData` parsing, upfront onboarding validation (`0` API mutations on validation failure, default-unchecked separated consents), pre-mutation under-18 `age_group` Settings guard with `/onboarding` recovery, confirmed-only template prefill, Safe-to-Spend `P11-D03` Option B placeholder, `F3-01` daily tracking/summary (`404`/`409` handling), actual-data dashboard charts, and `/admin`-isolated `AppShell` user navigation. Verified Stage 1 (`npm test` `54/54`, `typecheck`, `lint`, all exit `0`, reconciled `RECONCILED`) and Stage 2 single `npm run build` (`next build --webpack`, exit `0`, Next.js `16.4.6 (webpack)`, `3/3` static pages, all 6 user portal routes dynamic `ƒ`). Marked **`PH-02F` and Checkpoint `CP-04` `COMPLETED`**; `docs/DEVELOPMENT_ROADMAP.md` sync remains deferred to `PH-02H`; stopped before `PH-02G`. |
| 2 (PH-02G/CP-05, PH-02H & PH-02/F3-01 Closeout) | 2026-11-30 | `COMPLETED` | Executed authorized Compact Closeout synchronization (`2026-11-30`, separate `CP-05` closeout report explicitly waived by Project Owner): marked **`CP-05` (`PH-02G` Stage 2B-4 router integration) `COMPLETED`** (`lib/app/router.dart` wired to all implemented `/app/*` destinations including `/app/tracking`; `stage2b_router_test.dart` `7`, `router_test.dart` `14`, `tracking_page_test.dart` `23`; overall Flutter regression `206/206 PASS`, `flutter analyze` `0` issues), recorded Project Owner acceptance (`YES`) of the **Row 4 local Uvicorn `401` probe (`2026-11-30`, `127.0.0.1:8016`, `7/7` HTTP `401` returning `{"success":false,"message":"Unauthorized","error_code":"UNAUTHORIZED"}`, clean shutdown, `0` remote ops — satisfying previously deferred Option 4-C)**, and marked **`PH-02H`, `PH-02`, and `F3-01` `COMPLETED` with documented limitations** (`Backend: 92/92 pytest`, `Next.js: 65/65 tests, typecheck PASS, lint PASS`, `Flutter: 206/206 tests`, `Database: 10/10 local migrations & 87/87 pgTAP`, `SERVICE_ROLE_REFS=0`, `Row 4: 7/7 PASS`). Preserved all mandatory restrictions unchanged: `P11-O05` `NOT_AUTHORIZED` (retaining `DEC-PH02H-01` Option B historical `http: ^1.6.0` discrepancy), `P11-O07` `NOT_AUTHORIZED`, `A02-02` `OPEN`, `REM-03 Tier 2` `NOT_AUTHORIZED`, `A06-01` `DEFERRED`, PH-02 Next.js observations `UNRESOLVED`, `P11-D08` pre-pilot legal gate, and local-only migrations. |

---

## 13. Execution Progress & Checkpoint Log

### `PH-02A` & Checkpoint `CP-01` Execution Record (`2026-11-23` — `COMPLETED`)

- **Files created (`8`):**
  - `backend/app/core/errors.py` (safe `DomainError` hierarchy + `map_postgrest_error` for verified SQLSTATEs and migration `RAISE EXCEPTION` strings)
  - `backend/app/schemas/pagination.py` (`PaginationParams`, `PaginationMeta`, `ListEnvelope[T]`, `parse_content_range_total`)
  - `backend/tests/unit/test_error_mapping.py`
  - `backend/tests/unit/test_pagination.py`
  - `supabase/migrations/202611230001_enforce_financial_period_non_overlap.sql` (`M-01`: `btree_gist` in `extensions`, `financial_periods_no_overlap` GiST exclusion constraint)
  - `supabase/migrations/202611230003_refine_daily_tracking_triggers.sql` (`M-03`: `create_daily_summary` ordering fix, ascending dual-date `tracking_advisory_lock` on `UPDATE`, `NO_SPENDING` expense guard, deferred `prevent_orphan_daily_summary_status_trigger`, `P11-D04` Option A partial expenses in `INCOMPLETE`/`UNKNOWN`)
  - `supabase/migrations/202611230004_seed_default_system_categories.sql` (`M-04`: 8 idempotent starter system categories with `user_id IS NULL`)
  - `supabase/tests/ph02_migrations_test.sql` (`20` pgTAP assertions for `M-01`, `M-03`, and `M-04`)
- **Files modified (`8`):**
  - `contracts/openapi.json` (`P11-D02` additive sync; `67` ops preserved; `P11-D03` Option B preserved)
  - `backend/app/core/postgrest.py`, `backend/app/core/config.py`, `backend/app/main.py`
  - `backend/tests/unit/test_postgrest_client.py`, `backend/tests/unit/test_config.py`
  - `plans/011-ph02-core-financial-management.md`, `docs/DEVELOPMENT_ROADMAP.md`
- **Verification results (Checkpoint `CP-01` — `COMPLETED`, all exit `0`):**
  - `python -m json.tool contracts\openapi.json > $null` & `contracts\fixtures\f1-02-core.json > $null` + OpenAPI `3.1.0` `$ref` check (`67` ops) — exit `0`
  - `$env:PYTHONPATH="backend"; python -m pytest backend\tests -q` — exit `0` (`35 passed in 2.63s`)
  - `supabase --version` (`3.2.0`), `docker info` (`29.9.3`), local target verification (`127.0.0.1:55421` / `127.0.0.1:55422`) — `LOCAL_TARGET_VERIFIED=TRUE`
  - `supabase db reset` (local only, all 9 migrations `0001`–`0006` + `M-01`/`M-03`/`M-04` + `seed.sql`) — exit `0`
  - `supabase test db` (local only) — exit `0` (`Files=3, Tests=70, Result: PASS` — 33 + 17 + 20 assertions)
  - `supabase db lint --schema public` (local only) — exit `0` (`No schema errors found`, `results: []`)
  - Dual-connection local concurrency verification (`M-01` overlapping periods → `financial_periods_no_overlap` `23P01`; `M-03` concurrent `create_daily_summary` vs expense insert → `daily_summary_and_detail_conflict`, final `1|0` zero double counting) — exit `0`
  - Clean post-concurrency `supabase db reset` (local only) — exit `0`
- **Operational note:** Remote Supabase project `zustwhsvmpxkqkzwmhva` was **never accessed or modified**; migrations `M-01`, `M-03`, and `M-04` exist locally only until a separately authorized future remote push. Remaining closed gates: `P11-O02`, `P11-O04`, `P11-O05`, `P11-O07`.

### `P11-O02` & `PH-02B` Execution Record (`2026-11-23` — `COMPLETED`)

- **`P11-O02` Public JWKS Verification (Read-Only HTTP GET):**
  - Endpoint: `GET https://zustwhsvmpxkqkzwmhva.supabase.co/auth/v1/.well-known/jwks.json`
  - Observed non-sensitive response: `HTTP 200`, `Content-Type: application/json`, `top_level_keys: ["keys"]`, `key_count: 1`, key metadata `{kty: "EC", alg: "ES256", crv: "P-256", use: "sig", has_kid: true}`.
  - Compatibility action: `JWTVerifier._compatible_key` already supported `ES*` + `EC`, while `Settings.allowed_jwt_algorithms` previously allowed only `("RS256",)` — updated to `("ES256", "RS256")` (preserving asymmetric-only enforcement; `HS256` and `none` remain strictly rejected) and added `ES256`, `ES256`/`RSA` mismatch, and `HS256` rejection tests.
- **`PH-02B` Files created (`19`):**
  - Shared dependencies: `backend/app/api/deps.py`
  - Schemas: `backend/app/schemas/profile.py`, `backend/app/schemas/periods.py`, `backend/app/schemas/categories.py`
  - Repositories: `backend/app/repositories/consents.py`, `backend/app/repositories/periods.py`, `backend/app/repositories/categories.py`
  - Services: `backend/app/services/profile.py` (including fail-closed `evaluate_consent_gate` per `P11-D08`), `backend/app/services/periods.py`, `backend/app/services/categories.py`
  - Routers (`13` endpoints): `backend/app/api/v1/profile.py`, `backend/app/api/v1/consents.py`, `backend/app/api/v1/periods.py`, `backend/app/api/v1/categories.py`
  - Tests & synthetic support: `backend/tests/support/__init__.py`, `backend/tests/support/synthetic_postgrest.py`, `backend/tests/integration/test_profile_consents.py`, `backend/tests/integration/test_periods.py`, `backend/tests/integration/test_categories.py`
- **`PH-02B` / `P11-O02` Files modified (`7`):**
  - `backend/app/core/config.py` (`allowed_jwt_algorithms = ("ES256", "RS256")`)
  - `backend/app/api/v1/me.py` (re-export shared dependencies from `app.api.deps`)
  - `backend/app/repositories/profiles.py` (added idempotent `upsert_profile`)
  - `backend/app/main.py` (registered `profile`, `consents`, `periods`, and `categories` routers under `/api/v1`)
  - `backend/tests/unit/test_auth.py`, `backend/tests/unit/test_config.py`, `backend/tests/test_app_startup.py`
- **Verification checks passed:**
  - `P11-O02` read-only public JWKS GET (`HTTP 200`, `ES256`/`EC`/`P-256`) — exit `0`
  - `$env:PYTHONPATH="backend"; python -m pytest backend\tests -q` — exit `0` (`48 passed in 2.02s`, `0` warnings)
  - Local Uvicorn (`127.0.0.1:8013`) unauthenticated smoke probe across `/api/v1/{profile,consents,periods,categories}` — exit `0` (`UVICORN_PH02B_PROBE=PASS routes=4 status=401`)
- **Governance & remaining gates:** Zero secrets retrieved or exposed; zero remote DB access; zero Git writes; zero edits to `supabase/migrations/`, `frontend/`, `lib/`, `batch-report.yaml`, or `plans/002`. Remaining closed gates: `P11-O04`, `P11-O05`, `P11-O07`. Execution stopped after `PH-02B` pending owner instruction for `PH-02C`.

### `PH-02C` Execution Record (`2026-11-23` — `COMPLETED`)

- **`PH-02C` Files created (`12`):**
  - Schemas: `backend/app/schemas/transactions.py`, `backend/app/schemas/templates.py`
  - Repositories: `backend/app/repositories/transactions.py`, `backend/app/repositories/templates.py`
  - Services: `backend/app/services/transactions.py`, `backend/app/services/templates.py`
  - Routers (`15` endpoints): `backend/app/api/v1/incomes.py`, `backend/app/api/v1/expenses.py`, `backend/app/api/v1/templates.py`
  - Integration tests: `backend/tests/integration/test_incomes.py`, `backend/tests/integration/test_expenses.py`, `backend/tests/integration/test_templates.py`
- **`PH-02C` Files modified (`5`):**
  - `backend/app/main.py` (registered `incomes`, `expenses`, and `templates` routers under `/api/v1`)
  - `backend/tests/support/synthetic_postgrest.py` (added `income_transactions`, `expense_transactions`, `transaction_templates`, `and` date-range filters, PostgreSQL null-ordering semantics, and `M-03` daily-tracking conflict simulation)
  - `backend/tests/test_app_startup.py` (added startup OpenAPI assertions for all `15` PH-02C operations)
  - `plans/011-ph02-core-financial-management.md`, `docs/DEVELOPMENT_ROADMAP.md`
- **Verification checks passed:**
  - Strict TDD RED → GREEN runs on `test_incomes.py` (`2` failed → `2` passed), `test_templates.py` (`3` failed → `3` passed), and `test_expenses.py` (`3` failed → `3` passed)
  - `$env:PYTHONPATH="backend"; python -m pytest backend\tests -q` — exit `0` (`57 passed in 3.39s`, `0` warnings)
  - OpenAPI `3.1.0` & fixture JSON validation + PH-02C `15`-op route/method/query-param compatibility check (`OPENAPI_PH02C_CHECK=PASS ops=15 contract_ops=67 fixture_scenarios=7`) — exit `0`
  - Backend security audit (`SERVICE_ROLE_REFS=0` across `backend/app/*.py`) — exit `0`
  - Local Uvicorn (`127.0.0.1:8014`) unauthenticated smoke probe across `/api/v1/{incomes,expenses,transaction-templates,transaction-templates/suggestions}` — exit `0` (`UVICORN_PH02C_PROBE=PASS routes=4 status=401`)
- **Governance & remaining gates:** Zero secrets exposed; zero remote DB access; zero Git writes; zero dependency installs; zero edits to `contracts/openapi.json`, `supabase/migrations/`, `frontend/`, `lib/`, `batch-report.yaml`, or `plans/002`. Remaining closed gates: `P11-O04`, `P11-O05`, `P11-O07`. Execution stopped after `PH-02C` pending owner instruction for `PH-02D`.

### `PH-02D` & Checkpoint `CP-02` Execution Record (`2026-11-23` — `COMPLETED`)

- **`PH-02D` Files created (`18`):**
  - Schemas: `backend/app/schemas/budgets.py`, `backend/app/schemas/dashboard.py`, `backend/app/schemas/tracking.py`
  - Repositories: `backend/app/repositories/budgets.py`, `backend/app/repositories/tracking.py`, `backend/app/repositories/dashboard.py`
  - Services: `backend/app/services/financial_aggregator.py`, `backend/app/services/budgets.py`, `backend/app/services/dashboard.py`, `backend/app/services/tracking.py`
  - Routers (`10` endpoints): `backend/app/api/v1/budgets.py`, `backend/app/api/v1/dashboard.py`, `backend/app/api/v1/tracking.py`
  - Unit & integration tests: `backend/tests/unit/test_financial_aggregator.py`, `backend/tests/integration/test_budgets.py`, `backend/tests/integration/test_tracking_daily_summary.py`, `backend/tests/integration/test_dashboard.py`, `backend/tests/integration/test_fixture_reconciliation.py`
- **`PH-02D` Files modified (`5`):**
  - `backend/app/main.py` (registered `budgets`, `dashboard`, and `tracking` routers under `/api/v1`)
  - `backend/tests/support/synthetic_postgrest.py` (added `budgets`, `daily_tracking_status`, `daily_expense_summaries`, and `M-03` RPCs `transition_daily_tracking_status` & `create_daily_summary`)
  - `backend/tests/test_app_startup.py` (verified all `39` live PH-01–PH-02D routes exposed on `app.openapi()`)
  - `plans/011-ph02-core-financial-management.md`, `docs/DEVELOPMENT_ROADMAP.md`
- **Verification checks passed (Checkpoint `CP-02` — `COMPLETED`, all exit `0`):**
  - Strict TDD RED → GREEN runs across `test_financial_aggregator.py` (`3 passed`, standard sandbox), `test_budgets.py` (`2 passed`), `test_tracking_daily_summary.py` (`3 passed`), and `test_dashboard.py` + `test_fixture_reconciliation.py` (`4 passed`)
  - Focused PH-02D pytest suite: `12 passed in 2.12s` (authorized scoped `BypassSandbox: true`, synthetic local mocks only)
  - Full backend pytest suite (`$env:PYTHONPATH="backend"; python -m pytest backend\tests -q`): `69 passed in 4.64s` (`0` warnings, exit `0`)
  - OpenAPI `3.1.0` & fixture JSON validation + `PH-02D` `10`-op / `39` total live-op compatibility check (`OPENAPI_PH02D_CHECK=PASS ph02d_ops=10 live_total_ops=39 contract_ops=67 fixture_scenarios=7`, zero PH-03/PH-04/PH-05 route creep) — exit `0` (standard sandbox)
  - Backend security audit (`SERVICE_ROLE_REFS=0` across `backend/app/**/*.py`) — exit `0` (standard sandbox)
  - Local `127.0.0.1:8015` Uvicorn unauthenticated smoke probe across `/api/v1/{budgets,dashboard/summary,dashboard/categories,dashboard/trends,tracking/days/2026-11-04}` — exit `0` (`UVICORN_PH02D_PROBE=PASS routes=5 status=401`)
- **Governance & remaining gates:** Zero secrets exposed; zero remote DB access; zero new migrations; zero Git writes; zero dependency installs; zero edits to `contracts/openapi.json`, `supabase/migrations/`, `frontend/`, `lib/`, `batch-report.yaml`, or `plans/002`. Remaining closed gates: `P11-O04`, `P11-O05`, `P11-O07`. Execution stopped after `PH-02D` / `CP-02` pending explicit owner instruction before `PH-02E`.

### `P11-O04`, `PH-02E` & Checkpoint `CP-03` Execution Record (`2026-11-24` — `COMPLETED`)

- **`P11-O04` Authorized Dependency Installation (`frontend/`):**
  - `devDependencies`: `tailwindcss@4.3.5`, `@tailwindcss/postcss@4.3.5`
  - `dependencies`: `clsx@2.1.1`, `tailwind-merge@3.7.1`, `class-variance-authority@0.7.1`, `lucide-react@1.78.0`
  - Intentionally omitted: `@radix-ui/react-slot` (`Button` does not use `asChild`) and `zod` (`schemas/financial.ts` uses pure TypeScript interfaces + runtime guards). `0` vulnerabilities; lockfile synced (`depsMatch: true`, `devDepsMatch: true`).
- **`PH-02E` Files created (`12`, strictly inside `frontend/`):**
  - Styling & config: `frontend/postcss.config.mjs`, `frontend/components.json`, `frontend/lib/utils.ts`
  - Minimal shadcn/ui primitives (`6`): `frontend/components/ui/button.tsx`, `frontend/components/ui/card.tsx`, `frontend/components/ui/input.tsx`, `frontend/components/ui/label.tsx`, `frontend/components/ui/badge.tsx`, `frontend/components/ui/alert.tsx`
  - Contracts, formatting & tests: `frontend/schemas/financial.ts`, `frontend/lib/format/rupiah.ts`, `frontend/tests/rupiah-format.test.mjs`
- **`PH-02E` Files modified (`7` in `frontend/` + Plan 011 closeout):**
  - `frontend/package.json` (`P11-O04` dependencies + Rev. 13 owner-approved 1-line `"build": "next build --webpack"` standardization)
  - `frontend/package-lock.json` (`P11-O04` dependency lockfile update only; untouched during Rev. 13)
  - `frontend/app/globals.css` (Tailwind CSS v4 `@import "tailwindcss";` + `@theme inline` preserving exact locked SAKUVA HEX tokens `#143D35`, `#64D8A3`, `#F2B95E`, `#172B27`, `:focus-visible`, and `min-height: 44px`, zero `oklch()` overrides)
  - `frontend/lib/api/client.ts`, `frontend/lib/api/server.ts` (generalized typed server-only FastAPI client for `GET`/`POST`/`PUT`/`PATCH`/`DELETE`, `204 No Content`, `/api/v1/` path validation, `cache: "no-store"`, verified same-request token snapshots, structured `FastApiError`, preserved `ProfileNotFoundApiError`, and server-only `getFastApiBaseUrl`)
  - `frontend/tests/fastapi-client.test.mjs`, `frontend/tests/smoke.test.mjs`
  - `plans/011-ph02-core-financial-management.md`
- **Production Bundler Standardization & Verification Evidence (`CP-03` — `COMPLETED`):**
  - **Standardized production bundler:** **Webpack** via `npm run build` (`"build": "next build --webpack"`) on **Next.js `16.4.6`**.
  - `npm test` (Standard Sandbox, `BypassSandbox: false`): **exit `0`** (`34/34` passed — all `24` PH-01 tests + `10` new PH-02E tests).
  - `npm run typecheck` (Standard Sandbox, `BypassSandbox: false`): **exit `0`** (`tsc --noEmit`, `0` errors).
  - `npm run lint` (Standard Sandbox, `BypassSandbox: false`): **exit `0`** (`eslint .`, `0` errors, `0` warnings).
  - Rev. 12 verification (`npm --prefix frontend run build -- --webpack`, authorized single `BypassSandbox: true` call): **exit `0`** (`▲ Next.js 16.4.6 (webpack)`, compiled `1701ms`, TypeScript `1435ms`, static pages `3/3` in `798ms`).
  - Final Rev. 13 post-edit verification (`npm run build` in `D:\Flutter\sakuva\frontend` invoking `"next build --webpack"`, authorized single `BypassSandbox: true` call, immediately restored to `BypassSandbox: false`): **exit `0`** (`▲ Next.js 16.4.6 (webpack)`, `✓ Compiled successfully in 11.1s`, `Finished TypeScript in 16.5s`, `Collecting page data using 6 workers`, `✓ Generating static pages using 6 workers (3/3) in 734ms`, `Finalizing page optimization`, `Collecting build traces`; routes `ƒ /`, `○ /_not-found`, `ƒ /admin`, `ƒ /login`, `ƒ Proxy (Middleware)`).
- **Documented Limitations & Scope Distinctions (Explicitly Preserved):**
  - **Webpack vs. Default Turbopack Distinction:** This closeout verifies a successful **Webpack** production build (`next build --webpack`), **not** a default Turbopack build. The separate Next.js `16.4.6` Windows Turbopack `ChildProcessPool` worker failure (`node process exited before we could connect to it with exit code: 0`, ~122 ms before TCP accept, despite Rev. 5 proving the exact generated worker connects and emits `00 00 00 00` when invoked directly) remains **unresolved** and is not claimed fixed.
  - **Standard Sandbox `EPERM mkdir` Observations:** Standard Sandbox (`BypassSandbox: false`) Webpack runs failed in Rev. 9 (`mkdir '...\frontend\.next\static\chunks\app'`) and Rev. 11 (`mkdir '...\frontend\.next\server\app\_not-found.segments\_not-found'`, `errno: -4048`), while Rev. 10 found no NTFS DACL denial, object conflict, or attribute/reparse-point issue, and both Rev. 12 and Rev. 13 succeeded (`exit 0`) with `BypassSandbox: true`. This strongly indicates Standard Sandbox execution contributed to those `EPERM` failures (without claiming absolute proof or claiming Standard Sandbox filesystem restrictions have been eliminated).
  - **Build Artifacts:** Generated gitignored artifacts under `frontend/.next/` were updated by `npm run build` as expected.
- **Governance & remaining gates:** Zero secrets exposed; zero remote Supabase/DB access; zero edits to root Flutter `web/`, `lib/`, `pubspec.*`, `backend/`, `contracts/`, `supabase/`, or `docs/DEVELOPMENT_ROADMAP.md`; zero Git mutations. Remaining closed gates: `P11-O05` and `P11-O07` remain strictly `NOT_AUTHORIZED`. Execution stopped after `PH-02E` / `CP-03` pending explicit owner instruction before `PH-02F`.

### `PH-02F` & Checkpoint `CP-04` Execution Record (`2026-11-24` — `COMPLETED`)

- **Owner Authorizations Recorded:**
  - Pre-PH-02F roadmap decisions (`2026-11-24`): (1) defer `docs/DEVELOPMENT_ROADMAP.md` synchronization until `PH-02H` closeout; (2) execute `PH-02F` as one full batch per Plan 011 Rev. 2; (3) follow the Rev. 13 two-stage `CP-04` build verification pattern with separate `BypassSandbox: true` approval.
  - Stage 1 Implementation Authorization (`2026-11-24 10:45 +07:00`): explicitly approved PH-02F Execution Plan Revision 3 Stage 1 only (`BypassSandbox: false`, no production build).
  - Stage 1 Read-Only Reconciliation (`2026-11-24 11:01 +07:00`): verified **`RECONCILED`** (`branch=feature/f1-03-database-foundation`, `HEAD=72a85371776b2bd5aa55210ce303016f0c560772`, `24/24` expected new files, `4/4` expected modified tracked files, `0` out-of-scope files).
  - Stage 2 Production Build Authorization (`2026-11-24 11:06 +07:00`): explicitly authorized exactly one `npm run build` (`next build --webpack`) invocation in `D:\Flutter\sakuva\frontend` with `BypassSandbox: true`, immediate restoration to `BypassSandbox: false`, and `CP-04` closeout only upon build success.
- **`PH-02F` Files created (`24`, strictly inside `frontend/`, `0` new npm dependencies):**
  - UI primitives (`2`): `frontend/components/ui/select.tsx`, `frontend/components/ui/textarea.tsx`
  - Portal core, consent gate, forms & action executors (`5`): `frontend/lib/portal/consent.ts`, `frontend/lib/portal/forms.ts`, `frontend/lib/portal/api.ts`, `frontend/lib/portal/actions-core.ts`, `frontend/lib/portal/server.ts`
  - Interactive portal components (`3`): `frontend/components/portal/onboarding-form.tsx`, `frontend/components/portal/transaction-workspace.tsx`, `frontend/components/portal/dashboard-charts.tsx`
  - User portal routes & Server Actions (`10`): `frontend/app/(user)/onboarding/{page.tsx,actions.ts}`, `frontend/app/(user)/transactions/{page.tsx,actions.ts}`, `frontend/app/(user)/budgets/{page.tsx,actions.ts}`, `frontend/app/(user)/tracking/{page.tsx,actions.ts}`, `frontend/app/(user)/settings/{page.tsx,actions.ts}`
  - Unit, contract & security tests (`4`): `frontend/tests/portal-consent.test.mjs`, `frontend/tests/portal-forms.test.mjs`, `frontend/tests/portal-api.test.mjs`, `frontend/tests/portal-security.test.mjs`
- **`PH-02F` Files modified (`4` in `frontend/` + Plan 011 closeout):**
  - `frontend/app/globals.css` (responsive `.app-shell-main` width while preserving locked SAKUVA HEX tokens `#143D35`, `#64D8A3`, `#F2B95E`, `#172B27`, `:focus-visible`, `min-height: 44px`, and zero `oklch()`)
  - `frontend/components/app-shell.tsx` (user portal navigation strictly scoped to `role === "user"`; `/admin` isolation and `logout` preserved)
  - `frontend/app/(user)/page.tsx` (actual-data Dashboard with `requireOnboardingComplete()`, Safe-to-Spend placeholder *"Belum tersedia — anggaran fleksibel belum dikonfigurasi"* per `P11-D03` Option B, budget status, today's tracking status, charts, and 0-period empty state)
  - `frontend/tests/smoke.test.mjs` (added `PH-02F` route, `force-dynamic`, Safe-to-Spend, actual-data label, and admin-isolation checks)
  - `plans/011-ph02-core-financial-management.md` (`CP-04` closeout record only)
- **Stage 1 Verification Evidence (`BypassSandbox: false`, all exit `0`):**
  - `npm --prefix frontend test` (`node --import tsx --test`): **exit `0`** (`54/54` passed, `0` failed, `8429.98 ms` — covers unit, contract, smoke, and security tests `CON-01`–`CON-05`, `ONB-01`–`ONB-04`, `SEC-01`–`SEC-07`, `API-01`).
  - `npm --prefix frontend run typecheck` (`tsc --noEmit`): **exit `0`** (`0` errors).
  - `npm --prefix frontend run lint` (`eslint .`): **exit `0`** (`0` errors, `0` warnings).
- **Stage 2 Production Build Evidence (single authorized `BypassSandbox: true` invocation in `D:\Flutter\sakuva\frontend`, immediately restored to `BypassSandbox: false`):**
  - Command: `npm run build` → `next build --webpack` (**exit `0`**, executed exactly once, zero retries).
  - Observed stages: `▲ Next.js 16.4.6 (webpack)`, `✓ Running next.config.ts took 1445ms`, `✓ Compiled successfully in 31.5s`, `Finished TypeScript in 5.0s`, `Collecting page data using 11 workers`, `✓ Generating static pages using 11 workers (3/3) in 1152ms`, `Finalizing page optimization`, `Collecting build traces`.
  - Generated routes: `ƒ /`, `○ /_not-found`, `ƒ /admin`, `ƒ /budgets`, `ƒ /login`, `ƒ /onboarding`, `ƒ /settings`, `ƒ /tracking`, `ƒ /transactions`, plus `ƒ Proxy (Middleware)` — all `6` user portal routes confirmed dynamic (`ƒ`).
- **Verification Scope Distinctions & Limitations:**
  - Stage 1 tests (`54/54`) use mocked `authClient` and mocked `fetcher` for unit, contract, and security guard verification; Stage 2 verifies Webpack production bundling, TypeScript compilation, static/dynamic route classification, and build traces. Neither Stage 1 nor Stage 2 constitutes live E2E integration testing against running FastAPI + Supabase + browser (scheduled for `PH-02H` / manual local verification).
  - Under-18 consent flow enforces technical fail-closed gating (`privacy_notice` + separated `guardian_acknowledgement` default unchecked), while institutional/legal validation remains mandatory prior to any real-user pilot (`P11-D08`).
- **Governance & remaining gates:** Zero secrets exposed; zero dependency/lockfile changes (`frontend/package.json` & `frontend/package-lock.json` untouched); zero edits to `docs/DEVELOPMENT_ROADMAP.md` (deferred to `PH-02H`), `backend/`, `contracts/`, `supabase/`, or Flutter (`lib/`, `web/`, `pubspec.*`); zero remote Supabase access; zero Git mutations. Remaining closed gates: `P11-O05` (Flutter `package:http`) and `P11-O07` (final PH-02 Git checkpoint) remain strictly `NOT_AUTHORIZED`. Execution stopped after `PH-02F` / `CP-04` pending explicit owner instruction before `PH-02G`.

### `PH-02G` & Checkpoint `CP-05` Execution Record (`2026-11-30` — `COMPLETED`, Compact Closeout)

- **Compact Closeout Waiver Recorded:** Project Owner explicitly waived creating the separate `plans/PH-02G-stage-2B-4-router-integration-verification-closeout-report.md` document (`2026-11-30`); `CP-05` closure is recorded directly in Plan 011 and `docs/DEVELOPMENT_ROADMAP.md`.
- **Implementation & Integration Verified (`PH-02G` Stage 1, 2A, 2B-1, 2B-2 [`F3-01`], 2B-3, and 2B-4 [`CP-05`]):**
  - `lib/app/router.dart` connects all `/app/*` routes to their implemented Flutter destinations (zero live-API `_StageOneRouteSlot` placeholders remaining), including `/app/tracking` (`F3-01` Daily Tracking & Daily Summary via `lib/features/tracking/tracking_controller.dart` and `tracking_page.dart`).
  - `test/app/stage2b_router_test.dart`: `7` tests passing.
  - `test/app/router_test.dart`: `14` tests passing.
  - `test/features/tracking/tracking_page_test.dart`: `23` tests passing (`F3-01` daily tracking & summary invariants).
  - Overall Flutter regression: **`206/206` PASS**; `flutter analyze`: **zero issues** (`0` errors, `0` warnings).
- **Status & Preserved Boundary:** **`CP-05` marked `COMPLETED`**. `P11-O05` remains strictly **`NOT_AUTHORIZED`** per binding `DEC-PH02H-01` Option B (preserving the historical `http: ^1.6.0` discrepancy in `pubspec.yaml`/`pubspec.lock` transparently without retroactive ratification or `pubspec.*` edits).

### `PH-02H` & `PH-02` / `F3-01` Closeout Record (`2026-11-30` — `COMPLETED` with Documented Limitations)

- **Row 4 — Local Uvicorn `401` Probe (Accepted by Project Owner: `YES`, Superseding Deferred Option 4-C):**
  - **Date:** `2026-11-30`
  - **Target:** `http://127.0.0.1:8016` (local `uvicorn app.main:app` started under authorized dev-only `D-08` loopback override; clean process termination; **zero remote operations**).
  - **Endpoints Tested (`7`):** `/api/v1/me`, `/api/v1/profile`, `/api/v1/periods`, `/api/v1/expenses`, `/api/v1/budgets`, `/api/v1/dashboard/summary`, `/api/v1/tracking/days/2026-11-05`.
  - **Result:** **`7/7` HTTP `401` PASS**; each probed route returned JSON `{"success":false,"message":"Unauthorized","error_code":"UNAUTHORIZED"}` (no unobserved response schema claimed).
  - **Disposition:** Explicitly accepted by Project Owner (`2026-11-30`), satisfying the previously deferred Option 4-C (`FND-01`) `PH-02H` requirement.
- **Consolidated `PH-02H` Verification Evidence (Preserved Without Re-Execution):**
  - **Backend:** **`92/92` pytest PASS** (includes `backend/tests/integration/test_ph02_core_journey.py` `6/6`, `test_tracking_daily_summary.py`, `test_fixture_reconciliation.py`, and `D-08` config security tests).
  - **Next.js (`frontend/`):** **`65/65` tests PASS**, **`typecheck` PASS**, **`lint` PASS** (plus preserved `CP-04` Webpack build `exit 0`, all `6` user portal routes dynamic `ƒ` including `ƒ /tracking`).
  - **Flutter:** **`206/206` tests PASS**, `flutter analyze` `0` issues.
  - **Database (Local Only `127.0.0.1:55422`):** **`10/10` local migrations** (including `M-01`, `M-03`, `M-04`, `M-05`) and **`87/87` pgTAP PASS**, `0` schema lint errors.
  - **Security:** **`SERVICE_ROLE_REFS=0`**; **`Row 4: 7/7 PASS`**; zero remote DB access.
- **Closeout Status:** **`PH-02H` `COMPLETED`**, **`PH-02` `COMPLETED`**, and **`F3-01` `COMPLETED`** (local implementation and verification closeout with documented limitations — does not represent unconditional resolution of every open project issue).
- **Mandatory Preserved Decisions & Outstanding Limitations:**
  - `P11-O05`: **`NOT_AUTHORIZED`** (`DEC-PH02H-01` Option B historical `http: ^1.6.0` discrepancy preserved transparently).
  - `P11-O07`: **`NOT_AUTHORIZED`** (zero Git staging, commit, or push performed).
  - `A02-02`: **`OPEN`**; `REM-03 Tier 2`: **`NOT_AUTHORIZED`** (carried-forward Stage 2 `F3-02` item; `PH-03` and `F3-02` remain `IN_PROGRESS`).
  - `A06-01`: **`DEFERRED`** (live cross-stack Next.js browser E2E).
  - **PH-02 Next.js Budget/Dashboard Observations (`UNRESOLVED`):** `frontend/app/(user)/budgets/page.tsx` (`L255`) and `frontend/app/(user)/page.tsx` (`L323`) remain unresolved and require a separate future scope decision.
  - **Pre-Pilot & Deferred External Gates:** `P11-D08` under-18 institutional/legal consent review before any real-user pilot, local-only migrations `M-01`/`M-03`/`M-04` (remote push not authorized), Windows Flutter desktop symlink policy limit, and unresolved Next.js `16.4.6` Windows Turbopack worker issue.
