# Plan 001: SAKUVA Plan Approval Governance

**Status:** `COMPLETED`  
**Plan ID:** `001`  
**Revision:** `2`  
**Created:** 2026-11-10  
**Approval required from:** Project owner  
**Implementation authorization:** Revision 2 was approved and implemented within its defined scope; no separate operational actions were performed

## Objective and motivation

Establish a mandatory, repository-wide planning and approval gate for any task that creates, modifies, deletes, or restructures project artifacts. The gate is intended to keep changes bounded, make impact and risk visible before implementation, preserve owner control over scope, and leave an auditable record of implementation and verification.

This document proposes the governance system only. It does not activate the policy or authorize changes beyond this plan file. To prevent recursive planning, creating a dedicated Plan File and revising the current Plan File are exempt from the requirement to create another Plan File. This narrow exception authorizes edits only to the relevant Plan File; it does not authorize unrelated project artifact changes. This audit and any resulting revision do not constitute approval of Plan 001.

## Repository inspection and current instruction sources

The repository was re-inspected on 2026-11-10:

| Path | Present? | Finding |
|---|---:|---|
| Root `AGENTS.md` | Yes | Exists at repository root; it is currently untracked in Git. Its proposed action is **UPDATE**, not create. |
| `docs/AGENTS.md` | Yes | Separate documentation file; preserve it unchanged. It contains project agent rules and points to legacy `.docx` source names that are not present in the current `docs/` listing. |
| `docs/copilot-instructions.md` | Yes | Separate documentation file; its content matches `docs/AGENTS.md`. Preserve it unchanged; do not assume its location makes it an active Copilot instruction file. |
| `docs/AI_AGENT_OPERATIONS_v1.2.md` | Yes | Agent handoff and operational safety guidance; it says agents must follow `AGENTS.md`. |
| `docs/START_HERE_SAKUVA_v1.2.md` | Yes | Onboarding guidance; it names root `AGENTS.md` and `.github/copilot-instructions.md` as instruction files for both agents. |
| `.github/copilot-instructions.md` | No | Named by TDD and Start Here, but not present in the repository. |
| Root `copilot-instructions.md` | No | Not present. |
| `plans/` | Yes | Contains Plan 001 only at the time of this revision. |
| `.agents/` | Yes | Contains a `skills/` directory. A repository-wide search found no additional `AGENTS.md`, `copilot-instructions.md`, `*.instructions.md`, `*.agent.md`, or `SKILL.md` instruction source. |

### Authority and synchronization proposal

The following is a proposed operating hierarchy, subject to explicit approval; it does not silently amend or demote existing sources:

1. The approved plan for a task defines only the authorized task scope and approval state. It cannot override SAKUVA product, architecture, privacy, or security requirements.
2. The BRD governs business intent; the PRD governs product behavior and priority; the architecture document governs system boundaries; the TDD governs technical design and implementation detail. If these conflict, stop and request an owner decision.
3. Root `AGENTS.md` is proposed as the shared repository agent instruction. `.github/copilot-instructions.md` is proposed as the Copilot-specific repository instruction. If approved and supported by the installed Copilot workflow, their shared operational and safety requirements should be synchronized; the Copilot file may add Copilot-specific guidance but must not contradict shared rules or project requirements. Do not claim a file is loaded or enforced unless that behavior is verified.
4. `docs/AGENTS.md` and `docs/copilot-instructions.md` contain matching rules, but they point to legacy `.docx` source names absent from the current `docs/` listing. `docs/AI_AGENT_OPERATIONS_V1.2.md` says agents must follow `AGENTS.md`; `docs/START_HERE_SAKUVA_v1.2.md` and TDD §17 name both root `AGENTS.md` and `.github/copilot-instructions.md`, and that GitHub file is absent. These are potential source-location/authority mismatches. Preserve each document and its rules; do not silently replace the documented Word references with Markdown or declare one existing source void.
5. Before publishing active instructions, compare all identified sources, record remaining conflicts, and obtain an owner decision on substantive or unresolved differences. Only after that decision should the shared rules be synchronized into the proposed root and Copilot instruction files. Preserve all unrelated existing rules.
6. TDD §17 and Start Here name `.github/copilot-instructions.md`, while that file is absent. This is a repository-state gap, not authorization to create it before Plan 001 approval.

### Enforcement limitations

Markdown agent instructions describe expected behavior; they do not technically guarantee that an agent will comply. This plan proposes a natural-language approval gate only. Hooks, CI checks, scripts, and any other automated enforcement are explicitly outside this plan and would require a separate plan and approval. Do not report the governance as technically enforced merely because instruction files say to stop.

## Proposed file changes

If Plan 001 is explicitly approved, the proposed implementation is:

| File or directory | Proposed change |
|---|---|
| `.github/copilot-instructions.md` | Create repository-wide GitHub Copilot instructions requiring a plan before artifact changes, explicit approval tied to the plan ID, implementation only within approved scope, progress reporting, and stop conditions. Use supported instruction-file conventions; do not assume custom Copilot features. |
| Root `AGENTS.md` | Update the existing root agent instructions with the same mandatory planning gate for shared agents, including Copilot Agent Mode, while preserving current content, project-specific authority, and SAKUVA architecture/security/product rules. Do not modify `docs/AGENTS.md`. |
| `plans/` | Use as the central location for sequential, uniquely numbered Markdown plans. Plan File creation and revision of the current Plan File are exempt from needing a second plan; this exception permits no unrelated artifact changes. |
| `.github/skills/` | Reserve as a possible location for future SAKUVA-specific Copilot skills. Do not create a skill as part of this rollout; assess and approve any skill separately. |

No application source, project configuration, dependency manifest, database migration, or existing documentation is proposed for this initial rollout. The only existing instruction file proposed for update is the verified root `AGENTS.md`; `docs/AGENTS.md`, `docs/copilot-instructions.md`, `docs/AI_AGENT_OPERATIONS_V1.2.md`, and `docs/START_HERE_SAKUVA_v1.2.md` remain unchanged unless a separate approved plan authorizes their modification.

## Mandatory workflow

1. **Inspect first.** Read relevant instructions, documentation, repository state, and affected code. Read-only inspection and analysis may proceed without approval.
2. **Create a plan.** Before creating, modifying, deleting, or restructuring any project artifact, create a dedicated Markdown plan in `plans/`. Assign a unique sequential ID, such as `002`, and use a descriptive filename such as `002-short-task-name.md`. **Exception:** creating a dedicated Plan File does not itself require another Plan File. Revisions to the current Plan File are also allowed while planning and during the approved implementation. These exceptions authorize changes only to the relevant Plan File and do not authorize unrelated project artifact modifications.
3. **Specify the plan.** Include objectives, in-scope and out-of-scope work, affected files, ordered implementation steps, dependencies, risks, testing/verification strategy, and measurable acceptance criteria. Identify any approvals beyond the plan approval.
4. **Stop for approval.** After creating the plan, do not implement. Present the exact Plan ID and wait for an explicit user approval that names that ID (for example, “Approve Plan 002”). Approval applies only to that plan and its explicitly defined scope. Silence, ambiguous responses, or unrelated messages are not approval.
5. **Check authority.** A new task requires a new Plan File and approval. If a plan is declined, remain stopped. If requirements conflict or the requested scope changes materially, revise the current Plan File as needed, record the revision, and obtain renewed explicit approval for that exact Plan ID before proceeding.
6. **Implement only the approved scope.** Do not make opportunistic or unrelated changes. Approval does not cover other tasks or files beyond the plan's explicitly defined scope. If a necessary change falls outside the approved plan, stop, update the plan or create a new one as appropriate, and obtain renewed approval.
7. **Apply additional gates.** Destructive operations, dependency changes, database migrations, and security-sensitive modifications require explicit additional approval, even when listed in an approved plan. Do not treat plan approval as authorization to deploy, push, or perform remote/production operations.
8. **Record progress and completion.** Update the approved plan with implementation progress, actual files changed, commands and test results, deviations, unresolved risks, and completion status. Do not claim checks that were not run.
9. **Close out.** Report the plan ID, completed scope, files changed, verification outcomes, known limitations, and any required manual follow-up.
10. **Keep scope and operational authority separate.** Plan approval is approval of the documented scope only. It is not by itself permission to perform privileged or consequential operations, nor does it override tool permissions, organizational policy, platform safeguards, or required human operator controls. Obtain both plan approval and any applicable operation-specific authorization before acting.
11. **Honor revocation.** If the project owner clearly revokes approval for the exact Plan ID, stop implementation promptly, preserve the current repository state, record the revocation and work completed, and do not resume unless the owner explicitly re-approves the current plan revision or approves a replacement plan.

This workflow applies regardless of task size or apparent simplicity. Read-only inspection and analysis remain permitted without approval. Creating a dedicated Plan File and revising the current Plan File are the only planning-process exceptions; any other project artifact change requires an approved plan first.

## Approval requirements

- Approval is valid only when explicit and identifies the exact Plan ID under consideration.
- Approval must clearly apply to the plan revision presented for approval. Record the revision number alongside the approval evidence; an explicit Plan ID is mandatory, and a revision identifier is required in the plan's approval record to remove ambiguity about which text was approved.
- Do not infer approval from silence, a vague acknowledgement, an unrelated instruction, or approval of a different plan.
- Approval authorizes only the approved plan and its explicitly defined scope; it is not blanket approval for adjacent work or later tasks.
- Every new task requires its own Plan File and approval.
- A material scope change requires a revised plan and renewed explicit approval for that exact Plan ID.
- Destructive operations, dependency changes, database migrations, and security-sensitive modifications need a separate explicit approval that identifies the operation.
- Commits, pushes, branch changes, deployments, remote/production operations, and other consequential Git or environment actions are not authorized merely because the implementation scope is approved. They require explicit operation-specific authorization where applicable, must be included in the approved plan scope, and remain subject to existing SAKUVA operator and deployment rules.
- The Plan File exception permits creation/revision of the relevant Plan File only; it does not waive approval for any unrelated project artifact.

## Plan lifecycle and status transitions

Each Plan File must show one current status. Status describes the plan's lifecycle; it does not grant authority beyond the approvals recorded for that plan.

| Status | Meaning |
|---|---|
| `DRAFT` | Being prepared; not yet submitted for approval. |
| `PENDING_APPROVAL` | Presented to the project owner; no implementation is authorized. |
| `APPROVED` | The current revision has explicit approval; implementation has not started. |
| `IN_PROGRESS` | Approved, in-scope implementation has started, with all required separate operational authorizations in place for the actions being performed. |
| `BLOCKED` | Work is paused because of a dependency, unresolved conflict, missing authorization, safety concern, or other recorded blocker. This status does not extend approval. |
| `COMPLETED` | Approved scope is complete and verified to the degree stated in the plan; residual gaps and unrun checks are recorded. |
| `REJECTED` | The owner explicitly declined the plan before implementation. |
| `WITHDRAWN` | The plan was withdrawn or its approval revoked; no further implementation is authorized. |
| `SUPERSEDED` | Replaced by a separately identified plan; the replacement does not inherit approval. |

Permitted lifecycle:

- `DRAFT` → `PENDING_APPROVAL` when the plan is complete enough for review.
- `PENDING_APPROVAL` → `APPROVED` only on explicit approval of the exact Plan ID and the presented revision; or → `REJECTED` / `WITHDRAWN` on explicit owner decision.
- `APPROVED` → `IN_PROGRESS` when implementation begins and all operation-specific authorizations needed for the initial actions are confirmed.
- `APPROVED` → `WITHDRAWN` if the owner revokes approval before work starts.
- `APPROVED` or `IN_PROGRESS` → `BLOCKED` when a blocking condition arises; record the reason. Resume only after it is resolved and all necessary approvals remain valid.
- `BLOCKED` → the prior active status (`APPROVED` or `IN_PROGRESS`) only after the blocker is resolved and approval remains valid; if approval was revoked, transition to `WITHDRAWN` instead.
- `IN_PROGRESS` → `COMPLETED` after closeout and evidence are recorded; or → `WITHDRAWN` if approval is revoked.
- An approved plan with a material scope revision returns to `PENDING_APPROVAL`; the prior approval does not authorize the revised scope. Pause affected implementation until the revision is explicitly approved. This applies to Plan 001 itself if it is revised before or during implementation.
- `REJECTED`, `WITHDRAWN`, `COMPLETED`, and `SUPERSEDED` are terminal for that plan revision. A new task or renewed effort after a terminal state requires a new plan, unless the owner explicitly re-approves a revised current plan as allowed above.

Never mark a plan `APPROVED`, `IN_PROGRESS`, or `COMPLETED` based only on an agent's assumption, a task request that does not explicitly approve the exact plan, or work performed without valid approval. Preserve prior status and approval evidence in the revision/progress record when status changes.

## Approval evidence and revision tracking

- Assign each plan a unique sequential ID and maintain a monotonically increasing revision number (starting at revision 0). Do not reuse IDs or erase prior revision history.
- Maintain a revision history containing revision number, date, status, and a concise description of the change. Record scope-affecting edits before relying on them.
- For each approval or revocation, record the exact Plan ID, current revision, decision, approver (project owner), date/time and time zone when available, and the explicit approval/revocation wording or a faithful concise quotation. Do not record unrelated personal or sensitive information.
- Approval evidence must be traceable to an explicit owner message in the current interaction or another owner-designated record. An agent's summary, inferred intent, or status-field edit is not evidence of approval.
- Record any additional operational authorization separately, including the operation, target/environment, authorizer, and evidence. Do not merge it with plan approval.
- When a revision changes only non-material details, retain the existing approval but record the revision and rationale; do not broaden the approved scope. If it is unclear whether an edit is material, treat it as material and request renewed approval.
- A material revision invalidates approval for the revised scope. Preserve the earlier approval record as historical evidence, set the current status to `PENDING_APPROVAL`, and obtain renewed approval before continuing implementation.
- The current plan's approval record must say `No approval recorded` until explicit approval is received. The current status remains `PENDING_APPROVAL`.

## Material scope change

A change is material if it changes what the owner would reasonably understand they approved, the expected result, or the risk/authority needed to deliver it. Material changes include, but are not limited to:

- Adding, removing, or materially changing objectives, user-visible behavior, acceptance criteria, deliverables, or implementation phases.
- Adding affected files, directories, systems, integrations, or operational targets not identified or reasonably implied by the plan; changing a planned file into a different kind of artifact.
- Crossing an architectural, trust, ownership, or data boundary; changing authentication, authorization, privacy, security posture, data retention, or handling of financial information.
- Introducing or changing dependencies, APIs/contracts, database schemas/migrations, deployment, remote/production operations, destructive actions, or privileged tools.
- Changing assumptions, dependencies, risks, or verification in a way that could alter the owner's decision or an additional approval requirement.
- Resolving a documented requirement conflict by choosing a substantive behavior or architecture not already authorized.

Changes limited to implementation details inside the approved files and objectives may be non-material only when they do not alter observable behavior, acceptance criteria, data/security boundaries, operational risk, or required authorization. Document the rationale in the plan. If uncertain, stop and request renewed approval. A material change requires a revised Plan File and explicit renewed approval of the exact Plan ID before implementing the changed scope. A separate new task still requires a new plan.

## Repository and Git safety procedures

Before any authorized write operation, including a permitted Plan File creation or revision, inspect the repository root, current branch and commit where available, and `git status --short`. Identify existing staged, unstaged, and untracked changes that are not part of the approved task; preserve them and do not treat them as permission to edit, stage, or discard them. If Git state cannot be inspected or the repository is not under Git, record that limitation and pause before any action whose safety depends on that state.

During implementation:

- Reconfirm the exact target paths and approved scope before editing; make narrow changes and preserve unrelated user work.
- Never use broad staging, cleanup, reset, checkout/restore, force-push, or deletion commands to make the working tree appear clean. Do not overwrite or revert another contributor's changes.
- Stage only explicitly approved files if staging is authorized. Do not commit, push, change branches, or create tags unless the plan scope includes the action and separate operational authorization is explicit.
- Before and after Git operations, inspect status and diffs. Review the final diff for scope, unintended files, secrets, and generated artifacts; report any unexplained change and stop rather than hiding or discarding it.
- If an unexpected conflict or unrelated concurrent change affects a target file, stop and obtain owner direction before modifying that file.
- Git inspection is read-only. Any write/action that changes repository history, index, branch, remote state, or files must be covered by the approved plan and any applicable separate operational authorization.

## Approval revocation procedures

The project owner may revoke active approval at any time before a plan reaches `COMPLETED` by an explicit message identifying the exact Plan ID. Silence, ambiguous comments, or a request unrelated to the plan are not a revocation. After completion, any requested follow-up or rollback requires a new plan and applicable operational authorization. On revocation:

1. Stop further implementation and consequential operations immediately; do not continue merely to reach a convenient stopping point.
2. Record the Plan ID, current revision, revocation wording, date/time and time zone when available, work completed, commands/operations already performed, and current repository state.
3. Set the plan to `WITHDRAWN` (or `BLOCKED` only when the owner directs a temporary pause without revoking approval). Preserve the previous approval evidence as historical, not active, authorization.
4. Do not automatically revert, delete, reset, commit, push, or otherwise clean up partial work. Preserve it and report the exact state; any remediation or rollback requires its own approved scope and any required operational authorization.
5. Resume only after explicit renewed approval of the exact current Plan ID and revision, or approval of a new plan. Revocation does not erase the history or authorize a different task.

## Plan approval versus operational authorization

Plan approval answers: “May this bounded task be implemented as written?” Operational authorization answers: “May this specific consequential action be performed on this target/environment now?” They are separate gates:

- Both must be satisfied before implementation or an operation when both apply; satisfying one never substitutes for the other.
- Plan approval does not grant credentials, tool permissions, access rights, or authority to bypass organizational, platform, security, or human-operator safeguards.
- Destructive operations, dependency changes, database migrations, and security-sensitive modifications require separate explicit operation-specific approval, even when described in the plan.
- Commits, pushes, branch changes, deployments, remote/production changes, and access to or handling of privileged credentials require applicable explicit operational authorization and must also be within the approved plan scope. Follow existing SAKUVA operator/deployment rules.
- If the task's plan scope does not include an operation, first revise the plan and obtain renewed plan approval; then obtain the separate operational authorization. If a required authorization is missing or unclear, stop and record the blocker.
- The approval process is natural-language guidance unless separately implemented and verified technical controls exist. A plan or approval record is not a technical capability check or enforcement mechanism.

## Scope restrictions

### In scope for this proposal

- Define the plan-first, approval-before-implementation process.
- Use sequential plan IDs and a central `plans/` directory.
- Exempt creation of dedicated Plan Files and revisions to the current Plan File from recursive planning, without exempting unrelated artifacts.
- Propose aligned instructions for GitHub Copilot and shared repository agents.
- Define progress, verification, approval, and completion reporting.

### Out of scope

- Automatically enforcing policy through hooks, scripts, CI, or unsupported Copilot behavior.
- Claiming that natural-language Markdown instructions technically guarantee compliance.
- Defining an exception that allows a plan approval to substitute for operation-specific, organizational, platform, or human-operator authorization.
- Creating `.github/skills/` content or custom skills.
- Changing application behavior, architecture, product requirements, or dependencies.
- Changing Supabase schema or migrations, or operating on remote/production systems.
- Modifying BRD, PRD, TDD, architecture, or other existing documentation except the instruction files specifically listed in the proposed changes.
- Changing the existing plan approval status without approval or representing the policy as active before implementation is approved and completed.

## Dependencies

- Explicit project-owner approval of Plan 001 before any proposed integration files are changed.
- The verified root `AGENTS.md` and existing SAKUVA instruction/architecture rules must be preserved and reconciled in proposed root and Copilot instructions.
- Existing documentation instruction files remain unchanged; any conflicting rule must be surfaced for owner resolution rather than silently removed or overwritten.
- GitHub Copilot instruction behavior must remain within documented, supported repository instruction mechanisms.
- Future skill creation, if desired, requires a separate plan and approval.

## Risk assessment

| Risk | Impact | Proposed mitigation |
|---|---|---|
| Existing instruction sources diverge | Agents could follow conflicting rules or miss the approval gate. | Use the proposed precedence and synchronization strategy; inventory any remaining conflicts, preserve existing rules, and obtain owner decisions before resolving substantive conflicts. |
| Copilot instructions are not an enforcement mechanism | An agent could proceed despite natural-language guidance. | State the stop-and-wait requirement plainly, but explain that Markdown instructions guide behavior and do not technically guarantee enforcement. Keep hooks, CI, and automated controls outside this plan. |
| Approval wording is ambiguous | Work could begin without informed consent. | Require an explicit response naming the exact plan ID and reject silence or unrelated messages as approval. |
| Plan scope or revision becomes stale during implementation | Unreviewed changes could exceed authorization or appear approved under old evidence. | Define material changes, bind approval evidence to an exact plan revision, return materially revised plans to `PENDING_APPROVAL`, and stop until renewed approval. |
| Approval is revoked after work starts | Further changes could proceed without current consent, or partial work could be destructively reverted. | Stop promptly, record the revocation and repository state, preserve partial work, and require renewed approval before resuming or separately approved rollback. |
| Plan approval is confused with operational authority | A scoped approval could be misread as permission to use privileged tools, change remote systems, or commit/push. | Make these separate gates; require operation-specific authorization and follow existing operator, tool, and platform constraints. |
| Unsafe Git handling overwrites unrelated work | User or contributor changes could be lost or unintentionally included. | Capture status before/after, preserve all unrelated work, avoid destructive/broad Git commands, stage only approved paths, and stop on unexpected conflicts. |
| Sensitive actions receive implicit authorization | Data loss, exposure, or production impact. | Require separate explicit approval for destructive, dependency, migration, and security-sensitive work; retain remote-operation gates. |
| Planning overhead delays small tasks | Reduced development throughput. | Keep plans concise and proportional, but never waive the approval gate based on task size. |
| A skill is added prematurely | Unsupported or duplicated workflow guidance. | Do not create `.github/skills/` content in this rollout; evaluate skills separately after the core policy is approved. |

## Acceptance criteria

Plan 001 is ready for approval when:

- It has the unique sequential ID `001` and status `PENDING_APPROVAL`.
- It describes the objective, proposed files, mandatory workflow, approval rules, scope, risks, dependencies, acceptance criteria, verification, and implementation phases.
- It exempts creating dedicated Plan Files and revising the current Plan File from recursive planning, while limiting the exception to the relevant Plan File.
- It evaluates `.github/copilot-instructions.md`, `AGENTS.md`, `plans/`, and future `.github/skills/` integration without creating or changing those integration files.
- It records the actual presence of root `AGENTS.md` and separately records the presence of `docs/AGENTS.md`; the root file's proposed action is UPDATE.
- It explicitly requires a stop after plan creation and explicit approval naming the exact Plan ID, limits approval to that plan's stated scope, requires a new plan for each new task, and requires renewed approval after material scope change.
- It preserves separate approval for destructive, dependency, migration, and security-sensitive operations.
- It identifies existing instruction sources, reports potential conflicts, and proposes precedence and synchronization without silently discarding existing rules.
- It distinguishes natural-language guidance from technical enforcement and excludes hooks, CI, and automatic enforcement.
- It defines a plan lifecycle, allowed statuses, transitions, terminal states, and how material revisions affect approval.
- It requires traceable approval/revocation evidence tied to the exact Plan ID and presented revision, plus revision history without treating an agent summary as evidence.
- It defines material scope changes and requires renewed approval when the change could alter the owner's understanding of scope, outcome, risk, or authority.
- It includes repository/Git safety steps to preserve pre-existing work, avoid unsafe destructive commands, and limit staging and history/remote operations.
- It defines explicit revocation behavior, including stop, record, preserve partial work, and re-approval before resuming.
- It separates plan approval from operation-specific authorization and states that neither overrides tool, platform, organizational, or operator constraints.
- It clearly states that no implementation is authorized until Plan 001 is explicitly approved.

The proposed governance implementation will be accepted only when, after approval:

- The repository instructions consistently require planning and explicit plan-ID approval before artifact changes.
- Plans are stored under `plans/` with unique sequential IDs and all required sections.
- Instructions distinguish read-only analysis from artifact-changing work and explicitly prohibit proceeding on silence or ambiguous approval.
- Progress, test outcomes, deviations, and completion status are recorded in the approved plan.
- No out-of-scope files or operations are changed.

## Verification strategy

For this planning-only task:

- Confirm `plans/001-plan-approval-governance.md` exists.
- Confirm root `AGENTS.md` and `docs/AGENTS.md` separately and record their repository state.
- Review all identified instruction sources and confirm the precedence/synchronization proposal preserves them and reports conflicts.
- Check that the lifecycle, approval evidence, material-change criteria, Git safety, revocation, and operational-authorization provisions agree across workflow, approval requirements, scope, acceptance criteria, and implementation phases.
- Display and review the complete file content.
- Confirm the plan status is `PENDING_APPROVAL`.
- Confirm no instruction file, application source, configuration, dependency, or existing documentation was changed during this revision.

For the future approved implementation:

- Inspect the resulting diff and verify only approved files and scope changed.
- Review the Copilot and shared-agent instructions for consistent approval semantics and no conflicts with SAKUVA architecture/security requirements.
- Use a read-only checklist against this plan to confirm all workflow and approval rules are represented.
- Report the exact checks performed. Do not claim automated enforcement unless an explicitly approved and tested mechanism provides it.

## Implementation phases

1. **Approval gate:** Wait for explicit approval of Plan 001. No implementation work may begin before approval identifies `001`.
2. **Instruction design:** Re-read all current instruction sources; map existing rules to the approval workflow; apply the proposed precedence/synchronization strategy; surface conflicts for owner resolution without silently choosing or removing rules.
3. **Instruction integration:** If authorized and any conflict is resolved, create `.github/copilot-instructions.md` and update the existing root `AGENTS.md` with consistent plan-first behavior. Preserve project requirements and all existing docs instruction sources; leave `.github/skills/` untouched.
4. **Plan process setup:** Establish the approved naming, sequential-ID, required-content, plan-file exemption, progress-update, and status conventions for future files under `plans/`.
5. **Verification and closeout:** Review the diff against the approved scope and acceptance criteria, distinguish instruction guidance from technical controls, run only approved checks, update this Plan File with results and completion status, and report the outcome.

## Implementation progress and closeout

- **Approved scope implemented:** Updated root `AGENTS.md` with the shared plan-first, exact-ID/revision approval, scope-change, lifecycle, revocation, operational-authorization, and repository/Git safeguards. Corrected its stale note that `.github/copilot-instructions.md` was absent.
- **Copilot instructions created:** Added `.github/copilot-instructions.md` with consistent SAKUVA authority, governance, and Git safety requirements plus Copilot-specific limitations. No general precedence between instruction files is assumed.
- **Owner decisions applied:** Current Markdown project documents are treated as authoritative; legacy `.docx` references remain preserved as historical references; the approval workflow supplements onboarding. `docs/START_HERE_SAKUVA_v1.2.md` was not modified.
- **Files changed:** `AGENTS.md` (updated), `.github/copilot-instructions.md` (created), and this Plan File (approval/progress/closeout record only).
- **Verification:** Inspected both instruction files; checked for required exact Plan ID/revision approval, material-change, operational-authorization, and no-commit constraints; confirmed Plan 002 remains pending and present; inspected Git state before and after. No application tests were run because this change is limited to Markdown instructions and the plan.
- **Copilot loading:** VS Code 1.145.2 is installed. The `code --list-extensions --show-versions` output did not include `GitHub.copilot` or `GitHub.copilot-chat`; therefore actual loading in GitHub Copilot Agent Mode could not be tested in this environment. Official [VS Code custom-instructions documentation](https://code.visualstudio.com/docs/agents/reference/custom-instructions-reference) and [GitHub's Copilot instruction support matrix](https://docs.github.com/en/copilot/reference/custom-instructions-support) support `.github/copilot-instructions.md` and `AGENTS.md` for Copilot Chat, but format support is not evidence that a session loaded them. The accessible user settings did not verify session-level instruction inclusion.
- **Git safety:** No files were staged or committed. No push, branch change, deployment, remote operation, or destructive Git command was performed. Pre-existing untracked `AGENTS.md` and `plans/` content was preserved.
- **Lifecycle:** Approval was verified for Plan 001 Revision 2 before implementation. The plan proceeded from `APPROVED` through implementation to `COMPLETED`; status now records `COMPLETED`.
- **Remaining limitation:** Runtime instruction loading could not be verified because the GitHub Copilot extension was not available in the inspected VS Code installation. This does not block the file-level implementation and is not represented as a successful runtime test.
- **Unresolved documentation alignment:** TDD §17 recommends a Git commit after review, while this implementation request explicitly prohibited commits and Plan 001 requires separate authorization for them. No commit was made, and TDD was not modified; the owner may resolve that documentation alignment separately.

## Current progress

- The project owner explicitly approved **Plan 001, Revision 2** in the implementation task request, which identifies “Approved Plan: Plan 001” and “Approved Revision: 2.”
- Approval record: **Plan ID:** 001; **revision:** 2; **decision:** APPROVED; **approver:** project owner; **recorded:** 2026-11-10 22:07 +07:00; **evidence:** explicit approval statement in the implementation task request.
- Governance instructions were implemented and verified within the approved scope. Plan 001 status is `COMPLETED`.

## Revision history

| Revision | Date | Status | Summary |
|---|---|---|---|
| 0 | 2026-11-10 | `PENDING_APPROVAL` | Initial plan created; status set to `PENDING_APPROVAL`. |
| 1 | 2026-11-10 | `PENDING_APPROVAL` | Re-inspected the repository; confirmed root `AGENTS.md` exists separately from `docs/AGENTS.md`; clarified the plan-file-only recursion exemption, exact-ID approval boundaries, new-plan and renewed-approval requirements, instruction authority/conflict handling, and Markdown enforcement limitations. No governance implementation performed. |
| 2 | 2026-11-10 | `APPROVED` | Final audit revision: added lifecycle/status transitions; approval evidence and revision binding; material-scope criteria; repository/Git safety; approval revocation procedures; and a distinct operational-authorization gate. Subsequently approved by the project owner and implemented within scope. |
