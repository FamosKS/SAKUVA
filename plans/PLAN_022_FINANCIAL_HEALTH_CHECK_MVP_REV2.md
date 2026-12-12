# SAKUVA — Plan 022 Revision 2: Financial Health Check (Read-Only, Explainable MVP)

## 1. Document Metadata, Status, and Authorization Boundary

| Field | Value |
|---|---|
| **Plan ID** | `022` |
| **Revision** | `2` *(Final Standalone Revision)* |
| **Title** | SAKUVA Financial Health Check — Read-Only, Explainable MVP |
| **Status** | **`APPROVED CONTENT — IMPLEMENTATION NOT AUTHORIZED`** |
| **Created Date** | `2026-12-03` |
| **Last Revised Date** | `2026-12-03` |
| **Project** | SAKUVA Informatics — *“Uangmu, Lebih Terarah.”* |
| **Repository Reference** | `D:\Flutter\sakuva` *(read-only inspection only; zero repository files created, modified, moved, or deleted)* |
| **Standalone Artifact Location** | Outside repository (Antigravity Artifact Directory: `PLAN_022_FINANCIAL_HEALTH_CHECK_MVP_REV2.md`) |
| **Verified Pre-Plan Git Baseline** | Branch `feature/f1-03-database-foundation`, HEAD `fe0f9e3ab5051986ee71d3f006bbc4788874e9be`, `49` working-tree entries *(prior `48` entries + pre-existing `?? plans/PLAN_022_FINANCIAL_HEALTH_CHECK_MVP.md`)*, `0` staged |
| **Decisions `P22-D01`–`P22-D08`** | **`APPROVED WITH TWO CLARIFICATIONS`** *(Option A approved across all 8 decisions with mandatory `P22-D01` exhaustive readiness & `P22-D07` verified 5-tab/Insights CTA clarifications)* |
| **Gate 2 — Repository Plan Storage** | **`NOT AUTHORIZED`** *(Do NOT save under `plans/`)* |
| **Gate 3 — Implementation Execution (Stages 1–4)** | **`ON HOLD — SEPARATE EXPLICIT IMPLEMENTATION AUTHORIZATION REQUIRED AFTER F6-02`** *(after `2026-12-07`)* |
| **Gate 4 — Git Staging, Commit, Push & Remote Ops** | **`NOT AUTHORIZED`** |
| **Git Checkpoint Planning** | **`NOT AUTHORIZED`** |

> **MANDATORY AUTHORIZATION BOUNDARY:** Document content approval (`Revision 2`) is **NOT** permission to begin implementation, store files inside the repository, prepare a Git checkpoint plan, modify `docs/DEVELOPMENT_ROADMAP.md`, access `.env*` files, or disrupt the `F6-02` dry-run (`2026-12-06`) and presentation (`2026-12-07`). Stages 1–4 remain **on hold** until a separate, explicit Project Owner implementation authorization is granted after `F6-02` concludes on `2026-12-07`.

---

## 2. Executive Summary

**Financial Health Check** (Blueprint v1.1 Pillar 01 — *Priority P1 Flagship Innovation*) is the only P1 innovation currently **`NOT IMPLEMENTED`** across SAKUVA's stack (while **What If?** [Plan 020 Rev 2] and **Scenario Lab** [Plan 021 Rev 2] both have verified local Flutter MVPs).

Plan 022 Revision 2 locks the Project Owner-approved design for a **bounded, stateless, read-only, explainable Financial Health Check MVP**:
1. Executes **100% authoritatively in FastAPI** via a pure deterministic module (`backend/app/services/health_check_engine.py`, `ALGORITHM_VERSION = "HEALTH_CHECK_V1"`) exposed through one caller-JWT read-only endpoint (`GET /api/v1/intelligence/health-check`), reusing concurrent `load_period_ledger()` and fail-closed `_index_and_validate_ledger()` (`HTTP 409` conflict guard).
2. Requires **zero database migrations and zero persistent health-check history tables** (`0` migrations in Phase 1).
3. Enforces an **exhaustive, mutually exclusive four-state Data Readiness gate** (`UNKNOWN`, `INSUFFICIENT`, `LIMITED`, `SUFFICIENT`) where:
   - `UNKNOWN` and `INSUFFICIENT` strictly suppress the overall score (`overall_score = null`, `score_suppressed = true`), with `INSUFFICIENT` displaying `Financial Consistency` as a factual coverage diagnostic (`P22-D02` Option A);
   - `LIMITED` serves as the exhaustive fallback for valid periods with `confirmed_days >= 5` and `coverage_ratio >= 40%` that miss any `SUFFICIENT` condition (including 5–6 confirmed days with `>= 70%` coverage), displaying a qualified score alongside an explicit limitation banner (`P22-D01`);
   - `SUFFICIENT` displays the score with full explanation.
4. Evaluates **five approved scale-invariant, small-allowance-fair indicators** (`Financial Consistency`, `Spending Awareness`, `Budget Discipline`, `Saving Habit`, `Emergency Readiness`) with equal re-normalized weighting (`1/k` across evaluated indicators, `P22-D05` Option A) and four neutral Indonesian bands (`P22-D06` Option A).
5. Delivers thin, consistent read-only views across the full stack (`P22-D08` Option A): **Flutter Android** (`/app/health-check` entered via a secondary in-page CTA on `InsightsPage`, preserving the verified live five-tab baseline `Dashboard`, `Transaksi`, `Anggaran`, `Tracking`, `Pengaturan` — `P22-D07`) and **Next.js User Portal** (`/health-check`, `force-dynamic`, `requireOnboardingComplete()`, `import "server-only"`), with explicit **`HTTP 403`** denial for admin accounts.

---

## 3. Current Implementation Baseline & Evidence References

All repository evidence below was verified via **strictly read-only inspection** on `2026-12-03` (zero `.env*` access; historical test results explicitly distinguished from fresh runs):

### 3.1 Live Repository State (`VERIFIED` `2026-12-03`)
- **Branch:** `feature/f1-03-database-foundation` | **HEAD:** `fe0f9e3ab5051986ee71d3f006bbc4788874e9be` | **Staged:** `0`.
- **Working-Tree Entries:** `49` *(reflects the prior `48` entries plus pre-existing untracked `?? plans/PLAN_022_FINANCIAL_HEALTH_CHECK_MVP.md` observed during Revision 2 inspection; preserved untouched without modification or cleanup)*.
- **Existing Financial Health Check Code:** `0` backend modules/endpoints, `0` Flutter screens/controllers, `0` Next.js routes/components, `0` DB tables, `0` tests.

### 3.2 Directly Inspected Reusable Primitives (`VERIFIED` `2026-12-03`)

| Layer | Inspected File & Symbols | Verified Behavior & Reuse Scope |
|---|---|---|
| **Backend Repository** | [`backend/app/repositories/dashboard.py`](file:///d:/Flutter/sakuva/backend/app/repositories/dashboard.py#L138-L186) (`load_period_ledger`, `list_all_caller_periods`) | Fetches `incomes`, `expenses`, `daily_summaries`, `daily_tracking`, `budgets`, and `categories` **concurrently via `asyncio.gather`** under caller JWT. |
| **Backend Aggregation** | [`backend/app/services/financial_aggregator.py`](file:///d:/Flutter/sakuva/backend/app/services/financial_aggregator.py#L30-L60) (`PeriodLedgerInput`, `_index_and_validate_ledger`, `compute_dashboard_summary`, `compute_budget_statuses`, `jakarta_today`) | Authoritative fail-closed detail-vs-summary `ConflictError` (`HTTP 409`), integer Rupiah totals, `available_balance`, and budget utilization. |
| **Backend Period Resolution** | [`backend/app/services/dashboard.py`](file:///d:/Flutter/sakuva/backend/app/services/dashboard.py#L21-L40) (`_resolve_target_period`) | Deterministic resolution of explicit `period_id` or active/current period covering `as_of_date`. |
| **Backend Intelligence Patterns** | [`backend/app/services/behavior_engine.py`](file:///d:/Flutter/sakuva/backend/app/services/behavior_engine.py#L1-L60), [`backend/app/services/forecast_engine.py`](file:///d:/Flutter/sakuva/backend/app/services/forecast_engine.py#L1-L60), [`backend/app/api/v1/forecast.py`](file:///d:/Flutter/sakuva/backend/app/api/v1/forecast.py#L28-L62), [`backend/app/api/v1/learning.py`](file:///d:/Flutter/sakuva/backend/app/api/v1/learning.py#L31-L66), [`backend/app/main.py`](file:///d:/Flutter/sakuva/backend/app/main.py#L15-L42) | Exact conventions for `_require_non_admin()` (`HTTP 403`), `ALGORITHM_VERSION` reporting, `Fraction` exact arithmetic, `DataQuality`, and `ErrorEnvelope` (`401`/`403`/`404`/`409`/`422`). |
| **Flutter Router & Tabs** | [`lib/app/router.dart`](file:///d:/Flutter/sakuva/lib/app/router.dart#L80-L114) (`_shellDestinations`, `_selectedDestinationIndex`), [`L329-L431`](file:///d:/Flutter/sakuva/lib/app/router.dart#L329-L431) | Live verified 5 bottom tabs: `Dashboard` (`/app`), `Transaksi` (`/app/transactions`), `Anggaran` (`/app/budgets`), `Tracking` (`/app/tracking`), `Pengaturan` (`/app/settings`). `/app/insights` is a `ShellRoute` child mapped to index `0` (`Dashboard`). Automatic `authRedirect` & `consentRedirect` apply to all `/app/*` routes. |
| **Flutter `InsightsPage`** | [`lib/features/insights/insights_page.dart`](file:///d:/Flutter/sakuva/lib/features/insights/insights_page.dart#L10-L22), [`L78-L91`](file:///d:/Flutter/sakuva/lib/features/insights/insights_page.dart#L78-L91), [`L189-L258`](file:///d:/Flutter/sakuva/lib/features/insights/insights_page.dart#L189-L258) | Accepts `onNavigateToGuidance` callback; renders `insights_analyze_button` (`L190`) followed by the `insights_guidance_cta` contextual card (`L216–L256`) whenever `selectedPeriodId != null`. |
| **Flutter Theme & Format** | [`lib/app/theme/sakuva_theme.dart`](file:///d:/Flutter/sakuva/lib/app/theme/sakuva_theme.dart#L3-L28), [`lib/core/format/rupiah_formatter.dart`](file:///d:/Flutter/sakuva/lib/core/format/rupiah_formatter.dart#L2-L78) | Material 3 `SakuvaTheme` (`0` hardcoded hex) and integer `RupiahFormatter`. |
| **Next.js Portal** | [`frontend/app/(user)/layout.tsx`](file:///d:/Flutter/sakuva/frontend/app/(user)/layout.tsx#L1-L27), [`frontend/app/(user)/forecast/page.tsx`](file:///d:/Flutter/sakuva/frontend/app/(user)/forecast/page.tsx#L1-L61) | `force-dynamic`, `requireUser()`, `requireOnboardingComplete()`, `import "server-only"` loader pattern, `cache: "no-store"`. |
| **PostgreSQL Schema** | `supabase/migrations/*.sql` (`22` existing tables) | Confirms all required read-only source tables exist with owner-only RLS. |

### 3.3 Historical Test & Governance Baselines (Explicitly Distinguished from Fresh Runs)
- **Historical Accepted `F6-01` Baseline (`2026-12-02` — NOT re-run during Plan 022 preparation):** `210/210` pgTAP, `0/0` DB lint, `129/129` FastAPI pytest, `65/65` OpenAPI parity, `117/117` Next.js tests (`0` TS errors, `0` ESLint issues, `next build --webpack` `PASS`), `SERVICE_ROLE_REFS=0`.
- **Recent Verified Flutter Baseline (`2026-12-03` post-Plan-021 Stage 5 — NOT re-run during Plan 022 preparation):** `279/279` Flutter tests (`226` core + `31` What If? + `22` Scenario Lab), `0` analyzer issues, `85` formatted files (`0` changed).
- **Preserved Governance Decisions:** `PH-05` & `F6-01` `COMPLETE WITH LIMITATIONS`; `F6-BLK-01` `OPEN`; `F6-FIND-01`–`03` `DEFERRED`; `WS-7 / M-07` `DEFERRED / BLOCKED`; `REMOTE-C01` / `REMOTE-D10` `PENDING / UNVERIFIED`; `P11-D08` `OUTSTANDING`; `FR-19 REMOVED`; Plan 020 Gate 4 & Plan 021 Gate 3 `NOT AUTHORIZED`.

---

## 4. Problem Statement and Product Objectives

### 4.1 Problem Statement
SAKUVA currently gives youth aged 17–20 individual slices of their allowance picture—raw totals (`Dashboard`), triggered spending warnings (`Ritme Saku`), short-term projections (`Prediksi Saku`), and hypothetical sandboxes (`What If?`, `Scenario Lab`)—but offers **no single, calm, explainable overview** answering: *"How consistently am I tracking, budgeting, and keeping a buffer this period, how trustworthy is my data right now, and what is one realistic habit I can improve next?"*

### 4.2 Product Objectives
1. **Explainability first:** Every metric exposes its exact formula basis, numerator/denominator (or period coverage), evaluation window, limitations, and plain Indonesian explanation.
2. **Data readiness over forced scoring:** Never fabricate a composite health score when tracking data is missing, incomplete, or unknown.
3. **Small-allowance fairness:** Evaluate habits via **ratios, consistency, and spending-normalized runway**, never via absolute Rupiah income or balance size.
4. **Non-judgmental youth tone:** Zero shaming, zero credit/loan scoring, zero claims of absolute financial health.
5. **Minimal architectural footprint:** Pure read-only FastAPI computation (`0` DB migrations), consistent Flutter Android + Next.js presentation, zero frontend scoring duplication.

---

## 5. MVP Scope and Explicit Exclusions

### 5.1 Approved Bounded MVP Scope (Execution ON HOLD Pending Separate Gate 3 Authorization After `F6-02`)
- **Backend:** Pure deterministic `backend/app/services/health_check_engine.py`, thin `backend/app/services/health_check.py`, schemas `backend/app/schemas/health_check.py`, read-only router `GET /api/v1/intelligence/health-check`, additive OpenAPI contract sync (`65 -> 66` ops), and unit + integration tests.
- **Flutter Android:** `/app/health-check` screen (`lib/features/health_check/*`) inside `ShellRoute`, entered via a secondary in-page CTA on `InsightsPage`, preserving the verified live `5` bottom tabs (`Dashboard`, `Transaksi`, `Anggaran`, `Tracking`, `Pengaturan`), plus controller/widget/router tests (`P22-D07`).
- **Next.js Web Portal:** `/health-check` dynamic SSR route (`frontend/app/(user)/health-check/`) with `import "server-only"` loader and `HealthCheckWorkspace`, plus Tier 1 + Tier 2 DOM tests (`P22-D08` Option A).
- **Database:** **`0` new migrations, `0` new tables, `0` persistent health-check history.**

### 5.2 Explicit Exclusions (Strictly Out of Plan 022 Scope)
1. Implementation of Financial Health Check prior to separate explicit Gate 3 authorization after `2026-12-07`.
2. Database migrations, schema changes, or persistent `financial_health_snapshots` / historical health tracking.
3. Creditworthiness, loan eligibility, credit-risk, or investment/product recommendation scoring.
4. Bank/e-wallet automatic aggregation (`Pillar 05C`) or CSV/statement import (`Pillar 05B`).
5. Expansion or refactoring of Scenario Lab (`Plan 021`), What If? (`Plan 020`), Financial Learning Companion (`PH-05`), or `DashboardPage`.
6. Interactive Quiz implementation (`FR-19 REMOVED`; `WS-7 / M-07` remains `DEFERRED / BLOCKED`).
7. Breaking changes to any existing PH-01–PH-05 API, navigation, or tracking contract.
8. Git checkpoint planning, repository storage of Plan 022, remote deployment, remote Supabase operations, Git staging/commits/pushes, or `.env*` inspection.

---

## 6. Data Readiness Model *(Approved `P22-D01` & `P22-D02` — Exhaustive & Mutually Exclusive)*

### 6.1 Confirmed-Day Counting & Conflict Rules (Preserving Existing SAKUVA Contracts)
Within the selected period's **elapsed evaluation window** (`start_date` through `min(as_of_date, end_date)`, inclusive):
- `elapsed_days = 0` if no active/selected period exists or `as_of_date < start_date`; otherwise `(eval_end - start_date).days + 1` (`>= 1`).
- **Conflict gate first:** `_index_and_validate_ledger()` runs prior to readiness classification and **fails closed with `HTTP 409 CONFLICT`** (`DAILY_SUMMARY_DETAIL_CONFLICT`) if any calendar date has both detailed expense transactions and a `DAILY_SUMMARY` row.
- **Confirmed day (`+1`):** A calendar date whose `daily_tracking_status` is explicitly `COMPLETE`, `NO_SPENDING`, or `DAILY_SUMMARY`.
- **Unconfirmed day (`+0`, NEVER `Rp0`):** A calendar date with status `INCOMPLETE`, `UNKNOWN`, or no tracking row. Absence of transactions is **never** treated as `Rp0` spending unless `daily_tracking_status` explicitly confirms `NO_SPENDING`.
- **`DAILY_SUMMARY` integrity:** Valid confirmed aggregate day; remains strictly read-only and is never converted into fabricated detail transactions.

### 6.2 Ordered Mutually Exclusive Decision Rules (`Step 1 -> Step 2 -> Step 3 -> Step 4`)

Every valid (non-conflicting) input matches **exactly one** rule in strictly descending evaluation order:

```text
PRE-GATE: Source conflict detected by _index_and_validate_ledger() -> HTTP 409 CONFLICT

STEP 1 -> UNKNOWN:
  IF (no period) OR (elapsed_days == 0) OR (confirmed_days == 0)
  THEN readiness = UNKNOWN

STEP 2 -> INSUFFICIENT:
  ELSE IF (confirmed_days < 5) OR (coverage_ratio < 0.40)   // exact Fraction(2, 5)
  THEN readiness = INSUFFICIENT

STEP 3 -> SUFFICIENT:
  ELSE IF (
        confirmed_days >= 7
    AND coverage_ratio >= 0.70                              // exact Fraction(7, 10)
    AND evaluable_indicator_count >= 3
    AND FINANCIAL_CONSISTENCY == EVALUATED
    AND SPENDING_AWARENESS == EVALUATED
    AND (summary_confirmed_days / confirmed_days) <= 0.50   // exact Fraction(1, 2)
  )
  THEN readiness = SUFFICIENT

STEP 4 -> LIMITED (Exhaustive Fallback):
  ELSE
    // Guaranteed here: confirmed_days >= 5 AND coverage_ratio >= 0.40,
    // which guarantees FINANCIAL_CONSISTENCY and SPENDING_AWARENESS are both EVALUATED (k >= 2),
    // while failing at least one Step 3 SUFFICIENT condition (e.g., 5–6 confirmed days,
    // 40%–69.9% coverage, < 3 evaluable indicators, or > 50% DAILY_SUMMARY share).
  THEN readiness = LIMITED
```

### 6.3 State Behavior Matrix

| Readiness State | Overall Score (`0–100`) | `score_suppressed` | Partial Indicator Behavior (`P22-D02`) | User-Facing Indonesian Explanation |
|---|---|---|---|---|
| **`UNKNOWN`** | `null` | `true` | All `5` indicators `UNAVAILABLE` (including `FINANCIAL_CONSISTENCY`). | *"Belum ada catatan harian terkonfirmasi pada periode ini. Hari tanpa catatan tidak dianggap Rp0—mulai check-in harian agar SAKUVA bisa menyusun gambaran kebiasaanmu."* |
| **`INSUFFICIENT`** | `null` | `true` | **`FINANCIAL_CONSISTENCY` displayed as factual coverage diagnostic** (`EVALUATED`, e.g., `4/5 hari`); remaining `4` habit indicators marked `INSUFFICIENT_DATA`. | *"Data terkonfirmasi baru X dari Y hari berjalan. Untuk menjaga keakuratan, skor ringkas belum ditampilkan sampai minimal 5 hari terkonfirmasi (≥40% periode berjalan)."* |
| **`LIMITED`** | Evaluated (`0–100` integer, `k >= 2` guaranteed) | `false` | Evaluated indicators displayed with calculation basis; unconfigured optional indicators excluded cleanly from denominator; **explicit limitation banner required**. | *"Gambaran kebiasaan sudah dapat dihitung dengan keterbatasan (X dari Y hari terkonfirmasi; sebagian data belum lengkap). Jadikan hasil ini panduan awal, bukan penilaian mutlak."* |
| **`SUFFICIENT`** | Evaluated (`0–100` integer, `k >= 3` guaranteed) | `false` | All evaluable indicators displayed with full explanation; unconfigured optional indicators (`NOT_CONFIGURED` / `UNAVAILABLE_*`) excluded without penalty. | *"Data periode ini cukup lengkap (X dari Y hari terkonfirmasi) untuk menampilkan gambaran kebiasaan pengelolaan uang sakumu secara transparan."* |

### 6.4 Mandatory Exhaustive Boundary-Case Table

| # | Input Scenario (No `409` Conflict) | `confirmed_days` | `coverage_ratio` | Other Conditions | Matched Step | Exact Readiness | `score_suppressed` | Rationale |
|---|---|---:|---:|---|---|---|---|---|
| 1 | No period / future start / `0` confirmed days | `0` | `0%` (or N/A) | `elapsed_days >= 0` | Step 1 | **`UNKNOWN`** | `true` | Zero confirmed tracking days; missing days never coerced to `Rp0`. |
| 2 | `4` confirmed days (`4/4` elapsed, or `4/10`) | `4` | `100%` or `40%` | `FINANCIAL_CONSISTENCY` shown as factual diagnostic | Step 2 | **`INSUFFICIENT`** | `true` | Fails `confirmed_days >= 5`; overall score suppressed; factual coverage kept (`P22-D02`). |
| 3a | `5` confirmed days on `13` elapsed (`38.5%`) | `5` | `38.5%` | Coverage `< 40%` | Step 2 | **`INSUFFICIENT`** | `true` | Fails `coverage_ratio >= 0.40`; suppressed before `LIMITED`/`SUFFICIENT`. |
| 3b | `5` confirmed days on `12` elapsed (`41.7%`) / exact `40.0%` (`6/15`) | `5` (or `6`) | `41.7%` (or `40.0%`) | `>= 40%` and `< 70%` | Step 4 (`ELSE`) | **`LIMITED`** | `false` | Meets `confirmed_days >= 5` & `coverage >= 40%`, fails Step 3 `< 70%`; falls cleanly into `LIMITED`. |
| 4 | **`5` confirmed days on `7` elapsed (`71.4%`), `>= 3` indicators, `<= 50%` summary** | **`5`** | **`71.4%`** | All non-day-count `SUFFICIENT` conditions met | Step 4 (`ELSE`) | **`LIMITED`** | **`false`** | **5–6 day resolution:** fails `confirmed_days >= 7`, therefore cannot skip `LIMITED`; enters exhaustive `LIMITED` fallback with limitation banner. |
| 5 | **`6` confirmed days on `8` elapsed (`75.0%`), `>= 3` indicators, `<= 50%` summary** | **`6`** | **`75.0%`** | All non-day-count `SUFFICIENT` conditions met | Step 4 (`ELSE`) | **`LIMITED`** | **`false`** | **5–6 day resolution:** fails `confirmed_days >= 7`, therefore enters exhaustive `LIMITED` fallback with limitation banner. |
| 6 | `>= 7` confirmed days satisfying **every** Step 3 condition (e.g., `7/10 = 70.0%`, `3` indicators, `2/7` summary) | `>= 7` | `>= 70.0%` | `evaluable >= 3`, `summary <= 50%`, `Consistency` & `Awareness` evaluated | Step 3 | **`SUFFICIENT`** | `false` | Every Step 3 condition holds simultaneously. |
| 7a | `>= 7` confirmed days with `< 40%` coverage (e.g., `7/20 = 35.0%`) | `>= 7` | `35.0%` | Below `40%` floor | Step 2 | **`INSUFFICIENT`** | `true` | Caught by Step 2 before Step 3/4. |
| 7b | `>= 7` confirmed days with `40%–69.9%` coverage (e.g., `7/14 = 50.0%`), OR `evaluable < 3` (e.g., `7/8` all `NO_SPENDING`, `0` budgets, `0` income), OR `summary_share > 50%` (e.g., `5/7 = 71.4%` `DAILY_SUMMARY`) | `>= 7` | `50.0%` or `87.5%` | Fails at least one Step 3 condition | Step 4 (`ELSE`) | **`LIMITED`** | `false` | Meets `LIMITED` eligibility (`>= 5` days, `>= 40%`), fails at least one `SUFFICIENT` condition; guaranteed `k >= 2` (`Consistency` + `Awareness`). |

---

## 7. Approved Indicator Definitions and Formulas *(`P22-D03` & `P22-D04` — Approved Option A)*

All monetary totals use integer Rupiah (`int`) and exact rational (`Fraction`) intermediate ratios, rounded deterministically to integer `0–100` sub-scores only when evaluable.

### Indicator 1 — `FINANCIAL_CONSISTENCY` (*Konsistensi Pencatatan*)
- **Purpose & Behavior Measured:** Measures how regularly the user confirms their daily financial state (including explicit `NO_SPENDING` days).
- **Required Source Data:** `financial_periods` (`start_date`, `end_date`), `daily_tracking_status` (`COMPLETE`, `NO_SPENDING`, `DAILY_SUMMARY`, `INCOMPLETE`, `UNKNOWN`).
- **Approved Formula (`P22-D03` Option A):**
  - `confirmed_days = count(dates in [start_date, eval_end] with status in {COMPLETE, NO_SPENDING, DAILY_SUMMARY})`
  - `coverage_ratio = Fraction(confirmed_days, elapsed_days)`
  - `indicator_score = round(coverage_ratio * 100)` (`0..100`, integer).
- **Minimum Data & Readiness Scope:** `elapsed_days >= 1` and `confirmed_days >= 1` (evaluated across `INSUFFICIENT` [factual diagnostic per `P22-D02`], `LIMITED`, and `SUFFICIENT`).
- **Exclusion / Suppression:** `UNAVAILABLE` only when readiness is `UNKNOWN`.
- **Interpretation & Limitations:** 100% scale-invariant (independent of allowance size). Measures recording habit only.
- **Illustrative Example *(Illustrative Data Only)*:** `elapsed_days = 10`, `6 COMPLETE + 1 NO_SPENDING + 1 DAILY_SUMMARY = 8 confirmed_days` → `8/10 = 0.80` → `indicator_score = 80`.
- **Indonesian Explanation:** *"Kamu mengonfirmasi catatan pada 8 dari 10 hari berjalan (80%). Konsistensi ini membantu gambaran keuanganmu tetap akurat."*

### Indicator 2 — `SPENDING_AWARENESS` (*Kesadaran Pengeluaran*)
- **Purpose & Behavior Measured:** Measures itemized detail visibility (`COMPLETE` or `NO_SPENDING`) vs. aggregate-only `DAILY_SUMMARY`.
- **Required Source Data:** `daily_tracking_status`, `expense_transactions`.
- **Approved Formula (`P22-D03` Option A):**
  - `detail_confirmed_days = count(status in {COMPLETE, NO_SPENDING})`
  - `summary_confirmed_days = count(status == DAILY_SUMMARY)`
  - `DAILY_SUMMARY` receives **`0.60`** awareness credit (`Fraction(3, 5)`); `COMPLETE`/`NO_SPENDING` receive `1.00`:
    `awareness_ratio = (detail_confirmed_days + summary_confirmed_days * Fraction(3, 5)) / confirmed_days`
    `indicator_score = round(awareness_ratio * 100)` (`60..100`).
- **Minimum Data:** Readiness in `{LIMITED, SUFFICIENT}` (`confirmed_days >= 5` and `coverage_ratio >= 0.40`).
- **Exclusion / Suppression:** `INSUFFICIENT_DATA` under `INSUFFICIENT`; `UNAVAILABLE` under `UNKNOWN`.
- **Interpretation & Limitations:** `DAILY_SUMMARY` is respected as valid low-friction tracking (score floor `60`), never treated as missing data or zero spending.
- **Illustrative Example *(Illustrative Data Only)*:** `8` confirmed days (`6 COMPLETE`, `1 NO_SPENDING`, `1 DAILY_SUMMARY`) → `(7 + 0.6) / 8 = 0.95` → `indicator_score = 95`.
- **Indonesian Explanation:** *"7 dari 8 hari terkonfirmasi dicatat secara rinci (dan 1 hari lewat Ringkasan Harian), sehingga kamu bisa melihat pola kategori pengeluaranmu dengan jelas."*

### Indicator 3 — `BUDGET_DISCIPLINE` (*Kedisiplinan Anggaran*)
- **Purpose & Behavior Measured:** Measures alignment between confirmed spending and user-configured budgets (`budgets`).
- **Required Source Data:** `budgets` (`amount > 0`), `compute_budget_statuses()`.
- **Approved Formula (`P22-D03` & `P22-D04` Option A):**
  - For each configured budget `b` (`budget_amount_b > 0`), `u_b = Fraction(actual_expense_b, budget_amount_b)`:
    - `u_b <= 1` (`actual <= budget`): **`100`** *(`P22-D04` Option A; explicitly disclose that `behavior_engine.py` triggers `BUDGET_EXCEEDED` alerts at `>= 1.0`)*
    - `1 < u_b <= 1.5`: `100 - ((u_b - 1) / Fraction(1, 2)) * 60` (`100 -> 40`)
    - `u_b > 1.5`: floored at **`20`**.
  - `indicator_score = round(mean(sub_scores))`.
- **Minimum Data:** Readiness in `{LIMITED, SUFFICIENT}` AND `>= 1` configured budget.
- **Exclusion / Suppression:** **`NOT_CONFIGURED`** when `0` budgets exist (excluded from denominator; never scored `0`). If `DAILY_SUMMARY` days exist, disclose that aggregate summary totals are uncategorized.
- **Illustrative Example *(Illustrative Data Only)*:** `Makan` (`Rp180.000 / Rp200.000`, `u = 0.90` → `100`); `Jajan` (`Rp115.000 / Rp100.000`, `u = 1.15` → `82`) → `round((100 + 82) / 2) = 91`.
- **Indonesian Explanation:** *"1 dari 2 anggaran berjalan sesuai batas (≤100%) dan 1 pos sedikit melewati batas (115%). Catatan: peringatan Ritme Saku aktif mulai tepat 100%."*

### Indicator 4 — `SAVING_HABIT` (*Kebiasaan Menyisihkan Dana*)
- **Purpose & Behavior Measured:** Measures net positive cashflow retention relative to recorded period inflows.
- **Required Source Data:** `income_transactions`, confirmed expenses via `compute_dashboard_summary()`.
- **Approved Formula (`P22-D03` Option A):**
  - Require `total_income > 0`. `retention_ratio = Fraction(total_income - total_confirmed_expense, total_income)`.
  - `20%` saving cap & `20` score floor:
    - `retention_ratio >= Fraction(1, 5)` (`>= 0.20`) → `100`
    - `0 <= retention_ratio < Fraction(1, 5)` → `50 + round((retention_ratio / Fraction(1, 5)) * 50)` (`50..100`)
    - `-Fraction(1, 4) <= retention_ratio < 0` → `25 + round(((retention_ratio + Fraction(1, 4)) / Fraction(1, 4)) * 25)` (`25..50`)
    - `retention_ratio < -Fraction(1, 4)` → `20`.
- **Minimum Data:** Readiness in `{LIMITED, SUFFICIENT}` AND `total_income > 0`.
- **Exclusion / Suppression:** `UNAVAILABLE_NO_INCOME_BASELINE` when `total_income == 0` (excluded from denominator).
- **Interpretation & Limitations:** Explicit proxy limitation (measures recorded period net surplus ratio, not off-app savings). 100% scale-invariant.
- **Illustrative Example *(Illustrative Data Only)*:** `total_income = Rp300.000`, `total_confirmed_expense = Rp255.000` → `retention_ratio = 0.15` → `50 + round((0.15 / 0.20) * 50) = 88`.
- **Indonesian Explanation:** *"Dari pemasukan tercatat Rp300.000, tersisa selisih positif Rp45.000 (15%). Rasio ini dihitung proporsional terhadap uang sakumu, bukan dari besar kecilnya nominal."*

### Indicator 5 — `EMERGENCY_READINESS` (*Kesiapan Dana Cadangan*)
- **Purpose & Behavior Measured:** Measures days of personal confirmed daily spending covered by positive recorded `available_balance`.
- **Required Source Data:** `available_balance`, `avg_daily_confirmed_expense = Fraction(total_confirmed_expense, confirmed_days)`.
- **Approved Formula (`P22-D03` Option A):**
  - Require `avg_daily_confirmed_expense > 0`.
  - If `available_balance <= 0` → `buffer_days = 0`, `indicator_score = 20`.
  - Else `buffer_days = Fraction(available_balance, avg_daily_confirmed_expense)`:
    - `buffer_days >= 14` → `100`
    - `0 < buffer_days < 14` → `20 + round((buffer_days / 14) * 80)` (`20..100`).
- **Minimum Data:** Readiness in `{LIMITED, SUFFICIENT}` AND `avg_daily_confirmed_expense > 0`.
- **Exclusion / Suppression:** `NO_EXPENSE_BASELINE` when `avg_daily_confirmed_expense == 0` (excluded from denominator; never treats zero spending as infinite wealth).
- **Interpretation & Limitations:** Explicit proxy limitation (recorded SAKUVA period balance only, normalized to user's own spending pace).
- **Illustrative Example *(Illustrative Data Only)*:** `available_balance = Rp210.000`, `avg_daily_confirmed_expense = Rp30.000/hari` → `buffer_days = 7.0` → `20 + round((7 / 14) * 80) = 60`.
- **Indonesian Explanation:** *"Saldo tercatat Rp210.000 setara sekitar 7 hari rata-rata pengeluaran terkonfirmasimu (Rp30.000/hari). Indikator ini hanya menghitung saldo yang tercatat di periode SAKUVA."*

---

## 8. Scoring Methodology & Approved Decision Record (`P22-D01`–`P22-D08`)

### 8.1 Approved Composite Score & Band Calculation (`P22-D05` & `P22-D06` Option A)
- **Under `UNKNOWN` or `INSUFFICIENT`:** `overall_score = null`, `score_band = null`, `score_suppressed = true` (`P22-D01`).
- **Under `LIMITED` or `SUFFICIENT`:**
  - Collect all `k` indicators with `status == "EVALUATED"` (guaranteed `k >= 2` under `LIMITED` and `k >= 3` under `SUFFICIENT`).
  - **Equal re-normalized weighting (`P22-D05` Option A):** `effective_weight = Fraction(1, k)`, `overall_score = round(sum(indicator_scores) / k)` (`0..100` integer). Unconfigured/unavailable indicators never penalize the denominator.
  - **Neutral Indonesian Score Bands (`P22-D06` Option A):**
    - `80–100`: `Kebiasaan Terjaga Baik`
    - `60–79`: `Cukup Terarah`
    - `40–59`: `Perlu Penyesuaian Ringan`
    - `0–39`: `Fokus Membangun Dasar`

### 8.2 Project Owner Decision Record (`ALL APPROVED — Option A With Two Clarifications`)

| Decision ID | Approved Resolution (`2026-12-03`) | Status |
|---|---|---|
| **`P22-D01`** | Four-state exhaustive mutually exclusive classification (`UNKNOWN` → `INSUFFICIENT` → `SUFFICIENT` → `LIMITED` fallback for `confirmed_days >= 5` & `coverage >= 40%` missing any `SUFFICIENT` criterion, incl. 5–6 day `>= 70%` cases; `LIMITED` shows qualified score with limitation banner). | **`APPROVED — Option A (Clarified)`** |
| **`P22-D02`** | Display `FINANCIAL_CONSISTENCY` as factual coverage diagnostic under `INSUFFICIENT` while strictly suppressing `overall_score = null`. | **`APPROVED — Option A`** |
| **`P22-D03`** | Approved 5 indicator formulas (`0.60` `DAILY_SUMMARY` awareness credit, `20%` saving-margin cap, `14`-day student buffer cap, `20` non-shaming floor) as `HEALTH_CHECK_V1`. | **`APPROVED — Option A`** |
| **`P22-D04`** | `BUDGET_DISCIPLINE` awards `100` for `actual <= budget` (`<= 1.0`), with explicit UI/API disclosure that `behavior_engine.py` `BUDGET_EXCEEDED` triggers at `>= 1.0`. | **`APPROVED — Option A`** |
| **`P22-D05`** | Equal weights among evaluable indicators, re-normalized (`1/k`) by the number of evaluated indicators. | **`APPROVED — Option A`** |
| **`P22-D06`** | Approved four neutral Indonesian score bands (`Kebiasaan Terjaga Baik`, `Cukup Terarah`, `Perlu Penyesuaian Ringan`, `Fokus Membangun Dasar`). | **`APPROVED — Option A`** |
| **`P22-D07`** | `InsightsPage` secondary in-page CTA navigating to `/app/health-check` inside `ShellRoute`; preserve the **verified live 5-tab baseline** (`Dashboard`, `Transaksi`, `Anggaran`, `Tracking`, `Pengaturan`) without changing `DashboardPage`. | **`APPROVED — Option A (Clarified)`** |
| **`P22-D08`** | Full-stack MVP scope across FastAPI Backend, Flutter Android, and Next.js Web Portal (`0` DB migrations). | **`APPROVED — Option A`** |

---

## 9. Backend Architecture and API Contract

### 9.1 Module Layout (Future Authorized Allowlist — Zero DB Migrations)
- `backend/app/schemas/health_check.py` *(new)* — Pydantic models (`HealthCheckReadinessStatus`, `HealthCheckIndicatorStatus`, `HealthCheckIndicator`, `HealthCheckRecommendation`, `HealthCheckResult`, `HealthCheckEnvelope`).
- `backend/app/services/health_check_engine.py` *(new)* — Pure, stateless, side-effect-free evaluator (`ALGORITHM_VERSION = "HEALTH_CHECK_V1"`). Zero I/O, deterministic given `(PeriodLedgerInput | None, as_of_date)`.
- `backend/app/services/health_check.py` *(new)* — Orchestrator reusing `_resolve_target_period()` + a single concurrent `load_period_ledger(client, user_id, period, include_incomes=True, include_budgets=True, include_categories=True)` call under caller JWT.
- `backend/app/api/v1/health_check.py` *(new)* — Thin FastAPI router with `_require_non_admin(principal)` (`HTTP 403`).
- `backend/app/main.py` *(narrow additive edit)* — Register `health_check_router` under `/api/v1`.
- `contracts/openapi.json` *(additive edit)* — Add `GET /api/v1/intelligence/health-check` (`65 -> 66` operations) and schemas.

### 9.2 Endpoint Specification: `GET /api/v1/intelligence/health-check`
- **Query Parameters:** `period_id: UUID | None = None`, `as_of_date: date | None = None` *(defaults to active/current period and `jakarta_today()`)*.
- **Authentication & Authorization:** `get_principal` (`401 UNAUTHORIZED`), `_require_non_admin` (`403 FORBIDDEN`), request-scoped caller-JWT `PostgRESTClient` (PostgreSQL RLS enforced).
- **Error Responses (`ErrorEnvelope`):** `401`, `403`, `404` (explicit foreign/missing `period_id`), `409 CONFLICT` (detail vs `DAILY_SUMMARY` conflict), `422`, `502`/`503`.
- **Response Fields:** `algorithm_version` (`"HEALTH_CHECK_V1"`), `as_of_date`, `period_id`, `period_name`, `evaluation_start_date`, `evaluation_end_date`, `readiness_status`, `confirmed_days`, `elapsed_days`, `detail_confirmed_days`, `summary_confirmed_days`, `unconfirmed_days`, `overall_score` (`null` on `UNKNOWN`/`INSUFFICIENT`), `score_band` (`null` on `UNKNOWN`/`INSUFFICIENT`), `score_suppressed`, `has_limitation_banner` (`true` on `LIMITED`), `suppression_reason`, `summary_explanation`, `indicators[]`, `limitations[]`, `recommendations[]` (strictly allowlisted internal targets: `TRACKING`, `BUDGETS`, `TRANSACTIONS`, `FORECAST`, `INSIGHTS`, `GUIDANCE`, `WHAT_IF`, `SCENARIO_LAB`, `NONE`).

---

## 10. Flutter Implementation Specification (`/app/health-check`, `P22-D07` Verified Baseline)

### 10.1 Navigation Baseline Verification & Explicit Discrepancy Disclosure (`VERIFIED`)
Direct read-only inspection of [`lib/app/router.dart`](file:///d:/Flutter/sakuva/lib/app/router.dart#L80-L114) confirmed SAKUVA's actual live 5 bottom navigation tabs (`_shellDestinations`) are:
1. `/app` — **`Dashboard`**
2. `/app/transactions` — **`Transaksi`**
3. `/app/budgets` — **`Anggaran`**
4. `/app/tracking` — **`Tracking`**
5. `/app/settings` — **`Pengaturan`**

*Recorded Discrepancy:* The Revision 2 directive noted expected labels (`Beranda`, `Transaksi`, `Anggaran`, `Insight`, `Profil` from Blueprint §7.1/wireframes). Per governance rule, **Plan 022 preserves the verified live 5-tab structure (`Dashboard`, `Transaksi`, `Anggaran`, `Tracking`, `Pengaturan`) verbatim** without renaming existing tabs or adding a 6th bottom-navigation tab. (Blueprint's `/app/insights` is already a `ShellRoute` child mapped by `_selectedDestinationIndex` to index `0` `Dashboard`.)

### 10.2 Routing & Exact `InsightsPage` CTA Placement (`P22-D07`)
- **Route:** Add `GoRoute(path: '/app/health-check', ...)` inside `ShellRoute` in `lib/app/router.dart` (alongside `/app/insights` at [`L329-L337`](file:///d:/Flutter/sakuva/lib/app/router.dart#L329-L337); falls through to tab index `0` `Dashboard`, matching `/app/insights` and inheriting `authRedirect` + `consentRedirect` automatically).
- **Exact In-Page CTA Placement on `InsightsPage` ([`lib/features/insights/insights_page.dart`](file:///d:/Flutter/sakuva/lib/features/insights/insights_page.dart#L10-L22), [`L189-L258`](file:///d:/Flutter/sakuva/lib/features/insights/insights_page.dart#L189-L258)):**
  - Add optional `final VoidCallback? onNavigateToHealthCheck;` to `InsightsPage` (mirroring `onNavigateToGuidance` at `L15`).
  - Place a dedicated secondary tonal card or `OutlinedButton.icon(key: const Key('insights_health_check_cta'), ...)` (`minimumSize: Size(double.infinity, 44)`) **directly below the `insights_guidance_cta` contextual card (`L256`)** inside the top header/action column (passing optional `period_id` query parameter, or navigating cleanly to `/app/health-check` via `context.push(...)` so the user can return cleanly to `InsightsPage`).
  - Explicitly an **in-page secondary CTA on `InsightsPage`**—NOT a new bottom-navigation destination—requiring **zero edits to `dashboard_page.dart`** or `_shellDestinations`.
- **Feature Files (`lib/features/health_check/`):**
  - `health_check_models.dart`, `health_check_controller.dart` (`ChangeNotifier`, `_requestId` race guard, `_disposed` guard), `health_check_page.dart` (`SakuvaTheme`, `RupiahFormatter`, `0` hardcoded hex, `>= 44dp` targets, single-column `360dp` layout without nested-card clutter), plus read-only `getHealthCheck({String? periodId})` in `sakuva_financial_api.dart`.
- **Required UI States:** Loading; Empty/`UNKNOWN` (score suppressed); `INSUFFICIENT` (`overall_score` suppressed + factual `FINANCIAL_CONSISTENCY` diagnostic card per `P22-D02`); `LIMITED` (qualified score + prominent limitation banner); `SUFFICIENT` (full score + explanation + `BUDGET_DISCIPLINE` `<= 1.0` vs `>= 1.0` disclosure + proxy limitations); Error (`409`/network/`5xx`) with `Coba Lagi` retry (`>= 44dp`).

---

## 11. Next.js Implementation Specification (`/health-check`, `P22-D08` Approved Option A)

- **Route & Protection (`frontend/app/(user)/health-check/page.tsx` + `loading.tsx`):** `force-dynamic`, `UserLayout` (`requireUser()`), `requireOnboardingComplete()`, `import "server-only"` loader (`health-check-loader.ts` + pure DI `health-check-loader-core.ts`) calling `GET /api/v1/intelligence/health-check` with `cache: "no-store"` and caller JWT.
- **UI Parity (`frontend/components/portal/health-check-workspace.tsx`):** Period selector, readiness badge, score card or explicit suppression panel, `LIMITED` limitation banner, `FINANCIAL_CONSISTENCY` diagnostic on `INSUFFICIENT`, 5 indicator cards with basis & limitations (`P22-D04` disclosure included), allowlisted internal recommendations, error/retry, zero scoring logic in TypeScript, and user-only `AppShell` navigation entry.

---

## 12. Security, Privacy, and Consent Requirements

1. **JWT & RLS:** FastAPI `get_principal` (`ES256`/`RS256` JWKS) + request-scoped PostgREST caller JWT (`auth.uid()`).
2. **Zero Service-Role Access:** `SERVICE_ROLE_REFS=0` strictly preserved.
3. **Explicit Admin Denial (`HTTP 403`):** Trusted `app_metadata.role == "admin"` returns `403 FORBIDDEN`.
4. **Under-18 Consent Gate:** Protected by Flutter `consentRedirect` and Next.js `requireOnboardingComplete()`; `P11-D08` institutional/legal review remains `OUTSTANDING` prior to any real-user pilot.
5. **Zero `.env*` Access & Zero Persistence:** Zero `.env*` reads; zero stored health-check PII/snapshots.

---

## 13. Testing and Verification Matrix (Executable Only Upon Gate 3 Approval)

| # | Mandatory Verification Case | Target Layer(s) | Verification Assertion |
|---|---|---|---|
| 1 | `SUFFICIENT` readiness (`>= 7` days, `>= 70%`, `>= 3` indicators, `<= 50%` summary) | Backend, Flutter, Next.js | `readiness_status == "SUFFICIENT"`, `score_suppressed == false`, `overall_score` deterministic `0–100`, all 7 Blueprint §6 fields present. |
| 2 | Exhaustive `LIMITED` fallback (incl. `5–6` confirmed days `>= 70%`, `7+` days at `50%`, `> 50%` summary, or `2` indicators) | Backend, Flutter, Next.js | `readiness_status == "LIMITED"`, `score_suppressed == false`, qualified score + limitation banner rendered, excluded optional indicators do not penalize denominator. |
| 3 | `INSUFFICIENT` readiness (`1–4` days or `< 40%` coverage) | Backend, Flutter, Next.js | `overall_score == null`, `score_suppressed == true`, `FINANCIAL_CONSISTENCY` diagnostic shown (`P22-D02`), remaining 4 indicators `INSUFFICIENT_DATA`, zero overall score rendered. |
| 4 | `UNKNOWN` readiness (`0` periods / `0` elapsed / `0` confirmed days) | Backend, Flutter, Next.js | `overall_score == null`, `score_suppressed == true`, all 5 indicators `UNAVAILABLE`, missing days never coerced to `Rp0`. |
| 5 | Small-allowance fairness | Backend unit | Student A (`Rp250.000` income, `Rp212.500` expense, `Rp50.000` budget) and Student B (`Rp2.500.000`, `Rp2.125.000`, `Rp500.000`) yield **identical** indicator and composite scores. |
| 6 | Zero confirmed spending vs. missing data | Backend unit | `5` `NO_SPENDING` days != `5` `UNKNOWN` days (`LIMITED`/`NO_EXPENSE_BASELINE` vs `UNKNOWN`). |
| 7 | `NO_SPENDING` & `INCOMPLETE` | Backend unit/int | `NO_SPENDING` confirmed (`SPENDING_AWARENESS` `100`, no `/0`); `INCOMPLETE` excluded (`+0`, never `Rp0`). |
| 8 | `DAILY_SUMMARY` tracking status | Backend unit/int | Counts as confirmed aggregate day, remains read-only, receives `0.60` awareness credit (`P22-D03`), triggers category-budget caveat; `> 50%` forces `LIMITED`. |
| 9 | `BUDGET_DISCIPLINE` `<= 1.0` boundary (`P22-D04`) | Backend unit/int, UI | `actual == budget` scores `100` with explicit `behavior_engine.py` `>= 1.0` boundary disclosure. |
| 10 | Conflicting detail + `DAILY_SUMMARY` | Backend unit/int | Fails closed with `HTTP 409 CONFLICT`. |
| 11 | Unauthorized admin access & User A/B isolation | Backend int | Admin JWT → `403 FORBIDDEN`; User B requesting User A's `period_id` → `404 NOT_FOUND`. |
| 12 | Under-18 consent enforcement | Flutter & Next.js | Unsatisfied consent redirects `/app/health-check` → `/app/onboarding` and `/health-check` → `/onboarding`. |
| 13 | Deterministic calculations, equal weights (`P22-D05`), band labels (`P22-D06`), `algorithm_version` | Backend, Flutter, Next.js | Bit-for-bit reproducibility, exact `1/k` re-normalization, neutral Indonesian bands, `"HEALTH_CHECK_V1"`. |
| 14 | Recommendation correctness | Backend unit/int | Matches observed gaps with allowlisted internal `action_target`s only. |
| 15 | Flutter `InsightsPage` CTA, `/app/health-check` & 5-tab preservation (`P22-D07`) | `test/features/health_check/*` | Secondary CTA navigates to `/app/health-check`, preserves live 5 bottom tabs (`Dashboard`, `Transaksi`, `Anggaran`, `Tracking`, `Pengaturan`), `>= 44dp` targets, `360dp` no overflow, zero `dashboard_page.dart` changes. |
| 16 | Next.js `/health-check` & OpenAPI parity | Frontend & Backend | Tier 1 + Tier 2 DOM tests, `import "server-only"` isolation, `tsc`, `eslint`, `.env*`-isolated `next build --webpack`, OpenAPI `66/66` (`0` broken `$ref`s). |
| 17 | Full cross-stack regression & integrity | All suites | Existing backend (`129`), Next.js (`117`), Flutter (`N_baseline`, ref `279` incl. `31` What If? & `22` Scenario Lab), `dart format` (`0` changed), `flutter analyze` (`0` issues), `SERVICE_ROLE_REFS=0`, `git diff --check` (`0`). |

*Dependencies:* **Zero new external packages required.**

---

## 14. Stage-by-Stage Implementation Sequence

| Stage | Current Status | Scope |
|---|---|---|
| **Stage 0 — Scoring Governance & Methodology Approval** | **`COMPLETE — APPROVED WITH TWO CLARIFICATIONS (`2026-12-03`)`** | `P22-D01`–`P22-D08` approved Option A with mandatory exhaustive readiness (`P22-D01`) and live 5-tab / `InsightsPage` CTA (`P22-D07`) clarifications captured in Revision 2. |
| **Stage 1 — Backend Engine, Endpoint & OpenAPI** | **`ON HOLD — NOT AUTHORIZED (Requires separate Gate 3 after `F6-02`)`** | Stage 1 full 64-char SHA-256 lock on overlapping targets (`main.py`, `openapi.json`, etc.); implement `health_check_engine.py`, `health_check.py`, schemas, router, tests. |
| **Stage 2 — Flutter Android (`/app/health-check`)** | **`ON HOLD — NOT AUTHORIZED`** | Full 64-char SHA-256 lock on `router.dart`, `insights_page.dart`, `sakuva_financial_api.dart`; implement `lib/features/health_check/*`, `InsightsPage` secondary CTA (`P22-D07`), tests. |
| **Stage 3 — Next.js Web Portal (`/health-check`)** | **`ON HOLD — NOT AUTHORIZED`** | Full 64-char SHA-256 lock on `app-shell.tsx`; implement `/health-check`, server-only loader, `HealthCheckWorkspace`, Tier 1 + Tier 2 tests, `.env*`-isolated Webpack build. |
| **Stage 4 — Cross-Stack Regression & Integrity Audit** | **`ON HOLD — NOT AUTHORIZED`** | Full pytest, OpenAPI `66/66` parity, Next.js checks, empirical Flutter regression (`N_final = N_baseline + N_new`), `SERVICE_ROLE_REFS=0`, `git diff --check`, working-tree audit. |

---

## 15. Dependencies & Prerequisites

1. **`F6-02` Milestone Priority:** Implementation stays **on hold** until after `F6-02` concludes (`2026-12-06` dry-run and `2026-12-07` presentation) and separate explicit Gate 3 authorization is granted.
2. **Pre-Edit SHA-256 Overlap Lock:** Before any Stage 1–3 edits to overlapping uncommitted files (`lib/app/router.dart`, `lib/features/insights/insights_page.dart`, `frontend/components/app-shell.tsx`), Stage 1 must record complete 64-character SHA-256 pre-edit digests (consistent with Plan 021 `REM-03`; Git checkpoint planning remains `NOT AUTHORIZED`).

---

## 16. Risk Register and Mitigation

| Risk | Severity | Mitigation |
|---|---|---|
| Arbitrary/punitive scoring demotivates youth with low allowances | **High** | Approved scale-invariant ratios & spending-normalized runway (`P22-D03`); mandatory small-allowance fairness test (`Case #5`). |
| Misleading score shown when tracking is incomplete | **High** | Hard suppression on `UNKNOWN` and `INSUFFICIENT`; exhaustive `LIMITED` limitation banner (`P22-D01`/`P22-D02`); never coerce missing days to `Rp0`. |
| Bottom-tab label drift between Blueprint prose and live `router.dart` | **Medium** | Explicit preservation of verified live 5 tabs (`Dashboard`, `Transaksi`, `Anggaran`, `Tracking`, `Pengaturan`) and in-page `InsightsPage` CTA (`P22-D07`). |
| Latency regression from multiple PostgREST calls (`F6-FIND-01` class) | **Medium** | Single concurrent `load_period_ledger()` (`asyncio.gather`) per request; zero duplicate period queries. |
| Overlapping uncommitted edits in `router.dart`, `insights_page.dart`, `app-shell.tsx` | **Medium** | Mandatory complete 64-character SHA-256 baseline verification before editing each overlapping target. |
| Disruption to `F6-02` Dec 6–7 demo | **High** | Zero repository writes now; Stage 1–4 strictly held until after `2026-12-07` + separate Gate 3 authorization. |

---

## 17. Measurable Acceptance Criteria (`AC-22-01`–`AC-22-10`)

- [x] **`AC-22-01`:** All 8 Project Owner decisions (`P22-D01`–`P22-D08`) approved (`Option A` with two mandatory clarifications) in Revision 2.
- [ ] **`AC-22-02`:** `GET /api/v1/intelligence/health-check` executes deterministically from `PeriodLedgerInput` with `algorithm_version = "HEALTH_CHECK_V1"` and zero DB writes/migrations.
- [ ] **`AC-22-03`:** Exhaustive 4-state readiness (`UNKNOWN`, `INSUFFICIENT`, `SUFFICIENT`, `LIMITED` fallback incl. 5–6 confirmed days `>= 70%`) enforces `overall_score = null` (`score_suppressed == true`) on `UNKNOWN`/`INSUFFICIENT` (keeping factual `FINANCIAL_CONSISTENCY` diagnostic on `INSUFFICIENT`), limitation banner on `LIMITED`, read-only `DAILY_SUMMARY`, and `HTTP 409` on detail/summary conflicts.
- [ ] **`AC-22-04`:** Small-allowance fairness test (`Case #5`) passes deterministically; `BUDGET_DISCIPLINE` `<= 1.0` + `behavior_engine.py` disclosure holds (`P22-D04`); zero credit/loan/shaming wording.
- [ ] **`AC-22-05`:** Admin JWT receives `HTTP 403 FORBIDDEN`; cross-user isolation & under-18 consent gate pass on both Flutter and Next.js; `SERVICE_ROLE_REFS=0`.
- [ ] **`AC-22-06`:** Flutter `/app/health-check` enters from `InsightsPage` secondary CTA (`P22-D07`), preserves verified live 5 bottom tabs (`Dashboard`, `Transaksi`, `Anggaran`, `Tracking`, `Pengaturan`), `SakuvaTheme`, `>= 44dp` targets, `360dp` overflow-free layout, zero `dashboard_page.dart` changes, and zero client-side score duplication.
- [ ] **`AC-22-07`:** Next.js `/health-check` (`P22-D08` Option A) enforces `force-dynamic`, `requireOnboardingComplete()`, `import "server-only"` loader, parity with Flutter, and zero client-side score duplication.
- [ ] **`AC-22-08`:** OpenAPI parity `66/66` (`0` broken `$ref`s), all `17` consolidated verification matrix rows passing, and `0` regressions across backend, Next.js, and Flutter (`N_final = N_baseline + N_new`).
- [ ] **`AC-22-09`:** `dart format --output=none --set-exit-if-changed lib test` (`0` changed), `flutter analyze --no-pub` (`0` issues), `tsc --noEmit` (`0`), `eslint .` (`0/0`), `.env*`-isolated `next build --webpack` (`exit 0`), `git diff --check` (`exit 0`).
- [ ] **`AC-22-10`:** Strict allowlist compliance, `0` `.env*` access, `0` unauthorized Git/remote ops, and explicit tracking of physical-device UAT & live-student validation as post-implementation checks.

---

## 18. Rollback and Regression Considerations

- **Database Rollback:** Not applicable (`0` schema migrations in Phase 1 MVP).
- **Code Rollback:** Completely additive across `backend/app/{schemas,services,api/v1}/health_check*`, `lib/features/health_check/*`, `frontend/app/(user)/health-check/*`, plus narrow additive registrations in `main.py`, `openapi.json`, `router.dart`, `insights_page.dart`, and `app-shell.tsx`. Removing the new files and reverting those narrow registrations restores the exact prior state without touching `what_if`, `scenario_lab`, `behavior`, `forecast`, `guidance`, or `dashboard_page.dart` (never using destructive Git resets).

---

## 19. Implementation Authorization Gate

| Gate / Activity | Current Status (`2026-12-03`) |
|---|---|
| **Plan 022 Revision 2 Content (`P22-D01`–`P22-D08`)** | **`APPROVED WITH TWO CLARIFICATIONS`** *(Document approval is NOT implementation permission)* |
| **Gate 2 — Repository Plan Storage (`plans/`)** | **`NOT AUTHORIZED`** |
| **Gate 3 — Implementation Execution (Stages 1–4)** | **`ON HOLD — SEPARATE EXPLICIT IMPLEMENTATION AUTHORIZATION REQUIRED AFTER F6-02`** |
| **Gate 4 — Git Staging, Commit, Push & Remote Ops** | **`NOT AUTHORIZED`** |
| **Git Checkpoint Planning** | **`NOT AUTHORIZED`** |

---

## 20. Final Approved Decision Summary & Next Prerequisite Gate

All eight methodology and scope decisions (**`P22-D01`–`P22-D08`**) are formally recorded as **`APPROVED` (`Option A` with the `P22-D01` exhaustive classification & `P22-D07` verified 5-tab/`InsightsPage` CTA clarifications)**.

The **only remaining prerequisite gate** prior to starting Stage 1 (after the `2026-12-06`/`2026-12-07` `F6-02` presentation milestone completes) is a **separate, explicit Project Owner Gate 3 authorization** (and optional Gate 2 repository storage authorization if desired at that time).
