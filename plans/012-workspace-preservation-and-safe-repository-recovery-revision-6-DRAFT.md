# SAKUVA — Plan 012 Revision 6: Workspace Preservation & Safe Repository Recovery

> **Document Status:** `PLAN 012 REVISION 6 — RENEWED LAYER 1 APPROVED`
> **Execution Authorization:** `NO OPERATIONAL EXECUTION AUTHORIZED`
> **Task Scope:** `DOCUMENTATION PREPARATION ONLY`

---

## §0. Plan Metadata, Revision History, Scope & Synchronized Baseline

### 0.1 Plan Metadata

| Field | Value |
|---|---|
| **Plan ID** | `Plan 012` |
| **Title** | Workspace Preservation & Safe Repository Recovery |
| **Revision** | `Revision 6 — DRAFT` |
| **Status** | `PLAN 012 REVISION 6 — RENEWED LAYER 1 APPROVED` |
| **Primary Source of Truth (Preserved Unchanged)** | `Plan 012 Revision 5 (DRAFT)` at `plans/012-workspace-preservation-and-safe-repository-recovery-revision-5-DRAFT.md` |
| **Earlier Preserved / Superseded Drafts** | `Revision 4` (`plans/012-workspace-preservation-and-safe-repository-recovery-revision-4-DRAFT.md`, preserved unchanged); `Revision 3` (`plans/012-workspace-preservation-draft.md`, preserved unchanged); `Revision 0`, `Revision 1`, `Revision 2` (response-only unapproved drafts) |
| **Permanent Target Path (Owner-Confirmed for Stage 1B-1)** | `plans/012-workspace-preservation-and-safe-repository-recovery.md` *(Stage 1B-1 file-write authorization: **NOT GRANTED**)* |
| **Layer 1 Document Approval** | **RENEWED LAYER 1 APPROVAL GRANTED** *(`2026-11-26T17:40:59+07:00`, Project Owner — Layer 1 only; zero operational execution authority; historical pre-amendment Layer 1 approval preserved in `§13.5`)* |
| **Operational Execution Authorization (Layer 2)** | **NOT GRANTED** |
| **Governing Governance Baseline** | `AGENTS.md`, `plans/001-plan-approval-governance.md`, `plans/PH-02H-cross-stack-verification-and-closeout-execution-plan.md` (`PH-02H-Closeout` Revision 2 — untouched) |
| **Prepared Date** | `2026-11-26` |

### 0.2 Revision History

| Revision | Status | Material Changes |
|---|---|---|
| `Revision 0` | `UNAPPROVED_DRAFT` (Superseded) | Initial workspace preservation, backup verification, Git hygiene, controlled commit, and GitHub recovery plan based on `2026-11-26` read-only forensic discovery. |
| `Revision 1` | `UNAPPROVED_DRAFT` (Superseded) | Added reachable-object content scanning, qualified Git object-negotiation wording, Tier 1 vs. Tier 2 backup durability distinction, workspace quiescence check, bundle restore test, and literal-path staging manifest. |
| `Revision 2` | `UNAPPROVED_DRAFT` (Superseded) | Added explicit branch-ref bundle fetch procedure, SHA-256 quiescence verification, non-recursive `SHA256SUMS.txt` placement, working-tree reconciliation, and pre-copy fail-closed secret scanning. |
| `Revision 3` | `UNAPPROVED_DRAFT` (Superseded; preserved unchanged at `plans/012-workspace-preservation-draft.md`) | Integrated 7 technical corrections plus Stage 2 read-only response-only output boundary: `git bundle list-heads` pre-check, empty isolated temp repo, explicit branch fetch, complete ref/symbolic-ref enumeration, `10 MiB` scanner limit, `UTF-8`/`UTF-16` policies, 4-category accounting, fail-closed `NOT VERIFIED`, honest `PASS` semantics, single frozen `canonical-backup-manifest.json`, Group A/B/C critical document verification, per-path `.gitignore` check (`0`/`1`/`128`, no `.gitignore` edits), transcript default `NO` + conditional fail-closed/encrypted offline safeguards, and run-scoped non-symlink temp-dir cleanup safety. |
| `Revision 4` | `UNAPPROVED_DRAFT` (Superseded; preserved unchanged at `plans/012-workspace-preservation-and-safe-repository-recovery-revision-4-DRAFT.md`) | Synchronized Owner decisions `DEC-P12-01`–`DEC-P12-07` and Blocker 2 permanent filename / conditional draft deletion / dedicated Plan 012 commit; removed `master` from authorized GitHub push targets (`feature/f1-03-database-foundation` sole target); introduced binary asset verification policy, updated baseline counts (`174` / `52` / `40`), Public Repository Metadata Hygiene section, and expanded Stage 2 prohibitions and authorization matrix. |
| `Revision 5` | `UNAPPROVED_DRAFT` (Superseded; preserved unchanged at `plans/012-workspace-preservation-and-safe-repository-recovery-revision-5-DRAFT.md`) | Added dedicated `frontend/.env.example` Restoration Policy (`§5`), 13-field binary inventory & stage-specific fail-closed dependencies (`§4`), Two-Phase 12-field Class IV inventory & Owner acceptance (`§1.3`), standardized `<LOCAL_MACHINE_IDENTIFIER>` & `LOCAL_PATH_MAP.json` governance (`§8`), Three-Layer Authorization & Evidence Acceptance Framework (`§10`), and Stage Dependency & Deadlock Analysis (`§11`). |
| `Revision 6` | `RENEWED LAYER 1 APPROVED` | Surgical corrective revision resolving all 8 Targeted Owner Review findings plus 3 Owner clarifications: (1) added `LOCAL_PATH_MAP.json` retention, 5-condition disposal, exclusion from `git-branches.bundle` & shared/public archives, and explicit non-implicit creation authorization (`§8.B`, `§1.2 #5`, `§11.4`); (2) removed literal local-path examples in `§8.C` and mandated `<LOCAL_BACKUP_ROOT>` redaction in permanent Stage 1B-1 Plan 012 (`§8.A`, `§8.C`, `§11.4`); (3) eliminated parallel `Stage 1B` / `Stage 4B` fork in favor of strict sequential order (`Stage 4` → `Stage 4B` → `DEC-P12-09` → `Stage 1B-1` → `Stage 1B-2` → deterministic **Pre-Stage-5 Working-Tree Revalidation Gate** → `Stage 5`) verifying exact path sets & per-path statuses beyond porcelain count (`§11.2`, `§11.4`, `§5.D`); (4) split `Stage 1B` into independently authorized/accepted `Stage 1B-1` (permanent file creation) and `Stage 1B-2` (conditional draft deletion) (`§11.4`, `§6.1`, `§9`); (5) added `Layer / Gate Type` column, historical `Stage 1B` chronological warning, and strictly conditional `Stage 3B` (never auto-authorized/auto-required; Tier 1 never satisfies Tier 2) (`§1.2 #1`, `§11.2`, `§11.4`); (6) added explicit point-in-time evidence qualification in `§3`; (7) mandated verbatim Step 3 parser identity/decode and Step 5 embedded-content recording in `§4.A`; (8) harmonized Stage 2 entry conditions across `§11.2` and `§11.4`. **Post-Approval Reconciliation (`2026-11-26`):** Incorporated Owner Policy Decisions A & B (all sensitive Class III path-only exclusion; no filesystem metadata/`stat()`), three-way logical manifest separation (`Class I`/`II` hashed `ELIGIBLE` entries, `Class IV` `§1.3.D` hashed exclusions, sensitive `Class III` path-only exclusions), mandatory Pre-Stage-3 formal manifest schema/validator approval gate (all 5 deferred elements unfinalized), synchronization of `DEC-P12-08` (`YES`) and `DEC-P12-09` (`YES_NO_MAP`), and cross-section reconciliation (`C-1`–`C-3`, `A-1`–`A-6`). Preserves all valid Revision 3–5 security controls and confirmed Owner decisions without weakening. |

### 0.3 Evidentiary Distinction & Synchronized Repository Baseline

All items below distinguish verified repository facts, time-specific previously observed baseline counts, confirmed Owner planning decisions, unverified states, and pending authorizations. **Baseline counts are time-specific observations, NOT permanent invariants**, and MUST be freshly re-verified during authorized Stage 2 read-only inspection prior to any operational use.

| Evidentiary Category | Item | Reported Value / State | Source & Observation Context |
|---|---|---|---|
| **Verified Repository Fact** | Canonical workspace & active branch | `<LOCAL_WORKSPACE_ROOT>`, branch `feature/f1-03-database-foundation` | Verified `2026-11-26` via read-only `git rev-parse --show-toplevel` and `git symbolic-ref HEAD`. |
| **Verified Repository Fact** | Local branch commit SHAs | `refs/heads/master`: `2aa090cf0d36a8566a6b6e0397e37b203af89437`; `refs/heads/feature/f1-03-database-foundation`: `72a85371776b2bd5aa55210ce303016f0c560772` | Verified `2026-11-26` via `git for-each-ref`; `244` committed tracked files at `HEAD` (`72a8537`). |
| **Verified Repository Fact** | Linked worktree | `sakuva-minimal-f1-02-execution-plan-we-acknowled` on `refs/heads/agents/sakuva-minimal-f1-02-execution-plan-we-acknowled` (`955607411ec4a31fb597903bea56cb2a1ad942e7`) | Verified `2026-11-26` via `git worktree list --porcelain`; out of scope for pruning or modification. |
| **Verified Repository Fact** | Local remotes, tags, stashes | `0` remotes, `0` tags, `0` stashes | Verified `2026-11-26` via `git remote -v`, `git tag`, `git stash list`. |
| **Previously Observed Baseline (`2026-11-26`)** | Uncommitted working-tree entries | **`174`** as reported on November 26, 2026 (`173` pre-draft entries + `1` local Revision 3 draft `plans/012-workspace-preservation-draft.md`; subsequently incremented by Revision 4, Revision 5, and Revision 6 draft `.md` files) | Observed via `git status --porcelain -uall` (`2026-11-26`). Time-specific observation; must be freshly re-verified in authorized Stage 2. **Not permission to modify, stage, or clean any file.** |
| **Previously Observed Baseline (`2026-11-26`)** | Agent-related refs | **`52`** as reported on November 26, 2026 (`51` hidden `refs/agents/*` + `1` local worktree branch `refs/heads/agents/sakuva-minimal-f1-02-execution-plan-we-acknowled`; `0` overlap with commits reachable from `master` or `feature/f1-03-database-foundation`) | Observed via `git for-each-ref` (`2026-11-26`). Time-specific observation. **Not permission to delete, prune, or rewrite any ref.** |
| **Previously Observed Baseline (`2026-11-26`)** | Gitignored ephemeral files | **`40`**, proposed **`Class IV — Excluded`** | Observed `2026-11-26` during Stage 2 read-only walk. Subject to Two-Phase 12-field inventory and Owner acceptance (§1.3). **Not assumed disposable.** |
| **Confirmed Owner Decision** | Tier 1 backup path & Transcript archival | Tier 1 local path: `D:\Backups\sakuva-p12\` *(redacted to `<LOCAL_BACKUP_ROOT>` in permanent Stage 1B-1 public-facing file per `§8.A`)*; Transcript archival: **`NO`** | Confirmed by Project Owner (`DEC-P12-01`, `2026-11-26`). Planning decision only; not execution authorization. |
| **Unverified State** | Tier 2 separate physical media | **`Unknown / Not Established`** | Explicitly unverified (`DEC-P12-01`). Must NOT be treated as configured, approved, or operational until verified and separately authorized. |
| **Owner-Confirmed / Unverified Remote State** | GitHub remote, visibility & intended push target | Remote: `https://github.com/FamosKS/SAKUVA.git`; Visibility: **`Public`**; Sole intended push target: **`feature/f1-03-database-foundation`**; `master` push: **Not authorized** | Owner-provided (`DEC-P12-06`), **NOT independently verified** against GitHub. Stage 6 remote config and Stage 7 push require separate Layer 2 authorizations. |
| **Confirmed Owner Decision** | `frontend/.env.example` intended outcome | Intended restoration from `HEAD`, subject to separate Stage 4B authorization (`DEC-P12-03`: Option B) | Planning intent only; Stage 4B execution is **NOT AUTHORIZED**. |

### 0.4 Preserved Scope Exclusions (Strict Prohibitions Under Plan 012)

- **NO** modification to `.gitignore` or any existing source, migration, contract, or documentation file inside the repository (except separately authorized Stage 4B restoration of `frontend/.env.example`, separately authorized Stage 1B-1 permanent Plan 012 file creation, and separately authorized Stage 1B-2 conditional draft deletion).
- **NO** deletion, pruning, or history rewriting of `refs/agents/*` (`git filter-repo`, `git rebase`, `git gc --prune=now`, `git push --force`, `git push --all`, `git push --mirror`).
- **NO** linked worktree pruning (`git worktree remove` / `git worktree prune`).
- **NO** GitHub push of `master` (strictly prohibited under §7).
- **NO** modification to `P11-O05`, `P11-O07`, or governing `plans/PH-02H-cross-stack-verification-and-closeout-execution-plan.md` (`PH-02H-Closeout` Revision 2).
- **NO** modification or deletion of Revision 3 (`plans/012-workspace-preservation-draft.md`), Revision 4 (`plans/012-workspace-preservation-and-safe-repository-recovery-revision-4-DRAFT.md`), or Revision 5 (`plans/012-workspace-preservation-and-safe-repository-recovery-revision-5-DRAFT.md`) during documentation drafting.
- **NO** database migrations, schema changes, credential access, or runtime application changes.

---

## §1. Workspace Preservation

### 1.1 Four-Class File Classification Matrix & Fail-Closed Security Policy (`DEC-P12-02` Confirmed: `YES`)

Every physically existing file in the workspace is classified once into `canonical-backup-manifest.json` (§1.2) using four mutually exclusive classes. **Files with uncertain classification are NEVER treated as safe by default (fail-closed).**

| Class | Category | Backup Eligibility | Policy & Examples |
|---|---|---|---|
| **Class I** | Committed tracked source, contracts, migrations, docs, plans, tests (`HEAD` + modified tracked files) | `ELIGIBLE` *(subject to honest `PASS` scan OR §4 binary verification / individual Owner-approved exception)* | All tracked non-sensitive repository files (excluding `D frontend/.env.example` in pre-Stage-4B state; its committed copy is preserved inside local offline `git-branches.bundle` at `72a8537`). The `36` committed binary icon assets (`.png`/`.ico`) remain **`NOT VERIFIED`** until resolved under §4. |
| **Class II** | Uncommitted `PH-02` work (untracked source, migrations, tests, docs, plans, reports, Owner `.txt` drafts per `DEC-P12-05`, and Plan 012 draft/permanent files per `DEC-P12-07`) | `ELIGIBLE` *(subject to honest `PASS` scan)* | Physically existing untracked project files. Manual `.txt` drafts are **backup-only** (`DEC-P12-05`: Option A) and strictly excluded from Git commits. |
| **Class III** | Sensitive / secret-bearing / environment / credential / uncertain-classification files | `EXCLUDED` *(Default-Deny)* | **Default-deny:** `.env`, `.env.*`, `.env.local`, `frontend/.env.local`, `backend/.env`, `supabase/.temp/**`, `*.pem`, `*.key`, `*.p12`, `*.jks`, `*.keystore`, `**/*secret*`, `**/*credential*`, `.git/refs/agents/**`, and any file with uncertain classification. **Mandatory Class III Path-Only Exclusion, Precedence & No-Metadata Policy (Owner Policy Decisions A & B):** ALL sensitive Class III files (including, without limitation, `.env.local`, `frontend/.env.local`, `backend/.env`, `supabase/.temp/**`, `*.pem`, and `*.key`) MUST be handled exclusively via a separate path-only exclusion register rather than hashed file entries. **Strict Precedence:** Sensitive Class III path-based exclusion rules (including uncertain sensitive classifications) MUST execute **before** `§1.3` Class IV inventory procedures, excluding matching paths from `§1.3` metadata collection and hashing. No credential-bearing or private-key material may be opened, read, parsed, hashed, content-scanned, copied, moved, renamed, modified, archived, uploaded, synchronized, staged, committed, or published; exclusion is enforced strictly through path-based controls without content inspection or filesystem `stat()` / metadata collection (`size_bytes`, timestamps, or other file attributes prohibited) (`§1.2 #2`). **Sanitized-Template Exception (strictly gated & strictly separated):** Applies exclusively to `*.env.example` / `*.env.sample` placeholder templates (preserving all `§5` restoration restrictions) **only** if physically present on disk, explicitly listed by literal path in `canonical-backup-manifest.json`, and achieving an honest `PASS` (`§1.2` / `§3 #4B`). This template exception MUST NEVER apply to `.env`, `.env.local`, `frontend/.env.local`, `backend/.env`, or any real credential-bearing environment file. Never trust a file merely because its name ends in `.example`. |
| **Class IV** | Ephemeral caches, build artifacts, dependencies, virtualenvs, VCS internals, and Owner-accepted gitignored ephemeral files | `EXCLUDED` *(ONLY after §1.3 Two-Phase Inventory & Owner Acceptance for the 40 gitignored files)* | `.git/**` (preserved separately as clean two-branch local offline `git-branches.bundle`), `node_modules/**`, `.next/**`, `.venv/**`, `__pycache__/**`, `.pytest_cache/**`, `.dart_tool/**`, `build/**`, `android/.gradle/**`, `.gradle/**`, `coverage/**`, plus the `40` gitignored ephemeral files governed by §1.3 *(strictly subordinate to Class III path-exclusion precedence)*. |

### 1.2 Backup Durability Tiers, Canonical Backup Manifest, Fail-Closed Scan, Quiescence Gate & Transcript Policy (`DEC-P12-01` Confirmed)

1. **Two-Tier Durability Model (Mandatory Distinction):**
   - **Tier 1 — Secondary Local Copy (Owner-Confirmed Path):** `D:\Backups\sakuva-p12\` (`<LOCAL_BACKUP_ROOT>` in permanent public-facing documentation per `§8.A`; each authorized backup run writes into a unique timestamped directory `<LOCAL_BACKUP_ROOT>\run-<YYYYMMDD-HHMMSS>\`). Protects against accidental local Git/file errors only; **does NOT protect against single-disk failure, ransomware, or workstation loss**.
   - **Tier 2 — Independent Offline Backup (Separate Physical Media):** **`Unknown / Not Established`**.
     - Do **not** assume separate physical media is available.
     - Do **not** mark Tier 2 as configured, approved, or operational until separate physical media is explicitly selected, verified, and authorized by the Project Owner (`DEC-P12-11`).
     - **Conditional Stage 3B Policy (`DEC-P12-12`):** Whether Tier 1 alone may satisfy intermediate progression or whether Tier 2 independent physical media is required before later stages depends strictly on an explicit Owner decision under `DEC-P12-12`. **Conditional Stage 3B is NEVER automatically authorized and NEVER automatically required. Tier 1 local backup MUST NEVER be represented as satisfying an explicit Tier 2 requirement.**

2. **Single Frozen Canonical Backup Manifest (`canonical-backup-manifest.json`):**
   - Produced as a **draft in response output only** during authorized Stage 2 read-only inspection, and frozen to `<LOCAL_BACKUP_ROOT>\run-<YYYYMMDD-HHMMSS>\canonical-backup-manifest.json` (strictly **outside** `sanitized-workspace/`) ONLY upon separate Layer 2 Stage 3 authorization **AND** prior Project Owner approval of the formal manifest schema and validator gate below.
   - **Three-Way Logical Separation (Approved Manifest Architecture Principle — Option 2):** `canonical-backup-manifest.json` MUST maintain **three logically separate collections** (without finalizing exact top-level JSON keys or final register field names here):
     1. **`Class I` / `Class II` `ELIGIBLE` Entries (Existing Six-Field Hashed Contract Preserved):** Every `Class I` / `Class II` `ELIGIBLE` file entry MUST record **six mandatory fields**:
        1. `relative_path` (exact normalized repository-relative literal path),
        2. `classification` (`Class I` or `Class II`),
        3. `size_bytes` (exact byte length on disk),
        4. `sha256_pre` (pre-backup SHA-256 hex digest, `PRE_SHA256SUMS`),
        5. `backup_eligibility` (`ELIGIBLE`),
        6. `security_scan_status` (`PASS`, `FINDING`, `NOT VERIFIED`, `VERIFIED`, `SUSPICIOUS`, or `OWNER REVIEW REQUIRED`).
     2. **`Class IV` Phase 2 Accepted Exclusions (Hashed Exclusion Accounting Under `§1.3.D`):** Every `Class IV` file accepted for exclusion in Phase 2 (`DEC-P12-10`) is recorded in a logically separate `Class IV` exclusion collection preserving all existing `§1.3.D` fields (`C4-xx` ID, `relative_path`, `size_bytes`, `sha256_pre`, `classification = Class IV`, `backup_eligibility = EXCLUDED`, rationale, and Owner decision reference).
     3. **Sensitive `Class III` Path-Only Exclusions (Dedicated No-Hash / No-Metadata Exclusion Register):** All sensitive `Class III` files are recorded exclusively in a logically separate path-only exclusion register using only explicitly permitted path-based metadata — with **zero** hashing (`sha256_pre`), **zero** content scanning, and **zero** filesystem metadata (`size_bytes`, timestamps, `stat()`, or other file attributes).
   - **Exclusion Accounting Distinction (Never Merge Class III & Class IV):** Sensitive `Class III` path-only exclusion accounting and `Class IV` hashed exclusion accounting (`§1.3.D`) MUST remain structurally distinct so every exclusion decision is auditable with zero silent omissions; they MUST NEVER be merged into a uniform exclusion structure requiring filesystem metadata or hashes for `Class III` entries.
   - **Mandatory Class III Path-Only Exclusion Policy, Filesystem Metadata Restriction & Manifest Architecture Clarification (`2026-11-26` Project Owner Decisions):**
     - **Policy Decision A — Class III Path-Only Exclusion (`YES`):** **ALL** sensitive `Class III` files — including, without limitation, `.env.local`, `frontend/.env.local`, `backend/.env`, `supabase/.temp/**`, `*.pem`, and `*.key` — MUST be handled exclusively through the **separate path-only exclusion register** rather than hashed file entries. No credential-bearing or private-key material may be executed, opened, read, parsed, inspected, hashed, content-scanned, copied, moved, renamed, modified, archived, uploaded, synchronized, staged, committed, or published for backup manifest accounting or any other operational stage. Exclusion MUST be enforced strictly through **path-based controls** without inspecting file contents, and remains binding regardless of future backup, recovery, synchronization, or repository-cleanup procedures. *(Template Distinction: The strictly gated `*.env.example` / `*.env.sample` Sanitized-Template Exception in `§1.1` and `§5` is explicitly distinct from actual sensitive environment files and MUST NEVER apply to `.env`, `.env.local`, `frontend/.env.local`, `backend/.env`, or any real credential-bearing environment file.)*
     - **Policy Decision B — Filesystem Metadata Restriction (`NO`):** Do **NOT** collect or record `size_bytes`, timestamps, filesystem metadata, or other file attributes for entries in the sensitive path-only exclusion register. The exclusion mechanism MUST NOT require filesystem `stat()` or equivalent metadata inspection, and MUST use only explicitly permitted path-based metadata.
     - **Contract Compatibility Finding (`sha256_pre` & `security_scan_status`):** Because hashed `Class I`/`II` six-field entries require a SHA-256 hex digest in `sha256_pre` and restrict `security_scan_status` to content-scan/verification values, non-hex sentinels (such as `NOT_COMPUTED_PATH_EXCLUDED`) are **NOT established as compatible** with the six-field contract and MUST NOT be placed into hashed file entries.
     - **Approved Manifest Architecture Invariants (`YES` — Architectural Principle Only):**
       1. `Class I` / `Class II` `ELIGIBLE` entries retain their existing six-field hashed contract.
       2. `Class IV` Phase 2 accepted exclusions retain their existing hashed exclusion-accounting requirements under `§1.3.D` in a logically separate collection.
       3. Sensitive `Class III` path-only exclusions are recorded separately without hashing or filesystem metadata.
       4. The three collections MUST remain logically separate; **no sensitive `Class III` path-only excluded path may appear in hashed file entries** (neither `Class I`/`II` `ELIGIBLE` entries nor `Class IV` `§1.3.D` hashed exclusion records).
       5. **No excluded path** (neither sensitive `Class III` nor `Class IV`) may appear in backup payloads (`sanitized-workspace/`, `SHA256SUMS.txt`, `git-branches.bundle`) or published artifacts.
       - *Boundary:* Approving these architectural principles does **NOT** authorize finalizing the formal JSON structure, schema, or validator implementation.
     - **Mandatory Pre-Stage-3 Formal Manifest Schema & Validator Approval Gate (Deferred — Separate Proposal & Explicit Project Owner Approval Required Before Stage 3 Manifest Freeze — Do NOT Independently Finalize):**
       1. Exact top-level manifest JSON structure (exact top-level JSON keys);
       2. Path-exclusion register field definitions (final field names);
       3. Formal JSON Schema;
       4. Validator design and implementation specification;
       5. Automated exclusion-validation procedures.
   - **Single-Source-of-Truth Rule:** The exact frozen `canonical-backup-manifest.json` governs Stage 3 copying, post-backup quiescence (`POST_SHA256SUMS` vs. `sha256_pre`), non-recursive `SHA256SUMS.txt` verification (stored outside `sanitized-workspace/`), and isolated `#5A` workspace restoration. **Downstream stages MUST NOT independently reclassify files outside the canonical manifest process.** Post-backup workspace changes (Stage 4B restoration, Stage 1B-1 creation, Stage 1B-2 deletion) do NOT mutate the accepted Stage 3 manifest; if a post-change backup is ever desired, it requires a new timestamped backup run and new manifest under separate authorization.

3. **Pre-Copy Fail-Closed Content Scan & Honest `PASS` Semantics:**
   - Every `ELIGIBLE` file is scanned under §3 `#4B` (`10 MiB` file-size limit, strict `UTF-8`/`UTF-16` encoding policy, `6` detection categories, `4`-category accounting: `total`, `successfully inspected`, `findings`, `uninspected`).
   - Any unsupported, skipped, unreadable, oversized, binary-unscannable, or errored file MUST be marked **`NOT VERIFIED`** and counted under `uninspected` (never silently skipped; never marked `PASS`).
   - **Honest Qualified `PASS`:** Successful scanning within declared scanner identity/version, `6` detection categories, `10 MiB` limit, and `UTF-8`/`UTF-16` scope with `findings == 0` AND `uninspected == 0`. Pattern-based scanning is **never** an absolute guarantee that no secrets exist.
   - **Fail-Closed Copy Gate:** Any `ELIGIBLE` file marked `FINDING`, `NOT VERIFIED`, `SUSPICIOUS`, or `OWNER REVIEW REQUIRED` (including any unresolved binary asset under §4) blocks Stage 3 copying until resolved. Secret values and surrounding lines are never printed.

4. **Workspace Quiescence Gate (`PRE_SHA256SUMS` vs. `POST_SHA256SUMS`):**
   - Workspace MUST remain quiescent throughout Stage 3 (no IDE saves, watchers, formatters, tests, or Git writes).
   - Compare `HEAD` SHA, `git status --porcelain -uall`, `size_bytes`, and `POST_SHA256SUMS` of every `ELIGIBLE` workspace file against `canonical-backup-manifest.json` (`sha256_pre`). Any drift invalidates the run (`FAIL — NON-QUIESCENT`).

5. **Deterministic Tier 1 Backup Layout (`<LOCAL_BACKUP_ROOT>\run-<YYYYMMDD-HHMMSS>\`):**
   ```text
   <LOCAL_BACKUP_ROOT>\run-<YYYYMMDD-HHMMSS>\
     canonical-backup-manifest.json   # Frozen single source of truth (outside sanitized-workspace/)
     SHA256SUMS.txt                   # Covers sanitized-workspace/ + git-branches.bundle (outside sanitized-workspace/)
     BACKUP_METADATA.json             # Timestamp, Tier 1 status, Tier 2 = Unknown / Not Established, HEAD SHA, scanner spec, 4-count accounting, quiescence result
     LOCAL_PATH_MAP.json              # Local-only metadata mapping ONLY IF explicitly opt-in authorized under §8.B (NEVER implicit in Stage 3; strictly outside repository & sanitized-workspace/)
     git-branches.bundle              # Local offline recovery bundle ONLY: refs/heads/master + refs/heads/feature/f1-03-database-foundation (zero refs/agents/*; zero LOCAL_PATH_MAP.json)
     sanitized-workspace\             # Exact copy of authorized ELIGIBLE files from canonical-backup-manifest.json (zero .git/, zero Class III/IV, zero LOCAL_PATH_MAP.json)
   ```
   - *Local Offline Bundle Clarification:* `git-branches.bundle` is created via `git bundle create <backup-root>\git-branches.bundle refs/heads/master refs/heads/feature/f1-03-database-foundation` strictly for **local offline disaster recovery only** and excludes all `refs/agents/*` and `refs/heads/agents/*`. It **does NOT authorize pushing `master` to GitHub** (§7 explicitly prohibits pushing `master`).

6. **Conversation Transcript Archival Policy (`DEC-P12-01` Confirmed: `NO`):**
   - Default policy is **`NO`**, and the Owner confirmed **`NO`** (transcript archival is **NOT AUTHORIZED** and excluded from Plan 012 backup scope).
   - **Preserved Conditional Safeguards (retained unchanged if a future Owner decision ever reverses `NO`):** Any future explicitly authorized transcript archival requires: (a) independent non-printing fail-closed scanning under §3 `#4B` where any `FINDING` or `NOT VERIFIED` result (including exceeding `10 MiB`) blocks archival; (b) encrypted, access-controlled offline storage on separate physical media outside `sanitized-workspace/`; and (c) zero disclosure of archived transcript contents in reports, logs, or plan files.

---

### 1.3 Class IV Inventory, Exclusion Justification & Owner Acceptance

Revision 4 identified **`40` gitignored ephemeral files** as proposed `Class IV — Excluded`. **Being ignored by Git does NOT automatically make a file disposable, and this classification MUST NOT be treated as final solely because the files are gitignored.**

#### A. Inventory Before Acceptance (12 Mandatory Fields — Do Not Fabricate)

> **Mandatory Class III Precedence Rule (Policy Decisions A & B):** Sensitive `Class III` path-based exclusion rules MUST execute **before** `§1.3` Class IV inventory procedures. Any gitignored path matching `Class III` rules — including uncertain sensitive classifications — is routed strictly to the sensitive `Class III` path-only exclusion register and is **excluded** from `§1.3` metadata collection (`size_bytes`, timestamps, `stat()`) and hashing. Only gitignored files confirmed outside `Class III` path-exclusion rules enter the 12-field inventory below.

Before the Owner is asked to accept exclusion of any of the `40` gitignored files, an authorized read-only inspection pass (Stage 2) MUST produce an individual 12-field inventory in response output covering **every single one of the `40` files**:

| # | Mandatory Field | Requirement |
|---:|---|---|
| 1 | **Unique file ID** | Deterministic identifier (`C4-01` through `C4-40`, or exact observed count) |
| 2 | **Exact path** | Exact normalized repository-relative path |
| 3 | **File size** | Exact size in bytes on disk |
| 4 | **SHA-256** | Full SHA-256 hex digest computed directly from disk bytes |
| 5 | **File type** | Detected file type / format (text, XML, JSON, shell script, JAR, binary cache, etc.) |
| 6 | **Ownership / generation context** | Tool, SDK, IDE, or agent that created or owns the file (plus matching `.gitignore` rule via `git check-ignore -v`) |
| 7 | **Last-modified information** | Filesystem last-modified timestamp (with timezone) where available |
| 8 | **Proposed exclusion rationale** | Specific, concrete justification for why exclusion is proposed |
| 9 | **May contain unique project information?** | Explicit `YES` / `NO` / `UNCERTAIN` assessment |
| 10 | **Is reproducible?** | Explicit `YES` (with exact regeneration command/mechanism) / `NO` / `UNCERTAIN` |
| 11 | **Referenced by any mandatory document or workflow?** | Explicit `YES` (cite exact reference) / `NO` / `UNCERTAIN` |
| 12 | **Final proposed classification** | `Class IV — Proposed Exclusion`, `Class II — Reclassify Eligible`, or `OWNER REVIEW REQUIRED` |

*Note: Full 12-field values (including SHA-256 digests, last-modified timestamps, and preservation assessments for all 40 files) have NOT yet been collected and MUST NOT be fabricated in this plan document.*

#### B. Mandatory Preservation Review

Before proposing exclusion of any gitignored file, the inspection MUST explicitly assess whether the file may contain:
- Unique source material,
- User-created drafts,
- Project documentation,
- Configuration necessary for restoration,
- Non-reproducible implementation evidence,
- Important test fixtures, or
- Any other information that cannot be reconstructed reliably.

*Specifically flagged for heightened preservation scrutiny based on `2026-11-26` observation:* `.superpowers/sdd/*` (`5` files, including `006-f1-03-database-initialization-validation/progress.md` and `007-f1-04-fastapi-vertical-slice/progress.md`) and `.github/modernize/java-upgrade/*` (`3` files), as well as `android/local.properties` and `android/gradle/wrapper/*`.

#### C. Two-Phase Decision Process (Never Approve by Count Alone)

- **Phase 1 — Inventory and Evidence (Inside Authorized Stage 2 Read-Only Inspection):**
  1. Perform strictly read-only inspection only.
  2. Produce the complete 12-field inventory for all 40 files strictly in the execution response (zero files written).
  3. Explain every proposed exclusion clearly and flag any uncertain or potentially mandatory file as `OWNER REVIEW REQUIRED`.
  4. Do **NOT** delete, move, modify, or back up any of the files during Phase 1.
- **Phase 2 — Owner Classification Decision (`DEC-P12-10`):**
  1. Present the complete 12-field inventory to the Project Owner.
  2. Request explicit Owner acceptance of each individual exclusion — or of a clearly defined homogeneous group sharing identical evidence, generation context, reproducibility, and rationale (e.g., regenerable Flutter `ephemeral/` build outputs).
  3. Require individual Owner treatment of all exceptions or uncertain items (especially `.superpowers/sdd/*` and `.github/modernize/java-upgrade/*`).
  4. Preserve every unresolved item as **`OWNER REVIEW REQUIRED`**.
  5. **Strict Prohibition:** The Project Owner MUST NEVER be asked to approve excluding 40 files based solely on their count (`"40 files"`).

#### D. Backup Manifest Consistency

- Every Class IV file accepted for exclusion in Phase 2 MUST be represented explicitly in `canonical-backup-manifest.json` within its logically separate `Class IV` hashed exclusion collection (`§1.2 #2`, Option 2 three-way separation), recording its `C4-xx` ID, `relative_path`, `size_bytes`, `sha256_pre`, `classification = Class IV`, `backup_eligibility = EXCLUDED`, rationale, and Owner decision reference.
- `Class IV` hashed exclusion records MUST remain logically separate from both `Class I`/`II` hashed `ELIGIBLE` entries and the no-hash/no-metadata sensitive `Class III` path-only exclusion register — never merged into a uniform exclusion structure requiring hashes or filesystem metadata for `Class III`, and never silently removed or reclassified downstream. *(Exact top-level JSON keys remain deferred to the Pre-Stage-3 formal manifest schema approval gate in `§1.2 #2`.)*

#### E. Dependency Resolution

- **Stages Requiring Completed Class IV Phase 1 + Phase 2 Owner Acceptance:** **Stage 3** (freezing `canonical-backup-manifest.json` and executing Tier 1 backup copying) and any future cleanup operation.
- **Stages NOT Directly Blocked by Class IV Acceptance:** Stage 1 (Document Approval) and Stage 2 (which executes Phase 1 read-only inventory).
- **Fail-Closed Rule:** If any of the 40 files is assessed as potentially containing mandatory project information or remains `OWNER REVIEW REQUIRED`, **Stage 3 backup (and any future cleanup) MUST STOP** until the Project Owner either confirms `Class IV — Excluded` or explicitly reclassifies the file as `Class II — Eligible` (subject to §3 `#4B` fail-closed security scanning).

---

## §2. Backup Integrity Verification

All five checks below MUST pass before Stage 3 is declared verified. Every check consumes the **single frozen `canonical-backup-manifest.json`** (§1.2) without independently recalculating file classifications.

1. **Check 1 — Count & Eligibility Accounting:** Exact file count in `<backup-root>\sanitized-workspace\` equals authorized `ELIGIBLE` entries in `canonical-backup-manifest.json`; verify via **path-set comparison only** (without accessing excluded source files or performing filesystem `stat()` / metadata inspection on them) that `0` sensitive `Class III` paths (from the path-only exclusion register), `0` `Class IV` files, `0` `LOCAL_PATH_MAP.json`, and `0` `.git/` artifacts exist inside `sanitized-workspace\`, `SHA256SUMS.txt`, or `git-branches.bundle` (and subsequently in any published artifacts).
2. **Check 2 — Exact Path-Set Equality:** Sorted relative path set of `sanitized-workspace\` equals authorized `ELIGIBLE` paths in `canonical-backup-manifest.json` (`symmetric difference == ∅`) and has empty intersection (`∩ == ∅`) with both the sensitive `Class III` path-only exclusion register and `Class IV` excluded paths, verified strictly by path-set comparison without touching excluded source files.
3. **Check 3 — Non-Recursive Checksum & Quiescence Verification (`SHA256SUMS.txt`):** `<backup-root>\SHA256SUMS.txt` resides strictly **outside** `sanitized-workspace/`, covers every file in `sanitized-workspace\` plus `git-branches.bundle` (zero excluded `Class III`/`IV` paths), and matches both recomputed backup digests and `sha256_pre` of `ELIGIBLE` entries in `canonical-backup-manifest.json` 100%. `POST_SHA256SUMS` of `ELIGIBLE` files in the source workspace matches `sha256_pre` 100% (never hashing or `stat()`-querying excluded `Class III` source files).
4. **Check 4 — Critical Document Exact-Path Existence Verification:**
   - Verified by exact literal path during fresh Stage 2 inspection prior to Stage 3, maintaining three strict groups:
   - **Group A — Confirmed Mandatory Files (`50` files observed present `2026-11-26`):**
     - Governance (`2`): `AGENTS.md`, `.github/copilot-instructions.md`.
     - Authoritative Docs (`10`): `docs/BRD.md`, `docs/PRD.md`, `docs/TDD.md`, `docs/ARCHITECTURE_TECH_STACK_SAKUVA_v1.2.md`, `docs/DEVELOPMENT_ROADMAP.md`, `docs/SAKUVA_Design_System_v1.0.md`, `docs/START_HERE_SAKUVA_v1.2.md`, `docs/AI_AGENT_OPERATIONS_v1.2.md`, `docs/AGENTS.md`, `docs/copilot-instructions.md`.
     - Execution Plans `001`–`011` (`12`): `plans/001-plan-approval-governance.md`, `plans/002-custom-sakuva-skills-architecture.md`, `plans/003-development-roadmap.md`, `plans/004-f1-02-core-data-contract.md`, `plans/005-f1-03-database-foundation.md`, `plans/005-f1-03-database-foundation-revision-3.md`, `plans/006-f1-03-database-initialization-validation.md`, `plans/007-f1-04-fastapi-vertical-slice.md`, `plans/008-f1-05-nextjs-web-foundation.md`, `plans/009-f1-06-flutter-foundation.md`, `plans/010-ph01-stabilization-verification-checkpoint.md`, `plans/011-ph02-core-financial-management.md`.
     - Plan 012 Predecessor Drafts (`1` in original `2026-11-26` count, plus Revision 4, Revision 5, and Revision 6 drafts): `plans/012-workspace-preservation-draft.md` (Rev 3), `plans/012-workspace-preservation-and-safe-repository-recovery-revision-4-DRAFT.md` (Rev 4), `plans/012-workspace-preservation-and-safe-repository-recovery-revision-5-DRAFT.md` (Rev 5), and `plans/012-workspace-preservation-and-safe-repository-recovery-revision-6-DRAFT.md` (Rev 6).
     - `PH-02G` Plans & Reports (`11`): `plans/PH-02G-stage-2B-execution-plan-revision-1.md` through `revision-4.md` (`4`), `plans/PH-02G-stage-2B-1-budget-dialog-lifecycle-remediation-micro-plan.md`, `plans/PH-02G-stage-2B-1-budget-verification-closeout-report.md`, `plans/PH-02G-stage-2B-2-daily-tracking-execution-plan.md`, `plans/PH-02G-stage-2B-2-daily-tracking-verification-closeout-report.md`, `plans/PH-02G-stage-2B-3-settings-execution-plan.md`, `plans/PH-02G-stage-2B-3-settings-verification-closeout-report.md`, `plans/PH-02G-stage-2B-4-router-integration-execution-plan.md`.
     - `PH-02H` Markdown Artifacts (`3`): `plans/PH-02H-cross-stack-verification-and-closeout-execution-plan.md` (Rev 2 — Governing), `plans/PH-02H-cross-stack-verification-and-closeout-execution-plan-revision-3-DRAFT.md`, `plans/PH-02H-cross-stack-verification-and-closeout-report.md` (Rev 1).
     - Owner Manual `.txt` Drafts (`2`, backup-only per `DEC-P12-05`): `plans/# SAKUVA — PH-02H Cross-Stack Integ.txt` and `` plans/PH-02H-Closeout` Revision 8 — Presented Directly in Response.txt ``.
     - Critical Technical Anchors (`9`): `contracts/openapi.json`, `supabase/migrations/202611230001_enforce_financial_period_non_overlap.sql`, `supabase/migrations/202611230003_refine_daily_tracking_triggers.sql`, `supabase/migrations/202611230004_seed_default_system_categories.sql`, `supabase/tests/ph02_migrations_test.sql`, `backend/tests/integration/test_ph02_core_journey.py`, `lib/app/router.dart`, `test/app/router_test.dart`, `test/app/stage2b_router_test.dart`.
   - **Group B — Unverified Candidates (Re-verify Exact Literal Path Before Backup):** `contracts/fixtures/f1-02-core.json`, `supabase/config.toml`, `supabase/seed.sql`, `PH-01` migrations (`202611190001`–`202611190006`), `.gitignore`, `frontend/.gitignore`, `batch-report.yaml` *(observed present `2026-11-26`; `backend/.gitignore` and `supabase/.gitignore` observed absent)*.
   - **Group C — Known Absent / Uncreated:** `frontend/.env.example` (deleted `D` in pre-Stage-4B workspace), `plans/PH-02G-stage-2B-4-router-integration-verification-closeout-report.md`, `PH-02H` Report Rev 2, `Plan 011` Rev 3 amendment, and permanent `plans/012-workspace-preservation-and-safe-repository-recovery.md` (not created; Stage 1B-1 `NOT AUTHORIZED`).
   - **Fail-Closed Rule:** Do **NOT** create replacement documents or infer alternate filenames to conceal missing mandatory files. If any Confirmed Mandatory File is missing, **stop immediately and request explicit Owner review**.
5. **Check 5 — Isolated Restoration Tests (`#5A` Workspace & `#5B` Git Bundle) + Safe Verified Cleanup:**
   - Generate a unique run ID `<run-id>` and create two isolated, guaranteed-empty temporary directories beneath `<LOCAL_TEMP_ROOT>` (`%TEMP%`):
     - `%TEMP%\sakuva-workspace-restore-test-<run-id>`
     - `%TEMP%\sakuva-bundle-restore-test-<run-id>`
   - Confirm neither directory previously existed, confirm neither is a symlink, junction, or reparse point, and write a run-scoped ownership marker file recording `<run-id>`, timestamp, and exact canonical path.
   - **`#5A` (5-Point Workspace Restoration):** Copy `sanitized-workspace\` into the isolated workspace test directory; verify exact file count, exact path-set equality (`∅`), 100% SHA-256 match against `canonical-backup-manifest.json` & `SHA256SUMS.txt`, presence of all Confirmed Mandatory Files, and `0` Class III/IV or `.git/` files.
   - **`#5B` (Isolated Git Bundle Restoration):**
     1. Run `git bundle verify <backup-root>\git-branches.bundle` (exit `0`) and `git bundle list-heads <backup-root>\git-branches.bundle` verifying **exclusively** `2aa090cf0d36a8566a6b6e0397e37b203af89437 refs/heads/master` and `72a85371776b2bd5aa55210ce303016f0c560772 refs/heads/feature/f1-03-database-foundation` (`0` `refs/agents/*`, `0` `refs/heads/agents/*`, `0` tags, `0` unexpected refs).
     2. Create guaranteed-empty `%TEMP%\sakuva-bundle-restore-test-<run-id>\repo\`, run `git init`, and verify `git show-ref` is empty (exit `1`, `0` pre-existing refs) and `.git/objects/` contains `0` pre-existing objects.
     3. Explicitly fetch approved local recovery refs into `refs/heads/`:
        `git -C "<temp-repo>" fetch "<backup-root>\git-branches.bundle" refs/heads/master:refs/heads/master refs/heads/feature/f1-03-database-foundation:refs/heads/feature/f1-03-database-foundation`
     4. Enumerate ALL refs and symbolic refs (`git show-ref`, `git for-each-ref --format="%(refname) %(objectname) %(symref)"`, `git symbolic-ref HEAD`); verify **exactly `2`** branch refs matching source SHAs bit-for-bit, **`0`** agent-related refs, **`0`** unexpected refs, and `git fsck --full --strict` exit `0`.
   - **Safe Verified Cleanup:** Before deleting either temp directory, verify (1) exact resolved canonical path beneath `%TEMP%`, (2) `<run-id>` ownership marker match, and (3) non-symlink/non-junction/non-reparse status. Delete **only** those exact two directories; **NEVER** use wildcards (`%TEMP%\sakuva-*`) or parent sweeps; if uncertain, leave untouched and report exact paths and condition to the Owner.

---

## §3. Git Repository Hygiene & Fail-Closed Security Audit (Stage 2 — Strictly Read-Only)

> **Stage 2 Output & Zero-Write Boundary (Strictly Preserved — Do Not Expand):**
> Stage 2 is strictly **read-only**. Its output is limited exclusively to **information presented in the execution response**.
>
> Stage 2 is **explicitly prohibited** from creating or executing:
> 1. Persistent reports;
> 2. Backup manifests on disk;
> 3. Scanner output files;
> 4. Temporary artifacts;
> 5. Workspace modifications;
> 6. Git metadata modifications;
> 7. Configuration changes (including `.gitignore` or Git remotes);
> 8. Backup creation;
> 9. Cleanup operations;
> 10. Git staging, commits, or pushes.
>
> Any future artifact-producing activity MUST have its own stage definition and separate Layer 2 authorization.
>
> **Point-in-Time Evidence Qualification (Mandatory):**
> All Stage 2 outputs — including scan accounting, `.gitignore` checks, 13-field binary inventories, 12-field Class IV inventories, and the response-only Canonical Backup Manifest draft — are **point-in-time read-only evidence inputs ONLY**. They MUST NEVER be represented as final security approval, permanent clearance, or Owner acceptance. If any file, Git ref, or workspace state changes between Stage 2 completion and Stage 3 manifest freeze, prior Stage 2 evidence is immediately **stale** and MUST be freshly re-verified under Layer 2 authorization before Stage 3 may proceed.

1. **Check 1 — Individual-Path `.gitignore` Verification:** Evaluate sensitive/environment paths individually via `git check-ignore -v -- "<single-literal-path>"`. **Strict Path-Only / Zero-Metadata Rule (Policy Decisions A & B):** Class III path matching and `git check-ignore -v` MUST operate strictly on path strings without filesystem `stat()`, metadata queries, or file-content reads. Exact exit-code semantics: **`0`** = ignored (record matched rule); **`1`** = NOT ignored / hygiene finding (not a system crash); **`128`** = fatal Git error. **NEVER modify `.gitignore`** under Plan 012.
2. **Check 2 — Fresh Working-Tree Literal-Path Inventory:** Re-run `git status --porcelain -uall` fresh prior to operational use (`174` entries observed `2026-11-26` prior to Revision 4/5/6 draft `.md` files), verifying `0` unclassified paths and recording exact path-set + per-path status as the Stage 2 baseline for Pre-Stage-5 reconciliation.
3. **Check 3 — Non-Printing `HEAD:frontend/.env.example` Inspection:** Verify all §5.A preconditions on `HEAD:frontend/.env.example` read-only without printing sensitive values or restoring the file on disk.
4. **Check 4 — Reachable Git Object & Working-Tree Security Audit (`#4A` Paths + `#4B` Scanner Specification):**
   - **`#4A` Reachable Paths:** Verify `git rev-list --objects refs/heads/master refs/heads/feature/f1-03-database-foundation` contains `0` `supabase/.temp/*`, `0` `.env`/`.env.local`, `0` private key filenames, and `0` overlap with `refs/agents/*` commits.
   - **`#4B` Scanner Metadata & Four-Category Accounting:**
     - **Eligible Scan-Input Scope (Class III Pre-Scan Path Removal):** Working-tree content scans operate **only on eligible scan inputs** (`Class I` / `Class II` `ELIGIBLE` files, plus reachable Git blobs in `#4A`). Sensitive `Class III` path-only exclusions MUST be removed from scan inputs via path-based controls **before** scanning and accounting; they MUST NEVER be opened, read, hashed, scanned, or counted as `uninspected` files. All existing fail-closed scanning requirements remain strictly preserved for eligible scan inputs.
     - Record verbatim: scanner identity/name, version, runtime/Git version, deterministic ruleset version.
     - Supported detection categories (`6`): `JWT_TOKEN`, `SUPABASE_SECRET_KEY`, `DB_CREDENTIAL_URI_OR_PASSWORD`, `PRIVATE_KEY_HEADER`, `API_TOKEN_OR_PAT`, `EXPLICIT_SECRET_ASSIGNMENT`.
     - **Maximum file/blob size limit:** **`10 MiB` (`10,485,760` bytes)**; oversized items are counted in `uninspected` → **`NOT VERIFIED`**.
     - **Encoding & binary handling:** Strict **`UTF-8` and `UTF-16` (with BOM)** only. **No unsupported binary safety claims.** Binary/NUL-byte/compressed/undecodable/unreadable items are counted in `uninspected` → **`NOT VERIFIED`**.
     - **Four-category accounting:** `total objects/files`, `successfully inspected`, `findings`, `uninspected objects/files` (`successfully inspected + uninspected == total`).
     - **Honest `PASS`:** Zero findings AND zero uninspected within declared scanner scope (never an absolute guarantee). Never print secret values or surrounding lines.
5. **Check 5 — Agent Refs & Linked Worktree Isolation:** Confirm all `52` agent-related refs (`51` `refs/agents/*` + `1` worktree branch observed `2026-11-26`) and the linked worktree remain intact and isolated from reachable history.
6. **Check 6 — Phase 1 Inventories:** Execute §4.A–B read-only binary asset verification (when included in Stage 2 Layer 2 authorization) and §1.3.C Phase 1 12-field Class IV inventory strictly as response output.

---

## §4. Binary Asset Verification & Owner Authorization Policy

The `36` committed `.png` and `.ico` files (`Class I`, backed by `32` unique reachable Git blobs in `HEAD` `72a8537`) MUST remain individually accounted for. **No blanket exception, automatic allowlist, or extension-based trust assumption is permitted. Verification has NOT yet been performed; no inventory values or verification results are invented here.**

### A. Individual Asset Inventory (13 Mandatory Fields — Full Methodology Evidence Binding)

Authorized read-only binary verification MUST produce a complete individual 13-field table for all `36` assets (`BIN-01` through `BIN-36`):

| Field | Requirement |
|---|---|
| **Asset ID** | Unique identifier (`BIN-01`–`BIN-36`) |
| **Repository-relative path** | Exact literal repository-relative path |
| **Extension** | Actual filename extension (`.png` or `.ico`) |
| **Detected format** | Independently detected format from leading magic bytes (never extension) |
| **File size** | Exact size in bytes on disk |
| **SHA-256** | Full 64-character hex checksum computed from workspace bytes |
| **Git blob identity** | Exact 40-character Git blob SHA at `HEAD` (`72a8537`) + byte-equality result |
| **Signature validation** | Exact magic-byte check result (`PASS` / `FAIL`) |
| **Structural validation** | Exact chunk/CRC/directory/EOF trailing-byte parse result (`PASS` / `FAIL` / `UNAVAILABLE`) **PLUS verbatim §4.B Step 3 trusted local parser identity/version and image decoding outcome (`DECODE_PASS` / `DECODE_FAIL` / `PARSER_UNAVAILABLE`)** |
| **Metadata inspection** | Exact ancillary chunk / text metadata scan result (`CLEAN` / `FINDING` / `UNAVAILABLE`) **PLUS verbatim §4.B Step 5 unexpected embedded-content inspection outcome (`EMBEDDED_CLEAN` / `ANOMALY_DETECTED` / `UNAVAILABLE`)** |
| **Provenance** | Exact earliest commit SHA/date/subject (`git log --follow`) or `UNKNOWN` |
| **Final classification** | Explicit status (`VERIFIED`, `NOT VERIFIED`, `SUSPICIOUS`, or `OWNER REVIEW REQUIRED`) |
| **Owner decision** | Required where applicable (`N/A` if `VERIFIED`, or `DEC-P12-BIN-xx` / `PENDING`) |

> **Mandatory Verbatim Recording Requirement:** An inventory row is incomplete (and MUST remain **`NOT VERIFIED`**) unless the exact trusted local parser identity/version, the §4.B Step 3 image-decoding result, and the §4.B Step 5 embedded-content inspection result are all explicitly recorded verbatim.

*Enumerated paths of the `36` committed `Class I` assets (all currently `NOT VERIFIED` — zero results fabricated):*
- **Android (`5`):** `android/app/src/main/res/mipmap-{hdpi,mdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher.png`
- **iOS (`18`):** `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-{1024x1024@1x,20x20@1x,20x20@2x,20x20@3x,29x29@1x,29x29@2x,29x29@3x,40x40@1x,40x40@2x,40x40@3x,60x60@2x,60x60@3x,76x76@1x,76x76@2x,83.5x83.5@2x}.png` (`15`) and `ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage{,@2x,@3x}.png` (`3`)
- **macOS (`7`):** `macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_{16,32,64,128,256,512,1024}.png`
- **Web (`5`):** `web/favicon.png`, `web/icons/Icon-{192,512}.png`, `web/icons/Icon-maskable-{192,512}.png`
- **Windows (`1`):** `windows/runner/resources/app_icon.ico`

### B. Read-Only Verification Methodology

When explicitly authorized under Layer 2 (`DEC-P12-08`), execute all eight read-only checks per asset and record exact tool/parser names and versions verbatim in the §4.A table:

1. **File signature and format validation:** Inspect leading magic bytes (`89 50 4E 47 0D 0A 1A 0A` for PNG; `00 00 01 00` for ICO).
2. **Structural integrity checks:** Validate PNG chunk sequence (`IHDR`/`IDAT`/`IEND` + per-chunk CRC32) or ICO directory headers/offsets, and confirm **zero trailing bytes** beyond declared EOF/`IEND`.
3. **Image decoding using a trusted local parser:** Decode via a verified local parser, recording exact parser name, version, and decode result verbatim (if unavailable, record `PARSER_UNAVAILABLE` and keep **`NOT VERIFIED`**).
4. **Metadata inspection:** Extract PNG `tEXt`/`zTXt`/`iTXt`/`eXIf` or ICO metadata strings and scan non-printingly with §3 `#4B` patterns.
5. **Examination of unexpected embedded content (where technically feasible):** Inspect outside decoded image structures for unexpected headers/signatures (ZIP `PK\x03\x04`, ELF/PE, PEM, script tags) and trailing data, recording exact check result verbatim.
6. **Working-tree vs. Git blob comparison:** Confirm workspace file bytes match `git show HEAD:<path>` bit-for-bit.
7. **Provenance and source-history review:** Inspect `git log --follow --format="%H %ai %s" -- <path>` to confirm origin (e.g., initial scaffold commit `9556074`).
8. **SHA-256 verification:** Compute full SHA-256 digest of workspace file and matching Git blob and record verbatim.

> **Mandatory Format-vs.-Security Distinction:**
> Successful format validation, structural parsing, and image decoding confirm structural conformance only; **they do NOT constitute complete security assurance**. No single verification technique can guarantee the absence of every malicious payload or hidden behavior. A file MUST NEVER be deemed safe merely because its extension is `.png` or `.ico`.

### C. Objective Classification Rules

| Status | Objective Requirements |
|---|---|
| **`VERIFIED`** | ALL eight checks in Subsection B executed cleanly with verbatim recorded evidence (`signature == PASS`, `structural == PASS` with `0` trailing bytes, Step 3 trusted local parser identity/version + `DECODE_PASS`, `metadata == CLEAN`, Step 5 `EMBEDDED_CLEAN`, exact byte match to `HEAD` Git blob, verified commit provenance, SHA-256 recorded) with zero conflicting signals. **A successful image decode alone MUST NEVER automatically result in `VERIFIED`.** |
| **`NOT VERIFIED`** | Mandatory fail-closed status whenever inspection has not been run, a parser/check is unavailable, required verbatim evidence is missing, or any check in Subsection B is unsupported or incomplete. |
| **`SUSPICIOUS`** | Any signature mismatch, structural/CRC error, trailing bytes, unexpected embedded payload/signature, metadata secret finding, or unexplained mismatch against committed Git blob. **Suspicious findings MUST NEVER be downgraded automatically.** |
| **`OWNER REVIEW REQUIRED`** | Mandatory escalation status for any asset with conflicting evidence, any `SUSPICIOUS` finding, or any `NOT VERIFIED` asset proposed for exception. |

### D. Owner-Approved Exceptions (7-Field Binding; Zero Blanket Approvals)

If an asset cannot achieve `VERIFIED` and an exception is proposed, it requires a **separate, explicit Project Owner decision** (`DEC-P12-BIN-xx`) binding strictly to ALL seven fields per individual asset:

1. **Exact repository-relative path**,
2. **Exact SHA-256 checksum**,
3. **Exact Git blob identity** (40-character SHA),
4. **Explicitly authorized purpose**,
5. **Clearly defined operational scope** (e.g., Stage 3 Tier 1 backup copy only, vs. Stage 7 Public GitHub push),
6. **Authorization date**,
7. **Decision reference** (`DEC-P12-BIN-xx`).

- **Automatic Invalidation:** Any change to the file bytes, SHA-256 checksum, or Git blob identity **immediately invalidates** the previous exception.
- **Strict Prohibition:** **NO blanket approval for all 36 assets**, **NO extension-based allowlist** (`*.png`/`*.ico`), and **NO directory-based allowlist** is permitted.

### E. Stage-Specific Fail-Closed Dependencies

Unresolved binary assets block **only** stages that actually copy, restore, commit, or publish those assets — analyzed explicitly per stage:

| Stage | Blocked by Unresolved Binary Assets? | Rationale |
|---|---|---|
| **Stage 1** (Layer 1 Document Approval) | **NO** | Approves plan specification only; touches zero binary assets. |
| **Stage 2** (Read-Only Inspection) | **NO** | Executes §4.A–B read-only verification and produces the 13-field inventory. |
| **Stage 3** (Tier 1 Backup & Restoration Testing) & **Conditional Stage 3B** (Tier 2 Media Copy, if invoked) | **YES — BLOCKED** | Copies all `ELIGIBLE` `Class I` assets into `sanitized-workspace/`, hashes them into `canonical-backup-manifest.json`, bundles their Git blobs into `git-branches.bundle`, and restores them in `#5A`/`#5B`. Requires every asset to be `VERIFIED` or covered by an individual 7-field Owner exception scoped to Stage 3/3B. |
| **Stage 4** (Layer 3 Backup Evidence Acceptance) | **INDIRECTLY BLOCKED** | Requires completed Stage 3 (and conditional Stage 3B, if invoked) evidence. |
| **Stage 4B** (`.env.example` Restore), **Stage 1B-1** (Permanent Plan 012 Write), **Stage 1B-2** (Draft Deletion), & **Pre-Stage-5 Revalidation** | **INDIRECTLY BLOCKED** | Do not copy binary assets, but execute strictly sequentially after Stage 4 so the original unmodified workspace is preserved first (§11). |
| **Stage 5** (Local Git Commits 1–7) | **INDIRECTLY BLOCKED** | None of the 36 unmodified `Class I` binary icons are staged in Commits 1–7, but Stage 5 requires Stage 4 + Pre-Stage-5 Revalidation acceptance. |
| **Stage 6** (GitHub Remote Config) | **INDIRECTLY BLOCKED** | Read-only remote verification performs zero push, but requires Stage 5 acceptance. |
| **Stage 7** (GitHub Push to Public Repo) | **YES — HARD-BLOCKED** | Publishes all `32` unique reachable binary blobs to Public GitHub. Requires every asset to be `VERIFIED` or covered by an individual 7-field Owner exception explicitly scoped to Stage 7 Public push. |

- **Strict Preservation Rule:** Do **NOT** modify, delete, replace, or silently exclude any of the 36 binary assets.

---

## §5. `frontend/.env.example` Restoration Policy (Stage 4B)

The Project Owner confirmed **`DEC-P12-03`: Option B** (intended restoration of deleted tracked file `frontend/.env.example` from `HEAD`). This section defines the exact preconditions, isolated scope, authorization boundary, and manifest-safe dependency sequence.

### A. Restoration Preconditions (ALL Seven Required Before Authorization)

Before Layer 2 authorization for Stage 4B is requested or executed, read-only Stage 2 evidence MUST verify all seven preconditions:

1. **Existence in target `HEAD` commit:** Confirm `frontend/.env.example` exists in exact commit `72a85371776b2bd5aa55210ce303016f0c560772` (`git cat-file -e 72a85371776b2bd5aa55210ce303016f0c560772:frontend/.env.example`).
2. **Exact source commit and blob identity:** Record the exact source commit SHA (`72a85371776b2bd5aa55210ce303016f0c560772`), full 40-character Git blob SHA (`git rev-parse 72a85371776b2bd5aa55210ce303016f0c560772:frontend/.env.example`), exact byte size, and full SHA-256 digest of the source blob.
3. **Source content security inspection:** Scan `HEAD:frontend/.env.example` non-printingly under §3 `#4B` for credentials, tokens, passwords, private keys, and sensitive values (`findings == 0`, `uninspected == 0`).
4. **Safe template verification:** Verify structurally (without printing real secrets) that every key-value assignment represents a safe environment-variable placeholder template rather than a real environment file. **Do NOT assume a file is safe merely because its name ends in `.example`.**
5. **Exact target path verification:** Confirm target destination is exclusively repository-relative `frontend/.env.example` (not a symlink or alternate path).
6. **Current working-tree state verification:** Confirm `git status --porcelain -- frontend/.env.example` reports ` D frontend/.env.example` (deleted in working tree, absent on disk).
7. **Zero-overwrite guarantee:** Confirm `frontend/.env.example` does not physically exist on disk and restoration cannot overwrite unrelated or subsequently modified files.

### B. Isolated Restoration Scope, Method, Verification & Rollback

- **Single Source:** `72a85371776b2bd5aa55210ce303016f0c560772:frontend/.env.example`
- **Single Destination:** `frontend/.env.example`
- **Documented Restoration Method (Narrow Single-Path Only):**
  ```bash
  git restore --source=72a85371776b2bd5aa55210ce303016f0c560772 --worktree -- frontend/.env.example
  ```
- **Strict Prohibition:** NEVER use broad `git checkout .`, `git checkout HEAD`, `git reset`, `git clean`, or multi-path `git restore` commands that could affect unrelated files.
- **Pre-Operation Verification:** Re-confirm `git status --porcelain -- frontend/.env.example` is ` D`, target path does not exist on disk, `git diff --cached --name-only` is empty (`0`), and exact `git status --porcelain -uall` path set matches Stage 2 baseline.
- **Post-Operation Verification:**
  1. Confirm `frontend/.env.example` exists as a regular file (not symlink) at exact target path.
  2. Compute SHA-256 of restored file on disk and verify **exact equality** with `HEAD` source blob SHA-256 (`6237d75b5cd89fb12982a5439146cf3f9c96304a8dfda94566597ea1c065bf43` observed `2026-11-26`; re-verified fresh in Stage 2).
  3. Re-run §3 `#4B` non-printing fail-closed security scan on the restored disk file and confirm honest **`PASS`** (`findings == 0`, `uninspected == 0`).
  4. Verify `git status --porcelain -- frontend/.env.example` returns empty output (clean match to `HEAD`), `git diff --cached --name-only` remains `0`, and **exact path-set comparison** confirms zero other working-tree paths changed (` D frontend/.env.example` is the sole removed entry).
- **Rollback & Failure-Handling Procedure:**
  - If restoration exits non-zero, produces a SHA-256 mismatch, alters any unexpected file, or fails post-restore security scan (`FINDING` or `NOT VERIFIED`), **do NOT accept restoration**, halt immediately, preserve current state (do NOT run autonomous `git reset` or deletion unless separately authorized), and report exact non-printing error/hash evidence to the Project Owner.

### C. Authorization Boundary

- `DEC-P12-03` (Option B) records the **intended restoration outcome only**. It does **NOT** authorize executing Stage 4B under Revision 6.
- Stage 4B requires its own **separate Layer 2 Stage Authorization** before execution AND **Layer 3 Evidence Acceptance** after post-restore verification before Stage 1B-1 may begin.
- If the source blob contains any suspicious or sensitive material, **STOP immediately and request explicit Owner review**.

### D. Dependency Management & Backup Manifest Integrity (Strict Sequential Post-Stage-4 Sequence)

- **Explicit Sequence:** **Stage 4B MUST occur strictly AFTER Stage 4 (Layer 3 Evidence Acceptance of Stage 3 / Conditional Stage 3B Backup) and strictly BEFORE Stage 1B-1, Stage 1B-2, Pre-Stage-5 Working-Tree Revalidation, and Stage 5.** Stage 4B MUST NEVER execute concurrently with Stage 1B-1 or Stage 1B-2.
- **Rationale:**
  1. **Original workspace preserved first:** Executing Stage 3 and accepting Stage 4 before Stage 4B guarantees the original unmodified working-tree state (with `D frontend/.env.example` on disk and its committed copy preserved in `git-branches.bundle`) is safely backed up before any repository file is written.
  2. **Deterministic single-delta isolation:** Running Stage 4B alone (before Stage 1B-1/1B-2) preserves Stage 4B's exact single-file working-tree delta check without concurrent file-mutation interference.
  3. **Accepted backup manifest remains immutable and valid:** Stage 3's `canonical-backup-manifest.json` is an immutable, accepted historical snapshot of the pre-restoration workspace. Stage 4B does **NOT** edit, rewrite, or silently invalidate Stage 3's manifest; instead, Stage 4B produces an isolated post-backup delta evidence record accepted at Layer 3.
  4. **Controlled manifest revision rule:** If the Owner ever requires a fresh backup manifest incorporating the restored file, that requires a newly authorized timestamped backup run and new manifest — never silent alteration of an accepted manifest.
  5. **Verified transition into Stage 5:** Stage 4B's accepted delta is explicitly reconciled alongside Stage 1B-1 and Stage 1B-2 deltas during the mandatory **Pre-Stage-5 Working-Tree Revalidation Gate** (§11.4).

---

## §6. Controlled Commit Strategy (Stage 5)

### 6.1 Synchronized Commit Grouping (Pre-Rev-4/5/6 Draft Baseline: `174` Observed `2026-11-26` — Re-Verified Fresh in Stage 2 & Pre-Stage-5 Revalidation)

| Commit / Disposition | Observed Entries (`2026-11-26`) | Confirmed Owner Decision & Exact Scope |
|---|---:|---|
| **Commit 1** — Contracts & Supabase Migrations | `5` | `contracts/openapi.json`, `supabase/migrations/202611230001_enforce_financial_period_non_overlap.sql`, `202611230003_refine_daily_tracking_triggers.sql`, `202611230004_seed_default_system_categories.sql`, `supabase/tests/ph02_migrations_test.sql` |
| **Commit 2** — Backend Domain & Tests | `63` | `backend/` literal paths only (zero Class III/IV files) |
| **Commit 3** — Frontend Web App | `46` | `frontend/` physically existing literal paths only (excludes gitignored `frontend/.env.local`; `frontend/.env.example` already restored clean to `HEAD` in Stage 4B, so zero deletion committed) |
| **Stage 4B Restore (`DEC-P12-03`: Option B)** | `1` *(clears to `0` prior to Stage 5)* | `D frontend/.env.example` restored cleanly from `HEAD` under Stage 4B and verified via Pre-Stage-5 Revalidation |
| **Commit 4** — Flutter Client & Tests | `37` | `pubspec.yaml`, `pubspec.lock`, `lib/` (`23`), `test/` (`12`) |
| **Commit 5** — Docs, `PH-02G` & `PH-02H` Governance Plans | `17` | `docs/DEVELOPMENT_ROADMAP.md`, `docs/SAKUVA_Design_System_v1.0.md`, `plans/011-ph02-core-financial-management.md`, `11` literal `plans/PH-02G-*.md`, `3` literal `plans/PH-02H-*.md` |
| **Commit 6 (`DEC-P12-04`: Option B — Separate Commit)** | `2` | `plans/002-custom-sakuva-skills-architecture.md` and `batch-report.yaml` — kept strictly outside Commit 5; contents, classification, and §8 Public-repo metadata verified before staging/committing |
| **Commit 7 — Separate Dedicated Plan 012 Commit (`DEC-P12-07`: YES / Separate Dedicated Commit)** | `1` *(permanent file)* | Permanent approved, §8-redacted `plans/012-workspace-preservation-and-safe-repository-recovery.md` ONLY (created under Stage 1B-1 and accepted at Layer 3). Temporary draft files (`plans/012-workspace-preservation-draft.md`, Revision 4/5/6 drafts) are NEVER committed; `plans/012-workspace-preservation-draft.md` and any `DEC-P12-13` drafts are deleted ONLY under separate explicit Stage 1B-2 authorization after Stage 1B-1 Layer 3 acceptance. |
| **Backup-Only / Excluded from Git (`DEC-P12-05`: Option A)** | `2` | `plans/# SAKUVA — PH-02H Cross-Stack Integ.txt` and `` plans/PH-02H-Closeout` Revision 8 — Presented Directly in Response.txt `` — preserved in Stage 3 backup only; **NEVER staged or committed** |
| **OBSERVED `2026-11-26` BASELINE** | **`174`** | Reconciles `173` physically existing + `1` deleted `D frontend/.env.example` *(exact post-Stage-4B/1B-1/1B-2 path set deterministically reconciled during Pre-Stage-5 Working-Tree Revalidation)* |

### 6.2 Anti-Wildcard Staging & Per-Commit Gates

- **Literal-Path Staging Only:** Stage files strictly by explicit literal path (`git add -- <literal-path>...` or verified `--pathspec-from-file`). **NEVER** run `git add .`, `git add -A`, `git add -u`, or globs.
- **Per-Commit Verification Gate:** Before each `git commit`: (1) verify `git diff --cached --name-status` matches the exact approved commit group (`0` extra, `0` missing, `0` Class III/IV, `0` `.txt` drafts, `0` unreviewed files); (2) run §3 `#4B` fail-closed security scan on every staged blob confirming honest `PASS`; (3) confirm §8 Public Repository Metadata Hygiene sign-off (`DEC-P12-09`) for all public-facing files in the commit; (4) record resulting commit SHA and parent SHA.

---

## §7. GitHub Synchronization Security (Stages 6 & 7 — Sole Intended Target: `feature/f1-03-database-foundation`)

- **Owner-Confirmed Remote Info (`DEC-P12-06` — NOT Independently Verified):**
  - **GitHub Remote URL:** `https://github.com/FamosKS/SAKUVA.git`
  - **Repository Visibility:** **`Public`**
  - **Sole Intended Push Target:** **`feature/f1-03-database-foundation`**
  - **`master` Push Status:** **NOT AUTHORIZED — `master` MUST NOT appear as an authorized push target anywhere under Plan 012.**
- **Stage 6 — Remote Preparation / Configuration Only (Separate Layer 2 Authorization):**
  - Execute `git remote add origin https://github.com/FamosKS/SAKUVA.git`, inspect `git remote -v`, and run read-only `git ls-remote origin` to independently verify remote state. **Zero push operations occur in Stage 6.**
- **Stage 7 — Explicit Single-Branch Push Only (Separate Layer 2 Authorization):**
  1. **Pre-Push Verification Gates (ALL Mandatory):**
     - Verify exact source commit SHA (`git rev-parse refs/heads/feature/f1-03-database-foundation`) and confirm exact destination ref `refs/heads/feature/f1-03-database-foundation`.
     - Confirm `git rev-list --objects refs/heads/feature/f1-03-database-foundation` contains `0` `refs/agents/*` objects and `0` Class III paths.
     - Run §3 `#4B` fail-closed reachable-blob scan: `findings == 0`, and all `36` binary assets (`32` reachable blobs) resolved under §4 (`VERIFIED` or individual 7-field Owner exception scoped to Stage 7 Public push).
     - Confirm §8 Public Repository Metadata Hygiene review and Owner sign-off (`DEC-P12-09`) are complete and accepted.
  2. **Sole Authorized Push Command (Fully Qualified Explicit Refspec):**
     ```bash
     git push origin refs/heads/feature/f1-03-database-foundation:refs/heads/feature/f1-03-database-foundation
     ```
  3. **Absolute Push Prohibitions:** NEVER push `master`; NEVER run wildcard pushes, `--all`, `--mirror`, `--tags`, `--force`, bare `git push origin`, unrestricted push operations, or any `refs/agents/*` / `refs/heads/agents/*` refspec.
  4. **Qualified Object-Negotiation Statement:** Explicit refspec push transmits only commits, trees, and blobs reachable from `refs/heads/feature/f1-03-database-foundation` under normal Git pack negotiation; isolation of unreachable `refs/agents/*` objects relies on verified non-reachability (`git rev-list`) and exact refspecs, not an unqualified protocol-level guarantee.
  5. **Post-Push Verification:** Run `git ls-remote origin` and verify exclusively `refs/heads/feature/f1-03-database-foundation` with exact expected SHA, `0` `master` push from Plan 012, and `0` `refs/agents/*` refs.

---

## §8. Public Repository Metadata Hygiene

Because `https://github.com/FamosKS/SAKUVA.git` is Owner-confirmed as **`Public`** (sole intended push target: `feature/f1-03-database-foundation`), all committed files pushed in Stage 7 become publicly readable. **This documentation-only task does NOT modify existing files and does NOT create any local-only metadata file.**

### A. Deterministic Redaction Convention & Mandatory Stage 1B-1 Permanent-Document Rule

For all permanent public-facing Plan 012 documents (and any separately authorized future redaction), apply these exact deterministic placeholders while preserving all repository-relative paths, commit SHAs, file sizes, SHA-256 digests, and technical verification evidence:

| Sensitive Local Metadata Type | Standardized Public Placeholder |
|---|---|
| Local repository workspace root | `<LOCAL_WORKSPACE_ROOT>` |
| Local Tier 1 backup root | `<LOCAL_BACKUP_ROOT>` |
| Local temporary / restore directory root | `<LOCAL_TEMP_ROOT>` |
| Local OS user profile path | `<LOCAL_USER_PROFILE>` |
| Machine / host identifier | `<LOCAL_MACHINE_IDENTIFIER>` |

> **Mandatory Stage 1B-1 Pre-Publication Redaction Rule:**
> When generating the permanent public-facing `plans/012-workspace-preservation-and-safe-repository-recovery.md` in Stage 1B-1, **all literal local backup paths (including every occurrence of `D:\Backups\sakuva-p12\`), local workspace paths, local temp paths, local user paths, and machine identifiers MUST be replaced with the standardized placeholders above** (recording exact literal paths solely in local-only `LOCAL_PATH_MAP.json` if separately authorized), unless the Project Owner explicitly waives redaction of a specific non-sensitive item under `DEC-P12-09`.

### B. Local-Only Metadata Mapping (`LOCAL_PATH_MAP.json`) Governance

| Governance Dimension | Mandatory Specification |
|---|---|
| **Why necessary** | Preserves exact local filesystem paths required for local disaster recovery, backup verification, and local auditability without exposing workstation/user paths inside public repository documents. |
| **What it may contain** | Strictly key-value placeholder-to-local-path mappings (`<LOCAL_WORKSPACE_ROOT>`, `<LOCAL_BACKUP_ROOT>`, `<LOCAL_TEMP_ROOT>`, `<LOCAL_USER_PROFILE>`, `<LOCAL_MACHINE_IDENTIFIER>`), run ID, and creation timestamp. **NEVER** secrets, tokens, passwords, private keys, or `.env` values. |
| **Who may access it** | Project Owner / authorized local workstation OS account only. |
| **Where it may be stored** | Strictly **outside** the Git repository, inside `<LOCAL_BACKUP_ROOT>\run-<YYYYMMDD-HHMMSS>\LOCAL_PATH_MAP.json` (never inside `<LOCAL_WORKSPACE_ROOT>` or `sanitized-workspace/`). |
| **How it is protected** | Restrictive local OS file permissions (owner-account read/write only; no group/world/shared network read permissions) and optional local disk/volume encryption where available. |
| **How integrity is verified** | Record its SHA-256 checksum inside `<LOCAL_BACKUP_ROOT>\run-<YYYYMMDD-HHMMSS>\BACKUP_METADATA.json` (outside `sanitized-workspace/`) and verify non-modification before local recovery use. |
| **How prevented from entering public repo & shared archives** | Stored physically outside `<LOCAL_WORKSPACE_ROOT>`; explicitly excluded from `sanitized-workspace/`, `git-branches.bundle`, and any shared, exported, or public backup archive; absent from all Stage 5 literal-path staging lists; and verified absent via Stage 5/7 pre-commit/pre-push scans. |
| **Creation Authorization** | **NOT CREATED by this documentation task.** Stage 3 Layer 2 authorization **NEVER implicitly authorizes creating `LOCAL_PATH_MAP.json`**. Creation requires either a dedicated Layer 2 operational authorization or an explicit `LOCAL_PATH_MAP.json: AUTHORIZED` opt-in clause within Stage 3's Layer 2 authorization alongside `DEC-P12-09`. |
| **Retention** | Retained strictly for the active lifecycle of its paired backup run (`<LOCAL_BACKUP_ROOT>\run-<YYYYMMDD-HHMMSS>\`). Must NOT be retained indefinitely after the paired backup is retired. |
| **Disposal** | Disposal is strictly prohibited without ALL five conditions satisfied: (1) formal confirmation that the paired backup has been retired; (2) separate explicit Project Owner disposal authorization; (3) exact verified canonical file-path targeting (regular file, non-symlink check); (4) **NO wildcard deletion**; and (5) **NO movement into the repository, shared storage, or exported archives**. |

### C. Public Publication Controls

Before any future Stage 5 commit or Stage 7 push, conduct a dedicated read-only review of all proposed public-facing documents and artifacts checking explicitly for:
1. Absolute local workspace paths (`<DRIVE>:\<workspace-path>`, linked worktree paths),
2. User-specific names and OS profile paths (`<OS_USER_PROFILE_PATH>`),
3. Machine identifiers and hostnames,
4. Temporary-directory paths (`%TEMP%`, local log paths),
5. Local backup locations (`<DRIVE>:\<backup-path>`),
6. Credentials and secrets (covered by §3 `#4B` fail-closed scanner),
7. Internal operational metadata (e.g., Supabase project reference hostnames in `batch-report.yaml`, `plans/`, `docs/`, config/tests),
8. Unnecessary personal information.

*Previously observed `2026-11-26` Stage 2 occurrences awaiting Owner disposition (`DEC-P12-09`):* Windows user profile path in `plans/010-ph01-stabilization-verification-checkpoint.md` (committed at `HEAD` `72a8537`) and `plans/012-workspace-preservation-draft.md` (temporary draft — never committed); local workspace paths in `19` plan/report files; Supabase project reference hostname in `17` files + `batch-report.yaml`.

### D. Sanitization Integrity

Whenever redaction is separately authorized for any public-facing document:
1. Apply deterministic transformation rules from Subsection A only.
2. Perform a side-by-side diff review of original vs. sanitized content.
3. Run deterministic regex verification confirming sensitive local path patterns are not unintentionally retained.
4. Verify all necessary repository-relative references, SHAs, and technical evidence remain intact.
5. Escalate any uncertain metadata to explicit Project Owner review (`DEC-P12-09`).
6. **Non-Invasive Rule:** Do NOT automatically modify existing repository files during this revision task; any future authorized sanitization MUST NOT alter `.gitignore`, source code, Git history, or accepted backup artifacts.

### E. Publication Independence

A successful metadata sanitization review and Layer 3 acceptance **never** authorize Stage 5 local commits or Stage 7 GitHub publication. Each requires its own separate Layer 2 authorization.

---

## §9. Complete Owner Decision Register

### 9.1 Previously Confirmed Owner Decisions (Preserved Verbatim — Planning Decisions Only; Zero Execution Authorization)

| Decision ID | Original Scope | Confirmed Owner Decision | Status & Mandatory Distinctions |
|---|---|---|---|
| **`DEC-P12-01`** | Backup destination paths (Tier 1 & Tier 2) and transcript archival | **Tier 1 backup path:** `D:\Backups\sakuva-p12\` *(redacted to `<LOCAL_BACKUP_ROOT>` in permanent Stage 1B-1 file per `§8.A`)*; **Tier 2:** `Unknown / Not Established`; **Transcript archival:** **`NO`** | **CONFIRMED (Decision Only)** — Tier 1 path is Owner-confirmed; Tier 2 is NOT configured/approved; `transcript_full.jsonl` is excluded (`NO`). |
| **`DEC-P12-02`** | Class I–IV file classification rules & fail-closed security policy | **`YES`** | **CONFIRMED (Decision Only)** — Uncertain files never treated as safe. Binary assets and Class IV acceptance governed further by `DEC-P12-08` and `DEC-P12-10`. |
| **`DEC-P12-03`** | Disposition of deleted tracked file `D frontend/.env.example` | **`B`** *(Option B — Intended restoration from `HEAD`)* | **CONFIRMED (Decision Only)** — Subject to §5 preconditions and separate Layer 2 Stage 4B authorization. |
| **`DEC-P12-04`** | Disposition of `plans/002-custom-sakuva-skills-architecture.md` & `batch-report.yaml` | **`B`** *(Option B — Separate Commit: Commit 6)* | **CONFIRMED (Decision Only)** — Kept outside Commit 5; verified for content, classification, and §8 Public-repo metadata before staging/committing. |
| **`DEC-P12-05`** | Disposition of manual `.txt` drafts (`2` files) | **`A`** *(Option A — Backup Only)* | **CONFIRMED (Decision Only)** — Preserved in backup archive only; strictly excluded from Git commits. |
| **`DEC-P12-06`** | GitHub remote URL, repository visibility, and intended push branch | **GitHub remote:** `https://github.com/FamosKS/SAKUVA.git`; **Repository visibility:** `Public`; **Sole intended push target:** `feature/f1-03-database-foundation`; **`master` push:** `Not authorized` | **CONFIRMED (Decision Only — Unverified Remote State)** — URL and visibility are Owner-provided, not independently verified. Stage 6 and Stage 7 require separate Layer 2 authorizations. |
| **`DEC-P12-07`** | Permanent Plan 012 storage under `plans/` | **`YES`** + Blocker 2 specifics: permanent path `plans/012-workspace-preservation-and-safe-repository-recovery.md`; conditional deletion of `plans/012-workspace-preservation-draft.md` only after all 4 Owner conditions pass; **separate dedicated commit** (Commit 7) | **CONFIRMED (Decision Only)** — Split cleanly into **Stage 1B-1** (file creation + Layer 3 acceptance) and **Stage 1B-2** (separate Layer 2 deletion authorization), both executing strictly after Stage 4 and Stage 4B. Both remain **`NOT AUTHORIZED`**. |
| **`DEC-P12-08`** | Read-only binary asset verification policy for the `36` committed `.png`/`.ico` assets (§4) | **`YES`** (`2026-11-26T17:18:46+07:00`, Project Owner — policy approval only; Layer 2 execution NOT AUTHORIZED): Subject to all 8 mandatory Revision 6 conditions (individual verification of all 36 assets, 13-field inventory, verbatim parser identity/version, verbatim decode & embedded-content outcomes, no blanket allowlist, separate explicit 7-field Owner approval for any `DEC-P12-BIN-xx` exception, fail-closed handling). | **CONFIRMED (Policy Only — Zero Execution Authorization)** — Does NOT grant Layer 2 authorization to execute Stage 2 or inspect/decode any asset. Individual `DEC-P12-BIN-xx` exceptions (if any) remain unresolved pending authorized Stage 2 evidence. |
| **`DEC-P12-09`** | Public Repository Metadata Hygiene policy & `LOCAL_PATH_MAP.json` creation disposition (§8) | **`YES_NO_MAP`** (`2026-11-26T17:18:46+07:00`, Project Owner — metadata hygiene approved; `LOCAL_PATH_MAP.json` creation NOT AUTHORIZED): Mandatory replacement of all literal local backup-root references (including `D:\Backups\sakuva-p12\`) with `<LOCAL_BACKUP_ROOT>` in permanent public-facing Plan 012 with zero waiver; **`LOCAL_PATH_MAP.json` creation is explicitly NOT AUTHORIZED** unless the Project Owner issues a separate reversing decision + applicable Layer 2 authorization; all existing Revision 6 storage/retention/exclusion/disposal safeguards remain unchanged. | **CONFIRMED (Policy Only — Zero Execution Authorization)** — Does NOT authorize document editing, file creation/deletion, backup, Git, or network operations. Pre-Stage-5/7 repo-wide disposition sign-off on existing repository files (`§8.C`) remains separate and unresolved. |
| **Policy Decision A** *(No new `DEC` ID)* | Sensitive `Class III` path-only exclusion (§1.1, §1.2 `#2`) | **`YES`** (`2026-11-26`, Project Owner): All sensitive `Class III` files (including `.env.local`, `frontend/.env.local`, `backend/.env`, `supabase/.temp/**`, `*.pem`, `*.key`) MUST be handled exclusively through a separate path-only exclusion register rather than hashed file entries; zero opening, reading, parsing, hashing, or content-scanning; enforced strictly via path-based controls. | **CONFIRMED (Policy Constraint Only — Zero Execution Authorization)** — Applies across all future backup, recovery, synchronization, and cleanup procedures; supersedes `§1.3` Class IV inventory procedures. |
| **Policy Decision B** *(No new `DEC` ID)* | Filesystem metadata collection for sensitive `Class III` exclusions (§1.1, §1.2 `#2`) | **`NO`** (`2026-11-26`, Project Owner): Do NOT collect or record `size_bytes`, timestamps, filesystem metadata, or other file attributes for sensitive path-only exclusion register entries; exclusion mechanism MUST NOT require filesystem `stat()` or equivalent metadata inspection. | **CONFIRMED (Policy Constraint Only — Zero Execution Authorization)** — Restricts sensitive Class III exclusion records to explicitly permitted path-based metadata only. |
| **Manifest Architecture Principle** *(No new `DEC` ID)* | Three-way logical separation in `canonical-backup-manifest.json` (§1.2 `#2`, Option 2) | **`YES`** (`2026-11-26`, Project Owner — architectural principle only): (1) `Class I`/`II` `ELIGIBLE` hashed 6-field entries, (2) `Class IV` `§1.3.D` hashed exclusion records, and (3) sensitive `Class III` no-hash/no-metadata path-only exclusions remain logically separate; no sensitive `Class III` excluded path in hashed entries; no excluded path in backup payloads or published artifacts. | **CONFIRMED (Architectural Principle Only — Formal Schema Deferred)** — Does NOT authorize finalizing top-level JSON keys, register field names, formal JSON Schema, validator implementation, or automated exclusion-validation procedures (mandatory Pre-Stage-3 approval gate). |

### 9.2 Additional Unresolved Decisions Newly Required or Remaining Open (Zero Decisions Invented)

| Decision ID | Unresolved Decision Required from Project Owner | Status |
|---|---|---|
| **`DEC-P12-08`** *(Residual Downstream Exceptions Only)* | Policy approved in `§9.1` (`YES`). Remaining unresolved items: (a) separate Layer 2 Stage 2 execution authorization; and (b) individual 7-field Owner-approved exceptions (`DEC-P12-BIN-xx`), if any asset remains `NOT VERIFIED`, `SUSPICIOUS`, or `OWNER REVIEW REQUIRED` after Stage 2. | **`POLICY APPROVED (§9.1: YES) — LAYER 2 EXECUTION & ANY EXCEPTIONS UNRESOLVED`** |
| **`DEC-P12-09`** *(Residual Repo-Wide Pre-Stage-5/7 Sign-Off Only)* | Policy approved & `LOCAL_PATH_MAP.json` creation explicitly **NOT AUTHORIZED** in `§9.1` (`YES_NO_MAP`, unless reversed by a separate future Owner decision). Remaining unresolved items: (a) separate Layer 2 authorization before any Stage 1B-1 write; and (b) repo-wide Public-repo disposition sign-off on previously observed non-secret operational metadata in existing files (`WINDOWS_USER_PATH` in `plans/010`, `LOCAL_WORKSPACE_PATH` in `19` plan/report files, `SUPABASE_PROJECT_HOST` in `17` files + `batch-report.yaml`) prior to Stage 5/7. | **`POLICY APPROVED (§9.1: YES_NO_MAP); LOCAL_PATH_MAP NOT AUTHORIZED — REPO-WIDE SIGN-OFF UNRESOLVED`** |
| **Formal Manifest Schema & Validator Gate** *(Pre-Stage-3 Prerequisite; no new `DEC` ID)* | Separate proposal & explicit Project Owner approval required **before Stage 3 manifest freeze** (`§1.2 #2`) covering all five deferred elements: (1) exact top-level manifest JSON structure, (2) path-exclusion register field definitions, (3) formal JSON Schema, (4) validator design and implementation specification, and (5) automated exclusion-validation procedures. *(Approval of the architectural principles does NOT satisfy this gate.)* | **`UNRESOLVED — MANDATORY BEFORE STAGE 3 MANIFEST FREEZE`** |
| **`DEC-P12-10`** | §1.3 Phase 2 Owner acceptance of Class IV exclusions after reviewing the complete 12-field individual inventory of all `40` gitignored ephemeral files (never approved by count alone). | **`UNRESOLVED — OWNER DECISION REQUIRED`** |
| **`DEC-P12-11`** | Tier 2 separate physical backup media selection and verification (`Unknown / Not Established`). | **`UNRESOLVED — OWNER DECISION REQUIRED`** |
| **`DEC-P12-12`** | Tier 2 backup requirement policy: explicit Owner decision on whether Tier 1 local backup alone is sufficient for intermediate progression (deferring Stage 3B), OR whether Tier 2 independent physical media is required via conditional Stage 3B prior to Stage 5/7. *(Tier 1 never satisfies an explicit Tier 2 requirement.)* | **`UNRESOLVED — OWNER DECISION REQUIRED`** |
| **`DEC-P12-13`** | Disposition of local Revision 4, Revision 5, and Revision 6 draft files (`plans/012-workspace-preservation-and-safe-repository-recovery-revision-{4,5,6}-DRAFT.md`) once Stage 1B-1 creates permanent `plans/012-workspace-preservation-and-safe-repository-recovery.md` (retain untracked / backup-only vs. separate Stage 1B-2 conditional deletion under the same 4-condition rule as Revision 3 draft). | **`UNRESOLVED — OWNER DECISION REQUIRED`** |
| **Renewed Layer 1, Layer 2 & Layer 3 Gates** | **Renewed Layer 1 Document Approval** of the reconciled Plan 012 Revision 6 granted `2026-11-26T17:40:59+07:00` (Layer 1 only — historical pre-amendment Layer 1 approval preserved in `§13.5`); separate Layer 2 authorizations for Stages `2` (fresh/binary/Class IV), `3`, conditional `3B`, `4B`, `1B-1`, `1B-2`, `Pre-Stage-5 Revalidation`, `5`, `6`, and `7`, and Layer 3 Evidence Acceptance at every completed stage remain ungranted. | **`RENEWED LAYER 1 APPROVED (LAYER 1 ONLY); ALL LAYER 2 & LAYER 3 NOT GRANTED`** |

---

## §10. Project Owner Authorization & Evidence Acceptance Framework

Plan 012 Revision 6 enforces **three strictly independent authorization layers**. No layer implies, substitutes for, or automatically triggers another.

### Layer 1 — Document Approval

- **Meaning:** The Project Owner explicitly approves `Plan 012 Revision 6` as the governing execution specification.
- **Effect:** Establishes the governing plan rules, architecture, and controls ONLY. **Grants ZERO operational execution, file-write, backup, restoration, Git, or network authority.**

### Layer 2 — Stage Authorization

- **Meaning:** The Project Owner explicitly authorizes execution of **one specific operational stage**.
- **Mandatory Elements of Every Layer 2 Authorization:**
  1. **Stage ID** (exact stage identifier, e.g., `Stage 2`, `Stage 3`, `Stage 3B`, `Stage 4B`, `Stage 1B-1`, `Stage 1B-2`, `Pre-Stage-5 Revalidation`),
  2. **Exact scope** (target repository, target paths, or target refspec),
  3. **Allowed operations** (explicit bounded action list),
  4. **Prohibited operations** (explicit exclusions),
  5. **Preconditions** (verified entry conditions & prior Layer 3 acceptances),
  6. **Expected outputs** (response-only report vs. explicitly bounded artifact),
  7. **Stop conditions** (fail-closed halts),
  8. **Authorization reference** (date/time with timezone and exact Owner wording).
- **Non-Extension Rule:** Layer 2 authorization for one stage **NEVER** automatically extends to any subsequent stage.

### Layer 3 — Evidence Acceptance

- **Meaning:** After an authorized stage completes, the Project Owner reviews and explicitly accepts the evidence produced by that stage.
- **Mandatory Elements of Every Layer 3 Evidence Acceptance:**
  1. **Stage ID**,
  2. **Evidence reviewed** (exact reports, hashes, inventories, exit codes, command logs),
  3. **Validation results** (`PASS` / `NOT VERIFIED` / `FAIL`),
  4. **Unresolved findings**,
  5. **Accepted limitations** (e.g., Tier 2 `Unknown / Not Established` if explicitly accepted under `DEC-P12-12`),
  6. **Remaining dependencies**.
- **Non-Authorization Rule:** Layer 3 acceptance of evidence from a completed stage **NEVER** automatically authorizes the next stage.

### Authorization Independence (Absolute Non-Inference Prohibitions)

Operational authorization MUST NEVER be inferred from:
1. Approval of an earlier revision (`Revision 0`–`5` or `PH-02H`),
2. All confirmed Owner planning and policy decisions (including `DEC-P12-01`–`DEC-P12-09`, Policy Decisions A and B, and the Manifest Architecture Principle — no planning or policy decision independently grants operational authorization),
3. Coding agent recommendations,
4. Successful technical or documentation validation results,
5. Completion of an earlier stage,
6. Statements of intent to continue, or
7. Layer 3 acceptance of evidence from another stage.

---

## §11. Stage Dependency and Deadlock Analysis

### 11.1 Deadlocks & Contradictions Resolved Across Revisions 4 → 6

| Contradiction / Deadlock | Root Cause | Safe Resolution Implemented in Revision 6 |
|---|---|---|
| **1. Parallel `Stage 1B` || `Stage 4B` Working-Tree Mutation Conflict** | Revision 5's DAG ran `Stage 1B` and `Stage 4B` in parallel after Stage 4, violating Stage 4B's exact `-1` single-path `porcelain` delta verification (`§5.B`). | Serialized strictly: `Stage 4` → `Stage 4B` (Layer 3 accepted) → `DEC-P12-09` → `Stage 1B-1` (Layer 3 accepted) → `Stage 1B-2` (Layer 3 accepted) → **Pre-Stage-5 Working-Tree Revalidation Gate** (Layer 3 accepted) → `Stage 5`. |
| **2. Bundled File Creation & Destructive Draft Deletion (`Stage 1B`)** | Revision 5 authorized creating permanent Plan 012 and deleting draft files in one single Stage 1B authorization. | Split into independently authorized and accepted **`Stage 1B-1`** (create & verify permanent Plan 012) and **`Stage 1B-2`** (separate explicit deletion authorization granted ONLY after Stage 1B-1 Layer 3 acceptance). |
| **3. Missing Formal Post-Restoration Working-Tree Revalidation Gate** | Revision 5 relied only on brief mention of pre-commit `git status` count inside Stage 5. | Added dedicated **Pre-Stage-5 Working-Tree Revalidation Gate** requiring exact path-set reconciliation and per-path status verification against Stage 2 baseline + accepted Stage 4B, Stage 1B-1, and Stage 1B-2 deltas (porcelain count alone is insufficient). |
| **4. Unmodeled Conditional Tier 2 Gate (`DEC-P12-12`)** | Revision 5 lacked a conditional Tier 2 operational step if the Owner requires Tier 2 before Stage 5/7. | Added strictly conditional **`Stage 3B`** (invoked ONLY by explicit `DEC-P12-12` decision + separate Layer 2 auth; never auto-authorized/auto-required; Tier 1 never satisfies Tier 2). |
| **5. Stage 2 Entry Condition Mismatch (`§11.2` vs. `§11.4`)** | Revision 5's DAG placed Stage 2 strictly after Layer 1 while `§11.4` allowed pre-approval read-only auth without clarifying Stage 3 dependency. | Harmonized both sections: standalone pre-approval read-only inspection is allowed only under explicit Owner directive, whereas progression into Stage 3 strictly requires Layer 1 approval of Revision 6 AND Layer 3 acceptance of fresh Stage 2 evidence validated against Revision 6 scope. |

### 11.2 Verified Safe Operational Sequence (Strict Sequential DAG — Zero Parallel Workspace Mutations)

```text
[Stage 1 — Layer 1 Governance: Document Approval of Plan 012 Revision 6]
                           │
                           ▼
[Stage 2 — Layer 2 Auth → Read-Only Inspection → Layer 3 Acceptance]
  • Fresh baseline path-set & statuses, per-path .gitignore, Group A/B/C,
    fail-closed scans, §4 binary 13-field verification (w/ Step 3 parser & Step 5),
    §1.3 Phase 1 Class IV 12-field inventory, §5.A HEAD:frontend/.env.example
    preconditions, response-only manifest draft (point-in-time evidence only)
                           │
                           ▼
[Owner Pre-Backup Decisions & Formal Manifest Schema Gate]
  • Formal Manifest Schema & Validator Approval (§1.2 #2 — MANDATORY before Stage 3
    manifest freeze: exact top-level JSON structure, path-exclusion register field
    definitions, formal JSON Schema, validator spec, automated exclusion validation)
  • DEC-P12-08 (individual 7-field binary exceptions, if any; policy YES in §9.1)
  • DEC-P12-10 (Class IV Phase 2 exclusion acceptance from 12-field inventory)
  • DEC-P12-11 / DEC-P12-12 (Tier 2 media & whether Conditional Stage 3B is invoked)
  • LOCAL_PATH_MAP.json status: NOT AUTHORIZED under DEC-P12-09 (YES_NO_MAP) unless
    Project Owner issues a separate reversing decision + Layer 2 authorization (§8.B)
                           │
                           ▼
[Stage 3 — Layer 2 Auth → Tier 1 Backup & #5A/#5B Restore Tests]
  • Preserves UNMODIFIED original workspace; freezes canonical-backup-manifest.json
    (three-way separation; zero access/stat/hash on sensitive Class III paths)
  • LOCAL_PATH_MAP.json NOT CREATED under DEC-P12-09 (YES_NO_MAP) unless separately
    reversed by Owner & explicitly opt-in authorized in Layer 2
                           │
                           ▼
[Conditional Stage 3B — ONLY IF explicitly required by DEC-P12-12 + Separate Layer 2 Auth]
  • Tier 2 Independent Physical Media Copy & Checksum Verification
  • (Never auto-authorized/auto-required; Tier 1 never satisfies an explicit Tier 2 requirement)
                           │
                           ▼
[Stage 4 — Layer 3 Evidence Acceptance Gate for Stage 3 (and Stage 3B if invoked)]
                           │
                           ▼
[Stage 4B — Layer 2 Auth → Isolated frontend/.env.example Restore → Layer 3 Acceptance]
  • Single-path git restore from HEAD; isolated delta record (Stage 3 manifest immutable)
                           │
                           ▼
[Owner Public-Repo Metadata Hygiene Decision (DEC-P12-09)]
  • Confirms §8 redaction for permanent Plan 012 (<LOCAL_BACKUP_ROOT>) & repo-wide metadata
                           │
                           ▼
[Stage 1B-1 — Layer 2 File-Write Auth → Create Permanent Plan 012 → Layer 3 Acceptance]
  • (Historical ID 1B; executes strictly AFTER Stage 4 & Stage 4B)
  • Writes §8-redacted plans/012-workspace-preservation-and-safe-repository-recovery.md
                           │
                           ▼
[Stage 1B-2 — Separate Layer 2 Deletion Auth → Conditional Draft Deletion → Layer 3 Acceptance]
  • Granted ONLY after Stage 1B-1 Layer 3 acceptance (4 conditions verified + DEC-P12-13)
                           │
                           ▼
[Pre-Stage-5 Working-Tree Revalidation Gate — Layer 2 Read-Only Auth → Layer 3 Acceptance]
  • Exact path-set & per-path status reconciliation against Stage 2 baseline + accepted
    Stage 4B, Stage 1B-1, and Stage 1B-2 deltas (porcelain count alone is insufficient)
                           │
                           ▼
[Stage 5 — Layer 2 Auth → Literal-Path Staging & Commits 1–7 → Layer 3 Acceptance]
                           │
                           ▼
[Stage 6 — Layer 2 Auth → Configure origin & git ls-remote → Layer 3 Acceptance]
                           │
                           ▼
[Stage 7 — Layer 2 Auth → Explicit Push feature/f1-03-database-foundation ONLY
          → Post-Push ls-remote Verification → Layer 3 Acceptance]
```

### 11.3 Mandatory Eight-Point Dependency Checks Verified

- Backup operations write strictly outside `<LOCAL_WORKSPACE_ROOT>` and cannot overwrite or destroy the original workspace.
- `canonical-backup-manifest.json` remains immutable once frozen in Stage 3 and accepted in Stage 4; no downstream reclassification occurs.
- Class IV Phase 1 inventory and Phase 2 Owner acceptance (`DEC-P12-10`) complete strictly before Stage 3 preservation decisions.
- Binary asset verification (§4) completes strictly before Stage 3/3B copying and Stage 7 Public publication.
- Stage 4B `.env.example` restoration executes alone after Stage 4 acceptance via an isolated delta record and never invalidates accepted Stage 3 backup evidence.
- §8 Public Repository Metadata Hygiene review (`DEC-P12-09`) and Stage 1B-1 redaction complete strictly before Stage 5 commits and Stage 7 Public push.
- **Pre-Stage-5 Working-Tree Revalidation Gate** deterministically verifies exact path sets and per-path statuses (not merely count) before Stage 5; Stage 5 literal-path staging + per-commit scan prevents unreviewed, Class III/IV, or `.txt` files from entering Git commits.
- Stage 7 push cannot occur without Stage 6 Layer 3 acceptance, pre-push gates, and explicit Layer 2 Stage 7 authorization.

### 11.4 Complete Per-Stage Lifecycle & Authorization Matrix (All 8 Criteria Per Stage)

*Explicit Independence Rule: Authorization for any stage listed below NEVER authorizes any other stage. Historical Stage IDs `1B-1` and `1B-2` execute strictly AFTER Stage 4 and Stage 4B (never immediately after Stage 1).*

| Stage | Layer / Gate Type | Activity | 1. Entry Conditions & 2. Required Prior-Stage Evidence | 3. Required Owner Authorization | 4. Permitted Operations | 5. Expected Outputs | 6. Exit Conditions | 7. Failure Conditions | 8. Recovery / Escalation Procedure |
|---|---|---|---|---|---|---|---|---|---|
| **Stage 1** | **Layer 1 Governance** | Plan review & Document Approval | Complete Revision 6 `.md` file + completion/validation evidence; *Prior evidence:* Rev 5 review & Rev 6 validation | **Layer 1 Document Approval** of Plan 012 Revision 6 | Owner review only (zero agent operations) | Recorded Layer 1 approval decision | Explicit approval of `Plan 012 Revision 6` recorded | Unresolved review objections | Revise into Revision 7 draft; zero execution |
| **Stage 2** | **Layer 2 Operational + Layer 3 Acceptance** | Read-only inspection (fresh baseline path-set/statuses, path-only per-path `.gitignore`, Group A/B/C, fail-closed scans on `ELIGIBLE` inputs only, §4 13-field binary verification w/ parser & Step 5, §1.3 Phase 1 12-field Class IV inventory subordinate to Class III precedence, §5.A preconditions, manifest draft) | Renewed Layer 1 approved for operational pipeline *(Note: Owner may issue a standalone pre-approval read-only directive, but Stage 3 entry strictly requires renewed Layer 1 approval + Stage 2 evidence validated against approved Rev 6 scope with zero intervening mutations)*; *Prior evidence:* None required | **Separate explicit Layer 2 Stage 2 authorization** *(does NOT authorize Stage 3 or any write; `DEC-P12-08: YES` approves policy only)* | Strictly read-only inspection & in-memory scans on eligible inputs only; strict Class III path-only exclusion (zero open/read/hash/scan/`stat()` per Policy Decisions A & B); all 10 §3 prohibitions enforced | **Response-only** point-in-time report, 13-field binary inventory, 12-field Class IV inventory, manifest draft, zero-write proof | Response delivered; `git status` unchanged & `staged == 0`; **Layer 3 Stage 2 Evidence Acceptance** recorded | Missing mandatory doc; `exit 128` Git error; scanner error; any accidental write or Class III access attempt | Halt immediately; report exact error/finding without printing secrets; escalate to Owner |
| **Stage 3** | **Layer 2 Operational** *(Layer 3 at Stage 4)* | Tier 1 backup (`<LOCAL_BACKUP_ROOT>\run-<timestamp>\`) & `#5A`/`#5B` restoration testing | Renewed Layer 1 approved; Stage 2 Layer 3 accepted (fresh, zero intervening workspace drift); **Mandatory Formal Manifest Schema & Validator Gate separately approved by Project Owner (§1.2 `#2`: exact top-level JSON structure, path-exclusion register field definitions, formal JSON Schema, validator design/spec, automated exclusion-validation procedures)**; all 36 binary assets `VERIFIED` or individual Stage-3 Owner exception (`DEC-P12-08`); Class IV Phase 2 accepted (`DEC-P12-10`); `DEC-P12-11/12` decided; workspace quiescent; *Prior evidence:* Stage 2 report + manifest draft + approved formal manifest schema | **Separate explicit Layer 2 Stage 3 authorization** *(under `DEC-P12-09: YES_NO_MAP`, `LOCAL_PATH_MAP.json` creation is explicitly **NOT AUTHORIZED** unless reversed by a separate Owner decision + explicit Layer 2 opt-in clause; does NOT authorize Stage 3B, 4B, 1B-1, or 5)* | Create timestamped Tier 1 backup dir, freeze `canonical-backup-manifest.json` (three-way separation; zero access/hash/`stat()` on sensitive Class III paths), copy authorized `ELIGIBLE` files, create local `git-branches.bundle`, compute `SHA256SUMS.txt` & `POST_SHA256SUMS` on `ELIGIBLE` files only, run `#5A`/`#5B` restore tests with path-set-only Class III exclusion checks, safe verified temp cleanup | Tier 1 backup dir + verification & restoration evidence report; zero writes to `<LOCAL_WORKSPACE_ROOT>` | 100% hash/path/count match; `PRE == POST`; `0` Class III/IV overlap via path-set check; `#5A` & `#5B` pass (`2` refs, exact SHAs, `0` agent refs); safe temp cleanup verified | Non-quiescent drift; missing formal manifest schema approval; checksum mismatch; bundle ref mismatch; uncertain temp dir ownership; unverified asset | Mark run `INVALID_INCOMPLETE`; leave uncertain temp dirs untouched; zero repo writes; escalate to Owner |
| **Stage 3B** *(Conditional)* | **Conditional Layer 2 Operational** *(Layer 3 at Stage 4)* | Tier 2 Independent Physical Media copy & checksum verification | **Invoked ONLY if explicitly required by Owner under `DEC-P12-12`** + verified separate physical media (`DEC-P12-11`) + Stage 3 passed; *Prior evidence:* Stage 3 Tier 1 verified hashes & metadata *(Never auto-authorized or auto-required; Tier 1 never satisfies an explicit Tier 2 requirement)* | **Separate explicit Layer 2 Stage 3B authorization** *(does NOT authorize Stage 4B, 1B-1, or 5)* | Copy verified Tier 1 backup run (excluding any unauthorized paths; protecting `LOCAL_PATH_MAP.json` per `§8.B`) onto separate physical media & verify 100% SHA-256 match | Verified Tier 2 physical media checksum report | 100% SHA-256 match on separate physical media verified | Media unavailable, write error, checksum mismatch | Mark Tier 2 copy `INVALID_INCOMPLETE`; do NOT claim Tier 2 operational; halt and report to Owner |
| **Stage 4** | **Layer 3 Evidence Acceptance Gate** | Backup evidence review for Stage 3 (and conditional Stage 3B if invoked) | Stage 3 completed (and Stage 3B completed if required by `DEC-P12-12`); *Prior evidence:* Stage 3 verification, quiescence, `#5A`/`#5B` restore report (+ Stage 3B report if invoked) | **Layer 3 Owner Evidence Acceptance** *(does NOT authorize Stage 4B, 1B-1, or 5)* | Owner review & acceptance only | Recorded Layer 3 Stage 4 acceptance (evidence reviewed, limitations, explicit Tier 2 status) | Owner explicitly accepts Stage 3 (and Stage 3B if invoked) backup evidence | Unresolved backup/restore discrepancy or unmet Tier 2 requirement | Hold all repository writes; diagnose or re-run Stage 3/3B under fresh Layer 2 authorization |
| **Stage 4B** | **Layer 2 Operational + Layer 3 Acceptance** | Isolated `frontend/.env.example` restoration from `HEAD` (`72a8537`) | Stage 4 Layer 3 accepted (original workspace preserved); all 7 §5.A preconditions passed; **zero concurrent Stage 1B activity**; *Prior evidence:* Stage 2 `HEAD:frontend/.env.example` scan & blob SHA + Stage 4 acceptance | **Separate explicit Layer 2 Stage 4B file-restoration authorization** *(does NOT authorize Stage 1B-1 or 5)* | Single-path `git restore --source=72a85371776b2bd5aa55210ce303016f0c560772 --worktree -- frontend/.env.example` + pre/post hash, path-set, & non-printing scan verification | Restored `frontend/.env.example` + isolated Stage 4B delta evidence record | Disk SHA-256 == `HEAD` blob SHA-256; post-restore scan `PASS`; exact path-set shows ONLY ` D frontend/.env.example` cleared; **Layer 3 Stage 4B acceptance** recorded | Non-zero exit; SHA-256 mismatch; `FINDING`/`NOT VERIFIED`; any unexpected path change | Do NOT accept restoration; preserve state (zero autonomous reset/delete); report to Owner |
| **Stage 1B-1** *(Historical ID `1B`; runs AFTER Stage 4 & 4B)* | **Layer 2 Operational + Layer 3 Acceptance** | Persist permanent, §8-redacted `plans/012-workspace-preservation-and-safe-repository-recovery.md` | Layer 1 approved; Stage 4 & Stage 4B Layer 3 accepted; `DEC-P12-09` redaction confirmed (`<LOCAL_BACKUP_ROOT>` rule applied unless explicitly waived); *Prior evidence:* Approved Rev 6 + Stage 4 & 4B acceptances | **Separate explicit Layer 2 Stage 1B-1 file-write authorization** *(does NOT authorize Stage 1B-2 deletion or Stage 5)* | Write permanent §8-redacted `plans/012-workspace-preservation-and-safe-repository-recovery.md`; verify regular file, non-symlink, SHA-256, complete/readable, zero literal sensitive local paths, zero unique draft loss | Permanent `.md` file + isolated Stage 1B-1 creation delta evidence record | Permanent file verified complete, readable, and properly redacted; all 4 draft-retention verification checks passed; **Layer 3 Stage 1B-1 acceptance** recorded | Write failure; incomplete/unreadable file; unredacted sensitive local path; unique draft info missing | Do NOT delete any draft; stop immediately; report exact state to Owner |
| **Stage 1B-2** *(Historical ID `1B`; runs AFTER Stage 1B-1)* | **Layer 2 Operational + Layer 3 Acceptance** | Conditional deletion / disposition of `plans/012-workspace-preservation-draft.md` (and `DEC-P12-13` Rev 4/5/6 drafts) | **Stage 1B-1 Layer 3 acceptance recorded** (all 4 deletion conditions independently accepted by Owner); `DEC-P12-13` decided; *Prior evidence:* Stage 1B-1 acceptance & SHA-256 verification | **Separate explicit Layer 2 Stage 1B-2 deletion authorization** *(never bundled into Stage 1B-1; does NOT authorize Stage 5)* | Exact literal-path deletion of `plans/012-workspace-preservation-draft.md` (and exact authorized `DEC-P12-13` draft files only; zero wildcards; non-symlink check) | Isolated Stage 1B-2 deletion/disposition delta evidence record | Exact authorized draft path(s) removed; permanent Plan 012 & all other files verified intact; **Layer 3 Stage 1B-2 acceptance** recorded | Any of 4 conditions unmet; path uncertainty; deletion error; unexpected file affected | Halt immediately; leave uncertain paths untouched; report exact state to Owner |
| **Pre-Stage-5 Revalidation** | **Layer 2 Read-Only Operational + Layer 3 Acceptance** | Deterministic post-restoration & post-1B working-tree revalidation gate | Stage 4B, Stage 1B-1, and Stage 1B-2 all Layer 3 accepted; `DEC-P12-09` repo-wide Public-repo sign-off recorded; *Prior evidence:* Stage 2 baseline + accepted Stage 4B, 1B-1, and 1B-2 deltas | **Separate explicit Layer 2 Pre-Stage-5 read-only revalidation authorization** *(does NOT authorize Stage 5)* | Read-only `git status --porcelain -uall`, exact path-set & per-path status diff against `Stage 2 baseline + Stage 4B delta + Stage 1B-1 delta + Stage 1B-2 delta`, path-only per-path `.gitignore` re-check on sensitive paths (zero `stat()`/metadata/content reads per Policy Decisions A & B), `git diff --cached --name-only == 0` | Response-only deterministic path-set & per-path status reconciliation report | **Exact path-set AND every individual path status match expected reconciled set** (porcelain count alone is insufficient); `0` unexpected paths; `0` unexplained status transitions; `0` unignored sensitive files; **Layer 3 Revalidation acceptance** recorded | **Any** unexpected path, unexplained status transition, staged residue, or unignored sensitive file | **BLOCK Stage 5 immediately**; zero commits; report exact diff anomalies to Owner |
| **Stage 5** | **Layer 2 Operational + Layer 3 Acceptance** | Controlled local Git commits (literal-path staging & Commits `1`–`7` on `feature/f1-03-database-foundation`) | **Pre-Stage-5 Revalidation Layer 3 accepted**; `DEC-P12-09` Public-repo sign-off recorded; *Prior evidence:* Pre-Stage-5 Revalidation acceptance | **Separate explicit Layer 2 Stage 5 commit authorization** *(does NOT authorize Stage 6 or 7)* | Explicit literal-path `git add -- <paths>`, per-commit `git diff --cached`, staged-blob fail-closed scan, and `git commit` for Commits `1`–`7` | 7 local commit SHAs on `feature/f1-03-database-foundation` + per-commit verification report | All 7 commits match exact approved groups; `0` wildcards; `0` `.txt`/Class III/IV files committed; **Layer 3 Stage 5 acceptance** recorded | Staged set mismatch; non-`PASS` staged scan; unreviewed file detected | Stop immediately before committing; zero autonomous destructive resets; report `git status` & SHAs to Owner |
| **Stage 6** | **Layer 2 Operational + Layer 3 Acceptance** | GitHub remote preparation / configuration (`origin` → `https://github.com/FamosKS/SAKUVA.git`) | Stage 5 Layer 3 accepted; *Prior evidence:* Stage 5 commit SHAs & clean verification | **Separate explicit Layer 2 Stage 6 remote-config authorization** *(does NOT authorize Stage 7 push)* | `git remote add origin https://github.com/FamosKS/SAKUVA.git`, `git remote -v`, read-only `git ls-remote origin` | Configured `origin` + independent remote state verification output | `origin` points to exact Owner-confirmed URL; `git ls-remote origin` independently verified; zero pushes performed; **Layer 3 Stage 6 acceptance** recorded | Remote unreachable; unexpected non-empty remote refs; URL mismatch | Stop immediately; do NOT modify remote further or push; escalate to Owner |
| **Stage 7** | **Layer 2 Operational + Layer 3 Acceptance** | Explicit single-branch GitHub push (`feature/f1-03-database-foundation` ONLY; never `master`) | Stage 6 Layer 3 accepted; exact source/dest ref check passed; pre-push reachable-blob scan `PASS` with all 36 binary assets `VERIFIED` or individual Stage-7 Owner exception; `0` `refs/agents/*`; `DEC-P12-09` sign-off; *Prior evidence:* Stage 6 acceptance + pre-push audit | **Separate explicit Layer 2 Stage 7 push authorization** *(never inferred from DEC-P12-06 or Stage 6)* | Single explicit command: `git push origin refs/heads/feature/f1-03-database-foundation:refs/heads/feature/f1-03-database-foundation` + post-push `git ls-remote origin` | Remote branch updated + post-push `git ls-remote origin` verification log | Push exits `0`; `git ls-remote origin` confirms ONLY `refs/heads/feature/f1-03-database-foundation` at exact SHA, `0` `master` push from Plan 012, `0` `refs/agents/*`; **Layer 3 Stage 7 acceptance** recorded | Pre-push gate fails; unexpected remote ref or post-push anomaly | Block push on pre-push failure; on post-push incident stop immediately and alert Owner for credential rotation & containment |

---

## §12. Recovery and Rollback Procedures

1. **Failed or Non-Quiescent Backup (Stage 3 / Conditional Stage 3B):** Mark `<LOCAL_BACKUP_ROOT>\run-<timestamp>\` (or Tier 2 target) as `INVALID_INCOMPLETE`; do NOT modify `<LOCAL_WORKSPACE_ROOT>` or proceed to commits; diagnose drift and obtain fresh confirmation before a new timestamped backup run.
2. **Security Scan `FINDING`, `NOT VERIFIED`, or Binary Asset `SUSPICIOUS` / `OWNER REVIEW REQUIRED`:** Halt immediately at the active gate; report literal path/blob SHA, category/reason, and 4-category accounting without printing secret values; escalate to the Project Owner.
3. **Missing Confirmed Mandatory Critical Document:** Halt immediately; report exact missing literal path; never create replacement documents or infer alternate filenames.
4. **Failed Stage 4B `frontend/.env.example` Restoration:** Do NOT accept restoration; preserve current state (no autonomous reset/delete); report exact non-printing verification failure to the Owner.
5. **Failed Pre-Stage-5 Working-Tree Revalidation Gate:** Block Stage 5 immediately; do NOT stage or commit; report every unexpected path, unexplained status transition, or unignored sensitive file to the Project Owner.
6. **Stage 5 Commit Rollback (Pre-Push Only):** Never run destructive resets (`git reset --hard`, `git checkout --`, `git clean -fd`) autonomously; preserve state, report commit SHAs and `git status`, and await explicit Owner authorization.
7. **Post-Push Public-Repository Incident (Stage 7):** Stop immediately; alert the Owner to rotate/revoke any exposed credentials and perform repository containment under separate authorization.
8. **Uncertain Temporary Restore Directory or `LOCAL_PATH_MAP.json` Disposal Safety (`§2 #5`, `§8.B`):** Do NOT delete; leave paths untouched and report exact paths and condition to the Owner.

---

## §13. Revision 5 → Revision 6 Change Mapping, Security-Control Preservation, Validation & Blockers

### 13.1 Revision 5 → Revision 6 Eight-Group Correction Mapping

| # | Approved Correction Group (+ Owner Clarification) | Target Section(s) in Revision 6 | Status |
|---:|---|---|---|
| **1** | `§8.B`: `LOCAL_PATH_MAP.json` retention (paired backup lifecycle), 5-condition disposal, backup/archive exclusions (`git-branches.bundle`, shared/exported/public archives), & explicit non-implicit creation auth | `§8.B`, `§1.2 #5`, `§9.2 (DEC-P12-09)`, `§11.4 (Stage 3)`, `§12 #8` | **APPLIED** |
| **2** | `§8.A`, `§8.C`, & `Stage 1B-1`: Generic local-path placeholders in `§8.C` + mandatory `<LOCAL_BACKUP_ROOT>` redaction in permanent Stage 1B-1 Plan 012 | `§8.A`, `§8.C`, `§0.3`, `§9.1 (DEC-P12-01)`, `§11.4 (Stage 1B-1)` | **APPLIED** |
| **3** | `§11.2`: Sequential dependency (`Stage 4` → `Stage 4B` → `DEC-P12-09` → `Stage 1B-1` → `Stage 1B-2` → deterministic **Pre-Stage-5 Working-Tree Revalidation Gate** verifying exact path sets & per-path statuses beyond porcelain count → `Stage 5`) | `§11.1`, `§11.2`, `§11.3`, `§11.4`, `§5.D`, `§4.E`, `§12 #5` | **APPLIED** |
| **4** | `§11.4`: Independent Layer 2 authorization & Layer 3 evidence acceptance for `Stage 1B-1` (permanent file creation) and `Stage 1B-2` (conditional draft deletion) | `§11.4`, `§11.1`, `§11.2`, `§0.4`, `§6.1 (Commit 7)`, `§9.1 (DEC-P12-07)`, `§9.2 (DEC-P12-13)` | **APPLIED** |
| **5** | `§11.2` & `§11.4`: `Layer / Gate Type` column, historical `Stage 1B` chronological warning, & strictly conditional `Stage 3B` (never auto-authorized/auto-required; Tier 1 never satisfies Tier 2) | `§1.2 #1`, `§4.E`, `§9.2 (DEC-P12-12)`, `§11.1`, `§11.2`, `§11.4` | **APPLIED** |
| **6** | `§3`: Explicit point-in-time evidence qualification of Stage 2 outputs (never final security approval; stale on any workspace change) | `§3` (Stage 2 Boundary Banner), `§11.2`, `§11.4 (Stage 2)` | **APPLIED** |
| **7** | `§4.A`: Verbatim recording of Step 3 trusted local parser identity/version + decode outcome & Step 5 unexpected embedded-content inspection outcome | `§4.A`, `§4.B`, `§4.C` | **APPLIED** |
| **8** | `§11.2` & `§11.4`: Harmonized Stage 2 entry conditions (standalone pre-approval read-only directive vs. Layer 1 + fresh Stage 2 evidence required for Stage 3) | `§11.2`, `§11.4 (Stage 2)` | **APPLIED** |

### 13.2 Security-Control Preservation Checklist (Revision 3, 4 & 5 Controls)

| # | Preserved Security & Governance Invariant | Revision 6 Location | Status |
|---:|---|---|---|
| 1 | `git bundle list-heads` & `git bundle verify` pre-checks | `§2 #5B` | **PRESERVED** |
| 2 | Empty isolated temporary repository verification (`0` pre-existing refs/objects) | `§2 #5B` | **PRESERVED** |
| 3 | Explicit fetching of approved refs into `refs/heads/` | `§2 #5B` | **PRESERVED** |
| 4 | Complete restored-ref & symbolic-ref enumeration (`2` refs, bit-for-bit SHAs) | `§2 #5B` | **PRESERVED** |
| 5 | Agent (`52`) and unexpected ref isolation | `§2 #5B`, `§3 #5`, `§7` | **PRESERVED** |
| 6 | Scanner metadata requirements, `10 MiB` ceiling, strict `UTF-8`/`UTF-16` scope, & 4-category accounting | `§1.2 #3`, `§3 #4B` | **PRESERVED** |
| 7 | No unsupported binary safety claims; fail-closed `NOT VERIFIED`; honest qualified `PASS` | `§1.2 #3`, `§3 #4B`, `§4` | **PRESERVED & STRENGTHENED** |
| 8 | 13-field individual binary inventory (`36` `.png`/`.ico`), 7-field checksum-bound Owner exceptions, zero blanket allowlists | `§4` (A–E) | **PRESERVED & STRENGTHENED** |
| 9 | Two-Phase 12-field Class IV inventory (`40` gitignored files); never approved by count alone | `§1.3` (A–E) | **PRESERVED** |
| 10 | Single frozen immutable `canonical-backup-manifest.json` outside `sanitized-workspace/` with three-way logical separation & Class III path-only / zero-`stat()` exclusion (Policy Decisions A & B; formal schema deferred to Pre-Stage-3 gate) | `§1.1`, `§1.2 #2`, `§1.3.D`, `§2`, `§5.D`, `§11.4` | **PRESERVED & STRENGTHENED** |
| 11 | Critical document Groups A, B, C + zero replacement creation | `§2 #4`, `§12 #3` | **PRESERVED** |
| 12 | Individual `.gitignore` path check (`0`/`1`/`128`) + zero `.gitignore` edits | `§0.4`, `§3 #1` | **PRESERVED** |
| 13 | Transcript archival remains `NO` + preserved conditional fail-closed & encrypted offline safeguards | `§1.2 #6` | **PRESERVED** |
| 14 | Run-scoped temp-directory ownership, canonical-path, non-symlink checks & zero wildcard cleanup | `§2 #5`, `§12 #8` | **PRESERVED** |
| 15 | Stage 2 strictly read-only, response-only (all 10 prohibitions) & point-in-time evidence only | `§3`, `§11.4` | **PRESERVED & STRENGTHENED** |
| 16 | Isolated Stage 4B `frontend/.env.example` restoration policy (7 preconditions, single-path restore, post-Stage-4) | `§5` (A–D) | **PRESERVED** |
| 17 | `LOCAL_PATH_MAP.json` strict external storage, explicit opt-in creation, lifecycle retention, & 5-condition disposal | `§8.B` | **STRENGTHENED** |
| 18 | Independent Three-Layer Authorization Model (Layer 1 / Layer 2 / Layer 3) & 7 non-inference prohibitions | `§10`, `§11.4` | **PRESERVED & STRENGTHENED** |
| 19 | Literal-path staging only (`git add .` / `-A` / `-u` prohibited) & deterministic Pre-Stage-5 Revalidation Gate | `§6.2`, `§11.4` | **PRESERVED & STRENGTHENED** |
| 20 | `feature/f1-03-database-foundation` sole intended push target; `master` strictly prohibited | `§0.4`, `§7`, `§11.4` | **PRESERVED** |

### 13.3 Documentation Validation Summary

- **`DOCUMENTATION VALIDATION: PASS`** — All eight correction groups, three additional Owner clarifications, Policy Decisions A & B, Option 2 three-way logical manifest separation, the mandatory Pre-Stage-3 formal manifest schema/validator approval gate, `DEC-P12-08` (`YES`) / `DEC-P12-09` (`YES_NO_MAP`) synchronization, and Cross-Section Consistency Reconciliation (`C-1`–`C-3`, `A-1`–`A-6`) applied cleanly across Revision 6; zero internal contradictions across `§0`–`§13`; zero deferred manifest schema decisions prematurely finalized; zero invented `DEC` identifiers or decisions for `DEC-P12-10`–`DEC-P12-13`; Revisions 3, 4, and 5 preserved untouched.
- **`RENEWED LAYER 1 APPROVAL: GRANTED (2026-11-26T17:40:59+07:00 — Layer 1 Only; Zero Operational Execution Authority)`**
- **`OPERATIONAL VALIDATION: NOT PERFORMED`**
- **`EXECUTION AUTHORIZATION: NOT GRANTED`**

> *Disclaimer:* `DOCUMENTATION VALIDATION: PASS` verifies document integrity only. It does **NOT** establish repository security, backup completeness, binary asset safety, restoration success, or operational readiness.

### 13.4 Outstanding Operational Blockers Requiring Explicit Project Owner Decisions

1. **Blocker 1 — Renewed Layer 1 Document Approval of Amended Plan 012 Revision 6 (`Stage 1`):** **RESOLVED AT LAYER 1 ONLY** — `RENEWED LAYER 1 APPROVAL GRANTED` (`2026-11-26T17:40:59+07:00`, Project Owner; historical pre-amendment Layer 1 approval preserved in `§13.5`). Grants zero operational execution authority; all operational stages remain blocked by Blockers 2–9 below.
2. **Blocker 2 — Layer 2 Stage 2 Read-Only Inspection & Verification Authorization (`DEC-P12-08: YES` Policy Approved; Layer 2 NOT GRANTED):** Separate explicit Layer 2 authorization to execute fresh Stage 2 read-only baseline inspection, 13-field binary verification of the `36` committed `.png`/`.ico` assets (with Step 3 parser & Step 5 embedded-content evidence), and 12-field Phase 1 inventory of the `40` gitignored ephemeral files (strictly subordinate to Class III path-only exclusion precedence; response-only).
3. **Blocker 3 — Binary Asset Exception Decisions (`DEC-P12-08` / `DEC-P12-BIN-xx`):** Individual 7-field Owner decisions for any binary asset remaining `NOT VERIFIED`, `SUSPICIOUS`, or `OWNER REVIEW REQUIRED` after Stage 2 verification (blocks Stage 3/3B and Stage 7).
4. **Blocker 4 — Class IV Phase 2 Exclusion Acceptance (`DEC-P12-10`):** Owner classification decision after reviewing the complete 12-field inventory of all `40` gitignored files (blocks Stage 3).
5. **Blocker 5 — Mandatory Pre-Stage-3 Formal Manifest Schema & Validator Approval (`§1.2 #2`):** Separate proposal and explicit Project Owner approval required **before Stage 3 manifest freeze** covering all five deferred elements: (1) exact top-level manifest JSON structure, (2) path-exclusion register field definitions, (3) formal JSON Schema, (4) validator design and implementation specification, and (5) automated exclusion-validation procedures. *(Approval of architectural principles does NOT satisfy this blocker.)*
6. **Blocker 6 — Tier 2 Physical Media & Conditional Stage 3B Decision (`DEC-P12-11` & `DEC-P12-12`):** Selection/verification of Tier 2 physical media (`Unknown / Not Established`) and explicit Owner decision on whether Tier 1 alone suffices for intermediate stages or conditional Stage 3B is required prior to Stage 5/7.
7. **Blocker 7 — Public Repository Metadata Hygiene Repo-Wide Pre-Stage-5/7 Sign-Off (`DEC-P12-09: YES_NO_MAP` Policy Approved; `LOCAL_PATH_MAP.json` Creation NOT AUTHORIZED):** Policy approved with mandatory `<LOCAL_BACKUP_ROOT>` redaction (zero waiver) and `LOCAL_PATH_MAP.json` creation explicitly **NOT AUTHORIZED** unless reversed by a separate Owner decision + Layer 2 authorization. Remaining unresolved item: Owner disposition on observed non-secret operational metadata in existing repository files (`§8.C`) prior to Stage 5/7.
8. **Blocker 8 — Draft File Disposition (`DEC-P12-13`):** Owner disposition of Revision 4, Revision 5, and Revision 6 draft `.md` files once Stage 1B-1 creates permanent `plans/012-workspace-preservation-and-safe-repository-recovery.md` and Stage 1B-2 is authorized.
9. **Blocker 9 — Independent Layer 2 Stage Authorizations & Layer 3 Evidence Acceptances (`Stages 3, conditional 3B, 4, 4B, 1B-1, 1B-2, Pre-Stage-5 Revalidation, 5, 6, 7`):** Every operational stage remains **`NOT AUTHORIZED`** and requires separate Layer 2 authorization plus Layer 3 acceptance per §10 & §11.

### 13.5 Approval Record

```yaml
plan_id: Plan 012
revision: Revision 6
status: PLAN 012 REVISION 6 — RENEWED LAYER 1 APPROVED
predecessor_rev5_preserved: plans/012-workspace-preservation-and-safe-repository-recovery-revision-5-DRAFT.md
predecessor_rev4_preserved: plans/012-workspace-preservation-and-safe-repository-recovery-revision-4-DRAFT.md
predecessor_rev3_preserved: plans/012-workspace-preservation-draft.md
permanent_target_path: plans/012-workspace-preservation-and-safe-repository-recovery.md
layer_1_document_approval: RENEWED LAYER 1 APPROVAL GRANTED
renewed_layer_1_approval:
  decision: "YES"
  status: "RENEWED LAYER 1 APPROVAL GRANTED"
  timestamp: "2026-11-26T17:40:59+07:00"
  approver: Project Owner
  additional_notes: "None"
  approval_scope: "Applies exclusively to the reconciled Plan 012 Revision 6 document and its documented policies, constraints, decision records, prerequisites, and operational stage definitions at Layer 1. Grants ZERO Layer 2 operational authorization, ZERO Layer 3 evidence acceptance, and ZERO authority to execute Stage 1, Stage 2, or any subsequent operational stage."
  approval_evidence: "Project Owner Decision: YES — RENEWED LAYER 1 APPROVAL GRANTED. The Project Owner formally approves the reconciled Plan 012 Revision 6 document at Layer 1. Layer 2: NOT GRANTED. Layer 3: NOT GRANTED. No operational execution is authorized by this instruction."
historical_layer_1_approval_pre_amendment:
  status: SUPERSEDED_BY_POST_APPROVAL_AMENDMENTS
  scope_note: "Applies strictly to the pre-amendment Plan 012 Revision 6 text prior to Policy Decisions A & B, Option 2 three-way manifest separation, formal manifest schema Stage 3 gate, and C-1..C-3 / A-1..A-6 cross-section reconciliation. Preserved strictly as historical record."
  initial_approval_timestamp: "2026-11-26T17:10:25+07:00"
  confirmation_timestamp: "2026-11-26T17:14:41+07:00"
  approver: Project Owner
  historical_evidence: "Decision: APPROVED — LAYER 1 DOCUMENT APPROVAL. I approve the exact document plans/012-workspace-preservation-and-safe-repository-recovery-revision-6-DRAFT.md as the governing execution specification for Plan 012. Authorization scope: Layer 1 only. This approval grants zero operational execution authority."
recorded_policy_decisions:
  DEC-P12-08:
    decision: "YES"
    status: "YES — POLICY APPROVED; LAYER 2 EXECUTION NOT AUTHORIZED"
    timestamp: "2026-11-26T17:18:46+07:00"
    approver: Project Owner
  DEC-P12-09:
    decision: "YES_NO_MAP"
    status: "YES — METADATA HYGIENE APPROVED; LOCAL_PATH_MAP CREATION NOT AUTHORIZED"
    timestamp: "2026-11-26T17:18:46+07:00"
    approver: Project Owner
    consequence: "LOCAL_PATH_MAP.json creation is NOT AUTHORIZED unless the Project Owner issues a separate reversing decision and applicable Layer 2 authorization."
  policy_decision_a_class_iii_path_only_exclusion:
    decision: "YES"
    timestamp: "2026-11-26T17:26:15+07:00"
    approver: Project Owner
    scope: "All sensitive Class III files handled exclusively through separate path-only exclusion register; zero open/read/parse/hash/scan."
  policy_decision_b_filesystem_metadata_restriction:
    decision: "NO"
    timestamp: "2026-11-26T17:26:15+07:00"
    approver: Project Owner
    scope: "No size_bytes, timestamps, filesystem metadata, or stat() inspection for sensitive Class III path-only exclusion register entries."
  manifest_architecture_principle_three_way_separation:
    decision: "YES"
    timestamp: "2026-11-26T17:33:05+07:00"
    approver: Project Owner
    scope: "Option 2 three-way logical separation (Class I/II ELIGIBLE hashed 6-field entries; Class IV §1.3.D hashed exclusions; sensitive Class III no-hash/no-metadata path-only exclusions). Architectural principle only; formal schema, JSON keys, register field names, validator spec, and automated validation remain deferred."
layer_2_stage_authorizations_granted: []
layer_3_evidence_acceptances_recorded: []
unresolved_owner_decisions:
  - "DEC-P12-08 (residual: separate Layer 2 Stage 2 execution authorization & any post-Stage-2 individual 7-field DEC-P12-BIN-xx exceptions)"
  - "DEC-P12-09 (residual: pre-Stage-5/7 repo-wide Public-repo metadata sign-off on existing repository files)"
  - "Formal Manifest Schema & Validator Gate (§1.2 #2 — mandatory before Stage 3 manifest freeze: exact top-level JSON structure, path-exclusion register field definitions, formal JSON Schema, validator design/spec, automated exclusion-validation procedures)"
  - DEC-P12-10
  - DEC-P12-11
  - DEC-P12-12
  - DEC-P12-13
documentation_validation: PASS
operational_validation: NOT PERFORMED
execution_authorization: NOT GRANTED
```

---

`PLAN 012 REVISION 6 — RENEWED LAYER 1 APPROVED`

`NO OPERATIONAL EXECUTION AUTHORIZED`

`DOCUMENTATION PREPARATION ONLY`
