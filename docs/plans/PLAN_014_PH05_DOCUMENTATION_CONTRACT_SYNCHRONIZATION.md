# PLAN-014 — PH-05 Documentation & Contract Synchronization Plan

## 1. Document Control

| Field | Value |
|---|---|
| **Plan ID** | `PLAN-014` |
| **Title** | PH-05 Documentation & Contract Synchronization Plan |
| **Revision** | `Rev 1 (Final)` — Final Revision completing `3.1`–`3.7` / `R1`–`R4` governance, migration-order, remote-verification, and analytics-gate alignment; no further documentation revision cycle |
| **Status** | `DRAFT_FOR_PROJECT_OWNER_REVIEW` |
| **Created Date** | `2026-12-01` |
| **Target File** | `docs/plans/PLAN_014_PH05_DOCUMENTATION_CONTRACT_SYNCHRONIZATION.md` |
| **Repository** | `D:\Flutter\sakuva` |
| **Observed Branch** | `feature/f1-03-database-foundation` |
| **Observed `HEAD`** | `320dcd0ecdaa7bc4d45da085281d071e7a1cdea1` |
| **Staged Files Observed** | `0` |
| **Pre-Task Non-Env Working-Tree Entries Observed** | `95` (`26` modified, `69` untracked, `0` deleted; `1` `.env*` entry excluded without inspection — reflects the prior `93` baseline plus untracked `docs/proposals/PH-05_PRODUCT_SCOPE_CHANGE_PROPOSAL.md` and pre-existing untracked `plans/PH-05_PRODUCT_SCOPE_CHANGE_PROPOSAL.md`) |
| **Authorization Boundary** | Read-only inspection + creation of this single new planning document only. **No existing project files, documentation, contracts, database migrations, application code, tests, dependencies, or Git state were modified.** |

### Source Documents & Artifacts Inspected (Read-Only)
- [docs/proposals/PH-05_PRODUCT_SCOPE_CHANGE_PROPOSAL.md](../proposals/PH-05_PRODUCT_SCOPE_CHANGE_PROPOSAL.md) (`PROP-PH05-01`, Rev 1, `2026-12-01` — conditionally accepted by Project Owner)
- [docs/DEVELOPMENT_ROADMAP.md](../DEVELOPMENT_ROADMAP.md) (`Last verified: 2026-12-01`)
- [docs/BRD.md](../BRD.md) (`v1.1`, `2026-11-07`), [docs/PRD.md](../PRD.md) (`v1.2`, `2026-11-10`), [docs/TDD.md](../TDD.md) (`v1.2`, `2026-11-10`), [docs/ARCHITECTURE_TECH_STACK_SAKUVA_v1.2.md](../ARCHITECTURE_TECH_STACK_SAKUVA_v1.2.md) (`v1.2`, `2026-11-10`)
- [contracts/openapi.json](../../contracts/openapi.json) (`OpenAPI 3.1.0`, `67` operations) and [contracts/fixtures/f1-02-core.json](../../contracts/fixtures/f1-02-core.json)
- `supabase/migrations/202611190001`–`202611190005` & `202611290001` (`M-05`), [supabase/seed.sql](../../supabase/seed.sql), [supabase/tests/database_foundation_test.sql](../../supabase/tests/database_foundation_test.sql), [supabase/tests/database_foundation_behavior_test.sql](../../supabase/tests/database_foundation_behavior_test.sql)
- [backend/app/services/behavior_engine.py](../../backend/app/services/behavior_engine.py), [backend/app/services/behavior.py](../../backend/app/services/behavior.py), [backend/app/schemas/behavior.py](../../backend/app/schemas/behavior.py), [backend/app/core/errors.py](../../backend/app/core/errors.py), [backend/tests/unit/test_error_mapping.py](../../backend/tests/unit/test_error_mapping.py)
- [frontend/app/admin/layout.tsx](../../frontend/app/admin/layout.tsx), [frontend/app/admin/page.tsx](../../frontend/app/admin/page.tsx), [lib/app/router.dart](../../lib/app/router.dart)
- *(Sensitive environment files such as `.env.local` were strictly excluded and never read, parsed, hashed, or processed.)*

---

## 2. Executive Summary

- **Why Coordinated Synchronization Is Required:** Following Project Owner conditional acceptance of [PH-05_PRODUCT_SCOPE_CHANGE_PROPOSAL.md](../proposals/PH-05_PRODUCT_SCOPE_CHANGE_PROPOSAL.md), SAKUVA’s authoritative baseline artifacts (`BRD v1.1`, `PRD v1.2`, `TDD v1.2`, `contracts/openapi.json`, `docs/DEVELOPMENT_ROADMAP.md`) still specify the original quiz-centric PH-05 scope (`FR-19`, `4` quiz endpoints, `LessonDetail.quiz_questions`, `7` quiz schemas, and quiz authoring/analytics), while PostgreSQL objects created during `F1-03` (`202611190001`–`0006`) exist locally and carry `Remote Deployment Status = REPORTED_DEPLOYED` on remote Supabase (`zustwhsvmpxkqkzwmhva`) per historical `F1-03` records, with `Remote Verification Status = UNVERIFIED` (`NOT INSPECTED`; §3.1). Implementing PH-05 without synchronizing documents and contracts first would cause contract drift, inconsistent endpoint names, weak privacy guarantees, and unsafe database changes.
- **Accepted Product Direction:**
  1. PH-05 is repositioned as **Financial Capability & Decision Support**.
  2. **Quiz features are eliminated** from the intended PH-05 product scope (not optional, secondary, deferred, or rebranded).
  3. Practical microlearning, contextual financial guidance, financial insights, and actionable decision support remain relevant.
  4. Admin functionality focuses on contextual content management, validated rule configuration, immutable auditability, and privacy-safe aggregate analytics.
  5. **PH-04 validation closeout remains the next priority** before PH-05 implementation begins (without restarting PH-04 implementation).
- **Six Binding Conditional-Acceptance Controls (`C-01`–`C-06`):** This plan translates all six mandatory Project Owner conditions into verifiable planning gates: remote data/dependency hard gate before any quiz DB removal (`C-01`), anti-differencing aggregate privacy controls beyond `n >= 5` (`C-02`), PH-03-aligned numeric bounds & concurrency-safe behavior-rule versioning (`C-03`), canonical `GET /api/v1/learning/contextual` contract (`C-04`), strict `read`/`completed` progress semantics excluding unmeasured `"applied"` claims (`C-05`), and correction of the misreferenced `P5-D09` pointer in Proposal §10.7 L308 (`C-06`).
- **Governance Rule:** Recommendations from the proposal are **not** pre-approved decisions. All nine decisions (`P5-D01` through `P5-D09`) remain `PENDING_PROJECT_OWNER_DECISION` until explicitly approved. Documentation & contract synchronization (`Wave 0`) must precede any PH-05 implementation plan (`Plan 015+`), and PH-05 implementation remains gated behind explicit PH-04 Gate 0 disposition and separate implementation authorization.

---

## 3. Current-State Baseline

| Layer / Artifact | Verified Implementation State | Contract / Documentation-Only References | Unimplemented / Unverified Items | Unknowns Requiring Later Verification |
|---|---|---|---|---|
| **Roadmap & PH-04 Status** (`docs/DEVELOPMENT_ROADMAP.md`, `2026-12-01`) | `PH-01`–`PH-03` `COMPLETED` (with documented limitations; `PH-03` `A06-01` `DEFERRED`); `PH-04` `COMPLETE WITH LIMITATIONS` (Stage 1 `ACCEPTED`, Stage 2 `ACCEPTED WITH RESERVATION`, Stage 3 `ACCEPTED WITH RESERVATIONS`). | `PH-05` (`F5-01`, `F5-02`, `F5-03`) & `PH-06` listed as `NOT_STARTED` with original quiz wording (`L14`, `L97`, `L147`–`L148`). | PH-04 Stage 2 manual/live-stack browser verification (`OUTSTANDING`), PH-04 Stage 3 physical-device UAT (`NOT EXECUTED`), remote/production verification (`NOT PERFORMED`). | Exact Project Owner timing/waiver decision for closing PH-04 Gate 0 (`P5-D09`). |
| **BRD / PRD / TDD / Architecture** | Authoritative markdown baselines exist (`BRD v1.1` `2026-11-07`, `PRD v1.2` `2026-11-10`, `TDD v1.2` `2026-11-10`, `Architecture v1.2` `2026-11-10`). | Quizzes mandated in `BRD BR-10`/`BR-11`, `PRD FR-19`/`FR-21`/`§7`/`§8`/`§10.1`/`§11`, `TDD §2`/`§4`/`§5`/`§9`/`§13`. Contextual mapping mentioned in `PRD FR-20`/`§7` without schema detail. | None of the proposed PH-05 doc revisions have been applied. | Whether `BRD` is revised in Wave 0 (`P5-D08`). |
| **OpenAPI & Fixtures** (`contracts/openapi.json`, `f1-02-core.json`) | `46/67` operations live in FastAPI (`PH-01`–`PH-04`). `f1-02-core.json` frozen with `0` quiz/learning records. | `21/67` unimplemented PH-05 ops: `5` Learning + `16` Admin, including `4` quiz ops (`POST /learning/lessons/{id}/quiz/submit`, `POST /admin/learning/lessons/{id}/quiz/questions`, `PUT/DELETE /admin/learning/quiz/questions/{id}`), `LessonDetail.quiz_questions`, and `7` quiz schemas (`+ 2` envelopes). `AdminAggregate` enforces `cohort_size.minimum: 5`. | Zero live PH-05 endpoints; no `GET /learning/contextual` or `GET /admin/behavior-rules` list op in OpenAPI yet. | Final OpenAPI op count & schema shapes pending `P5-D02`, `P5-D03`, `P5-D05`, `P5-D06`. |
| **Database (`supabase/`)** | **Implemented locally (`202611190001`–`0006`):** `learning_modules`, `lessons`, `learning_progress`, `quiz_questions`, `quiz_attempts`, `quiz_questions_public` view, `submit_quiz_lesson(uuid, jsonb)`, `quiz_questions_admin_audit`, RLS policies, and grants. **Local-only (`M-05` `202611290001`; `Remote Deployment Status = NOT_DEPLOYED`):** `behavior_rules` seeded (`3` rules, `version` column is `TEXT not null` = `'1'`). `seed.sql` has `3` quiz rows; pgTAP has `11` quiz assertions (`7` structural + `4` behavioral). | `ARCHITECTURE §6` & `TDD §4.6` describe `SECURITY DEFINER` admin aggregate RPCs (`n >= 5`). | **Zero** contextual mapping columns/tables (`rule_key`/`action_target`) exist in DB; **zero** admin aggregate SQL RPC functions exist in `supabase/migrations/`; `behavior_rules` has no concurrency-safe update RPC or `updated_at`. | **Remote Deployment Status vs. Remote Verification Status (`zustwhsvmpxkqkzwmhva`, §3.1):** `202611190001`–`0006` carry `Remote Deployment Status = REPORTED_DEPLOYED` (historical `F1-03` records); `M-01`/`M-03`/`M-04`/`M-05` carry `Remote Deployment Status = NOT_DEPLOYED` (local-only). **`Remote Verification Status = UNVERIFIED` (`NOT INSPECTED`; `D-10` `REPORTED_UNVERIFIED`)** across all remote objects — live row counts in `quiz_questions`/`quiz_attempts`, dependent views/FKs/policies/grants/triggers, and live migration synchronization have **not** been inspected. Plan 014 makes no claim that remote quiz tables have zero rows or no dependencies. Mandatory `C-01` hard gate applies. |
| **Backend (`backend/app/`)** | `behavior_engine.py` enforces verified PH-03 rules & invariants; `schemas/behavior.py` parses `TEXT`/`int` `version` via `parse_rule_version`; `core/errors.py` L124, L126, L130 + `test_error_mapping.py` L38, L41, L46 map `3` quiz exception strings (+ reusable L125 `"lesson unavailable"`). | `TDD §2.2`/`§3.1` reference `education` and `admin_analytics` modules. | Zero `education`, `learning`, or `admin` routers/services/repositories implemented. | Approved numeric bounds for `behavior_rules` beyond engine math guards (`P5-D06`). |
| **Web & Admin (`frontend/`)** | `frontend/app/admin/layout.tsx` enforces fail-closed `requireAdmin()` (`app_metadata.role === 'admin'`, `force-dynamic`, `<AppShell role="admin">`). `frontend/app/admin/page.tsx` is an 8-line placeholder. | `TDD §9.2` references user learning center & admin CMS/quiz/rules/analytics/audit. | Zero learning, guidance, quiz, or functional admin routes/components/clients implemented. | Minimum MVP admin nav/preview scope (deferred from misreferenced `P5-D09` per `C-06`). |
| **Flutter Android (`lib/`, `test/`)** | `5` bottom navigation tabs (`Dashboard`, `Transaksi`, `Anggaran`, `Tracking`, `Pengaturan`) in `lib/app/router.dart`; `/app/insights` & `/app/forecast` inside `ShellRoute` via Dashboard CTAs; `218/218` passing tests. | `TDD §9.1` references a Learning screen. | Zero learning, guidance, or quiz files exist in `lib/` or `test/`. | Final Flutter navigation entry decision (`P5-D07`). |

### 3.1 Remote Deployment Status vs. Remote Verification Status Taxonomy

Throughout Plan 014, **Remote Deployment Status** and **Remote Verification Status** are strictly separate classifications and must **never** be treated as interchangeable:

- **Remote Deployment Status** — historical migration/deployment information reported by existing project evidence (or recorded by a separately authorized future deployment) for the remote environment (`zustwhsvmpxkqkzwmhva`):
  - `NOT_DEPLOYED` — exists locally only (or not yet authored); not deployed remotely.
  - `REPORTED_DEPLOYED` — supported by historical project/roadmap deployment records (e.g., `F1-03` `202611190001`–`0006`), without live remote inspection evidence in the current verification cycle.
  - `DEPLOYED_WITH_EVIDENCE` — deployed to remote under explicit operator authorization with recorded command/execution evidence.
- **Remote Verification Status** — whether the current remote production database state has subsequently been independently inspected and verified through an authorized read-only inspection against the required acceptance criteria (§8.3):
  - `UNVERIFIED` / `REPORTED_UNVERIFIED` — current remote state has not been independently verified through an authorized live inspection (e.g., `D-10` migration synchronization `REPORTED_UNVERIFIED`).
  - `NOT INSPECTED` — no authorized read-only remote inspection has occurred for the target object, condition, or environment.
  - `VERIFIED_PASS` — authorized read-only live remote inspection completed with recorded evidence meeting every applicable acceptance criterion.
  - `VERIFIED_FAIL` — authorized read-only live remote inspection completed and identified one or more failing criteria, discrepancies, or blocking dependencies.

**Mandatory Status-Separation Rules:**
1. A successful local migration (`supabase db reset`, local pgTAP, or local `supabase db lint`) and local repository inspection do **not** establish remote deployment or current remote production state.
2. A reported historical deployment record (`REPORTED_DEPLOYED`) or deployment claim (`DEPLOYED_WITH_EVIDENCE`) does **not** prove current remote schema, row counts, dependencies, grants, triggers, or migration synchronization state, and does **not** establish successful remote verification.
3. Plan 014 makes **no claim** that remote quiz tables contain zero rows or that remote dependencies are absent; any uninspected remote environment or condition must remain explicitly marked `UNVERIFIED` / `NOT INSPECTED`.
4. No remote deployment or remote verification success may be claimed without corresponding recorded evidence.
5. Local implementation evidence and remote environment evidence must always remain explicitly distinguishable across plans, verification reports, and closeout records.

---

## 4. Target Product Scope

Repositioning PH-05 as **Financial Capability & Decision Support** establishes four coherent domains while keeping backend financial calculations and rule evaluation strictly authoritative:

1. **Contextual Education:** Short, non-judgmental Indonesian microlearning guides (“Belajar dari Pola”, 2–3 minute read) covering allowance budgeting, spending-pace control, saving habits/planning, daily tracking completeness, and interpreting actuals vs. estimates—mapped contextually to user insights and forecast data quality. **Quizzes are comprehensively excluded** (no quiz questions, attempts, scores, pass/fail thresholds, or rebranded “self-checks”).
2. **Financial Insights:** Preserves PH-03’s authoritative `behavior_engine.py` rules (`BUDGET_EXCEEDED`, `HIGH_SPENDING_PACE`, `CATEGORY_SPENDING_SPIKE`) and connects active insights to mapped contextual guides, while enabling validated, auditable admin threshold tuning within PH-03 invariants (`C-03`).
3. **Decision Support:** Actionable, validated internal deep-links (`action_target` allowlist: `BUDGETS`, `TRACKING`, `TRANSACTIONS`, `FORECAST`, `INSIGHTS`, `NONE`) and concise in-guide reflection checklists that connect passive insights and forecast quality states directly to existing SAKUVA tools. **Explicitly out of PH-05 MVP:** `FUT-01` (*Savings goals tracking*, P1), `FUT-02` (*What-if purchase simulation*, P1), *Safe-to-Spend* calculation (`P4-D07` / `P11-D03` Option B), GenAI advice, and bank/OCR/voice integrations (`FUT-03`/`FUT-04`).
4. **Admin & Governance:** Non-quiz contextual guidance CMS (modules, guides, context mappings, allowlisted action links), validated concurrency-safe `behavior_rules` parameter administration, read-only immutable `admin_audit_logs`, and privacy-hardened aggregate analytics (`n >= 5` plus anti-differencing controls per `C-02`). Administrators remain strictly barred from reading individual user transactions, balances, descriptions, or financial records.

---

## 5. F5-01, F5-02, and F5-03 Synchronization Matrix

| Dimension | `F5-01` — Contextual Financial Guidance & Decision Support | `F5-02` — Administrative Content & Governance | `F5-03` — Aggregate Analytics & Cross-Platform Integration |
|---|---|---|---|
| **Existing Scope** | Microlearning catalog, 3–5 question quizzes (`FR-19`), quiz scoring, and basic contextual learning links (`FR-18`, `FR-20`). | Admin CRUD for modules, lessons, **and quiz questions** (`FR-21`); validated `behavior_rules` parameter management (`FR-22`); audit logs. | Aggregate overview & quiz-coupled learning analytics (`FR-23`); cross-platform Android/Web integration tests (`NFR-04`). |
| **Proposed Scope** | Practical contextual guides mapped server-side to active `behavior_insights.rule_key` & forecast `data_quality` states, allowlisted SAKUVA tool deep-links, self-paced `read`/`completed` tracking (`C-05`), zero quizzes. | Non-quiz Guidance CMS (modules, guides, contextual mappings, allowlisted `action_target`), concurrency-safe bounded `behavior_rules` tuning (`C-03`), immutable `admin_audit_logs` viewer; zero admin access to personal financial data. | Privacy-hardened aggregate capability & operational analytics (`n >= 5` + anti-differencing controls, `C-02`) replacing quiz metrics, plus Android/Web/Admin/Backend consistency & isolation verification. |
| **Required BRD Changes** *(if `P5-D08` Option A)* | Update `BR-10`, §5.1, §4 `BO-04`: remove “kuis dasar”; frame around contextual guidance & decision support. | Update `§3.2`, `BR-11`: remove “kuis” from content admin scope; keep content, allowed rule params, audit. | Update §10 business acceptance: aggregate capability/usage metrics without quiz dependency or individual detail. |
| **Required PRD Changes** | Mark `FR-19` `REMOVED` (preserve IDs); revise `FR-18` & `FR-20` for contextual guidance, allowlisted action links, `read`/`completed` progress; remove quiz row from `§7`, `§10.1`, `§11`. | Revise `FR-21` & `§8` to remove quiz authoring; specify `rule_key`/context mapping & allowlisted `action_target` management; retain `FR-22` & audit requirements. | Revise `FR-23`, `§8`, `§10`: replace quiz-dependent learning metrics with guidance `read`/`completed`, insight status, tracking/forecast quality, and feature adoption (`n >= 5` + anti-differencing). |
| **Required TDD & Architecture Changes** | Rename/refocus `education` module prose toward contextual guidance; define canonical `GET /api/v1/learning/contextual` (`C-04`), `read`/`completed` states (`C-05`), and `action_target` allowlist; remove quiz submission flow. | Specify `guidance_context_mappings` (`P5-D04`), `behavior_rules` concurrency-safe version increment & bounds (`C-03`), and admin trigger audit coverage; remove quiz admin endpoints/tables from §4.2/§5.1/§9.2. | Specify `SECURITY DEFINER` aggregate RPC design (`set search_path`, `is_trusted_admin()`, `n >= 5`, anti-differencing rules, fixed KPI vs. dynamic bucket suppression per `C-02` & `P5-D05`). |
| **Required OpenAPI Changes** | Remove `POST /learning/lessons/{id}/quiz/submit`, `LessonDetail.quiz_questions`, `QuizQuestionPublic`/`QuizSubmission`/`QuizAnswer`/`QuizEvaluation`/`QuizResult`; add `GET /learning/contextual` (`C-04`); constrain `LearningProgress.completion_status` to `read`/`completed` (`C-05`). | Remove `3` admin quiz endpoints & `AdminQuizQuestion`/`QuizQuestionWrite`; add `GET /admin/behavior-rules` list (`P5-D06`), optimistic `expected_version` on `PATCH /admin/behavior-rules/{key}` (`C-03`), and mapping/`action_target` fields (`P5-D04`). | Update `AdminAggregate` / dashboard response schemas per `P5-D05` to support suppression metadata cleanly without exposing small cohorts (`< 5`); eliminate quiz metric documentation. |
| **Database Implications** *(Planning only; no migration now)* | Retain `learning_modules`, `lessons`, `learning_progress` (`P5-D03`); add contextual mapping structure (`P5-D04`) & `action_target` `CHECK` constraint + `completion_status IN ('read','completed')`; stage quiz table/view/RPC removal behind `C-01` remote gate. | Extend `write_admin_audit_from_trigger()` to new mapping table; add concurrency-safe `behavior_rules` update mechanism (reconciling `TEXT` `version` storage with integer increment per `C-03`); remove `quiz_questions_admin_audit` only with `C-01` gate. | Add `SECURITY DEFINER` aggregate RPCs (`revoke all from public, anon`; `is_trusted_admin()`; `HAVING COUNT(DISTINCT user_id) >= 5`; zero raw row return) + pgTAP tests for `admin`, `user`, `anon`, and `n = 1..4` vs. `n >= 5`. |
| **Backend Implications** | New caller-JWT learning/guidance router, service, repository; server-side contextual matching (`behavior_insights` + `forecast_runs` → published guides); retire `3` quiz strings in `errors.py` only after `C-01` DB retirement. | New admin router/service/repository checking `app_metadata.role == "admin"`; strict Pydantic validation for allowlisted `action_target` & `behavior_rules` bounds (`C-03`); optimistic concurrency (`409` on stale version); zero `service_role`. | FastAPI `/admin/dashboard/*` calling aggregate SQL RPCs with verified admin caller JWT; strict response schema enforcement preventing PII or un-suppressed counts `< 5`. |
| **Frontend Implications** | New Next.js `/guidance` & `/guidance/[id]` SSR routes (`force-dynamic`, `import "server-only"` loader, `useActionState`), contextual links on `/insights` & `/forecast`, user-only `AppShell` nav item; Tier 1 + Tier 2 DOM tests. | None on user portal (strict isolation verified in `smoke.test.mjs`). | Cross-platform contract/DOM checks + `smoke.test.mjs` verifying admin/user route isolation and zero client imports of server loaders. |
| **Flutter Implications** | New `/app/guidance` & guide detail screen inside `ShellRoute` (`5` bottom tabs preserved per `P5-D07`), contextual cards in `InsightsPage` & `ForecastPage`, Dashboard CTA, race-safe `ChangeNotifier` controller, strict allowlisted `GoRouter` action links, widget/router tests. | None (admin remains Next.js web-only per `PRD §1`). | Cross-platform parity verification against the same FastAPI + Supabase backend (matching guides, mappings, and `read`/`completed` state with Next.js). |
| **Admin Implications** | None directly (user-facing flow). | Replace `frontend/app/admin/page.tsx` placeholder with `/admin/guidance` CMS (zero quiz forms), `/admin/rules` bounded config UI, `/admin/audit` read-only table, and admin-only `AppShell` nav. | `/admin` Overview & Capability Analytics displaying fixed KPI cards & dynamic buckets with explicit suppression banners when `cohort_size < 5` and zero individual financial data. |
| **Acceptance Criteria** | Canonical `GET /api/v1/learning/contextual`, `read`/`completed` only, allowlisted action navigation, user isolation, zero quiz surfaces. | Admin-only `403` enforcement, valid bounded rule updates with concurrency-safe `+1` version, atomic immutable audit rows, zero quiz CMS or transaction access. | Exact aggregate counts for `n >= 5`, guaranteed suppression for `n < 5` & anti-differencing controls, `SERVICE_ROLE_REFS=0`, Android/Web/Admin parity. |
| **Dependencies & Blockers** | `P5-D01`–`P5-D04`, `P5-D07`, `P5-D09`; PH-04 Gate 0 before implementation; `PH-03` `behavior_rules`/`insights` & `PH-04` `forecast_runs`. | `P5-D01`, `P5-D02`, `P5-D04`, `P5-D06`, `P5-D09`; `C-01` remote check before DB drop; `C-03` validated rule bounds. | `P5-D05`, `P5-D09`; `C-02` privacy review; `F5-01` & `F5-02` tables/endpoints; synthetic `>= 5`-user test cohort. |
| **Explicitly Excluded** | Quizzes, scores, `"applied"` status claims (`C-05`), external URLs, `FUT-01`, `FUT-02`, Safe-to-Spend, GenAI advice, streaks. | Quiz CRUD, dynamic new `rule_key` authoring, Supabase Storage uploads, multi-role sub-admin RBAC, user transaction viewing. | Quiz analytics, individual user drill-downs, un-suppressed small cohorts, arbitrary multi-dimensional cross-tabs, real-time BI streaming. |

---

## 6. P5-D01 Through P5-D09 Decision Register

> **Governance Notice:** Every decision below currently holds status **`PENDING_PROJECT_OWNER_DECISION`**. Proposal recommendations are documented for review only and do **not** constitute approval.

### `P5-D01` — Quiz Database Object Removal vs. Staged Deprecation
- **Exact Decision Question:** Should legacy quiz database objects (`quiz_questions`, `quiz_attempts`, `quiz_questions_public`, `submit_quiz_lesson`, `quiz_questions_admin_audit`) be dropped in one forward-only migration or retired in two staged migrations?
- **Proposal Options:**
  - *Option A:* Single forward-only migration (`M-06`; no `M-07`), executed **only after** `C-01` remote verification returns `VERIFIED_PASS` (§8.3), revoking privileges and dropping quiz objects in strict dependency order (`quiz_questions_admin_audit` trigger first → `quiz_questions_public` → `submit_quiz_lesson(uuid, jsonb)` → `quiz_attempts` → `quiz_questions`, preserving `admin_audit_logs` history and shared audit functions).
  - *Option B:* Two-step staged deprecation: `M-06` revokes all `anon`/`authenticated`/`public` grants and freezes quiz surfaces while keeping tables and trigger `quiz_questions_admin_audit` attached (preserving auditability on the frozen table and avoiding duplicate trigger removal); subsequently, **only after** `C-01` remote verification returns `VERIFIED_PASS` and separate destructive-migration authorization is granted, `M-07` drops `quiz_questions_admin_audit` first → `quiz_questions_public` → `submit_quiz_lesson(uuid, jsonb)` → `quiz_attempts` → `quiz_questions`.
- **Proposal Recommendation:** Option A (pre-pilot synthetic data only).
- **Technical & Operational Implications:** `202611190001`–`0006` carry `Remote Deployment Status = REPORTED_DEPLOYED` on remote Supabase (`zustwhsvmpxkqkzwmhva`, per historical `F1-03` records) and **`Remote Verification Status = UNVERIFIED` (`NOT INSPECTED`; `D-10` `REPORTED_UNVERIFIED`)** (§3.1); historical migrations must never be edited. Under binding **`C-01`**, no destructive `DROP` migration (Option A `M-06` or Option B `M-07`) may be executed until separately authorized read-only remote verification returns `VERIFIED_PASS` (§8.3). Trigger deletion order and `M-06`/`M-07` execution strictly follow whichever option the Project Owner selects (§8.2), while preserving shared non-quiz audit infrastructure (`write_admin_audit_from_trigger()`, `prevent_admin_audit_mutation`, and `admin_audit_logs` history). Option B lets local/backend work proceed while decoupling destructive `DROP` from remote retention sign-off.
- **Evidence Still Required:** Authorized read-only remote verification report (§8.3) for `zustwhsvmpxkqkzwmhva` (`COUNT(*)` on `quiz_questions`/`quiz_attempts`/`admin_audit_logs`, dependent views/FKs/policies, trigger state, and live migration list `D-10`).
- **Risks & Reversibility:** Option A (`DROP TABLE`) is irreversible if any non-synthetic remote data exists; Option B is easily reversible prior to `M-07` at the cost of one extra migration.
- **Recommended Decision *(Recommendation Only)*:** **Option B** (two-step: revoke/freeze first in `M-06`, drop trigger and objects in `M-07` only after `C-01` remote verification returns `VERIFIED_PASS`) if Wave 0/Stage 1A proceeds before remote inspection; **Option A** only if `C-01` remote verification returns `VERIFIED_PASS` beforehand.
- **Approval Status:** `PENDING_PROJECT_OWNER_DECISION`

### `P5-D02` — OpenAPI Quiz Contract Removal & Endpoint Additions
- **Exact Decision Question:** Should `contracts/openapi.json` remove the `4` unimplemented quiz endpoints and `7` quiz schemas while adding canonical `GET /api/v1/learning/contextual` (`C-04`) and `GET /api/v1/admin/behavior-rules`?
- **Proposal Options:**
  - *Option A:* Remove `4` quiz ops, `7` quiz schemas (`+ 2` envelopes), and `LessonDetail.quiz_questions`; add `GET /learning/contextual` and `GET /admin/behavior-rules` (`67 → 65` ops).
  - *Option B:* Keep `67` operations using deprecated `410 Gone` quiz stubs.
- **Proposal Recommendation:** Option A.
- **Technical & Operational Implications:** Zero live callers exist (`46/67` implemented = PH-01–PH-04 only). Option A keeps the contract clean and consistent with comprehensive quiz elimination; existing OpenAPI parity tests referencing `67` total operations will update to `65` in Wave 0/Stage 1B.
- **Evidence Still Required:** Confirmation of `P5-D03` (path naming) and `P5-D06` (`GET /admin/behavior-rules` inclusion) to lock exact final operation count.
- **Risks & Reversibility:** Low risk (unimplemented endpoints); reversible prior to Stage 1B implementation.
- **Recommended Decision *(Recommendation Only)*:** **Option A** (with canonical `GET /api/v1/learning/contextual` per `C-04`).
- **Approval Status:** `PENDING_PROJECT_OWNER_DECISION`

### `P5-D03` — Existing Learning Table & API Path Naming vs. Renaming to Guidance
- **Exact Decision Question:** Should PostgreSQL tables (`learning_modules`, `lessons`, `learning_progress`) and `/api/v1/learning/*` API paths retain their names while user-facing UI uses “Belajar dari Pola” / “Panduan” (`/guidance`, `/app/guidance`), or should DB tables and API paths be renamed to `guidance_*` / `/api/v1/guidance/*`?
- **Proposal Options:**
  - *Option A:* Retain `learning_modules`, `lessons`, `learning_progress` and `/api/v1/learning/*` (with canonical `GET /api/v1/learning/contextual` per `C-04`), using “Belajar dari Pola” / “Panduan” in UI routes/copy.
  - *Option B:* Rename DB tables and API prefix to `guidance_*` / `/api/v1/guidance/*`.
- **Proposal Recommendation:** Option A.
- **Technical & Operational Implications:** Option A aligns directly with binding **`C-04`** (`GET /api/v1/learning/contextual`), avoids renaming already-deployed remote tables/RLS/audit triggers (`202611190001`–`0003`), and minimizes migration/rollback risk. Option B would conflict with `C-04`’s canonical `/api/v1/learning/contextual` path unless `C-04` were revised.
- **Evidence Still Required:** Project Owner sign-off confirming Option A aligns with desired long-term API naming.
- **Risks & Reversibility:** Low risk under Option A; table renames (Option B) carry high migration & RLS policy churn on remote DB.
- **Recommended Decision *(Recommendation Only)*:** **Option A** (required for alignment with binding `C-04`).
- **Approval Status:** `PENDING_PROJECT_OWNER_DECISION`

### `P5-D04` — Contextual Mapping Schema (`guidance_context_mappings` + `lessons.action_target` vs. Single Column)
- **Exact Decision Question:** How should contextual triggers (`rule_key`, forecast `data_quality`) and internal tool links be modeled in PostgreSQL and OpenAPI?
- **Proposal Options:**
  - *Option A:* Normalized `public.guidance_context_mappings(id, lesson_id, context_type, context_key)` (with admin RLS + `write_admin_audit_from_trigger()`) plus `action_target` column with allowlist `CHECK` constraint on `public.lessons`.
  - *Option B:* Single nullable `rule_key` column on `public.lessons` (one trigger per guide; cannot cleanly map forecast quality states alongside behavior rules).
- **Proposal Recommendation:** Option A.
- **Technical & Operational Implications:** Option A cleanly supports many-to-many contextual mapping across `BEHAVIOR_RULE` (`BUDGET_EXCEEDED`, `HIGH_SPENDING_PACE`, `CATEGORY_SPENDING_SPIKE`) and `FORECAST_QUALITY` (`INSUFFICIENT`, `LOW`, `OVER_BUDGET_PROJECTION`), enforced by `CHECK` constraints so arbitrary triggers cannot be entered.
- **Evidence Still Required:** Confirmation of exact allowlisted `context_type` / `context_key` and `action_target` enum values for Wave 0 OpenAPI & TDD updates.
- **Risks & Reversibility:** Low; additive table/column in a forward-only migration is straightforward to evolve.
- **Recommended Decision *(Recommendation Only)*:** **Option A**.
- **Approval Status:** `PENDING_PROJECT_OWNER_DECISION`

### `P5-D05` — Aggregate Suppression Representation & Anti-Differencing Controls (`C-02`)
- **Exact Decision Question:** How should `n < 5` suppressed aggregate metrics be represented in the API and UI, and what additional anti-differencing controls apply?
- **Proposal Options:**
  - *Option A:* Omit buckets with `cohort_size < 5` from array responses and return a top-level `suppressed_bucket_count` metadata field (matching current `AdminAggregate.cohort_size.minimum: 5`).
  - *Option B:* Return suppressed rows with `value: null, cohort_size: null, suppressed: true`.
  - *Hybrid (Proposal Recommendation):* Option B for fixed named KPI cards (so admins see explicit suppression notices) and Option A for dynamic top-N breakdowns, plus `C-02` anti-differencing controls (§9 below).
- **Proposal Recommendation:** Hybrid (Option B for fixed KPI cards, Option A for dynamic top-N buckets).
- **Technical & Operational Implications:** **Critical `C-02` caveat:** Exposing exact `suppressed_bucket_count` alongside a total sum (e.g., total completions minus visible buckets) enables **complementary suppression / differencing attacks**! Plan §9 introduces mandatory secondary suppression and fixed-window caching/bucketing controls to close this gap.
- **Evidence Still Required:** Security/Project Owner approval of the `C-02` suppression schema, complementary-suppression rule, fixed metric catalog (§9), and explicit Project Owner governance decisions on the unresolved **Rate Limiting** and **Analytics Access Auditing** gates (§9.1).
- **Risks & Reversibility:** High privacy impact if poorly designed; easy to adjust in Wave 0 OpenAPI before implementation.
- **Recommended Decision *(Recommendation Only)*:** **Hybrid Option B/A hardened with `C-02` complementary suppression** (omitting exact remainder arithmetic when `1` bucket is suppressed).
- **Approval Status:** `PENDING_PROJECT_OWNER_DECISION`

### `P5-D06` — Behavior-Rule Numeric Bounds, Concurrency-Safe Versioning & Admin List Endpoint (`C-03`)
- **Exact Decision Question:** Which `behavior_rules` parameters are admin-editable, what are their exact numeric bounds, how are concurrent version updates handled safely, and should `GET /api/v1/admin/behavior-rules` (list) be added?
- **Proposal Options:**
  - *Option A (Proposal Recommendation):* Allowlist bounded parameters per `rule_key`, lock structural `CATEGORY_SPENDING_SPIKE` invariants (`window_days = 7`, `min_confirmed_days = 5`, `min_current_spending_days >= 2`), enforce concurrency-safe atomic version increment (`C-03`), and add `GET /api/v1/admin/behavior-rules`.
  - *Option B:* Keep only existing `GET/PATCH /api/v1/admin/behavior-rules/{key}` (requiring 3 separate fetches for `/admin/rules`) or keep rules read-only in PH-05.
- **Proposal Recommendation:** Option A.
- **Technical & Operational Implications:** `behavior_engine.py` currently only checks mathematical non-degeneracy (`threshold > 0`, `window_days > 0`, `min_confirmed_days > 0`), NOT product safety caps. `behavior_rules.version` is stored as `TEXT` (`'1'`) without optimistic locking. See §10 for verified invariants vs. bounds still requiring explicit Project Owner sign-off.
- **Evidence Still Required:** Explicit Project Owner approval of the concrete min/max numeric policy bounds table in §10 and optimistic `expected_version` contract on `PATCH /admin/behavior-rules/{key}`.
- **Risks & Reversibility:** High functional risk if miscalibrated thresholds spam or silence insights; bounds are easily tuned via validated config/tests once governed.
- **Recommended Decision *(Recommendation Only)*:** **Option A with explicit `C-03` optimistic `expected_version` locking and owner-approved bounds**.
- **Approval Status:** `PENDING_PROJECT_OWNER_DECISION`

### `P5-D07` — Flutter Android Navigation Placement for Contextual Guidance
- **Exact Decision Question:** Should Flutter keep its exact `5` bottom navigation tabs and reach `/app/guidance` via Dashboard CTA + contextual Insight/Forecast cards, or add/replace a bottom tab?
- **Proposal Options:**
  - *Option A:* Preserve all `5` bottom tabs (`Dashboard`, `Transaksi`, `Anggaran`, `Tracking`, `Pengaturan`), highlight Dashboard index `0` on `/app/guidance`, and enter via Dashboard CTA + contextual Insight/Forecast cards.
  - *Option B:* Add a 6th tab or replace an existing tab.
- **Proposal Recommendation:** Option A.
- **Technical & Operational Implications:** Consistent with accepted `P4-D08` (`/app/forecast`) and `F3-02` (`/app/insights`), respects Material 3’s 5-destination navigation bar limit, and prevents breaking existing `stage2b_router_test.dart` / `insights_router_test.dart` / `forecast_router_test.dart` 5-tab assertions.
- **Evidence Still Required:** Project Owner confirmation.
- **Risks & Reversibility:** Low risk; easily revisited post-MVP if navigation IA changes.
- **Recommended Decision *(Recommendation Only)*:** **Option A**.
- **Approval Status:** `PENDING_PROJECT_OWNER_DECISION`

### `P5-D08` — Wave 0 Documentation Scope (Including vs. Deferring BRD)
- **Exact Decision Question:** Should `docs/BRD.md` (`v1.1` → `v1.2`) be updated alongside `PRD`, `TDD`, `contracts/openapi.json`, and `docs/DEVELOPMENT_ROADMAP.md` in Wave 0, or deferred?
- **Proposal Options:**
  - *Option A:* Synchronize `BRD`, `PRD`, `TDD`, `ARCHITECTURE` (if needed), `contracts/openapi.json`, and `DEVELOPMENT_ROADMAP.md` together in Wave 0.
  - *Option B:* Synchronize `PRD`, `TDD`, `openapi.json`, and `DEVELOPMENT_ROADMAP.md` first; defer `BRD`.
- **Proposal Recommendation:** Option A.
- **Technical & Operational Implications:** Under `AGENTS.md §2`, BRD holds business-intent authority; leaving `BR-10` (“menyelesaikan kuis dasar”) and `BR-11` (“mengelola materi, kuis”) unchanged while removing `FR-19` from PRD would create an immediate BRD-vs-PRD conflict that blocks future implementation agents!
- **Evidence Still Required:** Project Owner approval of Wave 0 file allowlist.
- **Risks & Reversibility:** Low risk; prevents governance conflict under `AGENTS.md §2`.
- **Recommended Decision *(Recommendation Only)*:** **Option A**.
- **Approval Status:** `PENDING_PROJECT_OWNER_DECISION`

### `P5-D09` — PH-04 Gate 0 Validation Timing Relative to PH-05 Wave 0
- **Exact Decision Question:** May Wave 0 (documentation & contract synchronization) proceed once Plan 014 is approved while PH-04 Gate 0 validation obligations remain open, or must PH-04 Gate 0 finish before Wave 0 starts?
- **Proposal Options:**
  - *Option A:* Allow Wave 0 (docs/contracts only) after Plan 014 approval, while strictly blocking **all PH-05 code/database implementation** until PH-04 Gate 0 (Stage 2 browser verification + Stage 3 physical-device UAT) is closed or explicitly dispositioned by the Project Owner.
  - *Option B:* Block even Wave 0 documentation edits until PH-04 Gate 0 completes.
- **Proposal Recommendation:** Option A.
- **Technical & Operational Implications:** Option A preserves PH-04’s implementation/validation priority without creating idle waiting time for read/write documentation sync, while guaranteeing zero PH-05 code or migration begins ahead of PH-04 Gate 0.
- **Evidence Still Required:** Project Owner scheduling decision on PH-04 Stage 2 browser verification and Stage 3 physical-device UAT.
- **Risks & Reversibility:** Low under Option A because Wave 0 touches docs/contracts only and never alters PH-04 code.
- **Recommended Decision *(Recommendation Only)*:** **Option A**.
- **Approval Status:** `PENDING_PROJECT_OWNER_DECISION`

---

## 7. Conditional-Acceptance Traceability Matrix (`C-01` Through `C-06`)

| Condition ID | Binding Requirement | Affected Decisions | Affected Docs / Contracts | Required Design Controls | Verification Evidence Required | Blocking Status | Future Acceptance Criteria |
|---|---|---|---|---|---|---|---|
| **`C-01`** | Remote data & dependency verification is a mandatory hard gate before any quiz DB object removal; strictly separate local status, remote deployment status, and remote verification status (§3.1). | `P5-D01`, `P5-D03` | `TDD §4`, `DEVELOPMENT_ROADMAP.md`, future `Plan 015` / DB migration plan | Two-tier check: local `supabase/` scan + separate authorized read-only remote inspection (`COUNT(*)`, FKs, views, triggers, grants, `migration list`) strictly scoped per §8.3; `M-06`/`M-07` and trigger deletion order strictly governed by `P5-D01` (§8.2). | Complete 9-item Remote Verification Report (§8.3) returning `VERIFIED_PASS` (confirming `0` retained non-synthetic rows or approved archive export, zero unexpected external dependencies, verified trigger state, and reconciled `D-10`). | **Hard Gate** before any destructive DB migration (`DROP TABLE/VIEW/FUNCTION`). | Zero destructive quiz SQL authorized or run without `VERIFIED_PASS` remote verification evidence; `admin_audit_logs` history and shared audit triggers intact. |
| **`C-02`** | Aggregate privacy beyond `n >= 5`: anti-differencing, risky dimension limits, fixed KPI vs. dynamic top-N & suppression metadata; explicit governance gates for Rate Limiting & Analytics Access Auditing (§9.1). | `P5-D05`, `P5-D02` | `PRD FR-23`/`§8`, `TDD §4.6`/`§10`, `ARCHITECTURE §6`, `contracts/openapi.json` | DB-enforced `HAVING COUNT(DISTINCT user_id) >= 5`, complementary suppression (if total + `k-1` visible exposes `1` bucket `< 5`, suppress next smallest or omit exact residual), fixed allowlisted single-dimension queries (no ad-hoc cross-tabs), daily/coarse time windows only, no arbitrary date-range differencing; Rate Limiting & Analytics Access Auditing held as explicit unresolved Project Owner governance gates (§9.1). | OpenAPI suppression schema review + explicit Project Owner governance disposition on Rate Limiting & Analytics Access Auditing (§9.1) + future pgTAP & FastAPI tests (`n = 0, 1, 4, 5`, complementary-suppression case, `403` non-admin). | **Hard Gate** for Wave 0 OpenAPI `AdminAggregate` contract & Stage 1A/1B/2B Admin Analytics implementation/acceptance. | Zero personal identifiers or exact counts `1..4` leakable directly or by subtraction across any `/admin/dashboard/*` response; Rate Limiting & Analytics Access Auditing gates formally resolved by Project Owner prior to acceptance. |
| **`C-03`** | Behavior-rule numeric bounds validated against PH-03 algorithm/invariants + concurrency-safe version increments. | `P5-D06`, `P5-D02` | `PRD FR-22`, `TDD §5.1`/`§6.2`, `contracts/openapi.json` | Derive minimum mathematical guards directly from `behavior_engine.py`; lock structural invariants (`window_days = 7`, `min_confirmed_days = 5`, `min_current_spending_days >= 2`); require `expected_version` optimistic concurrency + atomic SQL update (`409 Conflict` on mismatch); handle `TEXT`↔`integer` `version` cleanly. | Wave 0 OpenAPI schema (`expected_version`, `409`, `422`) + owner-approved bounds table + future concurrent-PATCH integration & unit tests. | **Hard Gate** for Wave 0 OpenAPI `BehaviorRuleUpdate` & Stage 1B `PATCH /admin/behavior-rules/{key}`. | Concurrent edits cannot silently overwrite or duplicate `version`; out-of-bounds or locked-key mutations fail closed with `422`. |
| **`C-04`** | One canonical contextual endpoint contract: `GET /api/v1/learning/contextual`; eliminate inconsistent naming. | `P5-D02`, `P5-D03` | `PRD FR-20`, `TDD §5.1`, `contracts/openapi.json` (plus correcting Proposal §6 L141 reference in Wave 0 docs) | Standardize every doc, OpenAPI path, and future client specification on `GET /api/v1/learning/contextual`; forbid `GET /api/v1/guidance/contextual` or ad-hoc catalog query variants. | Wave 0 diff & automated grep across `docs/PRD.md`, `docs/TDD.md`, and `contracts/openapi.json` showing `0` conflicting contextual endpoint paths. | **Hard Gate** for Wave 0 contract review (`Gate 1`). | Exactly one canonical contextual endpoint (`GET /api/v1/learning/contextual`) exists across PRD, TDD, and OpenAPI. |
| **`C-05`** | MVP learning progress states strictly `read` and `completed`; no unmeasured `"applied"` claims; separate reading from financial outcomes. | `P5-D02`, `P5-D03` | `PRD FR-18`/`§10`, `TDD §4.2`/`§5.1`, `contracts/openapi.json` | Restrict `LearningProgress.completion_status` enum to `["read", "completed"]`; add DB `CHECK (completion_status IN ('read', 'completed'))` in future Stage 1A; explicitly prohibit `"applied"` claims in PRD/TDD/UI copy & admin analytics. | Wave 0 OpenAPI enum check (`["read", "completed"]`) + doc audit confirming zero `"applied"` progress claims. | **Hard Gate** for Wave 0 contract review (`Gate 1`). | Only `read` and `completed` exist in contract/schema; reading progress is never conflated with financial behavior outcomes. |
| **`C-06`** | Identify and plan correction of incorrect decision reference in Proposal (`§10.7` L308 misreferences `P5-D09`). | `P5-D09` (clarified); Admin MVP UI open item decoupled | Future Wave 0 doc notes / `Plan 015` (Proposal file itself **not** edited in this task) | Record exact defect (`docs/proposals/PH-05_PRODUCT_SCOPE_CHANGE_PROPOSAL.md` §10.7 L308 cites `P5-D09` for admin nav tabs/preview, whereas `P5-D09` is PH-04 Gate 0 timing); decouple admin nav/preview as a separate Stage 2B UX item during Wave 0/Plan 015 without altering `P5-D09`. | Traceable citation in Plan 014 (§7, §12, §15) + clean decoupling verified in Gate 1 review. | **Mandatory** for Gate 1 review clarity (does not block Plan 014). | Zero misdirected references to `P5-D09` appear in synchronized PRD/TDD/Roadmap or future PH-05 implementation plans. |

---

## 8. Quiz Deprecation and Removal Plan (`C-01` Hard Gate)

> **Non-Executable Planning Notice:** This section defines the safe, staged governance procedure for future authorized execution. It does **not** authorize or prescribe immediate execution of any SQL migration or deletion.

### 8.1 Complete Verified Quiz Dependency Inventory

| Object / Artifact | Type | Exact Location | Local Status | Remote Deployment Status (`zustwhsvmpxkqkzwmhva`) | Remote Verification Status | Dependent Objects / Consumers |
|---|---|---|---|---|---|---|
| `public.quiz_questions` | Table + index `quiz_questions_lesson_idx` | `202611190001` L214–222 | Present locally | `REPORTED_DEPLOYED` (`F1-03` history) | `UNVERIFIED` (`NOT INSPECTED`) | FK `lesson_id → lessons(id) ON DELETE CASCADE`; view `quiz_questions_public`; function `submit_quiz_lesson`; RLS policy `quiz_admin_all` (`202611190002` L143–146); trigger `quiz_questions_admin_audit` (`202611190003` L473–475); `REVOKE ALL` (`202611190004` L1); `seed.sql` L98–126 (`3` rows). |
| `public.quiz_attempts` | Table + index `quiz_attempts_owner_lesson_idx` | `202611190001` L224–231 | Present locally | `REPORTED_DEPLOYED` (`F1-03` history) | `UNVERIFIED` (`NOT INSPECTED`) | FK `user_id → auth.users(id) ON DELETE CASCADE`; FK `lesson_id → lessons(id)`; function `submit_quiz_lesson`; RLS policy `quiz_attempts_owner_all` (`202611190002` L111–114). |
| `public.quiz_questions_public` | Security-barrier View | `202611190003` L393–402 | Present locally | `REPORTED_DEPLOYED` (`F1-03` history) | `UNVERIFIED` (`NOT INSPECTED`) | `GRANT SELECT TO anon, authenticated` (`202611190004` L4); pgTAP tests. |
| `public.submit_quiz_lesson(uuid, jsonb)` | `SECURITY DEFINER` Function | `202611190003` L299–391; hardened `202611190005` L1–96 | Present locally | `REPORTED_DEPLOYED` (`F1-03` history) | `UNVERIFIED` (`NOT INSPECTED`) | `GRANT EXECUTE TO authenticated` (`202611190004` L6); writes `quiz_attempts`; pgTAP tests. |
| `quiz_questions_admin_audit` | Trigger | `202611190003` L473–475 | Present locally | `REPORTED_DEPLOYED` (`F1-03` history) | `UNVERIFIED` (`NOT INSPECTED`) | Attached to `public.quiz_questions`; invokes shared `public.write_admin_audit_from_trigger()` into `public.admin_audit_logs`. *(Shared function `write_admin_audit_from_trigger()` is also required by `learning_modules_admin_audit`, `lessons_admin_audit`, and `behavior_rules_admin_audit` — **must NOT be removed**; `admin_audit_logs` has no FK to `quiz_questions`, so historical audit rows remain intact.)* |
| OpenAPI Quiz Contract | `4` endpoints + `LessonDetail.quiz_questions` + `7` schemas (`+ 2` envelopes) | `contracts/openapi.json` | Contract-only (`0` live routes) | `N/A` (contract artifact) | `N/A` | OpenAPI structural/parity tests (`67` op count). |
| Backend Error Mappings | `3` dict entries + `3` unit test cases | `backend/app/core/errors.py` L124, L126, L130; `test_error_mapping.py` L38, L41, L46 | Implemented locally | `N/A` (application code) | `N/A` | Mapped to `submit_quiz_lesson` PostgreSQL `RAISE EXCEPTION` strings. *(Keep L125 `"lesson unavailable"` for non-quiz guides.)* |
| Seed & pgTAP Tests | `3` seed rows + `11` pgTAP assertions | `supabase/seed.sql` L98–126; `database_foundation_test.sql` L22–23, 26, 28, 41–43; `database_foundation_behavior_test.sql` L26–56 | Local dev/test only | `NOT_DEPLOYED` | `N/A` (local-only) | Replayed on `supabase db reset` and `supabase test db`. |

### 8.2 `P5-D01`-Aligned Staged Deprecation & Removal Procedure (Forward-Only; Never Edit `202611190001`–`0006`)

> **Deterministic Path, Trigger Ordering & Shared Infrastructure Protection Rule:** `M-06`/`M-07` execution order, inter-migration dependencies, and `quiz_questions_admin_audit` trigger deletion/recreation order are strictly governed by the Project Owner’s resolution of **`P5-D01`** (`PENDING_PROJECT_OWNER_DECISION`). Only **one** of Conditional Path A (`P5-D01` Option A) or Conditional Path B (`P5-D01` Option B) may be executed once `P5-D01` is decided. No alternative trigger-deletion sequence may be substituted, and `quiz_questions_admin_audit` must never be dropped in two separate migrations. **Shared Audit Infrastructure Protection:** `public.write_admin_audit_from_trigger()`, `prevent_admin_audit_mutation`, `public.admin_audit_logs` (and all historical audit records), and non-quiz triggers (`learning_modules_admin_audit` on `public.learning_modules`, `lessons_admin_audit` on `public.lessons`, `behavior_rules_admin_audit` on `public.behavior_rules`, `202611190003` L465–479) are required by active non-quiz administrative operations and **must never be dropped or altered** during quiz retirement. Historical migrations (`202611190001`–`0006`) must never be edited.

1. **Stage R0 — Wave 0 Contract & Documentation Removal (Zero DB Change):**
   - **Prerequisites:** Plan 014 approval, Project Owner decisions on `P5-D02`/`P5-D03`/`P5-D08`/`P5-D09`, and separate Wave 0 authorization.
   - **Action:** Remove quiz requirements, endpoints, and schemas from `BRD`/`PRD`/`TDD`/`contracts/openapi.json`/`DEVELOPMENT_ROADMAP.md` so zero PH-05 code is written against quizzes.
   - **Expected Outcome:** Zero active quiz references in synchronized docs/contracts; zero database, migration, or application code changes.
2. **Stage R1 — Mandatory Remote Verification Hard Gate (`C-01`, Separate Explicit Project Owner Authorization & Authorized Operator Required):**
   - **Prerequisites:** Separate explicit Project Owner authorization and a designated authorized operator for strictly **read-only** inspection against remote Supabase (`zustwhsvmpxkqkzwmhva`).
   - **Action:** Execute read-only remote verification strictly according to the scope, boundaries, and 9-item minimum report specification in **§8.3** (zero `DROP`, `ALTER`, `UPDATE`, `DELETE`, or other mutation permitted during verification).
   - **Expected Outcome:** Completed 9-item Remote Verification Report with timestamped output and operator/source record returning `VERIFIED_PASS` (confirming `0` retained non-synthetic user rows or owner-approved archive export, zero unexpected external dependencies, verified trigger/policy/grant state, and reconciled remote migration history `D-10`). If any required evidence is missing or the conclusion is `VERIFIED_FAIL`, `UNVERIFIED`, or `NOT INSPECTED`, **STOP** — destructive retirement remains blocked and no `DROP TABLE`/`DROP VIEW`/`DROP FUNCTION` migration may proceed.
3. **Conditional Path A — Single Forward-Only Destructive Migration `M-06` *(Applicable ONLY if Project Owner selects `P5-D01` Option A; no `M-07` is authored)*:**
   - **Prerequisites (ALL mandatory before running `M-06`):**
     1. Project Owner explicitly selects **`P5-D01` Option A**.
     2. Stage R1 `C-01` Remote Verification Report records **`VERIFIED_PASS`** (§8.3).
     3. Separate explicit destructive-migration authorization is granted.
     4. Pre-drop schema DDL snapshot and Supabase backup/PITR availability verified (`TDD §12.1`).
   - **Exact Deterministic `M-06` Execution & Trigger Deletion Order (single transactional forward-only migration):**
     1. *Revoke privileges:* `REVOKE ALL ON public.quiz_questions_public FROM anon, authenticated, public; REVOKE ALL ON FUNCTION public.submit_quiz_lesson(uuid, jsonb) FROM authenticated, anon, public; REVOKE ALL ON public.quiz_attempts FROM authenticated, anon, public; REVOKE ALL ON public.quiz_questions FROM authenticated, anon, public;`
     2. *Drop trigger first (immediately prior to object drops):* `DROP TRIGGER IF EXISTS quiz_questions_admin_audit ON public.quiz_questions;` *(Preserves shared function `public.write_admin_audit_from_trigger()`, immutability trigger `prevent_admin_audit_mutation`, and all existing rows in `public.admin_audit_logs`.)*
     3. *Drop dependent view (no `CASCADE`):* `DROP VIEW IF EXISTS public.quiz_questions_public;`
     4. *Drop dependent function (no `CASCADE`):* `DROP FUNCTION IF EXISTS public.submit_quiz_lesson(uuid, jsonb);`
     5. *Drop child table (no `CASCADE`):* `DROP TABLE IF EXISTS public.quiz_attempts;`
     6. *Drop parent table (no `CASCADE`):* `DROP TABLE IF EXISTS public.quiz_questions;`
   - **Concurrent Repository Cleanup (same authorized implementation stage):** Remove `seed.sql` L98–126 quiz rows; replace the `11` legacy quiz pgTAP assertions with negative assertions verifying quiz tables, view, function, grants, and `quiz_questions_admin_audit` are absent while `write_admin_audit_from_trigger()`, `prevent_admin_audit_mutation`, and `admin_audit_logs` remain intact; remove the `3` quiz-only error strings from `backend/app/core/errors.py` (L124, L126, L130; preserve L125 `"lesson unavailable"`) & `test_error_mapping.py` (L38, L41, L46).
   - **Verification Checkpoints & Expected Outcome (Path A):**
     - *Local checkpoint (local evidence only per §3.1):* `supabase db reset`, `supabase test db` (all negative quiz assertions + audit-log preservation pass), `supabase db lint --schema public` (`0` errors), and backend unit tests pass.
     - *Remote checkpoint (ONLY if remote deployment is separately authorized):* Record `Remote Deployment Status = DEPLOYED_WITH_EVIDENCE` upon push, then execute post-drop remote verification (§8.3) to establish `Remote Verification Status = VERIFIED_PASS`.
4. **Conditional Path B — Two-Step Staged Deprecation `M-06` → `M-07` *(Applicable ONLY if Project Owner selects `P5-D01` Option B)*:**
   - **Step B1 — `M-06` (Non-Destructive Access Revocation / Freeze):**
     - **Prerequisites:** (1) Project Owner explicitly selects **`P5-D01` Option B**; (2) Separate explicit migration authorization for non-destructive `M-06`. *(Does **not** require `C-01` destructive-drop clearance yet because zero tables, views, functions, rows, or triggers are dropped in `M-06`.)*
     - **Exact Deterministic `M-06` Operations (zero `DROP` DDL):**
       1. Revoke all `SELECT`/`INSERT`/`UPDATE`/`DELETE`/`EXECUTE` privileges on `public.quiz_questions_public`, `public.submit_quiz_lesson(uuid, jsonb)`, `public.quiz_attempts`, and `public.quiz_questions` from `anon`, `authenticated`, and `public`.
       2. **Trigger Retention Rule (`P5-D01` Option B):** Do **NOT** drop `quiz_questions_admin_audit` in `M-06`. Because `public.quiz_questions` still exists during the freeze period, retaining `quiz_questions_admin_audit` preserves immutable audit logging of any unexpected privileged write until `M-07` executes and guarantees that trigger deletion occurs exactly once, inside `M-07`, immediately prior to dropping `public.quiz_questions`.
       3. Leave `public.quiz_questions`, `public.quiz_attempts`, `public.quiz_questions_public`, `public.submit_quiz_lesson(uuid, jsonb)`, and `public.admin_audit_logs` intact.
     - **Verification Checkpoint & Expected Outcome (`M-06`):**
       - *Local checkpoint (local evidence only per §3.1):* `supabase db reset`, pgTAP assertions verifying `anon` and `authenticated` receive permission denied on all quiz objects while `quiz_questions_admin_audit` remains attached and `admin_audit_logs` remains intact, and `supabase db lint --schema public` (`0` errors).
       - *Dependency Handoff:* `M-07` strictly depends on `M-06` having been applied first and cannot bypass `M-06` under Path B.
   - **Step B2 — `M-07` (Destructive Object & Trigger Removal):**
     - **Prerequisites (ALL mandatory before running `M-07`):**
       1. Step B1 `M-06` has been applied and locally verified (and reconciled with remote migration history `D-10` if targeting remote).
       2. Stage R1 `C-01` Remote Verification Report records **`VERIFIED_PASS`** (§8.3).
       3. Separate explicit destructive-migration authorization is granted for `M-07`.
       4. Pre-drop schema DDL snapshot and Supabase backup/PITR availability verified (`TDD §12.1`).
     - **Exact Deterministic `M-07` Execution & Trigger Deletion Order (single transactional forward-only migration):**
       1. *Drop trigger first (immediately prior to object drops):* `DROP TRIGGER IF EXISTS quiz_questions_admin_audit ON public.quiz_questions;` *(Preserves `public.write_admin_audit_from_trigger()`, `prevent_admin_audit_mutation`, and all existing rows in `public.admin_audit_logs`.)*
       2. *Drop dependent view (no `CASCADE`):* `DROP VIEW IF EXISTS public.quiz_questions_public;`
       3. *Drop dependent function (no `CASCADE`):* `DROP FUNCTION IF EXISTS public.submit_quiz_lesson(uuid, jsonb);`
       4. *Drop child table (no `CASCADE`):* `DROP TABLE IF EXISTS public.quiz_attempts;`
       5. *Drop parent table (no `CASCADE`):* `DROP TABLE IF EXISTS public.quiz_questions;`
     - **Concurrent Repository Cleanup (with `M-07`):** Remove `seed.sql` L98–126 quiz rows; replace legacy quiz pgTAP assertions with negative assertions verifying absence of quiz tables, view, function, grants, and `quiz_questions_admin_audit` plus intact `admin_audit_logs`; retire the `3` quiz-only error strings from `backend/app/core/errors.py` (L124, L126, L130; preserve L125) & `test_error_mapping.py` (L38, L41, L46).
     - **Verification Checkpoints & Expected Outcome (`M-07`):**
       - *Local checkpoint (local evidence only per §3.1):* `supabase db reset`, `supabase test db` (all negative quiz assertions + audit-log preservation pass), `supabase db lint --schema public` (`0` errors), and backend unit tests pass.
       - *Remote checkpoint (ONLY if remote deployment is separately authorized):* Record `Remote Deployment Status = DEPLOYED_WITH_EVIDENCE` upon push, then execute post-drop remote verification (§8.3) to establish `Remote Verification Status = VERIFIED_PASS`.
5. **Trigger Recreation & Rollback Procedures (Forward-Only):**
   - **Rollback of Path B `M-06` (Freeze Only):** Apply a forward-only re-grant migration restoring `202611190004` grants. Because `quiz_questions_admin_audit` was never dropped in `M-06`, zero trigger recreation is needed.
   - **Rollback of Path A `M-06` or Path B `M-07` (Post-Drop):** Apply a forward-only recreation migration derived from immutable `202611190001`–`0005` DDL in exact reverse dependency order:
     1. Recreate `public.quiz_questions` and `public.quiz_attempts` tables and indexes (`202611190001`).
     2. Restore RLS policies (`quiz_admin_all`, `quiz_attempts_owner_all`, `202611190002`).
     3. Recreate `public.submit_quiz_lesson(uuid, jsonb)` (`202611190005`) and `public.quiz_questions_public` (`202611190003`).
     4. **Recreate trigger `quiz_questions_admin_audit`** (`AFTER INSERT OR UPDATE OR DELETE ON public.quiz_questions FOR EACH ROW EXECUTE FUNCTION public.write_admin_audit_from_trigger()`, `202611190003` L473–475) **strictly AFTER `public.quiz_questions` is recreated and BEFORE restoring any write/access privileges**.
     5. Restore grants (`202611190004`) if access must be re-enabled, and verify `admin_audit_logs` historical rows, `supabase db reset`, `supabase test db`, and `supabase db lint`.
   - Every local or remote operator action must record timestamp, environment target, exact command, exit code, and `admin_audit_logs` row-preservation evidence.

### 8.3 Remote Verification Scope, Boundaries, and Required Deliverables (`C-01`)

#### Verification Scope
When separately authorized by the Project Owner and executed by an authorized operator as a strictly **read-only** inspection against remote Supabase (`zustwhsvmpxkqkzwmhva`), verification must inspect:
1. **Target Remote Objects, Row Counts & Grants/Policies:** Existence, exact live row counts (`COUNT(*)`), RLS policies (`quiz_admin_all`, `quiz_attempts_owner_all`), and privilege grants for `public.quiz_questions`, `public.quiz_attempts`, `public.quiz_questions_public`, and `public.submit_quiz_lesson(uuid, jsonb)`, plus baseline row count of `public.admin_audit_logs`.
2. **Migration Synchronization & Foreign-Key / Dependency Conditions:** Live remote migration synchronization status (`supabase migration list` / `supabase_migrations.schema_migrations`) reconciled against repository migrations (`202611190001`–`0006` and local-only `M-01`/`M-03`/`M-04`/`M-05`, resolving `D-10` `REPORTED_UNVERIFIED`); foreign-key (`information_schema.table_constraints` / `pg_constraint`) and `pg_depend` inspection confirming all dependent views, functions, foreign keys, RLS policies, grants, and external consumers referencing quiz objects.
3. **Trigger-Related Conditions:** Exact presence, target table attachment (`public.quiz_questions`), enabled state (`pg_trigger.tgenabled`), and function binding of `quiz_questions_admin_audit`; confirmation that shared audit infrastructure (`public.write_admin_audit_from_trigger()`, `prevent_admin_audit_mutation`, `learning_modules_admin_audit`, `lessons_admin_audit`, and `behavior_rules_admin_audit`) remains intact and enabled (both pre-drop and post-drop).
4. **Acceptance Criteria Establishing `VERIFIED_PASS`:**
   - *Pre-drop (`C-01` Hard Gate):* Target environment and operator/source identified unambiguously; live migration synchronization reconciled (`D-10`); `public.quiz_questions` and `public.quiz_attempts` confirmed at `0` non-synthetic user rows (or an owner-approved export/retention archive confirmed complete); zero unexpected external dependencies in `pg_depend`/`information_schema`; triggers, RLS policies, and grants verified; every applicable criterion classified `PASS` with timestamped read-only evidence.
   - *Post-drop (only after separately authorized remote deployment of `P5-D01` Path A `M-06` or Path B `M-07`):* `quiz_questions_admin_audit`, `quiz_questions_public`, `submit_quiz_lesson(uuid, jsonb)`, `quiz_attempts`, and `quiz_questions` confirmed absent on remote; `write_admin_audit_from_trigger()`, `prevent_admin_audit_mutation`, non-quiz admin triggers (`learning_modules_admin_audit`, `lessons_admin_audit`, `behavior_rules_admin_audit`), and pre-existing `admin_audit_logs` rows confirmed intact; remote migration table matches applied migration ID; every applicable criterion classified `PASS` with timestamped evidence.

#### Verification Boundaries
1. **Separate authorization & strictly read-only execution:** Remote verification requires separate explicit Project Owner authorization and an authorized operator, and must be strictly **read-only**. **No remote `DROP`, `ALTER`, `UPDATE`, `DELETE`, `supabase db push`, or other mutation is permitted as part of verification**, and remote verification is never remote deployment authorization.
2. **Local inspection & local tests never establish remote production state:** Local repository inspection, local migration files, `supabase db reset`, local pgTAP, local `seed.sql` checks, and local `supabase db lint` do not prove that the remote database currently matches them and never substitute for live remote evidence (§3.1).
3. **Reported historical deployment never replaces live verification:** `REPORTED_DEPLOYED` historical records (e.g., `F1-03`) do not establish current remote row counts, dependencies, triggers, grants, or migration parity.
4. **Unavailable access or missing evidence blocks destructive retirement:** Missing credentials, network restrictions, sandbox limits, or skipped checks must never be interpreted as a passing state; any missing or uninspected condition must remain explicitly recorded as `UNVERIFIED` (`NOT INSPECTED` / `NOT VERIFIED`), and destructive retirement remains **blocked**.

#### Minimum Required Remote Verification Report (9 Mandatory Outputs)
Every future authorized remote verification execution must deliver a written verification report containing at minimum:
1. **Verification target, environment identification, and operator/source record** (Supabase project reference `zustwhsvmpxkqkzwmhva`, database/schema scope, verification stage pre-drop vs. post-drop, and authorized operator/source identity).
2. **Verification timestamp** (ISO-8601 date/time with explicit time zone).
3. **Migration/deployment status based on available evidence** (separately stating `Remote Deployment Status` and `Remote Verification Status` per §3.1, plus live migration synchronization status).
4. **Relevant schema, row-count, grant/policy, and dependency verification results** (object existence, `COUNT(*)` for `quiz_questions`/`quiz_attempts`/`admin_audit_logs`, foreign keys, dependent views & functions, RLS policies, grants/privileges, and `pg_depend`/`information_schema` findings).
5. **Trigger verification results** (`quiz_questions_admin_audit`, `write_admin_audit_from_trigger()`, `prevent_admin_audit_mutation`, and shared non-quiz triggers `learning_modules_admin_audit`, `lessons_admin_audit`, `behavior_rules_admin_audit` presence/absence, target attachment, and enabled state).
6. **`PASS`, `FAIL`, or `NOT VERIFIED` (`UNVERIFIED` / `NOT INSPECTED`) classification for each applicable criterion.**
7. **Timestamped evidence references or identifiable evidence locations** (exact read-only commands/queries and output artifact/log locations, with zero secrets or `.env*` exposure).
8. **Outstanding discrepancies and limitations** (e.g., local-vs-remote migration drift `D-10`, inaccessible checks, missing evidence, or unexpected rows/dependencies).
9. **Overall verification conclusion** (`VERIFIED_PASS`, `VERIFIED_FAIL`, or `UNVERIFIED` / `NOT INSPECTED`, including explicit `C-01` gate disposition confirming whether destructive retirement remains blocked).

---

## 9. Aggregate Analytics Privacy Design (`C-02` Controls Beyond `n >= 5`)

Enforcing `cohort_size >= 5` alone is vulnerable to **differencing attacks** (comparing overlapping date ranges or subtracting visible buckets from an overall total), **small-cell cross-tabulation**, and **repeated-query probing** when a single user joins or acts. Plan 014 specifies six layered privacy controls to be codified in Wave 0 (`TDD`, `ARCHITECTURE`, `contracts/openapi.json`) and enforced in PostgreSQL during Stage 1A:

1. **Primary Cohort Suppression (`n >= 5` Distinct Users):** Every aggregate metric and every category/rule/guide bucket computes `COUNT(DISTINCT user_id)` in PostgreSQL and suppresses any bucket with `1 <= distinct_users < 5` (and handles `0` cleanly without leaking single-user transitions).
2. **Complementary Suppression Against Subtraction Attacks:** Whenever a breakdown reports both a **parent total** and **child buckets** (e.g., total insights broken down by `rule_key` or total forecasts broken down by `data_quality`), if **exactly one** child bucket is suppressed (`1..4` distinct users), subtracting the visible child buckets from the parent total would reveal the suppressed bucket’s exact count! **Mandatory control:** Either (a) also suppress the next-smallest non-zero child bucket (complementary suppression), OR (b) omit exact parent-minus-child residual totals on breakdown endpoints so no single suppressed cell can be reconstructed by arithmetic.
3. **Strict Prohibition on Multi-Dimensional Cross-Tabs:** Admin aggregate RPCs must expose **only** pre-defined, single-dimension aggregate summaries (e.g., `by_rule_key`, `by_data_quality`, `by_feature`). Never allow arbitrary client-supplied multi-column `GROUP BY` combinations (such as `age_group × education_level × rule_key × date`) that partition cohorts into identifiable cells.
4. **Coarse Fixed Time Windows Against Repeated-Query Differencing:** Do **not** allow arbitrary 1-day sliding `start_date`/`end_date` queries on admin analytics (where querying `[D1..D10]` and `[D1..D11]` isolates a single user’s day-11 activity!). Restrict admin analytics to fixed coarse reporting windows (e.g., `ALL_TIME`, `LAST_7_DAYS`, `LAST_30_DAYS` anchored to `Asia/Jakarta` calendar day boundaries) and consider rounding/bucketing or minimum-delta rules if daily snapshots are ever added.
5. **Fixed KPI Cards vs. Dynamic Top-N Buckets & Suppression Metadata (`P5-D05`):**
   - **Fixed Named KPI Cards** (e.g., `active_users_7d`, `guidance_completions_30d`, `budgets_adopters`): Always return the fixed metric key; when `distinct_users < 5`, return `{ "metric": "...", "value": null, "cohort_size": null, "suppressed": true, "suppression_reason": "COHORT_BELOW_THRESHOLD" }` (never return `cohort_size: 3`!).
   - **Dynamic Top-N Breakdowns** (e.g., top completed guides, insights by `rule_key`, forecasts by `data_quality`): Omit any row with `distinct_users < 5` from the list (applying complementary suppression if paired with a total) and return only a coarse boolean `has_suppressed_buckets: true/false` (not an exact residual sum or exact suppressed user count).
6. **Database Authorization & Auditability:**
   - All aggregate RPCs use `SECURITY DEFINER`, `SET search_path = pg_catalog, public`, explicit `IF NOT public.is_trusted_admin() THEN RAISE EXCEPTION 'trusted admin role required'; END IF;`, and `REVOKE ALL FROM PUBLIC, anon` (`GRANT EXECUTE TO authenticated` only).
   - FastAPI verifies `app_metadata.role == "admin"` before invoking the RPC with the admin’s caller JWT (`SERVICE_ROLE_REFS=0`).
   - Confirmation of `AdminAggregate` schema evolution (`suppressed` boolean + nullable `value`/`cohort_size`) remains governed by **`P5-D05`** (`PENDING_PROJECT_OWNER_DECISION`).

### 9.1 Governance Gates: Analytics Rate Limiting and Analytics Access Auditing *(Separate Unresolved Decisions Distinct from `P5-D01`–`P5-D09`)*

**Analytics Rate Limiting** and **Analytics Access Auditing** for administrative aggregate analytics endpoints (`GET /api/v1/admin/dashboard/*`) are **separate unresolved governance decisions and required approval gates** (distinct from `P5-D01` through `P5-D09`). Neither control may be silently treated as approved, implemented, optional, or waived merely because it appears in a technical recommendation.

> **Decision Reference Boundary (`C-06` Guardrail):** **`P5-D09` governs PH-04 Gate 0 timing relative to Wave 0 only.** Never reuse `P5-D09` as a reference for admin navigation/preview scope, analytics rate limiting, or analytics access audit policy.

| Control | Implemented & Verified? | Proposed (Not Implemented)? | Requires Project Owner Decision? | Prerequisite Gate for Subsequent Execution / Acceptance? |
|---|---|---|---|---|
| **Analytics Rate Limiting** (`GET /api/v1/admin/dashboard/*` repeated-query probing deterrence) | **NO** — Neither implemented nor verified (`UNVERIFIED` / `NOT INSPECTED`). | **YES** — Proposed as a `C-02` privacy-hardening control; **zero** implementation exists in FastAPI, gateway, or Supabase. | **YES** — Separate unresolved governance gate (`PENDING_PROJECT_OWNER_DECISION`; distinct from `P5-D01`–`P5-D09`). Must not be silently approved, waived, or treated as optional. | **YES** — Approved rate-limiting policy (or explicit written deferral/waiver) is a mandatory prerequisite before Stage 1B/2B Admin Analytics implementation and acceptance. |
| **Analytics Access Auditing** (immutable non-PII audit recording of admin aggregate analytics read accesses) | **NO** — Neither implemented nor verified (`UNVERIFIED` / `NOT INSPECTED`). | **YES** — Proposed as a `C-02` privacy-hardening control for query accountability; **zero** analytics read-access audit implementation exists. | **YES** — Separate unresolved governance gate (`PENDING_PROJECT_OWNER_DECISION`; distinct from `P5-D01`–`P5-D09`). Must not be silently approved, waived, or treated as optional. | **YES** — Approved audit coverage decision and verification evidence (or explicit written deferral/waiver) are mandatory prerequisites for Stage 1B/2B Admin Analytics implementation acceptance. |

#### Design-Level Gate Requirements & Policy Parameters Requiring Project Owner / Security Approval
1. **Analytics Rate Limiting Gate:**
   - **Pre-Implementation Requirement:** All admin aggregate analytics endpoints (`GET /api/v1/admin/dashboard/*`) require an explicitly approved rate-limiting policy before Stage 1B/2B analytics implementation begins.
   - **Policy Parameters Reserved for Project Owner / Security Approval:** **Request limits**, **time windows**, **applicable administrator scope** (e.g., per-admin account, per-IP, or global admin analytics pool), enforcement layer, and exceeded-limit handling (`429` contract). Plan 014 deliberately does **not** invent or silently approve numeric request limits or window values.
2. **Analytics Access Auditing Gate:**
   - **Auditable Events:** Administrative read accesses to `/api/v1/admin/dashboard/*` (including `GET /api/v1/admin/dashboard/overview`, `GET /api/v1/admin/dashboard/learning`, and any authorized aggregate analytics endpoint), covering successful reads and denied/failed attempts according to Project Owner approval.
   - **Required Design-Level Audit Attributes (Zero Individual Financial Data):** **Actor identity** (verified admin user ID and trusted `app_metadata.role`), **action/endpoint** (endpoint identifier and coarse reporting window/query category), **timestamp** (timezone-aware ISO-8601), and **outcome** (HTTP status / authorized vs. denied / whether cohort suppression occurred) — strictly **without** exposing individual user financial records, transaction details, or small-cohort counts (`< 5`).
   - **Immutability & Relationship to Existing `public.admin_audit_logs`:** Any analytics access audit log must preserve **immutable, append-only audit-history requirements** (no silent update or deletion). Crucially, existing `public.admin_audit_logs` triggers (`learning_modules_admin_audit`, `lessons_admin_audit`, `behavior_rules_admin_audit`, `quiz_questions_admin_audit`) record **write mutations (`INSERT`/`UPDATE`/`DELETE`) on admin-managed tables only** and do **not** currently record `GET` read accesses to analytics endpoints; Plan 014 does **not** assume existing `admin_audit_logs` already covers analytics read events.
   - **Policy Parameters Reserved for Project Owner / Security Approval:** Whether read-access auditing is mandatory for Stage 1B/2B or explicitly deferred/waived, storage target (dedicated append-only table vs. extended `admin_audit_logs` write path vs. immutable security log), exact event coverage, retention period, and required verification evidence for acceptance.

---

## 10. Behavior-Rule Governance (`C-03`)

### 10.1 Verified PH-03 Baseline Invariants vs. Unresolved Policy Bounds

Inspected directly from [backend/app/services/behavior_engine.py](../../backend/app/services/behavior_engine.py), [backend/app/schemas/behavior.py](../../backend/app/schemas/behavior.py), and [202611290001_seed_behavior_rules_and_insight_dedup.sql](../../supabase/migrations/202611290001_seed_behavior_rules_and_insight_dedup.sql):

| `rule_key` | Seeded Parameters (`M-05`) | Verified Algorithm Invariants (`behavior_engine.py`) | Structural Parameters to Keep **Immutable** | Editable Parameter Bounds Status (`P5-D06`) |
|---|---|---|---|---|
| **`BUDGET_EXCEEDED`** | `threshold: 1.0`, `severity: "CRITICAL"` | Evaluates only when `budget_amount > 0` and `threshold > 0`; uses exact `actual_spending >= budget_amount` when `|threshold - 1.0| <= 1e-12`; takes precedence over `HIGH_SPENDING_PACE` for same scope (`L185`–`235`). | `rule_key`, precedence rule, `severity` *(pending `P5-D06` if fixed at `CRITICAL`)* | **Math floor verified:** `threshold > 0`. **Unresolved operational min/max** (e.g., whether `threshold < 1.0` should be disallowed so “exceeded” stays `>= 1.0`, and upper cap) → **Requires Project Owner approval under `P5-D06`**. |
| **`HIGH_SPENDING_PACE`** | `threshold_gap: 0.20`, `minimum_elapsed_ratio: 0.20`, `severity: "WARNING"` | Evaluates only when `elapsed_days > 0`, `time_ratio >= minimum_elapsed_ratio`, and `spending_ratio - time_ratio >= threshold_gap` where ratios are `0..1` (`L237`–`246`, `TDD §6.1`). | `rule_key`, `severity` *(pending `P5-D06`)* | **Math range verified:** `0 < threshold_gap < 1`, `0 <= minimum_elapsed_ratio < 1`. **Unresolved operational min/max** (e.g., minimum non-zero `minimum_elapsed_ratio` to avoid Day-1 noise) → **Requires Project Owner approval under `P5-D06`**. |
| **`CATEGORY_SPENDING_SPIKE`** | `increase_threshold: 0.30`, `min_previous_daily_average: 10000`, `min_current_spending_days: 2`, `window_days: 7`, `min_confirmed_days: 5`, `severity: "WARNING"` | Requires `COMPLETE`/`NO_SPENDING` dates only (`DAILY_SUMMARY`/`UNKNOWN`/`INCOMPLETE` excluded); requires `>= min_confirmed_days` in both consecutive `window_days` windows; skips `previous_avg <= 0` (`NEW_BASELINE` zero-div guard) and `current_spending_days < min_current_spending_days` (single-outlier guard per `AGENTS.md §6`, `L296`–`412`). | **`window_days = 7`**, **`min_confirmed_days = 5`**, **`min_current_spending_days >= 2`** (locked or floor `>= 2` to prevent single-transaction false spikes), `severity` *(pending `P5-D06`)* | **Math floor verified:** `increase_threshold > 0`, integer `min_previous_daily_average >= 0` (Rupiah). **Unresolved operational upper/lower caps** → **Requires Project Owner approval under `P5-D06`**. |

- **Strict Rule:** Unknown JSON keys, booleans masquerading as numbers, `NaN`/`Infinity`, negative Rupiah averages, or attempts to modify locked structural keys (`window_days`, `min_confirmed_days`) must fail closed with `422 VALIDATION_ERROR` and zero DB mutation.

### 10.2 Concurrency-Safe Version Governance & Audit Requirements
- **Existing Fact:** `public.behavior_rules.version` is stored as `TEXT not null` (`202611190001` L163, seeded as `'1'`) and parsed into `int >= 1` via `parse_rule_version()` (`backend/app/schemas/behavior.py` L20–30), while OpenAPI `BehaviorRule.version` is `integer (minimum: 1)`. No optimistic concurrency control or `updated_at` column exists yet.
- **Planned Concurrency Control (`C-03`):**
  1. Require `expected_version: integer (minimum: 1)` on `PATCH /api/v1/admin/behavior-rules/{key}` (documented in Wave 0 OpenAPI `BehaviorRuleUpdate`).
  2. Perform the update atomically inside a PostgreSQL function (e.g., `admin_update_behavior_rule(p_rule_key, p_expected_version, p_parameters, p_is_active)`) using row-level locking (`SELECT ... FOR UPDATE`) or conditional `UPDATE ... SET parameters = ..., is_active = ..., version = (version::integer + 1)::text WHERE rule_key = p_rule_key AND version = p_expected_version::text`.
  3. If `0` rows match `expected_version`, raise a domain conflict mapped to **HTTP `409 Conflict`** so concurrent admin edits never silently overwrite each other or emit duplicate versions.
  4. Only increment `version` when `parameters` or `is_active` actually changes (idempotent no-op vs. bump to be confirmed in `P5-D06`).
  5. Keep `behavior_rules_admin_audit` trigger active so every successful update writes atomically into immutable `admin_audit_logs`; reject non-admin callers with `403` at FastAPI and `42501`/RLS at PostgreSQL.
  6. **Required Future Tests:** Unit bounds tests (all 3 rules, locked keys, type confusion), concurrency race test (two simultaneous `PATCH` with same `expected_version` → one `200` with `version + 1`, one `409 Conflict`), non-admin `403` / spoofed `user_metadata` `403`, and immutable `admin_audit_logs` pgTAP verification.

---

## 11. Canonical API and Progress Semantics (`C-04` & `C-05`)

### 11.1 Canonical Contextual Endpoint Contract (`C-04`)
- **Binding Standard:** **`GET /api/v1/learning/contextual`** is the **single canonical endpoint** for contextual financial guidance retrieval.
- **Inconsistencies Identified in Proposal (`docs/proposals/PH-05_PRODUCT_SCOPE_CHANGE_PROPOSAL.md`) to Eliminate in Wave 0 Synchronization:**
  1. Proposal §6 item 2 (L141) mentioned `(e.g., GET /api/v1/guidance/contextual or query parameter on guidance catalog)` → **Replace everywhere** in Wave 0 PRD/TDD/OpenAPI with **`GET /api/v1/learning/contextual`** only.
  2. Proposal §10.4 (L270) left `/admin/dashboard/learning [or /admin/dashboard/capability]` ambiguous → Resolve to one canonical admin analytics path during Wave 0 (`GET /api/v1/admin/dashboard/learning` retained for OpenAPI continuity unless `P5-D02`/`P5-D03` explicitly renames it).
- **Planned Contract for `GET /api/v1/learning/contextual`:**
  - **Auth:** Verified caller JWT (`Authorization: Bearer <token>`), `cache: "no-store"`, caller-scoped RLS.
  - **Query Parameters:** Optional `period_id` (UUID; defaults to caller’s active period if omitted).
  - **Server-Side Resolution:** FastAPI reads caller’s active `behavior_insights` (by `rule_key`) and latest `forecast_runs` (`data_quality`, `projected_budget_variance`) for the owned period, resolves matching published guides via `guidance_context_mappings`, and returns an ordered, deduplicated list of contextual guidance cards containing `lesson_id`, `module_id`, `title`, `summary`, `matched_context` (transparent reason e.g. `rule_key = "HIGH_SPENDING_PACE"` or `data_quality = "INSUFFICIENT"`), `action_target`, and caller’s current `completion_status` (`null | "read" | "completed"`).
  - **Zero Client Duplication:** Clients render returned contextual items directly and never re-evaluate behavior/forecast trigger rules locally.

### 11.2 Internal `action_target` Allowlist
- **Planned Enum Values:** `BUDGETS`, `TRACKING`, `TRANSACTIONS`, `FORECAST`, `INSIGHTS`, `NONE`.
- **Route Mapping (Client-Side Strict Switch — Zero Arbitrary URLs):**
  - Web: `/budgets`, `/tracking`, `/transactions`, `/forecast`, `/insights`.
  - Android (`GoRouter`): `/app/budgets`, `/app/tracking`, `/app/transactions`, `/app/forecast`, `/app/insights`.
- **Validation:** Enforced by both Pydantic enum validation (`422` on unknown value) and PostgreSQL `CHECK` constraint on `public.lessons.action_target`.

### 11.3 Learning Progress Semantics (`C-05`)
- **Binding MVP States:** `learning_progress.completion_status` is strictly limited to **`read`** and **`completed`** (lowercase or agreed canonical casing locked in Wave 0 OpenAPI + DB `CHECK` constraint; recommended exact values: `'read'` and `'completed'` per `C-05`).
- **Explicit Exclusion of `"applied"` Claims:** Proposal §5 (L102) contained the phrase `"track read/applied status"`. Under binding **`C-05`**, **`"applied"` is strictly excluded** from MVP schemas, endpoints, UI copy, and admin analytics because no valid causal measurement mechanism exists to verify that a user applied a guide to their real-world spending. Reading/completion records measure **content engagement only** and must remain strictly distinct from financial behavior outcomes (`behavior_insights`, transactions, budgets, forecasts).
- **Idempotency & Ownership:**
  - `public.learning_progress` already enforces `UNIQUE (user_id, lesson_id)` (`202611190001` L239) and owner-only RLS `learning_progress_owner_all` (`202611190002` L116–119).
  - Marking a published guide `read` or `completed` must be idempotent per `(user_id, lesson_id)` (upsert owned row; transitioning `read → completed` sets `completed_at = now()`, while re-submitting `completed` preserves existing state without creating duplicates; `completed` should not silently downgrade to `read` on revisit).
  - Attempting to mark an unpublished/non-existent guide fails closed (`404 NOT_FOUND` or `422` via `"lesson unavailable"`).

---

## 12. Documentation Synchronization Matrix (Wave 0 — Not Executed Now)

| Document / Artifact | Sections / Concepts Affected | Required Synchronized Change | Dependencies | Verification Method | Blocked by Pending Decision? |
|---|---|---|---|---|---|
| **`docs/BRD.md`** (`v1.1` → `v1.2`) | `§3.2`, `§5.1`, `BR-10`, `BR-11`, `§10` | Remove quiz references (“kuis dasar”, “mengelola materi, kuis”); align business needs with Financial Capability & Decision Support while keeping `BR-12` (`FUT-01`/`FUT-02`) as post-MVP. | Proposal approval + `P5-D08` | Diff inspection + grep `quiz\|kuis` = `0` active scope hits. | **Yes (`P5-D08`)** |
| **`docs/PRD.md`** (`v1.2` → `v1.3`) | `FR-18`, `FR-19` (mark `REMOVED`), `FR-20`, `FR-21`, `FR-22`, `FR-23`, `§7`, `§8`, `§10`, `§10.1`, `§11` | Reposition PH-05; remove quizzes comprehensively; define contextual guidance + `action_target` allowlist + `read`/`completed` only (`C-05`); define non-quiz admin CMS & `C-02` privacy-hardened analytics; keep `FR-17`/`FR-24`/`FR-25` deferred. | Proposal approval; `P5-D04`, `P5-D05`, `P5-D06` | Cross-check all `FR-*` IDs preserved; `0` active quiz requirements; `C-02`–`C-05` verified. | **Yes (`P5-D05`, `P5-D06`)** |
| **`docs/TDD.md`** (`v1.2` → `v1.3`) | `§2.1`, `§2.2`, `§4.2`, `§4.6`, `§5.1`, `§6.2`, `§9.1`, `§9.2`, `§10`, `§13` | Document quiz deprecation/removal strategy (`C-01`), canonical `GET /api/v1/learning/contextual` (`C-04`), `read`/`completed` (`C-05`), `guidance_context_mappings` + `action_target` (`P5-D04`), `C-02` aggregate RPC design (`P5-D05`), and `C-03` bounded concurrency-safe rule updates (`P5-D06`). Leave `§7` PH-04 algorithm rules untouched. | `PRD` sync; `P5-D01`–`P5-D07` | Cross-check TDD §5.1 endpoint table 1:1 against `contracts/openapi.json`; verify `§7` PH-04 safeguards untouched. | **Yes (`P5-D01`–`P5-D07`)** |
| **`docs/ARCHITECTURE_TECH_STACK_SAKUVA_v1.2.md`** | `§6` (Admin aggregate RPC privacy), `§11` (backend module naming if adjusted) | Add explicit `C-02` anti-differencing & complementary-suppression requirement alongside `n >= 5`; confirm zero new layers/services. | `P5-D03`, `P5-D05` | Diff review confirming modular monolith, caller-JWT, RLS, and CLI-only migrations unchanged. | **Yes (`P5-D05`)** |
| **`contracts/openapi.json`** | `paths` (`4` quiz paths removed; `GET /learning/contextual` & `GET /admin/behavior-rules` added), `components.schemas` (`LessonDetail`, `LearningProgress`, `AdminAggregate`, `BehaviorRuleUpdate`, `7` quiz schemas removed) | Apply exact contract updates for `C-02`, `C-03` (`expected_version`, `409`), `C-04` (`GET /learning/contextual`), `C-05` (`read`/`completed` enum), `P5-D02`–`P5-D06`. | `P5-D02`–`P5-D06` | `python -m json.tool`, OpenAPI `3.1.0` `$ref` validator, operation count check (`65` ops under `P5-D02` Option A), `0` quiz paths/schemas. | **Yes (`P5-D02`–`P5-D06`)** |
| **Database Docs / Plan Reference (`C-06`)** | Future `Plan 015` (PH-05 Implementation Plan) & Wave 0 closeout note | Document `C-01` remote verification hard gate; record correction of Proposal §10.7 L308 misreference (`P5-D09` is PH-04 Gate 0 timing, not admin nav/preview) without rewriting accepted proposal history. | `P5-D01`, `P5-D09` | Traceability audit confirming `C-01` and `C-06` resolved cleanly. | **Yes (`P5-D01`, `P5-D09`)** |
| **`docs/DEVELOPMENT_ROADMAP.md`** | `L14`, `§3 PH-05`, `§4 F5-01`–`F5-03`, `§7` Change History | Synchronize PH-05 task descriptions to Financial Capability & Decision Support (keeping `PH-05` status `NOT_STARTED`, preserving `PH-04` `COMPLETE WITH LIMITATIONS`, `PH-03` `A06-01` `DEFERRED`, and `PH-06` untouched). | Wave 0 doc/contract sync + `P5-D09` | `git diff -- docs/DEVELOPMENT_ROADMAP.md`, `git diff --check`, SHA-256 baseline preservation. | **Yes (`P5-D09`)** |
| **Fixtures & Contract Parity Checks** (`contracts/fixtures/f1-02-core.json`, OpenAPI `3.1.0` parity verification scripts) | `f1-02-core.json` (unchanged); contract parity scripts checking `67` total operations (`ROADMAP §6`) | Keep `f1-02-core.json` frozen (`0` quiz hits); update OpenAPI total-op parity expectation (`67 → 65` ops under `P5-D02` Option A) during Wave 0 Gate 1 verification and future Stage 1B checks. | `P5-D02` | `f1-02-core.json` SHA-256 unchanged (`9F44C92F...`); OpenAPI `3.1.0` parity check passes with `0` unmatched live ops. | **Yes (`P5-D02`)** |

---

## 13. Synchronization Sequence and Gates

```mermaid
flowchart LR
  P14["Plan 014 Review\n& P5-D01..P5-D09 Decisions"] --> W0
  G0["Gate 0: PH-04 Validation\n(Browser Verif + Device UAT\nor Owner Disposition)"] --> IMP
  W0["Wave 0: Authorized Doc &\nOpenAPI Synchronization\n(Zero App/DB Code Edits)"] --> G1["Gate 1: Cross-Document &\nContract Consistency Review\n(C-02..C-06 Verified)"]
  G1 --> IMP["Future Plan 015:\nSeparate Explicit PH-05\nImplementation Authorization"]
  C01["C-01 Remote DB Inspection\nHard Gate (Separate Operator Auth)"] --> DROP["Future Destructive Quiz\nDB Object Removal Only"]
  IMP --> DROP
```

1. **Pre-Wave 0 — Plan 014 Approval & Decision Sign-Off:** Project Owner reviews Plan 014 and records explicit decisions on `P5-D01`–`P5-D09` (including numeric bounds in `P5-D06`, privacy schema in `P5-D05`, and explicit governance gate disposition for **Rate Limiting** and **Analytics Access Auditing** in §9.1).
2. **Gate 0 — PH-04 Validation Closeout & Disposition (Immediate Operational Priority):**
   - Verified from `docs/DEVELOPMENT_ROADMAP.md` (`2026-12-01`): PH-04 is `COMPLETE WITH LIMITATIONS` with **Stage 2 manual/live-stack browser verification (`OUTSTANDING`)** and **Stage 3 physical-device UAT (`NOT EXECUTED`)**.
   - **Hard Rule:** PH-04 implementation is **not** reopened and PH-04 forecasting safeguards (SMA-7, two consecutive 7-day windows, `>= 5` confirmed days per window, `UNKNOWN`/`INCOMPLETE` excluded, zero-baseline suppression) remain untouched.
   - Under `P5-D09` Option A (pending approval), Wave 0 documentation/contract sync may proceed after Plan 014 approval, **but zero PH-05 code or database implementation may start** until Gate 0 is closed or formally dispositioned by the Project Owner. Under `P5-D09` Option B, Wave 0 itself waits for Gate 0.
3. **Wave 0 — Documentation & Contract Synchronization (Separate Bounded Authorization):** Execute the exact file edits listed in §12 (`BRD` if `P5-D08` Option A, `PRD`, `TDD`, `ARCHITECTURE`, `contracts/openapi.json`, `DEVELOPMENT_ROADMAP.md`) with zero source-code, migration, or dependency changes.
4. **Gate 1 — Cross-Document Consistency & Contract Review:** Verify OpenAPI `3.1.0` validity, `$ref` integrity, `0` quiz endpoints/schemas, `1` canonical contextual path (`GET /api/v1/learning/contextual`), `read`/`completed` progress enum only, `C-02`–`C-06` traceability, explicit §3.1 remote deployment vs. verification separation, explicit §9.1 governance gate representation, and `PH-04`/`PH-03`/`PH-06` preservation.
5. **Future Implementation Authorization (Out of Scope for Plan 014):** Author a separate bounded PH-05 implementation plan (`Plan 015`) covering Stage 1A (local DB + pgTAP; `M-06`/`M-07` strictly aligned with `P5-D01` per §8.2 and any destructive drop gated on `C-01` `VERIFIED_PASS` per §8.3), Stage 1B (FastAPI; Admin Analytics gated on §9.1 Rate Limiting & Analytics Access Auditing governance decisions), Stage 2 (Next.js User & Admin), Stage 3 (Flutter), and Stage 4 (cross-platform QA), while maintaining strict separation between local verification, `Remote Deployment Status`, and `Remote Verification Status` (§3.1).

---

## 14. Acceptance Criteria (For Future Wave 0 Execution & Gate 1 Review)

1. **Documentation Consistency:** `PRD`, `TDD`, `ARCHITECTURE`, `DEVELOPMENT_ROADMAP.md` (and `BRD` if `P5-D08` Option A) describe the exact same PH-05 scope, task boundaries (`F5-01`/`F5-02`/`F5-03`), `P5-D01`–`P5-D09` resolutions, and exclusions (`FUT-01`, `FUT-02`, Safe-to-Spend) with zero internal contradictions.
2. **API Contract Consistency:** `contracts/openapi.json` passes JSON syntax & OpenAPI `3.1.0` `$ref` validation, matches TDD §5.1 endpoint-for-endpoint, contains exactly one canonical contextual endpoint (`GET /api/v1/learning/contextual`, `C-04`), and documents `401`/`403`/`404`/`409`/`422` error envelopes consistently.
3. **Quiz-Scope Removal From Product Docs:** Automated grep over updated `PRD`, `TDD`, `BRD` (if included), `contracts/openapi.json`, and active `PH-05` sections of `DEVELOPMENT_ROADMAP.md` confirms **`0`** active quiz requirements, endpoints, schemas, UI screens, or rebranded “self-check” equivalents (historical change-history records preserved).
4. **Database Deprecation Safety (`C-01`):** Wave 0 technical design and future Stage 1A plan explicitly enforce §3.1 (`Remote Deployment Status` vs. `Remote Verification Status`), align `M-06`/`M-07` and trigger deletion order strictly with `P5-D01` (§8.2), mandate the 9-item Remote Verification Report returning `VERIFIED_PASS` (§8.3) before any destructive drop, forbid editing `202611190001`–`0006`, and preserve `admin_audit_logs` history and shared audit triggers.
5. **Privacy Controls (`C-02`):** Synchronized `PRD`, `TDD`, `ARCHITECTURE`, and `contracts/openapi.json` enforce `n >= 5` distinct-user cohort suppression, complementary suppression against subtraction attacks, prohibition of arbitrary multi-dimensional cross-tabs, coarse fixed time windows, zero admin access to individual financial records, and explicit representation of **Rate Limiting** and **Analytics Access Auditing** as unresolved Project Owner governance gates (§9.1) prior to Stage 1B/2B Admin Analytics implementation and acceptance.
6. **Rule Governance (`C-03`):** Synchronized `PRD`, `TDD`, and `contracts/openapi.json` document owner-approved editable bounds for `BUDGET_EXCEEDED`, `HIGH_SPENDING_PACE`, and `CATEGORY_SPENDING_SPIKE`, lock structural invariants (`window_days = 7`, `min_confirmed_days = 5`, `min_current_spending_days >= 2`), and mandate optimistic `expected_version` concurrency (`409 Conflict` on mismatch) with atomic `TEXT`↔`integer` version increments.
7. **Learning Progress Semantics (`C-05`):** `LearningProgress.completion_status` is constrained strictly to `["read", "completed"]` across PRD, TDD, and OpenAPI, with zero `"applied"` claims and explicit separation from financial behavior outcomes.
8. **Roadmap Alignment & `C-06` Correction:** `DEVELOPMENT_ROADMAP.md` updates only PH-05 task descriptions (keeping `PH-05` `NOT_STARTED`), preserves `PH-04` `COMPLETE WITH LIMITATIONS` and `PH-03` `A06-01` `DEFERRED` intact, and zero misreferences to `P5-D09` carry into synchronized docs/plans.
9. **Baseline Preservation:** `contracts/fixtures/f1-02-core.json` SHA-256 (`9F44C92F...`), all `PH-01`–`PH-04` code/tests, migrations, and dependencies remain 100% untouched during Wave 0; `git diff --check` exits `0` with `0` staged files.

---

## 15. Risks, Dependencies, and Open Questions

### Risk Register
| Risk Category | Specific Risk | Mitigation |
|---|---|---|
| **Technical / Migration (`C-01`)** | Dropping quiz tables while remote Supabase (`zustwhsvmpxkqkzwmhva`) has `Remote Deployment Status = REPORTED_DEPLOYED` (`F1-03`) and `Remote Verification Status = UNVERIFIED` (`NOT INSPECTED`; `D-10` `REPORTED_UNVERIFIED`) could break unknown dependencies, misorder trigger deletion, or lose data. | Enforce §3.1 status separation, §8.2 `P5-D01`-governed `M-06`/`M-07` trigger deletion order (preserving shared audit infrastructure), and §8.3 read-only 9-item remote verification hard gate (`VERIFIED_PASS`) before any destructive SQL; prefer staged revoke-first (`P5-D01` Option B) if remote verification is delayed. |
| **Privacy (`C-02`)** | Relying on `n >= 5` alone allows differencing via total-minus-visible subtraction or sliding daily date filters; leaving Rate Limiting and Analytics Access Auditing ambiguous risks silent omission or unauthorized policy invention. | Mandate complementary suppression, fixed coarse windows (`7d`/`30d`/`ALL_TIME`), single-dimension RPCs, no exact suppressed counts, and hold **Rate Limiting** and **Analytics Access Auditing** as explicit unresolved Project Owner governance gates (§9.1). |
| **Governance (`C-03`)** | Unvalidated admin rule edits could disable single-outlier or 5-day safeguards, or concurrent PATCHes could lose updates on `TEXT` `version`. | Lock `window_days`/`min_confirmed_days`/`min_current_spending_days >= 2`, require owner-approved bounds (`P5-D06`), and enforce atomic `expected_version` (`409`). |
| **Compatibility (`C-04` / `P5-D02`)** | Existing OpenAPI parity verification scripts referencing `67` total operations (`ROADMAP §6`) will report a count mismatch once `contracts/openapi.json` changes to `65` ops unless updated concurrently. | Update parity baseline expectations explicitly at Gate 1 (`67 → 65` ops under `P5-D02` Option A) and record the new count in Wave 0 closeout evidence. |
| **Scope / UX (`C-05`, `C-06`)** | Reintroducing “applied” claims or carrying Proposal §10.7 L308’s misreference to `P5-D09` into specs could mislead implementation agents. | Enforce `read`/`completed` enum in OpenAPI (`C-05`) and track admin nav/preview separately from `P5-D09` (`C-06`). |
| **Scheduling (`P5-D09`)** | Starting PH-05 implementation before closing or dispositioning PH-04 Gate 0 would accumulate unverified live-stack debt across two phases. | Gate all PH-05 code/DB work strictly behind PH-04 Gate 0 disposition. |

### Epistemic Separation Summary
- **Confirmed Local Facts & Reported Historical Facts:** `PH-04` is `COMPLETE WITH LIMITATIONS` (`2026-12-01`) with Stage 2 browser verification `OUTSTANDING` and Stage 3 device UAT `NOT EXECUTED`; `46/67` OpenAPI ops are live (`21` PH-05 ops unimplemented, `4` quiz ops); `quiz_questions`, `quiz_attempts`, `quiz_questions_public`, `submit_quiz_lesson`, and `quiz_questions_admin_audit` exist locally (`202611190001`–`0005`) and carry `Remote Deployment Status = REPORTED_DEPLOYED` per historical `F1-03` records, while `Remote Verification Status = UNVERIFIED` (`NOT INSPECTED`; §3.1); local-only migrations `M-01`/`M-03`/`M-04`/`M-05` carry `Remote Deployment Status = NOT_DEPLOYED`; `public.write_admin_audit_from_trigger()` is shared across `learning_modules_admin_audit`, `lessons_admin_audit`, `behavior_rules_admin_audit`, and `quiz_questions_admin_audit`; `behavior_rules.version` is `TEXT not null` without optimistic locking; **Analytics Rate Limiting** and **Analytics Access Auditing** are neither implemented nor verified (§9.1); Proposal §6 L141 cites `/api/v1/guidance/contextual`, §5 L102 mentions `read/applied`, and §10.7 L308 misreferences `P5-D09`.
- **Inferences:** Removing the `4` unimplemented quiz endpoints has zero breaking impact on live clients because zero backend/web/Android callers exist today; `C-04` canonical `GET /api/v1/learning/contextual` strongly favors `P5-D03` Option A (retaining `/api/v1/learning/*`).
- **Unverified / Not Inspected Remote & Runtime Conditions:** Live remote Supabase (`zustwhsvmpxkqkzwmhva`) migration sync parity (`D-10` `REPORTED_UNVERIFIED`), remote row counts in `quiz_questions`/`quiz_attempts`/`admin_audit_logs`, remote foreign-key/view/function dependency graph (`pg_depend`/`information_schema`), remote grants/RLS policies, and remote trigger states are all **`UNVERIFIED` (`NOT INSPECTED`)** (§3.1, §8.3); Plan 014 makes zero claim that remote quiz tables contain `0` rows or zero dependencies. Live browser and physical-device behavior of PH-04 also remain unverified (`OUTSTANDING` / `NOT EXECUTED`).
- **Primary Decisions Requiring Project Owner Approval (`P5-D01`–`P5-D09`):** All nine decisions **`P5-D01` through `P5-D09`** remain strictly `PENDING_PROJECT_OWNER_DECISION` (§6).
- **Separate Unresolved Governance / Approval Gates *(Distinct from `P5-D01`–`P5-D09`; never referenced as `P5-D09`)*:** (1) **Analytics Rate Limiting Gate** (§9.1 — request limits, time windows, applicable admin scope), (2) **Analytics Access Auditing Gate** (§9.1 — auditable events, immutable non-PII storage/retention, verification evidence), (3) **Operational `behavior_rules` Min/Max Numeric Bounds** (§10.1, coordinated with `P5-D06`), and (4) **Minimum MVP Admin Navigation / Preview Scope** (decoupled from `P5-D09` per `C-06`).

---

## 16. Explicit Non-Goals

This document (`PLAN-014`) is a **planning artifact only** and explicitly does **not** authorize or execute:
- Any edits to `docs/BRD.md`, `docs/PRD.md`, `docs/TDD.md`, `docs/ARCHITECTURE_TECH_STACK_SAKUVA_v1.2.md`, `contracts/openapi.json`, `docs/DEVELOPMENT_ROADMAP.md`, `docs/proposals/PH-05_PRODUCT_SCOPE_CHANGE_PROPOSAL.md`, or any existing file.
- Any PH-05 backend, database, Next.js, Admin, or Flutter implementation.
- Any database migration creation, quiz object deprecation/removal, or remote Supabase inspection/mutation.
- Any modification to PH-04 forecasting code, rules, or fixtures.
- Any dependency installation or update (`pubspec.*`, `package*.json`, `requirements.txt`).
- Any Git staging, commit, push, reset, checkout, rebase, or branch operation.
- Any inspection, reading, hashing, or processing of `.env.local` or sensitive environment files.

**Next Step:** Project Owner review of finalized `PLAN-014` (`Rev 1`), explicit decisions on `P5-D01`–`P5-D09` plus §9.1 governance gates (**Rate Limiting** and **Analytics Access Auditing**), and separate execution authorization before executing Wave 0 documentation/contract synchronization, PH-04 Gate 0 validation, or any remote verification/implementation step. *(No further documentation revision cycle applies to `PLAN-014`.)*
