# SAKUVA — Plan 022: Financial Health Check (Read-Only, Explainable MVP)

## 1. Document Metadata, Status, and Authorization Boundary

| Field | Value |
|---|---|
| **Plan ID** | `022` |
| **Revision** | `1` *(Initial Standalone Proposal — DRAFT FOR PROJECT OWNER REVIEW)* |
| **Title** | SAKUVA Financial Health Check — Read-Only, Explainable MVP |
| **Status** | `DRAFT — PENDING_PROJECT_OWNER_REVIEW` |
| **Prepared Date** | `2026-12-03` |
| **Target Preparation Deadline** | Prior to completion of `F6-02` presentation (`2026-12-07`) |
| **Project** | SAKUVA Informatics — *“Uangmu, Lebih Terarah.”* |
| **Repository Reference** | `D:\Flutter\sakuva` *(read-only inspection only; zero repository files created or modified)* |
| **Standalone Artifact Location** | Outside repository (Antigravity Artifact Directory) |
| **Verified Pre-Plan Git Baseline** | Branch `feature/f1-03-database-foundation`, HEAD `fe0f9e3ab5051986ee71d3f006bbc4788874e9be`, `48` working-tree entries, `0` staged |
| **Plan 022 Preparation Authorization** | `AUTHORIZED` (`2026-12-03` — Read-only inspection and standalone planning only) |
| **Gate 1 — Scoring Governance & Plan 022 Content Approval (`P22-D01`–`P22-D08`)** | **`PENDING_PROJECT_OWNER_APPROVAL`** |
| **Gate 2 — Repository Plan Storage (`plans/022-financial-health-check-mvp.md`)** | **`NOT AUTHORIZED`** |
| **Gate 3 — Implementation Execution (Stages 1–4)** | **`NOT AUTHORIZED`** |
| **Gate 4 — Git Staging, Commit, Push & Remote Ops** | **`NOT AUTHORIZED`** |

> **MANDATORY AUTHORIZATION BOUNDARY:** This document is a standalone planning proposal only. It grants **zero authority** to create or modify repository files, implement backend/mobile/web code, alter OpenAPI contracts, run migrations, modify `docs/DEVELOPMENT_ROADMAP.md`, access `.env*` files, or perform Git/remote operations. Implementation begins **only** after explicit Project Owner approval of all unresolved decisions (`P22-D01`–`P22-D08`) and separate execution authorization, and must not interfere with the `2026-12-06` `F6-02` dry-run or `2026-12-07` presentation.

---

## 2. Executive Summary

**Financial Health Check** (Blueprint v1.1 Pillar 01 — *Priority P1 Flagship Innovation*) is the only P1 innovation currently **`NOT IMPLEMENTED`** across SAKUVA's stack (while **What If?** [Plan 020 Rev 2] and **Scenario Lab** [Plan 021 Rev 2] both have verified local Flutter MVPs).

Plan 022 proposes a **bounded, stateless, read-only, explainable Financial Health Check MVP** that:
1. Executes **100% authoritatively in FastAPI** via a pure deterministic module (`backend/app/services/health_check_engine.py`) exposed through a single caller-JWT read-only endpoint (`GET /api/v1/intelligence/health-check`), reusing the existing concurrent `load_period_ledger()` and fail-closed `_index_and_validate_ledger()` (`HTTP 409` conflict guard).
2. Requires **zero database migrations and zero persistent health-check history tables** in Phase 1.
3. Enforces a strict four-state **Data Readiness gate** (`SUFFICIENT`, `LIMITED`, `INSUFFICIENT`, `UNKNOWN`) that **suppresses the composite overall score** whenever data is `INSUFFICIENT` or `UNKNOWN` and never converts missing/incomplete tracking days into `Rp0`.
4. Proposes **five scale-invariant, small-allowance-fair indicators** (`Financial Consistency`, `Spending Awareness`, `Budget Discipline`, `Saving Habit`, `Emergency Readiness`) using ratios and spending-normalized runway days rather than absolute Rupiah wealth thresholds—with every proposed threshold, weight, and policy choice explicitly marked **`PROPOSED PROJECT OWNER DECISION`** (`P22-D01`–`P22-D08`).
5. Delivers thin, consistent read-only views on **Flutter Android** (`/app/health-check`, preserving all `5` bottom tabs) and **Next.js User Portal** (`/health-check`, `force-dynamic`, `requireOnboardingComplete()`, `import "server-only"`), with zero duplicated scoring logic in clients and explicit **`HTTP 403`** denial for admin accounts.

---

## 3. Current Implementation Baseline & Evidence References

All repository evidence below was verified via **strictly read-only inspection** on `2026-12-03` (zero `.env*` access; historical test results explicitly labeled as historical):

### 3.1 Live Repository State (`VERIFIED` `2026-12-03`)
- **Branch:** `feature/f1-03-database-foundation` | **HEAD:** `fe0f9e3ab5051986ee71d3f006bbc4788874e9be` | **Staged:** `0` | **Working-Tree Entries:** `48` *(matches the last reported baseline verbatim; zero discrepancies detected)*.
- **Existing Financial Health Check Code:** `0` backend modules/endpoints, `0` Flutter screens/controllers, `0` Next.js routes/components, `0` DB tables, `0` tests.

### 3.2 Directly Inspected Reusable Primitives (`VERIFIED` `2026-12-03`)

| Layer | Inspected File & Symbols | Reusable Capability for Plan 022 |
|---|---|---|
| **Backend Repository** | [`backend/app/repositories/dashboard.py`](file:///d:/Flutter/sakuva/backend/app/repositories/dashboard.py#L138-L186) (`load_period_ledger`, `list_all_caller_periods`) | Fetches `incomes`, `expenses`, `daily_summaries`, `daily_tracking`, `budgets`, and `categories` **concurrently via `asyncio.gather`** under caller JWT (avoids sequential fan-out latency like `F6-FIND-01`). |
| **Backend Aggregation** | [`backend/app/services/financial_aggregator.py`](file:///d:/Flutter/sakuva/backend/app/services/financial_aggregator.py#L30-L60) (`PeriodLedgerInput`, `_index_and_validate_ledger`, `compute_dashboard_summary`, `compute_budget_statuses`, `jakarta_today`) | Authoritative fail-closed detail-vs-summary `ConflictError` (`HTTP 409`), integer Rupiah totals, `available_balance`, and budget utilization. |
| **Backend Period Resolution** | [`backend/app/services/dashboard.py`](file:///d:/Flutter/sakuva/backend/app/services/dashboard.py#L21-L40) (`_resolve_target_period`) | Deterministic resolution of `period_id` or active/current period covering `as_of_date`. |
| **Backend Intelligence Patterns** | [`backend/app/services/behavior_engine.py`](file:///d:/Flutter/sakuva/backend/app/services/behavior_engine.py#L1-L60), [`backend/app/services/forecast_engine.py`](file:///d:/Flutter/sakuva/backend/app/services/forecast_engine.py#L1-L60), [`backend/app/api/v1/forecast.py`](file:///d:/Flutter/sakuva/backend/app/api/v1/forecast.py#L28-L62), [`backend/app/api/v1/learning.py`](file:///d:/Flutter/sakuva/backend/app/api/v1/learning.py#L31-L66), [`backend/app/main.py`](file:///d:/Flutter/sakuva/backend/app/main.py#L15-L42) | Exact conventions for `_require_non_admin()` (`HTTP 403`), `ALGORITHM_VERSION` reporting, `Fraction` exact arithmetic, `DataQuality` classification, and `ErrorEnvelope` (`401`/`403`/`404`/`409`/`422`). |
| **Flutter Client** | [`lib/app/router.dart`](file:///d:/Flutter/sakuva/lib/app/router.dart#L22-L112), [`lib/app/theme/sakuva_theme.dart`](file:///d:/Flutter/sakuva/lib/app/theme/sakuva_theme.dart#L3-L28), [`lib/core/format/rupiah_formatter.dart`](file:///d:/Flutter/sakuva/lib/core/format/rupiah_formatter.dart#L2-L78) | `ShellRoute` with `5` bottom tabs, automatic `authRedirect` & `consentRedirect` on `/app/*`, Material 3 `SakuvaTheme`, integer `RupiahFormatter`, plain `ChangeNotifier`. |
| **Next.js Portal** | [`frontend/app/(user)/layout.tsx`](file:///d:/Flutter/sakuva/frontend/app/(user)/layout.tsx#L1-L27), [`frontend/app/(user)/forecast/page.tsx`](file:///d:/Flutter/sakuva/frontend/app/(user)/forecast/page.tsx#L1-L61) | `force-dynamic`, `requireUser()`, `requireOnboardingComplete()` (under-18 consent gate), `import "server-only"` loader pattern, `cache: "no-store"`. |
| **PostgreSQL Schema** | `supabase/migrations/*.sql` (`22` existing tables) | Confirms all required read-only source tables exist with owner-only RLS (`financial_periods`, `income_transactions`, `expense_transactions`, `daily_expense_summaries`, `daily_tracking_status`, `budgets`, `categories`, `behavior_insights`, `forecast_runs`). |

### 3.3 Historical Test & Governance Baselines (Explicitly Distinguished from Fresh Runs)
- **Historical Accepted `F6-01` Baseline (`2026-12-02` — NOT re-run during Plan 022 prep):** `210/210` pgTAP, `0/0` DB lint, `129/129` FastAPI pytest, `65/65` OpenAPI parity, `117/117` Next.js tests (`0` TS errors, `0` ESLint issues, `next build --webpack` `PASS`), `SERVICE_ROLE_REFS=0`.
- **Recent Verified Flutter Baseline (`2026-12-03` post-Plan-021 Stage 5 — NOT re-run during Plan 022 prep):** `279/279` Flutter tests (`226` core + `31` What If? + `22` Scenario Lab), `0` analyzer issues, `85` formatted files (`0` changed).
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

### 5.1 Proposed Bounded MVP Scope (Not Yet Authorized)
- **Backend:** Pure deterministic `backend/app/services/health_check_engine.py`, thin `backend/app/services/health_check.py`, schemas `backend/app/schemas/health_check.py`, read-only router `GET /api/v1/intelligence/health-check`, additive OpenAPI contract sync (`65 -> 66` ops), and comprehensive unit + integration tests.
- **Flutter Android:** `/app/health-check` screen (`lib/features/health_check/*`) inside `ShellRoute` preserving all `5` bottom tabs, plus controller/widget/router tests.
- **Next.js Web Portal:** `/health-check` dynamic SSR route (`frontend/app/(user)/health-check/`) with `import "server-only"` loader and `HealthCheckWorkspace`, plus Tier 1 + Tier 2 DOM tests.
- **Database:** **`0` new migrations, `0` new tables, `0` persistent health-check history.**

### 5.2 Explicit Exclusions (Strictly Out of Plan 022 Scope)
1. Implementation of Financial Health Check during this preparation task (`NOT AUTHORIZED`).
2. Database migrations, schema changes, or persistent `financial_health_snapshots` / historical health tracking.
3. Creditworthiness, loan eligibility, credit-risk, or investment/product recommendation scoring.
4. Bank/e-wallet automatic aggregation (`Pillar 05C`) or CSV/statement import (`Pillar 05B`).
5. Expansion or refactoring of Scenario Lab (`Plan 021`), What If? (`Plan 020`), or Financial Learning Companion (`PH-05`).
6. Interactive Quiz implementation (`FR-19 REMOVED`; `WS-7 / M-07` remains `DEFERRED / BLOCKED`).
7. Breaking changes to any existing PH-01–PH-05 API or tracking contract.
8. Remote deployment, remote Supabase operations, Git staging/commits/pushes, or `.env*` inspection.

---

## 6. Data Readiness Model

### 6.1 Confirmed-Day Counting Rules (Preserving Existing SAKUVA Contracts)
Within the selected period's **elapsed evaluation window** (`start_date` through `min(as_of_date, end_date)`, inclusive; `elapsed_days = max(0, (eval_end - start_date).days + 1)`):
- **Confirmed day (`+1`):** A calendar date whose `daily_tracking_status` is explicitly `COMPLETE`, `NO_SPENDING`, or `DAILY_SUMMARY` (verified through `_index_and_validate_ledger()`, which fails closed with `HTTP 409 Conflict` if both detail expenses and a `DAILY_SUMMARY` exist for the same date).
- **Unconfirmed day (`+0`, NEVER `Rp0`):** A calendar date with status `INCOMPLETE`, `UNKNOWN`, or no tracking row. Absence of expense rows is **never** treated as `Rp0` spending unless `daily_tracking_status` explicitly records `NO_SPENDING`.
- **Detail-confirmed day (`+1`):** `COMPLETE` or `NO_SPENDING`. (`DAILY_SUMMARY` is a valid confirmed aggregate day, remains strictly read-only, and is never split into fake category line items.)

### 6.2 Four-State Readiness Classification *(Thresholds Marked `PROPOSED PROJECT OWNER DECISION: P22-D01`)*

| Readiness State | Proposed Qualification Criteria *(Subject to `P22-D01`)* | Overall Score Behavior | Partial Indicator Behavior *(Subject to `P22-D02`)* | User-Facing Indonesian Explanation |
|---|---|---|---|---|
| **`UNKNOWN`** | No active/selected period exists, OR `elapsed_days == 0` (period starts in the future), OR `confirmed_days == 0` (zero confirmed tracking days in the period). | **SUPPRESSED (`null`)** | All habit indicators `UNAVAILABLE` (except clear empty/untracked state explanation). | *"Belum ada catatan harian terkonfirmasi pada periode ini. Hari tanpa catatan tidak dianggap Rp0—mulai check-in harian agar SAKUVA bisa menyusun gambaran kebiasaanmu."* |
| **`INSUFFICIENT`** | Period exists with `confirmed_days >= 1`, BUT `confirmed_days < 5` **OR** `coverage_ratio < 0.40` *(aligned with SAKUVA's established `5`-day minimum window in `forecast_engine.py`, pending `P22-D01`)*. | **SUPPRESSED (`null`)** | **Proposed (`P22-D02`):** Show `Financial Consistency` (factual coverage ratio) as an informational diagnostic only, while suppressing/marking remaining habit indicators `INSUFFICIENT_DATA`. | *"Data terkonfirmasi baru X dari Y hari berjalan. Untuk menjaga keakuratan, skor ringkas belum ditampilkan sampai minimal 5 hari terkonfirmasi (≥40% periode berjalan)."* |
| **`LIMITED`** | `confirmed_days >= 5` AND `coverage_ratio >= 0.40`, BUT (`coverage_ratio < 0.70` **OR** `< 3` evaluable indicators out of `5` **OR** `daily_summary_days / confirmed_days > 0.50`). | **DISPLAYED WITH EXPLICIT LIMITATION BANNER** *(or optionally suppressed under `P22-D01` Option B)* | Available indicators displayed with exact data basis; unavailable/unconfigured indicators explicitly marked `NOT_APPLICABLE` / `INSUFFICIENT_DATA` and excluded from denominator. | *"Gambaran kebiasaan sudah dapat dihitung dengan keterbatasan (X dari Y hari terkonfirmasi; sebagian pos belum terisi lengkap). Jadikan hasil ini sebagai panduan awal, bukan penilaian mutlak."* |
| **`SUFFICIENT`** | `confirmed_days >= 7` AND `coverage_ratio >= 0.70` AND `>= 3` evaluable indicators (including `Financial Consistency` & `Spending Awareness`) AND no source conflict (`409`). | **DISPLAYED WITH FULL EXPLANATION** | All evaluable indicators displayed with basis, period, and recommendations; unconfigured optional indicators (e.g., no budgets set) cleanly excluded without penalty. | *"Data periode ini cukup lengkap (X dari Y hari terkonfirmasi) untuk menampilkan gambaran kebiasaan pengelolaan uang sakumu secara transparan."* |

*Conflict Handling:* If `_index_and_validate_ledger()` detects conflicting detail transactions and a `DAILY_SUMMARY` on the same date, the endpoint **fails closed with `HTTP 409 CONFLICT`** (`DAILY_SUMMARY_DETAIL_CONFLICT`), consistent with `dashboard.py`, `behavior.py`, and `forecast.py`.

---

## 7. Proposed Indicator Definitions and Formulas

> **Governance Notice:** All numeric thresholds, bands, and score mappings below are **proposed analytical candidates**, NOT approved policy. Every numeric cutoff and weight requires explicit Project Owner approval under **`P22-D03`–`P22-D06`**. All financial totals use integer Rupiah (`int`) and exact rational (`Fraction`) intermediate ratios, rounded deterministically to integer `0–100` sub-scores only when evaluable.

### Indicator 1 — `FINANCIAL_CONSISTENCY` (*Konsistensi Pencatatan*)
- **Purpose & Behavior Measured:** Measures how regularly the user confirms their daily financial state (including explicit `NO_SPENDING` days).
- **Required Source Data:** `financial_periods` (`start_date`, `end_date`), `daily_tracking_status` (`COMPLETE`, `NO_SPENDING`, `DAILY_SUMMARY`, `INCOMPLETE`, `UNKNOWN`).
- **Formula & Steps *(PROPOSED: `P22-D03`)*:**
  - `confirmed_days = count(dates in [start_date, eval_end] with status in {COMPLETE, NO_SPENDING, DAILY_SUMMARY})`
  - `coverage_ratio = Fraction(confirmed_days, elapsed_days)`
  - `indicator_score = round(coverage_ratio * 100)` (`0..100`, integer).
- **Minimum Data:** `elapsed_days >= 1` and `confirmed_days >= 1`.
- **Exclusion / Suppression:** Suppressed (`UNAVAILABLE`) when `elapsed_days == 0` or `confirmed_days == 0` (`UNKNOWN` readiness).
- **Interpretation & Limitations:** 100% scale-invariant (independent of allowance size). Measures recording habit only—never implies high income or low spending.
- **Illustrative Example *(Illustrative Data Only)*:** `elapsed_days = 10`, `6 COMPLETE + 1 NO_SPENDING + 1 DAILY_SUMMARY = 8 confirmed_days` → `coverage_ratio = 8/10 = 0.80` → `indicator_score = 80`.
- **Indonesian Explanation:** *"Kamu mengonfirmasi catatan pada 8 dari 10 hari berjalan (80%). Konsistensi ini membantu gambaran keuanganmu tetap akurat."*

### Indicator 2 — `SPENDING_AWARENESS` (*Kesadaran Pengeluaran*)
- **Purpose & Behavior Measured:** Measures how much of the user's confirmed tracking uses itemized detail (`COMPLETE` or `NO_SPENDING`, enabling category visibility) vs. aggregate-only `DAILY_SUMMARY`.
- **Required Source Data:** `daily_tracking_status`, `expense_transactions` (presence of categorized detail on `COMPLETE` days).
- **Formula & Steps *(PROPOSED: `P22-D03`)*:**
  - `detail_confirmed_days = count(status in {COMPLETE, NO_SPENDING})`
  - `summary_confirmed_days = count(status == DAILY_SUMMARY)`
  - Proposed non-punitive credit: `DAILY_SUMMARY` receives partial awareness credit (`0.60`, since user still consciously logged daily total without being shamed) while `COMPLETE`/`NO_SPENDING` receives `1.00`:
    `awareness_ratio = (detail_confirmed_days * 1 + summary_confirmed_days * Fraction(3, 5)) / confirmed_days`
    `indicator_score = round(awareness_ratio * 100)` (`60..100` for any confirmed data).
- **Minimum Data:** `confirmed_days >= 5` (when readiness is `LIMITED` or `SUFFICIENT`).
- **Exclusion / Suppression:** Suppressed (`INSUFFICIENT_DATA`) when readiness is `INSUFFICIENT` or `UNKNOWN`.
- **Interpretation & Limitations:** `DAILY_SUMMARY` is respected as valid low-friction tracking (minimum `60` even if 100% summary days), never treated as missing data or zero spending. Does not judge *what* categories a student bought.
- **Illustrative Example *(Illustrative Data Only)*:** `8` confirmed days (`6 COMPLETE`, `1 NO_SPENDING`, `1 DAILY_SUMMARY`) → `(7 * 1 + 1 * 0.6) / 8 = 7.6 / 8 = 0.95` → `indicator_score = 95`.
- **Indonesian Explanation:** *"7 dari 8 hari terkonfirmasi dicatat secara rinci (dan 1 hari lewat Ringkasan Harian), sehingga kamu bisa melihat pola kategori pengeluaranmu dengan jelas."*

### Indicator 3 — `BUDGET_DISCIPLINE` (*Kedisiplinan Anggaran*)
- **Purpose & Behavior Measured:** Measures alignment between actual confirmed spending and the user's own configured budgets (`budgets`).
- **Required Source Data:** `budgets` (`amount > 0`), `compute_budget_statuses()` from `financial_aggregator.py`.
- **Formula & Steps *(PROPOSED: `P22-D03`, `P22-D04`)*:**
  - Evaluate all configured budgets (`B` budgets where `budget_amount > 0`).
  - For each budget `b`, `u_b = Fraction(actual_expense_b, budget_amount_b)`.
  - Per-budget sub-score (piecewise smooth, non-punitive):
    - If `u_b <= 1` (`actual <= budget`): `100` *(or `< 1` if strictly aligned to `BUDGET_EXCEEDED >= 1.0`, flagged in `P22-D04`)*
    - If `1 < u_b <= 1.5`: linear ramp `100 - ((u_b - 1) / 0.5) * 60` (`100 -> 40`)
    - If `u_b > 1.5`: floored at `20` (never drops to punitive `0` on one rough month).
  - `indicator_score = round(mean(sub_scores))`.
- **Minimum Data:** Readiness in `{LIMITED, SUFFICIENT}` AND `>= 1` configured budget (`budget_amount > 0`).
- **Exclusion / Suppression:** If the user configured **`0` budgets**, status is **`NOT_CONFIGURED`** and the indicator is **excluded from the composite score denominator** (never scored `0`!) with a gentle tip to try setting one budget. If period contains `DAILY_SUMMARY` days, category-level budgets carry an explicit caveat that `DAILY_SUMMARY` totals are uncategorized.
- **Interpretation & Limitations:** Scale-invariant (a `Rp50.000` budget and a `Rp500.000` budget are evaluated identically). Only reflects user-defined limits.
- **Illustrative Example *(Illustrative Data Only)*:** Budget 1 `Makan` (`Rp200.000`, spent `Rp180.000`, `u = 0.90` → `100`); Budget 2 `Jajan` (`Rp100.000`, spent `Rp115.000`, `u = 1.15` → `82`) → `indicator_score = round((100 + 82) / 2) = 91`.
- **Indonesian Explanation:** *"1 dari 2 anggaran berjalan sesuai batas dan 1 pos sedikit melewati batas (115%). Kamu bisa meninjau batas pos tersebut atau mencoba simulasi di What If?."*

### Indicator 4 — `SAVING_HABIT` (*Kebiasaan Menyisihkan Dana*)
- **Purpose & Behavior Measured:** Measures net positive cashflow retention relative to recorded period income (proxy for ability to keep a margin from allowance, since dedicated savings-goal accounts `FUT-01` are not yet implemented).
- **Required Source Data:** `financial_periods.opening_balance`, `income_transactions`, confirmed expenses (`expense_transactions` + `daily_expense_summaries`) via `compute_dashboard_summary()`.
- **Formula & Steps *(PROPOSED: `P22-D03`)*:**
  - Require `total_income > 0` (recorded period inflows).
  - `net_margin = total_income - total_confirmed_expense`
  - `retention_ratio = Fraction(net_margin, total_income)`
  - Proposed youth-fair mapping (capped at `20%` target margin so modest student saving rates reach full score):
    - `retention_ratio >= 0.20` → `100`
    - `0 <= retention_ratio < 0.20` → `50 + round((retention_ratio / 0.20) * 50)` (`50..100`)
    - `-0.25 <= retention_ratio < 0` → `25 + round(((retention_ratio + 0.25) / 0.25) * 25)` (`25..50`)
    - `retention_ratio < -0.25` → `20` (non-shaming floor).
- **Minimum Data:** Readiness in `{LIMITED, SUFFICIENT}` AND `total_income > 0`.
- **Exclusion / Suppression:** If `total_income == 0` (e.g., student only tracks expenses or lives solely off `opening_balance`), mark **`UNAVAILABLE_NO_INCOME_BASELINE`** and exclude from composite denominator (never divide by zero or penalize!).
- **Interpretation & Limitations:** **Explicit Proxy Limitation:** Because SAKUVA MVP does not yet separate dedicated savings transfers (`FUT-01`), this indicator measures *recorded period net surplus ratio*, not off-app bank savings. 100% scale-invariant: saving `Rp30.000` out of `Rp300.000` (`10%` → `75`) equals saving `Rp300.000` out of `Rp3.000.000` (`10%` → `75`).
- **Illustrative Example *(Illustrative Data Only)*:** Small allowance `total_income = Rp300.000`, `total_confirmed_expense = Rp255.000` → `net_margin = Rp45.000` → `retention_ratio = 0.15` → `50 + round((0.15/0.20)*50) = 88`.
- **Indonesian Explanation:** *"Dari pemasukan tercatat Rp300.000, tersisa selisih positif Rp45.000 (15%). Rasio ini dihitung proporsional terhadap uang sakumu, bukan dari besar kecilnya nominal."*

### Indicator 5 — `EMERGENCY_READINESS` (*Kesiapan Dana Cadangan*)
- **Purpose & Behavior Measured:** Measures how many days of the user's own confirmed average daily spending could be buffered by their current positive recorded `available_balance`.
- **Required Source Data:** `available_balance` (`opening_balance + total_income - total_confirmed_expense`) and `avg_daily_confirmed_expense = Fraction(total_confirmed_expense, confirmed_days)`.
- **Formula & Steps *(PROPOSED: `P22-D03`)*:**
  - Require `confirmed_days >= 5` and `avg_daily_confirmed_expense > 0`.
  - If `available_balance <= 0` → `buffer_days = 0`, `indicator_score = 20` (neutral low-buffer state, never shaming).
  - Else `buffer_days = Fraction(available_balance, avg_daily_confirmed_expense)`.
  - Proposed youth allowance scale (capped at `14` days of personal spending buffer, realistic for weekly/monthly student allowances rather than adult 6-month salary rules):
    - `buffer_days >= 14` → `100`
    - `0 < buffer_days < 14` → `20 + round((buffer_days / 14) * 80)` (`20..100`).
- **Minimum Data:** Readiness in `{LIMITED, SUFFICIENT}` AND `avg_daily_confirmed_expense > 0`.
- **Exclusion / Suppression:** If `avg_daily_confirmed_expense == 0` (e.g., all confirmed days are `NO_SPENDING`), mark **`NO_EXPENSE_BASELINE`** and exclude from denominator (zero division-by-zero; never treats zero spending as proof of infinite wealth!).
- **Interpretation & Limitations:** **Explicit Proxy Limitation:** Reflects recorded SAKUVA period `available_balance` only (excludes unrecorded cash/bank savings). Normalized strictly to the student's *own* daily spending rate, so a student spending `Rp20.000/day` with `Rp280.000` balance (`14` days → `100`) scores identically to one spending `Rp100.000/day` with `Rp1.400.000` (`14` days → `100`).
- **Illustrative Example *(Illustrative Data Only)*:** `available_balance = Rp210.000`, `avg_daily_confirmed_expense = Rp30.000/hari` → `buffer_days = 7.0 hari` → `20 + round((7/14)*80) = 60`.
- **Indonesian Explanation:** *"Saldo tercatat Rp210.000 setara sekitar 7 hari rata-rata pengeluaran terkonfirmasimu (Rp30.000/hari). Indikator ini hanya menghitung saldo yang tercatat di periode SAKUVA."*

---

## 8. Scoring Methodology & Unresolved Project Owner Decisions (`P22-D01`–`P22-D08`)

### 8.1 Proposed Composite Score Calculation *(PROPOSED PROJECT OWNER DECISION: `P22-D05`)*
- **Hard Suppression Rule (Binding):** When `readiness_status in {"INSUFFICIENT", "UNKNOWN"}` → `overall_score = null`, `score_band = null`, `score_suppressed = true`, with explicit `suppression_reason`.
- **When `readiness_status in {"SUFFICIENT", "LIMITED"}`:**
  - Collect all indicators with `status == "EVALUATED"` (minimum `2` or `3` per `P22-D01`).
  - Re-normalize weights across **only** the evaluated indicators (`effective_weight_i = raw_weight_i / sum(raw_weights of evaluated indicators)`) so unconfigured optional indicators (e.g., `BUDGET_DISCIPLINE = NOT_CONFIGURED` or `SAVING_HABIT = UNAVAILABLE_NO_INCOME_BASELINE`) **never pull the score downward**.
  - Proposed equal-weight default (`P22-D05` Option A): `20%` each across the 5 indicators (`1/k` when `k` indicators are evaluated) — maximally transparent and auditable, with zero opaque tuning.
  - Neutral Indonesian score bands (`P22-D06` — never `"Buruk"`/`"Gagal"`/`"Tidak Sehat"`):
    - `80–100`: `Kebiasaan Terjaga Baik`
    - `60–79`: `Cukup Terarah`
    - `40–59`: `Perlu Penyesuaian Ringan`
    - `0–39`: `Fokus Membangun Dasar`

### 8.2 Unresolved Project Owner Decision Register *(ALL `PENDING_PROJECT_OWNER_DECISION`)*

| Decision ID | Exact Question | Recommended Option & Rationale | Alternatives & Trade-Offs | Impact If Deferred | Approval Required |
|---|---|---|---|---|---|
| **`P22-D01`** | What are the exact confirmed-day & coverage thresholds for `SUFFICIENT` vs `LIMITED` vs `INSUFFICIENT` vs `UNKNOWN`, and should `LIMITED` display a qualified score or suppress it? | **Option A:** `UNKNOWN` (`0` confirmed days), `INSUFFICIENT` (`< 5` days or `< 40%` coverage → score suppressed), `LIMITED` (`>= 5` days & `40%–69%` coverage or `>50%` summary days → score shown with explicit limitation banner), `SUFFICIENT` (`>= 7` days & `>= 70%` coverage). Aligns with `forecast_engine.py`'s 5-day floor. | **Option B:** Suppress `overall_score` on `LIMITED` too (higher caution, fewer users see a score mid-month). **Option C:** Use fixed day count only (`>= 5` / `>= 10`) ignoring coverage %. | Blocks Stage 1 `health_check_engine.py` readiness contract. | Explicit Project Owner approval |
| **`P22-D02`** | When `readiness_status == INSUFFICIENT`, should `Financial Consistency` still display as a factual coverage diagnostic while `overall_score` is suppressed, or hide all indicator numbers? | **Option A:** Show `Financial Consistency` (factual `X/Y` days) + clear progress toward readiness while keeping `overall_score = null` and marking other 4 indicators `INSUFFICIENT_DATA`. Gives actionable motivation without misleading habit scores. | **Option B:** Suppress all 5 indicator scores completely when `INSUFFICIENT`. | Blocks Stage 1–3 UI & API suppression assertions. | Explicit Project Owner approval |
| **`P22-D03`** | Are the proposed indicator formulas (`0.60` `DAILY_SUMMARY` awareness credit, `20%` saving-margin cap, `14`-day student buffer cap, `20` non-shaming floor) approved as `HEALTH_CHECK_V1`? | **Option A:** Approve the proposed youth-calibrated, scale-invariant formulas in §7 (with explicit proxy disclosures for `SAVING_HABIT` and `EMERGENCY_READINESS`). | **Option B:** Custom thresholds (e.g., `7`-day or `30`-day buffer cap, or omitting `EMERGENCY_READINESS` until savings accounts exist). | Hard-blocks Stage 1 engine implementation (Blueprint §6 forbids unapproved scoring). | Explicit Project Owner approval |
| **`P22-D04`** | In `BUDGET_DISCIPLINE`, should exact `actual == budget` (`100%`) count as within budget (`<= 1.0`, score `100`) or exceeded (`>= 1.0`, matching `behavior_engine.py` `BUDGET_EXCEEDED`)? | **Option A:** Treat `actual <= budget` (`<= 1.0`) as within budget for positive discipline while disclosing `behavior_engine.py`'s `>= 1.0` alert boundary (reconcilable alongside deferred `F6-FIND-02`). | **Option B:** Match `behavior_engine.py` strictly (`< 1.0` = full score; `== 1.0` = slight deduction). | Causes boundary mismatch between `Ritme Saku` and `Health Check` tests if unspecified. | Explicit Project Owner approval |
| **`P22-D05`** | Should `overall_score` use equal weights across evaluated indicators (re-normalized when optional indicators are `NOT_CONFIGURED`/`UNAVAILABLE`) or custom weights? | **Option A:** Equal weights (`1/k` re-normalized across evaluated indicators, requiring `k >= 2` for `LIMITED` and `k >= 3` for `SUFFICIENT`). Maximally explainable to students. | **Option B:** Weighted (e.g., `Consistency 25%`, `Budget 25%`, `Awareness 20%`, `Saving 15%`, `Emergency 15%`). Harder to justify without empirical calibration. | Blocks Stage 1 composite score formula. | Explicit Project Owner approval |
| **`P22-D06`** | Are the four neutral Indonesian band labels (`Kebiasaan Terjaga Baik`, `Cukup Terarah`, `Perlu Penyesuaian Ringan`, `Fokus Membangun Dasar`) approved? | **Option A:** Approve these 4 supportive, non-judgmental bands (zero `"Buruk"`/`"Tidak Sehat"`/`"Gagal"` wording). | **Option B:** Show numeric score `0–100` without band labels (fewer words, slightly less immediate context). | Blocks Stage 1–3 copy & widget tests. | Explicit Project Owner approval |
| **`P22-D07`** | Where should the Flutter mobile entry point for `/app/health-check` live while preserving all `5` bottom tabs? | **Option A:** Secondary CTA on `InsightsPage` (`Ritme Saku`, mapped to tab index `0` or `Insights` flow) — keeps `dashboard_page.dart` (Plan 019 dirty) untouched and groups analytical intelligence screens cleanly. | **Option B:** Add CTA on `DashboardPage` (higher visibility, but overlaps pre-existing uncommitted Plan 019 `dashboard_page.dart` changes). | Blocks Stage 2 Flutter routing/CTA allowlist. | Explicit Project Owner approval |
| **`P22-D08`** | Should Plan 022 include both Flutter Android + Next.js Web in one plan (Stages 1–4), or ship Backend + Flutter first and Next.js Web in a follow-up stage? | **Option A:** Keep Backend + Flutter + Next.js in one bounded Plan 022 (executed stage-by-stage with separate verification gates) so cross-platform parity holds cleanly. | **Option B:** Backend + Flutter only first (smaller allowlist, temporary web gap). | Determines Stage 3 scope and total file allowlist. | Explicit Project Owner approval |

---

## 9. Backend Architecture and API Contract

### 9.1 Module Layout (Proposed Allowlist — Zero DB Migrations)
- `backend/app/schemas/health_check.py` *(new)* — Pydantic response models (`HealthCheckReadinessStatus`, `HealthCheckIndicatorStatus`, `HealthCheckIndicator`, `HealthCheckRecommendation`, `HealthCheckResult`, `HealthCheckEnvelope`).
- `backend/app/services/health_check_engine.py` *(new)* — Pure, stateless, side-effect-free evaluator (`ALGORITHM_VERSION = "HEALTH_CHECK_V1"`). Zero I/O, zero DB calls, deterministic given `(PeriodLedgerInput | None, as_of_date)`.
- `backend/app/services/health_check.py` *(new)* — Orchestrator reusing `_resolve_target_period()` + a single concurrent `load_period_ledger(client, user_id, period, include_incomes=True, include_budgets=True, include_categories=True)` call under the caller's JWT.
- `backend/app/api/v1/health_check.py` *(new)* — Thin FastAPI router with `_require_non_admin(principal)` (`HTTP 403`).
- `backend/app/main.py` *(narrow additive edit)* — Register `health_check_router` under `/api/v1`.
- `contracts/openapi.json` *(additive edit)* — Add `GET /api/v1/intelligence/health-check` (`65 -> 66` operations) and schemas.

### 9.2 Endpoint Specification: `GET /api/v1/intelligence/health-check`
- **Method & Path:** `GET /api/v1/intelligence/health-check` (read-only, idempotent).
- **Query Parameters:**
  - `period_id: UUID | None = None` *(defaults to caller's active/current period via `_resolve_target_period()`; returns `404 NOT_FOUND` if an explicit `period_id` does not exist or belongs to another user via RLS).*
  - `as_of_date: date | None = None` *(defaults to `jakarta_today()`; enables deterministic testing without wall-clock flakiness).*
- **Authentication & Authorization:**
  - `Depends(get_principal)` — verified JWT signature (`ES256`/`RS256`) + `iss`/`aud`/`exp`/`sub`/`role`; missing/invalid JWT → **`401 UNAUTHORIZED`**.
  - `_require_non_admin(principal)` — trusted `app_metadata.role == "admin"` → **`403 FORBIDDEN`** (*"Admin accounts cannot access personal financial health check endpoints"*).
  - Request-scoped `PostgRESTClient` forwarding caller JWT so PostgreSQL RLS scopes every row to `auth.uid()`.
- **Error Responses (`ErrorEnvelope`):** `401 UNAUTHORIZED`, `403 FORBIDDEN`, `404 NOT_FOUND` (explicit non-existent `period_id`), `409 CONFLICT` (detail vs `DAILY_SUMMARY` source conflict from `_index_and_validate_ledger()`), `422 VALIDATION_ERROR` (malformed UUID/date), `502`/`503` upstream unavailable.
- **Proposed Response Shape (`200 OK`, `HealthCheckEnvelope`):**
```json
{
  "success": true,
  "message": "Financial health check evaluated",
  "data": {
    "algorithm_version": "HEALTH_CHECK_V1",
    "as_of_date": "2026-12-03",
    "period_id": "uuid-or-null",
    "period_name": "Desember 2026",
    "evaluation_start_date": "2026-11-18",
    "evaluation_end_date": "2026-12-03",
    "readiness_status": "SUFFICIENT",
    "confirmed_days": 12,
    "elapsed_days": 16,
    "detail_confirmed_days": 10,
    "summary_confirmed_days": 2,
    "unconfirmed_days": 4,
    "overall_score": 83,
    "score_band": "Kebiasaan Terjaga Baik",
    "score_suppressed": false,
    "suppression_reason": null,
    "summary_explanation": "Data periode ini cukup lengkap (12 dari 16 hari terkonfirmasi)...",
    "indicators": [
      {
        "key": "FINANCIAL_CONSISTENCY",
        "label": "Konsistensi Pencatatan",
        "status": "EVALUATED",
        "score": 75,
        "effective_weight": 0.2,
        "calculation_basis": "12 hari terkonfirmasi / 16 hari berjalan",
        "explanation": "...",
        "limitations": ["Mengukur konsistensi pencatatan, bukan besar kecilnya uang saku."]
      }
    ],
    "limitations": [
      "Hasil ini adalah evaluasi kebiasaan berbasis catatan SAKUVA, bukan penilaian kredit atau nasihat keuangan profesional."
    ],
    "recommendations": [
      {
        "code": "IMPROVE_TRACKING_CONSISTENCY",
        "title": "Lengkapi check-in hari yang belum terkonfirmasi",
        "description": "4 hari pada periode ini masih berstatus UNKNOWN/INCOMPLETE...",
        "action_target": "TRACKING"
      }
    ]
  }
}
```
- **Recommendation Action Allowlist:** Strictly reuses SAKUVA's validated internal action targets (`TRACKING`, `BUDGETS`, `TRANSACTIONS`, `FORECAST`, `INSIGHTS`, `GUIDANCE`, `WHAT_IF`, `SCENARIO_LAB`, `NONE` — zero external URLs).

---

## 10. Flutter Implementation Specification (`/app/health-check`)

- **Proposed Files (`lib/features/health_check/`):**
  - `health_check_models.dart` — immutable Dart models parsing the FastAPI JSON strictly (no client-side score formulas).
  - `health_check_controller.dart` — plain `ChangeNotifier` with monotonic `_requestId` race guard, `_disposed` guard, period selector, and `loadInitial()`/`refresh()`.
  - `health_check_page.dart` — Material 3 UI consuming `SakuvaTheme` (`0` hardcoded hex), `RupiahFormatter`, and `>= 44dp` touch targets.
- **API Client Addition:** Read-only `getHealthCheck({String? periodId})` in `lib/features/financial/data/sakuva_financial_api.dart`.
- **Routing & Navigation (`lib/app/router.dart`):**
  - Register `GoRoute(path: '/app/health-check', ...)` inside `ShellRoute` (inherits `authRedirect` & `consentRedirect` automatically).
  - Preserve exact **5 bottom tabs** (`Beranda`, `Transaksi`, `Anggaran`, `Tracking`, `Pengaturan` — zero 6th tab).
  - Entry CTA per approved `P22-D07` (recommended: `InsightsPage` secondary CTA to avoid dirty `dashboard_page.dart`).
- **Required UI States:**
  1. **Loading:** Calm progress indicator without layout jump.
  2. **Empty / `UNKNOWN`:** Prominent readiness card explaining no confirmed data yet + `Check-in Harian` CTA; zero numeric score rendered.
  3. **`INSUFFICIENT`:** Readiness progress card (`X/Y` days), suppressed score explanation, factual coverage diagnostic (`P22-D02`), zero forced score.
  4. **`LIMITED` / `SUFFICIENT`:** Score card (with explicit limitation banner on `LIMITED`), period & `algorithm_version` metadata, expandable/scannable 5 indicator cards (with `NOT_CONFIGURED`/`UNAVAILABLE` badges cleanly distinguished), limitations disclosure, and actionable recommendations.
  5. **Error (`409` conflict / network / `5xx`) & Retry:** Clear Indonesian banner (`Coba Lagi` `>= 44dp`), preserving separation from `UNKNOWN`.
- **Accessibility & Responsive Layout:** Clean single-column layout at `360dp`, no nested cards, explicit labels & icons (no color-only semantics), `>= 44dp` buttons/selectors.

---

## 11. Next.js Implementation Specification (`/health-check`)

- **Route & Protection (`frontend/app/(user)/health-check/page.tsx` + `loading.tsx`):**
  - `export const dynamic = "force-dynamic";`
  - Uses existing `UserLayout` (`requireUser()`) + `requireOnboardingComplete()` (under-18 consent gate, identical to `forecast/page.tsx`).
  - Fetches via `import "server-only"` loader (`frontend/lib/portal/health-check-loader.ts`) wrapping pure DI `health-check-loader-core.ts`, calling `GET /api/v1/intelligence/health-check` with `cache: "no-store"` and caller JWT.
- **UI Parity (`frontend/components/portal/health-check-workspace.tsx`):**
  - Period selector (URL query `?period_id=`), readiness badge, score card or explicit suppression panel, 5 indicator cards with calculation basis & limitations, recommendations linking to allowlisted internal portal routes (`/tracking`, `/budgets`, `/insights`, `/forecast`, `/guidance`), and error/retry banner.
  - Zero scoring arithmetic in TypeScript (backend is sole calculation authority); zero client imports of server loaders (`smoke.test.mjs` verified).
  - User-only navigation link in `AppShell` (strictly excluded from Admin shell).

---

## 12. Security, Privacy, and Consent Requirements

1. **JWT & RLS:** Protected by existing FastAPI `get_principal` (`ES256`/`RS256` JWKS) and request-scoped PostgREST caller JWT forwarding (`auth.uid()`).
2. **Zero Service-Role Access:** `SERVICE_ROLE_REFS=0` strictly preserved across `backend/app/`, `frontend/`, and `lib/`.
3. **Explicit Admin Denial (`HTTP 403`):** Trusted `app_metadata.role == "admin"` receives `403 FORBIDDEN` on `GET /api/v1/intelligence/health-check`; zero admin exposure to individual health checks or personal financial data.
4. **Under-18 Consent Gate:** Protected by Flutter `consentRedirect` (`/app/onboarding`) and Next.js `requireOnboardingComplete()`; external legal/institutional review `P11-D08` remains `OUTSTANDING` prior to any real-user pilot.
5. **No `.env*` Access & Zero Data Persistence:** Zero `.env*` reads; zero stored health-check PII/snapshots in Phase 1.

---

## 13. Testing and Verification Matrix (Executable Upon Future Approval)

| # | Mandatory Verification Case | Target Layer(s) | Verification Assertion |
|---|---|---|---|
| 1 | `SUFFICIENT` readiness | Backend unit/int, Flutter, Next.js | `readiness_status == "SUFFICIENT"`, `score_suppressed == false`, `overall_score` deterministic `0–100`, all 7 Blueprint §6 fields present. |
| 2 | `LIMITED` readiness | Backend unit/int, Flutter, Next.js | `readiness_status == "LIMITED"`, limitation banner rendered, excluded unconfigured indicators do not drag score down. |
| 3 | `INSUFFICIENT` readiness | Backend unit/int, Flutter, Next.js | `overall_score == null`, `score_suppressed == true`, `suppression_reason` populated, UI renders zero numeric overall score. |
| 4 | `UNKNOWN` readiness (0 periods / 0 confirmed days) | Backend unit/int, Flutter, Next.js | `overall_score == null`, `score_suppressed == true`, missing days never coerced to `Rp0`. |
| 5 | Small-allowance fairness | Backend unit (`test_health_check_engine.py`) | Student A (`Rp250.000` income, `Rp212.500` expense, `Rp50.000` budget) and Student B (`Rp2.500.000` income, `Rp2.125.000` expense, `Rp500.000` budget) with identical tracking ratios produce **exact identical indicator and overall scores**. |
| 6 | Zero confirmed spending vs. missing data | Backend unit | `5` `NO_SPENDING` days != `5` `UNKNOWN` days; `NO_SPENDING` yields `confirmed_days == 5` and `EMERGENCY_READINESS = NO_EXPENSE_BASELINE`, whereas `UNKNOWN` yields `confirmed_days == 0` (`UNKNOWN`). |
| 7 | `NO_SPENDING` tracking status | Backend unit/int | Counts as confirmed + full `SPENDING_AWARENESS`, zero divide-by-zero in `EMERGENCY_READINESS`. |
| 8 | `DAILY_SUMMARY` tracking status | Backend unit/int | Counts as confirmed aggregate day, remains strictly read-only, receives partial awareness credit (`P22-D03`), adds category-budget caveat. |
| 9 | `INCOMPLETE` tracking status | Backend unit/int | Excluded from `confirmed_days`, never treated as `Rp0`. |
| 10 | Conflicting detail + `DAILY_SUMMARY` on same date | Backend unit/int | Fails closed with `HTTP 409 CONFLICT` (`ConflictError`). |
| 11 | Unauthorized admin access | Backend int (`test_health_check.py`) | Trusted admin JWT receives `HTTP 403 FORBIDDEN`; forged `user_metadata.role == "admin"` treated as non-admin only on own data. |
| 12 | Cross-user isolation (User A vs. User B) | Backend int | User B requesting User A's `period_id` receives `404 NOT_FOUND` via RLS/owner scope. |
| 13 | Under-18 consent enforcement | Flutter router test, Next.js consent/page test | Unsatisfied consent redirects `/app/health-check` → `/app/onboarding` and `/health-check` → `/onboarding`. |
| 14 | Deterministic calculations | Backend unit | Repeated runs with identical `PeriodLedgerInput` and `as_of_date` return byte-for-byte identical outputs. |
| 15 | Algorithm version reporting | Backend, Flutter, Next.js | `algorithm_version == "HEALTH_CHECK_V1"` returned and disclosed in UI. |
| 16 | Score suppression integrity | Backend, Flutter, Next.js | Whenever `score_suppressed == true`, `overall_score` is strictly `null` and no numeric overall score renders in DOM/Widget tree. |
| 17 | Recommendation correctness | Backend unit/int | Recommendations strictly match observed gaps (e.g., `TRACKING` on low consistency, `BUDGETS` on unconfigured/over budget) and use allowlisted targets only. |
| 18 | Flutter route & UI states | `test/features/health_check/*` | Loading, `UNKNOWN`, `INSUFFICIENT`, `LIMITED`, `SUFFICIENT`, error/retry, `5` bottom tabs preserved, `>= 44dp` targets, `360dp` no overflow. |
| 19 | Next.js route & UI states | `frontend/tests/portal-health-check*.test.mjs` | Tier 1 loader/view + Tier 2 DOM tests, `import "server-only"` isolation in `smoke.test.mjs`, `tsc --noEmit`, `eslint .`, `.env*`-isolated `next build --webpack`. |
| 20 | OpenAPI contract parity | Backend parity check | `66/66` live routes matching `contracts/openapi.json`, `0` broken `$ref`s. |
| 21 | Existing regression suites | Full stack | `pytest backend/tests`, `npm --prefix frontend test`, `flutter test --no-pub` (incl. `31` What If? & `22` Scenario Lab), `flutter analyze --no-pub`, `dart format --output=none --set-exit-if-changed lib test`, `git diff --check`. |

*Dependencies:* **Zero new external packages required** across Python, Dart, or Node.js.

---

## 14. Stage-by-Stage Implementation Sequence *(Proposed — NOT Authorized)*

| Stage | Status Now | Proposed Scope (Requires Explicit Gate Approvals) |
|---|---|---|
| **Plan 022 Prep (Current Activity)** | **`COMPLETE` (Read-Only)** | Standalone Plan 022 authored outside repository; zero repo mutations. |
| **Stage 0 — Scoring Governance & Methodology Approval** | `PENDING` *(Gate 1)* | Project Owner explicitly decides `P22-D01`–`P22-D08` and approves Plan 022 Revision + Gate 2 storage (if desired). |
| **Stage 1 — Backend Engine, Endpoint & OpenAPI** | `NOT AUTHORIZED` *(Gate 3)* | Pre-edit baseline & full 64-char SHA-256 lock; implement `health_check_engine.py`, `health_check.py`, schemas, router, `main.py`, `contracts/openapi.json`, and backend unit/integration tests. |
| **Stage 2 — Flutter Android (`/app/health-check`)** | `NOT AUTHORIZED` *(Gate 3)* | Implement `lib/features/health_check/*`, `sakuva_financial_api.dart` read method, `router.dart` route + approved `P22-D07` CTA, and Flutter controller/widget/router tests. |
| **Stage 3 — Next.js Web Portal (`/health-check`)** | `NOT AUTHORIZED` *(Gate 3, conditional on `P22-D08`)* | Implement `frontend/app/(user)/health-check/`, server-only loader, `HealthCheckWorkspace`, `AppShell` user link, and Tier 1 + Tier 2 DOM tests + `.env*`-isolated Webpack build. |
| **Stage 4 — Cross-Stack Regression & Acceptance Audit** | `NOT AUTHORIZED` *(Gate 3)* | Run full backend pytest, OpenAPI `66/66` parity, Next.js test/typecheck/lint/isolated build, Flutter format/analyze/test (`N_final = N_baseline + N_new`), `SERVICE_ROLE_REFS=0` allowlist scan, `git diff --check`, and working-tree integrity audit. |

---

## 15. Dependencies & Prerequisite Decisions

1. **Schedule Dependency:** Must not disrupt the `2026-12-06` `F6-02` presentation dry-run or `2026-12-07` presentation.
2. **Governance Prerequisite:** Explicit Project Owner decisions on `P22-D01`–`P22-D08` (especially scoring methodology under Blueprint §6 `L613–L618`).
3. **Working-Tree Hygiene Recommendation (Not Blocking Planning, Important Before Stage 1):** The working tree currently holds `48` uncommitted entries spanning Plans 016–021 (including modified `lib/app/router.dart`, `lib/features/insights/insights_page.dart`, `frontend/components/app-shell.tsx`). Before Stage 1 begins, either (a) authorize a curated local Git checkpoint first, or (b) record complete 64-character SHA-256 pre-edit baselines for every overlapping file (as done in Plan 021 `REM-03`).

---

## 16. Risk Register and Mitigation

| Risk | Severity | Mitigation |
|---|---|---|
| Arbitrary/punitive scoring demotivates youth with low allowances | **High** | Enforce scale-invariant ratios & spending-normalized runway; require explicit `P22-D03`/`P22-D05` approval; test small-vs-large allowance parity (`Case #5`). |
| Misleading score shown when tracking is incomplete | **High** | Hard suppression of `overall_score` on `INSUFFICIENT` and `UNKNOWN` readiness; never coerce missing days to `Rp0`. |
| Latency regression from multiple PostgREST calls (`F6-FIND-01` class) | **Medium** | Single concurrent `load_period_ledger()` (`asyncio.gather`) per request; zero duplicate period queries. |
| Overlapping uncommitted edits in `router.dart`, `insights_page.dart`, `app-shell.tsx` | **Medium** | Mandatory Stage 1 64-char SHA-256 baseline lock (or prior curated Git checkpoint). |
| Proxy misunderstanding (`SAVING_HABIT` / `EMERGENCY_READINESS` vs. off-app savings) | **Medium** | Mandatory explicit limitation lines returned by API and rendered in both Flutter and Next.js. |
| Disruption to `F6-02` Dec 6–7 demo | **High** | Zero repository writes now; hold implementation until Project Owner authorizes post-review. |

---

## 17. Measurable Acceptance Criteria (`AC-22-01`–`AC-22-10`)

- [ ] **`AC-22-01`:** All 8 Project Owner decisions (`P22-D01`–`P22-D08`) explicitly approved before Stage 1 begins.
- [ ] **`AC-22-02`:** `GET /api/v1/intelligence/health-check` executes deterministically from `PeriodLedgerInput` with `algorithm_version = "HEALTH_CHECK_V1"` and zero DB writes/migrations.
- [ ] **`AC-22-03`:** `overall_score` is strictly `null` (`score_suppressed == true`) on `INSUFFICIENT` and `UNKNOWN` readiness; `UNKNOWN`/`INCOMPLETE` never coerced to `Rp0`; `DAILY_SUMMARY` remains read-only; detail/summary conflict fails closed (`HTTP 409`).
- [ ] **`AC-22-04`:** Small-allowance fairness test (`Case #5`) passes deterministically; zero credit/loan/shaming wording anywhere in backend, Flutter, or Next.js.
- [ ] **`AC-22-05`:** Admin JWT receives `HTTP 403 FORBIDDEN`; cross-user isolation & under-18 consent gate pass on both Flutter and Next.js; `SERVICE_ROLE_REFS=0`.
- [ ] **`AC-22-06`:** Flutter `/app/health-check` preserves `5` bottom tabs, `SakuvaTheme`, `>= 44dp` targets, `360dp` overflow-free layout, and zero client-side score duplication.
- [ ] **`AC-22-07`:** Next.js `/health-check` enforces `force-dynamic`, `requireOnboardingComplete()`, `import "server-only"` loader, parity with Flutter, and zero client-side score duplication (if `P22-D08` Option A).
- [ ] **`AC-22-08`:** OpenAPI parity `66/66` (`0` broken `$ref`s), all `21` matrix cases passing, and `0` regressions across backend, Next.js, and Flutter (`N_final = N_baseline + N_new`).
- [ ] **`AC-22-09`:** `dart format --output=none --set-exit-if-changed lib test` (`0` changed), `flutter analyze --no-pub` (`0` issues), `tsc --noEmit` (`0`), `eslint .` (`0/0`), `.env*`-isolated `next build --webpack` (`exit 0`), `git diff --check` (`exit 0`).
- [ ] **`AC-22-10`:** Strict allowlist compliance, `0` `.env*` access, `0` unauthorized Git/remote ops, and explicit tracking of physical-device UAT & live-student validation as post-implementation checks.

---

## 18. Rollback and Regression Considerations

- **Database Rollback:** Not needed (`0` schema migrations in Phase 1 MVP).
- **Code Rollback:** Completely additive across `backend/app/{schemas,services,api/v1}/health_check*`, `lib/features/health_check/*`, `frontend/app/(user)/health-check/*`, plus small additive registrations in `main.py`, `openapi.json`, `router.dart`, and `app-shell.tsx`. Removing the new files and reverting those narrow registrations restores the exact prior state without touching `what_if`, `scenario_lab`, `behavior`, `forecast`, or `guidance` (never using destructive Git resets).

---

## 19. Implementation Authorization Gate

- **Current Authorization State:** Plan 022 Preparation (`COMPLETE` — Read-Only Standalone Artifact).
- **Gate 1 (Plan 022 & `P22-D01`–`P22-D08` Scoring Governance Approval):** **`PENDING_PROJECT_OWNER_APPROVAL`**.
- **Gate 2 (Repository Storage at `plans/022-financial-health-check-mvp.md`):** **`NOT AUTHORIZED`**.
- **Gate 3 (Stages 1–4 Implementation Execution):** **`NOT AUTHORIZED`**.
- **Gate 4 (Git Staging, Commit, Push & Remote Ops):** **`NOT AUTHORIZED`**.

---

## 20. Final Project Owner Decision Checklist

Before authorizing Plan 022 storage or Stage 1 implementation, please record explicit decisions on:

- [ ] **`P22-D01`:** Confirm exact Data Readiness cutoffs (`SUFFICIENT` / `LIMITED` / `INSUFFICIENT` / `UNKNOWN`) and whether `LIMITED` displays a qualified score or suppresses it.
- [ ] **`P22-D02`:** Confirm whether `INSUFFICIENT` displays `Financial Consistency` as a factual coverage diagnostic while suppressing `overall_score`.
- [ ] **`P22-D03`:** Approve or adjust the 5 proposed scale-invariant indicator formulas (`0.60` `DAILY_SUMMARY` credit, `20%` saving cap, `14`-day buffer cap, `20` floor).
- [ ] **`P22-D04`:** Confirm `BUDGET_DISCIPLINE` exact `actual == budget` (`100%`) treatment (`<= 1.0` vs `< 1.0`).
- [ ] **`P22-D05`:** Confirm equal re-normalized indicator weighting (`1/k`) vs custom weights for `overall_score`.
- [ ] **`P22-D06`:** Approve the 4 neutral Indonesian score band labels (or numeric-only without bands).
- [ ] **`P22-D07`:** Confirm Flutter entry point (`InsightsPage` CTA vs `DashboardPage` CTA, keeping `5` bottom tabs).
- [ ] **`P22-D08`:** Confirm full-stack scope (`Backend + Flutter + Next.js`) vs phased (`Backend + Flutter` first).
- [ ] **Git Hygiene Choice:** Decide whether to authorize a curated local Git checkpoint for Plans 018–021 before starting Plan 022 Stage 1.
- [ ] **Gate 1 / Gate 2 / Gate 3 Decision:** Explicitly state approval status for Plan 022 content, repository storage, and timing relative to the `2026-12-06`/`2026-12-07` `F6-02` milestone.
