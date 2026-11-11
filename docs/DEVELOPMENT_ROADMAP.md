# SAKUVA Development Roadmap

**Purpose:** Single source for current development phase, task progress, verification evidence, blockers, and next actions.\
**Product requirements:** [PRD](PRD.md)\
**Technical design and sequencing:** [TDD](TDD.md) and [Architecture & Tech Stack](ARCHITECTURE_TECH_STACK_SAKUVA_v1.2.md)\
**Last verified:** 2026-11-11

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
- **Status:** `IN_PROGRESS` — a Flutter project scaffold exists; SAKUVA-specific app, backend, database, and Next.js foundations remain incomplete.

### PH-02 — Core financial management

- **Objective:** Deliver the primary user flows for setting up a period and tracking allowance money.
- **Features/modules:** Minimum profile/consent, periods, categories, income and expenses, quick input, transaction memory, budgets, dashboard, and conditional Safe-to-Spend.
- **Implementation tasks:** `F2-01` through `F2-03`.
- **Dependencies:** PH-01 authentication, schema, and API contracts.
- **Deliverables:** Core financial management available through Android and the web user portal.
- **Acceptance criteria:** Users can create and manage periods, income, expenses, and budgets; transaction templates are confirmed before saving; balances and budget totals are consistent.
- **Definition of Done:** Core flows, input validation, user ownership, and cross-client consistency have relevant passing tests.
- **Priority / status:** P0; `NOT_STARTED`.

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
| F1-03 | Initialize Supabase local config, migrations, core schema, and RLS | P0 | `NOT_STARTED` | F1-02 | Supabase CLI is the only schema migration workflow. | Not run; task not started. |
| F1-04 | Establish FastAPI modular monolith, JWT verification, and request-scoped PostgREST client | P0 | `NOT_STARTED` | F1-02, F1-03 | Use verified caller `sub`; forward caller JWT so RLS applies. | Not run; task not started. |
| F1-05 | Establish Next.js/TypeScript user and admin shells with Supabase SSR auth | P0 | `NOT_STARTED` | F1-02 | The existing `web/` directory is Flutter web scaffolding, not evidence of a Next.js app. | Not run; task not started. |
| F1-06 | Establish SAKUVA Flutter theme, navigation, and auth foundation | P0 | `NOT_STARTED` | F1-02 | Build on the existing Flutter scaffold; follow documented theme tokens and `supabase_flutter` auth. | Not run; task not started. |
| F2-01 | Implement profile/consent, periods, and category flows | P0 | `NOT_STARTED` | F1-03, F1-04, F1-05, F1-06 | Include consent considerations for under-18 users. | Not run; task not started. |
| F2-02 | Implement income/expense tracking, quick input, and confirmed transaction memory | P0 | `NOT_STARTED` | F2-01 | A template remains a suggestion until the user explicitly saves it. | Not run; task not started. |
| F2-03 | Implement budgets, financial dashboard, and configured Safe-to-Spend | P0 | `NOT_STARTED` | F2-01, F2-02 | Guard absent/zero budgets; Safe-to-Spend requires a configured flexible budget. | Not run; task not started. |
| F3-01 | Implement daily check-in, daily summaries, and safe detail/summary transitions | P0 | `NOT_STARTED` | F2-02 | Preserve UNKNOWN/INCOMPLETE semantics and prevent double counting. | Not run; task not started. |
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

- **Current active phase:** PH-01 — Foundation and contracts (`IN_PROGRESS`).
- **Current active task:** None is evidenced as currently being implemented. F1-02 is completed; F1-03 is next and has not started.
- **Last completed task:** F1-02 — core data model, API contract, and synthetic fixtures. This completes the contract/fixture task only; PH-01 foundations remain incomplete.
- **Pending tasks:** F1-03 through F1-06; all later P0 tasks are pending.
- **Current blockers:** No blocker remains for F1-02. Decisions needing resolution before affected work/pilot include behavior-rule thresholds and minimum-history details, exact forecast data-quality level mapping, under-18 consent process, minimum Android OS, and release hosting/ownership.
- **Immediate next action:** Initialize local Supabase configuration, migrations, core schema, and RLS (F1-03), using the completed F1-02 contract as an input.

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

**Failed tests:** None recorded; no application tests were run.\
**Outstanding verification:** Run the Flutter test/analyze/build checks when relevant SAKUVA client implementation begins; add backend, RLS, web, and integration checks as their projects are established.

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
