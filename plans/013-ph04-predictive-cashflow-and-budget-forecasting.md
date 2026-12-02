# Plan 013: PH-04 — Predictive Cashflow & Budget Forecasting (“Prediksi Saku”)

**Plan ID:** `013`  
**Revision:** `1`  
**Status:** `PENDING_APPROVAL`  
**Created:** `2026-11-30`  
**Last Revised:** `2026-11-30`  
**Related Phase:** `PH-04 — Forecasting`  
**Related Roadmap Tasks:** `F4-01` (SMA-7, strict two-window eligibility, data quality, trend, predictive cashflow & budget forecast engine + API) and `F4-02` (Next.js web & Flutter Android actual-versus-estimate integration)  
**Approval Required From:** Project Owner  
**Implementation Authorization:** `NOT_AUTHORIZED` *(documentation-only revision; zero code, test, fixture, migration, dependency, roadmap, or Git changes authorized until explicit Project Owner approval naming Plan ID `013` Revision `1` and confirming remaining decisions `P4-D03`–`P4-D09`)*  
**Separate Operational Authorizations Required:** None required for Stage 1–3 code/tests under `P4-D04` Option A (zero new DB migration). Any future database migration, dependency addition, Git staging/commit/push, optional physical-device UAT, or remote/production DB operation requires separate explicit operational authorization.

---

## 1. Repository Baseline & Working-Tree Preservation Procedure (`REM-04`)

Captured read-only on `2026-11-30` prior to Revision `1`:

- **Repository Root:** `D:/Flutter/sakuva`
- **Current Branch:** `feature/f1-03-database-foundation`
- **Current `HEAD`:** `320dcd0ecdaa7bc4d45da085281d071e7a1cdea1`
- **Staged Files:** `0`
- **Pre-Revision Working-Tree Entries (`git status --short -uall`):** **`71`** — consisting of `70` unrelated pre-existing entries (accepted `PH-02` and `PH-03` work) **plus** this untracked plan file (`?? plans/013-ph04-predictive-cashflow-and-budget-forecasting.md`, Revision `0` SHA-256 `EEE6E1B95AFA8B762AE9665DBD51F04FFE5092A03F2EE8E1A9EB4BF4994A8527`). A clean working tree is **not** required.
- **Phase Baseline:** `PH-01` `COMPLETED`, `PH-02` (`F2-01`–`F2-03`) `COMPLETED`, `PH-03` (`F3-01`, `F3-02`) `COMPLETED` (with documented limitations), `PH-04` (`F4-01`, `F4-02`) `NOT_STARTED`.

### Mandatory Working-Tree Preservation Procedure
1. Capture all **`71`** working-tree entries (`git -c core.quotepath=false status --short -uall`) before any revision or implementation stage.
2. Record every entry's path, Git status code, and SHA-256 digest in an external scratch manifest (never committed to the repository).
3. Include `plans/013-ph04-predictive-cashflow-and-budget-forecasting.md` itself inside the pre-revision 71-entry manifest.
4. During this documentation revision, permit modification **only** to `plans/013-ph04-predictive-cashflow-and-budget-forecasting.md`; verify the other **`70`** entries remain byte-for-byte unchanged and the total entry count remains **`71`**.
5. During future authorized implementation, distinguish explicitly approved `PH-04` target files (Section 5) from all unrelated entries in the 71-entry baseline and verify every unrelated entry remains byte-for-byte unchanged.
6. Verify `0` files are staged (`git diff --cached --name-only`), `0` commits/pushes occur, and `git diff --check` exits `0`.
7. Never inspect or process `.env.local`, never reset/restore/clean/checkout/overwrite existing work, never touch `docs/DEVELOPMENT_ROADMAP.md` outside explicit roadmap authorization, and never access remote Supabase or use service-role credentials.

---

## 2. Executive Summary & Scope Reconciliation

Deliver **PH-04 — Predictive Cashflow & Budget Forecasting (“Prediksi Saku”)** across SAKUVA’s existing modular monolith (FastAPI + Supabase PostgreSQL/RLS + Next.js User Portal + Flutter Android) without introducing new architecture layers, microservices, database migrations, or package dependencies.

### Task Scope Mapping (`P4-D03`)
In `contracts/openapi.json`, the unified `Forecast` schema encompasses both **Predictive Cashflow** (`current_available_balance`, `projected_ending_balance`, `cash_runway_days`) and **Budget Forecasting** (`budget_total`, `projected_period_expenses`, `projected_budget_variance`) across four `/api/v1/forecast/*` endpoints. This plan preserves stable roadmap task IDs while delivering both capabilities end-to-end:
- **Stage 1 (`F4-01` — Engine, Persistence, & Backend API):** Pure deterministic `SMA7_TREND_V1` forecast engine using exact `Fraction` arithmetic and strict two-window eligibility (`REM-01`) + zero-baseline guards (`REM-02`), caller-JWT repository over existing `public.forecast_runs`, service orchestration, all 4 `/api/v1/forecast/*` endpoints, separate mathematical fixture verification vs. product-eligibility regression tests (`REM-03`), integration tests, and test-only pgTAP RLS verification for `forecast_runs`.
- **Stage 2 (`F4-02` Web — Next.js User Portal):** `/forecast` user-portal route, Server Actions, pure view/loader modules (`import "server-only"` boundary), client workspace with actual-versus-estimate separation, clear explanations for ineligible windows and zero baselines, and **both** Tier 1 unit/contract tests and Tier 2 `jsdom`/`@testing-library/react` DOM + `useActionState` tests from day one (reusing already-installed frontend devDependencies).
- **Stage 3 (`F4-02` Mobile — Flutter Android):** `/app/forecast` route via Dashboard CTA (preserving all 5 bottom navigation tabs and existing `ChangeNotifier` architecture), pure presenter, race-safe controller, Material 3 UI using locked SAKUVA theme tokens, and widget + router tests.

### Explicit Out-of-Scope Items
- Safe-to-Spend per-day calculation (`TDD §7.6`): `public.budgets` has no flexible-budget column and `Forecast` schema excludes Safe-to-Spend (`P11-D03` Option B preserved; requires separate schema/product authorization).
- Unrecorded future/scheduled income projections (`TDD §7.5`: excluded in MVP).
- ML/GenAI forecasting, category-level forecasting beyond `Forecast` contract, or what-if purchase simulation (`FUT-02`, P1).
- `PH-05` (Learning / Admin rules / Admin aggregate analytics) and `PH-06` (Release readiness / APK signing / remote deployment).
- New package dependencies or database migrations (unless demonstrated technical necessity arises and is separately approved).
- Fixes to carried-forward PH-02 Next.js observations (`budgets/page.tsx` L255, `(user)/page.tsx` L323), `P11-O05`, `P11-O07`, or remote Supabase migrations.

---

## 3. Mandatory Forecast Specification, Eligibility & Fixture Reconciliation

### 3.1 Algorithm Identifier & Date Semantics
- `algorithm_version`: `"SMA7_TREND_V1"`.
- Calendar date semantics: `Asia/Jakarta` (`UTC+07:00`, reusing `jakarta_today()` from `backend/app/services/financial_aggregator.py` as default UI date; `POST /api/v1/forecast/run` accepts explicit `as_of_date: date`).
- **Two consecutive completed 7-day windows (strictly before `as_of_date`):**
  - **Current window:** `[as_of_date - 7 days, as_of_date - 1 day]` (7 calendar days).
  - **Previous window:** `[as_of_date - 14 days, as_of_date - 8 days]` (7 calendar days).
- **`as_of_date` boundary validation:**
  - Must be a valid ISO calendar date (`422 VALIDATION_ERROR` otherwise).
  - If `as_of_date < period.start_date`, reject with `422 VALIDATION_ERROR`.
  - `remaining_days = max(0, (period.end_date - as_of_date).days)`.

### 3.2 Daily Tracking Status Eligibility & Fail-Closed Conflict Matrix
Reuses `_index_and_validate_ledger()` from `backend/app/services/financial_aggregator.py` so daily conflict detection is identical across Dashboard, Behavior Engine, and Forecast Engine:

| Tracking Status | Included in SMA-7 Window? | Daily Expense Value | Conflict Condition (Fail Closed → HTTP `409 Conflict`, Zero Rows Persisted) |
|---|---|---|---|
| `COMPLETE` | **Yes** (confirmed) | Sum of detail `expense_transactions` on date (`0` if confirmed with zero expenses) | Any `daily_expense_summaries` row exists for the same date |
| `NO_SPENDING` | **Yes** (confirmed) | `0` (integer Rupiah) | Any detail `expense_transactions` OR `daily_expense_summaries` row exists for the same date |
| `DAILY_SUMMARY` | **Yes** (confirmed) | `daily_expense_summaries.total_amount` | Missing `daily_expense_summaries` row OR any detail `expense_transactions` row exists for the same date |
| `INCOMPLETE` | **No** (excluded; **never** `Rp0`) | Excluded from numerator & denominator | Any `daily_expense_summaries` row exists for the same date |
| `UNKNOWN` *(explicit or missing row)* | **No** (excluded; **never** `Rp0`) | Excluded from numerator & denominator | Any `daily_expense_summaries` row exists for the same date |

Additional fail-closed guards:
- Duplicate `daily_expense_summaries` or duplicate `daily_tracking_status` rows on the same date → `409 Conflict`.
- Summary row existing on the same date as any detail expense transaction (regardless of tracking status) → `409 Conflict`.
- Non-existent or unowned `period_id` → `404 NOT_FOUND`.

### 3.3 Deterministic Calculation, Strict Two-Window Eligibility (`REM-01`) & Zero-Baseline Rules (`REM-02`)

Intermediate averages and projections use exact rational arithmetic (`fractions.Fraction`) to avoid floating-point drift, rounding **only** at output serialization (`round(...)` for `IntegerRupiah`, `round(..., 10)` for float metrics).

#### A. Actual Financial Values (Always Computed Where Valid — Strictly Before `as_of_date`)
- `actual_expenses_to_date` = sum of mutually exclusive period expenses (summary total on summary dates, else detail expenses) for `period.start_date <= d < as_of_date` and `d <= period.end_date` (integer Rupiah).
- `actual_incomes_to_date` = sum of period `income_transactions` for `period.start_date <= d < as_of_date` and `d <= period.end_date` (integer Rupiah).
- `current_available_balance` = `period.opening_balance + actual_incomes_to_date - actual_expenses_to_date` (integer Rupiah).
- `budget_total` = total period budget (`budgets.category_id IS NULL`) `budget_amount` if configured, else `None`.
- `remaining_days` = `max(0, (period.end_date - as_of_date).days)`.

#### B. Data Quality Classification (Preserved From Current Window Confirmed Days)
- `confirmed_days_current_window` in `0..4` → `data_quality = "INSUFFICIENT"`
- `5` → `data_quality = "LOW"`
- `6` → `data_quality = "MEDIUM"`
- `7` → `data_quality = "HIGH"`

#### C. Strict Two-Window Forecast Eligibility Gate (`REM-01`)
Forecast projections AND trend calculations are eligible **only** when **BOTH** windows satisfy the minimum confirmed-day threshold:
- `confirmed_days_current_window >= 5`, **AND**
- `confirmed_days_previous_window >= 5`.

When **either** window has fewer than `5` confirmed tracking days:
- **Suppress all four projection fields (`None`):**
  - `projected_period_expenses = None`
  - `projected_budget_variance = None`
  - `projected_ending_balance = None`
  - `cash_runway_days = None`
- **Suppress trend calculations:** `trend_change_percent = None` and no trend direction is emitted or rendered.
- **Preserve valid actuals** (`actual_expenses_to_date`, `remaining_days`, `budget_total`, `current_available_balance`) and preserve `data_quality` from `confirmed_days_current_window`.
- If `confirmed_days_current_window < 5`: `trend_status = "INSUFFICIENT"`, `current_ma7 = None`, `previous_ma7 = None`.
- If `confirmed_days_current_window >= 5` and `confirmed_days_previous_window < 5`: `trend_status = "INSUFFICIENT_HISTORY"`, `current_ma7 = round(cur_exact)` (factual descriptive average of confirmed current-window days; **not** a projection), `previous_ma7 = None`.

#### D. Zero-Baseline Handling (`REM-02` — Zero New Enums or API Fields)
- **Case A — Previous MA7 equals zero, Current MA7 > 0 (and BOTH windows satisfy `REM-01`):**
  - `previous_ma7 = 0`, `current_ma7 = round(cur_exact)` (`> 0`).
  - `trend_status = "NEW_BASELINE"`.
  - `trend_change_percent = None` (never divide by zero).
  - Forecast projections (`projected_period_expenses`, `projected_budget_variance`, `projected_ending_balance`, `cash_runway_days`) **are permitted** and computed from `cur_exact`.
- **Case B — Current MA7 equals zero (`cur_exact == 0`, with `confirmed_days_current_window >= 5`):**
  - Do **not** generate forecast projections; set **all four** projection fields to `None`:
    - `projected_period_expenses = None`
    - `projected_budget_variance = None`
    - `projected_ending_balance = None`
    - `cash_runway_days = None`
  - Preserve valid actual financial values (`actual_expenses_to_date`, `remaining_days`, `budget_total`, `current_available_balance`).
  - Preserve `data_quality` (`"LOW"` / `"MEDIUM"` / `"HIGH"` from `confirmed_days_current_window`) and factual `current_ma7 = 0`.
  - Include an explicit assumption string explaining that a Rp0 current-window average suppresses period projections (no new status enum or API field added).
  - Trend fields under Case B:
    - If `prev < 5`: `previous_ma7 = None`, `trend_status = "INSUFFICIENT_HISTORY"`, `trend_change_percent = None` (`REM-01`).
    - If `prev >= 5` and `prev_exact == 0`: `previous_ma7 = 0`, `trend_status = "NEW_BASELINE"`, `trend_change_percent = None`.
    - If `prev >= 5` and `prev_exact > 0`: `previous_ma7 = round(prev_exact)`, `trend_status = None`, `trend_change_percent = -100.0` (exact non-zero denominator `(0 - prev_exact) / prev_exact * 100`).

#### E. Complete Deterministic Scenario Matrix

| # | Scenario | Window & Baseline Condition | `data_quality` | `trend_status` | `current_ma7` / `previous_ma7` | `trend_change_percent` | 4 Projection Fields (`projected_*`, `cash_runway_days`) |
|---|---|---|---|---|---|---|---|
| **S1** | Missing / sparse current data (`REM-01`) | `cur < 5` (any `prev`) | `"INSUFFICIENT"` | `"INSUFFICIENT"` | `None` / `None` | `None` | **All `None`** (actuals preserved) |
| **S2** | Insufficient previous window (`REM-01`, `REM-03`) | `cur >= 5`, `prev < 5` | `"LOW"` / `"MEDIUM"` / `"HIGH"` | `"INSUFFICIENT_HISTORY"` | `round(cur_exact)` / `None` | `None` | **All `None`** (actuals preserved) |
| **S3** | Zero current baseline + zero previous baseline (`REM-02` Case B) | `cur >= 5`, `prev >= 5`, `cur_exact == 0`, `prev_exact == 0` | `"LOW"` / `"MEDIUM"` / `"HIGH"` | `"NEW_BASELINE"` | `0` / `0` | `None` | **All `None`** (actuals preserved) |
| **S4** | Zero current baseline + positive previous baseline (`REM-02` Case B) | `cur >= 5`, `prev >= 5`, `cur_exact == 0`, `prev_exact > 0` | `"LOW"` / `"MEDIUM"` / `"HIGH"` | `None` | `0` / `round(prev_exact)` | `-100.0` | **All `None`** (actuals preserved) |
| **S5** | Zero previous baseline + positive current baseline (`REM-02` Case A) | `cur >= 5`, `prev >= 5`, `cur_exact > 0`, `prev_exact == 0` | `"LOW"` / `"MEDIUM"` / `"HIGH"` | `"NEW_BASELINE"` | `round(cur_exact)` / `0` | `None` | **Computed** from `cur_exact` |
| **S6** | Eligible forecast with full trend | `cur >= 5`, `prev >= 5`, `cur_exact > 0`, `prev_exact > 0` | `"LOW"` / `"MEDIUM"` / `"HIGH"` | `None` | `round(cur_exact)` / `round(prev_exact)` | `round(((cur_exact - prev_exact) / prev_exact) * 100, 10)` | **Computed** from `cur_exact` |
| **S7** | Invalid / conflicting observations | Any detail/summary/status conflict | N/A | N/A | N/A | N/A | **HTTP `409 Conflict` (`ErrorEnvelope`)**; zero rows persisted |

**Projection formulas for eligible scenarios (S5 and S6 only):**
- `projected_period_expenses = round(actual_expenses_to_date + cur_exact * remaining_days)`
- `projected_budget_variance = (projected_period_expenses - budget_total) if budget_total is not None else None`
- `projected_ending_balance = round(current_available_balance - cur_exact * remaining_days)`
- `cash_runway_days = round(current_available_balance / cur_exact, 10)` if `current_available_balance > 0` else `0.0` *(clamped at `0.0` to satisfy OpenAPI `minimum: 0`; never negative; `cur_exact > 0` guaranteed by S5/S6)*.

---

### 3.4 Fixture Reconciliation vs. Product-Level Forecast Eligibility (`REM-03`)

Existing contract fixture `contracts/fixtures/f1-02-core.json` contains three reference forecasts. Plan 013 Revision `1` explicitly separates **(1) Mathematical Formula Reconciliation** from **(2) Product-Level Forecast Eligibility**:

| Fixture ID & Scenario | Window Counts | Mathematical Formula Check | Product-Level Eligibility Under `REM-01` / `REM-02` |
|---|---|---|---|
| **Forecast 1** `80000000-...-0001` (`sufficient-forecast-windows`, `as_of = 2026-11-11`) | `6` cur / `5` prev (`cur_exact = 83000/6`, `prev_exact = 10400`) | **Exact 10-decimal match:** `current_ma7 = 13833`, `previous_ma7 = 10400`, `trend_change_percent = 33.0128205128`, `projected_period_expenses = 397833`, `projected_budget_variance = -102167`, `projected_ending_balance = 1102167`, `cash_runway_days = 98.6746987952`, `actual_expenses_to_date = 135000`, `current_available_balance = 1365000`, `remaining_days = 19`. | **ELIGIBLE (Scenario S6)** — full projections & trend match fixture identically. |
| **Forecast 2** `80000000-...-0002` (`insufficient-current-forecast-window`, `as_of = 2026-11-11`) | `1` cur / `0` prev | **Exact match:** `actual_expenses_to_date = 8000`, `current_available_balance = 242000`, `remaining_days = 19`, `budget_total = null`. | **INELIGIBLE (Scenario S1)** — `data_quality = "INSUFFICIENT"`, `trend_status = "INSUFFICIENT"`, all projection/trend/MA7 fields `null`; matches fixture identically. |
| **Forecast 3** `80000000-...-0003` (`insufficient-previous-forecast-window`, `as_of = 2026-11-05`) | `5` cur / `1` prev (`cur_exact = 10800`) | **Actuals & window math confirmed:** `actual_expenses_to_date = 64000` (proves strict `< as_of_date` cutoff excluding `2026-11-05` Rp18.000 expense), `current_available_balance = 1436000`, `remaining_days = 25`, `budget_total = 500000`, `current_ma7 = 10800`. | **INELIGIBLE UNDER `REM-01` (Scenario S2 — LEGACY PROJECTIONS SUPPRESSED):** Because `confirmed_days_previous_window = 1 < 5`, the engine **MUST NOT** emit Forecast 3's legacy projection values (`334000`, `-166000`, `1166000`, `132.962962963`). Engine MUST emit `data_quality = "LOW"`, `trend_status = "INSUFFICIENT_HISTORY"`, `current_ma7 = 10800`, `previous_ma7 = null`, `trend_change_percent = null`, and **all 4 projection fields = `null`**, while preserving valid actuals (`64000`, `1436000`, `500000`, `25`). |

#### Mandatory `REM-03` Regression-Test & Fixture Governance Requirements
1. **No Silent Fixture Modification:** `contracts/fixtures/f1-02-core.json` is NOT modified during planning and will NOT be silently altered during execution. Any future update to Forecast 3 in `f1-02-core.json` (and corresponding prose in `docs/TDD.md §7.1` / `AGENTS.md §7`) requires explicit Project Owner authorization under `P4-D09` with documented rationale.
2. **Mandatory Cross-Stack Regression Case (`cur >= 5`, `prev < 5`):** Stage 1 (`test_forecast_engine.py`, `test_forecast.py`), Stage 2 (`portal-forecast.test.mjs`, `portal-forecast-dom.test.mjs`), and Stage 3 (`forecast_page_test.dart`) MUST each include an explicit regression test (using Forecast 3's exact `5` cur / `1` prev dataset on the backend and matching payloads on Web/Flutter) asserting:
   - `confirmed_days_current_window >= 5` and `confirmed_days_previous_window < 5`,
   - `projected_period_expenses`, `projected_budget_variance`, `projected_ending_balance`, and `cash_runway_days` are all `null` (and no forecast projection numbers are rendered),
   - `trend_change_percent` is `null`, `trend_status == "INSUFFICIENT_HISTORY"`, and no trend direction is rendered,
   - valid actual financial values (`actual_expenses_to_date`, `current_available_balance`, `budget_total`, `remaining_days`) remain available and displayed, and
   - `data_quality` preserves the current-window classification (`"LOW"` for 5 confirmed days).

---

## 4. Decision Register (`P4-D01`–`P4-D09`)

| ID | Topic | Status / Resolution | Decision / Recommended Option |
|---|---|---|---|
| **`P4-D01`** | Two-window eligibility when previous window has `< 5` confirmed days | **`RESOLVED BY OWNER (REM-01)`** | **Strict two-window eligibility:** Both current and previous 7-day windows MUST have `>= 5` confirmed days to emit forecast projections or trends. If either has `< 5`, all 4 projection fields and trend calculation are suppressed (`null`), while valid actuals and current-window `data_quality` are preserved. |
| **`P4-D02`** | Zero baseline (`previous_ma7 == 0` vs `current_ma7 == 0`) | **`RESOLVED BY OWNER (REM-02)`** | **Case A (`prev == 0, cur > 0`, `REM-01` met):** `trend_status = "NEW_BASELINE"`, `trend_change_percent = null`, projections permitted. **Case B (`cur == 0`):** all 4 projection fields `null`, actuals & `data_quality` preserved, zero new enums/fields. |
| **`P4-D03`** | `F4-01` / `F4-02` task alignment | `PENDING_CONFIRMATION` | **Option A (Recommended):** Unified cashflow + budget forecasting delivered across Stage 1 (`F4-01` backend), Stage 2 (`F4-02` Next.js), and Stage 3 (`F4-02` Flutter), preserving roadmap task IDs. |
| **`P4-D04`** | Database migration necessity | `PENDING_CONFIRMATION` | **Option A (Recommended):** **Zero new DB migration** — reuse existing `public.forecast_runs` (`202611190001`), composite owner FK, index, and RLS `forecast_owner_all` (`202611190002`); add test-only `supabase/tests/ph04_forecast_rls_test.sql`. |
| **`P4-D05`** | OpenAPI `contracts/openapi.json` sync | `PENDING_CONFIRMATION` | **Option A (Recommended):** Update `POST /forecast/run` description to document binding `REM-01`/`REM-02` strict two-window & zero-baseline rules, add non-breaking `404`/`409` responses on `POST /forecast/run`, and add optional `period_id` query param on `GET /forecast/latest` (keeping all `67` operations & existing schemas/enums intact). |
| **`P4-D06`** | `GET /forecast/trends` vs `GET /forecast/history` ordering | `PENDING_CONFIRMATION` | **Option A (Recommended):** `GET /forecast/history` orders newest-first (`calculated_at DESC, as_of_date DESC`); `GET /forecast/trends` orders chronologically (`as_of_date ASC, calculated_at ASC`) for window comparison. |
| **`P4-D07`** | Safe-to-Spend (`TDD §7.6`) | `PENDING_CONFIRMATION` | **Option A (Recommended):** Keep Safe-to-Spend explicitly unavailable / out of scope for `PH-04` (`P11-D03` Option B). |
| **`P4-D08`** | Client navigation placement | `PENDING_CONFIRMATION` | **Option A (Recommended):** Next.js adds `{ href: "/forecast", label: "Prediksi" }` to user-only `AppShell` + Dashboard CTA; Flutter adds `/app/forecast` via Dashboard CTA preserving all `5` bottom navigation tabs unchanged. |
| **`P4-D09`** | Legacy Forecast 3 fixture & doc reconciliation (`REM-03`) | `PENDING_CONFIRMATION` | **Option A (Recommended):** Keep `contracts/fixtures/f1-02-core.json` frozen at its `F1-02` baseline hash (no silent modification), document the binding `REM-01` divergence on Forecast 3, and verify suppression via mandatory regression tests; synchronize `f1-02-core.json` / `TDD §7.1` / `AGENTS.md §7` only if explicitly authorized (Option B). |

---

## 5. Exact File-Level Implementation Scope (`0` New Dependencies)

### 5.1 Database & Local pgTAP (Stage 1 — `0` Migrations under `P4-D04` Option A)
| File | Action | Purpose |
|---|---|---|
| `supabase/tests/ph04_forecast_rls_test.sql` | **Create** | Test-only pgTAP assertions verifying `public.forecast_runs` owner-only `SELECT`/`INSERT`/`UPDATE`/`DELETE`, composite `(period_id, user_id)` cross-user FK rejection, and admin personal-forecast isolation. |

### 5.2 Backend FastAPI (Stage 1 — `F4-01`)
| File | Action | Purpose |
|---|---|---|
| `backend/app/schemas/forecast.py` | **Create** | Pydantic v2 models matching OpenAPI `ForecastRunRequest`, `Forecast`, `ForecastDataQuality`, `ForecastTrendStatus`, `ForecastEnvelope`, `ForecastListEnvelope` (zero new enums or fields). |
| `backend/app/repositories/forecast.py` | **Create** | Caller-JWT PostgREST repository for `forecast_runs` (`insert_run`, `get_latest`, `list_runs` with `period_id`/`start_date`/`end_date`/pagination/order). |
| `backend/app/services/forecast_engine.py` | **Create** | Pure deterministic `SMA7_TREND_V1` engine: `Fraction` arithmetic, 2×7-day window resolution, `_index_and_validate_ledger()` reuse (`409` fail-closed), strict `REM-01` two-window gate, `REM-02` Case A (`NEW_BASELINE`) & Case B (`current_ma7 == 0` projection suppression), cashflow/budget projections, assumptions. Zero I/O. |
| `backend/app/services/forecast.py` | **Create** | Caller-scoped service loading owned period & ledger records, executing `forecast_engine`, persisting `forecast_runs` row, and serving `run`, `latest`, `history`, and `trends` (`404`/`409`/`422`). |
| `backend/app/api/v1/forecast.py` | **Create** | Thin FastAPI router exposing `POST /forecast/run`, `GET /forecast/latest`, `GET /forecast/history`, `GET /forecast/trends` (verified non-admin caller JWT required). |
| `backend/app/main.py` | **Modify** | Register `forecast_router` under `/api/v1` (live ops `42` → `46/67`). |
| `contracts/openapi.json` | **Modify** | Update `POST /forecast/run` description for `REM-01`/`REM-02`, add non-breaking `404`/`409` responses, and add optional `period_id` on `GET /forecast/latest` (`P4-D05` Option A). |
| `backend/tests/support/synthetic_postgrest.py` | **Modify** | Add `forecast_runs` table & owner-only RLS behavior matching PostgreSQL schema. |
| `backend/tests/unit/test_forecast_engine.py` | **Create** | Deterministic unit tests: exact mathematical reconciliation on Forecast 1 (`80000000-...-0001`) & Forecast 2 (`80000000-...-0002`), **mandatory `REM-03` regression test on Forecast 3 (`5` cur / `1` prev → projections & trend suppressed, actuals & `"LOW"` quality preserved)**, `REM-02` Case A (`NEW_BASELINE` with valid projections) & Case B (`current_ma7 == 0` → all 4 projection fields `null`, actuals & quality preserved, sub-cases `prev < 5`, `prev == 0`, `prev > 0`), `HIGH`/`MEDIUM`/`LOW`/`INSUFFICIENT`, `COMPLETE`/`NO_SPENDING`/`DAILY_SUMMARY`/`INCOMPLETE`/`UNKNOWN`, conflict `409` fail-closed, negative-balance runway clamp (`0.0`), `remaining_days == 0`, `budget_total = null`. |
| `backend/tests/integration/test_forecast.py` | **Create** | Full API integration tests: `POST /forecast/run` (eligible, `INSUFFICIENT`, `INSUFFICIENT_HISTORY` suppressed projections, `NEW_BASELINE`, `current_ma7 == 0`), `GET /forecast/latest` (`200`/`404`), `GET /forecast/history`, `GET /forecast/trends`, User A/B isolation, Admin denial (`403`), `401`/`404`/`409`/`422`, caller JWT forwarding, `SERVICE_ROLE_REFS=0`. |

### 5.3 Next.js User Portal (Stage 2 — `F4-02` Web, `0` New Dependencies)
| File | Action | Purpose |
|---|---|---|
| `frontend/schemas/financial.ts` | **Modify** | Add `Forecast`, `ForecastDataQuality`, `ForecastTrendStatus`, `isForecast`, `isForecastEnvelope`, `isForecastListEnvelope` runtime guards (integer Rupiah strict). |
| `frontend/lib/portal/api.ts` | **Modify** | Add `runForecast`, `getLatestForecast`, `listForecastHistory`, `getForecastTrends` (`cache: "no-store"`, caller JWT). |
| `frontend/lib/portal/forms.ts` | **Modify** | Add `parseForecastRunForm` (UUID `period_id`, ISO `as_of_date`, strips spoofed `user_id`/`role`). |
| `frontend/lib/portal/actions-core.ts` | **Modify** | Add `executeRunForecast` with fail-closed auth & consent gate. |
| `frontend/lib/portal/forecast-view.ts` | **Create** | Pure presentation helpers: data-quality badge/copy, explicit **Data Aktual** vs **Estimasi Prediksi** state detector (`hasEligibleProjections`), trend formatting (suppressed when `trend_change_percent == null`), supportive Indonesian explanations for `INSUFFICIENT`, `INSUFFICIENT_HISTORY` (`REM-01`), `NEW_BASELINE` (`REM-02` Case A), and Rp0 current average (`REM-02` Case B), plus `WIB` timestamp formatting. |
| `frontend/lib/portal/forecast-loader-core.ts` | **Create** | Pure DI loader fetching periods, latest forecast for selected period (`404` → empty state), and forecast history. |
| `frontend/lib/portal/forecast-loader.ts` | **Create** | `import "server-only"` thin wrapper binding server API client to `forecast-loader-core.ts`. |
| `frontend/components/portal/forecast-workspace.tsx` | **Create** | Client workspace using React 19 `useActionState`: period & `as_of_date` selector (default Asia/Jakarta today), `"Hitung Prediksi Saku"` pending/success/error states, clearly separated **Data Aktual** vs **Estimasi Prediksi** sections (labels + visual treatment, not color alone), data-quality badge, `as_of_date`, `algorithm_version`, assumptions list, ineligible-window / zero-baseline explanation cards (suppressing projection metrics while keeping actuals visible), and forecast history list. |
| `frontend/app/(user)/forecast/page.tsx` | **Create** | Dynamic SSR route (`force-dynamic`) with fail-closed auth & consent gate. |
| `frontend/app/(user)/forecast/actions.ts` | **Create** | `"use server"` action calling `executeRunForecast`, redirecting on `UNAUTHENTICATED`/`CONSENT_REQUIRED`, revalidating `/forecast`. |
| `frontend/app/(user)/forecast/loading.tsx` | **Create** | Accessible skeleton landmark (`role="status"`, `aria-busy="true"`, `aria-label="Memuat halaman Prediksi Saku"`). |
| `frontend/components/app-shell.tsx` | **Modify** | Add `{ href: "/forecast", label: "Prediksi" }` to `USER_PORTAL_NAV_ITEMS` (user portal only). |
| `frontend/app/(user)/page.tsx` | **Modify** | Add concise Dashboard CTA link to `/forecast` (strictly preserving untouched PH-02 code and L323). |
| `frontend/tests/portal-forecast.test.mjs` | **Create** | Tier 1 tests: schema guards, API client/headers/`no-store`, form parser/spoofing strip, fail-closed auth/consent, action-core, error normalization (`401`/`404`/`409`/`422`), pure view helpers (incl. `REM-01` & `REM-02` suppression states) & DI loader. |
| `frontend/tests/portal-forecast-dom.test.mjs` | **Create** | Tier 2 DOM tests (reusing existing `jsdom` + `@testing-library/react`): eligible `HIGH`/`MEDIUM`/`LOW`, `INSUFFICIENT`, **`REM-03` regression (`cur >= 5, prev < 5` → projections & trend suppressed, actuals & quality displayed)**, `REM-02` Case A (`NEW_BASELINE` with projections) & Case B (`current_ma7 == 0` → projections suppressed, actuals & quality displayed), actual-vs-estimate labels, `as_of_date`/`algorithm_version`/assumptions disclosure, `useActionState` pending/duplicate-click/success/error, empty periods, empty history, `loadError`, `ForecastLoading`. |
| `frontend/tests/smoke.test.mjs` | **Modify** | Enforce `/forecast` route presence, `import "server-only"` on `forecast-loader.ts`, zero client imports of server loaders, and admin portal isolation. |

### 5.4 Flutter Android (Stage 3 — `F4-02` Mobile, `0` New Dependencies)
| File | Action | Purpose |
|---|---|---|
| `lib/features/financial/models/financial_models.dart` | **Modify** | Add immutable `ForecastResult`, `ForecastDataQuality`, `ForecastTrendStatus`, and safe JSON parsers (integer Rupiah strict; nullable projection/trend fields). |
| `lib/features/financial/data/sakuva_financial_api.dart` | **Modify** | Add `runForecast`, `getLatestForecast`, `listForecastHistory`, `getForecastTrends`. |
| `lib/features/forecast/forecast_presenter.dart` | **Create** | Pure presentation mapper: data-quality badge/copy, actual-vs-estimate labels, `REM-01`/`REM-02` ineligible & zero-baseline explanations, Rupiah/runway/`WIB` formatting. |
| `lib/features/forecast/forecast_controller.dart` | **Create** | `ChangeNotifier` with monotonic load/run tokens (preventing stale overwrite & stuck loading states), period & `as_of_date` selection (Asia/Jakarta today default), `404` empty-forecast state, and error handling. |
| `lib/features/forecast/forecast_page.dart` | **Create** | Material 3 screen reusing locked SAKUVA theme tokens (zero hard-coded colors), `44dp+` touch targets, visually & textually distinct **Data Aktual** vs **Estimasi Prediksi** cards, data quality + `as_of_date` + `algorithm_version` + assumptions disclosure, loading/empty/insufficient/`REM-01`/`REM-02`/error/history states. |
| `lib/features/dashboard/dashboard_page.dart` | **Modify** | Add **"Prediksi Saku"** CTA navigating to `/app/forecast` (alongside existing Ritme Saku CTA). |
| `lib/app/router.dart` | **Modify** | Register `/app/forecast` inside authenticated consent-gated `ShellRoute` (highlighting Dashboard tab 0; preserving all `5` bottom navigation tabs unchanged). |
| `test/features/forecast/forecast_page_test.dart` | **Create** | Widget & controller tests: eligible forecast (`HIGH`/`MEDIUM`/`LOW`), `INSUFFICIENT`, **`REM-03` regression (`cur >= 5, prev < 5` → projections & trend suppressed, actuals & quality shown)**, `REM-02` Case A (`NEW_BASELINE`) & Case B (`current_ma7 == 0` → projections suppressed, actuals & quality shown), `budget_total == null`, `409` conflict error, empty periods, `404` empty state, race-safe period switch during active `runForecast`, actual-vs-estimate label assertions. |
| `test/features/forecast/forecast_router_test.dart` | **Create** | Router & Dashboard CTA navigation tests verifying `/app/forecast` auth/consent protection and 5-tab preservation. |

---

## 6. Implementation Sequence & Verification Boundaries (`REM-05`)

### 6.1 Ordered Implementation Sequence
Execution proceeds strictly stage-by-stage only after explicit Project Owner approval of Plan `013` Revision `1` and confirmation of `P4-D03`–`P4-D09`:

1. **Stage 1 (`F4-01` — Backend & Local pgTAP RLS):** Implement Section 5.1 & 5.2 files, reconcile engine math and `REM-01`/`REM-02`/`REM-03` behavior, and pass all Stage 1 mandatory verification gates.
2. **Stage 2 (`F4-02` Web — Next.js `/forecast`):** Implement Section 5.3 files (including both Tier 1 & Tier 2 DOM tests) and pass all Stage 2 mandatory verification gates sequentially.
3. **Stage 3 (`F4-02` Mobile — Flutter `/app/forecast`):** Implement Section 5.4 files and pass all Stage 3 mandatory verification gates.
4. **Stage 4 (Cross-Stack Preservation & Closeout Evidence):** Complete full Git hygiene and 71-entry working-tree preservation audit and deliver final execution report.

### 6.2 Mandatory Implementation Verification (Required for PH-04 Completion)
All items below are mandatory prerequisites for claiming `PH-04` implementation complete:

| Verification Category | Exact Commands / Checks | Passing Gate |
|---|---|---|
| **Backend unit, integration & regression** | `$env:PYTHONPATH="backend"; python -m pytest backend\tests -q` | All `92` existing + new `test_forecast_engine.py` & `test_forecast.py` tests `PASS` (`0` failed). |
| **Database & pgTAP RLS (local only)** | Local `127.0.0.1:55422`: `supabase test db` & `supabase db lint --schema public` | `87` prior + new `ph04_forecast_rls_test.sql` assertions `PASS`; `0` schema lint errors; `0` remote DB ops. |
| **API contract & OpenAPI verification** | OpenAPI `3.1.0` JSON/$ref validation + `46/67` live-op parity check | `PASS`; `46` implemented contract-matched ops (`4` new `/forecast/*` ops), `0` unmatched live ops. |
| **Auth, authorization & runtime probe** | `SERVICE_ROLE_REFS=0` audit + local Uvicorn unauthenticated `401` probe on `/api/v1/forecast/{run,latest,history,trends}` + integration User A/B & Admin `403` tests | `4/4` endpoints return HTTP `401 UNAUTHORIZED` (`ErrorEnvelope`), clean server shutdown, `SERVICE_ROLE_REFS=0`. |
| **Frontend Tier 1 & Tier 2 tests** | `npm --prefix frontend test` | All `77` existing + new `portal-forecast.test.mjs` (Tier 1) & `portal-forecast-dom.test.mjs` (Tier 2) tests `PASS`, `0` skipped. |
| **Frontend static & production build** | Sequential: `npm --prefix frontend run typecheck`, `npm --prefix frontend run lint`, `npm --prefix frontend run build` (`next build --webpack`) | `tsc --noEmit` `0` errors; `eslint .` `0` errors / `0` warnings; `next build --webpack` `exit 0` with dynamic `ƒ /forecast`. |
| **Flutter automated checks** | `dart format --output=none --set-exit-if-changed lib test`, `flutter analyze --no-pub`, `flutter test --no-pub` | `0` format changes; `0` analyzer issues; all `206` existing + new forecast widget/router tests `PASS`. |
| **Git diff & working-tree preservation** | `git diff --check`, `git diff --cached --name-only`, SHA-256 audit against 71-entry pre-execution baseline | `exit 0`; `0` staged files; all unrelated entries in the 71-entry baseline byte-for-byte unchanged. |

### 6.3 Optional / Separately Authorized Verification (Not a Default Prerequisite)
- **Physical Android Device UAT** and **Live Android Emulator / Browser E2E** against local FastAPI + local Supabase (`127.0.0.1:55421`/`55422`) are **optional / separately authorized verification** activities.
- Physical-device UAT is **not** a default prerequisite for completing `PH-04` implementation unless a specific implementation requirement makes it mandatory and the Project Owner explicitly approves that requirement.

---

## 7. Security, Privacy & Risk Register

| Risk | Mitigation |
|---|---|
| **Invalid projections emitted when previous window has `< 5` confirmed days (`REM-01`)** | Enforce single explicit two-window gate `cur >= 5 and prev >= 5` before computing any projection or trend; prove suppression with mandatory `REM-03` regression tests across backend, Next.js, and Flutter. |
| **Zero-baseline division by zero or misleading Rp0 projections (`REM-02`)** | Guard `previous_ma7 == 0` → `NEW_BASELINE` + `trend_change_percent = None`; guard `current_ma7 == 0` → all 4 projection fields `None` while preserving actuals & `data_quality` without introducing unnecessary enums. |
| **Double-counting detail vs. `DAILY_SUMMARY` or treating `UNKNOWN`/`INCOMPLETE` as `Rp0`** | Reuse `_index_and_validate_ledger()` from `financial_aggregator.py` (fail closed → `409 Conflict`, zero persisted rows) and whitelist only `COMPLETE`, `NO_SPENDING`, `DAILY_SUMMARY` in window denominators. |
| **Rounding drift or floating-point Rupiah corruption** | Use exact `fractions.Fraction` intermediate arithmetic; round only at output serialization; reconcile exact 10-decimal output on eligible Forecast 1. |
| **Fixture/doc divergence on Forecast 3 (`REM-03`)** | Explicitly separate mathematical formula verification from product-level eligibility; never silently modify `f1-02-core.json`; gate any fixture/doc update under explicit `P4-D09`. |
| **Users confusing estimates with actual balances** | Dedicated **Data Aktual** vs **Estimasi Prediksi** visual & textual sections (never color alone), disclosing `data_quality`, `as_of_date`, `algorithm_version`, and `assumptions` in supportive Indonesian copy. |
| **Cross-user data leakage or admin access to personal forecasts** | Verified caller JWT + request-scoped PostgREST forwarding + `forecast_runs` RLS (`auth.uid() = user_id`) + composite FK `(period_id, user_id)` + explicit non-admin enforcement (`403`) + pgTAP & integration tests. |
| **Working-tree disturbance across 71 existing entries (`REM-04`)** | Capture all 71 entries + SHA-256 pre-execution (including Plan 013), edit only approved target paths, verify all unrelated entries remain intact with `0` staged/committed files. |

---

## 8. Measurable Acceptance Criteria

`PH-04` (`F4-01` & `F4-02`) implementation is complete when all mandatory criteria below pass with recorded command outputs (optional physical-device UAT excluded by default per `REM-05`):

1. **Strict Two-Window & Zero-Baseline Rule Compliance (`REM-01`, `REM-02`, `REM-03`):**
   - `test_forecast_engine.py` matches eligible Forecast 1 (`80000000-...-0001`) to 10 decimal places and `INSUFFICIENT` Forecast 2 (`80000000-...-0002`) identically.
   - Mandatory `REM-03` regression test proves that a dataset with `>= 5` confirmed current-window days and `< 5` confirmed previous-window days (including Forecast 3's exact inputs) suppresses all 4 projection fields and trend calculation (`trend_status = "INSUFFICIENT_HISTORY"`, `trend_change_percent = null`), preserves valid actuals, and preserves current-window `data_quality`.
   - Deterministic tests verify `REM-02` Case A (`previous_ma7 == 0`, `current_ma7 > 0` → `NEW_BASELINE`, `trend_change_percent = null`, projections emitted when `REM-01` met) and Case B (`current_ma7 == 0` → all 4 projection fields `null`, actuals & `data_quality` preserved, zero new enums).
   - Deterministic tests verify `COMPLETE`, `NO_SPENDING`, `DAILY_SUMMARY`, `INCOMPLETE`/`UNKNOWN` exclusion (never `Rp0`), negative-balance runway clamp (`0.0`), missing budget (`budget_total = null`), and fail-closed `409 Conflict` with zero persisted rows.
2. **Backend API, Contract & Local RLS Integrity:**
   - All 4 `/api/v1/forecast/*` endpoints pass integration, ownership/RLS, and admin-denial (`403`) tests; `pytest backend\tests -q` passes with `0` failures.
   - OpenAPI `3.1.0` & `46/67` parity check passes; `SERVICE_ROLE_REFS=0`; local Uvicorn `401` probe passes `4/4`.
   - Local Supabase (`127.0.0.1:55422`) `supabase test db` passes all prior + new `ph04_forecast_rls_test.sql` assertions and `supabase db lint --schema public` reports `0` errors (`0` remote DB ops).
3. **Web Integration & Tier 1/Tier 2 Automated Coverage:**
   - Next.js `/forecast` passes `npm --prefix frontend test` (all prior `77` + new Tier 1 & Tier 2 `jsdom`/`useActionState` tests, including `REM-01`/`REM-02`/`REM-03` DOM assertions, `0` skipped), `typecheck` (`0` errors), `lint` (`0` errors/`0` warnings), and `next build --webpack` (`exit 0`, dynamic `ƒ /forecast`) with `0` new dependencies.
4. **Flutter Integration & Theme Compliance:**
   - Flutter `/app/forecast` passes `dart format` (`0` changed), `flutter analyze --no-pub` (`0` issues), and `flutter test --no-pub` (all prior `206` + new widget/router tests, including `REM-01`/`REM-02`/`REM-03` UI assertions), preserving all `5` bottom navigation tabs, `ChangeNotifier` architecture, zero hard-coded colors, and explicit actual-vs-estimate disclosure.
5. **Working-Tree Preservation & Governance (`REM-04`):**
   - `git diff --check` exits `0`, `0` staged files, `0` commits/pushes, all unrelated entries from the 71-entry baseline verified unchanged by SHA-256, and `docs/DEVELOPMENT_ROADMAP.md` untouched until separately authorized closeout.

---

## 9. Approval & Revision History

| Revision | Date | Status | Summary |
|---|---|---|---|
| `0` | `2026-11-30` | `SUPERSEDED` | Initial bounded `PH-04` (`F4-01` / `F4-02`) implementation plan reconciling `TDD §7`, `contracts/openapi.json`, `contracts/fixtures/f1-02-core.json`, existing DB schema/RLS, and Backend/Next.js/Flutter architecture. |
| `1` | `2026-11-30` | `PENDING_APPROVAL` | Addressed all five Project Owner review remediations: `REM-01` (strict two-window `>= 5`-day eligibility suppressing projections & trends if either window has `< 5` days), `REM-02` (zero previous baseline `NEW_BASELINE` + zero current baseline projection suppression without new enums), `REM-03` (separated mathematical fixture checks from product eligibility + mandatory `cur >= 5, prev < 5` regression requirement + explicit `P4-D09` fixture/doc governance), `REM-04` (corrected 71-entry working-tree baseline including Plan 013 itself), and `REM-05` (separated mandatory automated verification from optional physical-device UAT). |

### Owner Approval Record
- **Decision:** *(Pending explicit Project Owner approval naming Plan ID `013` Revision `1` and confirming `P4-D03`–`P4-D09`)*
- **Timestamp:** *(Not yet approved)*
- **Approval Wording:** *(Not yet approved)*
- **Current Implementation Status:** `NOT_AUTHORIZED`
