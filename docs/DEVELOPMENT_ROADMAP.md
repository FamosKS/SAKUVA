# SAKUVA Development Roadmap

**Purpose:** Single source for current development phase, task progress, verification evidence, blockers, and next actions.\
**Product requirements:** [PRD](PRD.md)\
**Technical design and sequencing:** [TDD](TDD.md) and [Architecture & Tech Stack](ARCHITECTURE_TECH_STACK_SAKUVA_v1.2.md)\
**Last verified:** 2026-11-23

> This roadmap tracks work; it does not replace the authoritative project documents or approve implementation beyond current project authorization. Planned phase descriptions are not evidence that work is complete.

## 1. Project overview

- **Project:** SAKUVA — “Uangmu, Lebih Terarah.”
- **Objective:** Help young people, especially students aged 17–20, record and understand allowance money, plan budgets, see explainable spending insights and qualified cashflow estimates, and access relevant financial learning.
- **Product scope:** Low-friction manual income and expense tracking; periods, categories, budgets, daily check-in and summaries; transaction suggestions requiring user confirmation; behavior insights; data-qualified forecasts; contextual learning and quizzes; and privacy-preserving admin content/rule management and aggregate analytics. SAKUVA is not a bank, payment product, or professional financial adviser.
- **Platforms:** Flutter Android as the primary user channel; responsive Next.js web user portal and admin dashboard.
- **Core technical components:** Flutter/Dart with `supabase_flutter`; Next.js/TypeScript with `@supabase/ssr`; Python FastAPI modular monolith; Supabase Auth; Supabase PostgreSQL and Data API/PostgREST with caller JWT and RLS; Supabase CLI migrations.
- **Product constraints:** User-confirmed transactions; missing daily tracking is not zero spending; summaries and detailed transactions cannot double-count; forecasts are estimates with quality and assumptions; admin financial analytics are aggregate-only.

### Reference documents

- [BRD](BRD.md) — business intent, users, and MVP boundaries.
- [PRD](PRD.md) — product behavior, functional requirements, priority, and acceptance.
- [TDD](TDD.md) — data/API design, calculations, testing, security, and six-week sequencing.
- [Architecture & Tech Stack](ARCHITECTURE_TECH_STACK_SAKUVA_v1.2.md) — locked system boundaries.
- [Start Here](START_HERE_SAKUVA_v1.2.md) — project orientation.
- [Agent Operations](AI_AGENT_OPERATIONS_v1.2.md) — agent handoff and operational safety.
- [Repository Agent Rules](AGENTS.md), [Copilot Instructions](copilot-instructions.md), root [AGENTS.md](../AGENTS.md), and [GitHub Copilot Instructions](../.github/copilot-instructions.md) — applicable project and agent guidance.

## 2. Status and priority conventions

Use only these task and phase statuses:

- `NOT_STARTED` — no implementation evidence yet.
- `IN_PROGRESS` — implementation has started but its acceptance criteria are not complete.
- `BLOCKED` — work cannot proceed until a recorded dependency or decision is resolved.
- `COMPLETED` — acceptance criteria are met and the verification evidence is recorded.

Never infer `COMPLETED` from a schedule, a plan, or a file name alone. When only part of a phase has started, `IN_PROGRESS` is appropriate; task-level notes must distinguish completed setup from remaining product work.

Priorities follow the PRD:

- **P0:** Required for the six-week MVP.
- **P1:** Important after core stability, if authorized and capacity allows.
- **P2:** Outside the six-week MVP / future consideration.

## 3. Development phases

The six phases follow the PRD analysis and the TDD's six-week work breakdown. P1/P2 entries are prioritization context, not authorization to implement those features.

### PH-01 — Foundation and contracts

- **Objective:** Establish the shared authenticated platform, data model, API contract, and development/test foundations.
- **Features/modules:** Local Supabase and CLI workflow, core schema/RLS, FastAPI JWT verification and caller-scoped PostgREST access, Flutter shell/theme/auth foundation, Next.js user/admin shell, API/data contract and synthetic fixtures.
- **Implementation tasks:** `F1-01` through `F1-06` in the tracker.
- **Dependencies:** None. Agree the API contract and data model before parallel integration.
- **Deliverables:** Local development foundation, documented API/data contracts, synthetic test data, and client/backend shells.
- **Acceptance criteria:** Clients and API use the same agreed contracts; migrations can be reset and tested locally; protected data access uses verified caller identity and RLS.
- **Definition of Done:** Foundation tasks have recorded verification; ownership/RLS expectations and API schemas are testable; no production/remote operation is implied.
- **Status:** `COMPLETED` — All `PH-01` foundation tasks (`F1-01` through `F1-06`) and Plan 010 Revision 3 (`PH-01A`–`PH-01E`) stabilization and mandatory verification criteria are complete and verified (`2026-11-23`). Owner decisions `D-02`, `D-03`, `D-04`, `D-05`, `D-07` (Option B), `D-08`, and `D-11` are applied; temporary deviations (`D-04` Tailwind/shadcn deferral vs. `ARCHITECTURE §1`, `D-05` server-only `FASTAPI_BASE_URL` vs. `ARCHITECTURE §10`, and `D-07` Option B `GET /api/v1/me` `404 PROFILE_NOT_FOUND` vs. `contracts/openapi.json`) are explicitly recorded below and queued for `F2-01`. Optional operational items (`D-01` `INSPECTION_BLOCKED`, `D-06` `UNVERIFIED_LIVE_JWKS`, `D-09` local Supabase CLI re-run, `D-10` `REPORTED_UNVERIFIED`, and `D-12` Git checkpoint) remain deferred by owner direction without blocking `PH-01` completion.

### PH-02 — Core financial management

- **Objective:** Deliver the primary user flows for setting up a period and tracking allowance money.
- **Features/modules:** Minimum profile/consent, periods, categories, income and expenses, quick input, transaction memory, budgets, dashboard, and conditional Safe-to-Spend.
- **Implementation tasks:** `F2-01` through `F2-03`.
- **Dependencies:** PH-01 authentication, schema, and API contracts.
- **Deliverables:** Core financial management available through Android and the web user portal.
- **Acceptance criteria:** Users can create and manage periods, income, expenses, and budgets; transaction templates are confirmed before saving; balances and budget totals are consistent.
- **Definition of Done:** Core flows, input validation, user ownership, and cross-client consistency have relevant passing tests.
- **Priority / status:** P0; `IN_PROGRESS` — Plan 011 Revision 2 `APPROVED` (`2026-11-23`); **`PH-02A` / `CP-01`, `P11-O02`, `PH-02B`, `PH-02C`, and `PH-02D` / `CP-02` (Backend Complete) `COMPLETED`**: backend gateway (`errors.py`, `pagination.py`, `PostgRESTClient` write/RPC, opt-in CORS), `P11-D02` OpenAPI sync, forward-only local migrations `M-01`/`M-03`/`M-04` (`70/70` pgTAP + `db lint` + dual-connection concurrency passed), `P11-O02` public JWKS verified (`ES256`/`EC`/`P-256`), and all `38` new `PH-02` backend endpoints (`13` `PH-02B` + `15` `PH-02C` + `10` `PH-02D` covering budgets, single reusable `financial_aggregator.py`, dashboard, and `M-03` daily tracking/summary; `39` total live routes including `/me`) implemented and verified (`69/69` pytest + `f1-02-core.json` cross-endpoint reconciliation + OpenAPI `39`-op compatibility + `0` service-role refs + Uvicorn `401` smoke probe). Ready for `PH-02E` upon owner instruction and `P11-O04` gate decision.

### PH-03 — Daily tracking and behavior insights

- **Objective:** Represent daily data completeness safely and provide explainable spending insights.
- **Features/modules:** COMPLETE, NO_SPENDING, DAILY_SUMMARY, and INCOMPLETE check-in; summary/detail replacement safeguards; over-budget, high-spending-pace, and category-spike rules; insight detail.
- **Implementation tasks:** `F3-01` through `F3-02`.
- **Dependencies:** PH-02 periods, transactions, categories, and budgets.
- **Deliverables:** Daily tracking and the Financial Behavior Intelligence Engine (“Ritme Saku”) on supported user surfaces.
- **Acceptance criteria:** Unknown/incomplete days are not treated as zero; one date is not counted as both detail and summary; insights expose their trigger metrics, threshold, period, analysis time, and recommendation.
- **Definition of Done:** Rule and tracking-state cases, including zero/missing budgets and summary/detail transitions, are covered by deterministic tests.
- **Priority / status:** P0; `NOT_STARTED`.

### PH-04 — Forecasting

- **Objective:** Estimate period-end spending and balance only when observations meet the documented quality rules.
- **Features/modules:** SMA-7, current/prior seven-day windows, confirmed-observation eligibility, data quality, spending/balance projections, cash runway when valid, and forecast presentation.
- **Implementation tasks:** `F4-01` through `F4-02`.
- **Dependencies:** PH-03 daily completeness and expense observations.
- **Deliverables:** Predictive Cashflow & Budget Forecasting (“Prediksi Saku”) with labeled actual and estimated values.
- **Acceptance criteria:** Insufficient observations are reported as insufficient; missing days are not treated as zero; a zero previous baseline does not produce a percentage trend; output discloses data quality, `as_of_date`, algorithm version, and assumptions.
- **Definition of Done:** Forecast calculations match deterministic fixtures and UI distinguishes actuals from estimates without implying certainty.
- **Priority / status:** P0; `NOT_STARTED`.

### PH-05 — Learning, admin, and cross-platform integration

- **Objective:** Complete contextual financial learning and authorized administrative workflows across the shared platform.
- **Features/modules:** Microlearning, quizzes, rule-to-content mapping, admin content and quiz management, validated/audited rule configuration, aggregate analytics, and end-to-end cross-platform integration.
- **Implementation tasks:** `F5-01` through `F5-03`.
- **Dependencies:** Stable API/auth/role model; PH-03 rule keys; PH-04 forecast and data-quality responses where used.
- **Deliverables:** User learning flows, admin dashboard, and integrated Android/web experience.
- **Acceptance criteria:** Learning flows work; rule changes are authorized, validated, and audited; admin analytics expose aggregates only and apply cohort suppression where needed; Android and web use consistent data.
- **Definition of Done:** Learning, role/isolation, aggregate privacy, responsive behavior, and integration tests pass.
- **Priority / status:** P0; `NOT_STARTED`.

### PH-06 — Stabilization and release readiness

- **Objective:** Validate the integrated MVP and prepare its approved release/demo path.
- **Features/modules:** Bug fixes, security and regression review, migration validation, backup/restore procedure, device/responsive testing, UAT, release configuration, APK/web verification, and demo documentation/rehearsal.
- **Implementation tasks:** `F6-01` through `F6-02`.
- **Dependencies:** PH-01 through PH-05.
- **Deliverables:** Test/UAT evidence, release readiness checklist, and demo/release materials.
- **Acceptance criteria:** User isolation, admin privacy, calculations, actual-versus-forecast presentation, and platform consistency meet their documented criteria; failures and unrun checks are explicit.
- **Pilot targets:** API p95 ≤1.5 seconds; single-user forecast ≤2 seconds on the pilot dataset; quick-entry median ≤10 seconds and completion ≥80%; insight comprehension ≥70%; forecast comprehension ≥80%; learning completion ≥60%. These are proposed targets, not achieved results. Data completeness is measured, not presented as a prediction-quality claim.
- **Definition of Done:** Release evidence and limitations are recorded, and any actual deployment has separate plan scope and operator authorization.
- **Priority / status:** P0; `NOT_STARTED`.

### Future-priority backlog

These are not part of the six-week core path:

- **P1 — `FUT-01` Savings goals and contributions:** PRD FR-24; only after core stability.
- **P1 — `FUT-02` What-if purchase simulation:** PRD FR-25; only after core stability.
- **P2 — `FUT-03` Voice, OCR, or import:** PRD FR-26.
- **P2 — `FUT-04` Bank/e-wallet integration:** PRD FR-27; requires an official provider and separate consent/security review.

All future-priority backlog items are `NOT_STARTED`. Their inclusion records priority only and does not approve their implementation.

## 4. Progress tracker

Each task has a stable ID. Update its status, notes, dependencies, and verification only when repository work or test evidence changes.

| Task ID | Task | Priority | Status | Dependencies | Implementation notes | Verification result |
|---|---|---:|---|---|---|---|
| F1-01 | Establish Flutter project/platform scaffold | P0 | `COMPLETED` | None | Generic Flutter counter starter exists; this is scaffolding only, not a SAKUVA feature. | Inspected `pubspec.yaml`, `lib/main.dart`, `test/widget_test.dart`, and platform directories. Widget test not run. |
| F1-02 | Agree core data model, API contract, and synthetic fixtures | P0 | `COMPLETED` | None | Completed the approved Plan 004 Revision 0 scope. Added the OpenAPI contract and deterministic core fixtures; no application or database behavior was implemented. | Passed; exact commands and results are recorded in Section 6. |
| F1-03 | Initialize Supabase local config, migrations, core schema, and RLS | P0 | `COMPLETED` | F1-02 | Local and authorized remote Supabase schema are deployed through migrations 0001-0006. Seed data was not deployed. | Local reset passed; 50 pgTAP tests passed; public-schema lint passed; remote push and post-deployment catalog checks passed. |
| F1-04 | Establish FastAPI modular monolith, JWT verification, and request-scoped PostgREST client | P0 | `COMPLETED` | F1-02, F1-03 | Use verified caller `sub`; forward caller JWT so RLS applies. Plan 010 `PH-01D` & `PH-01E-01` standardized `ErrorEnvelope` (`401`, `403`, `404`, `409`, `422`), implemented `D-07` Option B (`GET /api/v1/me` returns HTTP `404` `PROFILE_NOT_FOUND` when no `public.profiles` row exists, distinct from `401 UNAUTHORIZED` and generic `404 NOT_FOUND`, without modifying `contracts/openapi.json` or DB schema), and retained strict Supabase host restriction (`D-08`). | OpenAPI/fixture JSON validation passed (exit `0`, unmodified); `pytest backend\tests -q` passed `17/17` tests (`1.09s`); post-edit local Uvicorn probe confirmed `/api/v1/me` → `401 UNAUTHORIZED` and `/api/v1/nonexistent-resource` → `404 NOT_FOUND`. Live JWKS deferred as `UNVERIFIED_LIVE_JWKS` (`D-06` not authorized). |
| F1-05 | Establish Next.js/TypeScript user and admin shells with Supabase SSR auth | P0 | `COMPLETED` | F1-02 | Isolated Next.js 16 app exists under `frontend/` (`web/` preserved). Plan 010 `PH-01C` & `PH-01E` aligned locked SAKUVA HEX tokens (`#143D35`, `#64D8A3`, `#F2B95E`, `#172B27`), added `app-shell.tsx` (authenticated, with Logout) and `auth-shell.tsx` (unauthenticated), made `(user)`/`admin` layouts fail closed with `force-dynamic`, narrowed Server Component cookie error handling, wired `/login?error=`, enforced `cache: "no-store"`, handled `404 PROFILE_NOT_FOUND` onboarding notice (`D-07` Option B), deferred Tailwind CSS v4 + shadcn/ui to `F2-01` (`D-04`), retained server-only `FASTAPI_BASE_URL` (`D-05`), and reconciled Plan 008 as `SUPERSEDED` by Plan 010 Rev 3 (`D-11`). | Authorized `npm ci` restored `365` packages with unchanged `package.json`/`package-lock.json` SHA-256 hashes (exit `0`). `npm test` (`24/24`, `786.878ms`), `npm run typecheck`, `npm run lint`, and `npm run build` (Next.js `16.4.6` Turbopack) all exited `0`. |
| F1-06 | Establish SAKUVA Flutter theme, navigation, and auth foundation | P0 | `COMPLETED` | F1-02 | Built on the root Flutter scaffold with Material 3 `SakuvaTheme`, `ChangeNotifier` `SessionController`, `go_router`, and `supabase_flutter`. Plan 010 `PH-01B` fixed the `/auth/loading` redirect exit, converted `SakuvaApp` to own/update/dispose `GoRouter`, added `/login`↔`/register` navigation and `/app` logout, retained strictly HTTPS-only `SupabaseConfig` (`D-03`), and reconciled Plan 009 approval/dependency records (`D-11`). | `dart.exe --suppress-analytics format --output=none --set-exit-if-changed lib test` passed (`21` files, `0` changes, `0.06s`); `flutter analyze` passed (`0` issues, `6.0s`); `flutter test` passed `33/33` tests (including live `GoRouter` widget transitions and synthetic SDK init). No Android device/emulator available; Windows blocked by Developer Mode symlink policy. |
| F2-01 | Implement profile/consent, periods, and category flows | P0 | `IN_PROGRESS` | F1-03, F1-04, F1-05, F1-06 | `PH-02A` (`P11-D02` OpenAPI sync, `M-01`/`M-04`) and `PH-02B` backend API (`GET/PUT /profile` upsert, `GET/POST /consents` + fail-closed `P11-D08` under-18 gate, `GET/POST/PUT/DELETE /periods` with service + `23P01` non-overlap, `GET/POST/PUT/DELETE /categories` with system protection & soft deactivation) completed; Next.js (`PH-02E`/`PH-02F`, including `D-04` Tailwind/shadcn) and Flutter (`PH-02G`) UI flows remain pending. Under-18 consent policy requires institutional/legal validation before any real-user pilot (`P11-D08`). | `P11-O02` public JWKS verified (`HTTP 200`, `ES256`/`EC`/`P-256`); `pytest backend\tests -q` passed `48/48` (`2.02s`, `0` warnings); local Uvicorn smoke probe passed (`4` routes → `401 UNAUTHORIZED`). |
| F2-02 | Implement income/expense tracking, quick input, and confirmed transaction memory | P0 | `IN_PROGRESS` | F2-01 | `PH-02C` backend API (`15` endpoints: `GET/POST/GET/PUT/DELETE /incomes`, `GET/POST/GET/PUT/DELETE /expenses` with Quick Add `QUICK_ADD` default, `description` ↔ DB `note` mapping, `DAILY_SUMMARY`/`NO_SPENDING` `409` conflict guards, and `GET/POST/PATCH/DELETE /transaction-templates` + `/suggestions` sorted by `use_count DESC, last_used_at DESC` with confirmed-only usage increments and normalized-name `409` dedup) completed; Next.js (`PH-02F`) and Flutter (`PH-02G`) UI flows remain pending. | `pytest backend\tests -q` passed `57/57` (`3.39s`, `0` warnings); OpenAPI `15`-op compatibility check passed (`67` total contract ops); `0` service-role refs; local Uvicorn smoke probe passed (`4` routes → `401 UNAUTHORIZED`). |
| F2-03 | Implement budgets, financial dashboard, and configured Safe-to-Spend | P0 | `IN_PROGRESS` | F2-01, F2-02 | `PH-02D` backend API (`GET/POST /budgets`, `PUT/DELETE /budgets/{id}`, single reusable `financial_aggregator.py`, `GET /dashboard/summary`, `/dashboard/categories`, `/dashboard/trends`) completed with approved `P11-D03` Option B (no flexible-budget schema yet; Safe-to-Spend explicitly unavailable) and zero division-by-zero unconfigured budget guards; Next.js (`PH-02E`/`PH-02F`) and Flutter (`PH-02G`) UI flows remain pending. | `pytest backend\tests -q` passed `69/69` (`4.64s`, `0` warnings) including `f1-02-core.json` User 1/User 2 cross-endpoint reconciliation; OpenAPI `39`-op compatibility passed; `0` service-role refs; local Uvicorn smoke probe passed (`5` routes → `401 UNAUTHORIZED`). |
| F3-01 | Implement daily check-in, daily summaries, and safe detail/summary transitions | P0 | `IN_PROGRESS` | F2-02 | Pulled into `PH-02` per approved `P11-D01` Option A (`F3-01` ID preserved; phase alignment synced at `PH-02H`). `M-03` DB hardening (`P11-D04` Option A) and `PH-02D` backend API (`GET/PUT /tracking/days/{date}`, `POST /tracking/days/{date}/summary` calling `transition_daily_tracking_status` and `create_daily_summary` RPCs under caller JWT) completed, preserving `UNKNOWN`/`INCOMPLETE` semantics, `note` separation, and anti-double-counting; Web (`PH-02F`) and Flutter (`PH-02G`) UI flows remain pending. | `test_tracking_daily_summary.py` (`3/3`, full 5×5 matrix + `M-03` conflict & concurrency tests) and `pytest backend\tests -q` (`69/69`, `4.64s`) passed; local `127.0.0.1` Uvicorn probe confirmed `401 UNAUTHORIZED`. |
| F3-02 | Implement behavior rules, insight details, and deterministic rule tests | P0 | `NOT_STARTED` | F2-03, F3-01 | Rules: over-budget, high spending pace, category spending spike; parameters remain configurable. | Not run; task not started. |
| F4-01 | Implement SMA-7, eligibility/data quality, trend, and forecast calculations | P0 | `NOT_STARTED` | F3-01, F3-02 | Use confirmed observations and documented window/baseline rules. | Not run; task not started. |
| F4-02 | Integrate forecast API and Android/web actual-versus-estimate views | P0 | `NOT_STARTED` | F1-05, F1-06, F4-01 | Include quality, date, algorithm version, and assumptions. | Not run; task not started. |
| F5-01 | Implement microlearning, quizzes, and contextual learning links | P0 | `NOT_STARTED` | F1-04, F1-05, F1-06, F3-02 | Use the PRD's basic content and 3–5 question quiz scope. | Not run; task not started. |
| F5-02 | Implement admin content, quiz, and allowed rule management with audit | P0 | `NOT_STARTED` | F1-04, F1-05, F3-02 | Enforce trusted admin role and parameter validation. | Not run; task not started. |
| F5-03 | Implement aggregate admin analytics and cross-platform integration tests | P0 | `NOT_STARTED` | F2-03, F4-02, F5-01, F5-02 | Do not expose personal transaction detail; apply documented cohort suppression. | Not run; task not started. |
| F6-01 | Complete security, regression, performance, device/responsive, and UAT checks | P0 | `NOT_STARTED` | F1-03 through F5-03 | Include RLS/JWT, user isolation, admin role/privacy, and deterministic calculation checks. | Not run; task not started. |
| F6-02 | Prepare approved APK/web release, backup/restore evidence, and demo materials | P0 | `NOT_STARTED` | F6-01 | Remote schema pushes and deployments require separate operator authorization. | Not run; task not started. |
| FUT-01 | Savings goals and contributions | P1 | `NOT_STARTED` | Core MVP stable; separate authorization | PRD FR-24. | Not run; future-priority work. |
| FUT-02 | What-if purchase simulation | P1 | `NOT_STARTED` | Core MVP stable; separate authorization | PRD FR-25. | Not run; future-priority work. |
| FUT-03 | Voice, OCR, or import | P2 | `NOT_STARTED` | Future scope decision and validation | PRD FR-26. | Not run; outside six-week MVP. |
| FUT-04 | Bank/e-wallet integration | P2 | `NOT_STARTED` | Official provider, consent/security review, separate authorization | PRD FR-27. | Not run; outside six-week MVP. |

## 5. Current development position

- **Current active phase:** PH-02 — Core financial management (`IN_PROGRESS`; `PH-01` `COMPLETED` and checkpointed at commit `72a85371776b2bd5aa55210ce303016f0c560772`).
- **Current active task:** Plan 011 Revision 2 — `PH-02A` / `CP-01`, `P11-O02`, `PH-02B`, `PH-02C`, and `PH-02D` / `CP-02` (Backend Complete) `COMPLETED`; awaiting owner instruction and `P11-O04` gate decision before starting `PH-02E` (Next.js styling foundation & generalized server-only API client).
- **Last completed task:** `PH-02D` & Checkpoint `CP-02` (`10` `F2-03`/`F3-01` backend endpoints for budgets, reusable `financial_aggregator.py`, dashboard `/summary`/`/categories`/`/trends`, and `M-03` daily tracking/summary + `69/69` pytest + `f1-02-core.json` reconciliation + OpenAPI `39`-op check + Uvicorn `401` smoke probe).
- **Pending tasks:** Implement `PH-02E` through `PH-02H` (Next.js styling & API client `PH-02E`/`CP-03`, Next.js User Portal UI `PH-02F`/`CP-04`, Flutter Android FastAPI client & core financial UI `PH-02G`/`CP-05`, and cross-stack verification & closeout `PH-02H` synchronizing `F3-01` in this roadmap per approved `P11-D01` Option A).
- **Documented PH-01 architecture/contract deviations & PH-02 status (approved under Plan 010 Revision 3 & Plan 011 Revision 2):**
  - *`D-04` / `P11-D06` (Temporary `ARCHITECTURE §1` deviation):* Tailwind CSS v4 + shadcn/ui approved for `PH-02E` (requires separate `P11-O04` dependency installation authorization).
  - *`D-05` (Approved `ARCHITECTURE §10` divergence):* `frontend/` retains server-only `FASTAPI_BASE_URL` (instead of `NEXT_PUBLIC_API_BASE_URL`).
  - *`D-06` / `P11-O02` (Resolved `2026-11-23`):* Public JWKS verified (`HTTP 200`, `1` `EC` `P-256` `ES256` signing key); `Settings.allowed_jwt_algorithms` updated from `("RS256",)` to `("ES256", "RS256")` with unit tests covering `ES256`, `alg`/`kty` mismatch, and `HS256` rejection.
  - *`D-07` Option B / `P11-D02` (Resolved in OpenAPI during `PH-02A`):* `contracts/openapi.json` now declares `404` on `GET /me` & `GET /profile`, explicit upsert semantics on `PUT /profile`, `409 Conflict` on periods/expenses/budgets/templates, typed `ExpenseCreated.category`, optional `id` on `ConfiguredBudgetStatus`, and hard-delete semantics on `DELETE /transaction-templates/{id}`. `P11-D03` Option B retains Safe-to-Spend as explicitly unavailable in initial `PH-02`.
  - *Local-only `PH-02` migrations:* `M-01` (`202611230001`), `M-03` (`202611230003`), and `M-04` (`202611230004`) are validated locally only (`127.0.0.1:55422`); remote Supabase `zustwhsvmpxkqkzwmhva` has not been pushed or modified.
  - *`D-02` (Local artifact disposition):* `.github/modernize/` and `batch-report.yaml` remain preserved untouched and untracked.
- **Deferred optional / pending operational gates (`NOT_AUTHORIZED`):** `D-01` secondary worktree (`INSPECTION_BLOCKED`), `P11-O04` Tailwind/shadcn install (`PH-02E`), `P11-O05` Flutter `package:http` add (`PH-02G`), `D-10` remote migration list (`REPORTED_UNVERIFIED`), and `P11-O07` final PH-02 Git checkpoint.
- **Current blockers (`PH-02+` product / legal decisions):** Under-18 consent policy requires institutional and legal validation prior to any real-user pilot (`P11-D08` condition); behavior-rule thresholds (`PH-03`), exact forecast data-quality mapping (`PH-04`), minimum Android OS, and release hosting/ownership remain open for later phases.
- **Immediate next action:** Await project owner instruction (and separate `P11-O04` authorization if installing Tailwind CSS v4 / shadcn/ui) before starting `PH-02E` (Next.js styling foundation & generalized server-only FastAPI client).

## 6. Testing and verification

### Baseline inspection (2026-11-11)

- Found `pubspec.yaml`, one Dart app file (`lib/main.dart`), and one template widget test (`test/widget_test.dart`).
- `lib/main.dart` is the default Flutter counter demo; the current test checks its counter. No SAKUVA financial/auth flows are evidenced by these files.
- The repository has no `supabase/` directory or discovered FastAPI project. The existing `web/` directory contains Flutter web scaffold assets; no Next.js project was found.
- No application test or build was run while establishing this documentation baseline.

### Test record

| Date | Command/check | Result | Notes |
|---|---|---|---|
| 2026-11-11 | Read-only inspection of `pubspec.yaml`, `lib/main.dart`, `test/widget_test.dart`, `web/`, and root project directories | Completed | Confirmed Flutter starter scaffold and absence of Supabase, FastAPI, and Next.js project structures. |
| 2026-11-11 | Roadmap structure/coverage check | Passed after correcting the check expressions | Confirmed six phases, required sections/status vocabulary, future-priority items, and valid reference paths. Initial ad hoc checks used mismatched/over-escaped priority-marker expressions and returned false negatives; corrected checks passed and found no roadmap content defect. |
| 2026-11-11 | `python -m json.tool contracts\openapi.json > $null` | Passed (exit code 0) | OpenAPI JSON syntax. |
| 2026-11-11 | `python -m json.tool contracts\fixtures\f1-02-core.json > $null` | Passed (exit code 0) | Fixture JSON syntax. |
| 2026-11-11 | `python -c "import json,pathlib; o=json.loads(pathlib.Path('contracts/openapi.json').read_text()); f=json.loads(pathlib.Path('contracts/fixtures/f1-02-core.json').read_text()); assert o['openapi']=='3.1.0' and sum(m.lower() in {'get','post','put','patch','delete'} for i in o['paths'].values() for m in i)==67 and len(f['forecasts'])==3 and len(f['scenarios'])==7; print('PASS: OpenAPI 3.1, 67 operations, 3 forecasts, 7 scenarios')"` | Passed | Confirmed OpenAPI version, 67 operations, 3 forecast fixtures, and 7 named scenarios. |
| 2026-11-11 | Full F1-02 integration validation: PowerShell inline Python validation suite piped to `python -` | Passed | Validated JSON/duplicate keys, OpenAPI 3.1 structure and local references, all 67 TDD route/method pairs, request/response schemas, pagination, security/RLS, Rupiah/date-time types, fixture references/ownership, and recomputed 3 forecasts across 7 scenarios. |
| 2026-11-11 | Application tests/build | Not run | Roadmap documentation task; no app behavior was changed. Existing template widget test remains unverified. |
| 2026-11-23 | `git check-ignore -v` on `supabase/.temp/start-secrets/.../docker.env`, `supabase/.branches/_current_branch`, `backend/.env`, `backend/.env.example`, `frontend/.env.example` | Passed (exit `0`) | Confirmed root `.gitignore` ignores Supabase runtime/secret temp files and `.env` while keeping `.env.example` trackable (`PH-01A`). |
| 2026-11-23 | `dart.exe --suppress-analytics format --output=none --set-exit-if-changed lib test` | Passed (exit `0`) | `21` files checked, `0` changes (`PH-01B`). |
| 2026-11-23 | `flutter analyze` | Passed (exit `0`) | `No issues found!` in `3.8s` (`PH-01B`). |
| 2026-11-23 | `flutter test` | Passed (exit `0`) | `33/33` tests passed, including live `GoRouter` transitions out of `/auth/loading`, logout redirect, stream-close fail-closed, `SakuvaApp` rebuild preservation, and synthetic SDK init (`PH-01B`). |
| 2026-11-23 | `node --test frontend/tests/{smoke,supabase-config,auth-actions,auth-guards,fastapi-client,cookie-store}.test.mjs` | Passed (exit `0`) | `19/19` pure Node `v24.20.0` unit tests passed (`PH-01C`). |
| 2026-11-23 | `npm --prefix frontend test`, `typecheck`, `lint`, `build` | Blocked (exit `1`) | `frontend/node_modules/` is absent on disk (`tsx`, `tsc`, `eslint`, `next` unavailable); `npm ci` not executed without operational authorization (`PH-01C`). |
| 2026-11-23 | `python -m json.tool contracts\openapi.json` & `contracts\fixtures\f1-02-core.json` | Passed (exit `0`) | Both contract JSON files valid and unmodified (`PH-01D`). |
| 2026-11-23 | `$env:PYTHONPATH="backend"; python -m pytest backend\tests -q` | Passed (exit `0`) | `16/16` backend tests passed in `1.28s`, covering JWT/JWKS, PostgREST isolation, `/api/v1/me`, production wiring, and `401`/`404`/`422` `ErrorEnvelope` (`PH-01D`). |
| 2026-11-23 | Local Uvicorn startup + unauthenticated `GET /api/v1/me` probe | Passed (exit `0`) | Returned HTTP `401` with exact `{"success":false,"message":"Unauthorized","error_code":"UNAUTHORIZED"}` (`PH-01D`). |
| 2026-11-23 | `Set-Location frontend; npm ci` (authorized lockfile-only restore) | Passed (exit `0`) | Restored `365` packages in `1m` (`npm 11.19.0`); pre- and post-execution SHA-256 hashes of `frontend/package.json` (`CB4F7D7F...`) and `frontend/package-lock.json` (`A31CBF4F...`) matched byte-for-byte (`PH-01E-02`). |
| 2026-11-23 | `Set-Location frontend; npm test` | Passed (exit `0`) | `24/24` tests passed in `786.878ms` across all 7 test files including `supabase-clients.test.mjs` and `404 PROFILE_NOT_FOUND` (`PH-01E-03`). |
| 2026-11-23 | `Set-Location frontend; npm run typecheck` | Passed (exit `0`) | `tsc --noEmit` completed with zero TypeScript errors (`PH-01E-03`). |
| 2026-11-23 | `Set-Location frontend; npm run lint` | Passed (exit `0`) | `eslint .` completed with zero lint errors (`PH-01E-03`). |
| 2026-11-23 | `Set-Location frontend; npm run build` | Passed (exit `0`) | `next build` (Next.js `16.4.6` Turbopack) compiled in `3.3s`; dynamic SSR routes `ƒ /`, `ƒ /admin`, `ƒ /login`, `ƒ Proxy`, static `○ /_not-found` (`PH-01E-03`). |
| 2026-11-23 | `dart.exe --suppress-analytics format --output=none --set-exit-if-changed lib test`, `flutter analyze`, `flutter test` | Passed (exit `0`) | Post-closeout regression check: `21` files formatted (`0` changed, `0.06s`), `flutter analyze` `No issues found!` (`6.0s`), `flutter test` `33/33` passed (`PH-01E-04`). |
| 2026-11-23 | `$env:PYTHONPATH="backend"; python -m pytest backend\tests -q` | Passed (exit `0`) | `17/17` backend tests passed in `1.09s`, covering `401 UNAUTHORIZED`, `404 PROFILE_NOT_FOUND`, `404 NOT_FOUND`, `422 VALIDATION_ERROR`, JWT/JWKS, PostgREST isolation, and production wiring (`PH-01E-04`). |
| 2026-11-23 | Post-edit local Uvicorn (`127.0.0.1:8012`) runtime probe | Passed (exit `0`) | Verified `/api/v1/me` → HTTP `401` (`UNAUTHORIZED`) and `/api/v1/nonexistent-resource` → HTTP `404` (`NOT_FOUND`) in `ErrorEnvelope` format (`PH-01E-04`). |
| 2026-11-23 | `python -m json.tool` (`contracts/`), `git check-ignore -v`, `git diff --check` | Passed (exit `0`) | Both contract JSON files valid and unmodified; secret/temp paths ignored and `.env.example` trackable; `0` staged files (`PH-01E-04`). |
| 2026-11-23 | `P11-O01` Pre-PH-02 Git Checkpoint (`feature/f1-03-database-foundation`) | Passed (exit `0`) | Explicit 114-file manifest committed at `72a85371776b2bd5aa55210ce303016f0c560772` (`chore: checkpoint completed PH-01 baseline`); excluded `batch-report.yaml`, `plans/002`, and `plans/011`; zero `git push`. |
| 2026-11-23 | `python -m json.tool contracts\openapi.json` & `f1-02-core.json` + OpenAPI `3.1.0` structural/`$ref` check | Passed (exit `0`) | Verified `67` operations, all `$ref` pointers valid, `P11-D02` additive sync complete, and `P11-D03` Option B preserved (`PH-02A`). |
| 2026-11-23 | `$env:PYTHONPATH="backend"; python -m pytest backend\tests -q` | Passed (exit `0`) | `35/35` backend tests passed in `2.63s`, covering `PostgRESTClient` CRUD/RPC/token isolation, SQLSTATE & migration error mapping, `PaginationParams`/`ListEnvelope`, and opt-in explicit-allowlist CORS (`PH-02A`). |
| 2026-11-23 | `supabase db reset` (local `127.0.0.1:55422` only; `P11-O03`/`P11-O06`) | Passed (exit `0`) | Replayed all 9 migrations (`202611190001`–`0006` + `M-01`, `M-03`, `M-04`) + `seed.sql` cleanly; zero remote DB access (`CP-01`). |
| 2026-11-23 | `supabase test db` (local `127.0.0.1:55422` only; `P11-O06`) | Passed (exit `0`) | `Files=3, Tests=70, Result: PASS` (`database_foundation_test.sql` 33 + `database_foundation_behavior_test.sql` 17 + `ph02_migrations_test.sql` 20) (`CP-01`). |
| 2026-11-23 | `supabase db lint --schema public` (local `127.0.0.1:55422` only; `P11-O06`) | Passed (exit `0`) | `No schema errors found` (`results: []`) (`CP-01`). |
| 2026-11-23 | Local dual-connection concurrency verification (`M-01` & `M-03`, `supabase_db_sakuva`) | Passed (exit `0`) | `M-01` concurrent overlapping periods rejected with `financial_periods_no_overlap` (`23P01`); `M-03` concurrent `create_daily_summary` vs expense insert serialized with `daily_summary_and_detail_conflict` and `1|0` final counts (zero double counting); clean post-test local `supabase db reset` exited `0` (`CP-01`). |
| 2026-11-23 | `P11-O02` read-only HTTP GET to `https://zustwhsvmpxkqkzwmhva.supabase.co/auth/v1/.well-known/jwks.json` | Passed (exit `0`) | Returned `HTTP 200`, `application/json`, `top_level_keys: ["keys"]`, `key_count: 1`, `{kty: "EC", alg: "ES256", crv: "P-256", use: "sig", has_kid: true}`. Aligned `Settings.allowed_jwt_algorithms` to `("ES256", "RS256")` (`P11-O02`). |
| 2026-11-23 | `$env:PYTHONPATH="backend"; python -m pytest backend\tests -q` | Passed (exit `0`) | `48/48` backend tests passed in `2.02s` (`0` warnings), covering `ES256` JWKS verification, `GET/PUT /profile` upsert, `GET/POST /consents` + fail-closed `P11-D08` under-18 gate, `GET/POST/PUT/DELETE /periods` (including concurrent `23P01` overlap conflict), `GET/POST/PUT/DELETE /categories` (system protection & soft deactivation), and User A/B/Admin isolation (`PH-02B`). |
| 2026-11-23 | Local Uvicorn (`127.0.0.1:8013`) unauthenticated smoke probe on `/api/v1/{profile,consents,periods,categories}` | Passed (exit `0`) | Verified all `4` new route families return HTTP `401` with exact `ErrorEnvelope` (`UNAUTHORIZED`) (`PH-02B`). |
| 2026-11-23 | `$env:PYTHONPATH="backend"; python -m pytest backend\tests -q` | Passed (exit `0`) | `57/57` backend tests passed in `3.39s` (`0` warnings), covering all `15` `PH-02C` (`F2-02`) endpoints (`incomes`, `expenses`, Quick Add `description` ↔ `note` mapping, confirmed-only `transaction-templates` + `/suggestions`, `DAILY_SUMMARY`/`NO_SPENDING` `409` conflict guards, normalized-name `409` dedup, JWT forwarding, and User A/B/Admin isolation) plus all prior `PH-01`/`PH-02A`/`PH-02B` suites (`PH-02C`). |
| 2026-11-23 | OpenAPI `3.1.0` & fixture validation + `PH-02C` `15`-op compatibility + `backend/app` service-role audit | Passed (exit `0`) | `OPENAPI_PH02C_CHECK=PASS ops=15 contract_ops=67 fixture_scenarios=7`; `SERVICE_ROLE_REFS=0` (`PH-02C`). |
| 2026-11-23 | Local Uvicorn (`127.0.0.1:8014`) unauthenticated smoke probe on `/api/v1/{incomes,expenses,transaction-templates,transaction-templates/suggestions}` | Passed (exit `0`) | Verified all `4` route families return HTTP `401` with exact `ErrorEnvelope` (`UNAUTHORIZED`) (`PH-02C`). |
| 2026-11-23 | `$env:PYTHONPATH="backend"; python -m pytest backend\tests\unit\test_financial_aggregator.py backend\tests\integration\{test_budgets,test_tracking_daily_summary,test_dashboard,test_fixture_reconciliation}.py -v` & full `pytest backend\tests -q` | Passed (exit `0`) | Focused `12/12` (`2.12s`) and full `69/69` (`4.64s`, `0` warnings) passed, covering budgets CRUD/utilization, single reusable `financial_aggregator.py`, `f1-02-core.json` User 1/User 2 reconciliation, full 5×5 daily tracking transition matrix + `M-03` conflict/concurrency checks, caller JWT forwarding, and User A/B/Admin isolation (`PH-02D` / `CP-02`). |
| 2026-11-23 | OpenAPI `3.1.0` & fixture validation + `PH-02D` `10`-op / `39`-op live compatibility + `backend/app` service-role audit | Passed (exit `0`) | `OPENAPI_PH02D_CHECK=PASS ph02d_ops=10 live_total_ops=39 contract_ops=67 fixture_scenarios=7`; zero PH-03/PH-04/PH-05 route creep; `SERVICE_ROLE_REFS=0` (`PH-02D` / `CP-02`). |
| 2026-11-23 | Local Uvicorn (`127.0.0.1:8015`) unauthenticated smoke probe on `/api/v1/{budgets,dashboard/summary,dashboard/categories,dashboard/trends,tracking/days/2026-11-04}` | Passed (exit `0`) | Verified all `5` new route families return HTTP `401` with exact `ErrorEnvelope` (`UNAUTHORIZED`) (`PH-02D` / `CP-02`). |

**Failed / blocked tests:** None (all mandatory `PH-01`, `PH-02A`/`CP-01`, `P11-O02`, and `PH-02B` verification commands exited `0`).\
**Outstanding verification (deferred optional / environment limits):** Optional `D-10` remote migration list (`REPORTED_UNVERIFIED`), optional `D-01` secondary worktree check (`INSPECTION_BLOCKED`), Windows Flutter startup (blocked by local Developer Mode symlink policy), and physical Android device/emulator testing when available.

## 7. Maintenance and change history

### Maintenance rules

1. Read this roadmap and current authoritative project documents before starting implementation work.
2. Verify repository state and existing changes; continue from recorded progress rather than repeating completed work.
3. Use only the four defined statuses. Change status only when work actually starts, is blocked, or meets verified completion criteria.
4. For every status change, update the task's notes and verification result with the actual files, command/check, outcome, and any remaining limitation.
5. Keep the current position, blockers, immediate next action, and phase status synchronized with the task tracker.
6. Append a concise, dated history entry when tasks complete, phases change, blockers resolve, or important implementation decisions are made.
7. Keep this roadmap as a tracker, not a substitute for updates to requirements or technical design. Resolve conflicts through the existing SAKUVA governance process.
8. Never record secrets or personal financial data.

### Change history

| Date | Change |
|---|---|
| 2026-11-11 | Created initial roadmap from PRD v1.2, TDD v1.2, architecture baseline, and read-only repository inspection. PH-01 is in progress based on the existing Flutter scaffold; no SAKUVA-specific feature completion or unrun test was assumed. |
| 2026-11-11 | Closed F1-02 as `COMPLETED` after the approved contract and fixture artifacts passed the recorded validations and were integrated/staged on `master`. PH-01 remains `IN_PROGRESS`; F1-03 is next. No application tests, commit, merge, or push were performed. |
| 2026-11-19 | Closed F1-03 as `COMPLETED` for the approved local scope after installing Supabase CLI 3.2.0, starting Docker/Supabase locally, replaying migrations 0001-0006 with seed data, passing 50 pgTAP tests, and passing public-schema lint. Linked project `zustwhsvmpxkqkzwmhva` was verified read-only; remote history is empty and no push/deployment was performed. |
| 2026-11-19 | Deployed migrations 0001-0006 to the explicitly authorized SAKUVA remote project `zustwhsvmpxkqkzwmhva` with `supabase db push`; no seed data, roles, reset, Git commit, or Git push was performed. Post-deployment history and catalog checks passed for tables, functions, triggers, RLS policies, and privileges. |
| 2026-11-23 | Executed unconditional scope of approved Plan 010 Revision 3 (`PH-01A`–`PH-01D` and partial `PH-01E`): hardened root `.gitignore` (`supabase/.temp/`, `supabase/.branches/`, `.env`, Python caches), stabilized Flutter `F1-06` (`33/33` tests + `flutter analyze` clean), stabilized Next.js `F1-05` (`19/19` pure Node 24 tests; `npm test`/`typecheck`/`lint`/`build` blocked by missing `frontend/node_modules/`), and standardized FastAPI `ErrorEnvelope` (`16/16` tests + Uvicorn `401` probe). No dependency installs, migrations, remote Supabase calls, or Git writes were performed; `PH-01` remains `IN_PROGRESS` pending owner decisions `D-02`–`D-12` and `npm ci` authorization. |
| 2026-11-23 | Closed `F1-05`, `PH-01`, and Plan 010 Revision 3 as `COMPLETED` under owner's Final Stabilization & Closeout Authorization (`D-02`–`D-05`, `D-07` Option B, `D-08`, `D-11` approved; `npm ci`-only restoration authorized; `D-01`, `D-06`, `D-09`, `D-10`, `D-12` deferred). Implemented `D-07` Option B (`404 PROFILE_NOT_FOUND`), restored `frontend/node_modules` via `npm ci` (`365` packages, unchanged lockfile hashes), passed all mandatory frontend (`24/24` tests, `typecheck`, `lint`, `next build`), backend (`17/17` pytest + Uvicorn `401`/`404` probe), Flutter (`33/33` tests + `flutter analyze` + `dart format`), contract, and `.gitignore` checks, reconciled Plans `005*`/`008`/`009`/`010`, and queued `D-04`/`D-07` items to `F2-01`. Zero Git writes performed. |
| 2026-11-23 | Executed authorized `P11-O01` PH-01 baseline Git checkpoint (`72a8537`, 114 files, zero push). Recorded explicit project owner approval of Plan 011 Revision 2 (`PH-02A`–`PH-02H`, subject to operational gates `P11-O02`–`P11-O07`). Completed authorized `PH-02A` backend gateway (`errors.py`, `pagination.py`, `PostgRESTClient` write/RPC, opt-in explicit-allowlist CORS) and `P11-D02` additive OpenAPI sync (`35/35` pytest + OpenAPI structural check passed); `M-01`/`M-03`/`M-04` migrations and local Supabase validation deferred pending `P11-O03` & `P11-O06`. |
| 2026-11-23 | Executed authorized `P11-O03` & `P11-O06`: created forward-only migrations `M-01` (`202611230001`), `M-03` (`202611230003`), `M-04` (`202611230004`), and `ph02_migrations_test.sql` (`20` pgTAP assertions); verified conclusively against local Supabase (`127.0.0.1:55422` only; zero remote access) with `supabase db reset` (`exit 0`), `70/70` pgTAP tests (`exit 0`), `supabase db lint --schema public` (`0` errors, `exit 0`), and dual-connection `M-01`/`M-03` concurrency tests (`exit 0`). Marked `PH-02A` and Checkpoint `CP-01` `COMPLETED`. |
| 2026-11-23 | Executed authorized `P11-O02` (read-only public JWKS GET returned `HTTP 200` with `1` `EC`/`P-256`/`ES256` key; aligned `Settings.allowed_jwt_algorithms` to `("ES256", "RS256")` with `ES256`, mismatch, and `HS256` rejection tests) and completed `PH-02B` (`13` `F2-01` backend endpoints for profile upsert, consents + fail-closed `P11-D08` under-18 gate, non-overlapping financial periods, and system-protected/soft-deactivating categories). Verified `48/48` pytest (`2.02s`, `0` warnings) and local Uvicorn `401` smoke probe. Marked `F2-01` `IN_PROGRESS` (backend done; Web/Flutter UIs pending) and stopped before `PH-02C`. |
| 2026-11-23 | Completed `PH-02C` (`15` `F2-02` backend endpoints for incomes, expenses, Quick Add with `QUICK_ADD` default and `description` ↔ `note` mapping, and confirmed-only transaction templates + `/suggestions` sorted by `use_count DESC, last_used_at DESC`). Enforced strict integer Rupiah, active typed categories, owned period bounds, confirmed-only template usage increments, normalized-name `409` deduplication, `DAILY_SUMMARY`/`NO_SPENDING` `409` conflict guards, and caller-scoped JWT/RLS isolation. Verified `57/57` pytest (`3.39s`, `0` warnings), OpenAPI `15`-op compatibility (`67` total contract ops), `0` service-role references, and local Uvicorn `401` smoke probe. Marked `F2-02` `IN_PROGRESS` (backend done; Web/Flutter UIs pending) and stopped before `PH-02D`. |
| 2026-11-23 | Completed `PH-02D` & Checkpoint `CP-02` (Backend Complete): implemented all `10` `F2-03`/`F3-01` backend endpoints (`GET/POST /budgets`, `PUT/DELETE /budgets/{id}`, single reusable `financial_aggregator.py`, `GET /dashboard/summary`, `/dashboard/categories`, `/dashboard/trends`, `GET/PUT /tracking/days/{date}`, `POST /tracking/days/{date}/summary`), reconciled deterministically against `f1-02-core.json` (User 1 & User 2), preserved `P11-D03` Option B and `M-03` daily tracking invariants, and verified `69/69` pytest (`4.64s`, `0` warnings), OpenAPI `39`-op live compatibility (`67` total contract ops), `0` service-role references, and local `127.0.0.1` Uvicorn `401` smoke probe. Marked `F2-03` and `F3-01` `IN_PROGRESS` (backend done; Web/Flutter UIs pending) and stopped before `PH-02E`. |
