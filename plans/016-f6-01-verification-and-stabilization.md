# SAKUVA — Plan 016 Revision 2
## F6-01 Local Verification and Stabilization Plan

- **Plan ID:** `016`
- **Revision:** `2`
- **Status:** `IN_PROGRESS` *(Verification Waves 0–4 executed `2026-12-02` under explicit Project Owner approval; awaiting Project Owner closeout review and disposition of recorded findings & blockers)*
- **Created:** `2026-12-02`
- **Last Revised:** `2026-12-02`
- **Roadmap Phase / Task:** `PH-06` — Stabilization and release readiness / Task `F6-01` (*Complete security, regression, performance, device/responsive, and UAT checks*)
- **Repository:** `D:\Flutter\sakuva`
- **Branch:** `feature/f1-03-database-foundation`
- **Baseline Checkpoint HEAD:** `fe0f9e3ab5051986ee71d3f006bbc4788874e9be` (`chore: checkpoint PH-02 through PH-05 implementation`; parent `320dcd0ecdaa7bc4d45da085281d071e7a1cdea1`)
- **Approval Required From:** Project Owner
- **Implementation Authorization:** `VERIFICATION_ONLY_GRANTED` *(Project Owner explicitly approved `Plan 016 Revision 2` for local `F6-01` verification, benchmarking, UAT, and evidence reporting effective `2026-12-02`. Source-code remediation, test/migration/config/dependency edits, Git staging/commit/push, `supabase db reset`, `M-07`, quiz implementation, remote operations, and deployment remain `NOT GRANTED`.)*

---

## 1. Purpose, Baseline, and Governance Boundary


### 1.1 Objective

Define a bounded, strictly local, evidence-driven verification and stabilization plan for roadmap task **`F6-01`** across SAKUVA's four implemented layers (local Supabase PostgreSQL, FastAPI modular monolith, Next.js User & Admin portals, and Flutter Android client), closing carried-forward local verification and UAT gaps from `PH-02` through `PH-05` without expanding MVP scope or touching remote/production infrastructure.

### 1.2 Verified Starting Baseline

- **Authoritative phase posture (`docs/DEVELOPMENT_ROADMAP.md`):**
  - `PH-01` (`F1-01`–`F1-06`), `PH-02` (`F2-01`–`F2-03`), and `PH-03` (`F3-01`–`F3-02`): `COMPLETED` (with documented limitations).
  - `PH-04` (`F4-01`–`F4-02`): `COMPLETE WITH LIMITATIONS` (Stage 2 manual/live browser verification `OUTSTANDING`; Stage 3 Flutter `/app/forecast` physical-device UAT `NOT EXECUTED`; Safe-to-Spend remains explicit placeholder).
  - `PH-05` (`F5-01`–`F5-03` / `WS-1`–`WS-6`): formally closed as `COMPLETE WITH LIMITATIONS` (`2026-12-02`; all 6 workstreams accepted `PASS` locally; `WS-7 / M-07` remains `DEFERRED / BLOCKED`; `REMOTE-C01` remains `PENDING / UNVERIFIED`; Flutter `/app/guidance` physical-device UAT carried forward to `F6-01`).
- **Curated local Git checkpoint:** `fe0f9e3ab5051986ee71d3f006bbc4788874e9be` on `feature/f1-03-database-foundation` (`148` curated paths committed; `0` staged; `18` excluded working-tree entries preserved untouched, including `17` untracked artifacts and tracked unstaged deletion ` D frontend/.env.example`; `.env.local` never accessed).
- **Zero-edit default during verification:** `F6-01` execution under this plan is **verification-first and non-mutating on production source, tests, migrations, configuration, and dependencies**. Per the Project Owner's `OBSERVE_ONLY_FIRST` decision for the two unresolved `PH-02` Next.js budget-boundary observations (and for any defect uncovered during `F6-01`), zero source edits occur during verification; any subsequent remediation requires a **separate bounded plan and renewed explicit Project Owner approval**.

### 1.3 Governance, Identifier Conventions & Separation of Authorization

Under `AGENTS.md §16` and `Plan 001 Revision 2`:

1. Approval of `Plan 016 Revision 2` authorizes **only** the local verification, benchmarking, UAT, and evidence-reporting activities explicitly listed in Sections A–F below.
2. Approval of `Plan 016 Revision 2` does **NOT** authorize:
   - Production source, test, migration, configuration, or dependency edits (any remediation requires a separate bounded plan and explicit renewed Project Owner approval).
   - `supabase db reset`, `supabase db push`, or any remote Supabase / PostgreSQL operation.
   - `WS-7` / `M-07` destructive quiz removal, `REMOTE-C01` remote Supabase verification, or `REMOTE-D10` remote migration inspection.
   - `F6-02` release packaging, APK/web deployment, backup/restore drills, or Git staging/commit/push/branch operations.
   - Reading, opening, hashing, printing, parsing, tokenizing, or staging `.env.local`, `frontend/.env.example`, or any `.env*` file.
3. **Unambiguous Identifier Conventions (Enforced Throughout Plan 016):**
   - `REMOTE-C01`: remote Supabase verification (`PENDING / UNVERIFIED`; strictly excluded).
   - `REMOTE-D10`: remote migration inspection (pending and unverified; strictly excluded).
   - `F6-C01`: Core API Latency benchmark.
   - `F6-C02`: Forecast Execution Latency benchmark.
   - `F6-C03`: WS-6 Single-Admin Concurrency Characterization.
   - `C-02 complementary suppression`: refers exclusively to the existing WS-6 complementary suppression privacy policy, never a benchmark identifier.

---

## 2. Detailed Verification Scope (Sections A–E)

### Section A — Integrated Local Regression

Verify that the complete `PH-01` through `PH-05` codebase passes all automated checks together on the post-checkpoint local tree without regressions or drift.

| ID | Layer | Scope & Baseline Expectation | Exact Local Commands |
|---|---|---|---|
| `A-01` | PostgreSQL / Supabase (Local `127.0.0.1:55422`) | Confirm local Docker/Supabase container health and port availability **without exposing credentials** (omit raw `supabase status`), then verify all `8` pgTAP suites (`210/210` assertions) and public schema lint (`0` errors, `0` warnings) against the existing local Supabase database **without running `supabase db reset`**. | `docker info`; `docker ps --filter "name=supabase" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"`; local TCP port availability checks on `127.0.0.1:55421` and `127.0.0.1:55422`; `supabase test db`; `supabase db lint --schema public` |
| `A-02` | FastAPI Backend (`backend/`) | Verify full pytest suite (`129/129` unit + integration tests across `PH-01`–`PH-05`), `65/65` OpenAPI parity against `contracts/openapi.json` (`0` broken `$ref`s), and clean Python bytecode compilation. | `pytest backend/tests -v`; read-only OpenAPI route-parity & `$ref` validation script against `contracts/openapi.json`; `python -m compileall -q backend/app` |
| `A-03` | Next.js Web & Admin (`frontend/`) | Verify full Node test suite (`117/117` Tier 1 + Tier 2 DOM/`useActionState` tests), strict TypeScript check, ESLint (`0` errors / `0` warnings), and Webpack production build (`next build --webpack`, exit `0`). | `npm --prefix frontend test`; `npm --prefix frontend run typecheck`; `npm --prefix frontend run lint`; `npm --prefix frontend run build` |
| `A-04` | Flutter Mobile Client (`lib/`, `test/`) | Verify Dart formatting (`0` changed files), static analysis (`0` issues), and full Flutter test suite (`226/226` unit/widget/router tests covering auth, onboarding, dashboard, transactions, budgets, tracking, `/app/insights`, `/app/forecast`, `/app/guidance`). | `dart format --output=none --set-exit-if-changed lib test`; `flutter analyze --no-pub`; `flutter test --no-pub` |

#### Local Supabase Preflight Credential-Safety Rules (Applies to Wave 0, `A-01`, and All Live Verification)

- **Do NOT run raw `supabase status`** in a way that emits, captures, displays, or persists local anon or service-role keys into the Antigravity transcript, logs, or final report. Omit `supabase status` in favor of `docker info`, Docker container-state inspection (`docker ps --filter "name=supabase" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"`), and local TCP port probes (`127.0.0.1:55421` and `127.0.0.1:55422`).
- Never inspect `.env.local` or any `.env*` file to obtain configuration or credentials.
- Never copy local service-role credentials into scripts, environment files, command arguments, logs, or reports.
- Record **only** non-sensitive service availability, container status, and local port reachability. Never claim a credential was inspected or validated if it was not.

---

### Safe Synthetic Account Provisioning & Cleanup Protocol (Mandatory Across Sections B, C, and D)

All live local verification, security probing, performance benchmarking, and UAT activities MUST adhere strictly to these 14 controls without introducing any new credential-handling mechanism or expanding the security boundary:

1. Use **synthetic local-only identities and synthetic records** exclusively.
2. Use a clearly isolated naming convention for all `F6-01` synthetic identities: **`*.f601.*@example.invalid`**.
3. Provision synthetic users and test records **only** through an already authorized, documented local test mechanism.
4. Do **not** assume that synthetic provisioning requires or authorizes service-role credentials.
5. Do **not** inspect `.env*` files or expose credentials to provision synthetic identities.
6. Do **not** hardcode, print, persist, or transmit service-role keys or other secrets.
7. If the required local provisioning mechanism is unavailable without accessing protected credentials or exceeding authorization, **STOP** the affected verification item and report the blocker.
8. Record every synthetic entity created and its ownership (account identifier/email pattern, entity type, and owning test item).
9. Before cleanup, identify explicitly which synthetic non-audit records belong to the `F6-01` verification run.
10. Clean up **only** those explicitly identified synthetic non-audit records using a narrowly scoped and documented procedure.
11. **Never** modify, delete, truncate, or attempt to clean up immutable `admin_audit_logs` or `admin_analytics_access_logs`.
12. Disable synthetic admin accounts using the same documented local-only procedure already accepted by the project (Stage 2–4 closeout pattern), if available.
13. Record exact before/after counts for relevant synthetic records, baseline seed tables, and immutable audit tables (`admin_audit_logs`, `admin_analytics_access_logs`).
14. If cleanup cannot be safely completed, **STOP** and report remaining synthetic records; never broaden deletion scope.

---

### Section B — Security, Privacy & Deterministic Calculation Verification

Verify every mandatory security, privacy, isolation, and financial-engine invariant against live local services (`127.0.0.1:55421` / `55422`, local FastAPI, local Next.js `next start`) and safe static source checks using **synthetic records only** under the Safe Synthetic Provisioning & Cleanup Protocol above.

1. **JWT Authentication, Request-Scoped RLS & Safe Static Source Allowlist Scan (`B-01`):**
   - Confirm `401 UNAUTHORIZED` on missing, malformed, expired, wrong-audience, or tampered JWTs across protected user and admin routes.
   - Confirm FastAPI verifies `ES256`/`RS256` JWKS claims (`iss`, `aud`, `exp`, `sub`, `role`) and forwards the caller's JWT to PostgREST per request.
   - **Safe Static Source Allowlist Scan (`SERVICE_ROLE_REFS=0`):**
     - Scan **only** explicitly permitted source directories and source-code extensions:
       - `backend/app/` (`*.py`)
       - `frontend/app/`, `frontend/components/`, `frontend/lib/`, `frontend/schemas/` (`*.ts`, `*.tsx`, `*.js`, `*.mjs`)
       - `lib/` (`*.dart`)
     - Explicitly exclude all paths whose basename matches `.env*` **before any file-content access**, and explicitly exclude `frontend/.env.example`, `node_modules/`, `.next/`, build/generated directories, and any file outside the source allowlist.
     - Do **not** open, read, print, hash, parse, tokenize, or otherwise process any `.env*` file.
     - Do **not** run broad recursive commands (such as unscoped directory scans over `frontend/`) that may traverse protected files without a verified pre-access exclusion mechanism.
     - Do **not** print secrets or matching secret values. Report **only** the permitted source-file count, exact scan scope, and aggregate result (`SERVICE_ROLE_REFS=0`).
     - Preserve the `SERVICE_ROLE_REFS=0` objective while handling negative-test assertions (outside runtime source roots) and documented exceptions consistently with the existing project contract.
     - If a safe source-only scan cannot be guaranteed, **STOP** that scan and report the limitation; never weaken `.env*` protection to complete the check.
2. **Cross-User Isolation (`B-02`):**
   - Using two isolated synthetic non-admin users (`usera.f601.*@example.invalid`, `userb.f601.*@example.invalid`) provisioned via the Safe Synthetic Provisioning Protocol against live local Supabase + FastAPI: confirm `User B` cannot read, modify, or delete `User A`'s `profiles`, `user_consents`, `budget_periods`, `categories`, `incomes`, `expenses`, `transaction_templates`, `budgets`, `daily_tracking_days`, `daily_expense_summaries`, `behavior_insights`, `forecast_runs`, or `user_learning_progress` via either FastAPI or direct caller-JWT PostgREST calls.
   - Confirm client-supplied user IDs are ignored or rejected; ownership derives strictly from verified `sub`.
3. **Admin Authorization & Personal-Table Privacy Isolation (`B-03`):**
   - Confirm `app_metadata.role == "admin"` is required for all `/api/v1/admin/*` and Next.js `/admin/*` routes.
   - Confirm a synthetic user with forged `user_metadata.role == "admin"` receives `HTTP 403 FORBIDDEN` from FastAPI and fail-closed redirect/denial from Next.js `/admin/*` with `0` backend admin calls leaked.
   - Verify via read-only `pg_policies` catalog inspection on local `127.0.0.1:55422` that **`0` admin `SELECT` RLS policies exist** on personal financial tables (`incomes`, `expenses`, `budgets`, `budget_periods`, `daily_tracking_days`, `daily_expense_summaries`, `behavior_insights`, `forecast_runs`, `transaction_templates`).
4. **Under-18 Consent Gate (`B-04`):**
   - Verify synthetic under-18 user (`u18.f601.*@example.invalid`) without `guardian_acknowledgement` is blocked fail-closed in both FastAPI and Next.js SSR (redirect to `/onboarding`), and admitted only after explicit consent recording.
   - Preserve `P11-D08` as an outstanding external legal/institutional review requirement prior to any real-user pilot.
5. **`M-06` Quiz Freeze & Zero-Quiz Surface Audit (`B-05`):**
   - Verify `M-06` non-destructive revoke/freeze state remains intact locally (`0` grants to `authenticated`/`anon` on frozen quiz tables; `0` destructive `M-07` drops performed).
   - Verify `HTTP 404` on retired quiz endpoints and zero quiz surfaces/metrics across Next.js, Flutter, OpenAPI, and `/admin/dashboard/learning`.
6. **WS-6 Privacy-Hardened Analytics, Rate Limiting & Immutable Auditing (`B-06`):**
   - Verify uniform `n < 5` cohort suppression (including `n = 0` → `COHORT_BELOW_THRESHOLD`), **`C-02 complementary suppression`** (`COMPLEMENTARY_SUPPRESSION`), and `P5-D05` dynamic top-N omission across `/api/v1/admin/dashboard/{overview,learning}` for `ALL_TIME`, `LAST_7_DAYS`, and `LAST_30_DAYS`.
   - Verify PostgreSQL-atomic `20 req / 60s` per-admin per-endpoint rate limiting returns `HTTP 429` (`RATE_LIMITED`) with `Retry-After`, `X-RateLimit-Limit`, `X-RateLimit-Remaining`, `X-RateLimit-Reset`, and `X-Correlation-Id`.
   - Verify `admin_analytics_access_logs` immutability (`UPDATE`/`DELETE` blocked by trigger), scalar-only fields, `ALLOWED`/`RATE_LIMITED` outcomes (`0` `DENIED` rows), structured FastAPI security logging for `401`/`403` without tokens or PII, and `admin_audit_logs` immutability (`0` historical rows modified or deleted).
7. **Deterministic Financial, Behavior & Forecast Engine Invariants (`B-07`):**
   - Re-verify deterministic agreement with frozen `tests/fixtures/f1-02-core.json` (and backend/frontend/Flutter unit fixtures): integer Rupiah (no floating-point currency), `UNKNOWN`/`INCOMPLETE` missing-day exclusion, anti-double-counting (`DAILY_SUMMARY` vs detail transactions fail-closed `HTTP 409`), `SMA7_TREND_V1` two-window `>= 5` confirmed days, zero-baseline `NEW_BASELINE`, Forecast 3 regression suppression, `BUDGET_EXCEEDED`/`HIGH_SPENDING_PACE`/`CATEGORY_SPENDING_SPIKE` thresholds & `P5-D06` bounds (`422` validation, `409` optimistic concurrency), and dev-only loopback override guardrails (`D-03`, `D-08`, `P11-D05`).

---

### Section C — Local Performance Benchmarking & Concurrency Characterization

Measure local latency against `PRD` NFR-03 / `docs/DEVELOPMENT_ROADMAP.md §3 PH-06` pilot targets and characterize the recorded `WS-6` single-admin burst limitation. All synthetic benchmark identities and records follow the Safe Synthetic Provisioning & Cleanup Protocol (`*.f601.*@example.invalid`).

| ID | Benchmark | Reproducible Local Methodology | Pilot Target / Characterization Goal |
|---|---|---|---|
| `F6-C01` | Core API Latency (`p50`, `p95`, `p99`, `max`) | Provision an isolated synthetic local pilot dataset (`1` primary learner `bench.f601.*@example.invalid` with `1` active 30-day period, `30` days of mixed tracking statuses, `60` synthetic expenses + `6` incomes, `4` budgets, `5` guidance lessons, plus `10` synthetic cohort users for non-suppressed analytics). For each endpoint (`GET /api/v1/me`, `GET /api/v1/dashboard/summary`, `GET /api/v1/expenses`, `GET /api/v1/tracking/days/{date}`, `GET /api/v1/intelligence/behavior/insights`, `GET /api/v1/forecast/latest`, `GET /api/v1/learning/contextual`, and `GET /api/v1/admin/dashboard/overview`): execute **exact `5` warm-up requests (excluded from measurement)** followed by **exact `30` measured sequential requests** (`n = 30`). **Rate-limit scheduling for analytics endpoints (`20 req / 60s`):** spread the `5` warm-up + `30` measured requests (`35` total) across the required rate-limit windows (e.g., `<= 20` requests per 60-second window across `2` windows with an explicit `>= 61s` inter-window wait) so the benchmark does not accidentally trigger rate limiting; explicitly account for the rate-limit window and wait period; **never** classify `429 RATE_LIMITED` responses as ordinary latency samples. | **`p95 <= 1.5s`** per endpoint on the local synthetic pilot dataset. Report warm-up count (`5`, excluded) and measured sample count (`n = 30`) separately, with measured `p50`, `p95`, `p99`, and `max` (ms) plus environment metadata. Never include warm-up samples in reported percentiles. |
| `F6-C02` | Single-User Forecast Execution Latency | Using the synthetic pilot learner (`30`-day history across both 7-day windows), execute **exact `3` warm-up requests (excluded from measurement)** followed by **exact `20` measured sequential requests** (`n = 20`) to `POST /api/v1/forecast/run` and measure wall-clock response time from the FastAPI client perspective. | **`p95 <= 2.0s`** on the local synthetic pilot dataset. Report warm-up count (`3`, excluded) and measured sample count (`n = 20`) separately, with measured `p50`, `p95`, `p99`, and `max` (ms). Never include warm-up samples in reported percentiles. |
| `F6-C03` | `WS-6` Single-Admin Concurrency & Timeout Characterization | Run as a **separate experiment** using its own dedicated synthetic admin account (`burstadmin.f601.*@example.invalid`, isolated from `F6-C01` and `F6-B1`/`F6-B2`). Against live local FastAPI + PostgREST (`10`-connection default pool) + PostgreSQL (`55422`), execute controlled bursts of `1`, `4`, `8`, and `12` concurrent requests to `GET /api/v1/admin/dashboard/overview` (and `/learning` if verified within window budget), accounting explicitly for the 60-second rate-limit window and waiting `>= 61s` between tiers as needed. **Never delete immutable `admin_audit_logs` or `admin_analytics_access_logs`** to reset or manipulate the test. Record status code distribution (`200`, `429`, `502`), latency (`p50`/`p95`/`p99`/`max`), and exact before/after row counts in `admin_analytics_rate_limits` and `admin_analytics_access_logs`. | Characterize the exact saturation threshold where PostgREST 10-connection pool queuing + PostgreSQL row lock hits `httpx`'s 5s default timeout → fail-closed **`HTTP 502`**. Verify **zero unthrottled leaks** (never `> 20` `ALLOWED` per 60s window) and document whether operational tuning is recommended for `F6-02`/post-MVP. |

*Note:* All `F6-C01`–`F6-C03` benchmarks are **local synthetic measurements**, not production SLA certifications. After benchmarking, clean up only the explicitly identified synthetic non-audit records per the Safe Synthetic Provisioning & Cleanup Protocol; **never delete or alter immutable `admin_audit_logs` or `admin_analytics_access_logs`**, and disable synthetic benchmark admin accounts using the accepted local-only procedure.

---

### Section D — Web Responsive Verification, Carried-Forward Browser E2E & Android UAT

Close all carried-forward local UI/device verification items from `PH-02` through `PH-05` using synthetic accounts/data governed by the Safe Synthetic Provisioning & Cleanup Protocol, and execute the Project Owner's `OBSERVE_ONLY_FIRST` check for the two unresolved `PH-02` Next.js observations.

1. **Responsive Next.js Browser Verification (`D-01`):**
   - Run live Next.js (`next start` against local FastAPI + local Supabase) across three standard viewports:
     - **Mobile:** `375x812`
     - **Tablet:** `768x1024`
     - **Desktop:** `1440x900`
   - Inspect all authenticated user routes (`/`, `/transactions`, `/budgets`, `/tracking`, `/insights`, `/forecast`, `/guidance`, `/settings`, `/onboarding`) and admin routes (`/admin`, `/admin/guidance`, `/admin/rules`, `/admin/audit`, `/admin/analytics`).
   - Verify: zero unintended horizontal overflow, readable integer Rupiah formatting, SAKUVA semantic color tokens (Deep Forest `#143D35`, Fresh Mint `#64D8A3`, Warm Amber `#F2B95E`, Dark Neutral `#172B27`), `>= 44px` practical touch targets on interactive controls, supportive non-judgmental copy, and explicit **Data Aktual** vs **Estimasi Prediksi** labeling.
2. **Carried-Forward `PH-03` `A06-01` Live Cross-Stack Browser E2E (`D-02`):**
   - Execute full interactive browser flow on `/insights` against live FastAPI + local Supabase: trigger `POST /intelligence/behavior/analyze`, verify active insight rendering (metric, threshold, period, analysis timestamp, non-judgmental explanation), transition `ACTIVE -> RESOLVED` and `ACTIVE -> DISMISSED` + reactivation via Server Actions (`useActionState`), verify reload persistence and cross-user isolation.
3. **Carried-Forward `PH-04` Stage 2 Manual/Live-Stack Browser Verification (`D-03`):**
   - Execute full interactive browser flow on `/forecast` against live FastAPI + local Supabase: empty state (`404` latest), run forecast (`POST /forecast/run`), verify `SUFFICIENT` vs `INSUFFICIENT` (`< 5` confirmed days) vs `NEW_BASELINE` (zero prior average), verify actual-vs-estimate visual separation, algorithm version / `as_of_date` / data-quality / assumptions disclosure, history & trend rendering, and Safe-to-Spend explicit placeholder honesty.
4. **Carried-Forward `PH-04` Stage 3 (`/app/forecast`) & `PH-05` (`/app/guidance`) Android UAT (`D-04`):**
   - **Target Selection Policy (Project Owner Decision):**
     1. **Physical Android device is the primary UAT target.**
     2. Check `adb devices` first (only after separate `F6-01` execution approval; no current device connection is claimed in this plan).
     3. If a USB-connected physical Android device is available, execute `/app/forecast` and `/app/guidance` UAT on that physical device.
     4. If no physical Android device is available, Android Emulator fallback (e.g., `emulator-5554`) is permitted.
     5. If emulator fallback is used, explicitly record and retain the limitation **`PHYSICAL_DEVICE_NOT_ATTACHED — EMULATOR_ONLY`**.
     6. Emulator-only results must **never** be represented as physical-device UAT completion.
   - Launch Flutter app in dev loopback mode (using authorized dev-only `D-03`/`P11-D05`/`D-08` overrides against local Supabase `55421` + local FastAPI via `adb reverse`).
   - **`/app/forecast` UAT script:** Navigate from Dashboard `Prediksi Saku` CTA (confirming all `5` bottom tabs preserved and index `0` active), execute forecast run, verify **Data Aktual** vs **Estimasi Prediksi** distinction, verify `INSUFFICIENT` and `NEW_BASELINE` rendering, verify `User A`/`User B` isolation, and confirm zero runtime/layout overflow errors.
   - **`/app/guidance` UAT script:** Navigate to `/app/guidance` (confirming `5` bottom tabs preserved and zero quiz surfaces), verify server-matched contextual guidance cards for active insight/forecast quality, test allowlisted `action_target` deep-links, test monotonic `read -> completed` progress persistence across reloads, and verify `User A`/`User B` isolation.
5. **Unresolved `PH-02` Next.js Budget-Boundary Observations (`D-05` — Project Owner Decision: `OBSERVE_ONLY_FIRST`):**
   - Inspect live runtime behavior of the two documented unresolved `PH-02` Next.js observations at the `actual_expense == budget_amount` (`100%` utilization) boundary relative to the backend `BUDGET_EXCEEDED` behavior rule (`actual_expense >= budget_amount` / `utilization >= 1.0`):
     1. [`frontend/app/(user)/budgets/page.tsx`](file:///d:/Flutter/sakuva/frontend/app/(user)/budgets/page.tsx#L255): `const exceeded = status.actual_expense > status.budget_amount;`
     2. [`frontend/app/(user)/page.tsx`](file:///d:/Flutter/sakuva/frontend/app/(user)/page.tsx#L323): `const isOver = item.actual_expense > item.budget_amount;`
   - **Mandatory `OBSERVE_ONLY_FIRST` Rule:** Zero source edits during `F6-01` verification. Record observed runtime behavior and present the verified evidence plus recommendation to the Project Owner. Any future remediation requires a **separate bounded plan and explicit renewed Project Owner approval**.

---

### Section E — Explicit Limitations, Exclusions & Dependencies

The following boundaries remain strictly enforced throughout `F6-01`:

| Boundary / Item | Current State | Rule for `F6-01` |
|---|---|---|
| `WS-7` / `M-07` (Destructive quiz DB removal) | `DEFERRED / BLOCKED` | Strictly excluded; zero destructive SQL or schema drops. |
| `REMOTE-C01` (Remote Supabase verification) & `REMOTE-D10` (Remote migration inspection) | `PENDING / UNVERIFIED` | Strictly excluded; zero `--linked` or remote Supabase inspection/push. |
| `F6-02` (Release packaging, APK/web deployment, backup/restore drills) | `NOT_STARTED` / `NOT_AUTHORIZED` | Strictly excluded; begins only after `F6-01` closeout and separate `F6-02` plan approval. |
| Local database reset (`supabase db reset`) | `PROHIBITED` by default | Do NOT run `supabase db reset`; verify against existing live local Supabase state (`127.0.0.1:55422`). |
| Sensitive files, `.env*` protection & preflight credentials | Protected | Never open, read, print, hash, parse, tokenize, or stage `.env.local`, `frontend/.env.example`, or any `.env*` file. Never emit or save raw credential-bearing CLI output (omit raw `supabase status`). Preserve unstaged ` D frontend/.env.example` and all `17` excluded untracked artifacts untouched. |
| Safe synthetic provisioning boundary | Enforced (`REV-05`) | Use only authorized documented local test mechanisms with `*.f601.*@example.invalid`; no service-role keys or `.env*` reads; stop and report blocker if unavailable. |
| `P11-D08` under-18 institutional/legal review | `OUTSTANDING` | External governance/legal prerequisite before any real-user pilot; not closed by technical `F6-01` testing. |
| Quiz feature hold point (`FR-19 REMOVED`) | `ACTIVE` | Zero quiz code, schema, endpoints, or analytics metrics permitted. |
| Safe-to-Spend (`P11-D03` / `P4-D07` Option B) | Explicit MVP placeholder | Verify honest unavailable/placeholder UI only; do not implement Safe-to-Spend calculation. |
| Future backlog (`FUT-01`–`FUT-04`) | `NOT_STARTED` | Strictly excluded from `F6-01`. |
| Windows Flutter desktop build | Excluded | Blocked by Windows Developer Mode symlink policy; physical Android device (primary) / Android emulator fallback + `flutter test` only. |
| Local immutable audit rows | Retained by design | Synthetic verification runs add immutable rows to local `admin_audit_logs` and `admin_analytics_access_logs`; never modify, delete, or truncate them, and report exact before/after row counts. |

---

## 3. Section F — Execution Governance Matrix

| ID | Verification Item | Objective | Exact Scope | Verification Command / Procedure | Expected Evidence | Acceptance Criteria | Failure Handling | Project Owner Approval Required? |
|---|---|---|---|---|---|---|---|---|
| `F6-A1` | Local PostgreSQL pgTAP & Schema Lint (Credential-Safe Preflight) | Confirm local container/port readiness without credential exposure, and confirm all local DB migrations, RLS, triggers, and RPCs pass | Local Docker Supabase (`127.0.0.1:55421`/`55422`), `supabase/tests/*` (`8` files), `public` schema | `docker info`; `docker ps --filter "name=supabase" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"`; local TCP port checks (`55421`/`55422`); `supabase test db`; `supabase db lint --schema public` (omit raw `supabase status`; no `db reset`) | Non-sensitive container/port status, command exit codes, assertion count (`210/210`), lint error/warning counts | `210/210` pgTAP `PASS`, `0` lint errors, `0` lint warnings, `0` credentials emitted or logged | Stop and report failing test/lint or offline stack; do NOT edit migrations or run `db reset` without separate authorization | **Yes** (Plan 016 Rev 2 execution approval) |
| `F6-A2` | FastAPI Regression, OpenAPI Parity & Compilation | Confirm backend logic, security tests, and contract parity remain green | `backend/app/`, `backend/tests/`, `contracts/openapi.json` | `pytest backend/tests -v`; read-only OpenAPI route/`$ref` parity check; `python -m compileall -q backend/app` | Exact pytest summary (`129/129`), `65/65` OpenAPI parity output, compile exit `0` | `129/129` `PASS`, `65/65` OpenAPI parity, `0` broken `$ref`s, `0` compile errors | Record failing tests/mismatches; stop before any source edits and request a separate bounded remediation plan | **Yes** (Plan 016 Rev 2 execution approval) |
| `F6-A3` | Next.js Tests, Typecheck, Lint & Webpack Build | Confirm web/admin UI logic, types, linting, and production bundle stay green | `frontend/` (`app/`, `components/`, `lib/`, `schemas/`, `tests/`) | `npm --prefix frontend test`; `npm --prefix frontend run typecheck`; `npm --prefix frontend run lint`; `npm --prefix frontend run build` | Exact test summary (`117/117`), `tsc` exit `0`, `eslint` `0/0`, Webpack route table | `117/117` `PASS`, `0` TS errors, `0` ESLint errors/warnings, `next build --webpack` exit `0` | Record failure details; do not edit code or dependencies without separate approval | **Yes** (Plan 016 Rev 2 execution approval) |
| `F6-A4` | Flutter Format, Analyze & Test Suite | Confirm Flutter client code style, static safety, and tests pass | `lib/`, `test/` | `dart format --output=none --set-exit-if-changed lib test`; `flutter analyze --no-pub`; `flutter test --no-pub` | Format output (`0` changed), analyzer `No issues found!`, exact test count (`226/226`) | `0` formatting diffs, `0` analyzer issues, `226/226` `PASS` | Record failures; stop before editing Dart files or `pubspec.yaml` | **Yes** (Plan 016 Rev 2 execution approval) |
| `F6-B1` | Live Security, RLS, Admin Isolation, `M-06` Audit & Safe Source Allowlist Scan | Confirm JWT/RLS isolation, admin role boundary, personal-table privacy, under-18 gate, `M-06` freeze, and `SERVICE_ROLE_REFS=0` without touching `.env*` | Live local Supabase `55421`/`55422` + FastAPI + Next.js `next start`; explicit source-allowlist scan (`backend/app/**/*.py`, `frontend/{app,components,lib,schemas}/**/*.{ts,tsx,js,mjs}`, `lib/**/*.dart`; `.env*` and `frontend/.env.example` excluded prior to file access) | Synthetic `*.f601.*@example.invalid` probes provisioned via Safe Synthetic Provisioning Protocol; read-only `pg_policies` & `M-06` privilege queries; safe allowlist-only static scan (no raw secrets printed; stop scan if safe exclusion cannot be guaranteed) | Per-probe HTTP statuses, `pg_policies` count (`0` admin `SELECT` on personal tables), permitted file count + scan scope + aggregate `SERVICE_ROLE_REFS=0`, quiz `404` & freeze proof, synthetic before/after counts | `100%` isolation/auth/privacy probes `PASS`; `SERVICE_ROLE_REFS=0` on allowlist; `0` `.env*` files accessed; `0` admin `SELECT` on personal tables; `0` historical audit rows touched | **Critical blocker:** immediately halt `F6-01` closeout, preserve evidence, and escalate security defect or provisioning/scan blocker to Project Owner | **Yes** (Plan 016 Rev 2 execution approval) |
| `F6-B2` | WS-6 Privacy Suppression, Rate Limit & Immutable Audit + Deterministic Engines | Confirm `n < 5` + `C-02 complementary suppression`, `20 req/60s` `429`, immutable audit logs, and `f1-02-core.json` engine determinism | Live WS-6 endpoints + local PostgreSQL + deterministic engine test fixtures | Live suppression/rate-limit probe (synthetic `*.f601.*@example.invalid` cohort); `UPDATE`/`DELETE` immutability probe; deterministic `behavior_engine` & `forecast_engine` fixture verification | Exact suppression payloads, `429` + headers, trigger denial proof, `0` `DENIED` DB rows, fixture parity pass, exact before/after local audit row counts | All suppression, rate-limit, immutability, and fixture invariants `PASS`; exact before/after local audit row counts reported; `0` audit rows deleted | Record exact deviation; do not alter formulas, thresholds, or migrations without separate owner approval | **Yes** (Plan 016 Rev 2 execution approval) |
| `F6-C01` | Core API Latency Benchmark | Measure local API latency against pilot target (`p95 <= 1.5s`) with explicit rate-limit scheduling | Local FastAPI + live local Supabase (`55421`/`55422`) with isolated synthetic pilot dataset (`*.f601.*@example.invalid`) | Scratch harness: exact `5` warm-up requests (excluded) + exact `30` measured requests per endpoint (`n = 30`); spread `GET /api/v1/admin/dashboard/overview` (`35` total calls) across `20 req/60s` windows (`>= 61s` inter-window wait) so `429` is not triggered; never count `429` as latency sample; narrow synthetic cleanup afterward | Per-endpoint warm-up count (`5`, excluded), measured `n = 30`, `p50`, `p95`, `p99`, `max` (ms), rate-limit schedule/waits, environment metadata, synthetic before/after counts | API measured `p95 <= 1500ms` per endpoint (or explicit bottleneck analysis if exceeded); zero `429` counted as latency samples; local synthetic measurement disclaimer explicit | If target exceeded or provisioning blocked, record finding/blocker; do not optimize code without a separate bounded remediation plan | **Yes** (Plan 016 Rev 2 execution approval) |
| `F6-C02` | Forecast Execution Latency Benchmark | Measure local single-user forecast latency against pilot target (`p95 <= 2.0s`) | Local FastAPI `POST /api/v1/forecast/run` + live local Supabase (`55421`/`55422`) for synthetic pilot learner (`30`-day history) | Scratch harness: exact `3` warm-up requests (excluded) + exact `20` measured sequential `POST /api/v1/forecast/run` calls (`n = 20`); narrow synthetic cleanup afterward | Warm-up count (`3`, excluded), measured `n = 20`, `p50`, `p95`, `p99`, `max` (ms), environment metadata | Measured forecast `p95 <= 2000ms` (and `max` reported) on local synthetic pilot dataset | If target exceeded, record bottleneck trace as stabilization finding; do not optimize code without separate remediation approval | **Yes** (Plan 016 Rev 2 execution approval) |
| `F6-C03` | WS-6 Single-Admin Concurrency Characterization | Quantify PostgREST 10-pool / PostgreSQL lock / `httpx` 5s timeout fail-closed `HTTP 502` behavior in an isolated experiment | Live `GET /api/v1/admin/dashboard/overview` (& `/learning`) using dedicated synthetic admin (`burstadmin.f601.*@example.invalid`) | Controlled bursts of `1`, `4`, `8`, `12` concurrent requests with explicit 60s window waits between tiers; never delete immutable `admin_analytics_access_logs`; disable synthetic admin after run | Per-tier status counts (`200`/`429`/`502`), latency (`p50`/`p95`/`p99`/`max`), leak check (`<= 20` `ALLOWED`/60s), exact before/after audit row counts | Zero unthrottled leaks; fail-closed behavior verified; saturation threshold documented clearly; zero immutable audit rows deleted | If any leak (`> 20` `ALLOWED` in 60s) or non-fail-closed error occurs, escalate as security blocker | **Yes** (Plan 016 Rev 2 execution approval) |
| `F6-D1` | Responsive Web Verification + `PH-03 A06-01` + `PH-04` Live Browser E2E | Verify responsive layout (`375`/`768`/`1440`) and close carried-forward `PH-03 A06-01` & `PH-04` Stage 2 browser verification | Live Next.js (`next start`) + FastAPI + local Supabase across all user & admin routes | Live browser walkthrough across 3 viewports + scripted E2E on `/insights` (`A06-01`) and `/forecast` (`PH-04` Stage 2) using synthetic accounts (`*.f601.*@example.invalid`) | Viewport check matrix, overflow check (`scrollWidth <= innerWidth`), live E2E action/persistence evidence, console/network `0` uncaught errors | All viewports render cleanly without overflow; `A06-01` & `PH-04` live browser flows `PASS`; actual-vs-estimate clearly separated | Log exact route, viewport, DOM/visual evidence, and severity; do not patch frontend code without a separate bounded remediation plan | **Yes** (Plan 016 Rev 2 execution approval) |
| `F6-D2` | Android UAT: `PH-04` `/app/forecast` & `PH-05` `/app/guidance` | Close carried-forward Flutter Android UAT with physical Android device as primary target and emulator as disclosed fallback | Flutter Android app connected via `adb reverse` to local Supabase + FastAPI (`D-03`/`P11-D05`/`D-08` dev loopback) | Check `adb devices` first (only after F6-01 approval); run on USB-connected physical Android device if available, otherwise fall back to Android emulator (`emulator-5554`); run scripted UAT for `/app/forecast`, `/app/guidance`, `5` tabs, deep-links, `read -> completed`, and `User A`/`User B` isolation | Device model/serial & Android API level (or explicit `PHYSICAL_DEVICE_NOT_ATTACHED — EMULATOR_ONLY` disclosure), pass/fail checklist per scenario, `0` Flutter runtime/overflow errors | All UAT scenarios `PASS` on physical device; if emulator fallback is used, explicitly retain `PHYSICAL_DEVICE_NOT_ATTACHED — EMULATOR_ONLY` and never claim physical-device UAT completion | Log exact screen/stack trace; do not modify Dart code without a separate bounded remediation plan | **Yes** (Plan 016 Rev 2 execution approval) |
| `F6-D3` | Unresolved `PH-02` Next.js Observations (`OBSERVE_ONLY_FIRST`) | Observe and document runtime behavior of `budgets/page.tsx` L255 & `(user)/page.tsx` L323 at `actual_expense == budget_amount` | [`frontend/app/(user)/budgets/page.tsx`](file:///d:/Flutter/sakuva/frontend/app/(user)/budgets/page.tsx#L255) & [`frontend/app/(user)/page.tsx`](file:///d:/Flutter/sakuva/frontend/app/(user)/page.tsx#L323) | Observe live rendered badge/exceeded state when `actual_expense == budget_amount` (`100%` utilization) side-by-side with `BUDGET_EXCEEDED` insight (`>= 100%`); **zero source edits** | Verified runtime behavior report + evidence-based recommendation (`KEEP_AS_IS` vs separate bounded remediation plan) | Runtime behavior accurately documented under `OBSERVE_ONLY_FIRST` with zero source edits and recommendation delivered to Project Owner | Keep source untouched; any remediation requires a separate bounded plan and renewed explicit approval | **Yes** (Plan 016 Rev 2 execution approval; separate approval required for any later remediation) |
| `F6-E1` | Stabilization Defect Remediation (Conditional / Out of Plan 016 Scope) | Fix any verified defect discovered during `F6-A1`–`F6-D3` or remediate `F6-D3` if subsequently requested | Only files explicitly named in a separate bounded remediation plan | Complete verification-only phase → submit a separate bounded remediation plan with exact file allowlist, tests, and risk analysis → await renewed explicit Project Owner approval | Approved separate remediation plan + full re-verification of affected layers | Explicit renewed Project Owner approval of the separate bounded remediation plan before first source edit | Remain stopped; never apply opportunistic or unapproved fixes | **Yes — Separate Bounded Plan & Renewed Explicit Approval Mandatory** |

---

## 4. Ordered Execution Plan (Upon Explicit Approval)

Once the Project Owner explicitly approves `Plan 016 Revision 2`:

1. **Wave 0 — Credential-Safe Preflight & Baseline Lock (Read-Only):**
   - Verify branch (`feature/f1-03-database-foundation`), HEAD (`fe0f9e3ab5051986ee71d3f006bbc4788874e9be`), clean staged index (`0` staged), exact `18` excluded entries untouched (`frontend/.env.example` ` D` + `17` untracked).
   - Confirm local Supabase health **without exposing credentials**: run `docker info`, `docker ps --filter "name=supabase" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"`, and local TCP port reachability checks on `127.0.0.1:55421` and `127.0.0.1:55422` (**omit raw `supabase status`**; zero `.env*` reads).
   - Record pre-run baseline row counts for seed tables and local immutable audit tables (`admin_audit_logs`, `admin_analytics_access_logs`).
2. **Wave 1 — Integrated Automated Regression (`F6-A1`–`F6-A4`):**
   - Run local pgTAP & DB lint (no `db reset`), FastAPI pytest + OpenAPI parity + `compileall`, Next.js test/typecheck/lint/build, and Flutter format/analyze/test.
3. **Wave 2 — Live Local Full-Stack Security, Privacy & Performance (`F6-B1`, `F6-B2`, `F6-C01`, `F6-C02`, `F6-C03`):**
   - Execute the safe source-allowlist static scan (`SERVICE_ROLE_REFS=0`; `.env*` and `frontend/.env.example` excluded prior to file access).
   - Start local FastAPI and Next.js (`next start`) against live local Supabase (`55421`/`55422`).
   - Provision isolated synthetic accounts (`*.f601.*@example.invalid`) strictly under the Safe Synthetic Provisioning & Cleanup Protocol (stopping immediately if provisioning would require `.env*` reads or unauthorized service-role credentials).
   - Execute live security, RLS, cross-user isolation, admin privacy, under-18 gate, `M-06` freeze, and `WS-6` suppression/rate-limit/immutability probes (`F6-B1`, `F6-B2`).
   - Execute `F6-C01` (`5` warm-up + `30` measured/endpoint, with `20 req/60s` scheduling for analytics), `F6-C02` (`3` warm-up + `20` measured `POST /forecast/run`), and isolated `F6-C03` concurrency bursts (`burstadmin.f601.*@example.invalid`).
   - Perform narrowly scoped cleanup of explicitly identified synthetic non-audit records, disable synthetic admin accounts via the accepted local-only procedure, record exact before/after synthetic & immutable audit counts (zero audit mutations), and stop local servers cleanly.
4. **Wave 3 — Responsive Web, Browser E2E, `OBSERVE_ONLY_FIRST` Boundary Check & Android UAT (`F6-D1`, `F6-D2`, `F6-D3`):**
   - Execute 3-viewport responsive browser checks, `PH-03 A06-01` & `PH-04` Stage 2 live browser E2E (`F6-D1`), and `OBSERVE_ONLY_FIRST` live verification of the `actual_expense == budget_amount` boundary (`F6-D3`; zero source edits).
   - Check `adb devices` to determine Android target (`F6-D2`): use USB-connected physical Android device if available; otherwise fall back to Android Emulator (`emulator-5554`) and explicitly record `PHYSICAL_DEVICE_NOT_ATTACHED — EMULATOR_ONLY`. Execute `/app/forecast` and `/app/guidance` UAT and run narrowly scoped synthetic cleanup afterward.
5. **Wave 4 — Evidence Consolidation & Closeout Gate:**
   - Verify repository baseline preservation (`0` unauthorized diffs, `0` staged, `18` excluded paths untouched, `0` `.env*` files accessed, `0` credentials logged).
   - Deliver the consolidated `F6-01` Verification & Stabilization Report with exact commands, pass/fail outcomes, separate warm-up/measured latency tables, UAT device evidence, `OBSERVE_ONLY_FIRST` evidence/recommendation, exact before/after audit counts, retained limitations, and any defect remediation proposals requiring a separate bounded plan.
   - **STOP** before editing source code, updating `docs/DEVELOPMENT_ROADMAP.md`, staging/committing to Git, or starting `F6-02`.

---

## 5. Affected Files & Artifacts

- **Revised now (Planning only — explicitly authorized single-file revision):**
  - [`plans/016-f6-01-verification-and-stabilization.md`](file:///d:/Flutter/sakuva/plans/016-f6-01-verification-and-stabilization.md)
- **Modified during `F6-01` execution (only if Plan 016 Revision 2 is subsequently approved):**
  - **Zero production application, test, migration, configuration, or dependency files.**
  - Temporary verification/benchmark harness scripts (if needed) will live strictly outside the repository in the agent scratch directory (`<appDataDir>/brain/<conversation-id>/scratch/`) and must contain zero hardcoded secrets or `.env*` access.
  - Updates to this Plan File (`plans/016-f6-01-verification-and-stabilization.md`) to record execution approval evidence, progress, and closeout results; roadmap updates (`docs/DEVELOPMENT_ROADMAP.md`) only when explicitly authorized at closeout.

---

## 6. Risk Register & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|---|---|---|---|
| Docker Desktop or local Supabase (`55421`/`55422`) offline at execution start | Blocks `F6-A1`, `F6-B*`, `F6-C*`, `F6-D*` | Low–Medium | Verify `docker info`, `docker ps` container status, and local ports `55421`/`55422` in Wave 0 (without emitting raw `supabase status` credentials); stop cleanly if offline. |
| Broad static scan or CLI output accidentally touches `.env*` or logs local credentials | Security/privacy violation | Low | Enforce explicit source-file allowlist with pre-access `.env*` & `frontend/.env.example` exclusion (`REV-01`), omit raw `supabase status` (`REV-02`), and stop any scan whose exclusion guarantee is uncertain. |
| Authorized local synthetic provisioning mechanism unavailable without protected credentials | Blocks live synthetic probes/benchmarks/UAT | Low–Medium | Follow Safe Synthetic Provisioning Protocol (`REV-05`): never inspect `.env*` or use unauthorized service-role credentials; stop the affected item and report the blocker. |
| No physical Android device connected via USB during `F6-D2` | Cannot mark physical-device UAT `SATISFIED` | Medium | Physical Android device is primary; check `adb devices` first (only after approval); fall back to emulator only if unavailable and explicitly retain `PHYSICAL_DEVICE_NOT_ATTACHED — EMULATOR_ONLY` (never claim physical-device UAT). |
| Synthetic smoke/benchmark records pollute local seed data or cleanup scope widens | Distorts seed counts or baseline integrity | Low | Isolate under `*.f601.*@example.invalid`, inventory every created entity and owner, clean up only explicitly identified non-audit synthetic records, never touch immutable audit logs, disable synthetic admins, and stop if cleanup cannot be safely completed. |
| `F6-C01` analytics benchmark or `F6-C03` burst test triggers unintended `429` or cross-contaminates rate-limit windows | Invalid latency samples or false failures | Medium | Use separate dedicated synthetic admin accounts for `F6-C01` vs `F6-C03`, spread `F6-C01`'s `5` warm-up + `30` measured analytics calls across `20 req/60s` windows (`>= 61s` waits), wait between `F6-C03` burst tiers, and never count `429` as ordinary latency samples. |
| Verification uncovers a defect or `F6-D3` shows boundary mismatch, tempting ad-hoc patching | Violates `AGENTS.md §16` & `OBSERVE_ONLY_FIRST` | Medium | Strictly stop and log evidence; require a separate bounded remediation plan and renewed explicit Project Owner approval before any source edit. |

---

## 7. Measurable Acceptance Criteria for `F6-01` Closeout

`F6-01` may be proposed for Project Owner closeout acceptance (`COMPLETED` or `COMPLETE WITH LIMITATIONS`) only when:

1. All `4` automated regression gates (`F6-A1`–`F6-A4`) have been executed on the post-checkpoint tree with credential-safe preflight and exact outcomes reported (`210/210` pgTAP, `0` DB lint, `129/129` FastAPI, `65/65` OpenAPI parity, `117/117` Next.js + TS/ESLint/Webpack build, `226/226` Flutter + `dart format`/`flutter analyze`).
2. All live security, RLS, cross-user isolation, admin role, personal-table privacy, under-18 gate, `M-06` quiz-freeze, `WS-6` `n < 5` + `C-02 complementary suppression`/rate-limit/immutability, safe allowlist static scan (`SERVICE_ROLE_REFS=0`), and deterministic calculation checks (`F6-B1`–`F6-B2`) pass with `0` critical/high security defects.
3. Reproducible local latency benchmarks (`F6-C01`: `5` warm-up + `30` measured/endpoint with rate-limit scheduling; `F6-C02`: `3` warm-up + `20` measured `POST /forecast/run`) and isolated `WS-6` concurrency characterization (`F6-C03`) are measured and documented against the pilot targets (`<= 1.5s` API p95, `<= 2.0s` forecast) as local synthetic measurements.
4. Responsive web checks, `PH-03 A06-01`, `PH-04` Stage 2 browser verification (`F6-D1`), and Android `/app/forecast` + `/app/guidance` UAT (`F6-D2`, physical Android device primary; emulator fallback explicitly disclosed as `PHYSICAL_DEVICE_NOT_ATTACHED — EMULATOR_ONLY` if used) are completed and evidenced.
5. `OBSERVE_ONLY_FIRST` runtime behavior evidence and recommendation are delivered for the two unresolved `PH-02` Next.js observations (`F6-D3`) with zero source edits.
6. Repository & credential safety audit confirms `0` unauthorized source/test/migration/config/dependency edits, `0` remote/Git mutations, `0` `.env*` reads, `0` emitted credentials, exact before/after synthetic and immutable audit counts (`0` audit mutations), and exact preservation of the `18` excluded working-tree entries.

---

## 8. Owner Approval & Authorization Record

### 8.1 Documentation-Revision Decisions Recorded (`2026-12-02`)

- **Final Planning Revision Authorization:** Project Owner authorized exactly **one final documentation revision** updating Plan `016` from Revision `1` to Revision `2` (`plans/016-f6-01-verification-and-stabilization.md` only; incorporates `REV-01` through `REV-05`; does **not** authorize `F6-01` execution).
- **PH-02 Budget-Boundary Observations Disposition:** **`OBSERVE_ONLY_FIRST`** — zero source edits during `F6-01` verification; observe and report live runtime behavior at `actual_expense == budget_amount` with evidence and recommendation; any remediation requires a separate bounded plan and renewed explicit Project Owner approval.
- **Android UAT Target Policy:** **Physical Android device is the primary UAT target** (check `adb devices` first after separate `F6-01` approval); Android emulator fallback is permitted only if no physical device is available, with mandatory explicit limitation disclosure **`PHYSICAL_DEVICE_NOT_ATTACHED — EMULATOR_ONLY`** and never represented as physical-device UAT completion.

### 8.2 `F6-01` Execution Approval Status

- **Plan ID & Revision:** `Plan 016 Revision 2`
- **F6-01 Execution Decision:** **`APPROVED`** *(Verification, benchmarking, UAT, and evidence reporting only; source-code remediation explicitly **`NOT GRANTED`**)*
- **F6-01 Implementation Authorization:** **`VERIFICATION_ONLY_GRANTED`** *(Remediation, Git mutations, remote operations, `supabase db reset`, `M-07`, and deployment remain `NOT GRANTED`)*
- **Execution Approval Date/Time:** `2026-12-02` (`11:11:47 +07:00` local execution session)
- **Execution Approval Wording (Faithful Quotation):**
  > *"The Project Owner has explicitly approved Plan 016 Revision 2 and authorized execution of F6-01, effective 2026-12-02. This authorization is strictly limited to the verification, benchmark, UAT, and evidence-reporting scope defined in: `plans/016-f6-01-verification-and-stabilization.md`. ... Execution is authorized. Source-code remediation is NOT authorized."*

---

## 9. Revision History

| Revision | Date | Status | Summary |
|---|---|---|---|
| `1` | `2026-12-02` | `PENDING_APPROVAL` *(revised in Rev 2)* | Initial bounded local `F6-01` verification and stabilization plan created following authorized PH-05 closeout (`COMPLETE WITH LIMITATIONS`) and curated 148-file Git checkpoint `fe0f9e3ab5051986ee71d3f006bbc4788874e9be`. Planning only; implementation not authorized. |
| `2` | `2026-12-02` | `IN_PROGRESS` *(Waves 0–4 executed; awaiting closeout review)* | Authorized single final planning revision (`REV-01`–`REV-05`, `OBSERVE_ONLY_FIRST`, physical-device-primary Android UAT), followed by explicit Project Owner execution approval (`2026-12-02`) and Wave 0–4 local verification execution recorded in Section 10 below. Zero production source, test, migration, dependency, or roadmap edits performed. |

---

## 10. Execution Evidence & Wave 0–4 Results (`2026-12-02`)

### 10.1 Wave Summary

| Wave | Scope | Status | Key Outcome |
|---|---|---|---|
| Wave 0 | Preflight & Baseline Lock | **PASS (`100%`)** | Branch `feature/f1-03-database-foundation`, HEAD `fe0f9e3ab5051986ee71d3f006bbc4788874e9be`, `0` staged, `18` excluded entries intact; Docker `29.9.3` & local Supabase healthy (`55421`/`55422` reachable); zero credentials exposed; baseline counts recorded (`admin_audit_logs=99`, `admin_analytics_access_logs=133`). |
| Wave 1 | Integrated Automated Regression (`F6-A1`–`F6-A4`) | **PASS (`100%`)** | pgTAP `210/210` (`8/8` files, no `db reset`), DB lint `0/0`, FastAPI pytest `129/129`, OpenAPI parity `65/65` (`0` broken `$ref`s), `compileall` `exit 0`, Next.js `117/117`, `tsc --noEmit` `0`, `eslint .` `0/0`, `next build --webpack` `exit 0`, `dart format` `67` files (`0` changed), `flutter analyze --no-pub` `0` issues, `flutter test --no-pub` `226/226`. |
| Wave 2 | Security, Privacy & Performance (`F6-B1`, `F6-B2`, `F6-C01`–`F6-C03`) | **PASS WITH STABILIZATION FINDINGS** | Security & privacy probes (`F6-B1`/`F6-B2`) **PASS** (`SERVICE_ROLE_REFS=0` across `205` allowlisted files with `0` `.env*` accessed; `0` admin personal `SELECT` RLS; `M-06` intact; WS-6 `20/60s` `429` + immutable audit triggers + zero log leaks). `F6-C02` forecast `p95=891.70ms` (`<= 2000ms`) **PASS**; `F6-C03` concurrency bursts `1`/`4`/`8`/`12` all `200 OK` (`max_counter=13 <= 20`, zero leaks). **`F6-C01` latency finding:** `6/8` endpoints met `p95 <= 1500ms` (`544ms`–`855ms`, incl. scheduled `/admin/dashboard/overview` `596.35ms` with `0` `429`s); `2/8` exceeded `1500ms` locally (`GET /api/v1/forecast/latest` `p95=2946.17ms`, `GET /api/v1/learning/contextual` `p95=1656.68ms`). |
| Wave 3 | Web, `OBSERVE_ONLY_FIRST` & Physical Android UAT (`F6-D1`–`F6-D3`) | **PARTIAL / PHYSICAL ANDROID UAT PASS** | **Physical Android UAT (`F6-D2`) on `Infinix X6833B` (`1027525362008986`, Android `14` / API `34`, `1080x2460`): PASS** for Dashboard (`5` tabs, Safe-to-Spend placeholder), `PH-04` `/app/forecast`, `PH-05` `/app/guidance` (matched card, `read -> completed` DB persistence, `BUDGETS` `action_target` deep-link, zero quizzes), `User A -> B` isolation, and `0` logcat overflows/exceptions (one earlier back-to-back navigation hit a transient `Koneksi ke server gagal` transport error before the clean focused pass). **`F6-D3` (`OBSERVE_ONLY_FIRST`): COMPLETE** (verified live boundary mismatch `>` vs `>=` at `100%` utilization; zero source edits). **`F6-D1`:** Live Next.js SSR cross-stack verification (`9/9` user routes, `5/5` admin routes + non-admin fail-closed `Akses terbatas`, `PH-03 A06-01`, `PH-04` `/forecast`, `/guidance`, under-18 `307 -> /onboarding`) **PASS**, while **interactive Chrome DevTools visual viewport rendering (`375x812`/`768x1024`/`1440x900`) is `BLOCKED — CHROME_DEVTOOLS_MCP_TIMEOUT`**. |
| Wave 4 | Cleanup, Integrity & Consolidation | **PASS (`100%`)** | Local servers stopped; all `18` non-admin synthetic users & synthetic content deleted cleanly; `5` synthetic admin accounts disabled cleanly; seed counts match Wave 0 baseline `100%`; immutable audit logs preserved monotonically (`admin_audit_logs: 99 -> 105`, `admin_analytics_access_logs: 133 -> 243`, `0` deleted/modified); `admin_analytics_rate_limits = 0`; branch/HEAD/index/`18` exclusions unchanged; zero `.env*` access. |

### 10.2 Recorded Stabilization Findings (Remediation NOT Authorized in Plan 016)

1. **Finding `F6-FIND-01` (`F6-C01` Local API Latency > `1500ms` p95 on 2/8 endpoints):** `GET /api/v1/forecast/latest` (`p50=1325.10ms`, `p95=2946.17ms`, `max=3740.49ms`) and `GET /api/v1/learning/contextual` (`p50=1041.90ms`, `p95=1656.68ms`, `max=3865.09ms`) exceeded the `1500ms` pilot target on the local Docker/Windows stack due to multi-call sequential PostgREST fan-out.
2. **Finding `F6-FIND-02` (`F6-D3` `OBSERVE_ONLY_FIRST` PH-02 Budget-Boundary Mismatch):** At exact `actual_expense == budget_amount` (`Rp100.000/Rp100.000` & `Rp50.000/Rp50.000`, `utilization = 1.0`), the backend Behavior Engine triggers `CRITICAL BUDGET_EXCEEDED` (`>= 100%`), whereas [`frontend/app/(user)/page.tsx#L323`](file:///d:/Flutter/sakuva/frontend/app/(user)/page.tsx#L323) renders a non-accent `secondary` badge and [`frontend/app/(user)/budgets/page.tsx#L255`](file:///d:/Flutter/sakuva/frontend/app/(user)/budgets/page.tsx#L255) omits the exceeded warning because both check `>`.
3. **Finding `F6-FIND-03` (`CORS_ALLOWED_ORIGINS` env parsing friction):** Passing comma-separated `CORS_ALLOWED_ORIGINS` as an environment variable triggers `pydantic_settings` JSON decoding failure on `Settings.cors_allowed_origins: tuple[str, ...]`, whereas JSON array syntax fails `parse_cors_origins` in `backend/app/main.py` L111 (`os.getenv` direct call).
4. **Blocker `F6-BLK-01` (Visual Chrome DevTools Responsive Viewport Check):** `chrome_devtools` MCP server timed out (`context deadline exceeded`) because Chrome remote debugging was unavailable on the host; interactive visual layout checks across `375x812`, `768x1024`, and `1440x900` remain `BLOCKED` pending Chrome remote debugging enablement or manual visual spot-check.
5. **Observation `F6-OBS-01` (Transient Flutter `/app/guidance` Network Error on Rapid Back-to-Back Navigation):** The initial automated pass hit `Koneksi ke server gagal` immediately after switching from `/app/forecast` → Dashboard → `/app/guidance` over `adb reverse`; the immediate focused run succeeded cleanly (`Relevan 1`, `read -> completed`, `Buka Anggaran` deep-link, `0` logcat errors). Worth verifying under `adb reverse` / real network latency in any future stabilization pass.
