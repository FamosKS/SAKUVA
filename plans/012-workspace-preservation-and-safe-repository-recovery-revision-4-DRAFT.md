# SAKUVA — Plan 012 Revision 4: Workspace Preservation & Safe Repository Recovery

> **Document Status:** `PLAN 012 REVISION 4 — DRAFT / PENDING PROJECT OWNER APPROVAL`
> **Execution Authorization:** `NO OPERATIONAL EXECUTION AUTHORIZED`

---

## §0. Plan Metadata, Revision History, Scope & Synchronized Repository Baseline

### 0.1 Plan Metadata

| Field | Value |
|---|---|
| **Plan ID** | `Plan 012` |
| **Title** | Workspace Preservation & Safe Repository Recovery |
| **Revision** | `Revision 4 — DRAFT` |
| **Status** | `DRAFT / PENDING PROJECT OWNER APPROVAL` |
| **Authoritative Predecessor (Preserved Unchanged)** | `Plan 012 Revision 3 (DRAFT)` at `plans/012-workspace-preservation-draft.md` (earlier superseded drafts: `Revision 0`, `Revision 1`, `Revision 2`) |
| **Permanent Target Path (Owner-Confirmed for Stage 1B)** | `plans/012-workspace-preservation-and-safe-repository-recovery.md` *(Stage 1B file-write authorization: **NOT GRANTED**)* |
| **Implementation / Operational Authorization** | **NOT GRANTED** |
| **Governing Governance Baseline** | `AGENTS.md`, `plans/001-plan-approval-governance.md`, `plans/PH-02H-cross-stack-verification-and-closeout-execution-plan.md` (`PH-02H-Closeout` Revision 2 — untouched) |
| **Prepared Date** | `2026-11-26` |

### 0.2 Revision History

| Revision | Status | Material Changes |
|---|---|---|
| `Revision 0` | `UNAPPROVED_DRAFT` (Superseded) | Initial workspace preservation, backup verification, Git hygiene, controlled commit, and GitHub recovery plan based on `2026-11-26` read-only forensic discovery. |
| `Revision 1` | `UNAPPROVED_DRAFT` (Superseded) | Added reachable-object content scanning, qualified Git object-negotiation wording, Tier 1 vs. Tier 2 backup durability distinction, workspace quiescence check, bundle restore test, and literal-path staging manifest. |
| `Revision 2` | `UNAPPROVED_DRAFT` (Superseded) | Added explicit branch-ref bundle fetch procedure, SHA-256 quiescence verification, non-recursive `SHA256SUMS.txt` placement, working-tree reconciliation, and pre-copy fail-closed secret scanning. |
| `Revision 3` | `UNAPPROVED_DRAFT` (Superseded; preserved unchanged at `plans/012-workspace-preservation-draft.md`) | Integrated 7 Owner technical corrections plus Stage 2 read-only response-only boundary: guaranteed-empty temp repo + `git bundle list-heads` + explicit branch fetch + full ref/symbolic-ref enumeration; explicit scanner metadata, `10 MiB` size limit, `UTF-8`/`UTF-16` encoding policy, 4-category accounting, fail-closed `NOT VERIFIED`, and honest qualified `PASS`; single frozen `canonical-backup-manifest.json`; Group A/B/C critical document verification; per-path `.gitignore` check with exact `0`/`1`/`128` exit-code semantics and `.gitignore` immutability; transcript archival default `NO` + fail-closed conditional scan + encrypted offline storage recommendation; run-scoped temp-directory cleanup safety; Stage 2 response-only boundary. |
| `Revision 4` | `DRAFT / PENDING PROJECT OWNER APPROVAL` | Synchronized all confirmed Owner decisions (`DEC-P12-01`–`DEC-P12-07` and Blocker 2 permanent filename, conditional draft deletion, and dedicated Plan 012 commit); removed `master` from all authorized GitHub push targets (`feature/f1-03-database-foundation` sole intended push target); added dedicated **`Binary Asset Verification & Owner Authorization Policy`** (§4) for the 36 committed `.png`/`.ico` icon assets; updated reported repository baseline (`174` uncommitted entries, `52` agent-related refs, `40` gitignored ephemeral files under `Class IV — Excluded` with individual inventory and rationale requirements); added dedicated **`Public Repository Metadata Hygiene`** section (§7); tightened Stage 2 read-only prohibitions (10 explicit prohibitions) and complete per-stage Entry / Exit / Fail-Closed Failure Authorization Matrix (§10). Preserved all valid Revision 3 security controls without weakening. |

### 0.3 Evidentiary Distinction & Synchronized Repository Baseline

All entries below distinguish strictly between verified repository facts, previously observed time-specific baseline counts, confirmed Owner planning decisions, unverified assumptions, and pending authorizations. **Baseline counts are time-specific observations, NOT permanent invariants**, and MUST be re-verified via a fresh read-only check before any operational stage executes.

| Evidentiary Category | Item | Reported Value / State | Source & Observation Context |
|---|---|---|---|
| **Verified Repository Fact** | Canonical repository & active branch | `<LOCAL_WORKSPACE_ROOT>`, active branch `feature/f1-03-database-foundation` | Verified `2026-11-26` via read-only `git rev-parse --show-toplevel` and `git symbolic-ref HEAD`. |
| **Verified Repository Fact** | Local branch commit SHAs | `refs/heads/master`: `2aa090cf0d36a8566a6b6e0397e37b203af89437`; `refs/heads/feature/f1-03-database-foundation`: `72a85371776b2bd5aa55210ce303016f0c560772` | Verified `2026-11-26` via `git for-each-ref`; `244` committed tracked files at `HEAD` (`72a8537`). |
| **Verified Repository Fact** | Linked worktree | `sakuva-minimal-f1-02-execution-plan-we-acknowled` on `refs/heads/agents/sakuva-minimal-f1-02-execution-plan-we-acknowled` (`955607411ec4a31fb597903bea56cb2a1ad942e7`) | Verified `2026-11-26` via `git worktree list --porcelain`; strictly out of scope for pruning or modification. |
| **Verified Repository Fact** | Local remotes, tags, stashes | `0` remotes, `0` tags, `0` stashes | Verified `2026-11-26` via `git remote -v`, `git tag`, and `git stash list`. |
| **Previously Observed Baseline** | Uncommitted working-tree files / entries | **`174`** (`173` pre-draft baseline entries + `1` Owner-authorized local draft `plans/012-workspace-preservation-draft.md`; `173` physically existing + `1` deleted tracked file `D frontend/.env.example`) | Observed `2026-11-26` via `git status --porcelain -uall` prior to creating this Revision 4 draft file. Must be freshly re-verified before operational use. **Not permission to modify, stage, or clean any file.** |
| **Previously Observed Baseline** | Agent-related refs | **`52`** (`51` hidden `refs/agents/*` refs + `1` local worktree branch `refs/heads/agents/sakuva-minimal-f1-02-execution-plan-we-acknowled`; `0` overlap with commits reachable from `master` or `feature/f1-03-database-foundation`) | Observed `2026-11-26` via `git for-each-ref`. Must be freshly re-verified before operational use. **Not permission to delete, prune, or rewrite any ref.** |
| **Previously Observed Baseline** | Gitignored ephemeral files | **`40`** (IDE metadata, Flutter/Dart generated ephemeral files, TypeScript build cache, Gradle wrapper/local properties, Supabase CLI branch pointer, and local tool state under `.github/modernize/java-upgrade/*` and `.superpowers/sdd/*`) | Observed `2026-11-26` during Stage 2 read-only walk. Intended classification: **`Class IV — Excluded`**, subject to individual inventory, exclusion rationale, and verification that none are mandatory preservation targets (§1.3). |
| **Confirmed Owner Decision** | Tier 1 backup path & Transcript archival | Tier 1 local path: `D:\Backups\sakuva-p12\` (`<LOCAL_BACKUP_ROOT>`); Transcript archival: **`NO`** | Confirmed by Project Owner (`DEC-P12-01`, `2026-11-26`). Planning decision only; grants zero backup execution authority. |
| **Unverified Assumption / State** | Tier 2 separate physical media | **`UNKNOWN / NOT ESTABLISHED`** | Explicitly unverified (`DEC-P12-01`). Must NOT be marked configured, approved, or operational until physically verified and separately authorized. |
| **Owner-Confirmed / Unverified Remote State** | GitHub remote URL, visibility & intended push target | URL: `https://github.com/FamosKS/SAKUVA.git`; Visibility: **`Public`**; Sole intended push target: **`feature/f1-03-database-foundation`** (`master` excluded) | Owner-provided information (`DEC-P12-06`), **NOT independently verified** against remote GitHub state. Remote configuration (Stage 6) and push (Stage 7) require separate explicit authorizations. |
| **Pending Owner Authorization** | Plan 012 Revision 4 approval, newly introduced Revision 4 decisions, & all operational stages | Stage 1 approval, `DEC-P12-08`, `DEC-P12-09`, `DEC-P12-10`, and Stages `1B`, `2` (fresh re-verification & §4 binary verification), `3`, `4`, `4B`, `5`, `6`, `7` | **NOT GRANTED.** |

### 0.4 Preserved Scope Exclusions (Strict Prohibitions Under Plan 012)

- **NO** modification to `.gitignore` or any existing source, migration, contract, or documentation file inside the repository (except the separately gated `DEC-P12-03` restoration of `frontend/.env.example` from `HEAD` under Stage 4B, and permanent Plan 012 persistence under Stage 1B, each requiring separate explicit authorization).
- **NO** deletion, pruning, or history rewriting of `refs/agents/*` (`git filter-repo`, `git rebase`, `git gc --prune=now`, `git push --force`, `git push --all`, `git push --mirror`).
- **NO** linked worktree pruning (`git worktree remove` / `git worktree prune`).
- **NO** GitHub push of `master` (explicitly prohibited under §6).
- **NO** modification to `P11-O05`, `P11-O07`, or governing `plans/PH-02H-cross-stack-verification-and-closeout-execution-plan.md` (`PH-02H-Closeout` Revision 2).
- **NO** database migrations, schema changes, credential access, or runtime application changes.

---

## §1. Workspace Preservation

### 1.1 Four-Class File Classification Matrix & Fail-Closed Security Policy (`DEC-P12-02` Confirmed: `YES`)

Every physically existing path in the repository is classified once into `canonical-backup-manifest.json` (§1.2) using four mutually exclusive classes. **Files with uncertain classification are NEVER treated as safe by default (fail-closed).**

| Class | Category | Backup Eligibility | Policy & Examples |
|---|---|---|---|
| **Class I** | Committed tracked source, contracts, migrations, docs, plans, tests (`HEAD` + modified tracked files) | `ELIGIBLE` *(subject to honest `PASS` scan OR explicit §4 binary verification/authorization)* | All tracked non-sensitive repository files (excluding `D frontend/.env.example` until separately authorized Stage 4B restoration; committed copy preserved via local offline `git-branches.bundle` at `72a8537`). The `36` committed binary icon assets (`.png`/`.ico`) remain **`NOT VERIFIED`** until resolved under §4. |
| **Class II** | Uncommitted `PH-02` work (untracked source, migrations, tests, docs, plans, reports, Owner `.txt` drafts per `DEC-P12-05`, and Plan 012 draft/permanent files per `DEC-P12-07`) | `ELIGIBLE` *(subject to honest `PASS` scan)* | Physically existing untracked project files. Manual `.txt` drafts are **backup-only** (`DEC-P12-05`: Option A) and strictly excluded from Git commits. |
| **Class III** | Sensitive / secret-bearing / environment / credential / uncertain-classification files | `EXCLUDED` *(Default-Deny)* | **Default-deny:** `.env`, `.env.*`, `*.pem`, `*.key`, `*.p12`, `*.jks`, `*.keystore`, `supabase/.temp/**`, `frontend/.env.local`, `backend/.env`, `**/*secret*`, `**/*credential*`, `.git/refs/agents/**`, and any file with uncertain classification. **Sanitized-Template Exception (strictly gated):** A template (`*.env.example` / `*.env.sample`) is `ELIGIBLE` **only** if physically present on disk, explicitly listed by literal path in `canonical-backup-manifest.json`, and achieves an honest `PASS` (§1.2 / §3 `#4B`). |
| **Class IV** | Ephemeral caches, build artifacts, dependencies, virtualenvs, VCS internals, and verified gitignored ephemeral files | `EXCLUDED` *(with explicit inventory & rationale)* | `.git/**` (preserved separately as clean two-branch local offline `git-branches.bundle`), `node_modules/**`, `.next/**`, `.venv/**`, `__pycache__/**`, `.pytest_cache/**`, `.dart_tool/**`, `build/**`, `android/.gradle/**`, `.gradle/**`, `coverage/**`, plus the **`40` gitignored ephemeral files** governed by §1.3. |

### 1.2 Backup Durability Tiers, Canonical Backup Manifest, Pre-Copy Fail-Closed Scan, Quiescence Gate & Transcript Policy (`DEC-P12-01` Confirmed)

1. **Two-Tier Durability Model (Mandatory Distinction):**
   - **Tier 1 — Secondary Local Copy (Owner-Confirmed Path):** `D:\Backups\sakuva-p12\` (represented as `<LOCAL_BACKUP_ROOT>` in public-facing records; each authorized run writes into a unique timestamped directory `D:\Backups\sakuva-p12\run-<YYYYMMDD-HHMMSS>\`). Protects against accidental local Git/file errors only; **does NOT protect against single-disk failure, ransomware, or workstation loss**.
   - **Tier 2 — Independent Offline Backup (Separate Physical Media):** **`UNKNOWN / NOT ESTABLISHED`**.
     - Do **not** assume separate physical media is available.
     - Do **not** mark Tier 2 as configured, approved, or operational until availability of separate physical media is explicitly verified and separately authorized by the Project Owner.
   - All backup status reports MUST distinguish Tier 1 and Tier 2 explicitly.

2. **Single Frozen Canonical Backup Manifest (`canonical-backup-manifest.json`):**
   - Generated as a **draft in response output only** during Stage 2 read-only inspection, and frozen to `<LOCAL_BACKUP_ROOT>\run-<YYYYMMDD-HHMMSS>\canonical-backup-manifest.json` (strictly **outside** `sanitized-workspace/`) ONLY upon separate explicit Stage 3 backup authorization.
   - Every file entry MUST record **six mandatory fields**:
     1. `relative_path` — exact normalized repository-relative literal path,
     2. `classification` — `Class I`, `Class II`, `Class III`, or `Class IV`,
     3. `size_bytes` — exact byte length on disk,
     4. `sha256_pre` — pre-backup SHA-256 hex digest (`PRE_SHA256SUMS`),
     5. `backup_eligibility` — `ELIGIBLE` or `EXCLUDED`,
     6. `security_scan_status` — `PASS`, `FINDING`, `NOT VERIFIED`, `VERIFIED`, `SUSPICIOUS`, or `OWNER REVIEW REQUIRED`.
   - **Single-Source-of-Truth Rule:** This exact frozen `canonical-backup-manifest.json` MUST govern:
     - Stage 3 file copying,
     - Post-backup workspace quiescence verification (`POST_SHA256SUMS` vs. `sha256_pre` and `size_bytes`),
     - Non-recursive checksum verification (`<LOCAL_BACKUP_ROOT>\run-<YYYYMMDD-HHMMSS>\SHA256SUMS.txt`, stored outside `sanitized-workspace/`), and
     - Isolated workspace restoration verification (§2 `#5A`).
   - **Strict Prohibition:** Downstream stages MUST NOT independently recalculate file classifications or eligibility outside the canonical manifest process. Any discrepancy halts execution immediately for Project Owner review.

3. **Pre-Copy Fail-Closed Content Scan & Honest `PASS` Semantics:**
   - Every `ELIGIBLE` file MUST be scanned prior to Stage 3 copying under the §3 `#4B` scanner specification (`10 MiB` file-size limit, strict `UTF-8`/`UTF-16` decoding, `6` detection categories, `4`-category accounting: `total`, `successfully inspected`, `findings`, `uninspected`).
   - Any unsupported, skipped, unreadable, oversized, binary-unscannable, or errored file MUST be classified **`NOT VERIFIED`** and counted under `uninspected` (never silently skipped; never marked safe/`PASS`).
   - **Honest Qualified `PASS` Definition:** *Successful scanning within the explicitly declared scanner identity/version, `6` detection categories, `10 MiB` file/blob size ceiling, and `UTF-8`/`UTF-16` encoding scope, with `findings == 0` AND `uninspected == 0`.* Pattern-based scanning is **never** described as an absolute mathematical guarantee that no secrets exist.
   - **Fail-Closed Copy Gate:** Any `ELIGIBLE` file marked `FINDING`, `NOT VERIFIED`, `SUSPICIOUS`, or `OWNER REVIEW REQUIRED` (including the `36` committed binary icon assets governed by §4) **blocks Stage 3 copying** until resolved under §4 and explicit Project Owner authorization. Secret values and surrounding lines are never printed.

4. **Workspace Quiescence Gate (`PRE_SHA256SUMS` vs. `POST_SHA256SUMS`):**
   - The workspace MUST remain quiescent throughout Stage 3 (no IDE saves, background watchers, formatters, test runners, or Git mutations).
   - Immediately before copying (`PRE`), verify `HEAD` SHA, `git status --porcelain -uall`, `size_bytes`, and `sha256_pre` in `canonical-backup-manifest.json`.
   - Immediately after copying and bundle creation (`POST`), re-hash every `ELIGIBLE` workspace file (`POST_SHA256SUMS`) and re-check `HEAD` and `git status --porcelain -uall`.
   - **Zero-Drift Requirement:** `POST_SHA256SUMS` and `size_bytes` must match `sha256_pre` in `canonical-backup-manifest.json` 100% with zero added, deleted, or modified files. Any drift invalidates the run (`FAIL — NON-QUIESCENT`).

5. **Deterministic Tier 1 Backup Layout (`<LOCAL_BACKUP_ROOT>\run-<YYYYMMDD-HHMMSS>\`):**
   ```text
   <LOCAL_BACKUP_ROOT>\run-<YYYYMMDD-HHMMSS>\
     canonical-backup-manifest.json   # Frozen single source of truth (outside sanitized-workspace/)
     SHA256SUMS.txt                   # Checksums of all files in sanitized-workspace/ + git-branches.bundle (outside sanitized-workspace/)
     BACKUP_METADATA.json             # Timestamp, Tier 1 status, Tier 2 = UNKNOWN / NOT ESTABLISHED, HEAD SHA, scanner spec, 4-count accounting, quiescence result
     LOCAL_PATH_MAP.json              # Local-only restoration/audit record mapping §7 redaction placeholders to exact local paths (strictly outside repository; never committed)
     git-branches.bundle              # Local offline recovery bundle ONLY: refs/heads/master + refs/heads/feature/f1-03-database-foundation (zero refs/agents/*)
     sanitized-workspace\             # Exact literal copy of authorized ELIGIBLE files from canonical-backup-manifest.json (zero .git/, zero Class III/IV)
   ```
   - *Local-Only Bundle Clarification:* Creating `git-branches.bundle` with `git bundle create <backup-root>\git-branches.bundle refs/heads/master refs/heads/feature/f1-03-database-foundation` preserves both local branches strictly for **local offline disaster recovery only** and excludes all `refs/agents/*` and `refs/heads/agents/*`. It **does NOT authorize pushing `master` to GitHub** (§6 explicitly prohibits pushing `master`).

6. **Conversation Transcript Archival Policy (`DEC-P12-01` Confirmed: `NO`):**
   - Policy default is **`NO`**, and the Project Owner has confirmed **`NO`** (transcript archival is **NOT AUTHORIZED** and excluded from Plan 012 backup scope).
   - **Preserved Conditional Safeguards (retained without weakening if the Owner ever explicitly authorizes transcript archival in a future revision):** Any future explicitly authorized transcript archival would require: (a) an independent, non-printing, fail-closed scan under §3 `#4B` where any `FINDING` or `NOT VERIFIED` result (including exceeding the `10 MiB` limit) blocks archival; (b) encrypted, access-controlled offline storage on separate physical media outside `sanitized-workspace/`; and (c) zero disclosure of archived transcript contents in reports, logs, or plan files.

### 1.3 Explicit Inventory & Verification Policy for the 40 Gitignored Ephemeral Files (`Class IV — Excluded`)

During the `2026-11-26` read-only Stage 2 inspection, **`40` untracked gitignored files** were observed on disk outside tracked `Class I`, untracked `Class II`, and sensitive `Class III` paths. **Plan 012 does NOT assume that every gitignored file is disposable.**

- **Intended Classification:** `Class IV — Excluded` (excluded from `sanitized-workspace/` backup copy and excluded from Git commits).
- **Mandatory Verification Before Stage 3 Backup Acceptance:**
  1. **Individual Inventory & Evidence:** During fresh read-only inspection, enumerate every single gitignored untracked file individually with its repository-relative path, byte size, exact matching `.gitignore` rule (`git check-ignore -v`), and category.
  2. **Explicit Exclusion Rationale by Observed Group:**
     - **IDE configuration (`7` files):** `.idea/libraries/Dart_SDK.xml`, `.idea/libraries/KotlinJavaRuntime.xml`, `.idea/modules.xml`, `.idea/runConfigurations/main_dart.xml`, `.idea/workspace.xml`, `sakuva.iml`, `android/sakuva_android.iml` — machine-local IDE metadata, regenerable.
     - **Flutter / Dart / Platform generated ephemeral files (`23` files):** `.flutter-plugins-dependencies`, `android/app/src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java`, `android/gradle/wrapper/gradle-wrapper.jar`, `android/gradlew`, `android/gradlew.bat`, `android/local.properties`, `ios/Flutter/Generated.xcconfig`, `ios/Flutter/ephemeral/*` (`7` files), `ios/Flutter/flutter_export_environment.sh`, `ios/Runner/GeneratedPluginRegistrant.{h,m}`, `macos/Flutter/ephemeral/*` (`7` files), `windows/flutter/ephemeral/generated_config.cmake` — SDK/platform-generated ephemeral files, regenerable via `flutter pub get`.
     - **TypeScript compiler cache (`1` file):** `frontend/tsconfig.tsbuildinfo` — regenerable incremental build cache.
     - **Supabase local CLI state (`1` file):** `supabase/.branches/_current_branch` — ephemeral local branch pointer.
     - **Local agent / tool state requiring explicit Owner confirmation (`8` files — `DEC-P12-10`):** `.github/modernize/java-upgrade/.gitignore`, `.github/modernize/java-upgrade/hooks/scripts/recordToolUse.{ps1,sh}` (`3` files) and `.superpowers/sdd/.gitignore`, `.superpowers/sdd/006-f1-03-database-initialization-validation/{plan-path,progress.md}`, `.superpowers/sdd/007-f1-04-fastapi-vertical-slice/{plan-path,progress.md}` (`5` files). Before confirming `Class IV — Excluded`, explicitly verify that none of these files contain unique, unpreserved requirements or mandatory preservation targets.
  3. **Canonical Backup Manifest Integrity:** All `Class IV` directory roots and all `40` gitignored ephemeral files are accounted for explicitly as `Class IV` / `EXCLUDED` in manifest accounting so that `ELIGIBLE + EXCLUDED` covers 100% of workspace files without silent omissions.

---

## §2. Backup Integrity Verification

All five checks below MUST pass before Stage 3 is declared verified. Every check consumes the **single frozen `canonical-backup-manifest.json`** (§1.2) without independently reclassifying files.

1. **Check 1 — Count & Eligibility Accounting:**
   - Verify the exact file count inside `<backup-root>\sanitized-workspace\` equals the count of authorized `ELIGIBLE` entries in `canonical-backup-manifest.json`.
   - Verify `0` Class III files, `0` Class IV files, and `0` `.git/` artifacts exist under `sanitized-workspace\`.

2. **Check 2 — Exact Path-Set Equality:**
   - Compare the sorted relative path set of `sanitized-workspace\` against authorized `ELIGIBLE` `relative_path` entries in `canonical-backup-manifest.json`.
   - Require symmetric difference = `∅` (zero missing paths, zero extra paths).

3. **Check 3 — Non-Recursive Checksum & Quiescence Verification (`SHA256SUMS.txt`):**
   - `<backup-root>\SHA256SUMS.txt` resides strictly **outside** `sanitized-workspace/` (preventing self-referential hash recursion) and covers every file in `sanitized-workspace\` plus `git-branches.bundle`.
   - Recompute SHA-256 digests of every backed-up file and verify 100% match against both `SHA256SUMS.txt` and `sha256_pre` in `canonical-backup-manifest.json`.
   - Verify `POST_SHA256SUMS` of the source workspace matches `sha256_pre` 100% (confirming quiescence).

4. **Check 4 — Critical Document Exact-Path Existence Verification:**
   - Every critical document MUST be verified by exact literal relative path during fresh read-only inspection prior to backup, maintaining three strict groups:
   - **Group A — Confirmed Mandatory Files (`50` files observed present on disk `2026-11-26`):**
     - Governance (`2`): `AGENTS.md`, `.github/copilot-instructions.md`.
     - Authoritative Documentation (`10`): `docs/BRD.md`, `docs/PRD.md`, `docs/TDD.md`, `docs/ARCHITECTURE_TECH_STACK_SAKUVA_v1.2.md`, `docs/DEVELOPMENT_ROADMAP.md`, `docs/SAKUVA_Design_System_v1.0.md`, `docs/START_HERE_SAKUVA_v1.2.md`, `docs/AI_AGENT_OPERATIONS_v1.2.md`, `docs/AGENTS.md`, `docs/copilot-instructions.md`.
     - Execution Plans `001`–`011` (`12`): `plans/001-plan-approval-governance.md`, `plans/002-custom-sakuva-skills-architecture.md`, `plans/003-development-roadmap.md`, `plans/004-f1-02-core-data-contract.md`, `plans/005-f1-03-database-foundation.md`, `plans/005-f1-03-database-foundation-revision-3.md`, `plans/006-f1-03-database-initialization-validation.md`, `plans/007-f1-04-fastapi-vertical-slice.md`, `plans/008-f1-05-nextjs-web-foundation.md`, `plans/009-f1-06-flutter-foundation.md`, `plans/010-ph01-stabilization-verification-checkpoint.md`, `plans/011-ph02-core-financial-management.md`.
     - Plan 012 Predecessor (`1`, preserved untouched until 4 conditional deletion criteria pass after Stage 1B): `plans/012-workspace-preservation-draft.md` (plus this Revision 4 draft once persisted, and later permanent `plans/012-workspace-preservation-and-safe-repository-recovery.md` once Stage 1B is authorized).
     - `PH-02G` Plans & Reports (`11`): `plans/PH-02G-stage-2B-execution-plan-revision-1.md` through `revision-4.md` (`4`), `plans/PH-02G-stage-2B-1-budget-dialog-lifecycle-remediation-micro-plan.md`, `plans/PH-02G-stage-2B-1-budget-verification-closeout-report.md`, `plans/PH-02G-stage-2B-2-daily-tracking-execution-plan.md`, `plans/PH-02G-stage-2B-2-daily-tracking-verification-closeout-report.md`, `plans/PH-02G-stage-2B-3-settings-execution-plan.md`, `plans/PH-02G-stage-2B-3-settings-verification-closeout-report.md`, `plans/PH-02G-stage-2B-4-router-integration-execution-plan.md`.
     - `PH-02H` Markdown Artifacts (`3`): `plans/PH-02H-cross-stack-verification-and-closeout-execution-plan.md` (Rev 2 — Governing), `plans/PH-02H-cross-stack-verification-and-closeout-execution-plan-revision-3-DRAFT.md`, `plans/PH-02H-cross-stack-verification-and-closeout-report.md` (Rev 1).
     - Owner Manual `.txt` Drafts (`2`, backup-only per `DEC-P12-05`): `plans/# SAKUVA — PH-02H Cross-Stack Integ.txt` and `` plans/PH-02H-Closeout` Revision 8 — Presented Directly in Response.txt ``.
     - Critical Technical Anchors (`9`): `contracts/openapi.json`, `supabase/migrations/202611230001_enforce_financial_period_non_overlap.sql`, `supabase/migrations/202611230003_refine_daily_tracking_triggers.sql`, `supabase/migrations/202611230004_seed_default_system_categories.sql`, `supabase/tests/ph02_migrations_test.sql`, `backend/tests/integration/test_ph02_core_journey.py`, `lib/app/router.dart`, `test/app/router_test.dart`, `test/app/stage2b_router_test.dart`.
   - **Group B — Unverified Candidates (Re-verify Exact Literal Path Before Backup):**
     - `contracts/fixtures/f1-02-core.json`, `supabase/config.toml`, `supabase/seed.sql`, `PH-01` migrations (`supabase/migrations/202611190001_create_sakuva_core_schema.sql` through `202611190006_restrict_tracking_function_privileges.sql`), `.gitignore`, `frontend/.gitignore`, `batch-report.yaml` *(observed present `2026-11-26`; `backend/.gitignore` and `supabase/.gitignore` observed absent)*.
   - **Group C — Known Absent / Intentionally Uncreated Files:**
     - `frontend/.env.example` (deleted `D` in working tree until separately authorized Stage 4B restoration), `plans/PH-02G-stage-2B-4-router-integration-verification-closeout-report.md`, `PH-02H` Report Rev 2, `Plan 011` Rev 3 amendment, and permanent `plans/012-workspace-preservation-and-safe-repository-recovery.md` (not created; Stage 1B `NOT AUTHORIZED`).
   - **Strict Fail-Closed Rule:** Do **NOT** create replacement documents or infer alternate filenames to conceal missing mandatory files. If **any** Confirmed Mandatory File is missing, **stop immediately and request explicit Owner review**.

5. **Check 5 — Isolated Restoration Tests (`#5A` Workspace & `#5B` Git Bundle) + Safe Verified Cleanup:**
   - Generate a unique run ID `<run-id>` (e.g., `p12-<YYYYMMDD-HHMMSS>-<8-hex>`) and create two isolated, guaranteed-empty temporary directories beneath `<LOCAL_TEMP_ROOT>` (`%TEMP%`):
     - Workspace restore test root: `%TEMP%\sakuva-workspace-restore-test-<run-id>`
     - Bundle restore test root: `%TEMP%\sakuva-bundle-restore-test-<run-id>`
   - Verify both paths **did not previously exist**, are **not symlinks, junctions, or reparse points**, and write a run-scoped ownership marker file recording `<run-id>`, timestamp, and exact canonical path.
   - **`#5A` — Isolated Sanitized-Workspace Restoration Test (5-Point Verification):**
     1. Copy `<backup-root>\sanitized-workspace\` into `%TEMP%\sakuva-workspace-restore-test-<run-id>\workspace\`.
     2. Verify exact file count equals the authorized `ELIGIBLE` count in `canonical-backup-manifest.json`.
     3. Verify exact path-set equality (`symmetric difference == ∅`).
     4. Verify SHA-256 checksums of 100% of restored files match `canonical-backup-manifest.json` (`sha256_pre`) and `SHA256SUMS.txt`.
     5. Verify every Group A Confirmed Mandatory File (and verified Group B file) exists at its exact literal relative path, with `0` Class III/IV or `.git/` artifacts.
   - **`#5B` — Isolated Git Bundle Restoration Test (Empty Temp Repo + Pre-Fetch `list-heads` + Explicit Fetch + Complete Ref Enumeration):**
     1. **Pre-fetch bundle verification:**
        - Run `git bundle verify <backup-root>\git-branches.bundle` (exit `0`, zero missing prerequisites).
        - Run `git bundle list-heads <backup-root>\git-branches.bundle` and confirm the bundle advertises **exclusively** the two local recovery refs with exact source SHAs:
          - `2aa090cf0d36a8566a6b6e0397e37b203af89437 refs/heads/master`
          - `72a85371776b2bd5aa55210ce303016f0c560772 refs/heads/feature/f1-03-database-foundation`
          - Zero `refs/agents/*`, zero `refs/heads/agents/*`, zero tags, zero unexpected refs.
     2. **Guaranteed-empty newly initialized temporary repository (cannot pass via pre-existing refs/objects):**
        - Verify `%TEMP%\sakuva-bundle-restore-test-<run-id>\repo\` does not exist, create it, confirm emptiness, and run `git init`.
        - Confirm `git show-ref` inside the new repo returns empty output (exit `1`, `0` pre-existing refs) and `.git/objects/` contains `0` pre-existing objects.
     3. **Explicit fetch of authorized local recovery refs into `refs/heads/`:**
        - Do **not** rely on `git clone`. Execute:
          `git -C "%TEMP%\sakuva-bundle-restore-test-<run-id>\repo" fetch "<backup-root>\git-branches.bundle" refs/heads/master:refs/heads/master refs/heads/feature/f1-03-database-foundation:refs/heads/feature/f1-03-database-foundation`
     4. **Complete post-restoration ref & symbolic-ref enumeration:**
        - Run `git show-ref`, `git for-each-ref --format="%(refname) %(objectname) %(symref)"`, and `git symbolic-ref HEAD` (plus inspect `.git/HEAD` and `.git/refs/`).
        - Verify ALL pass conditions:
          - **Exactly `2`** branch refs exist under `refs/heads/` (`refs/heads/master` and `refs/heads/feature/f1-03-database-foundation`) matching source SHAs bit-for-bit,
          - **`0`** `refs/agents/*` and **`0`** `refs/heads/agents/*` refs exist,
          - **`0`** unexpected refs (no tags, no `refs/remotes/*`, no unexpected symbolic refs),
          - `git fsck --full --strict` exits `0`.
   - **Safe Verified Cleanup of Temporary Restore Directories:**
     - Before deleting either temporary restore directory, verify ALL three conditions per directory:
       1. Resolved canonical path matches the exact creation-time path directly beneath `%TEMP%`,
       2. Run-scoped ownership marker file exists inside that directory and matches `<run-id>`,
       3. Directory is NOT a symlink, junction, or reparse point.
     - Delete **only** those exact two verified directories.
     - **Strict Prohibition:** NEVER use wildcard patterns (`%TEMP%\sakuva-*`), parent-directory sweeps, or unverified path variables.
     - **Fail-Safe:** If path identity, ownership marker, or symlink/junction safety is uncertain, **leave the directories untouched and report exact paths and condition to the Project Owner**.

---

## §3. Git Repository Hygiene & Fail-Closed Security Audit (Stage 2 — Strictly Read-Only)

> **Stage 2 Output & Zero-Write Boundary (Strictly Enforced — Do Not Expand Permissions):**
> Stage 2 is strictly **read-only**. Its permitted output is limited strictly to **information returned in the execution response**.
>
> Stage 2 is **explicitly prohibited** from:
> 1. Creating or modifying any file;
> 2. Creating manifest files or scan reports on disk;
> 3. Writing temporary reports into the workspace;
> 4. Persisting generated artifacts anywhere on disk;
> 5. Modifying Git metadata;
> 6. Modifying `.gitignore`;
> 7. Creating backup directories;
> 8. Performing Git commits;
> 9. Performing Git pushes;
> 10. Deleting temporary files or directories.
>
> Any future stage requiring artifact persistence MUST have its own separately defined authorization boundary.

1. **Check 1 — Individual-Path `.gitignore` Verification (Exact Exit-Code Semantics; Zero `.gitignore` Edits):**
   - Discover all physically existing sensitive/environment paths (e.g., `frontend/.env.local`, `supabase/.temp/**`, `backend/.env.example`, any `.env*`, key, or secret files) and evaluate **each path individually**:
     `git check-ignore -v -- "<single-existing-literal-path>"`
   - **Mandatory Exit-Code Interpretation:**
     - **`0`:** Path **is ignored** by Git — record exact matching rule (`<source>:<line>:<pattern>`).
     - **`1`:** Path **is NOT ignored** — hygiene finding (NOT a tool/system crash; evaluate whether intentionally tracked sanitized template or unignored secret and report to Owner).
     - **`128`** (or any other non-0/non-1 code): **Fatal Git error** — halt and diagnose.
   - **Strict Prohibition:** **NEVER modify `.gitignore`** or any repository file under Plan 012.

2. **Check 2 — Fresh Working-Tree Literal-Path Inventory:**
   - Re-run `git status --porcelain -uall` fresh before any operational stage (previously observed: `174` entries prior to this Revision 4 draft) and reconcile 100% of entries with `0` unclassified paths.

3. **Check 3 — Non-Printing Fail-Closed Check of `HEAD:frontend/.env.example` (`DEC-P12-03`):**
   - Scan Git blob `HEAD:frontend/.env.example` directly via the §3 `#4B` fail-closed scanner without printing content or restoring the file on disk. Must achieve honest `PASS` before Stage 4B restoration is requested. *(Observed `PASS`, `155` B during `2026-11-26` Stage 2 inspection; post-restore disk verification still mandatory in Stage 4B.)*

4. **Check 4 — Reachable Git Object & Working-Tree Security Audit (`#4A` Paths + `#4B` Content Scan):**
   - **`#4A` Reachable Path Audit:** Verify `git rev-list --objects refs/heads/master refs/heads/feature/f1-03-database-foundation` contains zero `supabase/.temp/*`, zero `.env`/`.env.local`, zero private key filenames, and zero overlap with `refs/agents/*` commits.
   - **`#4B` Mandatory Scanner Specification & Four-Category Accounting:**
     - **Scanner Metadata (recorded verbatim at execution):** Exact scanner identity/name, scanner version, runtime version (`Python`), Git version, and deterministic ruleset version.
     - **Supported Detection Categories (`6`):**
       1. `JWT_TOKEN` (`eyJ...` three-segment JWT structures),
       2. `SUPABASE_SECRET_KEY` (`sb_secret_...`, non-placeholder `SUPABASE_SERVICE_ROLE_KEY` assignments),
       3. `DB_CREDENTIAL_URI_OR_PASSWORD` (`postgres(ql)?://user:pass@...`),
       4. `PRIVATE_KEY_HEADER` (`-----BEGIN ... PRIVATE KEY-----`),
       5. `API_TOKEN_OR_PAT` (`ghp_`, `github_pat_`, `AIza`, `sk-`, `AKIA`),
       6. `EXPLICIT_SECRET_ASSIGNMENT` (`JWT_SECRET`, `API_KEY`, `SECRET_KEY`, `ACCESS_TOKEN`, `REFRESH_TOKEN`, `PRIVATE_KEY`, `SUPABASE_SECRET_KEY`, `DB_PASSWORD`, `POSTGRES_PASSWORD`).
     - **Maximum File/Blob Size Limit:** **`10 MiB` (`10,485,760` bytes)** per file/blob. Any item exceeding `10 MiB` is NOT silently skipped — it is counted under `uninspected` and forces **`NOT VERIFIED`**.
     - **Encoding & Binary Handling Policy:** Strict **`UTF-8` and `UTF-16` (with BOM)** text decoding only. **No unsupported claims that uninspected binary files are safe.** Any NUL-byte/binary, compressed, unreadable, or undecodable file/blob is counted under `uninspected` and forces **`NOT VERIFIED`** (fail-closed).
     - **Four-Category Accounting (Mandatory for Every Scope):**
       - `total objects/files`
       - `successfully inspected`
       - `findings`
       - `uninspected objects/files`
       Invariant: `successfully inspected + uninspected objects/files == total objects/files`, with every uninspected item listed by path/blob SHA and reason.
     - **Honest Qualified `PASS` Semantics:** `PASS` means successful scanning within declared scanner identity/version, `6` detection categories, `10 MiB` ceiling, and `UTF-8`/`UTF-16` scope with **`findings == 0` AND `uninspected == 0`**. Pattern-based scanning is **never** an absolute guarantee that no secrets exist.
     - **Non-Disclosure:** Never print secret values or surrounding lines.

5. **Check 5 — Agent Refs Preservation & Isolation Check:** Confirm all agent-related refs (`51` `refs/agents/*` + `1` `refs/heads/agents/sakuva-minimal-f1-02-execution-plan-we-acknowled` = `52` observed `2026-11-26`) remain untouched and excluded from reachable history.

6. **Check 6 — Branch & Linked Worktree Integrity Check:** Confirm `master`, `feature/f1-03-database-foundation`, and the linked worktree remain intact and unmodified.

---

## §4. Binary Asset Verification & Owner Authorization Policy

During the `2026-11-26` Stage 2 read-only scan, **`36` committed `Class I` binary icon assets** (`.png` / `.ico`, backed by `32` unique reachable Git blobs in `HEAD` `72a8537`) were classified **`NOT VERIFIED`** (`BINARY_UNSCANNABLE`) because the text scanner cannot inspect binary payloads. **Verification of these 36 assets has NOT yet been performed.** This policy resolves the blocker strictly fail-closed without automatically allowing or excluding any file.

### A. Exact Asset Inventory

An authorized read-only binary verification step MUST produce an individual 7-field inventory record for **each of the `36` assets**:

1. **Repository-relative path** (exact literal path),
2. **File extension and detected format** (from magic-byte inspection, never filename extension alone),
3. **File size** (exact byte count on disk),
4. **SHA-256 checksum** (computed directly from workspace bytes),
5. **Git blob identity** (full 40-character Git blob SHA at `HEAD` `72a8537` and byte-equality confirmation),
6. **Verification status** (`VERIFIED`, `NOT VERIFIED`, `SUSPICIOUS`, or `OWNER REVIEW REQUIRED`),
7. **Verification evidence** (magic-byte result, structural parse/CRC result, trusted local decode result, trailing-byte check, metadata/text-chunk scan result, Git-blob match, and commit provenance).

*Enumerated list of the `36` previously observed `Class I` binary paths (all currently `NOT VERIFIED`; SHA-256 checksums, detected formats, and verification evidence are NOT fabricated here and MUST be generated during authorized verification):*

- **Android (`5`):** `android/app/src/main/res/mipmap-hdpi/ic_launcher.png`, `android/app/src/main/res/mipmap-mdpi/ic_launcher.png`, `android/app/src/main/res/mipmap-xhdpi/ic_launcher.png`, `android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png`, `android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png`
- **iOS (`18`):** `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png`, `Icon-App-20x20@1x.png`, `Icon-App-20x20@2x.png`, `Icon-App-20x20@3x.png`, `Icon-App-29x29@1x.png`, `Icon-App-29x29@2x.png`, `Icon-App-29x29@3x.png`, `Icon-App-40x40@1x.png`, `Icon-App-40x40@2x.png`, `Icon-App-40x40@3x.png`, `Icon-App-60x60@2x.png`, `Icon-App-60x60@3x.png`, `Icon-App-76x76@1x.png`, `Icon-App-76x76@2x.png`, `Icon-App-83.5x83.5@2x.png`, `ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage.png`, `LaunchImage@2x.png`, `LaunchImage@3x.png`
- **macOS (`7`):** `macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_16.png`, `app_icon_32.png`, `app_icon_64.png`, `app_icon_128.png`, `app_icon_256.png`, `app_icon_512.png`, `app_icon_1024.png`
- **Web (`5`):** `web/favicon.png`, `web/icons/Icon-192.png`, `web/icons/Icon-512.png`, `web/icons/Icon-maskable-192.png`, `web/icons/Icon-maskable-512.png`
- **Windows (`1`):** `windows/runner/resources/app_icon.ico`

### B. Verification Methodology

When explicitly authorized (`DEC-P12-08`), execute a conservative, strictly read-only verification workflow per asset (recording tool/parser identity and exact version):

1. **File Signature & Format Validation:** Check exact leading magic bytes (`89 50 4E 47 0D 0A 1A 0A` for PNG; `00 00 01 00` for ICO) and confirm agreement with declared format.
2. **Structural Integrity Checks:** Parse PNG chunk structure (`IHDR`, `IDAT`, `IEND`, verifying CRC32 checksums per chunk) or ICO header/directory entries and byte ranges; verify **zero trailing bytes** after PNG `IEND` or ICO declared payload end.
3. **Trusted Local Image Decoding:** Decode each image through a trusted local parser (if available; if unavailable, record `DECODE_UNAVAILABLE` and keep the asset **`NOT VERIFIED`** — never bypass or invent decode results).
4. **Metadata & Text-Chunk Inspection:** Extract ancillary text/metadata chunks (`tEXt`, `zTXt`, `iTXt`, `eXIf`, ICO headers) and run the §3 `#4B` fail-closed non-printing patterns across extracted text.
5. **Unexpected Embedded Payload Detection (Where Technically Feasible):** Scan outside decoded pixel structures for unexpected archive/executable/text signatures (e.g., ZIP `PK\x03\x04`, ELF/PE headers, PEM blocks, script markers) and trailing-byte anomalies.
6. **Git Blob Byte Comparison:** Compare workspace bytes directly against `git show HEAD:<path>` to verify exact identity with committed Git history (`72a8537`).
7. **Provenance Verification:** Inspect `git log --follow --format="%H %ai %s" -- <path>` to confirm commit provenance (e.g., unchanged since initial scaffold `9556074`).

> **Mandatory Disclaimers:**
> - **Image decoding, structural parsing, and metadata inspection do NOT prove the absence of all malicious content.**
> - **A file MUST NEVER be claimed safe merely because its extension is `.png` or `.ico`.**

### C. Classification

| Status | Exact Required Evidence |
|---|---|
| **`VERIFIED`** | All checks in Subsection B executed cleanly with recorded evidence: valid magic signature; valid structural/CRC parse; `0` trailing bytes after EOF/`IEND`; successful trusted local decode; `0` findings in extracted metadata/text chunks; `0` detected embedded payload anomalies; exact byte match to `HEAD` Git blob; and verified commit provenance. *(Qualified within declared checks — not an absolute malware-free proof.)* |
| **`NOT VERIFIED`** | Default fail-closed state whenever verification has not been run, a required local parser/check is unavailable, or any check is incomplete. |
| **`SUSPICIOUS`** | Any signature mismatch, structural/CRC corruption, trailing bytes, unexpected embedded payload/signature, metadata text-chunk secret finding, or Git-blob byte mismatch. |
| **`OWNER REVIEW REQUIRED`** | Mandatory escalation state for any asset remaining `NOT VERIFIED` or flagged `SUSPICIOUS`. |

### D. Owner Authorization

- If conservative verification cannot establish sufficient confidence for any asset, that asset MUST remain **`NOT VERIFIED`** or **`OWNER REVIEW REQUIRED`**.
- An allowlist exception may ONLY be granted via a **separate, explicit Project Owner decision** (`DEC-P12-BIN-xx`).
- Every individual allowlist entry MUST bind strictly to ALL five fields:
  1. **Exact repository-relative path**,
  2. **Exact SHA-256 checksum**,
  3. **Exact file / Git blob identity**,
  4. **Explicitly defined authorization scope** (e.g., Stage 3 Tier 1 backup inclusion and/or Stage 7 GitHub push), and
  5. **Authorization date and Owner decision reference**.
- **Strict Prohibitions:** **NO extension-based exception** (`*.png`, `*.ico`), **NO directory-based exception** (`ios/**`), and **NO blanket 36-file exception** is permitted.

### E. Fail-Closed Behavior

If **any** of the `36` assets remains `NOT VERIFIED`, `SUSPICIOUS`, or `OWNER REVIEW REQUIRED` without an individual Owner-bound exception:
1. Do **NOT** silently classify it as safe or `PASS`;
2. Do **NOT** silently omit it from `canonical-backup-manifest.json`;
3. Do **NOT** modify, replace, or delete it;
4. Do **NOT** proceed to any dependent operational stage requiring its verification (Stage 3 backup copy or Stage 7 GitHub push);
5. **Stop immediately and request explicit Project Owner review.**

---

## §5. Controlled Commit Strategy (Stage 5 — Only After Verified Backup, Stage 4 Review & Separate Authorizations)

### 5.1 Synchronized Commit Grouping & Working-Tree Reconciliation

*(Based on the `174`-entry `2026-11-26` observation prior to this Revision 4 draft file; exact live count MUST be freshly re-verified before Stage 5.)*

| Commit / Disposition | Observed Entries | Confirmed Owner Decision & Exact Scope |
|---|---:|---|
| **Commit 1** — Contracts & Supabase Migrations | `5` | `contracts/openapi.json`, `supabase/migrations/202611230001_enforce_financial_period_non_overlap.sql`, `202611230003_refine_daily_tracking_triggers.sql`, `202611230004_seed_default_system_categories.sql`, `supabase/tests/ph02_migrations_test.sql` |
| **Commit 2** — Backend Domain & Tests | `63` | `backend/` literal paths only (zero Class III/IV files) |
| **Commit 3** — Frontend Web App | `46` | `frontend/` physically existing literal paths only (excludes gitignored `frontend/.env.local`) |
| **Stage 4B Restore (`DEC-P12-03`: Option B)** | `1` *(clears to `0` after restore)* | `D frontend/.env.example`: restore from `HEAD` (`72a8537`) ONLY under separate Stage 4B restoration authorization; post-restore non-printing scan on disk MUST achieve honest `PASS` before acceptance (no deletion committed in Commit 3). |
| **Commit 4** — Flutter Client & Tests | `37` | `pubspec.yaml`, `pubspec.lock`, `lib/` (`23`), `test/` (`12`) |
| **Commit 5** — Docs, `PH-02G` & `PH-02H` Governance Plans | `17` | `docs/DEVELOPMENT_ROADMAP.md`, `docs/SAKUVA_Design_System_v1.0.md`, `plans/011-ph02-core-financial-management.md`, `11` literal `plans/PH-02G-*.md`, `3` literal `plans/PH-02H-*.md` |
| **Commit 6 (`DEC-P12-04`: Option B — Separate Commit)** | `2` | `plans/002-custom-sakuva-skills-architecture.md` and `batch-report.yaml` — kept outside Commit 5; contents, classification, and §7 Public-repo metadata verified before staging/committing |
| **Commit 7 — Separate Dedicated Plan 012 Commit (`DEC-P12-07`: YES / Separate Dedicated Commit)** | `1` *(permanent file)* | Permanent approved `plans/012-workspace-preservation-and-safe-repository-recovery.md` ONLY (created under separate Stage 1B write authorization after Stage 1 approval). Temporary draft `plans/012-workspace-preservation-draft.md` (and any superseded Revision 4 draft) is NEVER committed; `plans/012-workspace-preservation-draft.md` may be deleted ONLY after all 4 Owner deletion conditions are verified. |
| **Backup-Only / Excluded from Git (`DEC-P12-05`: Option A)** | `2` | `plans/# SAKUVA — PH-02H Cross-Stack Integ.txt` and `` plans/PH-02H-Closeout` Revision 8 — Presented Directly in Response.txt `` — preserved in Stage 3 backup only; **NEVER staged or committed** |
| **OBSERVED PRE-REV-4 TOTAL** | **`174`** | Exact match (`173` physically existing + `1` deleted `D frontend/.env.example`) |

### 5.2 Anti-Wildcard Staging & Per-Commit Gates

- **Literal-Path Staging Only:** Stage files strictly by explicit literal path (`git add -- <literal-path>...` or verified `--pathspec-from-file`). **NEVER** execute `git add .`, `git add -A`, `git add -u`, or wildcard globs.
- **Per-Commit Pre-Commit Verification:** Before every `git commit`:
  1. Run `git diff --cached --name-status` and verify 100% exact match to the approved commit group (`0` extra, `0` missing, `0` Class III/IV files, `0` `.txt` drafts).
  2. Run §3 `#4B` fail-closed security scan on every staged blob confirming honest `PASS` (`findings == 0`, `uninspected == 0`).
  3. Confirm §7 **Public Repository Metadata Hygiene** Owner sign-off (`DEC-P12-09`) for every public-facing file in the commit.
  4. Record resulting commit SHA and parent SHA.

---

## §6. GitHub Synchronization Security (Stages 6 & 7 — Sole Intended Push Target: `feature/f1-03-database-foundation`)

### 6.1 Owner-Confirmed Remote Information (`DEC-P12-06` — NOT Independently Verified)

- **GitHub Repository URL:** `https://github.com/FamosKS/SAKUVA.git` *(Owner-provided; not independently verified until authorized Stage 6)*
- **Repository Visibility:** **`Public`** *(Owner-provided; not independently verified)*
- **Sole Intended Push Target Branch:** **`feature/f1-03-database-foundation`**
- **Prohibited Push Target:** **`master` MUST NOT be pushed to GitHub under Plan 012.**

### 6.2 Stage 6 — Remote Configuration Only (Separate Explicit Authorization Required)

1. Configure `origin` via `git remote add origin https://github.com/FamosKS/SAKUVA.git`.
2. Inspect `git remote -v` and run read-only `git ls-remote origin` to independently verify remote connectivity and existing remote refs.
3. **Zero push operations occur in Stage 6.**

### 6.3 Stage 7 — Explicit Single-Branch Push Only (Separate Explicit Authorization Required)

1. **Mandatory Pre-Push Verification Gates (ALL MUST PASS):**
   - **Exact source and destination ref verification:** Verify `git rev-parse refs/heads/feature/f1-03-database-foundation` matches exact expected post-Stage-5 commit SHA, and confirm destination ref is strictly `refs/heads/feature/f1-03-database-foundation`.
   - **Reachability isolation check:** Verify `git rev-list --objects refs/heads/feature/f1-03-database-foundation` contains **`0`** `refs/agents/*` objects and **`0`** Class III sensitive paths.
   - **Pre-push reachable-blob security gate:** Run §3 `#4B` fail-closed scan across all blobs reachable from `refs/heads/feature/f1-03-database-foundation`: require `findings == 0` and every binary asset resolved under §4 (`VERIFIED` or individual SHA-256-bound Owner exception).
   - **Public-repository metadata gate:** Confirm §7 Public Repository Metadata Hygiene review and Owner sign-off (`DEC-P12-09`) are complete.
2. **Sole Authorized Push Command (Explicit, Fully Qualified Refspec):**
   ```bash
   git push origin refs/heads/feature/f1-03-database-foundation:refs/heads/feature/f1-03-database-foundation
   ```
3. **Absolute Push Prohibitions:**
   - **NEVER** push `master` (`refs/heads/master`).
   - **NEVER** run `git push --all`, `git push --mirror`, `git push --tags`, `git push --force`, bare `git push origin`, wildcard refspecs (`refs/heads/*`), or any `refs/agents/*` / `refs/heads/agents/*` refspec.
4. **Qualified Object-Negotiation Security Statement:**
   - An explicit single-branch refspec push transmits only commits, trees, and blobs reachable from `refs/heads/feature/f1-03-database-foundation` under normal Git pack negotiation; protection against publishing unreachable `refs/agents/*` objects relies on verified non-reachability (`git rev-list`) and exact refspecs rather than an unqualified protocol-level guarantee.
5. **Mandatory Post-Push Verification:**
   - Run `git ls-remote origin` and verify **exclusively** `refs/heads/feature/f1-03-database-foundation` with exact expected commit SHA, **`0`** `master` push from Plan 012, and **`0`** `refs/agents/*` refs.

---

## §7. Public Repository Metadata Hygiene

Because the Project Owner confirmed `https://github.com/FamosKS/SAKUVA.git` has **`Public`** visibility, every committed file pushed in Stage 7 will be publicly visible. This section defines a deterministic, non-destructive hygiene policy. **No automatic redaction or file modification is performed during this documentation-only revision task.**

1. **Potentially Sensitive Local Metadata Categories Identified:**
   - Absolute Windows user profile paths (`C:\Users\<username>\...`),
   - Local workspace root paths (`D:\Flutter\sakuva`, linked worktree paths),
   - User-specific directory names and local backup/temp paths,
   - Machine-specific identifiers and hostnames,
   - Internal temporary-directory locations and local conversation transcript paths,
   - Other unnecessary personal or operational metadata whose publication necessity is uncertain (including Supabase project reference hostnames in config/tests/docs/reports such as `batch-report.yaml`).

2. **Deterministic Redaction Convention (For Permanent Public-Facing Documents When Authorized):**

   | Sensitive Local Metadata Type | Deterministic Public Placeholder |
   |---|---|
   | Local repository workspace root | `<LOCAL_WORKSPACE_ROOT>` |
   | Local Tier 1 backup root | `<LOCAL_BACKUP_ROOT>` |
   | Local temporary / restore directory root | `<LOCAL_TEMP_ROOT>` |
   | Local OS user profile path | `<LOCAL_USER_PROFILE>` |
   | Machine / host identifier | `<LOCAL_MACHINE_ID>` |

3. **Preservation of Repository-Relative Paths & Technical Evidence:**
   - Preserve all repository-relative paths (e.g., `plans/011-ph02-core-financial-management.md`, `backend/app/core/config.py`), commit SHAs, byte sizes, SHA-256 checksums, exit codes, and verification evidence verbatim.
   - Do **NOT** publish sensitive local user paths or local transcript paths in permanent repository documents (including the permanent `plans/012-workspace-preservation-and-safe-repository-recovery.md` when Stage 1B is authorized).
   - Do **NOT** silently remove information required for local restoration or local audit.

4. **Separate Local-Only Restoration & Audit Record:**
   - Whenever exact original local paths must be retained for local restoration or auditability, store them exclusively in a **separate local-only file outside the Git repository**: `<LOCAL_BACKUP_ROOT>\run-<YYYYMMDD-HHMMSS>\LOCAL_PATH_MAP.json`, protected with local OS user-only access restrictions. Never store or commit `LOCAL_PATH_MAP.json` inside the repository.

5. **Dedicated Pre-Commit & Pre-Push Public-Document Review (`DEC-P12-09`):**
   - Conduct a dedicated read-only review of all proposed public-facing documents prior to Stage 5 commits and Stage 7 Public push.
   - *Previously observed `2026-11-26` Stage 2 metadata occurrences requiring explicit Owner review (`DEC-P12-09`):*
     - Absolute Windows user profile paths: `2` files (`plans/010-ph01-stabilization-verification-checkpoint.md` [already committed at `HEAD` `72a8537`], `plans/012-workspace-preservation-draft.md` [temporary draft — never committed]).
     - Local workspace paths: `19` files (`plans/010`, `plans/011`, `plans/012-workspace-preservation-draft.md`, `11` `PH-02G`, `3` `PH-02H` `.md`, and `2` backup-only `.txt` drafts).
     - Supabase project reference hostname (`zustwhsvmpxkqkzwmhva.supabase.co` / `zustwhsvmpxkqkzwmhva`): `17` files + `batch-report.yaml` (backend/frontend config & tests already committed at `HEAD` `72a8537`, `docs/DEVELOPMENT_ROADMAP.md`, `plans/007`, `010`, `011`, `PH-02H` Rev 3 draft, `batch-report.yaml`, and `2` backup-only `.txt` drafts).
   - Any metadata whose sensitivity or publication necessity is uncertain MUST receive explicit Project Owner disposition (accept as-is for Public repository, apply separately authorized redaction, or change repository visibility to Private prior to Stage 7).

6. **Non-Invasive Sanitization Guarantee:**
   - Do **NOT** perform automatic redaction or modify existing repository files during this documentation-only task.
   - Any future authorized sanitization process MUST NOT modify `.gitignore`, source files, Git history, or verified backup artifacts, and requires separate explicit file-modification authorization.

---

## §8. Recovery and Rollback Procedures

1. **Failed or Non-Quiescent Backup (Stage 3):** Mark `<LOCAL_BACKUP_ROOT>\run-<timestamp>\` as `INVALID_INCOMPLETE`; do NOT modify the workspace or proceed to commits; diagnose drift and obtain confirmation before running a fresh backup to a new timestamped directory.
2. **Security Scan `FINDING`, `NOT VERIFIED`, or Binary Asset `SUSPICIOUS` / `OWNER REVIEW REQUIRED`:** Halt immediately at the active gate; report literal path/blob SHA, rule category/reason, and 4-category accounting without printing secret values; escalate to the Project Owner.
3. **Missing Confirmed Mandatory Critical Document:** Halt immediately; report exact missing literal path; never create replacement documents or infer alternate filenames.
4. **Failed `DEC-P12-03` Restoration Verification (Stage 4B):** Do not accept restoration if post-restore non-printing disk scan fails or returns `NOT VERIFIED`; stop and report to the Project Owner.
5. **Stage 5 Commit Rollback (Pre-Push Only):** Never execute destructive resets (`git reset --hard`, `git checkout --`, `git clean -fd`) autonomously; preserve state, report commit SHAs and `git status`, and await explicit Owner authorization.
6. **Post-Push Public-Repository Incident (Stage 7):** Stop immediately, alert the Project Owner to rotate/revoke any exposed credentials and perform repository-level containment under separate authorization.
7. **Uncertain Temporary Restore Directory Safety (§2 `#5`):** Do not execute deletion; leave temporary directories untouched and report exact paths and condition to the Project Owner.

---

## §9. Complete Owner Decision Register

### 9.1 Confirmed Owner Planning Decisions (Zero Obsolete `PENDING` — Do NOT Grant Execution Authorization)

| Decision ID | Original Revision 3 Scope | Confirmed Owner Decision | Status & Mandatory Distinctions |
|---|---|---|---|
| **`DEC-P12-01`** | Backup destination paths (Tier 1 & Tier 2) and transcript archival | **Tier 1 backup path:** `D:\Backups\sakuva-p12\`; **Tier 2:** `UNKNOWN / NOT ESTABLISHED`; **Transcript archival:** **`NO`** | **CONFIRMED (Decision Only)** — Tier 1 path is Owner-confirmed; Tier 2 is NOT configured/verified/approved; `transcript_full.jsonl` is NOT authorized and excluded. |
| **`DEC-P12-02`** | Class I–IV file classification rules & fail-closed security policy | **`YES`** | **CONFIRMED (Decision Only)** — Uncertain files never treated as safe. Newly introduced §4 binary verification/allowlist policy requires additional Owner confirmation under `DEC-P12-08`. |
| **`DEC-P12-03`** | Disposition of deleted tracked file `D frontend/.env.example` | **`B`** *(Option B — Restore from `HEAD`)* | **CONFIRMED (Decision Only)** — Clean-template verification required before acceptance; restoration write requires separate Stage 4B authorization. |
| **`DEC-P12-04`** | Disposition of `plans/002-custom-sakuva-skills-architecture.md` & `batch-report.yaml` | **`B`** *(Option B — Separate Commit: Commit 6)* | **CONFIRMED (Decision Only)** — Kept outside Commit 5; contents, classification, and §7 Public-repo metadata verified before staging/committing. |
| **`DEC-P12-05`** | Disposition of manual `.txt` drafts (`2` files) | **`A`** *(Option A — Backup Only)* | **CONFIRMED (Decision Only)** — Preserved in authorized backup archive only; strictly excluded from Git commits. |
| **`DEC-P12-06`** | GitHub remote URL, repository visibility, and intended push branch | **GitHub remote:** `https://github.com/FamosKS/SAKUVA.git`; **Repository visibility:** `Public`; **Sole intended push target:** `feature/f1-03-database-foundation` (**`master` prohibited**) | **CONFIRMED (Decision Only — Unverified Remote State)** — URL and Public visibility are Owner-provided, not independently verified. Stage 6 remote config and Stage 7 push require separate authorizations. Public visibility triggers `DEC-P12-09`. |
| **`DEC-P12-07`** | Permanent Plan 012 storage under `plans/` | **`YES`** + Blocker 2 specifics: permanent filename `plans/012-workspace-preservation-and-safe-repository-recovery.md`; conditional deletion of `plans/012-workspace-preservation-draft.md` only after all 4 conditions pass; **separate dedicated commit** (Commit 7) | **CONFIRMED (Decision Only)** — Stage 1B file-write authorization remains **`NOT AUTHORIZED`** until Revision 4 is explicitly approved. |

### 9.2 Unresolved / Newly Introduced Decisions Requiring Explicit Project Owner Confirmation

| Decision ID | Decision Required | Status |
|---|---|---|
| **`DEC-P12-08`** | Authorize read-only conservative binary verification (§4) of the `36` committed `.png`/`.ico` icon assets, and subsequently issue individual SHA-256-bound Owner decisions (`DEC-P12-BIN-xx`) if any asset remains `NOT VERIFIED` or `OWNER REVIEW REQUIRED`. | **`UNRESOLVED — OWNER DECISION REQUIRED`** |
| **`DEC-P12-09`** | Confirm §7 Public Repository Metadata Hygiene disposition for observed non-secret local/operational metadata (`WINDOWS_USER_PATH` in `plans/010`, `LOCAL_WORKSPACE_PATH` in `19` plan/report files, `SUPABASE_PROJECT_HOST` in `17` files + `batch-report.yaml`) and confirm placeholder redaction in permanent Plan 012 prior to Stage 1B creation. | **`UNRESOLVED — OWNER DECISION REQUIRED`** |
| **`DEC-P12-10`** | Confirm that none of the `40` gitignored ephemeral files — specifically `.github/modernize/java-upgrade/*` (`3` files) and `.superpowers/sdd/*` (`5` files) — are mandatory preservation targets, confirming `Class IV — Excluded` (§1.3). | **`UNRESOLVED — OWNER DECISION REQUIRED`** |

---

## §10. Explicit Owner Authorization Gates & Stage Entry/Exit/Failure Matrix

### 10.1 Absolute Non-Inference Rule

No operational authorization may EVER be inferred from:
- Approval of a previous revision (`Revision 0`–`3` or `PH-02H` plans),
- Approval of individual Owner planning decisions (`DEC-P12-01`–`DEC-P12-07`),
- Completion of a previous stage,
- Coding agent recommendations,
- Successful documentation or technical validation results, or
- A stated intention to proceed.

### 10.2 Complete Stage Authorization Matrix

| Stage | Activity | Authorization Requirement | Entry Conditions | Exit Conditions | Fail-Closed Failure Behavior | Current Status |
|---|---|---|---|---|---|---|
| **Stage 1** | Plan review and approval | **Explicit Owner approval of Plan 012 Revision 4** | Complete Revision 4 Markdown document + documentation validation presented | Owner explicitly approves exact Plan ID `Plan 012` and `Revision 4` | Remain `DRAFT / PENDING PROJECT OWNER APPROVAL`; zero execution | **`PENDING`** |
| **Stage 1B** | Create permanent `plans/012-workspace-preservation-and-safe-repository-recovery.md` & conditionally delete `plans/012-workspace-preservation-draft.md` | **Separate explicit Stage 1B file-write authorization** (plus verification of all 4 conditional draft-deletion criteria) | Stage 1 approved; §7 metadata redaction confirmed (`DEC-P12-09`) | Permanent file created, verified complete & readable against approved Rev 4, zero unique draft info lost; draft deleted only after all 4 conditions verified | Do not write or delete any file; leave Revision 3 draft untouched; stop and report | **`NOT AUTHORIZED`** |
| **Stage 2** | Read-only inspection (fresh baseline verification, `.gitignore` per-path check, Group A/B/C verification, fail-closed scans, §4 binary verification when separately authorized, & response-only manifest draft) | **Separate explicit authorization** | Repository accessible read-only; zero write permissions granted | Response-only report delivered with 4-category accounting, zero file/Git/backup writes (`git status` unchanged, `staged == 0`), and manifest draft | Flag unresolved findings/assets as `NOT VERIFIED` / `SUSPICIOUS` / `BLOCKED`; zero artifacts persisted | **`INITIAL RUN COMPLETED (2026-11-26); FRESH RE-VERIFY & §4 BINARY VERIFY NOT AUTHORIZED`** |
| **Stage 3** | Backup and restoration testing (Tier 1 backup at `D:\Backups\sakuva-p12\run-<timestamp>\`, local `git-branches.bundle`, quiescence, `#5A`/`#5B` isolated restore tests, & verified temp cleanup) | **Separate explicit authorization** | Stage 1 approved; fresh Stage 2 clean; all 36 binary assets resolved under §4 (`VERIFIED` or individual SHA-256 Owner exception); `DEC-P12-10` confirmed; workspace quiescent | Tier 1 backup + `canonical-backup-manifest.json` + non-recursive `SHA256SUMS.txt` verified 100%; `PRE == POST`; `#5A` & `#5B` restore passed; verified temp cleanup done; Tier 2 honestly reported `UNKNOWN / NOT ESTABLISHED` | Mark run `INVALID_INCOMPLETE`; leave uncertain temp dirs untouched; zero repo writes; stop and escalate | **`NOT AUTHORIZED`** |
| **Stage 4** | Backup evidence review | **Explicit Owner review and acceptance** | Stage 3 verification & restoration report delivered | Owner explicitly accepts Stage 3 evidence and records `DEC-P12-09` Public-repo metadata sign-off | Hold all repository/Git mutations; stop and await Owner direction | **`PENDING`** |
| **Stage 4B** | Execute `DEC-P12-03` restoration of `frontend/.env.example` from `HEAD` (`72a8537`) & post-restore fail-closed scan | **Separate explicit file-restoration authorization** | Stage 3 backup accepted (Stage 4); `HEAD:frontend/.env.example` verified `PASS` | `frontend/.env.example` restored from `HEAD`, post-restore disk scan achieves honest `PASS`, `git status` confirms clean match to `HEAD` | Do not accept restoration; preserve state; stop and report non-printing scan result | **`NOT AUTHORIZED`** |
| **Stage 5** | Local Git commits (literal-path staging & Commits `1`–`7` on `feature/f1-03-database-foundation`) | **Separate explicit authorization** | Stage 4 & Stage 4B accepted; Stage 1B completed; `DEC-P12-09` sign-off recorded | Commits `1`–`7` created via literal paths only (`0` wildcards, `0` `.txt` drafts committed, per-commit staged scan `PASS`, SHAs logged) | Halt before committing on any mismatch or non-`PASS` scan; zero autonomous destructive resets | **`NOT AUTHORIZED`** |
| **Stage 6** | GitHub remote configuration (`origin` → `https://github.com/FamosKS/SAKUVA.git` + read-only `git ls-remote origin`) | **Separate explicit authorization** | Stage 5 completed cleanly | `origin` configured; `git remote -v` and `git ls-remote origin` independently verify remote state; zero pushes performed | Stop on unexpected remote state/error; do not alter remote further or push | **`NOT AUTHORIZED`** |
| **Stage 7** | GitHub push (sole explicit refspec `refs/heads/feature/f1-03-database-foundation:refs/heads/feature/f1-03-database-foundation`; **never `master`**) | **Separate explicit authorization** | Stage 6 verified; exact source/dest ref check passed; pre-push reachable-blob scan `PASS` with all 36 binary assets resolved under §4; `0` `refs/agents/*` reachability; `DEC-P12-09` sign-off | Single-branch push exits `0`; post-push `git ls-remote origin` confirms ONLY `refs/heads/feature/f1-03-database-foundation` with exact SHA and `0` `refs/agents/*` | Block push on any non-`PASS`/unresolved asset/ref mismatch; on post-push anomaly, stop immediately and alert Owner | **`NOT AUTHORIZED`** |

---

## §11. Acceptance Criteria, Requirement Mapping, Validation & Unresolved Blockers

### 11.1 Acceptance Criteria

- **`AC-P12-1` (Verified Tier 1 Preservation):** Single frozen `canonical-backup-manifest.json` (outside `sanitized-workspace/`) governs copying, quiescence (`PRE == POST`), non-recursive `SHA256SUMS.txt`, `#5A` workspace restore, and `#5B` guaranteed-empty-repo explicit-fetch bundle restore with complete ref/symbolic-ref enumeration; `transcript_full.jsonl` excluded (`NO`); Tier 2 honestly reported as `UNKNOWN / NOT ESTABLISHED`; safe verified temp-dir cleanup.
- **`AC-P12-2` (Read-Only Stage 2 Audit):** Strictly read-only, response-only output (all 10 prohibitions respected); individual-path `.gitignore` check (`0`/`1`/`128` semantics, zero `.gitignore` edits); 4-category accounting with honest qualified `PASS` semantics and `10 MiB` / `UTF-8`/`UTF-16` coverage.
- **`AC-P12-3` (Binary Asset Governance):** All `36` committed `.png`/`.ico` assets inventoried individually (7 fields) and resolved under §4 (`VERIFIED` or individual SHA-256-bound Owner exception; zero blanket/extension/directory allowlists; fail-closed otherwise).
- **`AC-P12-4` (Controlled Local Commits & Restoration):** `frontend/.env.example` cleanly restored under Stage 4B and verified `PASS`; Commits `1`–`7` staged strictly by literal path (zero wildcards, zero `.txt` drafts committed); `40` gitignored ephemeral files documented with rationale under `Class IV — Excluded`.
- **`AC-P12-5` (Public-Repo Hygiene & Safe Single-Branch Push):** §7 Public Repository Metadata Hygiene review signed off (`DEC-P12-09`); Stage 6 remote independently verified; Stage 7 pushes **exclusively** `refs/heads/feature/f1-03-database-foundation` (never `master`, never `refs/agents/*`), confirmed via post-push `git ls-remote origin`.
- **`AC-P12-6` (Baseline & Governance Preservation):** All `52` local agent-related refs (`51` `refs/agents/*` + `1` worktree branch), linked worktree, `P11-O05`, `P11-O07`, `PH-02H-Closeout` Revision 2, and `plans/012-workspace-preservation-draft.md` (until all 4 conditional deletion conditions pass after Stage 1B) remain untouched.

### 11.2 Eight-Requirement Traceability Mapping

| Revision 4 Requirement | Summary | Plan 012 Revision 4 Section(s) |
|---|---|---|
| **§3.1** | Preserve all valid Revision 3 security controls without weakening | `§1.1`, `§1.2`, `§2`, `§3`, `§5`, `§6`, `§8`, `§10` |
| **§3.2** | Synchronize Owner Decision Register (`DEC-P12-01`–`DEC-P12-07` & Blocker 2 decisions; zero obsolete `PENDING`) | `§0.3`, `§1.1`, `§1.2`, `§5.1`, `§6.1`, `§9` |
| **§3.3** | Correct Git push refspecs (`feature/f1-03-database-foundation` sole target; remove `master`) | `§0.4`, `§1.2 #5` (local bundle clarification), `§6`, `§10` Stage 7 |
| **§3.4** | Dedicated `Binary Asset Verification & Owner Authorization Policy` for 36 `.png`/`.ico` assets (A–E) | `§4` (Subsections A–E), `§1.1`, `§1.2 #3`, `§6.3`, `§10` |
| **§3.5** | Update repository baseline (`174` uncommitted, `52` agent refs, `40` gitignored ephemeral files as `Class IV — Excluded`) | `§0.3`, `§1.1`, `§1.3`, `§3 #2/#5`, `§5.1` |
| **§3.6** | Dedicated `Public Repository Metadata Hygiene` section (10 requirements + placeholders + `LOCAL_PATH_MAP.json`) | `§7`, `§1.2 #5`, `§5.2`, `§6.3`, `§10` |
| **§3.7** | Preserve Stage 2 strictly read-only, response-only output boundary (10 explicit prohibitions) | `§3` (Stage 2 Boundary Banner), `§10` Stage 2 |
| **§3.8** | Explicit Owner Authorization Gates (Stages `1`–`7` + `1B`/`4B`, non-inference rule, entry/exit/failure) | `§10` |

### 11.3 Documentation Validation Summary

- **`DOCUMENTATION VALIDATION: PASS`** — Verified internal consistency of Owner decisions, sole `feature/f1-03-database-foundation` push target (`master` absent from push instructions), zero automatic binary allowlists, updated reported baseline counts (`174` / `52` / `40`) with Class IV evidence rules, Public-repo metadata hygiene policy, Stage 2 read-only boundary, full stage authorization gates, preservation of all Revision 3 security controls, and zero fabricated operational verification evidence.
- **`OPERATIONAL VALIDATION: NOT PERFORMED`**
- **`EXECUTION AUTHORIZATION: NOT GRANTED`**

> *Disclaimer:* `DOCUMENTATION VALIDATION: PASS` verifies document integrity only. It does NOT imply that the repository is safe, that backups are complete, that the 36 binary assets are verified, or that any operational stage is authorized.

### 11.4 Unresolved Blockers Requiring Explicit Project Owner Decisions

1. **Blocker 1 — Plan 012 Revision 4 Approval (Stage 1):** Explicit Owner approval of this Revision 4 document as the governing baseline.
2. **Blocker 2 — Binary Asset Verification & Disposition (`DEC-P12-08` / §4):** Explicit Owner authorization to execute conservative read-only binary verification of the `36` committed `.png`/`.ico` assets, followed by individual SHA-256-bound Owner decisions for any asset remaining `NOT VERIFIED` / `OWNER REVIEW REQUIRED`.
3. **Blocker 3 — Public Repository Metadata Hygiene Sign-Off (`DEC-P12-09` / §7):** Explicit Owner disposition for observed non-secret operational metadata (`WINDOWS_USER_PATH` in `plans/010`, `LOCAL_WORKSPACE_PATH` in `19` plan/report files, `SUPABASE_PROJECT_HOST` in `17` files + `batch-report.yaml`) and confirmation of redaction in the permanent Stage 1B Plan 012 file.
4. **Blocker 4 — Class IV Local Tool-State Confirmation (`DEC-P12-10` / §1.3):** Explicit Owner confirmation that none of the `40` gitignored ephemeral files (specifically `.github/modernize/java-upgrade/*` and `.superpowers/sdd/*`) contain mandatory preservation targets.
5. **Blocker 5 — Tier 2 Independent Physical Media Status (`DEC-P12-01`):** Tier 2 remains `UNKNOWN / NOT ESTABLISHED`; Owner confirmation is required on whether Stage 3 proceeds with Tier 1 local backup only (`D:\Backups\sakuva-p12\`) or waits until separate physical media is established.
6. **Blocker 6 — Separate Explicit Operational Authorizations (`Stages 1B, 2 [fresh], 3, 4, 4B, 5, 6, 7`):** Every operational stage remains **`NOT AUTHORIZED`** and requires separate explicit authorization per §10.

### 11.5 Approval Record

```yaml
plan_id: Plan 012
revision: Revision 4 — DRAFT
status: DRAFT / PENDING PROJECT OWNER APPROVAL
predecessor_preserved: plans/012-workspace-preservation-draft.md
permanent_target_path: plans/012-workspace-preservation-and-safe-repository-recovery.md
owner_approval_decision: PENDING
approval_timestamp: null
approval_evidence: null
operational_authorizations_granted: []
documentation_validation: PASS
operational_validation: NOT PERFORMED
execution_authorization: NOT GRANTED
```

---

`PLAN 012 REVISION 4 — DRAFT / PENDING PROJECT OWNER APPROVAL`

`NO OPERATIONAL EXECUTION AUTHORIZED`
