# SAKUVA — Repository Agent Instructions

These are the repository-level instructions for contributors and GitHub Copilot Agent Mode in VS Code. Follow them together with the current project documents referenced below. Keep changes consistent with the existing `docs/AGENTS.md` and `docs/copilot-instructions.md`; do not copy those documents wholesale or create another instruction file unless the project owner requests it.

## 1. Project identity and objectives

SAKUVA (“Uangmu, Lebih Terarah.”) helps young people, especially students aged 17–20, record and understand their allowance and personal finances. The six-week MVP combines low-friction manual tracking, explainable financial behavior insights, modest cashflow/budget forecasts, and contextual financial learning. It is not a bank, payment product, or professional financial adviser.

## 2. Documentation authority and conflicts

Use the repository's current Markdown documents as the source of project requirements:

- [BRD](docs/BRD.md) — business goals, user groups, scope, and business acceptance.
- [PRD](docs/PRD.md) — product behavior, functional requirements, and priorities.
- [Architecture and tech stack](docs/ARCHITECTURE_TECH_STACK_SAKUVA_v1.2.md) — platform boundaries and locked architecture.
- [TDD](docs/TDD.md) — data/API design, algorithms, security, testing, and delivery details.
- [Start Here](docs/START_HERE_SAKUVA_v1.2.md) — project orientation and kickoff.
- [Agent operations](docs/AI_AGENT_OPERATIONS_v1.2.md) — agent handoff, Supabase safety, and completion reporting.
- [Agent rules reference](docs/AGENTS.md) and [Copilot instructions reference](docs/copilot-instructions.md) — existing agent guidance.

Use the BRD for business intent, the PRD for user-visible requirements and priority, the architecture document for system boundaries, and the TDD for technical implementation detail. If these documents disagree on a requirement or architecture, stop, identify the conflicting statements and document sections, and ask the project owner which to follow. Do not silently choose, infer a new design, or treat existing code as approval to change the baseline. Do not assume referenced Word documents are present when the current Markdown source is available.

## 3. Architecture governance

- Preserve the documented modular-monolith design: Flutter/Dart Android client; Next.js/TypeScript web and admin clients; Python FastAPI domain API; Supabase Auth and PostgreSQL.
- Use `supabase_flutter` for Flutter authentication. Domain operations go through FastAPI; FastAPI verifies the caller and forwards that caller's token to Supabase Data API/PostgREST so RLS remains effective.
- Supabase PostgreSQL is the source of truth. Supabase CLI migrations are the schema-change workflow; do not add Alembic or another migration system.
- Keep API routers thin, business rules in services, and persistence behind repositories/data clients. Do not add microservices, queues, or alternate data paths for the MVP without approval.
- Do not impose a new Flutter state-management library: the TDD leaves the final choice to the team. Follow the established project pattern or request a decision if one is needed.

## 4. Flutter and Dart standards

- Follow the repository's null-safe Dart SDK constraint (`^3.13.2`), `analysis_options.yaml`, and existing Flutter/Dart patterns.
- Format changed Dart files with `dart format`; keep `flutter analyze` clean for changes introduced by the task.
- Prefer small, composable widgets and keep presentation, state, API access, and domain calculations separated in the project's established structure.
- Reuse existing theme and design tokens; do not introduce arbitrary colors, duplicate state-management approaches, or unnecessary abstractions.
- Preserve behavior on supported platforms. Do not add a package merely to avoid a small, well-supported implementation using existing APIs.

## 5. Backend and database governance

- Use Supabase Auth as the identity/session provider. Do not create app-owned password storage, custom token issuance, or FastAPI sign-in/register/refresh/logout flows.
- Verify JWT signature and the required claims (issuer, audience, expiry, subject, and role) before protected work. Derive ownership only from the verified `sub`; never authorize from a client-supplied user ID.
- Use trusted `app_metadata.role` for admin authorization, never user-editable `user_metadata`.
- Enable and test RLS for every exposed user-owned table. Scope rows to `auth.uid()` and enforce ownership in the API as well.
- Use request-scoped PostgREST authorization. Never share mutable caller authorization headers between requests or use a service-role/secret key for routine user operations.
- Put every schema change in `supabase/migrations/`, test locally with `supabase db reset`, and use synthetic seed data. Never modify production schema directly or push a remote migration without review and explicit approval from the designated operator.
- Keep money in integer Rupiah (not floating point), transaction dates as dates, and system timestamps with time zone, as specified by the TDD.

## 6. Financial Behavior Intelligence Engine

- Keep behavior rules configurable, versioned, explainable, and covered by tests. Preserve the documented MVP rules: budget exceeded, high spending pace, and category spending spike.
- Show the metric, threshold, applicable period, analysis time, and non-judgmental explanation for each insight.
- Guard zero or missing budgets, insufficient history, and zero baselines. Do not infer a long-term behavior change from one unusual transaction.
- Do not change formulas, rule thresholds, or lifecycle semantics without an approved requirement and corresponding tests/documentation.

## 7. Predictive Cashflow and Budget Forecasting

- Use the documented SMA-7 and consecutive-window trend approach. Windows are seven completed calendar days before the `as_of_date`.
- Only confirmed observations contribute to the moving average: COMPLETE uses detail transactions, NO_SPENDING is zero, and DAILY_SUMMARY uses its aggregate. UNKNOWN and INCOMPLETE are missing observations, not zero-spending days.
- Never count a daily summary and detailed transactions for the same date together. A conflicting source must fail closed and be reported as invalid data.
- Fewer than five confirmed days in the current window means INSUFFICIENT; the prior window also needs at least five confirmed days for a trend comparison. A zero previous average is a NEW_BASELINE, not a percentage trend.
- Label results as estimates and disclose data quality, `as_of_date`, algorithm version, and assumptions. Do not promise certainty or include unrecorded future income.
- Safe-to-Spend is available only from an explicitly configured flexible budget; it is not the user's account balance or a guarantee of affordability.

## 8. UI/UX consistency

- Follow SAKUVA's documented semantic tokens and Flutter Material 3 theme. Use Deep Forest, Fresh Mint, Warm Amber, and Dark Neutral through the theme rather than scattering hard-coded colors.
- Distinguish actual values from forecasts with labels and visual treatment, not color alone. Communicate insufficient or incomplete data clearly.
- Use supportive, non-judgmental language. Do not shame users for spending or missed tracking.
- Avoid unnecessary nested cards; preserve clear hierarchy, readable Rupiah amounts, accessible contrast, and practical touch targets (44 logical pixels where practical).
- A transaction template is only a suggestion. The user must confirm the amount/category and explicitly save every transaction.

## 9. Security and privacy

- Never put secrets, database passwords, JWT secrets, access/refresh tokens, or personal financial data in source, logs, screenshots, documentation, prompts, or Git. Use local ignored environment files and placeholders in examples.
- Do not expose individual transactions, descriptions, or balances to admins. Admin analytics must be aggregates only, with the documented minimum cohort suppression (`n >= 5`) where disclosure could be inferred.
- Minimize personal data and respect consent requirements, including review of appropriate consent for users under 18 before real-user pilots.
- Use synthetic financial data in development, tests, demos, and screenshots. Do not weaken RLS or ownership checks to unblock a feature.

## 10. Testing and quality assurance

- Add or update tests for each changed behavior, calculation, permission boundary, and migration. Include edge cases and user-isolation checks where relevant.
- For Flutter changes, run `dart format` on changed Dart files, `flutter analyze`, and the relevant `flutter test` targets. Run broader checks when the change warrants them.
- For schema changes, run `supabase db reset` locally and test RLS/constraints; for Behavior and Forecast changes, compare results with deterministic fixtures/manual calculations.
- Report the exact commands run and their actual outcomes. State clearly when tests were not run; never claim an unexecuted check passed.

## 11. Dependency management

- Prefer the SDK and dependencies already present. Add a dependency only when it is necessary, compatible with the locked architecture, and justified by the task.
- Check maintenance, compatibility, security, licensing, and whether an existing package already solves the need before proposing a new package.
- Make dependency changes through the package manager and preserve the repository's lockfile policy; do not hand-edit generated lockfiles.

## 12. Git conventions

- Inspect the working tree and relevant history before changing files. Preserve unrelated user changes and keep the diff focused.
- Use clear, task-scoped commits consistent with repository history when a commit is requested or agreed. Do not rewrite shared history or force-push.
- Do not commit secrets. Do not push, deploy, or apply remote database changes without explicit approval.

## 13. Agent operational rules

- Treat this root `AGENTS.md` as the repository-level instruction for GitHub Copilot Agent Mode in VS Code. Use supported repository instructions only; do not assume undocumented Copilot capabilities.
- Read the relevant BRD, PRD, TDD, architecture, and agent-operation guidance before a cross-cutting change. Inspect current code and local changes before editing.
- Work on one bounded task with clear acceptance criteria. Make surgical changes and avoid unrelated refactors.
- If instructions, requirements, or implementation evidence conflict, report the specific conflict and pause for the project owner's decision.
- Do not request secrets in chat or ask users to paste `.env` contents. Do not modify authoritative documentation to justify an implementation; propose related documentation updates when a behavior change is approved.
- TDD §17 calls for both root `AGENTS.md` and `.github/copilot-instructions.md`. The Copilot instruction file now exists and complements this shared guidance; do not assume a particular Copilot session loaded it unless verified.

## 14. Definition of Done

A task is done when:

- The change meets its agreed acceptance criteria and preserves unrelated behavior.
- Relevant tests, analysis, and builds have been run where available; actual results and unrun checks are stated.
- Security, ownership, privacy, and financial calculation invariants remain intact.
- Necessary documentation updates are made only when authorized and are consistent with the source documents.
- The final report lists changed files, decisions, checks and outcomes, known limitations, and any manual verification needed.

## 15. Scope control and approvals

- Protect the six-week MVP: prioritize manual income/expense tracking, periods and budgets, daily check-in/summary, explainable behavior insights, qualified SMA/trend forecasts, contextual learning, and aggregate-only admin analytics.
- Keep savings goals and simple what-if simulation behind core stability and the documented priority. Bank/e-wallet integrations, SMS reading, OCR, voice input, ML/GenAI financial advice, payments/transfers, and complex gamification are outside the MVP.
- Do not expand scope, alter an architecture boundary, change engine formulas or privacy/ownership rules, introduce a new migration/dependency system, or make production/remote changes without explicit owner approval.
- When a request is ambiguous, requirements conflict, or a proposed change affects data/security/financial behavior materially, pause and ask the project owner before implementing.

## 16. Mandatory plan approval governance

These are natural-language agent instructions, not technically enforced controls. They do not guarantee compliance and do not replace tool permissions, organizational policy, platform safeguards, or required human operator controls.

### Plan before artifact changes

- Read-only inspection and analysis may proceed without approval.
- Before creating, modifying, deleting, or restructuring any project artifact, create a dedicated Markdown Plan File under `plans/` with a unique sequential ID and the required scope, files, steps, dependencies, risks, tests, and acceptance criteria.
- Creating the dedicated Plan File and revising the current Plan File are exempt from recursive planning. This exemption permits changes to that Plan File only; it does not authorize unrelated artifact changes.
- After presenting a plan, stop. Do not implement until the project owner explicitly approves the exact Plan ID and the revision presented for approval. Silence, ambiguous responses, unrelated messages, or approval of another plan are not approval. Approval applies only to the plan's explicitly stated scope. Each new task requires its own plan.
- Record approval evidence in the Plan File: Plan ID, revision, owner decision, date/time and time zone when available, and the explicit approval wording or a faithful concise quotation. Do not infer or fabricate approval evidence.

### Scope changes, lifecycle, and revocation

- Implement only the approved plan scope. A material change to objectives, deliverables, affected files/systems, behavior, architecture/data/security boundaries, risks, or required authorization requires updating the plan, returning it to `PENDING_APPROVAL`, and obtaining renewed explicit approval for that Plan ID before proceeding. If uncertain, treat the change as material and stop.
- Use the plan lifecycle statuses defined in the current approved Plan 001. Status alone does not grant authorization. Keep revision history and record progress, actual files, verification results, deviations, blockers, and closeout in the Plan File.
- If approval is explicitly revoked for the exact Plan ID, stop implementation and consequential operations immediately. Record the revocation and repository state, preserve partial work, and do not automatically revert or clean up. Resume only after explicit renewed approval of the current plan revision or approval of a new plan.

### Operational authorization is separate

- Plan approval authorizes only the described bounded task. It does not by itself authorize a consequential operation or override existing operator rules.
- Destructive operations, dependency changes, database migrations, and security-sensitive modifications require separate explicit operation-specific authorization, even when mentioned in an approved plan.
- Commits, pushes, branch changes, deployments, remote/production operations, and privileged credential use must be within approved plan scope and have any separately required operational authorization. Never commit, push, deploy, or perform remote database operations without the relevant explicit authorization.

### Repository and Git safety

- Before any write, inspect repository root, current branch and commit where available, and `git status --short`. Identify and preserve existing staged, unstaged, and untracked work; never treat it as permission to edit, stage, or discard that work.
- Reconfirm target paths and plan scope before editing. Use narrow changes; never use broad staging or destructive reset, checkout/restore, cleanup, deletion, or force-push commands to hide or discard unrelated work.
- Stage only explicitly authorized files if staging is authorized. Inspect status and diffs before and after Git operations. Stop if unexpected concurrent changes affect a target file.
- If a required authorization or owner decision is missing, stop and record the blocker rather than proceeding.
