# Plan 003: SAKUVA Development Roadmap

**Status:** `COMPLETED`  
**Plan ID:** `003`  
**Revision:** `0`  
**Created:** 2026-11-11  
**Approval required from:** Project owner  
**Implementation authorization:** Plan 003 Revision 0 was explicitly approved for its stated scope; no commit or branch change is authorized

## 1. Objective and motivation

Create one centralized, practical development progress document at `docs/DEVELOPMENT_ROADMAP.md`. It will give future project contributors a current view of the SAKUVA development phases, task status, dependencies, verification evidence, blockers, and next action without replacing or duplicating the PRD or TDD.

The roadmap is a tracking artifact, not a new product or technical requirements source. `docs/PRD.md` remains authoritative for product scope and behavior; `docs/TDD.md` and `docs/ARCHITECTURE_TECH_STACK_SAKUVA_v1.2.md` remain the technical references.

## 2. Scope

### In scope

- Create only `docs/DEVELOPMENT_ROADMAP.md`.
- Summarize the project objective, product scope, platforms, core technical components, and reference documents using current authoritative Markdown sources.
- Record the six development phases derived from the PRD analysis and the TDD's six-week task breakdown.
- For each phase, document its objective, features/modules, implementation tasks, dependencies, deliverables, acceptance criteria, Definition of Done, priority, and evidence-based status.
- Provide task tracking with the exact statuses `NOT_STARTED`, `IN_PROGRESS`, `BLOCKED`, and `COMPLETED`, plus task IDs, dependencies, notes, and verification results.
- Include the current development position, tests and verification records, blockers, and a concise change history.
- Establish maintenance guidance so future roadmap updates are incremental and evidence-based.

### Out of scope

- Any source-code, configuration, dependency, database, migration, or existing documentation changes.
- Any changes to `AGENTS.md`, `.github/copilot-instructions.md`, Plan 001, Plan 002, or other governance artifacts.
- Implementing product or technical work, changing product requirements, or adding requirements not supported by the PRD/TDD.
- Git commits, staging, pushes, branch changes, deployment, or remote operations.
- Creating any artifact other than this Plan File during preparation, or other than the single roadmap file during an approved implementation.

## 3. Files and artifact boundaries

| Path | Planned action | Responsibility |
|---|---|---|
| `docs/DEVELOPMENT_ROADMAP.md` | Create, only after explicit approval of Plan 003 Revision 0 | Central development phases, task tracker, current position, verification records, blockers, and change history |
| `docs/PRD.md` | Read only | Product requirements, feature scope, priorities, and acceptance criteria |
| `docs/TDD.md` | Read only | Technical design, testing strategy, phase sequencing, and six-week work breakdown |
| `docs/ARCHITECTURE_TECH_STACK_SAKUVA_v1.2.md` | Read only | Locked architecture and component boundaries |
| Repository implementation files | Read only as needed | Determine actual progress; do not modify |

No other files are authorized for modification by this plan.

## 4. Proposed roadmap phases

These are the six phases from the completed PRD analysis, aligned with the TDD's six-week sequence. They do not add product scope. Priorities refer to PRD priorities: P0 essential MVP, P1 after core stability, P2 outside the six-week MVP.

The phase descriptions define roadmap content only. Plan 003 authorizes creation of the roadmap document after approval; it does not authorize implementation of the product work listed in those phases.

| Phase | Objective and implementation tasks | Dependencies | Deliverables and acceptance / Definition of Done | Priority | Roadmap status |
|---|---|---|---|---|---|
| **PH-01 — Foundation and contracts** | Establish local Supabase/CLI workflow, core schema and RLS; scaffold FastAPI with caller-token verification and PostgREST access; scaffold Flutter and Next.js applications; agree the data model, API contract, and synthetic test data. | None; agree API contract and data model before parallel integration. | Authenticated foundations and synthetic local data; migrations reset and test locally; API contract, data ownership, and RLS expectations recorded. Done when client/backend foundations and contracts are ready to support core flows. | P0 foundation | Set from implementation-time evidence; otherwise `NOT_STARTED` |
| **PH-02 — Core financial management** | Implement profiles/consent, financial periods, categories, income/expense CRUD, quick entry and transaction suggestions, budgets, and user dashboards on Android and web. | PH-01 contracts, schema, and authentication. | Users can manage periods, transactions, and budgets; templates require explicit confirmation; balances and totals are consistent across clients. Done when the documented core financial flows and ownership checks pass. | P0 (PRD FR-01–FR-12) | Set from implementation-time evidence; otherwise `NOT_STARTED` |
| **PH-03 — Daily tracking and behavior insights** | Implement daily check-in, daily summaries and safe summary/detail replacement, configurable over-budget/high-spending-pace/category-spike rules, and insight details. | PH-02 transaction, period, category, and budget data. | No double counting; unknown days are not zero; rule results and explanatory insight fields pass deterministic tests. Done when tracking-state and supported behavior-rule cases are verified. | P0 (PRD FR-07–FR-09, FR-13–FR-14) | Set from implementation-time evidence; otherwise `NOT_STARTED` |
| **PH-04 — Forecasting** | Implement SMA-7, confirmed-day eligibility and data quality, current/prior window trend, spending/balance projections and eligible cash runway; integrate Android and web forecast views. | PH-03 daily completeness and expense observations. | Results match deterministic fixtures, use only qualified observations, disclose estimate/data quality/date/assumptions, and report insufficient data explicitly. Done when forecast edge cases and actual-versus-projection presentation are verified. | P0 (PRD FR-15–FR-17) | Set from implementation-time evidence; otherwise `NOT_STARTED` |
| **PH-05 — Learning, admin, and cross-platform integration** | Complete microlearning, simple quizzes and contextual mapping; admin content/quiz and permitted rule management; audit records and aggregate analytics; integrate user/admin flows and cross-platform synchronization. | Stable rule keys and authenticated API/role model; forecast/data-quality results where displayed. | Learning and admin flows work; admin access remains aggregate-only for financial data; cross-platform and role behavior is verified. Done when content, rule authorization/audit, cohort privacy, responsive behavior, and integrated flows pass their checks. | P0 (PRD FR-18–FR-23) | Set from implementation-time evidence; otherwise `NOT_STARTED` |
| **PH-06 — Stabilization and release readiness** | Resolve defects; run security, regression, device/responsive and UAT checks; validate migrations and backup/restore procedures; prepare APK/web/demo release materials and documentation. | PH-01 through PH-05. | Agreed acceptance and release checks pass or outstanding failures are explicit; ownership, admin privacy, calculations, client consistency, and performance targets are verified as applicable. Done when the release-readiness evidence and limitations are recorded. No deployment is authorized by this plan. | P0 release gate | Set from implementation-time evidence; otherwise `NOT_STARTED` |

### Priority mapping

- **P0:** PRD FR-01–FR-23, spanning PH-01 through PH-06: authentication and consent; financial periods and tracking; quick input and templates; daily status and summaries; categories and budgets; dashboards; behavior insights; qualified forecasts and data quality; conditional Safe-to-Spend; learning, quizzes, contextual mapping; admin content/rules and aggregate analytics.
- **P1:** Savings goals and what-if purchase simulation (PRD FR-24–FR-25), only after core stability and only if the product owner authorizes that implementation scope.
- **P2:** Voice/OCR/import and bank/e-wallet integrations (PRD FR-26–FR-27), outside the six-week MVP.

P1/P2 items are recorded as prioritization context only. This plan does not authorize implementation of those features.

## 5. Implementation tasks for this plan

All tasks below are gated on explicit approval of Plan 003 Revision 0. No work starts while this plan is `PENDING_APPROVAL`.

### Task 003-T1 — Establish evidence-based starting position

- **Status:** `COMPLETED`
- **Description:** Read the current PRD, TDD, architecture reference, repository status, and relevant implementation file structure. Record only progress supported by repository evidence; do not infer completion from the proposed schedule.
- **Dependencies:** None.
- **Implementation notes:** Read-only inspection. Preserve all pre-existing work. If actual repository evidence conflicts with source documents, report the discrepancy rather than resolving it by assumption.
- **Verification result:** Inspected the repository state and relevant app/test files. `lib/main.dart` and `test/widget_test.dart` are the default Flutter counter scaffold; no `supabase/` directory, FastAPI project, or Next.js project was found. The existing Flutter widget test was not run.

### Task 003-T2 — Create the centralized roadmap

- **Status:** `COMPLETED`
- **Description:** Create `docs/DEVELOPMENT_ROADMAP.md` with the project overview; all six phases; objectives, modules, tasks, dependencies, deliverables, acceptance and DoD criteria; task priorities and exact status vocabulary; evidence-based current position; verification records; blockers; change history; and maintenance rules.
- **Dependencies:** 003-T1.
- **Implementation notes:** This is the only project artifact authorized to be created by Plan 003. Do not copy entire PRD/TDD sections or add unsupported requirements. Initial statuses must reflect inspected repository evidence. If no task is demonstrably in progress, say so and identify the next actionable task rather than implying work has started.
- **Verification result:** Created `docs/DEVELOPMENT_ROADMAP.md` with the project overview, six phases, PRD priorities, task tracker, current position, verification records, blockers, and maintenance/history sections.

### Task 003-T3 — Review roadmap coverage and scope

- **Status:** `COMPLETED`
- **Description:** Check the new roadmap against this plan and the PRD/TDD sources, confirm phase and priority coverage, verify that statuses and current-position claims are evidence-based, and inspect the diff for scope compliance.
- **Dependencies:** 003-T2.
- **Implementation notes:** Markdown review only; no unrelated formatting or documentation changes. Do not stage or commit files.
- **Verification result:** Manually reviewed the roadmap against Plan 003 and the PRD/TDD breakdown. PowerShell structure check passed for all six phase headings, P1/P2 backlog IDs, required status tokens, required sections, and allowed tracker statuses. A PowerShell `Test-Path` check passed for every linked project reference. `git status --short` showed the roadmap addition alongside pre-existing untracked paths; no source, governance, dependency, database, or other documentation file was changed. No application tests/build were run for this documentation-only task.

## 6. Dependencies

- PRD v1.2 is the source for product objectives, functional requirements, priorities, and MVP acceptance.
- TDD v1.2 and the architecture document are the sources for technical sequencing, platform boundaries, testing guidance, and the six-week implementation breakdown.
- The repository state at implementation time determines actual task statuses and the current development position.
- Plan 001's approval workflow requires explicit approval of this exact Plan ID and revision before implementation. This preparation request authorizes creating Plan 003 only; it is not implementation approval.

Plan 002 remains a separate, pending plan and is not a dependency or part of this scope.

## 7. Risks and mitigations

| Risk | Mitigation |
|---|---|
| Roadmap statuses are mistaken for actual progress | Inspect the repository at implementation time; require verification evidence before marking a task `COMPLETED`. |
| Roadmap duplicates or drifts from PRD/TDD | Keep it concise, link to authoritative documents, and avoid redefining product or technical requirements. |
| Planned TDD sequencing is mistaken for work already performed | Distinguish planned schedule from actual status; record phases as not started unless repository evidence supports another status. |
| Scope expands into implementation or governance | Limit changes to `docs/DEVELOPMENT_ROADMAP.md`; stop and seek a separately approved scope for any additional artifact or work. |
| Tests are claimed without execution | Record exact verification performed and its outcome; explicitly identify unrun checks. |

## 8. Verification strategy and acceptance criteria

### Verification strategy

- Before editing, re-check Plan 003's approval evidence, exact scope, repository root, branch, commit, and `git status --short`.
- Compare roadmap phases and priorities against PRD functional requirements and the TDD phase breakdown.
- Validate that task statuses use only `NOT_STARTED`, `IN_PROGRESS`, `BLOCKED`, or `COMPLETED`.
- Review each `COMPLETED` status against recorded verification evidence; do not mark unverified work complete.
- Check that current position, blockers, and next action reflect observed repository state.
- Inspect the final diff and `git status --short`; confirm only `docs/DEVELOPMENT_ROADMAP.md` was created and no pre-existing work changed.
- No application tests are expected for a documentation-only deliverable. Run a Markdown-specific check only if an existing repository tool is available and relevant; report checks not run.

### Acceptance criteria

- Exactly one deliverable is created: `docs/DEVELOPMENT_ROADMAP.md`.
- It contains the six phases listed in Section 4 with objectives, work, dependencies, deliverables, acceptance criteria, Definition of Done, and evidence-based status.
- It traces P0/P1/P2 context to PRD priorities without authorizing future-feature implementation.
- Its tracker provides task IDs, descriptions, exact status values, dependencies, implementation notes, and verification results.
- It clearly states the actual current phase/task, last completed task if evidenced, pending tasks, blockers, and immediate next action; it does not invent progress.
- It records performed and outstanding verification accurately and includes a concise chronological change history and update rules.
- The roadmap does not replace or contradict the PRD, TDD, architecture, or existing governance.
- No source code, existing governance file, unrelated documentation, dependency, database, or remote environment is changed; only the approved roadmap is created. This Plan File is updated solely for required approval, progress, and closeout records. No Git commit is made.

## 9. Approval and authorization record

- **Preparation authorization:** The project owner initially authorized preparing Plan 003 only and prohibited creating the roadmap before review, modifying governance, implementing Plan 002, changing source code, or committing. Subsequent explicit approval is recorded below.
- **Plan implementation approval:** APPROVED by the project owner for Plan 003 Revision 0 only.
- **Plan ID and revision presented:** `003`, Revision `0`.
- **Decision / approver / date:** Project owner; approved 2026-11-11 (+07:00; exact time not available in the recorded response).
- **Approval evidence:** The owner selected `approve_plan_003_revision_0` in response to a request explicitly asking whether to approve Plan 003 Revision 0 for the stated scope.
- **Current-branch consent:** The owner selected `authorize_master_edit` after being told the workspace was on `master`; this authorizes the scoped edit in the current branch without switching branches or creating a worktree.
- **Implementation authorization:** Approved only for creating `docs/DEVELOPMENT_ROADMAP.md` as described in this Plan File. No commit, branch change, deployment, or other operation is authorized.

## 10. Current position and change history

- **Current plan status:** `COMPLETED`.
- **Current task:** None; approved scope is complete.
- **Last completed task:** 003-T3 — roadmap coverage and scope verified.
- **Pending tasks:** None in Plan 003.
- **Blockers:** None for the approved scope.
- **Immediate next action:** Future roadmap updates follow the maintenance rules and require applicable approval under existing governance.
- **Files changed:** Created `docs/DEVELOPMENT_ROADMAP.md`; updated this Plan File for approval evidence and progress/closeout only.
- **Git activity:** Read-only status inspection; no staging, commit, branch change, push, or deployment.

| Revision | Date | Status | Summary |
|---|---|---|---|
| 0 | 2026-11-11 | `PENDING_APPROVAL` | Created Plan 003 with scope limited to the single development roadmap document. Preparation was authorized; implementation remains unapproved. |
| 0 | 2026-11-11 | `APPROVED` → `IN_PROGRESS` | Owner approved Plan 003 Revision 0; owner separately consented to the bounded edit in the current `master` worktree. Implementation started within scope. |
| 0 | 2026-11-11 | `COMPLETED` | Created and verified the single roadmap deliverable. No application tests were run; no commit or out-of-scope change was made. |
