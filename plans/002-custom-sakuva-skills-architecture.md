# Plan 002: Custom SAKUVA Skills Architecture

**Status:** `PENDING_APPROVAL`  
**Plan ID:** `002`  
**Created:** 2026-11-10  
**Approval required from:** Project owner  
**Implementation authorization:** None until explicit approval of Plan 002 and completion of its prerequisites

## 1. Objective and motivation

Design a small, modular set of SAKUVA-specific GitHub Copilot Agent Skills for repeatable, specialized tasks across the Flutter client, FastAPI/Supabase architecture, financial engines, security, testing, and project documentation.

Skills should provide focused workflows and task-specific guidance on demand. They must use SAKUVA's documented requirements rather than inventing business rules or architecture. They complement, rather than replace, repository-wide instructions and authoritative project documentation.

This is a planning-only document. It proposes no skill files and does not authorize implementation. Creating this dedicated Plan File is exempt from recursive planning under Plan 001; that exemption applies only to Plan 002 itself.

## 2. Repository inspection findings

The repository and relevant project sources were inspected on 2026-11-10:

| Source | Finding relevant to this plan |
|---|---|
| Root `AGENTS.md` | Exists and contains SAKUVA project/architecture rules and source-document links. It does not contain the mandatory plan-ID approval workflow. Git reports it as untracked. |
| `.github/copilot-instructions.md` | Absent. |
| `docs/BRD.md` | Describes the 17–20-year-old target users, manual allowance tracking, explainable behavior insights, forecasting, contextual learning, MVP scope, and explicit exclusions. |
| `docs/PRD.md` | Defines product flows and acceptance criteria, including auth, transaction confirmation, daily tracking, behavior insights, forecasting, learning, admin aggregates, security, and privacy. |
| `docs/TDD.md` | Defines Flutter/Next.js/FastAPI/Supabase responsibilities, API/data boundaries, behavior and forecasting algorithms, security/RLS, testing strategy, UI, and rollout. It leaves the final Flutter state-management choice to the team. |
| `docs/ARCHITECTURE_TECH_STACK_SAKUVA_v1.2.md` | Locks Flutter/Dart, Next.js/TypeScript, FastAPI modular monolith, Supabase Auth/PostgreSQL, PostgREST with caller JWT, and Supabase CLI migrations. |
| `docs/AI_AGENT_OPERATIONS_v1.2.md` | Defines agent handoff, secret handling, migration controls, and task-completion reporting; it says agents must follow `AGENTS.md`. |
| `docs/START_HERE_SAKUVA_v1.2.md` | Summarizes the architecture and invariants and refers to root `AGENTS.md` plus `.github/copilot-instructions.md`. |
| `docs/AGENTS.md` and `docs/copilot-instructions.md` | Existing matching agent-rule documentation. They refer to legacy `.docx` source names missing from the current `docs/` listing. They must not be silently overwritten or treated as active Copilot instructions solely because of their names. |
| `plans/001-plan-approval-governance.md` | Status remains `PENDING_APPROVAL`. It records the proposed governance, but that governance has not been implemented. |
| `.agents/skills/` | Exists but contains no skill files. Leave it unchanged. |
| `.github/skills/` | Does not exist. |
| Root tree / Git state | Flutter application scaffold and `docs/` are present. `git status --short` reports `?? AGENTS.md` and `?? plans/`; these pre-existing untracked paths must be preserved. Only Plan 002 is authorized by this task. |

### Plan 001 prerequisite status

Plan 001 is **not implemented**. Evidence: it is still `PENDING_APPROVAL`; root `AGENTS.md` contains no plan-ID approval gate; `.github/copilot-instructions.md` is absent; and no active plan approval workflow is present in the inspected repository. Approval of Plan 001, if later given, must not be mistaken for implementation completion.

Before any skill implementation begins, Plan 001 must be explicitly approved and its approved changes must be implemented and verified. At minimum, the plan workflow must be usable and its documentation conflict/precedence questions resolved by the project owner. Re-check actual files and status at that time rather than relying on this snapshot.

## 3. Existing skills directory assessment

- `.agents/skills/` is present and empty. There are no existing repository skill files to reuse or conflict with.
- `.github/skills/` is absent and is the proposed single project-skill location.
- GitHub's current documentation lists `.github/skills`, `.claude/skills`, and `.agents/skills` as project skill locations, while noting that supported locations/features depend on the Copilot surface. The official VS Code documentation describes Agent Skills as an open standard and includes GitHub Copilot Agent Mode in VS Code.
- Use `.github/skills/` as the one canonical location for the proposed SAKUVA skills, then verify discovery in the project's supported VS Code/Copilot version. Do not copy the same skills into `.agents/skills/`; a future compatibility need would require evidence, a separate scope decision, and explicit approval.
- Do not delete the currently empty `.agents/skills/` directory as part of this proposal.

Official format references consulted:

- [GitHub: Agent skills](https://docs.github.com/en/copilot/concepts/customizations/agent-skills)
- [GitHub: Adding agent skills for GitHub Copilot](https://docs.github.com/en/copilot/how-tos/copilot-on-github/customize-copilot/customize-cloud-agent/add-skills)
- [VS Code: Use Agent Skills in VS Code](https://code.visualstudio.com/docs/agent-customization/agent-skills)
- [Agent Skills open standard](https://agentskills.io/)

The official format requires a skill directory with a `SKILL.md` file containing YAML frontmatter with at least `name` and `description`; names are lowercase and hyphenated and should match the directory name. Supporting resources are optional and should be referenced from the skill instructions. Skill descriptions guide Copilot's relevance decision; they do not guarantee activation.

## 4. Proposed skill architecture

Use three distinct layers:

1. **Repository-wide instructions:** Root `AGENTS.md` and, if established under the approved Plan 001 work, `.github/copilot-instructions.md` state always-applicable project rules, approval boundaries, and source-document precedence. Plan 001 is currently incomplete, so do not imply this layer already enforces plan approval.
2. **Authoritative SAKUVA documentation:** BRD, PRD, architecture, and TDD define actual business, product, and technical requirements. Skills should link to the relevant current documents and sections rather than copy large portions into every `SKILL.md`.
3. **Task-specific skills:** Individually activated workflows provide bounded task steps, SAKUVA-specific invariants, validation guidance, and concise references. They cannot override the two layers above or authorize work outside the approved plan.

Every proposed skill should:

- Have a focused responsibility and explicit activation description with concrete “use when” scenarios.
- State its boundary and when to hand off to another skill or consult the owner.
- Link to authoritative docs using paths relative to `SKILL.md`; avoid duplicating entire docs.
- Tell the agent to inspect actual repository files before assuming an implementation exists.
- Require deterministic and testable financial calculations where applicable.
- Avoid undocumented architectural choices and require clarification when authoritative sources conflict.
- Follow the Plan Approval Governance once implemented; a skill cannot grant approval or bypass a plan.
- Initially contain instructions and references only. Add scripts, templates, or `allowed-tools` only when a validated need is separately approved.

### Proposed directory tree (not created)

```text
.github/
└── skills/
    ├── flutter-development/
    │   └── SKILL.md
    ├── backend-api/
    │   └── SKILL.md
    ├── supabase-database/
    │   └── SKILL.md
    ├── financial-engine/
    │   └── SKILL.md
    ├── cashflow-forecasting/
    │   └── SKILL.md
    ├── security-review/
    │   └── SKILL.md
    ├── testing-quality/
    │   └── SKILL.md
    └── documentation/
        └── SKILL.md
```

`references/`, `templates/`, and `scripts/` are optional per-skill subdirectories, not mandatory scaffolding. Add them only when a specific skill needs material that cannot be kept concise in `SKILL.md`. No `SKILL.md`, references, templates, scripts, or directory in this tree is created by Plan 002.

## 5. Individual skill responsibilities and candidate decisions

| Candidate / proposed name | Decision | Responsibility and boundaries |
|---|---|---|
| `sakuva-context` | Defer; do not create initially. | Its broad project context duplicates always-on root instructions and the authoritative docs. Keep a short source index in repository instructions. Reconsider only if evidence shows repeated, focused onboarding tasks that cannot be served by those sources. |
| `flutter-development` | Retain. | SAKUVA Flutter/Dart feature work, UI composition, use of current theme and state-management conventions, API boundary, and Flutter validation. Do not choose a new state-management library: TDD leaves the choice to the team. Do not assume the current scaffold has completed feature architecture. |
| `financial-engine` | Retain. | Deterministic, configurable Financial Behavior Intelligence rules, metrics, explanations, eligibility/edge cases, insight lifecycle, and tests. Does not own cashflow forecasting. |
| `cashflow-forecasting` | Retain. | SMA-7 series construction, data-quality gates, period projections, trend comparisons, assumptions, and forecast/backtesting evaluation. Does not treat UNKNOWN/INCOMPLETE as zero or duplicate daily summaries with detailed transactions. |
| `backend-database` | Split into `backend-api` and `supabase-database`. | FastAPI application/API boundaries and PostgreSQL/Supabase schema/RLS/migration workflows have distinct artifacts, tests, and approval hazards. Split to keep each skill focused; cross-link the other when a task crosses both. |
| `backend-api` | Add as split skill. | FastAPI routes, request/response contracts, validation, services/repositories, verified caller identity, and PostgREST request-scoped caller-token access. Does not change schema or create alternate auth. |
| `supabase-database` | Add as split skill. | Supabase/PostgreSQL modeling, RLS, constraints, synthetic seeds, Supabase CLI migration authoring and local validation. Never perform remote push without separate explicit approval and the designated operator. |
| `security-review` | Retain, SAKUVA-specific. | Defensive review workflow for Supabase Auth/JWT verification, ownership/RLS, admin aggregate privacy, secrets, input handling, and sensitive financial data. It reports evidence and does not silently implement remediations or authorize access. |
| `testing-quality` | Retain, SAKUVA-specific. | Select and execute existing Flutter, backend, integration, RLS, and deterministic engine checks based on changed scope; report exact commands, results, and gaps without claiming unrun tests. Does not invent project tooling. |
| `documentation` | Retain, SAKUVA-specific. | Draft or review project documentation for traceability and consistency with BRD/PRD/TDD/architecture. Identify authority conflicts instead of silently resolving them. Does not create or revise docs outside the approved plan. |

Recommended initial set: the eight directories in the proposed tree (Flutter, backend API, Supabase database, behavior engine, forecasting, security review, testing/quality, and documentation). The `sakuva-context` candidate is deferred to avoid duplicating always-on context.

## 6. Skill activation descriptions and use cases

Descriptions should be concise enough to support relevance selection, specific to SAKUVA, and include positive task triggers. Proposed descriptions:

| Skill | Proposed activation description and use cases |
|---|---|
| `flutter-development` | “Use when implementing, debugging, or reviewing SAKUVA Flutter/Dart screens, widgets, navigation, state, or client-to-API integration. Follow the repository's existing patterns and SAKUVA UI/product requirements.” |
| `backend-api` | “Use when designing, implementing, debugging, or reviewing SAKUVA FastAPI endpoints, schemas, services, repositories, auth dependencies, or API contracts. Preserve the documented modular-monolith and caller-identity boundaries.” |
| `supabase-database` | “Use when designing or reviewing SAKUVA Supabase PostgreSQL schemas, RLS policies, constraints, seed data, or Supabase CLI migrations. Include local migration and ownership validation; never push remote schema without separate approval.” |
| `financial-engine` | “Use when implementing, explaining, testing, or reviewing SAKUVA Financial Behavior Intelligence rules, metrics, thresholds, insight eligibility, or insight lifecycle.” |
| `cashflow-forecasting` | “Use when implementing, validating, explaining, or backtesting SAKUVA SMA-7 cashflow/budget forecasts, data-quality gates, trends, projections, or forecast assumptions.” |
| `security-review` | “Use when conducting a defensive security or privacy review of SAKUVA authentication, authorization, JWT/RLS boundaries, financial-data handling, secrets, or admin aggregate access.” |
| `testing-quality` | “Use when selecting, writing, or running SAKUVA Flutter, API, database/RLS, integration, behavior-engine, or forecasting tests and reporting their actual results.” |
| `documentation` | “Use when drafting or checking SAKUVA project documentation, requirements traceability, architecture consistency, or technical decision records against the authoritative BRD, PRD, architecture, and TDD.” |

These are activation proposals, not promises that Copilot will always select a skill. Verify the descriptions and actual skill discovery in the intended VS Code Agent Mode version.

## 7. Required reference documentation by skill

Each final `SKILL.md` should point only to its relevant canonical sources. Relative Markdown links should resolve from that skill directory to repository files (for example, `../../../docs/TDD.md` from `.github/skills/<name>/SKILL.md`); final link paths must be checked during implementation.

| Skill | Required references |
|---|---|
| `flutter-development` | Root `AGENTS.md`; `docs/ARCHITECTURE_TECH_STACK_SAKUVA_v1.2.md`; `docs/PRD.md` for UI flows, transaction confirmation, and product acceptance; `docs/TDD.md` §3.3 (frontend organization), §9 (frontend design), §16 (brand/theme); `pubspec.yaml`; `analysis_options.yaml`. |
| `backend-api` | Root `AGENTS.md`; `docs/ARCHITECTURE_TECH_STACK_SAKUVA_v1.2.md` §§2–5; `docs/TDD.md` §§1–3, §5, §10; `docs/PRD.md` §§10.1–10.2. First inspect whether backend code exists before giving implementation-specific instructions. |
| `supabase-database` | Root `AGENTS.md`; `docs/ARCHITECTURE_TECH_STACK_SAKUVA_v1.2.md` §§5–10; `docs/TDD.md` §§1.4–1.5, §4, §§10–12; `docs/AI_AGENT_OPERATIONS_v1.2.md`; relevant PRD privacy and authorization requirements. |
| `financial-engine` | Root `AGENTS.md`; `docs/BRD.md` §§1 and 5–6; `docs/PRD.md` §§5–7 and FR-13/FR-14; `docs/TDD.md` §§6, 8, and 11.1. |
| `cashflow-forecasting` | Root `AGENTS.md`; `docs/BRD.md` §§1 and 5–6; `docs/PRD.md` §6 and FR-15–FR-17; `docs/TDD.md` §§7–8, §11.2, and forecast backtesting/fixture sections. |
| `security-review` | Root `AGENTS.md`; `docs/AI_AGENT_OPERATIONS_v1.2.md`; `docs/ARCHITECTURE_TECH_STACK_SAKUVA_v1.2.md` §§3–7; `docs/PRD.md` NFR-01/NFR-02 and §10.2; `docs/TDD.md` §§1.3–1.4, §§4.5–4.7, and §10. |
| `testing-quality` | Root `AGENTS.md`; `docs/TDD.md` §§11 and 14; `docs/PRD.md` NFR-03–NFR-08 and acceptance criteria; `docs/AI_AGENT_OPERATIONS_v1.2.md`; `pubspec.yaml`; `analysis_options.yaml`. Discover actual backend/test tooling before proposing commands. |
| `documentation` | Root `AGENTS.md`; `docs/BRD.md`; `docs/PRD.md`; `docs/TDD.md`; `docs/ARCHITECTURE_TECH_STACK_SAKUVA_v1.2.md`; `docs/START_HERE_SAKUVA_v1.2.md`; `docs/AI_AGENT_OPERATIONS_v1.2.md`; Plan 001 after governance implementation. Preserve the existing docs instruction files and report their legacy source references rather than rewriting them. |

## 8. Dependencies and prerequisites

1. **Plan 001 completion is a blocking prerequisite.** Obtain explicit approval of Plan 001 by its exact ID, implement only its approved scope, resolve its documented instruction-authority questions, and verify the resulting instruction files. Re-inspect the repository because this plan's inspection is only a snapshot.
2. **No skill implementation before Plan 002 approval.** Once Plan 001 is complete, Plan 002 must independently receive explicit approval by exact ID. Plan approval only covers the scope listed here.
3. **Copilot version/location validation.** Verify that the team's supported VS Code and GitHub Copilot Agent Mode recognizes project skills under `.github/skills/`. Do not assume a location is supported by every agent surface just because it is supported by another surface.
4. **Architecture inventory.** Confirm which Flutter features, backend components, API contracts, and tests actually exist before writing procedural instructions; TDD decisions are not evidence that corresponding code has already been implemented.
5. **No new package dependency is expected.** The proposed v1 skills are Markdown and optional local references only.
6. **No scripts or pre-approved tools are prerequisites.** If later needed, they require a separate security review and approval; do not place secrets or personal financial data in skill assets.

## 9. Implementation phases

1. **Prerequisite gate:** Verify Plan 001 is explicitly approved, implemented, and validated. Resolve source precedence questions with the owner. Stop if this prerequisite is incomplete.
2. **Re-inspection and inventory:** Inspect current SAKUVA source, test structure, and official skill support for the team's actual VS Code/Copilot version. Confirm no existing skill overlaps and confirm names/links.
3. **Scope confirmation:** Present the proposed eight-skill set, descriptions, references, and any required changes to Plan 002. Obtain explicit approval of Plan 002 and any material revision before authoring skill files.
4. **Create skill files:** Under `.github/skills/`, author one directory and `SKILL.md` per approved skill, with matching lowercase-hyphenated directory/frontmatter `name`, meaningful `description`, bounded instructions, and relative links to authoritative sources. Add optional references/templates/scripts only if individually justified and explicitly within approved scope. Do not duplicate files under `.agents/skills/`.
5. **Static review:** Check frontmatter shape, required fields, directory/name matches, description activation coverage, relative-link resolution, scope, duplication, and conflicts with project requirements. Inspect all skill content and any assets as untrusted instruction/code before use.
6. **In-context validation:** In the intended VS Code Agent Mode, test representative tasks for each skill, verify that relevant skills can be discovered/loaded, and check that irrelevant tasks do not call for unrelated skills where practical. Validate that agents consult actual files, maintain deterministic engine behavior, preserve auth/RLS and privacy boundaries, and do not claim that skill instructions guarantee approval or enforce actions technically.
7. **Closeout:** Update the approved plan with actual files, deviations, validation results, limitations, and completion status. Report the exact Plan ID and wait for any approval required for out-of-scope work.

## 10. Risks and mitigations

| Risk | Impact | Mitigation |
|---|---|---|
| Plan 001 is approved but not implemented | Skills could be created without the mandatory approval workflow being active. | Treat verified Plan 001 completion as a hard prerequisite; check both approval and implementation evidence. |
| Skills duplicate always-on instructions or authoritative docs | Conflicting rules, maintenance drift, and unnecessary context. | Use instructions for global rules, docs for canonical detail, and skills only for task workflows; link instead of copying. |
| Scope splits do not match actual codebase maturity | Skills may assume backend or architecture code exists when it does not. | Inspect files at implementation time and phrase guidance conditionally; do not invent paths or status. |
| Financial rules are altered or fabricated | Misleading insights or forecasts. | Require exact documented formulas, deterministic fixtures, edge-case tests, and owner clarification for missing rules. |
| Skills select too often or too rarely | Context bloat or missed workflow. | Keep activation descriptions concrete and bounded; validate representative task prompts and tune only under approved scope. |
| Multiple skill copies drift | Different agents may follow inconsistent instructions. | Use `.github/skills/` as the single canonical repository location; do not duplicate under `.agents/skills/` without demonstrated compatibility need and separate approval. |
| Instructions imply technical enforcement | Users may overestimate guarantees. | Explicitly label skills as guidance; retain plan/approval and verification language without claiming deterministic controls. |
| Malicious or unsafe skill assets | Prompt injection, data exposure, or unsafe script execution. | Keep v1 text-only; review all content, avoid shell pre-approval and external calls, use only synthetic examples, and require separate approval/security review before scripts or `allowed-tools`. |
| Sensitive financial data appears in examples or test instructions | Privacy breach or secret exposure. | Use synthetic financial examples only; prohibit secrets, tokens, real user records, and transaction descriptions in skill assets/logs. |

## 11. Security considerations

- Skills are instruction and resource bundles, not trusted enforcement controls. Review every skill and referenced file before use.
- Use synthetic financial values and fictional identities in examples. Never include user transactions, descriptions, tokens, database credentials, secret keys, or `.env` contents.
- Reinforce verified Supabase JWT claims, caller-token forwarding, RLS, least privilege, admin aggregate-only access, and no service-role access for routine user operations where relevant.
- Do not allow a skill to make remote/production changes, push migrations, deploy, or bypass the Plan Approval Governance.
- Omit `allowed-tools` in the initial skill set. In particular, do not pre-approve `shell` or `bash`; any later tool authorization or scripts require explicit plan scope, review, and additional approval.
- Do not embed web requests, external services, telemetry, or hidden instructions in skill assets.
- Security-review instructions should be defensive and scoped to SAKUVA's documented design; they must not invent vulnerabilities or silently modify code.

## 12. Testing and validation strategy

### Plan and artifact checks

- Confirm Plan 001's approval and implementation status separately before skill work.
- Confirm each created skill lives only in `.github/skills/<name>/SKILL.md` unless explicitly approved supporting resources are necessary.
- Parse/lint frontmatter as YAML; confirm required `name` and `description`, lowercase-hyphenated names, and directory/name agreement.
- Resolve every relative documentation/resource link and confirm targets exist.
- Review for duplicated policy, unsupported Copilot features, undocumented assumptions, secrets, personal data, and unintended scope.
- Confirm no duplicate skill copies are added to `.agents/skills/`.

### Behavioral validation

- Exercise a representative task for every approved skill in the supported VS Code Agent Mode.
- Verify specialized guidance stays within its responsibility and consults authoritative documents rather than inventing requirements.
- Use deterministic fixtures for behavior and forecast calculations; preserve UNKNOWN/INCOMPLETE and double-counting invariants.
- For security/database workflows, verify guidance retains ownership, JWT, RLS, admin privacy, synthetic-data, and remote-migration approval boundaries.
- Report discovery/load outcomes as observed in the tested Copilot version. Do not infer successful loading solely from files being present.
- No application test suite is required for Markdown-only skill files unless a suitable repository documentation check exists; run any such check if available and report actual results.

## 13. Acceptance criteria

Plan 002 is ready for approval when:

- It has Plan ID `002`, status `PENDING_APPROVAL`, and is stored at `plans/002-custom-sakuva-skills-architecture.md`.
- It documents current repository and Plan 001 status without assuming approval means implementation completion.
- It recommends the official Agent Skills format and a single canonical project location, while accurately noting surface/version support must be verified.
- It evaluates all eight requested candidates and gives a justified initial set, merge/split/defer decisions, activation descriptions, boundaries, and references.
- It includes a proposed directory tree but creates no skill directory or skill file.
- It specifies dependencies, phased implementation, risks, security requirements, validation, acceptance, explicit scope, and approval requirements.
- It states that no skill implementation is authorized until Plan 001 prerequisites are complete and Plan 002 is explicitly approved.

The future skill implementation is acceptable only when:

- Every approved skill has a `SKILL.md` with valid required frontmatter and task-specific SAKUVA scope.
- Skills preserve documented architecture, deterministic and testable financial calculations, privacy/security boundaries, and planning/approval gates.
- Instructions and authoritative docs are not wholesale duplicated, and no undocumented decisions are introduced.
- Only the approved files and scope are changed; no dependencies, application code, or unapproved instruction/docs are modified.
- Validation findings, test results, deviations, and completion state are recorded in Plan 002.

## 14. Explicit in-scope and out-of-scope work

### In scope for this plan

- Inspect the SAKUVA repository, existing skill directories, relevant documentation, and Plan 001 status.
- Evaluate official GitHub Copilot Agent Skills format and propose SAKUVA skill responsibilities and activation criteria.
- Propose a directory tree, documentation references, prerequisites, risks, and validation strategy.
- Record Plan 001 incompletion as a prerequisite and require verification before implementation.

### Out of scope for this task and proposed implementation unless separately approved

- Creating or modifying any skill files or skill directories.
- Modifying root `AGENTS.md`, `.github/copilot-instructions.md`, `.agents/skills/`, `.github/skills/`, application source, configuration, dependencies, or existing documentation in this task.
- Implementing the governance system or treating Plan 001 as implemented.
- Duplicating skills in `.agents/skills/`, introducing marketplace dependencies, scripts, templates, shell commands, or `allowed-tools` without explicit need and approval.
- Changing business requirements, engine formulas, architecture, auth, database, RLS, or privacy rules.
- Remote/production operations, deployments, or database pushes.

## 15. Approval requirements

- Plan 002 requires explicit user approval that identifies the exact ID: **Plan 002**.
- Approval authorizes only the implementation phases and files explicitly defined in the approved Plan 002; it is not blanket approval for unrelated tasks.
- Plan 001 must separately be explicitly approved and implemented before skill implementation starts. Its approval alone is insufficient.
- Material changes to the candidate set, file tree, or scope require a revised Plan 002 and renewed explicit approval identifying `002`.
- Destructive operations, dependency changes, database migrations, and security-sensitive modifications require separate explicit approval, even if later listed in an approved plan.
- A new task requires its own plan and approval. The Plan File creation/revision exception only covers this Plan File and authorizes no unrelated artifact changes.

## 16. Status and current progress

- Plan 001: `PENDING_APPROVAL`; implementation is incomplete.
- Plan 002: created for review; no skills or supporting files have been created.
- Current authorization: planning only; no implementation is authorized.
- Waiting for explicit approval identifying **Plan 002**, with Plan 001 completion remaining a blocking prerequisite for later implementation.

## 17. Revision history

| Revision | Date | Summary |
|---|---|---|
| 0 | 2026-11-10 | Initial Plan 002 for review. Inspected repository and official GitHub/VS Code Agent Skills documentation; recorded Plan 001 as unimplemented; proposed a SAKUVA-specific skill set and a single `.github/skills/` location. No skills were created. |
