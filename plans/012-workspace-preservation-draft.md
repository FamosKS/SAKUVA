# Deliverable 1 — Plan 012 Revision 3 (DRAFT)

## SAKUVA — Plan 012: Workspace Preservation & Safe Repository Recovery

---

### §0. Plan Metadata, Revision History, Scope & Verified Baseline

| Field | Value |
|---|---|
| **Plan ID** | `Plan 012` |
| **Title** | Workspace Preservation & Safe Repository Recovery |
| **Revision** | `Revision 3 — DRAFT` |
| **Status** | `DRAFT — PENDING_OWNER_APPROVAL` (`PENDING_APPROVAL`) |
| **Supersedes (Drafts Only)** | `Plan 012 Revision 0 (DRAFT)`, `Plan 012 Revision 1 (DRAFT)`, `Plan 012 Revision 2 (DRAFT)` (all unapproved drafts) |
| **Implementation / Operational Authorization** | **NOT GRANTED** |
| **Canonical Target Workspace** | `D:\Flutter\sakuva` |
| **Governing Governance Baseline** | [AGENTS.md](file:///d:/Flutter/sakuva/AGENTS.md), [001-plan-approval-governance.md](file:///d:/Flutter/sakuva/plans/001-plan-approval-governance.md), [PH-02H-cross-stack-verification-and-closeout-execution-plan.md](file:///d:/Flutter/sakuva/plans/PH-02H-cross-stack-verification-and-closeout-execution-plan.md) (`PH-02H-Closeout` Revision 2 — untouched) |
| **Prepared Date** | `2026-11-26` |

#### Revision History

| Revision | Status | Summary |
|---|---|---|
| `Revision 0` | `UNAPPROVED_DRAFT` (Superseded) | Initial workspace preservation, backup verification, Git hygiene, controlled commit, and GitHub recovery plan based on read-only forensic discovery. |
| `Revision 1` | `UNAPPROVED_DRAFT` (Superseded) | Added reachable-object content scanning, qualified Git object-negotiation wording, Tier 1 vs. Tier 2 backup durability distinction, workspace quiescence check, bundle restore test, and literal-path staging manifest. |
| `Revision 2` | `UNAPPROVED_DRAFT` (Superseded) | Added explicit branch-ref bundle fetch procedure, SHA-256 quiescence verification, non-recursive `SHA256SUMS.txt` placement, explicit 173 vs. 172 reconciliation, and pre-copy fail-closed secret scanning. |
| `Revision 3` | `DRAFT — PENDING_OWNER_APPROVAL` | Integrated 7 Owner technical corrections + Stage 2 read-only response-output boundary: (1) empty-repo + `list-heads` + explicit-fetch + full-ref/symbolic-ref bundle verification; (2) explicit scanner specification, 4-count accounting, fail-closed `NOT VERIFIED`, and honest `PASS` semantics; (3) single canonical backup manifest across copy, quiescence, checksum, and restore; (4) confirmed vs. unverified critical-document existence check; (5) per-path `git check-ignore` with accurate `0`/`1`/`128` exit-code semantics and zero `.gitignore`/repo edits; (6) transcript archive default `NO` (unpreselected) + independent fail-closed scan + offline storage recommendation; (7) run-verified temp-directory cleanup safety; (8) Stage 2 strictly read-only response-output boundary. |

#### Verified Read-Only Forensic Baseline (Snapshot `2026-11-26` — Preserved Verbatim)

- **Canonical Git repository:** `D:\Flutter\sakuva` (`--show-toplevel`: `D:/Flutter/sakuva`, `--git-dir`: `.git`, `--git-common-dir`: `.git`).
- **Linked worktree (NOT an independent repository):** `D:\Flutter\sakuva.worktrees\sakuva-minimal-f1-02-execution-plan-we-acknowled` (`commondir = ../..`, branch `agents/sakuva-minimal-f1-02-execution-plan-we-acknowled` at `955607411ec4a31fb597903bea56cb2a1ad942e7` `chore: initialize SAKUVA project`). Contains early `PH-01` docs (`2026-11-11`), stale `contracts/openapi.json` (`97,778` bytes), stale `contracts/fixtures/f1-02-core.json` (`24,888` bytes), and build caches — **zero `plans/`, `backend/`, `frontend/`, `supabase/`, or `PH-02` work**.
- **Exact branches and full commit SHAs:**
  - `master`: `2aa090cf0d36a8566a6b6e0397e37b203af89437` (`Complete F1-02 core contract and fixtures`; commit chain `9556074` → `2aa090c`).
  - `feature/f1-03-database-foundation` *(active)*: `72a85371776b2bd5aa55210ce303016f0c560772` (`chore: checkpoint completed PH-01 baseline`; commit chain `9556074` → `2aa090c` → `72a8537`).
  - `agents/sakuva-minimal-f1-02-execution-plan-we-acknowled`: `955607411ec4a31fb597903bea56cb2a1ad942e7`.
- **Remotes, tags, stashes:** `0` remotes (`git remote -v` empty, explaining why GitHub appears empty), `0` tags, `0` stashes.
- **Hidden agent refs (`refs/agents/*`):** `52` refs across `6` historical sessions containing `supabase/.temp/start-secrets/supabase_edge_runtime_sakuva/env/docker.env` and other `supabase/.temp/*` paths (absent from `HEAD` `72a8537`; contents never read). **Out of scope for deletion, rewriting, or publication.**
- **Working-tree reconciliation:** `244` committed tracked files at `HEAD` (`72a8537`) + `173` uncommitted Git working-tree entries (`git status --porcelain -uall`), consisting of **`172` physically existing modified/untracked files** (`27` modified + `145` untracked) + **`1` deleted tracked file** (`D frontend/.env.example`, absent on disk; committed version preserved in `HEAD` `72a8537`).
- **Scope exclusions (strictly untouched under Plan 012):**
  - No modification to `.gitignore` or any tracked/untracked source, migration, contract, or documentation file inside `D:\Flutter\sakuva`.
  - No `refs/agents/*` pruning, deletion, or history rewriting (`git filter-repo`, `git rebase`, `git gc --prune=now`, `git push --force`, `git push --all`, `git push --mirror`).
  - No worktree pruning (`git worktree remove` / `git worktree prune`).
  - No modification to `P11-O05`, `P11-O07`, or the governing [PH-02H-cross-stack-verification-and-closeout-execution-plan.md](file:///d:/Flutter/sakuva/plans/PH-02H-cross-stack-verification-and-closeout-execution-plan.md) (`PH-02H-Closeout` Revision 2).
  - No database migrations, schema changes, or runtime application changes.

---

### §1. Workspace Preservation

#### §1.1 Four-Class File Classification Matrix & Default-Deny Env Policy

Every physically existing path under `D:\Flutter\sakuva` is classified once during Stage 2 into the **Canonical Backup Manifest** (§1.2) using four mutually exclusive classes:

| Class | Category | Backup Eligibility | Policy & Examples |
|---|---|---|---|
| **Class I** | Committed tracked source, contracts, migrations, docs, plans, tests (`HEAD` + modified tracked files) | `ELIGIBLE` *(subject to `PASS` scan)* | All tracked non-sensitive repository files (excluding `D frontend/.env.example`, which does not physically exist on disk and is preserved via `git-branches.bundle` at `72a8537`). |
| **Class II** | Uncommitted `PH-02` work (untracked source, migrations, tests, docs, plans, reports, Owner `.txt` drafts per `DEC-P12-05`) | `ELIGIBLE` *(subject to `PASS` scan)* | Physically existing untracked project files (`145` untracked working-tree entries; subject to explicit `DEC-P12-04`/`DEC-P12-05` disposition for later Git commit grouping, while preserved in offline backup unless excluded by `DEC-P12-02` or security scan). |
| **Class III** | Sensitive / secret-bearing / environment / credential files | `EXCLUDED` *(Default-Deny)* | **Default-deny:** `.env`, `.env.*`, `*.pem`, `*.key`, `*.p12`, `*.jks`, `*.keystore`, `supabase/.temp/**`, `frontend/.env.local`, `backend/.env`, `**/*secret*`, `**/*credential*`, `.git/refs/agents/**` (raw `.git` directory is NOT copied into `sanitized-workspace/`). **Sanitized-Template Exception (strictly gated):** A committed or untracked template file such as `*.env.example` or `*.env.sample` may be classified `ELIGIBLE` **only** if it physically exists on disk, is explicitly listed by literal path in the Canonical Backup Manifest, and achieves an honest `PASS` (§1.2 / §3 #4) confirming zero real secret patterns and zero uninspected content. |
| **Class IV** | Ephemeral caches, build artifacts, dependencies, virtualenvs, OS/IDE scratch | `EXCLUDED` | `.git/**` (preserved separately as clean two-branch `git-branches.bundle`), `node_modules/**`, `.next/**`, `.venv/**`, `__pycache__/**`, `.pytest_cache/**`, `.dart_tool/**`, `build/**`, `android/.gradle/**`, `.gradle/**`, `coverage/**`. |

#### §1.2 Backup Durability Tiers, Canonical Backup Manifest, Pre-Copy Fail-Closed Scan, Quiescence Gate & Transcript Protection

1. **Two-Tier Durability Model (Mandatory Distinction):**
   - **Tier 1 — Secondary Local Copy (Same Physical Machine / Disk):** Stored at an Owner-approved local path outside `D:\Flutter\sakuva` (e.g., `D:\Backups\sakuva-p12-<YYYYMMDD-HHMMSS>\` per `DEC-P12-01`). Protects against accidental local Git/file errors only; **does NOT protect against single-disk failure, ransomware, or workstation loss**.
   - **Tier 2 — Independent Offline Backup (Separate Physical Media):** Copied and checksum-verified onto physically separate, disconnected media (e.g., dedicated external USB/SSD drive or encrypted offline archive medium per `DEC-P12-01`). Required to claim independent offline disaster recovery.
   - Reports must always state separately whether Tier 1, Tier 2, or both were completed; Tier 1 must never be represented as independent offline media.

2. **Canonical Backup Manifest (Single Source of Truth):**
   - During **Stage 2** (read-only inspection, produced as **response output only**), generate a single **Canonical Backup Manifest** covering every physically existing file in scope under `D:\Flutter\sakuva` (excluding `.git/` and Class IV directories enumerated at top level).
   - Every entry in the Canonical Backup Manifest MUST record **six mandatory fields**:
     1. `relative_path` — exact normalized workspace-relative literal path,
     2. `classification` — `Class I`, `Class II`, `Class III`, or `Class IV`,
     3. `size_bytes` — exact byte length on disk,
     4. `sha256_pre` — pre-backup SHA-256 hex digest (`PRE_SHA256SUMS`),
     5. `backup_eligibility` — `ELIGIBLE` or `EXCLUDED`,
     6. `security_scan_status` — `PASS`, `FINDING`, or `NOT VERIFIED` (from the fail-closed scan below).
   - Upon Stage 3 authorization, this exact approved Canonical Backup Manifest is frozen and written to `<backup-root>\canonical-backup-manifest.json` (outside `sanitized-workspace/`).
   - **Single-Source-of-Truth Rule:** The **exact same Canonical Backup Manifest** MUST govern:
     - Stage 3 file copying (copy ONLY entries where `backup_eligibility == ELIGIBLE` AND `security_scan_status == PASS`),
     - Post-backup workspace quiescence verification (`POST_SHA256SUMS` compared against `sha256_pre` and `size_bytes` in the manifest),
     - Backup checksum verification (`<backup-root>\SHA256SUMS.txt`, stored outside `sanitized-workspace/`, derived directly from the manifest's `ELIGIBLE` entries), and
     - Isolated workspace restoration verification (§2 `#5A`).
   - **Prohibition:** Downstream steps MUST NOT independently re-classify files or re-evaluate eligibility heuristics. Any mismatch between disk state and the frozen Canonical Backup Manifest halts execution immediately for Project Owner review.

3. **Pre-Copy Fail-Closed Content Scan & Honest `PASS` Semantics:**
   - Before any file is copied into `<backup-root>\sanitized-workspace\`, every `ELIGIBLE` file in the Canonical Backup Manifest MUST undergo a **non-printing, fail-closed security content scan** governed by the scanner specification in §3 `#4B`:
     - Records scanner identity, exact tool version, ruleset/pattern version, supported detection categories, explicit file size ceiling, and encoding/binary handling policy.
     - Reports four mandatory accounting counts: `total objects/files`, `successfully inspected`, `findings`, and `uninspected objects/files` (satisfying `successfully inspected + uninspected objects/files == total objects/files`).
     - Any unsupported, skipped, unreadable, oversized, binary-unscannable, or errored file MUST be marked **`NOT VERIFIED`** and counted in `uninspected objects/files` (never silently skipped, never marked `PASS`).
     - **`PASS` definition:** Successful scanning within the explicitly declared scanner identity/version, detection categories, size limits, and encoding coverage, with **`findings == 0` AND `uninspected objects/files == 0`**.
     - Pattern-based scanning is **never** described as an absolute guarantee that no secrets exist.
     - **Fail-closed copy gate:** Any `ELIGIBLE` file with `FINDING` or `NOT VERIFIED` blocks Stage 3 copy until the Project Owner resolves the item explicitly. Never print secret values or surrounding lines.

4. **Workspace Quiescence Gate (`PRE_SHA256SUMS` vs. `POST_SHA256SUMS`):**
   - Require the workspace to be quiescent (no active IDE saves, background watchers, formatters, test runners, or Git commands) throughout Stage 3 backup and verification.
   - Immediately **before** copying (`PRE`), verify `HEAD` SHA (`72a85371776b2bd5aa55210ce303016f0c560772`), `git status --porcelain -uall` entry set, and record `PRE_SHA256SUMS` + `size_bytes` in the Canonical Backup Manifest.
   - Immediately **after** copying and bundle creation (`POST`), re-hash every `ELIGIBLE` file in `D:\Flutter\sakuva` listed in the Canonical Backup Manifest (`POST_SHA256SUMS`) and re-check `HEAD` and `git status --porcelain -uall`.
   - **Zero-Drift Requirement:** `POST_SHA256SUMS` and `size_bytes` must match `PRE_SHA256SUMS` in the Canonical Backup Manifest for 100% of files, with zero added, deleted, or modified paths. Any drift invalidates the backup run (`FAIL — NON-QUIESCENT`) and requires a fresh quiesced backup.

5. **Deterministic Backup Directory Layout (`<backup-root>\`):**
   ```text
   <backup-root>\
     canonical-backup-manifest.json   # Frozen single source of truth (outside sanitized-workspace/)
     SHA256SUMS.txt                   # Checksums of all files in sanitized-workspace/ + git-branches.bundle (outside sanitized-workspace/)
     BACKUP_METADATA.json             # Timestamp, Tier (1 or 2), HEAD SHA, scanner identity/version, 4-count scan summary, quiescence result
     git-branches.bundle              # Clean 2-branch Git bundle ONLY: refs/heads/master + refs/heads/feature/f1-03-database-foundation
     sanitized-workspace\             # Exact literal copy of ELIGIBLE + PASS files from canonical-backup-manifest.json (zero .git/, zero Class III/IV)
   ```
   - `git-branches.bundle` is created strictly with explicit branch refs:
     `git bundle create <backup-root>\git-branches.bundle refs/heads/master refs/heads/feature/f1-03-database-foundation`
     (explicitly excluding `refs/agents/*` and `refs/heads/agents/*`).

6. **Transcript Archive Protection (`transcript_full.jsonl` — `DEC-P12-01`):**
   - Conversation transcript path: `C:\Users\A1404VA\.gemini\antigravity\brain\2680765e-9828-445a-83c7-77ccbddc3798\.system_generated\logs\transcript_full.jsonl` (`~13.6 MB`, containing response-only `PH-02H` Revisions 4–9).
   - **Recommended Default:** **`NO`** (do NOT archive `transcript_full.jsonl`), **without preselecting the Project Owner's decision** (`DEC-P12-01` remains strictly `PENDING`).
   - **Conditional Safeguards if Owner Explicitly Selects `YES`:**
     1. Perform an **independent, non-printing, fail-closed security scan** of `transcript_full.jsonl` using the declared §3 `#4B` scanner specification (noting that a file exceeding the scanner's declared size limit produces `NOT VERIFIED`).
     2. **Any `FINDING` OR any `NOT VERIFIED` result BLOCKS archival** of `transcript_full.jsonl` (fail-closed).
     3. If the independent scan achieves an honest `PASS`, store the transcript **outside `sanitized-workspace/`** and strongly recommend **protected offline storage** (encrypted, access-controlled separate physical media under Tier 2).
     4. **Never disclose, quote, or reproduce transcript contents** in inspection reports, logs, or plan files.

---

### §2. Backup Integrity Verification

All five verification checks below MUST pass before Stage 3 (backup) is declared verified. Every check uses the **single frozen Canonical Backup Manifest** (§1.2) without recalculating classifications.

1. **Check 1 — Count & Eligibility Accounting:**
   - Verify the total number of files inside `<backup-root>\sanitized-workspace\` equals the exact count of `ELIGIBLE` (and `PASS`) entries in `<backup-root>\canonical-backup-manifest.json`.
   - Verify `0` Class III files, `0` Class IV files, and `0` `.git/` artifacts exist under `sanitized-workspace\`.

2. **Check 2 — Exact Path-Set Equality:**
   - Compute the sorted set of relative paths in `sanitized-workspace\` and compare it strictly against the sorted set of `relative_path` values where `backup_eligibility == ELIGIBLE` in `canonical-backup-manifest.json`.
   - Require symmetric difference = `∅` (zero missing paths, zero extra paths).

3. **Check 3 — Non-Recursive Checksum Verification (`SHA256SUMS.txt`):**
   - `<backup-root>\SHA256SUMS.txt` resides strictly **outside** `sanitized-workspace/` (preventing self-referential hash recursion) and covers every file in `sanitized-workspace\` plus `git-branches.bundle`.
   - Recompute SHA-256 digests of every backed-up file and verify 100% match against both `SHA256SUMS.txt` and `sha256_pre` in `canonical-backup-manifest.json`.
   - Verify `POST_SHA256SUMS` of `D:\Flutter\sakuva` matches `sha256_pre` in `canonical-backup-manifest.json` (confirming quiescence).

4. **Check 4 — Critical Document Exact-Path Existence Verification:**
   - During **Stage 2**, verify the **exact literal path and on-disk existence** of every critical document listed below, separating **Confirmed Mandatory Files** from **Unverified Candidate Files** and **Known Absent Files**.
   - **Strict Rule:** Do **NOT** create replacement documents, substitute stubs, or infer alternate filenames. If **any** Confirmed Mandatory File is missing on disk at Stage 2 or missing in `sanitized-workspace\` at Stage 3, **report the exact missing literal path and stop for Project Owner review**.

   - **Group A — Confirmed Mandatory Files (Exact Literal Paths Verified Present on Disk During `2026-11-26` Forensic Discovery):**
     - Governance & Agent Rules (`2`): [AGENTS.md](file:///d:/Flutter/sakuva/AGENTS.md), [.github/copilot-instructions.md](file:///d:/Flutter/sakuva/.github/copilot-instructions.md).
     - Authoritative Documentation (`10`): [docs/BRD.md](file:///d:/Flutter/sakuva/docs/BRD.md), [docs/PRD.md](file:///d:/Flutter/sakuva/docs/PRD.md), [docs/TDD.md](file:///d:/Flutter/sakuva/docs/TDD.md), [docs/ARCHITECTURE_TECH_STACK_SAKUVA_v1.2.md](file:///d:/Flutter/sakuva/docs/ARCHITECTURE_TECH_STACK_SAKUVA_v1.2.md), [docs/DEVELOPMENT_ROADMAP.md](file:///d:/Flutter/sakuva/docs/DEVELOPMENT_ROADMAP.md), [docs/SAKUVA_Design_System_v1.0.md](file:///d:/Flutter/sakuva/docs/SAKUVA_Design_System_v1.0.md), [docs/START_HERE_SAKUVA_v1.2.md](file:///d:/Flutter/sakuva/docs/START_HERE_SAKUVA_v1.2.md), [docs/AI_AGENT_OPERATIONS_v1.2.md](file:///d:/Flutter/sakuva/docs/AI_AGENT_OPERATIONS_v1.2.md), [docs/AGENTS.md](file:///d:/Flutter/sakuva/docs/AGENTS.md), [docs/copilot-instructions.md](file:///d:/Flutter/sakuva/docs/copilot-instructions.md).
     - Execution Plans `001`–`011` (`12`): [plans/001-plan-approval-governance.md](file:///d:/Flutter/sakuva/plans/001-plan-approval-governance.md), [plans/002-custom-sakuva-skills-architecture.md](file:///d:/Flutter/sakuva/plans/002-custom-sakuva-skills-architecture.md), [plans/003-development-roadmap.md](file:///d:/Flutter/sakuva/plans/003-development-roadmap.md), [plans/004-f1-02-core-data-contract.md](file:///d:/Flutter/sakuva/plans/004-f1-02-core-data-contract.md), [plans/005-f1-03-database-foundation.md](file:///d:/Flutter/sakuva/plans/005-f1-03-database-foundation.md), [plans/005-f1-03-database-foundation-revision-3.md](file:///d:/Flutter/sakuva/plans/005-f1-03-database-foundation-revision-3.md), [plans/006-f1-03-database-initialization-validation.md](file:///d:/Flutter/sakuva/plans/006-f1-03-database-initialization-validation.md), [plans/007-f1-04-fastapi-vertical-slice.md](file:///d:/Flutter/sakuva/plans/007-f1-04-fastapi-vertical-slice.md), [plans/008-f1-05-nextjs-web-foundation.md](file:///d:/Flutter/sakuva/plans/008-f1-05-nextjs-web-foundation.md), [plans/009-f1-06-flutter-foundation.md](file:///d:/Flutter/sakuva/plans/009-f1-06-flutter-foundation.md), [plans/010-ph01-stabilization-verification-checkpoint.md](file:///d:/Flutter/sakuva/plans/010-ph01-stabilization-verification-checkpoint.md), [plans/011-ph02-core-financial-management.md](file:///d:/Flutter/sakuva/plans/011-ph02-core-financial-management.md).
     - `PH-02G` Plans & Reports (`11`): [plans/PH-02G-stage-2B-execution-plan-revision-1.md](file:///d:/Flutter/sakuva/plans/PH-02G-stage-2B-execution-plan-revision-1.md), [plans/PH-02G-stage-2B-execution-plan-revision-2.md](file:///d:/Flutter/sakuva/plans/PH-02G-stage-2B-execution-plan-revision-2.md), [plans/PH-02G-stage-2B-execution-plan-revision-3.md](file:///d:/Flutter/sakuva/plans/PH-02G-stage-2B-execution-plan-revision-3.md), [plans/PH-02G-stage-2B-execution-plan-revision-4.md](file:///d:/Flutter/sakuva/plans/PH-02G-stage-2B-execution-plan-revision-4.md), [plans/PH-02G-stage-2B-1-budget-dialog-lifecycle-remediation-micro-plan.md](file:///d:/Flutter/sakuva/plans/PH-02G-stage-2B-1-budget-dialog-lifecycle-remediation-micro-plan.md), [plans/PH-02G-stage-2B-1-budget-verification-closeout-report.md](file:///d:/Flutter/sakuva/plans/PH-02G-stage-2B-1-budget-verification-closeout-report.md), [plans/PH-02G-stage-2B-2-daily-tracking-execution-plan.md](file:///d:/Flutter/sakuva/plans/PH-02G-stage-2B-2-daily-tracking-execution-plan.md), [plans/PH-02G-stage-2B-2-daily-tracking-verification-closeout-report.md](file:///d:/Flutter/sakuva/plans/PH-02G-stage-2B-2-daily-tracking-verification-closeout-report.md), [plans/PH-02G-stage-2B-3-settings-execution-plan.md](file:///d:/Flutter/sakuva/plans/PH-02G-stage-2B-3-settings-execution-plan.md), [plans/PH-02G-stage-2B-3-settings-verification-closeout-report.md](file:///d:/Flutter/sakuva/plans/PH-02G-stage-2B-3-settings-verification-closeout-report.md), [plans/PH-02G-stage-2B-4-router-integration-execution-plan.md](file:///d:/Flutter/sakuva/plans/PH-02G-stage-2B-4-router-integration-execution-plan.md).
     - `PH-02H` Markdown Artifacts (`3`): [plans/PH-02H-cross-stack-verification-and-closeout-execution-plan.md](file:///d:/Flutter/sakuva/plans/PH-02H-cross-stack-verification-and-closeout-execution-plan.md) (Rev 2 — Governing), [plans/PH-02H-cross-stack-verification-and-closeout-execution-plan-revision-3-DRAFT.md](file:///d:/Flutter/sakuva/plans/PH-02H-cross-stack-verification-and-closeout-execution-plan-revision-3-DRAFT.md), [plans/PH-02H-cross-stack-verification-and-closeout-report.md](file:///d:/Flutter/sakuva/plans/PH-02H-cross-stack-verification-and-closeout-report.md) (Rev 1).
     - Owner Manual `.txt` Drafts (`2`, backup-included unless excluded via `DEC-P12-02`/`DEC-P12-05`): `plans/# SAKUVA — PH-02H Cross-Stack Integ.txt` (Rev 9) and `` plans/PH-02H-Closeout` Revision 8 — Presented Directly in Response.txt `` (Rev 8).
     - Critical Technical Anchors (`9`): [contracts/openapi.json](file:///d:/Flutter/sakuva/contracts/openapi.json), [supabase/migrations/202611230001_enforce_financial_period_non_overlap.sql](file:///d:/Flutter/sakuva/supabase/migrations/202611230001_enforce_financial_period_non_overlap.sql), [supabase/migrations/202611230003_refine_daily_tracking_triggers.sql](file:///d:/Flutter/sakuva/supabase/migrations/202611230003_refine_daily_tracking_triggers.sql), [supabase/migrations/202611230004_seed_default_system_categories.sql](file:///d:/Flutter/sakuva/supabase/migrations/202611230004_seed_default_system_categories.sql), [supabase/tests/ph02_migrations_test.sql](file:///d:/Flutter/sakuva/supabase/tests/ph02_migrations_test.sql), [backend/tests/integration/test_ph02_core_journey.py](file:///d:/Flutter/sakuva/backend/tests/integration/test_ph02_core_journey.py), [lib/app/router.dart](file:///d:/Flutter/sakuva/lib/app/router.dart), [test/app/router_test.dart](file:///d:/Flutter/sakuva/test/app/router_test.dart), [test/app/stage2b_router_test.dart](file:///d:/Flutter/sakuva/test/app/stage2b_router_test.dart).

   - **Group B — Unverified Candidate Files (Existence MUST Be Verified by Exact Literal Path During Stage 2 Before Classification as Mandatory or Absent):**
     - `contracts/fixtures/f1-02-core.json` (confirmed in the stale linked worktree; exact presence in `D:\Flutter\sakuva` must be individually verified in Stage 2).
     - `PH-01` baseline Supabase files (`supabase/config.toml`, `supabase/seed.sql` if present, and exact `PH-01` migration filenames under `supabase/migrations/` prior to `20261123*`).
     - Root `.gitignore` and stack-specific `.gitignore` files (`backend/.gitignore`, `frontend/.gitignore`, `supabase/.gitignore` if present).
     - Root `batch-report.yaml` (observed in `git status`, exact status/classification verified in Stage 2 and governed by `DEC-P12-04`).

   - **Group C — Known Absent / Intentionally Uncreated Files (Do NOT Treat as Missing Mandatory Files and Do NOT Create):**
     - `frontend/.env.example` — deleted in working tree (`D`), absent on disk, committed copy preserved at `HEAD` `72a8537` (governed by `DEC-P12-03`).
     - Intentionally uncreated governance deliverables: `plans/PH-02G-stage-2B-4-router-integration-verification-closeout-report.md`, `PH-02H` Report Revision 2, `Plan 011` Revision 3 amendment, and canonical `.md` files for `PH-02H` Revisions 4–9.

5. **Check 5 — Isolated Restoration Tests (`#5A` Workspace & `#5B` Git Bundle) + Safe Verified Cleanup:**
   - Generate a unique run identifier `<run-id>` (e.g., `p12-<YYYYMMDD-HHMMSS>-<8-hex>`) and create two strictly isolated, guaranteed-empty temporary directories under `%TEMP%`:
     - Workspace restore target: `%TEMP%\sakuva-workspace-restore-test-<run-id>`
     - Bundle restore target: `%TEMP%\sakuva-bundle-restore-test-<run-id>`
   - Before populating either directory, confirm both paths **did not previously exist**, are **not symlinks/junctions**, and write a run-scoped ownership marker file outside the restored tree (or at the test root before sub-initializing) recording `<run-id>`, timestamp, and exact canonical path.

   - **`#5A` — Isolated Sanitized-Workspace Restoration Test (5-Point Verification):**
     1. Copy `<backup-root>\sanitized-workspace\` into `%TEMP%\sakuva-workspace-restore-test-<run-id>\workspace\`.
     2. Verify exact file count equals the `ELIGIBLE` count in `canonical-backup-manifest.json`.
     3. Verify exact path-set equality against `canonical-backup-manifest.json` (`symmetric difference == ∅`).
     4. Verify SHA-256 hashes of every restored file match `canonical-backup-manifest.json` (`sha256_pre`) and `<backup-root>\SHA256SUMS.txt` (100% match).
     5. Verify every Group A Confirmed Mandatory File (plus every Group B file confirmed present in Stage 2) exists at its exact literal relative path inside the restored workspace, and `0` Class III/IV or `.git/` paths exist.

   - **`#5B` — Isolated Git Bundle Restoration Test (Newly Initialized Empty Repo + Explicit Branch Fetch + Full Ref Enumeration):**
     1. **Pre-fetch bundle inspection (before creating or touching the temp repo):**
        - Run `git bundle verify <backup-root>\git-branches.bundle` (outside any existing repo or against the bundle directly — verify exit `0` and confirm zero missing prerequisite commits).
        - Run `git bundle list-heads <backup-root>\git-branches.bundle` and verify the bundle advertises **exclusively** the two approved branch refs with exact expected SHAs:
          - `2aa090cf0d36a8566a6b6e0397e37b203af89437 refs/heads/master`
          - `72a85371776b2bd5aa55210ce303016f0c560772 refs/heads/feature/f1-03-database-foundation`
          - Zero `refs/agents/*`, zero `refs/heads/agents/*`, zero tags, zero unexpected refs.
     2. **Create a guaranteed-empty, newly initialized temporary repository (never reusing any pre-existing repo):**
        - Verify `%TEMP%\sakuva-bundle-restore-test-<run-id>\repo\` does not exist, create it, verify it is empty, and run `git init` inside it.
        - Confirm `git show-ref` inside the newly initialized repo returns empty output (exit `1`, zero pre-existing refs) and `.git/objects/` contains zero pre-existing loose/pack objects — ensuring the test **cannot accidentally pass via pre-existing refs or objects**.
     3. **Explicitly fetch the two approved branches into `refs/heads/`:**
        - Do **not** rely on `git clone` (which may only create one default local branch and remote-tracking refs).
        - Execute an explicit fetch into `refs/heads/`:
          `git -C "%TEMP%\sakuva-bundle-restore-test-<run-id>\repo" fetch "<backup-root>\git-branches.bundle" refs/heads/master:refs/heads/master refs/heads/feature/f1-03-database-foundation:refs/heads/feature/f1-03-database-foundation`
     4. **Full ref and symbolic-ref enumeration after restoration:**
        - Run `git show-ref` and `git for-each-ref --format="%(refname) %(objectname) %(symref)"` to enumerate **every ref** in the restored repository.
        - Inspect symbolic refs explicitly (`git symbolic-ref HEAD` and inspect `.git/HEAD` / any symbolic refs under `.git/refs/`).
        - Verify all four pass conditions:
          - Exactly **two** refs exist in `git show-ref` / `git for-each-ref`: `refs/heads/master` and `refs/heads/feature/f1-03-database-foundation`.
          - Commit SHAs match bit-for-bit:
            - `refs/heads/master` == `2aa090cf0d36a8566a6b6e0397e37b203af89437`
            - `refs/heads/feature/f1-03-database-foundation` == `72a85371776b2bd5aa55210ce303016f0c560772`
          - Zero `refs/agents/*` refs and zero `refs/heads/agents/*` refs exist.
          - Zero unexpected refs (no tags, no `refs/remotes/*`, no `FETCH_HEAD`-leaked branch refs, no unexpected symbolic refs; note `HEAD` symbolic ref points only to an expected default branch name or the checked-out approved branch).
        - Run `git fsck --full --strict` inside the restored repo and verify exit `0` (complete object graph integrity).

   - **Safe Verified Cleanup of Temporary Restore Directories:**
     - Before deleting temporary test directories, verify ALL three conditions for each path (`%TEMP%\sakuva-workspace-restore-test-<run-id>` and `%TEMP%\sakuva-bundle-restore-test-<run-id>`):
       1. The exact resolved canonical path matches the exact path recorded at creation time in the current Plan 012 test run (and resides directly beneath `%TEMP%`).
       2. The run-scoped ownership marker file exists inside that exact directory and matches `<run-id>`.
       3. The directory is not a symlink, reparse point, or junction.
     - Delete **only** those two exact verified directories.
     - **Strict prohibition:** Never use wildcard patterns (e.g., `%TEMP%\sakuva-*`), parent-directory sweeps, or assumed paths.
     - **Fail-safe:** If path identity, ownership marker, or symlink/junction safety is uncertain for either directory, **leave the directory untouched and report the exact path and condition to the Project Owner**.

---

### §3. Git Repository Hygiene & Fail-Closed Reachable-Object Security Audit (Stage 2 — Read-Only)

> **Stage 2 Output & Repository-Immutability Boundary:**
> Stage 2 is strictly **read-only with respect to `D:\Flutter\sakuva` and the local filesystem**. Stage 2 produces its inspection report, literal-path inventory, `.gitignore` verification table, critical-document verification table, security-scan accounting summary, and Canonical Backup Manifest draft **as response output only**. Stage 2 MUST NOT create, modify, or save any file inside or outside the repository unless a separate explicit file-write authorization is granted. Inspection artifacts are never automatically persisted.

1. **Check 1 — Individual-Path `.gitignore` Verification (Accurate Exit-Code Semantics; Zero Repo Edits):**
   - Discover all physically existing sensitive/environment file and directory paths in `D:\Flutter\sakuva` (e.g., `frontend/.env.local`, `supabase/.temp/...`, any existing `.env*` files, key/certificate files).
   - Inspect all existing `.gitignore` files (root and subdirectories, verified in Group B) and evaluate **every physically existing sensitive path individually**, one path per invocation:
     `git check-ignore -v -- "<single-existing-literal-path>"`
     (Never pass multiple paths in a single check where non-matches could be obscured, and never assume a non-existent path is protected.)
   - **Mandatory `git check-ignore` Exit-Code Interpretation:**
     - **Exit code `0`:** Path **IS ignored** by Git. Record the exact matching rule (`<source>:<line>:<pattern>`).
     - **Exit code `1`:** Path is **NOT ignored** by Git. Record this as a **repository hygiene finding** (NOT a tool failure or system crash), list the exact unignored path, and flag it as a blocker for any commit/staging involving that area.
     - **Exit code `128` (or any exit code other than `0` or `1`):** **Fatal Git execution error.** Halt check, record stderr verbatim, and diagnose the Git/environment issue.
   - **Repository Immutability Rule:** **Do NOT modify `.gitignore` or any other repository file under Plan 012.** If any existing sensitive file returns exit code `1` (unignored), report the finding to the Project Owner for a separate decision or remediation plan.

2. **Check 2 — Complete 173-Entry Literal-Path Working-Tree Inventory:**
   - Enumerate every entry from `git status --porcelain -uall` as an exact literal path and status code (`M`, `??`, `D`, etc.), reconciling `173` Git entries = `172` physically existing modified/untracked files + `1` deleted tracked file (`D frontend/.env.example`) against the 5 commit groups and explicit dispositions in §4.

3. **Check 3 — Non-Printing Inspection of `HEAD:frontend/.env.example`:**
   - Run the fail-closed, non-printing security scanner directly against the Git blob `HEAD:frontend/.env.example` (never printing file contents) to confirm whether the committed template at `72a8537` contains placeholders only (`PASS`) or any secret pattern (`FINDING` / `NOT VERIFIED`), informing `DEC-P12-03`.

4. **Check 4 — Reachable Git Object & Working-Tree Security Audit (Fail-Closed Scanner Specification):**
   - **`#4A` — Reachable Path Audit (Commits & Trees of Approved Branches):**
     - Enumerate every path reachable from `refs/heads/master` (`2aa090cf0d36a8566a6b6e0397e37b203af89437`) and `refs/heads/feature/f1-03-database-foundation` (`72a85371776b2bd5aa55210ce303016f0c560772`) via `git rev-list --objects refs/heads/master refs/heads/feature/f1-03-database-foundation`.
     - Verify zero `supabase/.temp/*`, zero `.env` / `.env.local`, zero private key files, and zero unexpected secret filenames appear in reachable commit history.
   - **`#4B` — Reachable Blob & Working-Tree Content Scan (Scanner Specification, Complete Accounting & Honest `PASS` Semantics):**
     - Scan **every reachable Git blob** across all commits in `refs/heads/master` and `refs/heads/feature/f1-03-database-foundation` (not merely filenames or `HEAD` snapshots) AND every `ELIGIBLE` physically existing file in the Canonical Backup Manifest.
     - **Explicit Scanner Specification (Must Be Recorded Verbatim at Execution Time):**
       - **Scanner Identity & Version:** Exact tool/script name, runtime/tool version, and deterministic ruleset version (e.g., pinned local scanner binary or audited deterministic read-only regex/entropy scanner script — exact identity & version logged verbatim when executed; never invented or omitted).
       - **Supported Detection Categories:**
         1. JWT tokens (`eyJ[A-Za-z0-9_-]+\.eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+`),
         2. Supabase keys (`sb_secret_...`, `SUPABASE_SERVICE_ROLE_KEY`, non-placeholder service-role/JWT keys),
         3. Database credential URIs & passwords (`postgres(ql)?://[^/\s]+:[^@\s]+@`, `DB_PASSWORD`, `POSTGRES_PASSWORD`),
         4. Private key material headers (`-----BEGIN (RSA |EC |OPENSSH |DSA |ENCRYPTED )?PRIVATE KEY-----`),
         5. Cloud/API/VCS tokens & PATs (`ghp_`, `github_pat_`, `AIza`, `sk-`, `AKIA`, generic Bearer/API token literals),
         6. Explicit secret/credential assignments (`JWT_SECRET`, `API_KEY`, `SECRET_KEY`, `ACCESS_TOKEN`, `REFRESH_TOKEN`, `PRIVATE_KEY` assigned non-placeholder values).
       - **Explicit File / Blob Size Limit:** Declare a fixed upper byte ceiling before scanning (default: `10 MiB` per file/blob unless explicitly adjusted and logged). Any file or Git blob exceeding the declared size limit MUST NOT be silently skipped — it is classified as `uninspected` and forces **`NOT VERIFIED`**.
       - **Binary & Encoding Handling Policy:** Declare supported text encodings (`UTF-8`, `UTF-16 LE/BE` with BOM). **Do NOT claim binary inspection unless a verified capability is explicitly documented and tested.** Any binary object, compressed archive, NUL-byte stream, undecodable encoding, or unreadable/errored file or Git blob MUST NOT be silently skipped — it is classified as `uninspected` and forces **`NOT VERIFIED`**.
     - **Mandatory Four-Count Complete Accounting:**
       Every scan report (working tree, reachable Git blobs, staged index, pre-push delta, and optional transcript) MUST report all four counts separately:
       - `total objects/files`
       - `successfully inspected`
       - `findings`
       - `uninspected objects/files`
       Invariant: `successfully inspected + uninspected objects/files == total objects/files`. Every `uninspected` item must be listed by literal path or Git blob SHA + exact reason (e.g., `BINARY_UNSCANNABLE`, `EXCEEDS_SIZE_LIMIT`, `ENCODING_ERROR`, `READ_ERROR`).
     - **Honest `PASS` vs. `NOT VERIFIED` vs. `FINDING` Semantics:**
       - **`PASS`:** *Successful scanning within the explicitly declared scanner identity/version, detection categories, file/blob size limits, and encoding coverage, with `findings == 0` AND `uninspected objects/files == 0`.*
       - **`NOT VERIFIED` (Fail-Closed Blocker):** Any `uninspected objects/files > 0` (including any unsupported, skipped, unreadable, oversized, binary-unscannable, or errored object/file). Never treated as `PASS`; halts promotion to copy, commit, or push pending Owner review.
       - **`FINDING` (Fail-Closed Blocker):** Any `findings > 0`. Reports only path/blob SHA, rule category, and line/offset — **never prints secret values or surrounding lines** — and halts progression pending Owner review.
       - **Honesty Statement (Mandatory in All Reports):** A pattern-based scan `PASS` confirms zero matches and zero uninspected items within the scanner's declared rules, size ceiling, and encoding scope; **it is NOT an absolute mathematical guarantee that no secrets exist**.

5. **Check 5 — `refs/agents/*` Preservation Verification:**
   - Confirm all `52` `refs/agents/*` refs remain untouched in local `.git`, are unreachable from `refs/heads/master` and `refs/heads/feature/f1-03-database-foundation`, and are excluded from both `git-branches.bundle` and any future push refspec.

6. **Check 6 — Branch & Linked Worktree Read-Only Audit:**
   - Verify `master` (`2aa090cf0d36a8566a6b6e0397e37b203af89437`), `feature/f1-03-database-foundation` (`72a85371776b2bd5aa55210ce303016f0c560772`), and linked worktree `D:\Flutter\sakuva.worktrees\sakuva-minimal-f1-02-execution-plan-we-acknowled` remain intact and unmodified (`git worktree list --porcelain`).

---

### §4. Controlled Commit Strategy (Stage 5 — Only After Verified Backup & Owner Decisions)

#### Exact Working-Tree Reconciliation (`173` Git Entries vs. `172` Physically Existing Files)

| Group / Disposition | Git Working-Tree Entries (`porcelain -uall`) | Physically Existing Files | Scope & Exact Boundaries |
|---|---:|---:|---|
| **Commit 1** — Contracts & Supabase Migrations | `5` | `5` | [contracts/openapi.json](file:///d:/Flutter/sakuva/contracts/openapi.json) (`1` M), [supabase/migrations/202611230001_enforce_financial_period_non_overlap.sql](file:///d:/Flutter/sakuva/supabase/migrations/202611230001_enforce_financial_period_non_overlap.sql), [supabase/migrations/202611230003_refine_daily_tracking_triggers.sql](file:///d:/Flutter/sakuva/supabase/migrations/202611230003_refine_daily_tracking_triggers.sql), [supabase/migrations/202611230004_seed_default_system_categories.sql](file:///d:/Flutter/sakuva/supabase/migrations/202611230004_seed_default_system_categories.sql) (`3` `??`), [supabase/tests/ph02_migrations_test.sql](file:///d:/Flutter/sakuva/supabase/tests/ph02_migrations_test.sql) (`1` `??`) |
| **Commit 2** — Backend Domain & Tests | `63` | `63` | `backend/` modified and untracked literal paths (incl. [backend/tests/integration/test_ph02_core_journey.py](file:///d:/Flutter/sakuva/backend/tests/integration/test_ph02_core_journey.py)); excludes any Class III/IV paths |
| **Commit 3** — Frontend Web App | `46` | `46` | `frontend/` physically existing modified and untracked literal paths (excludes gitignored `frontend/.env.local`) |
| **Explicit Disposition (`DEC-P12-03`)** | `1` | `0` | Deleted tracked file `D frontend/.env.example` (47th `frontend/` Git entry; absent on disk; committed version at `72a8537`; gated on §3 `#3` non-printing scan + Owner decision) |
| **Commit 4** — Flutter Client & Tests | `37` | `37` | [pubspec.yaml](file:///d:/Flutter/sakuva/pubspec.yaml) (`1` M), [pubspec.lock](file:///d:/Flutter/sakuva/pubspec.lock) (`1` M), `lib/` (`23` M/`??`, incl. [lib/app/router.dart](file:///d:/Flutter/sakuva/lib/app/router.dart)), `test/` (`12` M/`??`, incl. [test/app/router_test.dart](file:///d:/Flutter/sakuva/test/app/router_test.dart), [test/app/stage2b_router_test.dart](file:///d:/Flutter/sakuva/test/app/stage2b_router_test.dart)) |
| **Commit 5** — Docs, `PH-02G` & `PH-02H` Governance Plans | `17` | `17` | [docs/DEVELOPMENT_ROADMAP.md](file:///d:/Flutter/sakuva/docs/DEVELOPMENT_ROADMAP.md) (`1` M), [docs/SAKUVA_Design_System_v1.0.md](file:///d:/Flutter/sakuva/docs/SAKUVA_Design_System_v1.0.md) (`1` `??`), [plans/011-ph02-core-financial-management.md](file:///d:/Flutter/sakuva/plans/011-ph02-core-financial-management.md) (`1` `??`), `11` literal `plans/PH-02G-*.md` files, `3` literal `plans/PH-02H-*.md` files |
| **Explicit Disposition (`DEC-P12-04`)** | `2` | `2` | [plans/002-custom-sakuva-skills-architecture.md](file:///d:/Flutter/sakuva/plans/002-custom-sakuva-skills-architecture.md) (`1` `??`), `batch-report.yaml` (`1` `??`) |
| **Explicit Disposition (`DEC-P12-05`)** | `2` | `2` | Manual Owner `.txt` drafts: `plans/# SAKUVA — PH-02H Cross-Stack Integ.txt` (`138,642` B, Rev 9) and `` plans/PH-02H-Closeout` Revision 8 — Presented Directly in Response.txt `` (`120,684` B, Rev 8) |
| **TOTAL** | **`173`** | **`172`** | Exact reconciliation: `5 + 63 + 46 + 1 + 37 + 17 + 2 + 2 = 173` Git entries (`172` physical + `1` deleted) |

#### Anti-Wildcard Staging & Pre-Commit Gate

- **Literal-Path Staging Only:** Stage files strictly by explicit literal path from the Stage 2 literal-path inventory (e.g., `git add -- <literal-path-1> <literal-path-2> ...` or pathspec file `--pathspec-from-file` generated from approved literal paths). **NEVER** run `git add .`, `git add -A`, `git add -u`, or directory/glob wildcards.
- **Per-Commit Pre-Commit Verification:** Before every `git commit`:
  1. Run `git diff --cached --name-status` and verify the exact staged path set matches the approved commit group (`0` extra, `0` missing, `0` Class III/IV files).
  2. Run the §3 `#4B` fail-closed security scanner against every staged blob in the index and confirm an honest **`PASS`** (`findings == 0` AND `uninspected objects/files == 0` within declared scanner scope).
  3. Record resulting commit SHA and parent SHA after each commit.

---

### §5. GitHub Synchronization Security (Stages 6 & 7 — Separate Explicit Authorizations)

1. **Pre-Push Security & Reachability Gate (Mandatory Before Stage 7):**
   - Run the §3 `#4A` reachable-path check and §3 `#4B` fail-closed reachable-blob content scan across **all commits reachable from every branch approved for push** (`master` and/or `feature/f1-03-database-foundation`, including the newly created Stage 5 commits).
   - Require an honest **`PASS`** (`findings == 0` AND `uninspected objects/files == 0` within declared scanner scope) with all four accounting counts logged.
   - Verify `git rev-list --objects` for the target push branches contains zero `refs/agents/*` commits/objects and zero Class III paths.

2. **Stage 6 — Remote Configuration Only (Separate Authorization):**
   - Add the Owner-approved remote URL (`DEC-P12-06`) via `git remote add origin <approved-remote-url>` and inspect `git remote -v` + `git ls-remote origin` (confirming target repository is empty or matches Owner expectation). **No push occurs in Stage 6.**

3. **Stage 7 — Explicit Branch-Refspec Push Only (Separate Authorization):**
   - Push **only** the explicitly approved branch refspecs (`DEC-P12-06`):
     - `git push origin refs/heads/master:refs/heads/master`
     - `git push origin refs/heads/feature/f1-03-database-foundation:refs/heads/feature/f1-03-database-foundation`
   - **Absolute prohibitions:** NEVER run `git push --all`, `git push --mirror`, `git push --tags`, `git push --force`, or any refspec matching `refs/agents/*` or `refs/heads/agents/*`.
   - **Qualified Object-Negotiation Security Statement (Non-Absolute):** Explicit refspec pushes transmit only the commit/tree/blob graph reachable from the specified branch refs (`refs/heads/master` and `refs/heads/feature/f1-03-database-foundation`), preventing publication of unreachable `refs/agents/*` refs and their exclusive objects under normal Git pack negotiation; however, this relies on verified non-reachability (`git rev-list`) and explicit refspecs rather than an unqualified protocol-level guarantee against misconfigured refspecs or shared reachable objects.
   - **Post-Push Verification:** Run `git ls-remote origin` and verify only the explicitly approved branch refs exist on `origin` with exact matching commit SHAs and zero `refs/agents/*` refs.

---

### §6. Recovery and Rollback Procedures

1. **Failed Backup or Non-Quiescent Workspace (Stage 3):**
   - If `POST_SHA256SUMS` disagrees with `canonical-backup-manifest.json` (`PRE_SHA256SUMS`), or any integrity/restoration check fails, mark `<backup-root>\` as `INVALID_INCOMPLETE`, do NOT delete `D:\Flutter\sakuva` or attempt commits, diagnose the source of drift, and obtain confirmation before running a fresh backup to a new timestamped `<backup-root>\`.
2. **Security Scan `FINDING` or `NOT VERIFIED` (Stage 2, 3, 5, or 7):**
   - Stop immediately at the active gate. Report only file path / Git object ID, rule category (or uninspected reason), and the four accounting counts — never print secret values or surrounding lines. Escalate to the Project Owner.
3. **Missing Mandatory Critical Document (Stage 2 or 3):**
   - Stop immediately. Report the exact missing literal path from Group A (or newly verified Group B discrepancy). Never synthesize replacement files or substitute alternate paths.
4. **Stage 5 Commit Rollback (Before Any Push Only):**
   - Do **not** run destructive resets (`git reset --hard`, `git checkout --`, `git clean -fd`) autonomously. If a local commit boundary error occurs before Stage 7, stop, preserve working-tree state, report exact commit SHAs and `git status`, and wait for explicit Owner authorization for any non-destructive correction (e.g., `git reset --soft <pre-stage5-sha>`).
5. **Post-Push Incident (Stage 7):**
   - If an unexpected ref or sensitive object is detected via `git ls-remote origin` or post-push audit, immediately stop further pushes, alert the Project Owner to revoke/rotate any affected credentials and coordinate repository-level containment under separate Owner authorization.
6. **Uncertain Temporary Restore Directory Safety (§2 `#5`):**
   - If the exact path identity, `<run-id>` ownership marker, or symlink/junction check for `%TEMP%\sakuva-workspace-restore-test-<run-id>` or `%TEMP%\sakuva-bundle-restore-test-<run-id>` fails or is uncertain, **do NOT execute any deletion command**; leave the directories untouched and report the exact paths and condition to the Project Owner.

---

### §7. Authorization Boundaries & Pending Owner Decisions

#### §7.1 Staged Authorization Model (Strict Separation)

| Stage | Activity | Repository / Filesystem Effect | Authorization Status |
|---|---|---|---|
| **Stage 1** | Approve Plan 012 Revision 3 content | Planning decision only — **grants zero execution or file-write authority** | **PENDING** |
| **Stage 1B** | Persist approved Plan 012 to repository (`plans/012-...md` per `DEC-P12-07`) | Creates 1 plan file in `plans/` | **PENDING** *(Separate explicit file-write authorization required)* |
| **Stage 2** | Read-only hygiene inspection, per-path `.gitignore` check, critical-doc exact-path verification, fail-closed working-tree & reachable-blob security scan, 173-entry literal-path inventory & Canonical Backup Manifest draft | **Strictly read-only; response output only** (zero files created, modified, or saved in or outside the repository) | **PENDING** *(Separate explicit Stage 2 read-only execution authorization required)* |
| **Stage 3** | Tier 1 local backup + optional Tier 2 offline media copy + `git-branches.bundle` + SHA-256 quiescence verification + §2 `#1`–`#5B` integrity & isolated restoration tests + verified temp-dir cleanup | Writes only to Owner-approved `<backup-root>\` (and isolated `%TEMP%` test dirs); **zero writes to `D:\Flutter\sakuva`** | **PENDING** *(Separate explicit Stage 3 authorization + `DEC-P12-01` & `DEC-P12-02` required)* |
| **Stage 4** | Owner review of Stage 2 audit report & Stage 3 backup/restore verification evidence | Review gate only | **PENDING** |
| **Stage 5** | Controlled literal-path staging & 5-group local commits on `feature/f1-03-database-foundation` | Local Git commits only (zero `.gitignore` edits, zero pushes, zero history rewrites) | **PENDING** *(Separate explicit Stage 5 commit authorization + `DEC-P12-03`, `DEC-P12-04`, `DEC-P12-05` required)* |
| **Stage 6** | Configure GitHub `origin` remote & read-only `git ls-remote origin` check | Local `.git/config` remote entry only (zero push) | **PENDING** *(Separate explicit Stage 6 remote authorization + `DEC-P12-06` required)* |
| **Stage 7** | Explicit branch-refspec push (`refs/heads/master` and/or `refs/heads/feature/f1-03-database-foundation`) + post-push `git ls-remote origin` verification | Remote network write to GitHub | **PENDING** *(Separate explicit Stage 7 push authorization + clean pre-push honest `PASS` scan required)* |
| **Out of Scope** | Modifying `.gitignore` or source/doc files; deleting/rewriting `refs/agents/*`; pruning linked worktree; force-pushing; altering `PH-02H` Rev 2 / `P11-O05` / `P11-O07` | **PROHIBITED under Plan 012** | **NOT AUTHORIZED** |

#### §7.2 Pending Project Owner Decisions (`DEC-P12-01` – `DEC-P12-07`)

All seven decisions below remain strictly **`PENDING`**; none is preselected.

| Decision ID | Decision Required from Project Owner | Options / Notes | Status |
|---|---|---|---|
| **`DEC-P12-01`** | Backup destination paths (Tier 1 local path + Tier 2 separate physical offline media) AND whether to archive `transcript_full.jsonl` | Specify Tier 1 path, confirm Tier 2 physical offline media, and choose **`YES` or `NO`** for `transcript_full.jsonl` archival (**Recommended default: `NO`**; NOT preselected. If `YES`, independent fail-closed scan must achieve honest `PASS` — any finding or `NOT VERIFIED` blocks archival — and protected encrypted offline storage is recommended). | **`PENDING`** |
| **`DEC-P12-02`** | Confirmation of Class I–IV eligibility rules, Sanitized-Template Exception, and handling of any binary/uninspected files flagged `NOT VERIFIED` in Stage 2 | Confirm strict default-deny for Class III/IV and fail-closed `NOT VERIFIED` escalation policy. | **`PENDING`** |
| **`DEC-P12-03`** | Disposition of deleted tracked file `D frontend/.env.example` (following Stage 2 non-printing scan of `HEAD:frontend/.env.example`) | Option A: Stage deletion in Commit 3; Option B: Restore clean template from `HEAD` (`72a8537`) under explicit authorization; Option C: Leave unstaged outside Plan 012 commits. | **`PENDING`** |
| **`DEC-P12-04`** | Commit disposition of [plans/002-custom-sakuva-skills-architecture.md](file:///d:/Flutter/sakuva/plans/002-custom-sakuva-skills-architecture.md) and `batch-report.yaml` | Option A: Include in Commit 5; Option B: Separate commit; Option C: Preserve in backup only and leave untracked in Git. | **`PENDING`** |
| **`DEC-P12-05`** | Commit disposition of Owner manual `.txt` drafts (`plans/# SAKUVA — PH-02H Cross-Stack Integ.txt` and `` plans/PH-02H-Closeout` Revision 8 — Presented Directly in Response.txt ``) | Option A: Backup-only, leave untracked/excluded from Git commits; Option B: Commit in Commit 5. | **`PENDING`** |
| **`DEC-P12-06`** | GitHub remote URL, repository visibility (private vs. public), and exact branch list authorized for Stage 7 push | Provide exact remote URL and select `master`, `feature/f1-03-database-foundation`, or both. | **`PENDING`** |
| **`DEC-P12-07`** | Whether and where to persist approved Plan 012 as a repository Markdown file (Stage 1B) | Option A: Save at `plans/012-workspace-preservation-and-safe-repository-recovery.md` under separate Stage 1B write authorization; Option B: Keep response-only until later. | **`PENDING`** |

---

### §8. Acceptance Criteria & Approval Record

#### Acceptance Criteria

- **`AC-P12-1` (Verified Workspace & Bundle Preservation):**
  - Single frozen Canonical Backup Manifest (`canonical-backup-manifest.json`, outside `sanitized-workspace/`) governs copying, quiescence (`PRE_SHA256SUMS == POST_SHA256SUMS`), non-recursive `SHA256SUMS.txt` verification, and `#5A` workspace restoration without recalculating classifications.
  - Pre-copy security scan reports scanner identity/version, rules/limits/encoding policy, and all 4 accounting counts, achieving honest `PASS` (`findings == 0`, `uninspected == 0`).
  - All Group A Confirmed Mandatory Files (and verified Group B files) exist at exact literal paths with zero fabricated replacements.
  - `#5B` bundle test runs in a **newly initialized, empty** temporary repo, verifies `git bundle list-heads` + `git bundle verify` pre-fetch, explicitly fetches both branches into `refs/heads/`, enumerates all refs + symbolic refs post-fetch, and confirms exactly `2` expected branch refs, exact commit SHAs (`2aa090cf0d36a8566a6b6e0397e37b203af89437` and `72a85371776b2bd5aa55210ce303016f0c560772`), `0` `refs/agents/*`, and `0` unexpected refs.
  - Transcript archival respects `DEC-P12-01` (default `NO`, unpreselected; if `YES`, independent fail-closed scan `PASS` required, zero transcript disclosure).
  - Temporary restore directory cleanup deletes only exact run-verified, marker-confirmed, non-symlink directories (or leaves untouched and reports if uncertain).
  - Tier 1 vs. Tier 2 durability status is accurately reported.

- **`AC-P12-2` (Read-Only Hygiene & Fail-Closed Security Audit):**
  - Stage 2 produces response output only with zero files created/modified in `D:\Flutter\sakuva` or elsewhere.
  - `.gitignore` check evaluates every existing sensitive path individually with accurate `0`/`1`/`128` exit-code interpretation and zero modifications to `.gitignore` or any repository file.
  - Reachable-object content scan (`#4B`) reports full scanner specification + 4-count accounting, achieves honest `PASS` (`findings == 0`, `uninspected == 0`), never prints secret values/lines, and never claims an absolute guarantee.

- **`AC-P12-3` (Controlled Literal-Path Commits — Stage 5):**
  - Exact `173` Git working-tree entries (`172` physical + `1` deleted `D frontend/.env.example`) are reconciled across Commits 1–5 and Owner decisions `DEC-P12-03`–`DEC-P12-05` with zero wildcard staging and an honest `PASS` staged-blob scan before every commit.

- **`AC-P12-4` (Safe GitHub Synchronization — Stages 6 & 7):**
  - Pre-push reachable-blob scan achieves honest `PASS`; only explicitly approved branch refspecs are pushed; post-push `git ls-remote origin` confirms exact SHAs and `0` `refs/agents/*` refs on `origin`.

- **`AC-P12-5` (Baseline & Governance Preservation):**
  - All `52` local `refs/agents/*` refs, the linked worktree, `P11-O05`, `P11-O07`, and governing `PH-02H-Closeout` Revision 2 remain completely untouched.

#### Approval Record

```yaml
plan_id: Plan 012
revision: Revision 3 — DRAFT
status: DRAFT — PENDING_OWNER_APPROVAL
owner_decision: PENDING
approval_timestamp: null
approval_evidence: null
stage_authorizations_granted: []
```

---

# Deliverable 2 — Concise Revision 2 → Revision 3 Change Summary

| Area | Revision 2 State | Revision 3 Correction | Sections Updated |
|---|---|---|---|
| **1. Git Bundle Restoration (`#5B`)** | Required explicit fetch into `refs/heads/` and branch/SHA check, but did not mandate pre-fetch `list-heads`, guaranteed empty newly initialized repo pre-checks, or full symbolic-ref enumeration. | Requires pre-fetch `git bundle list-heads` + `git bundle verify`, guaranteed-empty newly initialized repo (`git init` + verified `0` pre-existing refs/objects), explicit fetch of both branches into `refs/heads/`, and full `git show-ref` + `git for-each-ref` + `git symbolic-ref HEAD` enumeration confirming exactly `2` refs, exact SHAs, `0` `refs/agents/*`, and `0` unexpected refs. | `§2 #5B`, `AC-P12-1` |
| **2. Security Scanner Coverage & Honest `PASS`** | Required fail-closed content scanning, but lacked explicit scanner identity/version, size ceiling, encoding/binary policy, 4-count accounting, and explicit non-absolute `PASS` wording. | Defines mandatory scanner identity/version, 6 detection categories, explicit size limit (`10 MiB` default), UTF-8/UTF-16 encoding policy, no unverified binary-inspection claims, 4-count accounting (`total`, `successfully inspected`, `findings`, `uninspected`), fail-closed `NOT VERIFIED` on any uninspected item, and precise honest `PASS` definition (explicitly stating it is NOT an absolute guarantee). | `§1.2`, `§3 #4B`, `§4`, `§5`, `AC-P12-1`, `AC-P12-2` |
| **3. Canonical Backup Manifest** | Referenced inventories, `PRE/POST_SHA256SUMS`, and `SHA256SUMS.txt` separately without explicitly binding all stages to one canonical manifest. | Establishes one frozen `canonical-backup-manifest.json` (6 mandatory fields: `relative_path`, `classification`, `size_bytes`, `sha256_pre`, `backup_eligibility`, `security_scan_status`) as the single source of truth across copy, quiescence verification, `SHA256SUMS.txt`, and `#5A` restoration; prohibits recalculating classifications downstream. | `§1.1`, `§1.2`, `§2 #1–#3, #5A`, `AC-P12-1` |
| **4. Critical Document Verification** | Listed critical documents together without separating forensic-confirmed paths from unverified paths or explicitly banning replacement creation. | Separates Group A (Confirmed Mandatory Files observed on disk `2026-11-26`), Group B (Unverified Candidate Files requiring exact-path check in Stage 2), and Group C (Known Absent / Intentionally Uncreated); prohibits creating replacements or inferring alternate filenames; halts for Owner review if any mandatory file is missing. | `§2 #4`, `§6 #3`, `AC-P12-1` |
| **5. `.gitignore` Verification** | Required checking `.gitignore` coverage without mandating per-path invocations, accurate `0`/`1`/`128` exit-code semantics, or an explicit ban on editing `.gitignore`. | Mandates individual `git check-ignore -v -- "<single-existing-literal-path>"` per existing sensitive path; defines exit `0` = ignored, exit `1` = NOT ignored (hygiene finding, NOT system crash), exit `128` = fatal Git error; explicitly forbids modifying `.gitignore` or any repository file under Plan 012. | `§0`, `§3 #1`, `§7.1`, `AC-P12-2` |
| **6. Transcript Archive Protection** | Listed transcript archival as an open question under `DEC-P12-01` without a recommended default, independent fail-closed scan gate, or protected offline storage guidance. | Sets recommended default to **`NO`** without preselecting Owner's decision (`DEC-P12-01` stays `PENDING`); if Owner selects `YES`, mandates independent fail-closed scan (`FINDING` or `NOT VERIFIED` blocks archival), recommends protected encrypted offline storage, and bans disclosing transcript contents. | `§1.2 #6`, `§7.2 DEC-P12-01`, `AC-P12-1` |
| **7. Temp Restore Directory Cleanup Safety** | Mentioned cleaning up temporary restore directories without ownership markers, symlink checks, anti-wildcard rules, or fail-safe preservation on uncertainty. | Requires unique `<run-id>` directories + ownership marker files + canonical path & non-symlink/junction checks before deleting only those exact two directories; bans wildcards/parent sweeps; leaves directories untouched and reports to Owner if uncertain. | `§2 #5`, `§6 #6`, `AC-P12-1` |
| **8. Stage 2 Output Boundary Clarification** | Described Stage 2 as read-only without explicitly stating inspection outputs are response-only and must not be persisted. | Explicitly restricts Stage 2 to read-only inspection producing its report, literal-path inventory, and canonical manifest draft **as response output only**, with zero files created/saved in or outside the repository unless separately authorized. | `§3` (header callout), `§7.1 Stage 2`, `AC-P12-2` |

---

# Deliverable 3 — Seven-Item Technical Self-Audit (+ Stage 2 Output Boundary)

| # | Mandatory Requirement | Revision 3 Location | Verification Result |
|---|---|---|---|
| **1** | **Git Bundle Restoration Verification:** newly initialized empty temp repo; pre-fetch bundle ref check (`list-heads` + `verify`); explicit fetch of both approved branches into `refs/heads/`; full ref + symbolic-ref enumeration; exactly `2` expected refs, exact SHAs, `0` `refs/agents/*`, `0` unexpected refs; cannot pass via pre-existing refs/objects. | `§2 #5B`, `§8 AC-P12-1` | **ADDRESSED** |
| **2** | **Security Scanner Coverage & Honest `PASS` Semantics:** scanner identity/version, detection categories, size limit, encoding/binary policy; 4-count accounting (`total`, `successfully inspected`, `findings`, `uninspected`); fail-closed `NOT VERIFIED` on any skipped/unsupported/oversized/binary-unscannable/errored item; no absolute-guarantee claim; precise honest `PASS` definition; never print secrets or invent binary capability. | `§1.2 #3`, `§3 #4B`, `§4`, `§5 #1`, `§6 #2`, `§8 AC-P12-1`, `AC-P12-2` | **ADDRESSED** |
| **3** | **Canonical Backup Manifest:** single approved manifest recording exact relative path, classification, size, SHA-256, eligibility, and scan status; reused across copy, quiescence (`PRE`/`POST`), `SHA256SUMS.txt`, and `#5A` restoration; no downstream reclassification. | `§1.1`, `§1.2 #2`, `§2 #1–#3, #5A`, `§8 AC-P12-1` | **ADDRESSED** |
| **4** | **Critical Document Existence Verification:** exact literal path & existence verified in Stage 2; confirmed mandatory files separated from unverified candidate files and known absent files; no replacement creation or inferred filenames; missing mandatory file halts for Owner review. | `§2 #4`, `§6 #3`, `§8 AC-P12-1` | **ADDRESSED** |
| **5** | **`.gitignore` Verification:** individual evaluation per existing sensitive path; inspect `.gitignore` rules & exact matches; accurate exit-code semantics (`0` ignored, `1` not ignored = hygiene finding not system failure, `128` fatal Git error); explicit prohibition against modifying `.gitignore` or any repo file under Plan 012. | `§0`, `§3 #1`, `§7.1`, `§8 AC-P12-2` | **ADDRESSED** |
| **6** | **Transcript Archive Protection:** recommended default `NO` without preselecting Owner decision; if `YES`, independent fail-closed scan (`FINDING` or `NOT VERIFIED` blocks archival); protected offline storage recommended; zero disclosure of transcript contents. | `§1.2 #6`, `§7.2 DEC-P12-01`, `§8 AC-P12-1` | **ADDRESSED** |
| **7** | **Temporary Restore Directory Safety:** verify exact run-scoped paths, `<run-id>` ownership markers, and non-symlink/junction status before deleting only those exact two directories; ban broad/wildcard deletion; leave untouched and report to Owner if uncertain. | `§2 #5`, `§6 #6`, `§8 AC-P12-1` | **ADDRESSED** |
| **+** | **Stage 2 Output Boundary Clarification:** Stage 2 strictly read-only on `D:\Flutter\sakuva`; produces inspection report, literal-path inventory, and canonical manifest draft as response output only; zero files created, modified, or automatically persisted. | `§3` (banner), `§7.1 Stage 2`, `§8 AC-P12-2` | **ADDRESSED** |

---

# Deliverable 4 — Governance Self-Audit

- **No Operational Authorization Granted or Implied:** Confirmed. `Plan 012 Revision 3` is strictly `DRAFT — PENDING_OWNER_APPROVAL`. Plan approval (Stage 1) grants zero file-write, read-only execution, backup, commit, remote, or push authorization; Stages `1B`, `2`, `3`, `5`, `6`, and `7` remain independently gated and **`PENDING`**.
- **Prior Drafts & Governing Baselines Intact:** Confirmed. `Plan 012` Revisions 0, 1, and 2 remain recorded as unapproved superseded drafts. Governing [PH-02H-cross-stack-verification-and-closeout-execution-plan.md](file:///d:/Flutter/sakuva/plans/PH-02H-cross-stack-verification-and-closeout-execution-plan.md) (`PH-02H-Closeout` Revision 2), `P11-O05`, and `P11-O07` remain completely untouched.
- **Forensic Baseline & Numerical Reconciliation Preserved:** Confirmed. Exact branch names/SHAs (`master` @ `2aa090cf0d36a8566a6b6e0397e37b203af89437`, `feature/f1-03-database-foundation` @ `72a85371776b2bd5aa55210ce303016f0c560772`), `173` Git working-tree entries vs. `172` physically existing files (`+ 1` deleted `D frontend/.env.example`), 5 commit groups, `52` untouched `refs/agents/*` refs, and untouched linked worktree are preserved verbatim.
- **Zero Execution / Zero Repository Access in This Turn:** Confirmed. Zero tools were invoked; zero commands were run; zero files were created, modified, copied, moved, or deleted; zero secrets were inspected or disclosed; zero Owner decisions were preselected.

---

# Deliverable 5 — Remaining Project Owner Decisions (All `PENDING`)

1. **Plan & Stage Authorizations (All `PENDING`):**
   - **Stage 1:** Explicit approval of `Plan 012 — Revision 3` (content approval only).
   - **Stage 1B:** Separate explicit authorization to write the approved plan file under `plans/` (if selected in `DEC-P12-07`).
   - **Stage 2:** Separate explicit authorization to execute read-only inspection, per-path `.gitignore` check, critical-document path verification, fail-closed security scan, and response-only Canonical Backup Manifest generation.
   - **Stage 3:** Separate explicit authorization to execute Tier 1 / Tier 2 backup, `git-branches.bundle` creation, quiescence verification, and isolated `#5A`/`#5B` restoration tests.
   - **Stage 5:** Separate explicit authorization for controlled literal-path staging and 5-group local commits (only after Stage 4 review).
   - **Stage 6:** Separate explicit authorization to configure `origin` remote.
   - **Stage 7:** Separate explicit authorization to push explicitly approved branch refspecs to GitHub.
2. **Design & Disposition Decisions (All `PENDING`, None Preselected):**
   - **`DEC-P12-01`:** Tier 1 local backup path, Tier 2 independent physical offline media confirmation, and **`YES`/`NO`** decision on `transcript_full.jsonl` archival *(recommended default: `NO`)*.
   - **`DEC-P12-02`:** Confirmation of Class I–IV eligibility rules, Sanitized-Template Exception, and fail-closed `NOT VERIFIED` escalation policy.
   - **`DEC-P12-03`:** Disposition of deleted tracked file `D frontend/.env.example`.
   - **`DEC-P12-04`:** Disposition of [plans/002-custom-sakuva-skills-architecture.md](file:///d:/Flutter/sakuva/plans/002-custom-sakuva-skills-architecture.md) and `batch-report.yaml`.
   - **`DEC-P12-05`:** Disposition of manual `.txt` drafts (`plans/# SAKUVA — PH-02H Cross-Stack Integ.txt` and `` plans/PH-02H-Closeout` Revision 8 — Presented Directly in Response.txt ``).
   - **`DEC-P12-06`:** GitHub remote URL, repository visibility, and exact branch list for Stage 7 push.
   - **`DEC-P12-07`:** Whether and where to persist approved Plan 012 under `plans/`.

---

**FINAL STATUS: `DRAFT — PENDING_OWNER_APPROVAL`**
