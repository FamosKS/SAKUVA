# SAKUVA — PH-03 (`F3-02` — Ritme Saku) Read-Only Assessment & Implementation Plan

> **Execution mode:** Strictly read-only investigation and planning. Zero files modified, zero migrations created, zero dependencies installed, zero Git mutations performed; all `18` previously excluded working-tree entries remain untouched on `feature/f1-03-database-foundation` @ `320dcd0`.

---

## 1. Scope and Objective

- **Target Task:** `F3-02` — **Financial Behavior Intelligence Engine ("Ritme Saku")**, the sole remaining P0 task in **PH-03** (since `F3-01` Daily Tracking & Daily Summary was pulled into and implemented during `PH-02` per approved `P11-D01` Option A).
- **Objective:** Implement a configurable, versioned, explainable, deterministic rule-based behavior engine that analyzes a user's financial period ledger, persists deduplicated insights with metric snapshots and supportive Indonesian recommendations, exposes the three locked `/api/v1/intelligence/behavior/*` endpoints, and surfaces explainable insight views on Next.js and Flutter.
- **Explicit Out-of-Scope Boundaries:**
  - `F4-01` / `F4-02` Forecasting Engine ("Prediksi Saku", `/api/v1/forecast/*`) — `PH-04`.
  - `F5-01` Contextual learning rule-to-content mapping (`/api/v1/learning/*`) — `PH-05`.
  - `F5-02` Admin behavior-rule management (`/api/v1/admin/behavior-rules/{key}`) — `PH-05`.
  - Background workers, queues, or ML/GenAI advice (prohibited by `AGENTS.md` §3, §15).

---

## 2. Existing Implementation Baseline (Verified Facts)

| Layer | Existing Fact (Independently Verified) | Reusable by `F3-02`? |
|---|---|---|
| **FastAPI Backend** | `39` live routes (`PH-01`–`PH-02D`). **Zero** behavior-engine modules, routers, schemas, repositories, or tests exist yet (`0` `/api/v1/intelligence/*` routes). | Reuse [deps.py](file:///d:/Flutter/sakuva/backend/app/api/deps.py) (`get_principal`, `get_postgrest_client`, `get_pagination_params`), [postgrest.py](file:///d:/Flutter/sakuva/backend/app/core/postgrest.py) (`get`/`post`/`patch`), [errors.py](file:///d:/Flutter/sakuva/backend/app/core/errors.py), [pagination.py](file:///d:/Flutter/sakuva/backend/app/schemas/pagination.py), [repositories/dashboard.py](file:///d:/Flutter/sakuva/backend/app/repositories/dashboard.py) (`load_period_ledger`), and [services/financial_aggregator.py](file:///d:/Flutter/sakuva/backend/app/services/financial_aggregator.py) (`PeriodLedgerInput`, `_index_and_validate_ledger`, `compute_budget_statuses`, `jakarta_today`). |
| **Supabase PostgreSQL & RLS** | Both `public.behavior_rules` (`id, rule_key unique, parameters jsonb, version text, is_active boolean`) and `public.behavior_insights` (`id, user_id, rule_id, period_id, severity, status, metric_snapshot jsonb, fingerprint text, generated_at timestamptz`, composite FK `(period_id, user_id) -> financial_periods`, index `(user_id, period_id)`) **already exist** in [202611190001](file:///d:/Flutter/sakuva/supabase/migrations/202611190001_create_sakuva_core_schema.sql#L159-L180). RLS policies `behavior_rules_active_read`, `behavior_rules_admin_all`, and `behavior_insights_owner_all` + `behavior_rules_admin_audit` trigger **already exist** in [202611190002](file:///d:/Flutter/sakuva/supabase/migrations/202611190002_enable_sakuva_rls.sql#L83-L151) and [202611190003](file:///d:/Flutter/sakuva/supabase/migrations/202611190003_add_database_mechanisms.sql#L477-L478). | **Two critical DB gaps discovered:** (1) **`0` rows are seeded in `public.behavior_rules`** (neither `seed.sql` nor any migration inserts rules; normal users cannot insert due to RLS); (2) **no `UNIQUE` index on `behavior_insights(user_id, fingerprint)`** exists yet to prevent concurrent duplicate insights. |
| **OpenAPI Contract & Fixtures** | All `3` `Insights` endpoints (`POST /intelligence/behavior/analyze`, `GET /intelligence/behavior/insights`, `PATCH /intelligence/behavior/insights/{id}`) and schemas (`Insight`, `BehaviorAnalysisRequest`, `InsightStatusUpdate`, `InsightEnvelope`, `InsightListEnvelope`) **already exist** in [contracts/openapi.json](file:///d:/Flutter/sakuva/contracts/openapi.json#L1147-L1242). Synthetic fixture examples exist in [f1-02-core.json](file:///d:/Flutter/sakuva/contracts/fixtures/f1-02-core.json#L503-L535). | Ready to implement directly against OpenAPI `3.1.0` (minor additive error-response alignment noted in Section 6). |
| **Frontend (Next.js & Flutter)** | Both clients already have authenticated API transports ([frontend/lib/api/server.ts](file:///d:/Flutter/sakuva/frontend/lib/api/server.ts), [lib/core/network/sakuva_api_client.dart](file:///d:/Flutter/sakuva/lib/core/network/sakuva_api_client.dart)) and fail-closed consent gates. Neither has `/insights` routes or UI yet. | Ready for thin Stage 2 (Web) & Stage 3 (Flutter) UI integration after backend stabilizes. |

---

## 3. Requirements, Source References & Rule Candidates Analysis

### Authoritative Sources Inspected
- **Roadmap:** [docs/DEVELOPMENT_ROADMAP.md](file:///d:/Flutter/sakuva/docs/DEVELOPMENT_ROADMAP.md#L72-L81) (`PH-03`, `F3-02` `L144`, open threshold blocker `L171`).
- **BRD:** [docs/BRD.md](file:///d:/Flutter/sakuva/docs/BRD.md#L48) (`§6`, `L159`, `L298` — configurable rule-based Behavior Engine).
- **PRD:** [docs/PRD.md](file:///d:/Flutter/sakuva/docs/PRD.md#L202-L203) (`FR-13` Behavior Engine, `FR-14` Insight Detail, `§4.4`, `§6` `L229–L230`).
- **TDD:** [docs/TDD.md](file:///d:/Flutter/sakuva/docs/TDD.md#L436-L491) (`§6`, `§6.1` Formulas, `§6.2` Example Config, `§6.3` Insight Lifecycle, `§11.1` Unit Tests `BE-01`–`BE-07`).
- **Design System:** [docs/SAKUVA_Design_System_v1.0.md](file:///d:/Flutter/sakuva/docs/SAKUVA_Design_System_v1.0.md#L308) (`§2.3` Behavior insight card, `§2.7` `L377–L379` 5-part explanation structure, `§3.3` non-judgmental brand voice).
- **Contract & Fixtures:** [contracts/openapi.json](file:///d:/Flutter/sakuva/contracts/openapi.json#L1147-L1242), [L4163-L4256](file:///d:/Flutter/sakuva/contracts/openapi.json#L4163-L4256), [f1-02-core.json](file:///d:/Flutter/sakuva/contracts/fixtures/f1-02-core.json#L503-L535).

### Rule Candidates Assessment (Documented vs. Unspecified)

> **Rule Key Naming Finding:** The candidate `CATEGORY_SPIKE` is formally named **`CATEGORY_SPENDING_SPIKE`** in [docs/TDD.md](file:///d:/Flutter/sakuva/docs/TDD.md#L444) (`L444`, `L472`). All three documented rule keys are `BUDGET_EXCEEDED`, `HIGH_SPENDING_PACE`, and `CATEGORY_SPENDING_SPIKE`.

#### 1. `BUDGET_EXCEEDED`
- **Business meaning (Documented — `PRD FR-13`, `TDD §6`):** Detects when actual spending reaches or exceeds a configured positive budget for the evaluated period.
- **Trigger condition & formula (Documented — `TDD §6 L442, §6.1 L450-L460`):** Guarded by `budget_amount > 0` (no division by zero when budget is `0` or unconfigured, `BE-06`). Trigger when `actual_spending >= budget_amount` (i.e., `utilization = actual_spending / budget_amount >= threshold`, default `threshold = 1.0`). Takes precedence over `HIGH_SPENDING_PACE` (`if ... elif`) for the same budget scope.
- **Required inputs:** Caller `Period`, `budgets`, `expense_transactions`, `daily_expense_summaries`, `daily_tracking_status` (via fail-closed `PeriodLedgerInput`), and active `behavior_rules` row (`BUDGET_EXCEEDED`).
- **Evaluation frequency:** On-demand via `POST /api/v1/intelligence/behavior/analyze` (no background scheduler in MVP).
- **Output format:** `Insight` with `rule_key = "BUDGET_EXCEEDED"`, `severity = "CRITICAL"`, `status = "ACTIVE"`, `rule_version`, `fingerprint`, `generated_at`, `recommendation` (non-judgmental Indonesian copy), and `metric_snapshot` (`actual_spending`, `budget_amount`, `utilization`, `threshold`, `scope`/`category_id`, `as_of_date`, `period_start`, `period_end`).
- **Edge cases & test scenarios (`TDD §11.1`):** `BE-01` (`actual < budget` → no insight), `BE-02` (`actual == budget` → triggers), `BE-03` (`actual > budget` → triggers), `BE-06` (`budget == 0` or missing → no division by zero, no insight), `BE-07` (`is_active = false` → skipped), detail + summary conflict → fail closed `409`.
- **Unspecified gaps requiring owner confirmation:** (a) Confirm whether `BUDGET_EXCEEDED` evaluates **both** total-period budget (`category_id IS NULL`) and per-category budgets (`category_id IS NOT NULL`), and (b) whether `elapsed_days > 0` guard in `TDD §6.1 L454` applies before `period.start_date`.

#### 2. `HIGH_SPENDING_PACE`
- **Business meaning (Documented — `PRD FR-13, §6`, `TDD §6`):** Warns when cumulative spending progress outpaces elapsed time in the financial period by at least a configurable percentage-point gap, once enough of the period has elapsed.
- **Trigger condition & formula (Documented — `TDD §6 L443, §6.1 L450-L460`):**
  - `spending_ratio = actual_spending / budget_amount`
  - `time_ratio = elapsed_days / total_days`
  - `pace_gap = spending_ratio - time_ratio`
  - Guarded by `budget_amount > 0`, `elapsed_days > 0`, NOT already `BUDGET_EXCEEDED` (`elif`), `time_ratio >= minimum_elapsed_ratio`, and `pace_gap >= threshold_gap`.
- **Threshold conflict discovered (Requires Owner Decision):**
  - [docs/TDD.md](file:///d:/Flutter/sakuva/docs/TDD.md#L450) & [§6.2 L470](file:///d:/Flutter/sakuva/docs/TDD.md#L470): `threshold_gap = 0.20`, `minimum_elapsed_ratio = 0.20`, `severity = "WARNING"`.
  - [f1-02-core.json](file:///d:/Flutter/sakuva/contracts/fixtures/f1-02-core.json#L529): synthetic example uses `threshold_gap = 0.10`, `minimum_elapsed_ratio = 0.20`.
- **Required inputs, evaluation frequency & output:** Same period ledger + `as_of_date` (`Asia/Jakarta`), on-demand via `POST /analyze`, `severity = "WARNING"`, `metric_snapshot` matching [f1-02-core.json](file:///d:/Flutter/sakuva/contracts/fixtures/f1-02-core.json#L512-L517) (`spending_ratio`, `time_ratio`, `pace_gap`, `threshold_gap`, `minimum_elapsed_ratio`, `elapsed_days`, `total_days`, `actual_spending`, `budget_amount`, `category_id`).
- **Edge cases & test scenarios (`TDD §11.1`):** `BE-04` (`pace_gap < threshold_gap` → no insight), `BE-05` (`pace_gap >= threshold_gap` and `time_ratio >= minimum_elapsed_ratio` → triggers), early period (`time_ratio < minimum_elapsed_ratio` → suppressed), `actual >= budget` → emits `BUDGET_EXCEEDED` only (not both), `BE-06` (no/zero budget), `BE-07` (inactive rule), ended period (`as_of_date > end_date` → `time_ratio = 1.0`).
- **Unspecified gaps requiring owner confirmation:** (a) Canonical default `threshold_gap` (`0.20` per TDD vs. `0.10` per fixture), (b) total-period vs. per-category scope, (c) inclusive `elapsed_days` formula (`min(as_of_date, end_date) - start_date + 1`, `0` if `as_of_date < start_date`).

#### 3. `CATEGORY_SPENDING_SPIKE`
- **Business meaning (Documented — `PRD FR-13`, `TDD §6 L444, §6.1 L462`):** Detects a meaningful increase in a category's recent daily average spending compared to its previous baseline window when sufficient confirmed history exists.
- **Documented parameters (`TDD §6.2 L472-L475`):** `increase_threshold: 0.30` (+30%), `min_previous_daily_average: 10000` (`Rp10.000`/day), `severity: "WARNING"`, `version: 1`.
- **Documented guards (`TDD §6.1 L462, §6.3 L490`, `AGENTS.md §6`):** If `previous_average == 0`, never divide by zero (report `NEW_BASELINE` / no spike insight). Do not present a single extreme transaction as a permanent behavior change.
- **Unspecified specifications (MUST NOT INVENT — Require Owner Decision before implementation):**
  1. **Window length & confirmed-day minimum:** `TDD §6` requires *"kedua window harus memiliki data cukup"* without naming exact day counts. **Recommendation:** Reuse `TDD §7`'s 7 completed calendar days before `as_of_date` (`current = [as_of-7 .. as_of-1]`, `previous = [as_of-14 .. as_of-8]`) with `>= 5` confirmed days in each window, evaluated strictly within the requested `period_id` (`TDD §6 L438`).
  2. **`DAILY_SUMMARY` interaction for category averages:** `daily_expense_summaries` have no `category_id`. **Recommendation:** For category-level averages, count only `COMPLETE` (category detail sum on that date, `0` if category had no expense that day) and `NO_SPENDING` (`0`) days as confirmed category observations; exclude `DAILY_SUMMARY`, `UNKNOWN`, and `INCOMPLETE` days from category-window denominators so uncategorized summaries never falsely dilute category averages to `Rp0`.
  3. **Single-transaction / anomaly guard:** Confirm whether `CATEGORY_SPENDING_SPIKE` also requires a minimum number of active spending days in the current window (e.g., `>= 2` days with expense `> 0` in that category, configurable via `min_current_spending_days`) or relies solely on window average + informative non-judgmental wording.
  4. **Exact trigger formula:** Confirm `(current_avg - previous_avg) / previous_avg >= increase_threshold` AND `previous_avg >= min_previous_daily_average`.

---

## 4. Proposed Implementation Sequence

1. **Resolve Owner Decisions (`P3-D01`–`P3-D06`, Section 8)** and obtain explicit operational authorization for the local forward-only migration (`M-05`, seeding `public.behavior_rules` + partial unique fingerprint index) and local Supabase verification (`supabase db reset` + pgTAP).
2. **Stage 1A — Database Migration & Local pgTAP Verification (`M-05`, gated by separate migration/Supabase auth):**
   - Create forward-only migration seeding the `3` active MVP rules (`BUDGET_EXCEEDED`, `HIGH_SPENDING_PACE`, `CATEGORY_SPENDING_SPIKE`) idempotently with deterministic UUIDs and adding a partial unique index on `public.behavior_insights(user_id, fingerprint) where status = 'ACTIVE'`.
   - Add pgTAP assertions verifying `authenticated` read-only on active rules, `behavior_insights` owner-only RLS, admin denial on personal insights, and duplicate active fingerprint prevention.
3. **Stage 1B — Pure Deterministic Behavior Engine (`backend/app/services/behavior_engine.py`) + Unit Tests (TDD):**
   - Implement pure, side-effect-free rule evaluators consuming `PeriodLedgerInput` + active `BehaviorRuleConfig`s + `as_of_date` (`Asia/Jakarta`).
   - Enforce `_index_and_validate_ledger()` fail-closed conflict checks, deterministic fingerprint generation (`f"{user_id}:{period_id}:{rule_key}:{category_id or 'TOTAL'}"`), zero-budget/zero-baseline/inactive-rule guards, and supportive Indonesian `recommendation` templates.
   - Cover all `TDD §11.1` unit tests (`BE-01`–`BE-07`) plus `CATEGORY_SPENDING_SPIKE`, fingerprint stability, and lifecycle transitions (`ACTIVE` update, auto-`RESOLVED`, `DISMISSED` preservation).
4. **Stage 1C — Repository, Service & FastAPI Router (`/api/v1/intelligence/behavior/*`) + Integration Tests:**
   - Implement `schemas/behavior.py`, `repositories/behavior.py` (caller-JWT PostgREST reads on `behavior_rules` + CRUD/upsert on `behavior_insights`), `services/behavior.py` (orchestrating `load_period_ledger` → `evaluate_behavior_rules` → upsert active / auto-resolve cleared), and thin `api/v1/behavior.py` router wired in `main.py`.
   - Extend `SyntheticPostgRESTStore` with `behavior_rules` and `behavior_insights` tables; write integration tests covering full `POST /analyze`, `GET /insights` (pagination + `period_id` filter), `PATCH /insights/{id}` (`RESOLVED`/`DISMISSED`), User A/B isolation, Admin denial on personal insights, deactivated-rule resilience, and `f1-02-core.json` alignment.
5. **Stage 2 — Next.js User Portal Insights View (`/insights`):**
   - Add `Insight` types/guards in `frontend/schemas/financial.ts`, server-only operations in `frontend/lib/portal/api.ts` & `actions-core.ts`, fail-closed `force-dynamic` route `frontend/app/(user)/insights/{page.tsx,actions.ts}` ("Ritme Saku" trigger analyze, insight cards showing severity, triggering metric, threshold, period, analysis time, and recommendation, plus Resolve/Dismiss Server Actions), and navigation link strictly scoped to `role === "user"` in `AppShell`.
6. **Stage 3 — Flutter Android Insights View (`/app/insights` or Dashboard/Tracking entry):**
   - Add `Insight` models & endpoints in `sakuva_financial_api.dart`, `InsightsController` (`ChangeNotifier`, disposal-safe single-flight analyze/update), `InsightsPage` (Material 3 `SakuvaTheme`, `>= 44dp` touch targets, non-judgmental copy), router integration (preserving `<= 5` bottom nav destinations per Design System §2.6), and `MockClient` widget/unit tests.

---

## 5. Files / Modules Expected to Change

- **Database (Stage 1A — requires separate migration authorization):**
  - Create: `supabase/migrations/<timestamp>_seed_behavior_rules_and_insight_index.sql` (`M-05`)
  - Create: `supabase/tests/ph03_behavior_migrations_test.sql`
- **Backend (Stage 1B–1C):**
  - Create: `backend/app/schemas/behavior.py`, `backend/app/repositories/behavior.py`, `backend/app/services/behavior_engine.py`, `backend/app/services/behavior.py`, `backend/app/api/v1/behavior.py`
  - Modify: `backend/app/main.py` (mount `behavior_router` under `/api/v1`), `backend/app/services/financial_aggregator.py` (only if exporting a small shared confirmed-day helper; zero changes to existing totals)
  - Tests: `backend/tests/unit/test_behavior_engine.py`, `backend/tests/integration/test_behavior_insights.py`; modify `backend/tests/support/synthetic_postgrest.py`, `backend/tests/test_app_startup.py` (`39 → 42` live routes)
- **OpenAPI (optional additive sync if approved):**
  - Modify (only if approved): `contracts/openapi.json` (add `404`/`409` responses on `POST /intelligence/behavior/analyze` if desired)
- **Next.js Web (Stage 2):**
  - Modify: `frontend/schemas/financial.ts`, `frontend/lib/portal/api.ts`, `frontend/lib/portal/actions-core.ts`, `frontend/components/app-shell.tsx`, `frontend/tests/smoke.test.mjs`
  - Create: `frontend/app/(user)/insights/{page.tsx,actions.ts}`, `frontend/tests/portal-insights.test.mjs`
- **Flutter Android (Stage 3):**
  - Modify: `lib/features/financial/models/financial_models.dart`, `lib/features/financial/data/sakuva_financial_api.dart`, `lib/app/router.dart`
  - Create: `lib/features/insights/{insights_controller.dart,insights_page.dart}`, `test/features/insights/insights_page_test.dart`

---

## 6. Database and API Impact

### Database Impact
- **No new tables needed** (`public.behavior_rules` and `public.behavior_insights` already exist with RLS enabled).
- **Recommended minimal forward-only migration (`M-05`):**
  1. **Seed 3 active default `public.behavior_rules` rows** (`on conflict (rule_key) do nothing`, `version = '1'`, `is_active = true`) so local and future remote environments have active rules without requiring admin manual seeding or synthetic `seed.sql`.
  2. **Add partial unique index** `create unique index if not exists behavior_insights_owner_active_fingerprint_uidx on public.behavior_insights(user_id, fingerprint) where status = 'ACTIVE';` to enforce deduplication at the DB layer under concurrent `POST /analyze` requests.
- **Zero-migration column compatibility (Technical Recommendation):**
  - `behavior_rules.version` (`text`) ↔ OpenAPI `integer >= 1`: seed numeric string `'1'` and validate/cast to `int` in FastAPI.
  - `behavior_insights` lacks dedicated `rule_key`, `rule_version`, and `recommendation` columns: store `rule_key`, `rule_version`, `threshold`, and `recommendation` inside `metric_snapshot` JSONB (and map them cleanly onto OpenAPI `Insight` fields), guaranteeing historical insights remain readable even if an admin later deactivates a rule (`behavior_rules_active_read` hides inactive rules from normal users).

### API Impact
- **Exact OpenAPI endpoints implemented (`3` ops, total live routes `39 → 42` of `67`):**
  - `POST /api/v1/intelligence/behavior/analyze` (`{ period_id }` → `200 InsightListEnvelope`)
  - `GET /api/v1/intelligence/behavior/insights` (`page`, `page_size`, `period_id` → `200 InsightListEnvelope`)
  - `PATCH /api/v1/intelligence/behavior/insights/{id}` (`{ status: "RESOLVED" | "DISMISSED" }` → `200 InsightEnvelope`)
- **Zero breaking contract changes.** Optional additive OpenAPI update: declare `404` (non-owned/missing `period_id`) and `409` (detail-vs-summary integrity conflict) on `POST /intelligence/behavior/analyze`.

---

## 7. Testing and Acceptance Criteria

### Automated Tests Required
- **Database (`M-05`, local Supabase only):** `supabase db reset`, `supabase test db` (existing `70` + new `ph03_behavior_migrations_test.sql` pgTAP assertions), `supabase db lint --schema public`.
- **Backend Unit (`test_behavior_engine.py`):** Deterministic matrix covering `BE-01` through `BE-07` (`TDD §11.1`), `CATEGORY_SPENDING_SPIKE` (spike triggered, below threshold, below `min_previous_daily_average`, `previous_avg == 0` → no division by zero, `< 5` confirmed days → suppressed, `DAILY_SUMMARY`/`UNKNOWN`/`INCOMPLETE` exclusion, one-off transaction guard), `BUDGET_EXCEEDED` vs. `HIGH_SPENDING_PACE` mutual exclusion, and manual hand-calculated fixture reconciliation.
- **Backend Integration (`test_behavior_insights.py`):** Full `POST /analyze` → `GET /insights` → re-analyze idempotency (updates active snapshot, `0` duplicates) → spending corrected/budget raised auto-`RESOLVED` → `PATCH /insights/{id}` (`RESOLVED`/`DISMISSED`) → User A/B isolation (`404`/empty list) → Admin denied personal insights → deactivated rule hides rule from analysis while preserving existing insight readability → `401`/`404`/`409`/`422` `ErrorEnvelope` consistency.
- **Frontend (Stage 2 & 3):** Next.js `npm test` + `typecheck` + `lint` (including mocked Server Action auth/consent/resolve/dismiss tests); Flutter `dart format` + `dart analyze` + `flutter test` (`MockClient` controller/widget tests verifying metric, threshold, period, analysis time, recommendation, and `>= 44dp` targets).

### Acceptance Criteria (`F3-02` Done When)
1. All `3` configurable rules (`BUDGET_EXCEEDED`, `HIGH_SPENDING_PACE`, `CATEGORY_SPENDING_SPIKE`) execute deterministically from DB-stored active `behavior_rules`, skip inactive rules, and never divide by zero or fail open on conflicting daily data.
2. Re-analyzing the same period updates active insights in place by fingerprint (zero duplicates) and transitions cleared conditions to `RESOLVED`.
3. Every insight exposes condition/rule, triggering metric, threshold, applicable period, `generated_at`, rule version, and supportive non-judgmental recommendation (`PRD FR-14`, `AGENTS.md §6`, `§8`).
4. User A/B isolation and Admin denial of personal insights pass under both FastAPI integration tests and local pgTAP RLS tests (`0` service-role key usage).
5. All executed verification suites exit `0` with recorded command outputs (and explicit boundaries for unrun live remote/device checks).

---

## 8. Risks, Dependencies & Unresolved Decisions Requiring Project Owner Approval

### Technical Risks
- **Unseeded `behavior_rules` table:** Without `M-05`, live DB analysis produces `0` insights.
- **Deactivated-rule RLS blindness:** If a rule is later set `is_active = false`, PostgREST joins against `behavior_rules` return `null` for normal users; mitigated by snapshotting `rule_key`/`rule_version`/`recommendation` inside `metric_snapshot`.
- **Android 5-tab navigation limit (`SAKUVA_Design_System_v1.0.md §2.6`):** Flutter `NavigationBar` already has `5` destinations (`Dashboard`, `Transaksi`, `Anggaran`, `Tracking`, `Pengaturan`), so Flutter Insights should either open via a prominent Dashboard card + route `/app/insights` (keeping 5 tabs) or replace one tab (owner preference).

### Decisions Requiring Explicit Project Owner Input Before Implementation

| Decision ID | Unresolved Specification | Options & Technical Recommendation |
|---|---|---|
| **`P3-D01`** | **Default `HIGH_SPENDING_PACE.threshold_gap`** *(Doc conflict: `TDD §6.2` `0.20` vs. `f1-02-core.json` `0.10`)* | **Recommended:** `0.20` (`minimum_elapsed_ratio = 0.20`) per authoritative `TDD §6.1–6.2`, while keeping tests verifying configurable values (including `0.10` from fixtures). |
| **`P3-D02`** | **Budget Rule Evaluation Scope (`BUDGET_EXCEEDED` & `HIGH_SPENDING_PACE`)** | **Recommended:** Evaluate **both** total-period budget (`category_id = null`, using `detail + summaries`) and each configured per-category budget (`category_id != null`, using category detail expenses), with distinct fingerprints per scope. Confirm inclusive `elapsed_days = (min(as_of_date, end_date) - start_date).days + 1` (`0` if `as_of_date < start_date`). |
| **`P3-D03`** | **`CATEGORY_SPENDING_SPIKE` Window, `DAILY_SUMMARY` Handling & One-Off Guard** *(Underspecified in TDD §6)* | **Recommended:** (a) Reuse 7-completed-day current/previous windows before `as_of_date` within `period_id` with `>= 5` confirmed category days each; (b) count `COMPLETE` + `NO_SPENDING` days only (exclude uncategorized `DAILY_SUMMARY`, `UNKNOWN`, `INCOMPLETE` from category denominators); (c) trigger when `previous_avg >= min_previous_daily_average` (`10000`) AND `(current_avg - previous_avg) / previous_avg >= increase_threshold` (`0.30`) AND optional `min_current_spending_days >= 2` (to avoid flagging a single one-off transaction). |
| **`P3-D04`** | **Lifecycle of User-`DISMISSED` Insights on Re-Analysis & `POST /analyze` Response Set** | **Recommended:** Preserve `DISMISSED` status on re-analysis for the same `(user_id, fingerprint)` so user dismissals are respected; auto-transition `ACTIVE → RESOLVED` when a condition clears; return current `ACTIVE` insights for the period from `POST /analyze` (with `GET /insights` returning full history). |
| **`P3-D05`** | **Database Migration `M-05` & Separate Operational Authorization** | **Recommended:** Approve forward-only local migration `M-05` (seed 3 default active rules + partial unique active fingerprint index) plus local Docker `supabase db reset` / pgTAP verification (zero remote DB push). |
| **`P3-D06`** | **Delivery Scope for `F3-02` Execution** | **Option A (Recommended):** Execute incrementally — **Stage 1 (Backend + `M-05`) first** with checkpoint, then **Stage 2 (Next.js Web UI)**, then **Stage 3 (Flutter Android UI via `/app/insights` from Dashboard, keeping 5 bottom-nav tabs)**.<br>**Option B:** Backend-only (`Stage 1`) first; defer Web/Flutter UI to a follow-up prompt. |

---

## 9. Estimated Implementation Stages

| Stage | Scope | Main Deliverables | Verification Gate |
|---|---|---|---|
| **Stage 1** | DB `M-05` + FastAPI Behavior Engine & `/api/v1/intelligence/behavior/*` | `M-05` migration + pgTAP, `behavior_engine.py`, `schemas`/`repositories`/`services`/`api/v1/behavior.py`, unit (`BE-01`–`BE-07` + spike) & integration tests | Local `supabase db reset` + pgTAP + `db lint`; full `pytest backend\tests`; OpenAPI `42`-op check; `SERVICE_ROLE_REFS=0` |
| **Stage 2** | Next.js Web Insights ("Ritme Saku") | `frontend/app/(user)/insights/{page.tsx,actions.ts}`, `schemas/financial.ts`, `lib/portal/*`, `AppShell` nav link (`role === "user"`), tests | `npm --prefix frontend test`, `typecheck`, `lint` (+ optional authorized Webpack build) |
| **Stage 3** | Flutter Android Insights ("Ritme Saku") | `lib/features/insights/*`, `sakuva_financial_api.dart`, `router.dart` (`/app/insights`), `MockClient` unit/widget tests | `dart format`, `dart analyze`, Owner Host PowerShell `flutter test --no-pub` |

---

**STOPPED — Read-only assessment complete; zero repository files modified.**
Please review and reply with:
1. Approval (or requested revisions) for this `F3-02` implementation plan.
2. Your decisions on **`P3-D01` through `P3-D06`** (including separate operational authorization for local migration `M-05` and local Supabase reset/pgTAP if approving `P3-D05`).