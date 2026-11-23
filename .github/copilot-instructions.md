# SAKUVA — GitHub Copilot Repository Instructions

These repository-wide instructions apply to GitHub Copilot requests in this repository where the active Copilot surface supports `.github/copilot-instructions.md`. Follow them together with the root [`AGENTS.md`](../AGENTS.md) and the current Markdown project documents. This file complements, and must remain consistent with, the shared agent rules; it does not replace them.

## Project authority and safety

- Treat the current Markdown BRD, PRD, TDD, architecture, and agent-operations documents as authoritative SAKUVA sources. Legacy `.docx` references in existing documentation are preserved as historical references; do not assume those files exist or silently rewrite the references.
- Preserve the documented SAKUVA stack, product scope, financial invariants, security, and privacy requirements in root `AGENTS.md` and the referenced project documents.
- If instructions or requirements conflict, identify the exact sources and stop for the project owner's decision. Do not rely on a presumed instruction-file precedence order.
- Markdown instructions guide Copilot behavior; they do not technically guarantee compliance or replace tool permissions, organizational policy, platform safeguards, or required human operator controls.

## Mandatory plan approval workflow

- Read-only inspection and analysis are allowed without approval.
- Before creating, modifying, deleting, or restructuring any project artifact, prepare a dedicated Markdown plan in `plans/` with a unique sequential ID and the required objectives, scope, affected files, steps, dependencies, risks, testing strategy, and acceptance criteria.
- Creating that dedicated Plan File and revising the current Plan File are exempt from recursive planning. The exception authorizes edits to the relevant Plan File only; it does not authorize unrelated artifact changes.
- After presenting the plan, stop and wait for explicit project-owner approval naming the exact Plan ID and the revision presented. Silence, ambiguous responses, unrelated messages, or approval of a different plan are not approval. Approval applies only to the specified scope; every new task needs its own plan.
- Record approval evidence in the Plan File; do not infer approval from a status label or an agent's summary.
- Implement only the approved scope. A material change to objectives, deliverables, affected files/systems, behavior, architecture/data/security boundaries, risks, or required authorization requires a revised plan and renewed approval for that Plan ID before proceeding. If uncertain, stop and seek approval.
- Follow the plan lifecycle and revision-tracking rules in the current approved Plan 001. Record implementation progress, actual files, verification results, deviations, blockers, and completion state in the plan.
- If the owner explicitly revokes approval for the exact Plan ID, stop immediately, record the revocation and repository state, preserve partial work, and do not revert or clean it up automatically. Resume only after explicit renewed approval or approval of a new plan.

## Separate operational authorization

- Plan approval is not operational authorization. Destructive operations, dependency changes, database migrations, and security-sensitive modifications require separate explicit operation-specific approval.
- Commits, pushes, branch changes, deployments, remote/production operations, and privileged credential use must be within approved plan scope and have all separately required authorization. Do not perform them merely because the plan is approved.
- If authorization is missing or unclear, stop and report the blocker.

## Repository and Git handling

- Before writing, inspect the repository root, current branch and commit where available, and `git status --short`. Preserve existing staged, unstaged, and untracked work.
- Confirm each target path is within approved scope. Do not stage unrelated files or use destructive/broad Git operations to discard, overwrite, or hide existing work.
- Review status and diffs before and after authorized Git operations. Stop if unexpected concurrent changes affect a target file.

## Copilot-specific use

- Use the root `AGENTS.md` for the shared SAKUVA engineering rules and this file for repository-wide Copilot guidance; keep their approval and safety requirements aligned.
- Treat discovery or inclusion of these files as distinct from following their contents. Do not claim that a particular Copilot session loaded these instructions unless that was observed and verified.
- Do not assume that instructions technically enforce approvals or that a file link automatically includes the linked document in every request. Read or attach the relevant authoritative source when a task depends on it.
