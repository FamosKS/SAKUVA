# F1-02 Core Data Contract and Fixtures

**Plan ID:** 004  
**Revision:** 0  
**Status:** COMPLETED  
**Task:** F1-02 — Agree core data model, API contract, and synthetic fixtures  
**Priority:** P0

## Objective and expected outcome

Create the minimum shared, machine-readable contract and deterministic synthetic fixtures needed to unblock F1-03 through F1-06. Preserve the existing SAKUVA product scope and technical architecture; do not implement application or database behavior.

## Exact files in scope

- **Create:** `contracts/openapi.json` — OpenAPI contract using the routes and conventions already specified in the TDD; define the minimum request/response and reusable schemas for the MVP entities listed below.
- **Create:** `contracts/fixtures/f1-02-core.json` — fictional, deterministic records and scenario variants for validating the core model and forecast/tracking data rules.
- **Modify only when implementation evidence warrants it:** `docs/DEVELOPMENT_ROADMAP.md` — update F1-02 status, verification, current position, and change history; identify F1-03 as next only if F1-02 is verified complete.

No other files are authorized by this plan.

## Governing documents

- `AGENTS.md` and `.github/copilot-instructions.md` — repository safety, architecture, and approval rules.
- `docs/PRD.md` — product requirements and priorities.
- `docs/TDD.md` — core entities, routes, API conventions, and data/forecast invariants.
- `docs/ARCHITECTURE_TECH_STACK_SAKUVA_v1.2.md` — platform boundaries and authentication/RLS design.
- `docs/AI_AGENT_OPERATIONS_v1.2.md` — Supabase operational constraints.
- `docs/DEVELOPMENT_ROADMAP.md` — F1-02 scope and actual progress state.

## Bounded contract coverage

Define only the shared fields, relationships, and request/response structures needed for the initial MVP implementation:

- Profile and consent; financial periods and categories.
- Income and expense records; budgets, including the absence of a budget where none is configured.
- Daily tracking and summaries; behavior insights; qualified forecast outputs.
- Learning modules, lessons, quizzes, attempts/progress.
- Trusted administrative role representation and audit requirements.

Represent caller authentication, ownership, and admin authorization consistently with the existing architecture: Supabase Auth supplies the caller identity; ownership comes from verified `sub`; admin status comes from trusted `app_metadata`; user-owned data remains subject to RLS. Keep amounts as integer Rupiah, transaction dates as dates, and system timestamps time-zone aware. Preserve the documented confirmed-observation and no-double-counting rules.

Fixtures must include normal fictional income/expense records and multiple categories; configured and unconfigured budgets; complete and incomplete tracking; mutually exclusive summary-only/detail-only variants for a date; and sufficient/insufficient forecast observations. Include relevant insight, learning, consent, admin-role, and audit examples only to exercise the declared schemas. Use synthetic identifiers and data exclusively.

## Minimal implementation steps

1. Reconcile the listed requirements against the governing documents. Define only fields, relationships, enums, and routes supported there; do not add future P1/P2 functionality.
2. Create the OpenAPI contract with reusable schemas, the minimum existing-TDD request/response operations needed by F1-03 through F1-06, bearer-caller security, and explicit ownership/admin boundaries.
3. Create deterministic fixtures that exercise every required scenario and maintain valid references between related records. Keep summary/detail alternatives separate so they cannot be counted together.
4. Validate JSON syntax, OpenAPI structure/references, required entities and fields, fixture references, and the specified tracking/forecast scenarios without adding dependencies.
5. If evidence supports a status change, update only the F1-02 roadmap entries and record actual checks/results. Leave F1-02 `BLOCKED` if a material issue prevents a valid contract; do not mark it `COMPLETED` without verification.

## Dependencies and material decisions

- Depends on the existing PRD, TDD, architecture, and the roadmap's F1-02 entry; no prior application implementation is required.
- The TDD uses database field `note` while its expense request example uses API field `description`. Reconcile the cited definitions before freezing the contract; if the intended mapping is not clear from those sources, stop and request the owner's decision rather than silently selecting or changing semantics.
- Do not infer forecast thresholds, consent policy, or new API routes beyond what the governing documents specify. Record any other material conflict and pause for the owner's decision.

## Verification requirements

- Parse both JSON files successfully (for example, `python -m json.tool contracts\openapi.json` and `python -m json.tool contracts\fixtures\f1-02-core.json`).
- Validate the OpenAPI version, required paths and component references; validate that the contract contains each in-scope entity, ownership/security constraints, and required numeric/date/time types.
- Check fixture referential integrity and confirm all required scenarios are represented, including absence of an unconfigured budget, separate summary/detail alternatives, and both forecast sufficiency states.
- Check consistency with the architecture and TDD, then record exact commands and observed results in the roadmap. Do not install dependencies or claim unrun checks passed.

## Explicit exclusions

- No Plan 002 work, application source code, generated client, backend service, or database migration.
- No dependency changes, new migration system, deployment, remote/production operation, commit, or push.
- No new roadmap; the existing roadmap may only be updated as expressly listed above. No PRD, TDD, architecture, governance, or other explanatory-document changes.
- No future P1/P2 features or expansion of existing API routes and business rules.

## Rollback approach

If F1-02 is not approved, make no implementation changes. After approval, if the contract or fixtures cannot be reconciled with authoritative requirements, stop, preserve the work for review, record the blocker in the roadmap only if its state has changed, and do not revert unrelated or pre-existing files. Any removal or replacement of these artifacts requires owner direction.

## Approval

- **Decision:** APPROVED — Plan 004, Revision 0.
- **Approver:** Project owner.
- **Recorded:** 2026-11-11; time and time zone unavailable.
- **Evidence:** Explicit approval in the current interaction: “Approve Plan 004 Revision 0”.
- **Implementation status:** Completed and committed in `2aa090c` (`contracts/openapi.json`, `contracts/fixtures/f1-02-core.json`, `docs/DEVELOPMENT_ROADMAP.md`); reconciled under Plan 010 Revision 3 on `2026-11-23`.

## Revision history

| Revision | Date | Status | Change |
|---|---|---|---|
| 0 | 2026-11-11 | APPROVED | Initial plan presented and explicitly approved by the project owner; scope unchanged. |
| 0 closeout | 2026-11-23 | COMPLETED | Reconciled status with committed F1-02 artifacts (`2aa090c`) and passing JSON validation under Plan 010 Revision 3. |
