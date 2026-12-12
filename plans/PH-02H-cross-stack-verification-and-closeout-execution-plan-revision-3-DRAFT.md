# SAKUVA — PH-02H Execution Plan: Cross-Stack Integration Verification, Security Audit, CP-05 Closure & PH-02 Closeout — Revision 3 (DRAFT)

> **GOVERNANCE NOTICE:** This document is a **proposed Revision 3 draft (`DRAFT — AWAITING PROJECT OWNER APPROVAL`)**. **`PH-02H-Closeout` Revision 2** ([plans/PH-02H-cross-stack-verification-and-closeout-execution-plan.md](file:///D:/Flutter/sakuva/plans/PH-02H-cross-stack-verification-and-closeout-execution-plan.md)) **remains the currently approved and governing execution plan** until this Revision 3 draft receives explicit Project Owner approval. Under Revision 2, Row 4 remains `DEFERRED` (not waived) and `PH-02H` remains `BLOCKED`. Nothing in this draft approves the proposed waiver, activates Revision 3, declares any milestone complete, or authorizes closeout execution.

## 1. Metadata and Revision

- **Plan ID:** `PH-02H-Closeout`
- **Revision:** `Revision 3 (DRAFT)`
- **Document Status:** `DRAFT — AWAITING PROJECT OWNER APPROVAL`
- **Supersedes:** `PH-02H-Closeout` `Revision 2` ([plans/PH-02H-cross-stack-verification-and-closeout-execution-plan.md](file:///D:/Flutter/sakuva/plans/PH-02H-cross-stack-verification-and-closeout-execution-plan.md)) — **only upon explicit Project Owner approval** *(Revision 2 remains governing until approved)*
- **Governing Parent Plan:** [plans/011-ph02-core-financial-management.md](file:///D:/Flutter/sakuva/plans/011-ph02-core-financial-management.md) (`Plan 011 Revision 2`, Approved `2026-11-23`)
- **Governance Policy Reference:** [plans/001-plan-approval-governance.md](file:///D:/Flutter/sakuva/plans/001-plan-approval-governance.md) (`Plan 001 Revision 2` — Material Scope & Acceptance-Criteria Change Rule, `L129–L140`)
- **Supporting Technical Assessment & Report References:**
  - `PH-02H-ROW4-ASSESSMENT` (read-only technical and governance assessment, `2026-11-25`)
  - [plans/PH-02H-cross-stack-verification-and-closeout-report.md](file:///D:/Flutter/sakuva/plans/PH-02H-cross-stack-verification-and-closeout-report.md) (`Revision 1`, Status: `BLOCKED`)
- **Stage 2B Parent & Sub-Stage References:**
  - [plans/PH-02G-stage-2B-execution-plan-revision-4.md](file:///D:/Flutter/sakuva/plans/PH-02G-stage-2B-execution-plan-revision-4.md) (`Revision 4`, Approved)
  - [plans/PH-02G-stage-2B-4-router-integration-execution-plan.md](file:///D:/Flutter/sakuva/plans/PH-02G-stage-2B-4-router-integration-execution-plan.md) (`Revision 2`, Approved & Implemented)
  - [plans/PH-02G-stage-2B-1-budget-verification-closeout-report.md](file:///D:/Flutter/sakuva/plans/PH-02G-stage-2B-1-budget-verification-closeout-report.md) (`VERIFIED`)
  - [plans/PH-02G-stage-2B-2-daily-tracking-verification-closeout-report.md](file:///D:/Flutter/sakuva/plans/PH-02G-stage-2B-2-daily-tracking-verification-closeout-report.md) (`VERIFIED`)
  - [plans/PH-02G-stage-2B-3-settings-verification-closeout-report.md](file:///D:/Flutter/sakuva/plans/PH-02G-stage-2B-3-settings-verification-closeout-report.md) (`VERIFIED — MILESTONE CLOSED`)
- **Roadmap Reference:** [docs/DEVELOPMENT_ROADMAP.md](file:///D:/Flutter/sakuva/docs/DEVELOPMENT_ROADMAP.md)
- **Project Root:** `D:\Flutter\sakuva`
- **Created:** `2026-11-25`
- **Last Revised:** `2026-11-25` (`Revision 3 DRAFT` — Owner Review Corrections Applied)
- **Revision 3 Rationale:** Per [Plan 001 (`L133, L137, L140`)](file:///D:/Flutter/sakuva/plans/001-plan-approval-governance.md#L133-L140), waiving a mandatory verification check (`AC-2` Row 4 — Local Uvicorn `401` Probe) is a **material acceptance-criteria change** that requires a revised plan and explicit Project Owner approval. Because [Plan 011 Revision 2](file:///D:/Flutter/sakuva/plans/011-ph02-core-financial-management.md#L445) independently lists a local Uvicorn probe at `L445` and `L549`, Revision 3 also explicitly establishes Project Owner parent-plan exception authority as a prerequisite before any Row 4 waiver can take effect. Revision 3 proposes a **narrowly scoped, PH-02H-only formal waiver of Row 4 (`DEC-PH02H-04`)** following Owner Decision Option 4-C (preserving Plan 010 `D-08` `AUTHORIZED_SUPABASE_HOST` untouched), makes `AC-2` evidence traceability auditable against preserved summaries, standardizes milestone status terminology (`COMPLETED` vs. `COMPLETE WITH LIMITATIONS`), and aligns the closeout documentation allowlist to include updating `plans/PH-02H-cross-stack-verification-and-closeout-report.md` (`Revision 2`).
- **Exact Scope of Proposed Material Acceptance-Criteria Change:**
  1. Reclassify Row 4 (`Local Uvicorn 401 Probe` on `127.0.0.1:8016`) from `Must re-verify` (Revision 2) to **`WAIVED_BY_OWNER — PROPOSED, PENDING APPROVAL`** — transitioning to `WAIVED_BY_OWNER` for `PH-02H` only after all applicable approval prerequisites (`PH-02H-Closeout` Revision 3, `DEC-PH02H-04`, and explicit Project Owner resolution of the `Plan 011` `L445`/`L549` exception) are satisfied; never reported as `PASS`.
  2. Update `AC-2` to preserve strict exit-code `0` requirements on all non-waived mandatory checks (Rows 1, 2, 3, 5, and 7), separate preserved historical evidence from closeout verification requirements so unavailable details are never over-claimed, and track Row 4 explicitly as an owner-waived limitation.
  3. Record Row 2 execution provenance accurately as Owner Host PowerShell (`Option 1`, `ENV_RESTORED=TRUE`) following the verified Windows Standard Sandbox loopback socket restriction.
  4. Include updating existing [plans/PH-02H-cross-stack-verification-and-closeout-report.md](file:///D:/Flutter/sakuva/plans/PH-02H-cross-stack-verification-and-closeout-report.md) (`Revision 1` → `Revision 2`) alongside the three Revision 2 closeout documentation files so `AC-1` accurately accounts for final closeout reporting.
  5. Define **`COMPLETE WITH LIMITATIONS`** as the target milestone closeout-report classification (distinct from the canonical `COMPLETED` roadmap/plan lifecycle status in `docs/DEVELOPMENT_ROADMAP.md` `L36` and `Plan 001` `L99`, subject to owner confirmation), achievable **only after** all approval prerequisites, non-waived criteria, `CP-05` closeout docs, `Plan 011` / `DEVELOPMENT_ROADMAP.md` sync, and final report updates are complete.
- **Implementation Authorization for Revision 3:** `NOT_AUTHORIZED` *(this draft authorizes zero implementation, documentation, code, test, database, or Git modifications; explicit Project Owner approval of `PH-02H-Closeout` Revision 3, `DEC-PH02H-04`, and the `Plan 011` `L445`/`L549` exception prerequisite is mandatory before any closeout execution)*

### Revision History

| Revision | Date | Status | Summary |
| --- | --- | --- | --- |
| **Revision 1** | `2026-11-25` | `SUPERSEDED` | Initial PH-02H Execution Plan consolidating formal `PH-02G` Stage 2B-4 / `CP-05` closure, `backend/tests/integration/test_ph02_core_journey.py` end-to-end verification, cross-stack final validation matrix, security & environment-file audit findings (zero secret values exposed), `P11-O04`/`P11-O05` authorization discrepancy reconciliation, and Plan 011 / `DEVELOPMENT_ROADMAP.md` closeout synchronization. |
| **Revision 2** | `2026-11-25` | `APPROVED — CURRENTLY GOVERNING` | Integrated binding owner decisions (`DEC-PH02H-01` Option B, `DEC-PH02H-02` Option A, `DEC-PH02H-03`) and five technical rigor improvements (fail-fast exit codes, reproducible OpenAPI/fixture validation, realistic warning review, 5-tier synthetic-vs-live boundary, 6-field stop-on-defect procedure). Approved and executed for `test_ph02_core_journey.py` and Rows 1, 2, 3, 5, 7; currently `BLOCKED` pending Row 4 (`DEFERRED` under Option 4-C) and 3-file closeout documentation execution. |
| **Revision 3 (DRAFT)** | `2026-11-25` | `DRAFT — AWAITING PROJECT OWNER APPROVAL` | Initial Revision 3 draft proposing formal, PH-02H-only waiver of mandatory Row 4 (`Local Uvicorn 401 Probe`) via `DEC-PH02H-04` (`PENDING`), preserving Plan 010 `D-08` untouched, preserving exact `TestClient`/historical Uvicorn technical distinctions and timestamp-only evidence wording, revising `AC-2`, adding `PH-02H` Final Report `Revision 2` to the doc allowlist, and proposing `COMPLETE WITH LIMITATIONS` as target closeout classification. |
| **Revision 3 (DRAFT — Review Corrections)** | `2026-11-25` | `DRAFT — AWAITING PROJECT OWNER APPROVAL` | Applied Project Owner review Corrections A–D: (A) added explicit Parent-Plan Governance & Waiver Authority clause clarifying `Plan 001` (`L81, L129–L140`) vs. `Plan 011` (`L445, L549`) prerequisite; (B) standardized `COMPLETED` (roadmap/plan lifecycle status per `DEVELOPMENT_ROADMAP.md` `L36` & `Plan 001` `L99`) vs. `COMPLETE WITH LIMITATIONS` (closeout-report classification) consistently across Sections 1, 2, 5, 9, 10, 14, and 15; (C) separated preserved historical evidence from closeout acceptance requirements in `AC-2` so unverified Row 2 skipped/xfail/warning facts are never over-claimed; and (D) added a central Status & Verification Terminology table. |

### Status and Verification Terminology

To prevent status ambiguity across execution plans, closeout reports, and the development roadmap, this document uses the following definitions consistently (aligned with [Plan 001 (`L92–L102`)](file:///D:/Flutter/sakuva/plans/001-plan-approval-governance.md#L92-L102), [Plan 011 (`L544`)](file:///D:/Flutter/sakuva/plans/011-ph02-core-financial-management.md#L544), and [docs/DEVELOPMENT_ROADMAP.md (`L31–L36`)](file:///D:/Flutter/sakuva/docs/DEVELOPMENT_ROADMAP.md#L31-L36)):

| Status | Scope / Layer | Meaning |
| --- | --- | --- |
| **`PASS`** | Verification check | Verification was actually executed, satisfied its defined criteria, and has supporting evidence. |
| **`WAIVED` / `WAIVED_BY_OWNER`** | Verification check | A specific requirement was formally exempted through an authorized Project Owner decision after all approval prerequisites were fulfilled. It is **not** a successful test result and must never be recorded as `PASS`. |
| **`DEFERRED`** | Verification check | Verification has not been performed and has not been formally waived. |
| **`COMPLETED`** | Roadmap & Plan lifecycle (`DEVELOPMENT_ROADMAP.md` `L36`, `Plan 001` `L99`) | Canonical administrative/roadmap lifecycle state indicating approved plan scope and applicable acceptance criteria are met and recorded, with residual gaps, formally approved waivers, and unrun checks explicitly recorded. *(Note: `DEVELOPMENT_ROADMAP.md` `L31–L36` restricts task/phase statuses strictly to `NOT_STARTED`, `IN_PROGRESS`, `BLOCKED`, or `COMPLETED`.)* |
| **`COMPLETE WITH LIMITATIONS`** | Milestone closeout classification (Closeout Reports) | Milestone-level verification/closeout classification assigned **only after** all applicable acceptance criteria are satisfied, formally approved waivers are recorded, all closeout deliverables are finished, and remaining non-blocking limitations are documented. |

**Binding Terminology Rules:**
- Row 4 remains **`DEFERRED`** while Revision 2 is still the governing plan.
- Row 4 may only transition to **`WAIVED_BY_OWNER`** after **all** applicable approval prerequisites (see Parent-Plan Governance Clause below) have been fulfilled.
- Row 4 must **never** be recorded as **`PASS`**.
- Neither **`COMPLETE WITH LIMITATIONS`** nor **`COMPLETED`** is an achieved status merely because Revision 3 has been drafted or approved; all remaining acceptance criteria and closeout deliverables must still be satisfied first.

### Waiver Authority and Parent-Plan Governance Clause (`Plan 001` & `Plan 011`)

Direct inspection of [Plan 001 Revision 2 (`L81, L129–L140`)](file:///D:/Flutter/sakuva/plans/001-plan-approval-governance.md#L81-L140) and [Plan 011 Revision 2 (`L445, L549`)](file:///D:/Flutter/sakuva/plans/011-ph02-core-financial-management.md#L445) establishes:

1. **Exact Plan-ID Approval Boundary (`Plan 001` `L81, L133, L140`):** Approval authorizes only the exact named Plan ID and revision; a material change to acceptance criteria or verification requires explicit renewed Project Owner approval. Neither `Plan 001` nor `Plan 011` contains a governance rule stating that approving a child execution plan (`PH-02H-Closeout`) automatically waives or amends a requirement established in its parent plan (`Plan 011 Revision 2`).
2. **Independent Parent-Plan Requirement (`Plan 011` `L445, L549`):** `Plan 011 Revision 2` independently lists `Uvicorn probe` (`L445`, `PH-02H` Acceptance Criterion 3) and `local Uvicorn probe` (`L549`, Definition of Done item 4).
3. **Unresolved Approval-Mechanism Uncertainty & Mandatory Prerequisite:** Because the source governance documents do not establish automatic child-to-parent waiver delegation, **approval of `PH-02H-Closeout` Revision 3 alone cannot be assumed to waive `Plan 011 Revision 2` (`L445`, `L549`)**. Before Row 4 may transition from `DEFERRED` to `WAIVED_BY_OWNER` and before closeout execution begins, the Project Owner must explicitly satisfy **both**:
   - **(a)** Explicit approval of **`PH-02H-Closeout` Revision 3** and **`DEC-PH02H-04`**; **AND**
   - **(b)** Explicit Project Owner resolution of the parent-plan `Plan 011 Revision 2` (`L445`, `L549`) Uvicorn requirement — either by explicitly authorizing in writing a **narrowly scoped `PH-02H`-only exception to `Plan 011 Revision 2` (`L445`, `L549`)** alongside `DEC-PH02H-04`, **OR** by directing a separate `Plan 011` revision/amendment as a prerequisite before `PH-02H` closeout proceeds.
4. **Strict Non-Expansion Boundary:** Any approved exception applies **exclusively to `PH-02H`**, does **not** waive verification requirements for `PH-03` or any subsequent milestone, and alters **zero** other `Plan 011` requirements beyond the specific exception explicitly approved by the Project Owner.

---

## 2. Purpose and Scope

Strictly **after** all approval prerequisites in Section 1 (`PH-02H-Closeout` Revision 3, `DEC-PH02H-04`, and explicit Project Owner resolution of the `Plan 011` `L445`/`L549` exception) are fulfilled, complete **PH-02H** per [Plan 011 Revision 2](file:///D:/Flutter/sakuva/plans/011-ph02-core-financial-management.md#L435-L460) to:

1. **Formally close `PH-02G` Stage 2B-4 & Checkpoint `CP-05`** by creating `plans/PH-02G-stage-2B-4-router-integration-verification-closeout-report.md` and recording `PH-02G` / `CP-05` completion in Plan 011, preserving owner-confirmed Host PowerShell test evidence verbatim (`+7`, `+14`, `+146`).
2. **Preserve the completed and verified backend core journey test** ([backend/tests/integration/test_ph02_core_journey.py](file:///D:/Flutter/sakuva/backend/tests/integration/test_ph02_core_journey.py) — already created under Revision 2, 1-line `PUT → PATCH` fix authorized and verified via Owner Host PowerShell `6/6` focused and `75/75` full backend suite passing with `ENV_RESTORED=TRUE`).
3. **Preserve all verified cross-stack validation and security audit results** across Row 1 (OpenAPI/fixtures), Row 2 (Owner Host PowerShell `pytest`), Row 3 (`SERVICE_ROLE_REFS=0` + `.env*` hygiene), Row 5 (Next.js `npm test`/`typecheck`/`lint`), and Row 7 (Flutter `dart format`/`dart analyze`), alongside previously verified evidence (Rows 6, 8, 9) and the **proposed formal PH-02H-only waiver of Row 4 (`DEC-PH02H-04` — `PENDING`)**.
4. **Synchronize project governance documentation** (`plans/PH-02G-stage-2B-4-router-integration-verification-closeout-report.md`, `plans/011-ph02-core-financial-management.md`, `docs/DEVELOPMENT_ROADMAP.md`, and `plans/PH-02H-cross-stack-verification-and-closeout-report.md` `Revision 2`) — strictly **after** all approval prerequisites and remaining acceptance criteria are satisfied — recording the target milestone closeout classification **`COMPLETE WITH LIMITATIONS`** in the `PH-02H` final report, and (subject to explicit Project Owner confirmation of status mapping) recording roadmap/plan lifecycle status **`COMPLETED`** (with explicit `COMPLETE WITH LIMITATIONS` notes and residual limitations per `DEVELOPMENT_ROADMAP.md` `L36` & `Plan 001` `L99`) for `PH-02`, `F2-01`, `F2-02`, `F2-03`, and `F3-01` (aligned per `P11-D01` Option A), synchronizing `P11-O04`, preserving `P11-O05` as `NOT_AUTHORIZED` (`DEC-PH02H-01` Option B), recording the approved Row 4 waiver transparently as `WAIVED_BY_OWNER` (never `PASS`), and preserving all deferred validations before future `PH-03` (`F3-02`) planning.

**Explicitly Out of Scope (Preserved Unchanged from Revision 2):** `PH-03` (`F3-02`), `PH-04`, `PH-05`, `PH-06`, `P11-O07` Git checkpointing, `P11-O05` retroactive ratification or dependency modifications, Plan 010 `D-08` or `backend/app/core/config.py` modifications, security validation bypasses, Next.js production rebuild (`DEC-PH02H-02` Option A), `BypassSandbox: true` execution, remote Supabase pushes/E2E, physical Android UAT, environment-file modifications (`DEC-PH02H-03`), schema/contract changes, and production deployment.

---

## 3. Verified Baseline and Execution State (As of `2026-11-25`)

Directly verified against the live repository and executed evidence under governing Revision 2:

| Area | Verified Repository & Execution Evidence | Status |
| --- | --- | --- |
| **Git Baseline & Working Tree** | Branch `feature/f1-03-database-foundation`, `HEAD 72a8537` (`chore: checkpoint completed PH-01 baseline`); `138` pre-draft working-tree entries (`0` Git write operations performed). | Verified |
| **Checkpoints `CP-01`–`CP-04`** | `CP-01` (`PH-02A`, `70/70` pgTAP local), `CP-02` (`PH-02B`–`PH-02D`, `39` live routes, `69/69` pytest), `CP-03` (`PH-02E`, `34/34` frontend tests + Webpack build), `CP-04` (`PH-02F`, `54/54` frontend tests + Webpack build, all `6` user routes dynamic `ƒ`) recorded `COMPLETED` in [Plan 011](file:///D:/Flutter/sakuva/plans/011-ph02-core-financial-management.md#L589-L744). | `COMPLETE — VERIFIED` |
| **Stage 2B-1, 2B-2, 2B-3** | Audited verification closeout reports exist under `plans/` (`96`, `119`, `139` passing host tests). | `COMPLETE — VERIFIED` |
| **Stage 2B-4 (`lib/app/router.dart` & `test/app/stage2b_router_test.dart`)** | `lib/app/router.dart` (`385` lines, `0` live-API `_StageOneRouteSlot` placeholders); `test/app/stage2b_router_test.dart` (`1,131` lines, `7` tests); `test/app/router_test.dart` (`502` lines, `14` tests untouched); preserved Owner Host PowerShell `+7`, `+14`, `+146: All tests passed!`; re-verified Sandbox `dart format` (`52 files, 0 changed`) & `dart analyze` (`No issues found!`). | `TECHNICALLY VERIFIED — FORMAL CP-05 CLOSEOUT PENDING` |
| **Backend Production Files (`backend/app/`)** | Filesystem inspection of all `54` `.py` files under `backend/app/` shows the latest modification timestamp is `backend/app/main.py` at `2026-11-23T23:19:02` (`PH-02D` / `CP-02`). *(Described precisely as **filesystem modification-timestamp evidence**, as `CP-02` was not committed as an independent Git baseline commit against which cryptographic content identity could be diffed.)* | Timestamp Evidence Only |
| **`PH-02H` Completed Work (Under Rev. 2)** | Created [backend/tests/integration/test_ph02_core_journey.py](file:///D:/Flutter/sakuva/backend/tests/integration/test_ph02_core_journey.py) (`796` lines, `6` tests; authorized 1-line `L648` `PUT → PATCH` fix applied); passed Row 1 (`39/67` OpenAPI `3.1.0`), Row 2 (Owner Host PowerShell `6/6` in `1.90s`, `75/75` in `6.28s`, `ENV_RESTORED=TRUE`), Row 3 (`SERVICE_ROLE_REFS=0` + `.env*` hygiene), Row 5 (`54/54` Next.js + `typecheck` + `lint`), Row 7 (Flutter `format`/`analyze`). Created [PH-02H Report Rev. 1](file:///D:/Flutter/sakuva/plans/PH-02H-cross-stack-verification-and-closeout-report.md) (`BLOCKED`). | `PARTIALLY EXECUTED — BLOCKED ON ROW 4 & CLOSEOUT DOCS` |
| **`PH-02H` Pending Closeout Deliverables** | Row 4 (`DEFERRED` under Option 4-C → proposed `WAIVED_BY_OWNER` in this draft); `plans/PH-02G-stage-2B-4-router-integration-verification-closeout-report.md` absent; `Plan 011` still at `CP-04`; `docs/DEVELOPMENT_ROADMAP.md` still at `PH-02D` (`2026-11-23`); `PH-02H` Report still at `Revision 1` (`BLOCKED`). | `PENDING REVISION 3 APPROVAL` |

### Verified Environment-File Security Baseline (Zero Secret Values Exposed)

Directly verified read-only (`DEC-PH02H-03`, untouched):
- `frontend/.env.example`: Tracked in Git (`git ls-files '*env*'`) and intentionally deleted in the working tree (`D frontend/.env.example`).
- `frontend/.env.local`: Strictly ignored by Git (`git check-ignore -v frontend/.env.local` → `frontend/.gitignore:4:.env.local` and root `.gitignore:56:.env.*`), untracked, and unstaged; contains only `NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY`, and server-only `FASTAPI_BASE_URL` (zero service-role keys; zero values read or printed).
- Tracked `*env*` files: Only `backend/.env.example`, `frontend/.env.example` (working-tree `D`), and `frontend/next-env.d.ts`.

---

## 4. Exact Implementation File Allowlist (`1` File Only — Already Completed & Verified Under Revision 2)

| # | File Path | Action | Status Under Revision 2 | Scope |
| --- | --- | --- | --- | --- |
| 1 | [backend/tests/integration/test_ph02_core_journey.py](file:///D:/Flutter/sakuva/backend/tests/integration/test_ph02_core_journey.py) | **CREATE** | **Already Created & Verified** (`796` lines, `6/6` passed in `1.90s`, `75/75` full suite in `6.28s`, `ENV_RESTORED=TRUE`) | End-to-end `PH-02` + `F3-01` core journey integration, `f1-02-core.json` reconciliation, User A/User B isolation, admin financial-detail denial, authentication (`401` `ErrorEnvelope`), and detail-vs-summary conflict safeguards using existing `create_app()`, `TestClient`, and `SyntheticPostgRESTStore`. |

Zero additional code or test modifications are authorized under Revision 3. Zero modifications to `backend/app/**`, existing `backend/tests/**`, `frontend/**`, `lib/**`, `test/**`, `contracts/**`, or `supabase/**` are authorized. If any unexpected defect were discovered during closeout, execution must stop immediately and follow Section 13's 6-field **Stop-on-Defect Reporting Procedure**.

---

## 5. Exact Closeout Documentation File Allowlist (`4` Files — Strictly After All Approval Prerequisites)

Documentation updates occur **only after** all Section 1 approval prerequisites (`PH-02H-Closeout` Revision 3, `DEC-PH02H-04`, and explicit Project Owner resolution of the `Plan 011` `L445`/`L549` exception) are fulfilled and all non-waived acceptance criteria are confirmed:

| # | File Path | Action | Scope |
| --- | --- | --- | --- |
| 1 | `plans/PH-02G-stage-2B-4-router-integration-verification-closeout-report.md` | **CREATE** | Formal Stage 2B-4 & `CP-05` verification closeout report matching Stage 2B-1/2B-2/2B-3 13-section provenance conventions and preserving owner-confirmed Host PowerShell results verbatim (`+7`, `+14`, `+146`). |
| 2 | [plans/011-ph02-core-financial-management.md](file:///D:/Flutter/sakuva/plans/011-ph02-core-financial-management.md) | **MODIFY** | Record `PH-02G` / `CP-05` formal closure, `PH-02H` execution evidence, explicit owner-approved Row 4 waiver (`DEC-PH02H-04` and the approved `Plan 011` `L445`/`L549` exception — never `PASS`), `P11-O05` preserved as `NOT_AUTHORIZED` with unratified historical discrepancy note (`DEC-PH02H-01` Option B), and Plan 011 lifecycle status update (`COMPLETED` per `Plan 001` `L99` with explicit `COMPLETE WITH LIMITATIONS` closeout note, subject to owner status confirmation). |
| 3 | [docs/DEVELOPMENT_ROADMAP.md](file:///D:/Flutter/sakuva/docs/DEVELOPMENT_ROADMAP.md) | **MODIFY** | Synchronize `§3` (`PH-02` roadmap lifecycle status `COMPLETED` per `DEVELOPMENT_ROADMAP.md` `L36` with explicit `COMPLETE WITH LIMITATIONS` closeout note, subject to owner confirmation; `PH-03` aligned per `P11-D01` Option A and Plan 011 `§6`), `§4` (`F2-01`–`F2-03` & `F3-01`), `§5` (current position, verified `P11-O04`/`PH-02E`–`PH-02H`, open `P11-O07`, `P11-O05` `NOT_AUTHORIZED` discrepancy per `DEC-PH02H-01` Option B, Row 4 owner waiver per `DEC-PH02H-04`), `§6` (dated verification rows accurately distinguishing sandbox, Owner Host PowerShell, prior checkpoint evidence, `WAIVED_BY_OWNER` Row 4, and deferred validations), and `§7` (change history), pointing next planning focus to `PH-03` (`F3-02`). |
| 4 | [plans/PH-02H-cross-stack-verification-and-closeout-report.md](file:///D:/Flutter/sakuva/plans/PH-02H-cross-stack-verification-and-closeout-report.md) | **MODIFY** | Update from `Revision 1` (`BLOCKED`) to `Revision 2` (target closeout classification: `COMPLETE WITH LIMITATIONS`), preserving Revision 1 history, recording the owner-approved `DEC-PH02H-04` Row 4 waiver (explicitly `WAIVED_BY_OWNER`, never `PASS`), recording `AC-2` auditable evidence and any non-independently-established Row 2 summary gaps transparently, confirming `CP-05` formal closure and `Plan 011`/`DEVELOPMENT_ROADMAP.md` synchronization, and preserving all non-blocking limitations transparently. |

*(Note: Upon Project Owner approval of Revision 3, this draft may either be finalized as the approved Revision 3 record or explicitly cross-referenced in the approval ledger per owner direction; no automatic overwrite of Revision 2 is performed without instruction.)*

---

## 6. Explicit Prohibited Files and Operations

Strictly **PROHIBITED** throughout `PH-02H` Revision 3:

- **Protected Code & Config:** Zero edits to `backend/app/**` (including `backend/app/core/config.py` and Plan 010 `D-08` `AUTHORIZED_SUPABASE_HOST`), `backend/tests/**`, `frontend/**`, `lib/**`, `test/**`, `pubspec.yaml`, `pubspec.lock`, `contracts/openapi.json`, `contracts/fixtures/f1-02-core.json`, `supabase/**`, `.gitignore`, `frontend/.gitignore`, `frontend/.env.example`, `frontend/.env.local`, or `backend/.env*`.
- **Protected Historical Docs:** Zero edits to `plans/PH-02H-cross-stack-verification-and-closeout-execution-plan.md` (approved Revision 2 remains preserved intact), `plans/PH-02G-stage-2B-execution-plan-revision-{1,2,3,4}.md`, `plans/PH-02G-stage-2B-{1,2,3,4}-*execution-plan*.md`, `plans/PH-02G-stage-2B-{1,2,3}-*closeout-report.md`, `docs/{BRD,PRD,TDD,ARCHITECTURE_TECH_STACK_SAKUVA_v1.2,AGENTS,copilot-instructions}.md`, or root `AGENTS.md`.
- **Prohibited Operations:**
  - Zero bypass of `Settings.validate_postgrest_target()` or Plan 010 `D-08`.
  - Zero remote Supabase operations, remote migrations, live external E2E claims, or production-readiness claims.
  - Zero new migrations, seed changes, or schema changes (`M-01`/`M-03`/`M-04` remain local-only).
  - Zero OpenAPI contract or architectural changes.
  - Zero `PH-03`, `PH-04`, `PH-05`, or `PH-06` implementation authorization.
  - Zero deployment, `BypassSandbox: true` invocations, or dependency installs/upgrades (`P11-O05` remains `NOT_AUTHORIZED`).
  - Zero Git write operations (`git add`, `commit`, `push`, `reset`, `checkout`, `clean`, `stash`, `rebase`, branch changes). **`P11-O07` Git checkpointing remains strictly `NOT_AUTHORIZED`.**
  - Zero cleanup, deletion, or normalization of pre-existing uncommitted working-tree changes (`batch-report.yaml`, `.github/modernize/`, `D frontend/.env.example`, etc.).
  - Zero `flutter test` execution inside the Antigravity sandbox (Policy 1).

---

## 7. Integration Test Scenarios (`backend/tests/integration/test_ph02_core_journey.py` — Verified `6/6` Passed)

All `6` scenarios specified in Revision 2 are implemented in [backend/tests/integration/test_ph02_core_journey.py](file:///D:/Flutter/sakuva/backend/tests/integration/test_ph02_core_journey.py) (`796` lines) and verified on Owner Host PowerShell (`6 passed in 1.90s`, `RC_PYTEST_JOURNEY=0`; full suite `75 passed in 6.28s`, `RC_PYTEST_ALL=0`; `ENV_RESTORED=TRUE`):

1. `test_full_end_to_end_core_financial_journey_adult_user` (`L167–L369`) — `PASSED`
2. `test_f3_01_daily_tracking_and_anti_double_counting_conflict_safeguards` (`L371–L502`) — `PASSED`
3. `test_under_18_consent_recording_and_ordering_p11_d08` (`L504–L562`) — `PASSED`
4. `test_user_isolation_system_category_protection_and_admin_financial_denial` (`L564–L710`; authorized 1-line `L648` `PUT → PATCH` fix applied) — `PASSED`
5. `test_authentication_and_error_envelope_consistency` (`L712–L737`) — `PASSED`
6. `test_deterministic_f1_02_core_fixture_cross_check` (`L739–L792`) — `PASSED`

---

## 8. Security Verification Requirements

Completed read-only and automated security checks preserved verbatim (zero security requirements relaxed):

1. **Zero Service-Role Credential Usage in Backend (`PASS` — Static Scan):** `backend/app/**/*.py` confirmed `SERVICE_ROLE_REFS=0`.
2. **Caller-Scoped JWT & PostgREST Isolation (`PASS` — Automated Synthetic Suite):** Verified by `test_ph02_core_journey.py`, `test_postgrest_client.py`, `test_auth.py`, and `test_me_production_wiring.py` within the `75/75` Owner Host PowerShell run.
3. **Admin Privacy & Under-18 Consent Fail-Closed Enforcement (`PASS` — Synthetic/Mocked Suites):** Confirmed across `test_ph02_core_journey.py`, `frontend/tests/portal-security.test.mjs` (`54/54`), and preserved Flutter Stage 2B-3/2B-4 suites (`146/146`). Pre-pilot institutional/legal review (`P11-D08`) remains mandatory before any real-user pilot.
4. **Environment-File & `.gitignore` Hygiene (`PASS` — Static Check):** `frontend/.env.local` ignored (`frontend/.gitignore:4`), untracked, unstaged; zero secret values exposed (`DEC-PH02H-03`).
5. **Plan 010 `D-08` Host Lock Preserved (`PASS` — Static Inspection):** `AUTHORIZED_SUPABASE_HOST` and `Settings.validate_postgrest_target()` in `backend/app/core/config.py` remain completely unchanged.
6. **Zero Unintended Scope Creep (`PASS` — OpenAPI Check):** `39` live FastAPI operations match `contracts/openapi.json` (`67` total ops) with `0` unapproved `PH-03`/`PH-04`/`PH-05` routes.

---

## 9. Validation Commands, Proposed Row 4 Waiver & Revised Acceptance Criteria

### Mandatory PowerShell Command Exit-Code Reliability Rule (Preserved Unchanged)

Raw `;`-chaining that could mask an earlier non-zero exit code remains strictly prohibited. Every executed command must run independently or check `$LASTEXITCODE` immediately after each step (`if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }`), record individual exit codes, and fail fast on non-zero exit.

### Proposed Row 4 Disposition (`WAIVED_BY_OWNER — PROPOSED, PENDING APPROVAL`)

- **Status under Governing Revision 2:** `DEFERRED` (Owner Decision Option 4-C) — **not waived** (`PH-02H` currently `BLOCKED`).
- **Proposed Status under Revision 3:** **`WAIVED_BY_OWNER — PROPOSED, PENDING APPROVAL`** *(transitions to `WAIVED_BY_OWNER` **only** after all applicable approval prerequisites in Section 1 — `PH-02H-Closeout` Revision 3, `DEC-PH02H-04`, and explicit Project Owner resolution of the `Plan 011 Revision 2` `L445`/`L549` exception — have been fulfilled; MUST **never** be reported as `PASS`)*.
- **Original Requirement & Mandatory Status:** Start local `uvicorn app.main:app --host 127.0.0.1 --port 8016`, send unauthenticated `GET` probes to `/api/v1/{me,profile,periods,expenses,budgets,dashboard/summary,tracking/days/2026-11-05}`, verify HTTP `401` with `ErrorEnvelope` (`success: false`, `error_code: "UNAUTHORIZED"`), and stop cleanly — originally classified `Must re-verify` under Revision 2 `AC-2` (`L237, L268`) and listed in `Plan 011 Revision 2` (`L445, L549`).
- **Reason Execution Was Deferred (Option 4-C):**
  1. Inside Antigravity Windows Standard Sandbox (`BypassSandbox: false`), Python 3.13's `socket._fallback_socketpair()` hangs on loopback `accept()`, blocking `uvicorn` (zero `BypassSandbox: true` authorized).
  2. When preparing an isolated Owner Host PowerShell runner, static inspection of [backend/app/core/config.py](file:///D:/Flutter/sakuva/backend/app/core/config.py#L6-L117) and [backend/app/main.py](file:///D:/Flutter/sakuva/backend/app/main.py#L43-L47) proved that Plan 010 `D-08` hardcodes `AUTHORIZED_SUPABASE_HOST = "zustwhsvmpxkqkzwmhva.supabase.co"` in `Settings.validate_postgrest_target()`, causing unmodified `uvicorn app.main:app` to fail immediately at startup with `pydantic.ValidationError` for any synthetic non-project hostname.
  3. The Project Owner selected **Option 4-C (Defer / Separate Remediation Plan)** to avoid both configuring the real Supabase project domain in local probe env vars and bypassing `Settings.validate_postgrest_target()` or editing `config.py`.
- **Technical Assessment Findings & Explicit Non-Equivalence:**
  - **Current `TestClient` Evidence (Corroborating, Not Equivalent):** Owner Host PowerShell verified `75/75` backend tests (`6/6` in `test_ph02_core_journey.py`, `RC_PYTEST_ALL=0`, `ENV_RESTORED=TRUE`). Across `test_ph02_core_journey.py:712-725` (`5` routes), `test_me.py:74-86`, and `test_budgets.py:75-89`, all `7` Row 4 route families are tested against real `create_app()` and real `HTTPBearer`/`get_principal` dependencies returning HTTP `401` with `ErrorEnvelope` (`UNAUTHORIZED`), while `test_me_production_wiring.py:74` exercises `with TestClient(create_app())` `lifespan` + `Settings()` on an authenticated path. **However, `TestClient` `401` tests do not exercise a live Uvicorn TCP listener, HTTP/1.1 wire framing, or `lifespan` startup in the unauthenticated `401` tests.**
  - **Historical Uvicorn Evidence (Corroborating, Not a Fresh `PH-02H` Probe):** Repository records document prior `2026-11-23` live Uvicorn `401` probes across `PH-01E-04` (`127.0.0.1:8012`), `PH-02B` (`:8013`), `PH-02C` (`:8014`), and `PH-02D`/`CP-02` (`:8015`). **However, raw startup commands, environment details, provenance, raw HTTP bodies, and a single combined 7-route post-`PH-02D` run are not preserved verbatim**, so historical `CP-02` probes are corroborating evidence only and do not constitute a fresh `PH-02H` Row 4 run.
  - **Backend Modification-Timestamp Evidence:** Direct filesystem inspection of all `54` files under `backend/app/` shows no modification timestamps after `2026-11-23T23:19:02` (`PH-02D` / `CP-02`). This is reported precisely as **filesystem modification-timestamp evidence only** (not cryptographic Git content identity against a committed `CP-02` baseline, as `HEAD` remains `72a8537`).
- **Why `D-08` Must Remain Untouched:** `AUTHORIZED_SUPABASE_HOST` is an intentional production anti-SSRF / project-pinning security control; modifying `backend/app/core/config.py` solely to satisfy a local smoke probe during closeout would introduce unnecessary security-configuration risk.
- **Exact Scope & Limitation of Proposed Waiver:**
  - **Resulting Limitation:** `PH-02H` closeout does not include a fresh live local Uvicorn TCP/HTTP `401` probe.
  - **Strict Milestone Boundary:** This proposed waiver applies **exclusively to `PH-02H` closeout**. It does **not** waive future Uvicorn probes, live Supabase E2E verification, production integration verification, or `PH-03`–`PH-06` acceptance criteria, nor does it modify any other `Plan 011` requirement beyond the specific exception explicitly approved by the Project Owner.

### Final Validation Matrix (Revision 3 Proposed)

| # | Area | Execution Environment / Provenance | Verification Classification | Recorded Outcome / Proposed Status |
| --- | --- | --- | --- | --- |
| 1 | **Contracts & Fixtures** (`json.tool` + OpenAPI `3.1.0` normalized path-template check) | Standard Sandbox (`BypassSandbox: false`) | **Mandatory — Re-verified** | **`PASS`** (`RC_JSON_OPENAPI=0`, `RC_JSON_FIXTURE=0`, `RC_OPENAPI_CHECK=0`; `67` contract ops, `39` live ops, `3` forecasts, `7` scenarios, `creep=0`). |
| 2 | **FastAPI Backend Suite (`SyntheticPostgRESTStore`)** (`--collect-only` + focused + full `pytest`) | **Owner Host PowerShell** (`Option 1`; `finally` env restore) | **Mandatory — Re-verified** | **`PASS`** *(Preserved owner summary: `6` collected / `6 passed in 1.90s`, `RC_PYTEST_JOURNEY=0`; `75` collected / `75 passed in 6.28s`, `RC_PYTEST_ALL=0`, `0` failed; `ENV_RESTORED=TRUE`. Explicit `0 errors`, `0 skipped`/`xfailed` counts, and pytest warning output: **Not independently established from the preserved execution summary; must not be represented as verified without supporting output.**)* |
| 3 | **Backend Security & Env-File Audit** (`backend/app` scan + `git ls-files` + `git check-ignore`) | Standard Sandbox (`BypassSandbox: false`) | **Mandatory — Re-verified** | **`PASS`** (`SERVICE_ROLE_REFS=0`; `frontend/.env.local` ignored & untracked; `D frontend/.env.example` preserved). |
| 4 | **Local Uvicorn `401` Probe (`127.0.0.1:8016`)** | Not Executed *(Deferred under Option 4-C)* | **Proposed Waiver (`DEC-PH02H-04` + `Plan 011` `L445`/`L549` Exception — `PENDING`)** | **`WAIVED_BY_OWNER — PROPOSED, PENDING APPROVAL`** *(Remains `DEFERRED` under governing Revision 2. Never reported as `PASS`. Applies to `PH-02H` only; `D-08` preserved untouched.)* |
| 5 | **Next.js Tests, Typecheck & Lint** (`npm test`, `typecheck`, `lint`) | Standard Sandbox (`BypassSandbox: false`) | **Mandatory — Re-verified** | **`PASS`** (`54/54` mocked tests, `0` failed, `0` cancelled, `0` skipped, `0` todo, `RC_NPM_TEST=0`; `0` TS errors `RC_NPM_TYPECHECK=0`; `0` lint errors, `0` warnings `RC_NPM_LINT=0`). |
| 6 | **Next.js Webpack Production Build** (`next build --webpack`) | Previously executed at `CP-04` (`DEC-PH02H-02` Option A) | **Previously verified evidence (`CP-04`)** | Preserved `CP-04` evidence: exit `0`, all `6` user routes dynamic `ƒ`, `3/3` static pages (not re-run; zero `BypassSandbox: true`). |
| 7 | **Flutter Format & Static Analysis** (`dart --suppress-analytics format` & `LOCALAPPDATA=$env:TEMP; dart --suppress-analytics analyze`) | Standard Sandbox (`BypassSandbox: false`) | **Mandatory — Re-verified** | **`PASS`** (`52 files (0 changed)`, `RC_DART_FORMAT=0`; `No issues found!`, `RC_DART_ANALYZE=0`; sandbox `AppData` access-denied notice recorded). |
| 8 | **Flutter Automated Tests (`MockClient`)** (`flutter test --no-pub`) | Owner Host PowerShell (Policy 1) | **Previously verified by owner (Stage 2B-4)** | Preserved User-Confirmed Host Evidence: `00:10 +7`, `00:06 +14`, `00:18 +146: All tests passed!`. |
| 9 | **Local Supabase Reset & pgTAP** (`supabase db reset`, `test db`, `db lint`) | Local Docker/Supabase (`127.0.0.1:55422`; `P11-O06` not re-authorized) | **Previously verified evidence (`CP-01`)** | Preserved `CP-01` evidence: `70/70` pgTAP passing, `0` lint errors (zero migrations added since `CP-01`). |
| 10 | **Deferred Validations** | External / Future | **DEFERRED** | Live remote Supabase E2E, physical Android device UAT, Windows Flutter desktop run, `P11-D08` under-18 institutional/legal review, Next.js Turbopack Windows worker bug. |

### Auditable `AC-2` Evidence Traceability Breakdown (Preserved Evidence vs. Unverified Details)

To guarantee auditable reporting and prevent unsupported claims:

- **Facts Established by Preserved Execution Output:**
  - **Row 1 (Sandbox):** `RC_JSON_OPENAPI=0`, `RC_JSON_FIXTURE=0`, `RC_OPENAPI_CHECK=0` (`openapi=3.1.0`, `contract_ops=67`, `live_ops=39`, `forecasts=3`, `scenarios=7`, `creep=0`).
  - **Row 2 (Owner Host PowerShell Summary):** Focused collection `6 tests collected` (exit `0`), full collection `75 tests collected` (exit `0`), focused run `6 passed in 1.90s` (`RC_PYTEST_JOURNEY=0`, all `6` test names confirmed), full suite `75 passed in 6.28s` (`RC_PYTEST_ALL=0`, `75` collected, `0` failed), and `ENV_RESTORED=TRUE`.
  - **Row 3 (Sandbox):** `SERVICE_ROLE_REFS=0` (`RC_SEC_SCAN=0`), `RC_GIT_ENV_FILES=0`, `RC_CHECK_IGNORE=0`, `RC_ENV_STATUS=0`.
  - **Row 5 (Sandbox, verbatim output preserved):** `npm test` `54/54` passed, `0` failed, `0` cancelled, `0` skipped, `0` todo (`RC_NPM_TEST=0`); `typecheck` `0` errors (`RC_NPM_TYPECHECK=0`); `lint` `0` errors, `0` warnings (`RC_NPM_LINT=0`).
  - **Row 7 (Sandbox, verbatim output preserved):** `Formatted 52 files (0 changed) in 0.87 seconds.` (`RC_DART_FORMAT=0`); `No issues found!` (`RC_DART_ANALYZE=0`); sandbox `AppData` tool notice documented.
- **Facts NOT Independently Established from Preserved Output (Must NOT Be Claimed Verified Without Supporting Output):**
  - **Row 2 (`pytest`) explicit `0 errors`, `0 skipped`, `0 xfailed`, `0 xpassed` lines:** *Not independently established from the preserved execution summary; must not be represented as verified without supporting output.* (The preserved summary confirms `75` collected, `75 passed`, `0` failed, and `RC_PYTEST_ALL=0`, without preserving the verbatim pytest footer/warning block.)
  - **Row 2 (`pytest`) warning review:** *Not independently established from the preserved execution summary; must not be represented as verified without supporting output.* (No pytest warning text was preserved; warning-free execution must not be inferred.)
- **Closeout Handling Rule (Zero Unnecessary Reruns):** No test rerun is requested unless explicitly directed by the Project Owner. During closeout, either (a) the Project Owner provides/confirms the verbatim Row 2 pytest footer and warning summary from host output, **OR** (b) the Project Owner confirms acceptance of the preserved `75/75` summary with the missing skipped/xfail/warning breakdown recorded transparently as a non-independently-established detail in `PH-02H` Report `Revision 2`.

### Warning Acceptance Policy & Verification Layer Boundary (Preserved Unchanged from Revision 2)

- All non-waived mandatory checks MUST pass with **`0` test failures and `0` errors** (exit `0`), with all available warnings/tool notices reviewed and recorded verbatim without editing out-of-scope files, and any unavailable warning output transparently noted as unestablished rather than claimed clean.
- All closeout reports MUST preserve the 5-tier verification boundary (synthetic `SyntheticPostgRESTStore` backend, mocked Next.js + prior `CP-04` Webpack build, `MockClient` Flutter host tests, deferred live remote Supabase E2E, and deferred physical Android UAT) and **never** claim production readiness or live external E2E verification.

### Proposed Acceptance Criteria (Revision 3 — Auditable `AC-2` & Aligned `AC-1`/`AC-4`)

`PH-02H` may be assigned the target milestone closeout classification **`COMPLETE WITH LIMITATIONS`** (and corresponding roadmap/plan lifecycle status **`COMPLETED`** with recorded limitations, subject to Project Owner confirmation) **only after** all Section 1 approval prerequisites (`PH-02H-Closeout` Revision 3, `DEC-PH02H-04`, and explicit Project Owner resolution of the `Plan 011` `L445`/`L549` exception) have been fulfilled **and** all five criteria below are satisfied:

1. **`AC-1` (Scoped Deliverables):** Only the `1` implementation file (`backend/tests/integration/test_ph02_core_journey.py` — already created and verified) and the `4` closeout documentation files (`plans/PH-02G-stage-2B-4-router-integration-verification-closeout-report.md`, `plans/011-ph02-core-financial-management.md`, `docs/DEVELOPMENT_ROADMAP.md`, and `plans/PH-02H-cross-stack-verification-and-closeout-report.md` `Revision 2`) are created/modified for `PH-02H` execution (plus this planning draft).
2. **`AC-2` (Proposed Replacement Wording — Auditable Historical Evidence vs. Closeout Requirements):**
   > **Closeout acceptance requirements:** Every mandatory check not waived by approved `PH-02H-Closeout` Revision 3 — specifically Rows 1, 2, 3, 5, and 7 — must exit `0` after the last code/test edit with `0` test failures, `0` errors, fail-fast `$LASTEXITCODE` verification, and transparent recording of skipped/xfail counts and emitted warnings based solely on actually preserved output. Where supporting detail (such as Row 2's verbatim pytest skipped/xfail lines or pytest warning summary) is not independently established from the preserved execution summary, it MUST NOT be represented as verified without supporting output and MUST either be confirmed by owner-provided output or explicitly documented as not independently established.
   >
   > **Historical evidence currently preserved:** Rows 1, 3, 5 (`54/54` passed, `0` failed/skipped/todo, `0` lint warnings), and 7 (sandbox `AppData` notice documented) have verbatim Standard Sandbox exit-`0` output; Row 2 has Owner Host PowerShell summary evidence (`6` collected / `6 passed in 1.90s`, `RC_PYTEST_JOURNEY=0`; `75` collected / `75 passed in 6.28s`, `0` failed, `RC_PYTEST_ALL=0`; `ENV_RESTORED=TRUE`), with explicit `0 errors` / `0 skipped` / `0 xfailed` counts and pytest warning output *not independently established from the preserved execution summary*.
   >
   > **Row 4 waiver boundary:** Row 4 (`Local Uvicorn 401 Probe` on `127.0.0.1:8016`) remains `DEFERRED` under Revision 2 and transitions to `WAIVED_BY_OWNER` **for `PH-02H` closeout only** strictly after explicit Project Owner approval of `PH-02H-Closeout` Revision 3, `DEC-PH02H-04`, and the parent-plan `Plan 011` (`L445`/`L549`) exception. Row 4 MUST **never** be reported as `PASS` and MUST be documented transparently as a non-blocking `WAIVED_BY_OWNER` limitation (with Plan 010 `D-08` preserved untouched) in `PH-02H` Report `Revision 2`, `Plan 011`, and `docs/DEVELOPMENT_ROADMAP.md`. Rows 6, 8, and 9 remain explicitly attributed as previously verified evidence (`CP-04`, Stage 2B-4 Owner Host PowerShell, `CP-01`), and Row 10 remains explicitly `DEFERRED`. No other acceptance criterion is weakened or removed.
3. **`AC-3` (Security & Hygiene — Unchanged):** Zero service-role references exist in `backend/app/`; zero secrets or `.env.local` values appear in any file, test, log, or report; `.env*`, `.gitignore`, and `backend/app/core/config.py` (`D-08`) remain untouched (`DEC-PH02H-03`).
4. **`AC-4` (Governance Synchronization — Unchanged with Standardized Terminology & Waiver Transparency):** `docs/DEVELOPMENT_ROADMAP.md`, `plans/011-ph02-core-financial-management.md`, and `plans/PH-02H-cross-stack-verification-and-closeout-report.md` (`Revision 2`) accurately reflect formal `CP-05` closure, consistent milestone status semantics (`COMPLETE WITH LIMITATIONS` closeout classification in the `PH-02H` report; canonical `COMPLETED` lifecycle status with explicit limitation notes in `DEVELOPMENT_ROADMAP.md` & `Plan 011` per `L36`/`L99`, subject to owner confirmation) for `PH-02` (`F2-01`–`F2-03`, `F3-01` per `P11-D01` Option A), `P11-O04` (`COMPLETED` from Plan 011 record), `P11-O05` (`NOT_AUTHORIZED` preserved as an unratified historical discrepancy per `DEC-PH02H-01` Option B), the approved `DEC-PH02H-04` Row 4 waiver (`WAIVED_BY_OWNER`, never `PASS`), auditable `AC-2` evidence boundaries, and the synthetic-vs-live verification boundary.
5. **`AC-5` (Operational Safety — Unchanged):** Zero Git write operations, zero `BypassSandbox: true` invocations, zero dependency changes, zero remote DB operations, and zero `PH-03+` code changes occurred.

---

## 10. Documentation and Roadmap Synchronization (Only After All Approval Prerequisites)

Strictly **after** all Section 1 approval prerequisites (`PH-02H-Closeout` Revision 3, `DEC-PH02H-04`, and explicit Project Owner resolution of the `Plan 011` `L445`/`L549` exception) are fulfilled and all non-waived acceptance criteria are confirmed:

1. **`plans/PH-02G-stage-2B-4-router-integration-verification-closeout-report.md`:** Create per Section 11 below.
2. **`docs/DEVELOPMENT_ROADMAP.md`:** Synchronize Header (`Last verified: 2026-11-25`), `§3` (`PH-02` with `F2-01`–`F2-03` + `F3-01` per `P11-D01` Option A assigned canonical roadmap status `COMPLETED` per `L36` with an explicit `COMPLETE WITH LIMITATIONS` closeout note and recorded limitations — subject to Project Owner status-mapping confirmation; `PH-03` aligned to `F3-02` `NOT_STARTED`), `§4` Progress Tracker (`F2-01`–`F2-03` & `F3-01`), `§5` Current Position (`P11-O04` `COMPLETED`, `P11-O05` `NOT_AUTHORIZED` per `DEC-PH02H-01` Option B, `P11-O07` `NOT_AUTHORIZED`, `P11-D08` pre-pilot legal gate, Row 4 `WAIVED_BY_OWNER` per `DEC-PH02H-04`), `§6` Test Record (including Row 2 Owner Host PowerShell `75/75` + `ENV_RESTORED=TRUE` with auditable preservation notes, and Row 4 explicitly recorded as `WAIVED_BY_OWNER`, never `PASS`), and `§7` Change History.
3. **`plans/011-ph02-core-financial-management.md`:** Update Status/Approval summary (`L7, L14, L511, L561, L567`), Revision History (`§12`), and Execution Progress Log (`§13`) recording `PH-02G` / `CP-05` closure, Plan 011 lifecycle status `COMPLETED` per `Plan 001` `L99` paired with explicit `COMPLETE WITH LIMITATIONS` closeout classification (subject to Project Owner confirmation), explicit owner-approved Row 4 exception against `L445`/`L549` (`WAIVED_BY_OWNER`, never `PASS`), and `P11-O05` (`L536`) preserved as `NOT_AUTHORIZED` per `DEC-PH02H-01` Option B.
4. **`plans/PH-02H-cross-stack-verification-and-closeout-report.md`:** Update to `Revision 2` reconciling all acceptance criteria to `PASS` / `WAIVED_BY_OWNER` (`AC-2` Row 4), recording auditable `AC-2` evidence boundaries without over-claiming unavailable Row 2 summary fields, confirming `CP-05` `CLOSED`, and updating the closeout classification from `BLOCKED` to `COMPLETE WITH LIMITATIONS`.

---

## 11. CP-05 Formal Closeout Requirements (Preserved Unchanged)

Create `plans/PH-02G-stage-2B-4-router-integration-verification-closeout-report.md` following the exact 13-section provenance conventions of [Stage 2B-3 Closeout Report](file:///D:/Flutter/sakuva/plans/PH-02G-stage-2B-3-settings-verification-closeout-report.md), recording:

1. Exact 2-file Stage 2B-4 scope (`lib/app/router.dart` `385` lines; `test/app/stage2b_router_test.dart` `1,131` lines, `7` tests; `test/app/router_test.dart` `502` lines, `14` tests preserved untouched).
2. Zero live-API `_StageOneRouteSlot` placeholders remaining and intact null-dependency fallbacks.
3. Verbatim **User-Confirmed Host Test Evidence**: `+7`, `+14`, and `00:18 +146: All tests passed!`.
4. Re-verified Sandbox static checks: `dart --suppress-analytics format --output=none --set-exit-if-changed lib test` (`52 files, 0 changed`) and `$env:LOCALAPPDATA = $env:TEMP; dart --suppress-analytics analyze` (`No issues found!`).
5. Explicit distinction between technical verification (`PH-02G Stage 2B-4 — VERIFIED`, `CP-05 — COMPLETED`) and deferred validations (physical Android UAT, live FastAPI/Supabase E2E, `P11-D08` legal review).
6. Corresponding `CP-05 COMPLETED` entry in `plans/011-ph02-core-financial-management.md` (`§12`, `§13`).

---

## 12. Owner Decisions Ledger (Binding & Proposed)

| ID | Topic | Status | Decision / Proposed Terms |
| --- | --- | --- | --- |
| **`P11-O04`** | Next.js Tailwind/shadcn install | **Resolved (`COMPLETED` in Plan 011)** | Sync roadmap from existing Plan 011 `2026-11-23`/`24` record. |
| **`DEC-PH02H-01`** (`P11-O05`) | `http: ^1.6.0` in `pubspec.yaml:39` vs. `P11-O05 = NOT_AUTHORIZED` | **BINDING — Option B** | Preserve `P11-O05 = NOT_AUTHORIZED` in Plan 011 `L536`; record unratified historical discrepancy transparently prior to `P11-O07`; zero `pubspec.*` modifications. |
| **`DEC-PH02H-02`** | Next.js Webpack build | **BINDING — Option A** | No new production build in `PH-02H`; preserve `CP-04` Webpack build as previously verified evidence; zero `BypassSandbox: true`. |
| **`DEC-PH02H-03`** | Environment files & `.gitignore` | **BINDING — No Changes** | Preserve `frontend/.env.local` (ignored/untracked), `D frontend/.env.example`, and `.gitignore` untouched. |
| **Row 2 Mode & Fix** | Backend `pytest` execution & `L648` fix | **BINDING — Executed & Verified** | Option 1 Owner Host PowerShell run (`6/6` in `1.90s`, `75/75` in `6.28s`, `ENV_RESTORED=TRUE`) after authorized 1-line `L648` `PUT → PATCH` fix. |
| **Row 4 Deferral** | Option 4-C (under Revision 2) | **BINDING — Under Revision 2** | Row 4 deferred; zero `config.py` edits; zero `D-08` bypass; no Option 4-A/4-B execution. |
| **`DEC-PH02H-04`** *(Proposed in Rev. 3)* | Formal PH-02H-only Row 4 Waiver & `Plan 011` (`L445`/`L549`) Exception | **`PENDING` — AWAITING PROJECT OWNER APPROVAL** | Proposed formal milestone-scoped waiver of Row 4 (`Local Uvicorn 401 Probe`) for `PH-02H` closeout only, requiring explicit Project Owner approval of both `PH-02H-Closeout` Revision 3 / `DEC-PH02H-04` AND the corresponding narrowly scoped `Plan 011` (`L445`/`L549`) exception (or separate `Plan 011` revision). Preserves `D-08` untouched, reports Row 4 strictly as `WAIVED_BY_OWNER` (never `PASS`), and targets closeout classification `COMPLETE WITH LIMITATIONS` (and roadmap/plan `COMPLETED` with limitation notes, subject to owner confirmation) only after all remaining closeout deliverables are completed. |

---

## 13. Risks, Failure Handling, and Rollback Considerations

| Risk | Severity | Mitigation & Rollback |
| --- | --- | --- |
| **Waived Row 4 misconstrued as `PASS` or production readiness** | High (Governance) | `AC-2` forbids reporting Row 4 as `PASS`; target milestone closeout classification is strictly `COMPLETE WITH LIMITATIONS` (paired with canonical `COMPLETED` roadmap/plan lifecycle status with explicit limitation notes only after owner confirmation and full closeout execution), preserving the 5-tier verification boundary across `Plan 011`, Roadmap, and `PH-02H` Report `Revision 2`. |
| **Unresolved parent-plan (`Plan 011` `L445`/`L549`) authority gap** | High (Governance) | Section 1 explicitly makes Project Owner resolution of the `Plan 011` `L445`/`L549` exception a mandatory prerequisite before Row 4 transitions from `DEFERRED` to `WAIVED_BY_OWNER`. |
| **Undetected Uvicorn/ASGI startup regression since `CP-02`** | Low | Filesystem timestamps show no `backend/app/` edits after `2026-11-23T23:19:02` (timestamp evidence only); `75/75` backend tests pass including `test_me_production_wiring.py` (`lifespan` + `Settings()`) and `test_app_startup.py`; full live-stack Uvicorn/Supabase verification remains required in future `PH-06` Stabilization. |
| **Accidental weakening of `D-08` or premature `P11-O05`/`P11-O07` actions** | Medium | Zero edits to `config.py`, `pubspec.*`, `.env*`, or Git state; `P11-O05` and `P11-O07` remain explicitly `NOT_AUTHORIZED`. |
| **Rollback Scope** | Low | Remaining authorized Revision 3 execution touches only `4` Markdown governance files (`1` new Stage 2B-4 report, `3` existing Markdown docs); zero code, test, contract, migration, or Git history changes. |

### Stop-on-Defect Reporting Procedure (Preserved Unchanged)

If any unexpected discrepancy or production defect is encountered during closeout, **STOP IMMEDIATELY** without editing out-of-scope files and report all 6 mandatory fields: (1) failing check/scenario, (2) expected behavior, (3) actual behavior, (4) suspected source file & line range, (5) impact on `PH-02` acceptance criteria, and (6) recommended separate remediation scope.

---

## 14. Completion Evidence Requirements (Upon Future Authorized Revision 3 Closeout)

Strictly **after** all Section 1 approval prerequisites are fulfilled and all `4` closeout documentation files are completed, the final closeout report (`plans/PH-02H-cross-stack-verification-and-closeout-report.md` `Revision 2`) MUST provide:

1. Exact list of `PH-02H` files created/modified confirming strict adherence to the allowlist (`1` test file + `4` closeout docs), with zero edits to production code, `config.py`, `pubspec.*`, `.env*`, `.gitignore`, contracts, or migrations.
2. Recorded verbatim evidence and individual exit codes for Rows 1, 2 (`6/6` + `75/75` Owner Host PowerShell, `ENV_RESTORED=TRUE` — explicitly noting any Row 2 skipped/xfail/warning facts not independently established from preserved summaries rather than claiming them verified), 3, 5, and 7; previously verified attribution for Rows 6, 8, and 9; **`WAIVED_BY_OWNER`** status for Row 4 (`DEC-PH02H-04` + approved `Plan 011` `L445`/`L549` exception — never `PASS`); and `DEFERRED` status for Row 10.
3. Confirmation of `CP-05` formal closure (`plans/PH-02G-stage-2B-4-router-integration-verification-closeout-report.md` created + Plan 011 updated) and `Plan 011` / `docs/DEVELOPMENT_ROADMAP.md` synchronization.
4. Consistent milestone status statement: closeout classification **`COMPLETE WITH LIMITATIONS`** in `PH-02H` Report `Revision 2`, paired with canonical roadmap/plan lifecycle status **`COMPLETED`** (with explicit `COMPLETE WITH LIMITATIONS` notes and residual limitations per `DEVELOPMENT_ROADMAP.md` `L36` & `Plan 001` `L99`, subject to owner confirmation) for `PH-02` (`F2-01`–`F2-03`, `F3-01`), confirming `P11-O05` (`NOT_AUTHORIZED`), `P11-O07` (`NOT_AUTHORIZED`), `P11-D08` pre-pilot legal gate, Plan 010 `D-08` intact, and `PH-03` (`F3-02`) remaining `NOT_STARTED`.

---

## 15. Proposed Owner Approval Record (`DEC-PH02H-04` — `PENDING`)

> **Pending Approval Notice:** No approval has been granted yet. Do not populate these fields until the Project Owner issues explicit written approval satisfying all prerequisites below.

- **Proposed Decision ID:** `DEC-PH02H-04`
- **Plan ID & Revision:** `PH-02H-Closeout` — `Revision 3`
- **Parent-Plan Scope Affected:** [Plan 011 Revision 2](file:///D:/Flutter/sakuva/plans/011-ph02-core-financial-management.md#L445) (`L445` & `L549` — local Uvicorn probe requirement for `PH-02H` only)
- **Decision:** Formal, milestone-scoped waiver of Acceptance Criterion `AC-2` Row 4 (Local Uvicorn `401` Probe on `127.0.0.1:8016`) for **`PH-02H` closeout only**, preserving Plan 010 `D-08` (`AUTHORIZED_SUPABASE_HOST`) untouched, reporting Row 4 strictly as `WAIVED_BY_OWNER` (never `PASS`), and targeting closeout classification `COMPLETE WITH LIMITATIONS` (paired with roadmap/plan `COMPLETED` status with explicit limitation notes, subject to owner confirmation) only after all remaining closeout deliverables are completed.
- **Approval Authority:** Project Owner
- **Approval Status (`PH-02H-Closeout` Rev. 3 & `DEC-PH02H-04`):** `PENDING`
- **Parent-Plan Exception Status (`Plan 011` `L445`/`L549` — Dual-ID Exception vs. Separate `Plan 011` Revision):** `PENDING`
- **Status-Mapping & Row 2 Summary Confirmation (`COMPLETED` + `COMPLETE WITH LIMITATIONS` note; Row 2 preserved summary acceptance):** `PENDING`
- **Approval Date:** `PENDING`
- **Owner Approval Statement:** `PENDING`

---

### Implementation Approval Gate

**STOP — REVISION 3 IS A DRAFT AND IS NOT AUTHORIZED.**

This document (`plans/PH-02H-cross-stack-verification-and-closeout-execution-plan-revision-3-DRAFT.md`) is a **planning draft only (`DRAFT — AWAITING PROJECT OWNER APPROVAL`)**. **`PH-02H-Closeout` Revision 2 remains the currently approved and governing plan**, and Row 4 remains `DEFERRED` (not waived) until the Project Owner explicitly approves `PH-02H-Closeout` Revision 3, `DEC-PH02H-04`, and the `Plan 011` (`L445`/`L549`) parent-plan exception prerequisite. Zero other files, code, tests, configs, or Git state have been modified by revising this draft.
