# SAKUVA — Plan 018 Revision 2
## F6-02 Local Demo & Release-Readiness Plan (December 7, 2026 Milestone)

- **Plan ID:** `018`
- **Revision:** `2`
- **Status:** `COMPLETED (LOCAL DEMO & RELEASE MATERIALS — HUMAN DEC 6 DRY-RUN PENDING)`
- **Created:** `2026-12-02`
- **Last Revised:** `2026-12-02`
- **Executed:** `2026-12-02`
- **Roadmap Phase / Task:** `PH-06` — Stabilization and release readiness / Task `F6-02` (*Prepare approved APK/web release, backup/restore evidence, and demo materials* — **strictly bounded to Local Demo & Release Materials Only**)
- **Target Presentation Milestone:** `2026-12-07` (Lecturer Progress Presentation)
- **Repository:** `D:\Flutter\sakuva`
- **Branch:** `feature/f1-03-database-foundation`
- **Baseline Checkpoint HEAD:** `fe0f9e3ab5051986ee71d3f006bbc4788874e9be` (`chore: checkpoint PH-02 through PH-05 implementation`)
- **Approval Required From:** Project Owner
- **Implementation Authorization:** `GRANTED — WAVES 0–5 LOCAL DEMO & RELEASE MATERIALS ONLY (2026-12-02)` *(Explicit Project Owner approval received on `2026-12-02` via `EXECUTION AUTHORIZATION — SAKUVA F6-02` for Plan 018 Revision 2, Waves 0–5, reconciling the authoritative `23`-entry post-Plan-017 working-tree baseline and approving all `9` synthetic demo accounts [`ayu`, `budi`, `cohort01`–`cohort06`, `admin`]. `GATE-18-03` [roadmap synchronization & Git checkpoint], source/test/migration/config/dependency edits, `.env*` access, `F6-FIND-01`/`02`/`03` remediation, `F6-BLK-01` closure, `WS-7`/`M-07`, and remote/production operations remain explicitly `NOT AUTHORIZED`.)*

---

## 1. Controlling Project Owner Decisions & Planning Evidence Baseline

### 1.1 Controlling Governance Decisions (`2026-12-02`)

| Governance Item | Binding Status for Plan 018 Revision 2 |
|---|---|
| `F6-01` (Local Verification & Stabilization) | `ACCEPTED — COMPLETE WITH LIMITATIONS` (under approved [`Plan 016 Revision 2`](file:///d:/Flutter/sakuva/plans/016-f6-01-verification-and-stabilization.md)) |
| `F6-02` Authorized Scope | **`LOCAL DEMO & RELEASE MATERIALS ONLY`** (target: `2026-12-07` lecturer progress presentation) |
| `F6-BLK-01` (Chrome DevTools visual responsive viewport check) | **`OPEN`** — retained as an environmental limitation (closure excluded from Plan 018) |
| `F6-FIND-01` (`2/8` local API benchmarks > `1500ms` p95) | **`DEFERRED`** until after the `2026-12-07` demo |
| `F6-FIND-02` (`PH-02` `/` L323 & `/budgets` L255 `>` vs `>=` at `100%`) | **`DEFERRED`** until after the `2026-12-07` demo |
| `F6-FIND-03` (`CORS_ALLOWED_ORIGINS` env-parsing conflict) | **`DEFERRED`** until after the `2026-12-07` demo |
| `WS-7 / M-07` (Destructive quiz DB removal) | **`DEFERRED / BLOCKED`** (quiz feature hold point `FR-19 REMOVED` remains active) |
| `REMOTE-C01` & `REMOTE-D10` (Remote Supabase & remote migrations) | **`PENDING / UNVERIFIED`** (strictly excluded) |
| `P11-D08` (Under-18 institutional/legal consent review) | **`OUTSTANDING`** (external prerequisite before any real-user pilot) |
| Remote / Production Deployment | **`NOT AUTHORIZED`** |
| Source-Code / Test / Migration / Dependency Remediation | **`NOT AUTHORIZED`** |
| `F6-02` Execution Authorization | **`NOT AUTHORIZED`** (`PENDING_APPROVAL`) |

### 1.2 Verified Evidence Baseline (From Accepted `F6-01` & `F6-02` Readiness Assessment)

No verification claims in this plan are invented; every baseline fact comes from accepted `F6-01` evidence recorded in [`docs/DEVELOPMENT_ROADMAP.md`](file:///d:/Flutter/sakuva/docs/DEVELOPMENT_ROADMAP.md) and [`plans/016-f6-01-verification-and-stabilization.md`](file:///d:/Flutter/sakuva/plans/016-f6-01-verification-and-stabilization.md):

- **Automated regression (`Verified PASS`):** `supabase test db` `210/210` (`8/8` files, local `127.0.0.1:55422`, no `db reset`), `supabase db lint --schema public` `0/0`, `pytest backend/tests -v` `129/129`, OpenAPI parity `65/65` (`0` broken `$ref`s), `npm --prefix frontend test` `117/117`, `tsc --noEmit` `0`, `eslint .` `0/0`, `next build --webpack` `exit 0`, `dart format` `67` files (`0` changed), `flutter analyze --no-pub` `0` issues, `flutter test --no-pub` `226/226`.
- **Security & privacy (`Verified PASS`):** `REV-01` allowlist scan `SERVICE_ROLE_REFS=0` (`205` files, `0` `.env*` accessed), `0` admin personal `SELECT` RLS policies, `M-06` quiz freeze (`0` grants, `404` API, `403` PostgREST), User A/B isolation, forged `user_metadata` admin `403`, anti-double-counting `409`, `C-05` `422`, WS-6 `20 req/60s` `429` + headers, immutable audit triggers (`UPDATE`/`DELETE` blocked), `0` secrets in logs.
- **Performance (`F6-C02`/`F6-C03` `Verified PASS`; `F6-C01` `COMPLETE WITH LIMITATIONS`):** `POST /api/v1/forecast/run` `p95=891.70ms <= 2000ms`; WS-6 single-process bursts `1`/`4`/`8`/`12` all `200 OK` (`max_counter=13 <= 20`, `0` leaks); `6/8` `F6-C01` endpoints `<= 1500ms` p95 (`544ms`–`855ms`), `2/8` exceeded locally (`GET /api/v1/forecast/latest` `2946.17ms`, `GET /api/v1/learning/contextual` `1656.68ms` — `F6-FIND-01`).
- **UAT (`F6-D2` Physical Android `Verified PASS`; `F6-D1` Live SSR `Verified PASS` / Visual Chrome `BLOCKED`):** USB-connected physical **`Infinix X6833B`** (`1027525362008986`, Android `14` / API `34`, `1080x2460`) passed Dashboard (`5` tabs, Safe-to-Spend placeholder), `/app/forecast`, `/app/guidance` (`read -> completed` DB persistence, `BUDGETS` `action_target` deep-link, zero quizzes), `User A -> B` isolation, and `0` logcat errors/overflows (`F6-OBS-01` transient note retained). Live Next.js SSR verified `9/9` user routes, `5/5` admin routes + fail-closed `Akses terbatas`, `PH-03 A06-01`, `PH-04` `/forecast`, `/guidance`, and under-18 `307 -> /onboarding`; Chrome visual viewport verification remains `BLOCKED` (`F6-BLK-01`).

---

## 2. Objective, Scope, Deliverables & Explicit Exclusions

### 2.1 Objective

Prepare a complete, reproducible, credential-safe **local demonstration and release-materials package** for the **`2026-12-07`** lecturer progress presentation, demonstrating SAKUVA's integrated MVP across local Supabase (`127.0.0.1:55421`/`55422`), loopback-bound FastAPI (`127.0.0.1:8000`), loopback-bound Next.js User & Admin portals (`127.0.0.1:3000`), and physical Android (`Infinix X6833B` via USB `adb reverse`, with `Medium_Phone_API_37.0` emulator as documented fallback), backed by `.env*`-isolated reproducible local build hashes, data-classified non-destructive local backup/restore verification, and an honest Known Limitations & Governance Disclosure Sheet.

### 2.2 Planning vs. Execution Activity Boundary

| Activity Class | Examples | Current Authorization State |
|---|---|---|
| **Planning Activity (Completed Now)** | Preflight baseline capture, authoring & revising [`plans/018-f6-02-local-demo-and-release-readiness.md`](file:///d:/Flutter/sakuva/plans/018-f6-02-local-demo-and-release-readiness.md) (Rev 1 → Rev 2), document-level whitespace & baseline validation | **AUTHORIZED & COMPLETE** *(Planning only)* |
| **Execution Activities (Waves 0–5 below)** | Demo dataset provisioning, startup runbook creation, slide/script creation, isolated Next.js & local debug APK build checksum verification, data-classified `pg_dump` & isolated restore rehearsal, disclosure sheet creation, Dec 6 dress rehearsal | **`PENDING PROJECT OWNER AUTHORIZATION`** *(Do NOT execute until explicit approval of `Plan 018 Revision 2`)* |

### 2.3 Explicit Local Temporary Scratch Directory (`R018-05`)

All temporary non-repository execution files (ephemeral APK build input JSON, isolated Next.js build workspace, local `pg_dump` archive, synthetic demo ownership inventory) MUST reside strictly outside `D:\Flutter\sakuva\` inside an explicit local Windows user-profile temporary directory accessible to the Antigravity executor:

- **Explicit Scratch Path:** **`%LOCALAPPDATA%\sakuva-f602-tmp\`** (e.g., `C:\Users\A1404VA\AppData\Local\sakuva-f602-tmp\`).
- **No ChatGPT-Internal Path Assumptions:** Do NOT assume ChatGPT-internal paths or undocumented runtime directories exist in Antigravity.
- **Filesystem & Security Controls:** Inherited Windows user-profile NTFS ACLs (restricted to the current local Windows user), strictly outside the Git repository, zero real-user data, zero persisted credentials or service-role keys.
- **Cleanup & Retained-Evidence Policy:**
  - Ephemeral APK `--dart-define-from-file` JSON: deleted immediately inside `try ... finally` after `flutter build apk --debug` (`exists() == False` verified).
  - Isolated Next.js build directory (`%LOCALAPPDATA%\sakuva-f602-tmp\frontend-isolated-build\`): deleted immediately after recording route table and SHA-256 digests.
  - Temporary `pg_dump` archive (`%LOCALAPPDATA%\sakuva-f602-tmp\sakuva_public_f602_backup.sql`): deleted immediately after verifying isolated restore parity and recording its SHA-256 digest in `DEL-05`.
  - Non-sensitive retained evidence (checksums, parity tables, pre/post counts, rehearsal timing logs) is recorded cleanly in `DEL-05` (`docs/demo/F6_02_RELEASE_READINESS_EVIDENCE.md`).
  - Remove `%LOCALAPPDATA%\sakuva-f602-tmp\` cleanly at Wave 5 closeout (after synthetic demo inventory is no longer needed or archived cleanly post-demo without secrets).

### 2.4 Planned Deliverables (All Execution Deliverables: `PENDING PROJECT OWNER AUTHORIZATION`)

Upon explicit Project Owner approval of `Plan 018 Revision 2`, execution will produce a narrowly scoped demo documentation bundle under `docs/demo/` (zero edits to application source, tests, migrations, dependencies, configuration, `plans/016*`, `plans/017*`, or `docs/DEVELOPMENT_ROADMAP.md` except optional progress recording in `plans/018-f6-02-local-demo-and-release-readiness.md`):

| ID | Deliverable | Target Path (Upon Approval) | Purpose | Execution Status |
|---|---|---|---|---|
| `DEL-01` | Local Demo Startup Runbook & Synthetic Dataset Spec | `docs/demo/LOCAL_DEMO_RUNBOOK.md` | Reproducible local startup for Supabase, loopback-bound FastAPI (`127.0.0.1:8000`), loopback-bound Next.js (`127.0.0.1:3000`), physical Android `Infinix X6833B` (`adb reverse`), emulator fallback, `REV-05` synthetic `*.demo2026.*@example.invalid` dataset design, and post-demo cleanup procedure (zero `.env*` reads, zero credentials). | **`PENDING PROJECT OWNER AUTHORIZATION`** |
| `DEL-02` | Lecturer Presentation Script & Timed Demo Walkthrough | `docs/demo/DEMO_PRESENTATION_SCRIPT.md` | Minute-by-minute 10–15 min walkthrough across Android Mobile, Next.js User Portal, and Next.js Admin Portal covering `PH-01`–`PH-05` flows, fallback branches, and Q&A guardrails. | **`PENDING PROJECT OWNER AUTHORIZATION`** |
| `DEL-03` | Demo Slide Deck Outline & Technical Talking Points | `docs/demo/DEMO_SLIDES_AND_TALKING_POINTS.md` | Slide-by-slide outline, architecture diagram talking points, verified metrics ledger (`PH-01`–`F6-01`), and factual Q&A responses (zero invented numbers). | **`PENDING PROJECT OWNER AUTHORIZATION`** |
| `DEL-04` | Known Limitations & Governance Disclosure Sheet | `docs/demo/KNOWN_LIMITATIONS_AND_GOVERNANCE_DISCLOSURE.md` | Explicit academic disclosure of `F6-BLK-01`, `F6-FIND-01`/`02`/`03`, `F6-OBS-01`, `WS-7`/`M-07`, `REMOTE-C01`/`D10`, `P11-D08`, Safe-to-Spend placeholder, WS-6 fail-closed `HTTP 502` multi-worker burst behavior, local Docker container port posture, Windows desktop exclusion, and local-only verification boundary. | **`PENDING PROJECT OWNER AUTHORIZATION`** |
| `DEL-05` | Build Reproducibility, Backup/Restore & Rehearsal Evidence Ledger | `docs/demo/F6_02_RELEASE_READINESS_EVIDENCE.md` | Recorded SHA-256 checksums & build outputs for `.env*`-isolated Next.js Webpack build and local debug APK (`app-debug.apk`), data-classification preflight + dependency inventory + isolated local `pg_dump`/restore parity evidence, loopback port-binding proof, pre-demo checklist, and `2026-12-06` dress rehearsal log. | **`PENDING PROJECT OWNER AUTHORIZATION`** |
| `DEL-06` | Ephemeral Local Temporary Workspace *(Outside Repo)* | `%LOCALAPPDATA%\sakuva-f602-tmp\` | Temporary non-repo workspace for `.env*`-isolated Next.js build mirror, ephemeral APK `--dart-define-from-file` JSON, temporary `pg_dump` file, and synthetic ownership inventory — deleted per Section 2.3 policy and never committed or staged. | **`PENDING PROJECT OWNER AUTHORIZATION`** |

### 2.5 Explicit Exclusions (Strictly Prohibited Under Plan 018 Revision 2)

1. Production or staging deployment (web, API, mobile, or database).
2. Remote Supabase operations, remote migrations, `supabase db push`, `supabase db reset`, or `REMOTE-C01` / `REMOTE-D10` inspection.
3. Remote Git operations (`push`, `pull`, `fetch`), branch changes, staging (`git add`), or commits (`git commit`) without separate explicit operational authorization.
4. Android release signing (keystore generation/signing) or production release publication (Play Store / public hosting).
5. Any application source-code, test, migration, dependency, or configuration remediation.
6. Implementation or remediation of `F6-FIND-01`, `F6-FIND-02`, or `F6-FIND-03`.
7. Attempting to close `F6-BLK-01` (Chrome DevTools visual responsive verification remains `OPEN`).
8. `WS-7 / M-07` activation or any destructive quiz database SQL.
9. Quiz feature implementation (`FR-19 REMOVED` hold point remains active).
10. Real-user pilot activation (`P11-D08` institutional/legal review remains `OUTSTANDING`).
11. Any operation requiring protected credentials, service-role keys, production access, or inspecting/reading/hashing/printing/moving/renaming/deleting/modifying `.env*` files (including `.env.local` and `frontend/.env.example`).

---

## 3. Dependencies & Pre-Existing Repository Baseline Manifest

### 3.1 Technical & Operational Dependencies

- Accepted `F6-01` (`COMPLETE WITH LIMITATIONS`) and checkpoint `fe0f9e3ab5051986ee71d3f006bbc4788874e9be`.
- Host Docker Desktop running with healthy local Supabase containers (`127.0.0.1:55421` API, `127.0.0.1:55422` PostgreSQL).
- Local Python 3.13 + FastAPI dependencies, Node.js + `frontend/node_modules`, and Flutter SDK + Android SDK (`adb`, `Medium_Phone_API_37.0` AVD).
- Physical USB-connected **`Infinix X6833B`** (`1027525362008986`, Android `14` / API `34`) for primary demo rehearsal & `2026-12-07` live mobile showcase (with `Medium_Phone_API_37.0` emulator as documented fallback if USB device is unavailable).

### 3.2 Pre-Existing Working-Tree Baseline Manifest (`2026-12-02` Preflight — Must Be Preserved Verbatim)

Verified read-only on branch `feature/f1-03-database-foundation`, HEAD `fe0f9e3ab5051986ee71d3f006bbc4788874e9be`, **`0` staged entries**:

- **Tracked Modified (`1`):** ` M docs/DEVELOPMENT_ROADMAP.md`
- **Tracked Unstaged Deletion (`1`):** ` D frontend/.env.example` *(never restore, stage, read, or touch)*
- **Pre-Existing Untracked (`19`):**
  - `17` original excluded artifacts (`batch-report.yaml`, `docs/plans/PLAN_014_PH05_DOCUMENTATION_CONTRACT_SYNCHRONIZATION.md`, `docs/proposals/PH-05_PRODUCT_SCOPE_CHANGE_PROPOSAL.md`, plus `14` pre-existing draft/text files under `plans/`).
  - `plans/016-f6-01-verification-and-stabilization.md` *(preserve intact)*
  - `plans/017-import-lenz-antigravity-skills.md` *(preserve intact)*
- **Added by Planning (`1`):** `plans/018-f6-02-local-demo-and-release-readiness.md` *(this plan, Revision 2)*

**Corrected Git Acceptance Criterion (Mandatory):** Plan 018 does **NOT** require a clean Git working tree. Instead, acceptance requires **exact preservation of all `21` pre-existing baseline entries plus this plan**, zero unauthorized modifications, zero unauthorized staging (`0` staged), and zero commits.

---

## 4. Ordered Execution Waves & Hardened Procedures (All Waves: `PENDING PROJECT OWNER AUTHORIZATION`)

> **STOP GATE:** None of Waves 0–5 below may start until the Project Owner explicitly approves `Plan 018 Revision 2`.

### Wave 0 — Credential-Safe Preflight & Baseline Lock (`PENDING PROJECT OWNER AUTHORIZATION`)

1. Verify branch (`feature/f1-03-database-foundation`), HEAD (`fe0f9e3ab5051986ee71d3f006bbc4788874e9be`), `0` staged files, and exact preservation of all `21` pre-existing baseline entries + Plan 018 (`git status --short`).
2. Verify local Docker & Supabase availability **without emitting credentials** (omit raw `supabase status`):
   - `docker info --format "{{.ServerVersion}}"`
   - `docker ps --filter "name=supabase" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"`
   - Local TCP socket checks on `127.0.0.1:55421` and `127.0.0.1:55422`.
3. Create explicit local temporary directory `%LOCALAPPDATA%\sakuva-f602-tmp\` outside the repository (`R018-05`) and confirm it is empty/ready and outside `D:\Flutter\sakuva\`.
4. Record pre-run local PostgreSQL row counts across `auth.users` and all `public.*` base tables (especially `admin_audit_logs` and `admin_analytics_access_logs`) via `docker exec supabase_db_sakuva psql -U postgres -d postgres`.

### Wave 1 — `.env*`-Isolated Build Reproducibility & Key Provenance (`R018-01`, `R018-04`, `PENDING PROJECT OWNER AUTHORIZATION`)

#### 1A. Approved Local Publishable Key Provenance (`R018-04`)

- **Sole Approved Non-`.env*` Source:** Local Docker Supabase CLI runtime metadata (`supabase status -o json`) invoked **strictly inside a silent in-memory Python child process (`capture_output=True`)** that extracts ONLY the local public client key (`PUBLISHABLE_KEY`, falling back to `ANON_KEY` if named so), immediately clears every other field (`SERVICE_ROLE_KEY`, DB URL, JWT secret) in RAM, never prints/logs/persists raw CLI output, and never passes the key in shell command-line arguments.
- **Hard Rules:** Never use a service-role key; never read any `.env*` file; never print or log the key.
- **Fail-Closed STOP Condition:** If no valid local publishable/anon key is obtained via this silent in-memory procedure without touching `.env*` or using a service-role key, **STOP** Wave 1 immediately and report the provenance blocker.

#### 1B. `.env*`-Isolated Next.js Webpack Build Reproducibility (`R018-01`)

Running `next build --webpack` directly inside `D:\Flutter\sakuva\frontend\` causes Next.js (`@next/env`) to automatically read `frontend/.env.local` even when shell env vars are set. To guarantee **verifiable `.env*` isolation** without ever inspecting, reading, hashing, printing, moving, renaming, deleting, or modifying any `.env*` file in the repository:

1. Construct an isolated temporary build workspace at `%LOCALAPPDATA%\sakuva-f602-tmp\frontend-isolated-build\` by copying **only** an explicit non-`.env*` source/config allowlist from `frontend/` (`package.json`, `package-lock.json`, `next.config.ts`, `tsconfig.json`, `postcss.config.mjs`, `eslint.config.mjs`, `app/`, `components/`, `lib/`, `schemas/`, and `public/` if present), skipping every path whose basename matches `.env*` **before any file-content access**, and linking/junctioning read-only `node_modules` (`mklink /J` or clean directory copy without touching `.env*`).
2. Assert programmatically BEFORE building that `0` files matching `.env*` exist anywhere inside `%LOCALAPPDATA%\sakuva-f602-tmp\frontend-isolated-build\`.
3. Execute `next build --webpack` inside `%LOCALAPPDATA%\sakuva-f602-tmp\frontend-isolated-build\` with process-memory env vars ONLY (`NEXT_PUBLIC_SUPABASE_URL=http://127.0.0.1:55421`, `FASTAPI_BASE_URL=http://127.0.0.1:8000`, `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY=<approved in-memory key per R018-04>`).
4. Verify build output: **`exit 0`**, all `17` expected dynamic/static routes present, and **ZERO `- Environments: .env*` lines emitted by Next.js** (proving zero `.env*` loading occurred).
5. Record SHA-256 digests of `.next/BUILD_ID` and server route manifests in `DEL-05`, then delete `%LOCALAPPDATA%\sakuva-f602-tmp\frontend-isolated-build\` cleanly.
6. **Fail-Closed STOP Condition:** If `.env*` isolation cannot be proven (e.g., `- Environments: .env*` appears or isolated copy/build fails), **STOP** the Next.js build verification and report the blocker. Never weaken production config or move/rename `frontend/.env.local`.

#### 1C. Local Debug APK Reproducibility & Integrity (`R018-04`)

1. Write an ephemeral `--dart-define-from-file` JSON strictly outside the repository at `%LOCALAPPDATA%\sakuva-f602-tmp\sakuva_f602_dd.json` containing `SUPABASE_URL=http://127.0.0.1:55421`, `SUPABASE_PUBLISHABLE_KEY=<approved in-memory key per R018-04>`, `API_BASE_URL=http://127.0.0.1:8000`, `SAKUVA_ENV=development`, `ALLOW_LOCAL_LOOPBACK_HTTP=true`.
2. Execute `flutter build apk --debug --dart-define-from-file=%LOCALAPPDATA%\sakuva-f602-tmp\sakuva_f602_dd.json` inside a `try ... finally` block that **unconditionally deletes** `sakuva_f602_dd.json` and verifies `exists() == False` immediately after the command exits.
3. Record exact artifact path (`build/app/outputs/flutter-apk/app-debug.apk`), byte size, and SHA-256 checksum (`Get-FileHash -Algorithm SHA256`) in `DEL-05`.
4. Confirm debug-only posture (no release keystore signing, no publication, `D-03`/`P11-D05` compile-time release HTTPS guard untouched).

### Wave 2 — Data-Classified Backup & Dependency-Inventoried Isolated Restore Rehearsal (`R018-02`, `R018-03`, `PENDING PROJECT OWNER AUTHORIZATION`)

#### 2A. Mandatory Data-Classification Preflight Before Backup (`R018-02`)

Before running any `pg_dump` against live local `postgres`:

1. Execute read-only classification queries inside `supabase_db_sakuva` checking:
   - Distinct email domains in `auth.users` (must be `100%` synthetic `@example.invalid` / known local seed domains; `0` real personal email domains).
   - Row counts and synthetic-only status of `public.profiles`, `public.consent_records`, `public.expense_transactions`, `public.income_transactions`, `public.daily_expense_summaries`, `public.admin_audit_logs`, and `public.admin_analytics_access_logs` (confirming `0` real personal, financial, authentication-credential, or production PII rows exist).
2. Record exact classification outcome (`SYNTHETIC_LOCAL_ONLY_VERIFIED` vs `SENSITIVE_OR_UNCLASSIFIED_BLOCKED`) in `DEL-05` BEFORE writing any dump file.
3. **Fail-Closed STOP Condition:** Do NOT copy real user data into temporary backup artifacts. If the local database cannot be confirmed `100%` synthetic/safe for full `public` backup, **STOP** immediately and request Project Owner direction. Never silently substitute a filtered backup while still claiming full-table parity.

#### 2B. Dependency Inventory & Isolated Bootstrap Procedure (`R018-03`)

Do NOT assume a minimal `auth.users` stub alone is sufficient. Before creating the isolated restore database:

1. Run a read-only dependency inventory against live `postgres` documenting:
   - Installed extensions (`pg_extension`, e.g., `pgcrypto`, `uuid-ossp`) and their target schemas.
   - Cluster roles referenced by `public` grants and RLS policies (`pg_roles`: `anon`, `authenticated`, `service_role`, `postgres`).
   - Cross-schema Supabase functions/objects referenced by `public` RLS policies, triggers, functions, and FK constraints (e.g., `auth.uid()`, `auth.jwt()`, `auth.role()`, `auth.users(id)`).
   - Complete list of `public` tables, FK constraints, triggers, functions, and RLS policies.
2. Execute `docker exec supabase_db_sakuva pg_dump -U postgres -d postgres --schema=public --no-owner --no-privileges` into `%LOCALAPPDATA%\sakuva-f602-tmp\sakuva_public_f602_backup.sql`, recording byte size and SHA-256 digest (zero credentials emitted).
3. Create an isolated temporary database strictly separate from live `postgres`: `CREATE DATABASE sakuva_f602_restore_verify;`.
4. Run the documented isolated bootstrap inside `sakuva_f602_restore_verify`:
   - Enable only the inventoried required extensions.
   - Create minimal `auth` schema + stub `auth.uid()`, `auth.jwt()`, `auth.role()` functions matching referenced signatures.
   - Create minimal `auth.users(id uuid PRIMARY KEY)` table populated **ONLY with the minimum synthetic/reference UUIDs referenced by `public` FKs** — **ZERO copied passwords, encrypted hashes, tokens, emails, credentials, or unnecessary PII**.
5. Restore `%LOCALAPPDATA%\sakuva-f602-tmp\sakuva_public_f602_backup.sql` into `sakuva_f602_restore_verify` with `ON_ERROR_STOP=1` (failing closed on any SQL/constraint/dependency error).
6. Verify exact live-vs-restore `public` table-count and per-table row-count parity ONLY when restore completed cleanly with `0` errors.
7. Tear down ONLY the temporary restore DB (`DROP DATABASE sakuva_f602_restore_verify;`), delete `%LOCALAPPDATA%\sakuva-f602-tmp\sakuva_public_f602_backup.sql`, and confirm live `postgres` row counts remain `100%` unchanged (zero `supabase db reset`, zero live DB mutation, zero audit row deletion).
8. **Fail-Closed STOP Condition:** If required cross-schema dependencies cannot be safely bootstrapped or exact parity cannot be achieved without mutating live `postgres` or copying sensitive auth fields, **STOP** and report the exact limitation.

### Wave 3 — `REV-05` Synthetic Demo Dataset & Loopback-Verified Connectivity Runbook (`R018-06`, `R018-07`, `PENDING PROJECT OWNER AUTHORIZATION`)

#### 3A. Approved `REV-05` Synthetic Provisioning & Cleanup Dependency (`R018-07`)

All demo identities and data MUST follow the approved Plan 016 Revision 2 (`REV-05`) synthetic provisioning and cleanup controls:

1. **Synthetic-only isolated namespace:** `*.demo2026.*@example.invalid`:
   - `ayu.demo2026@example.invalid` (Primary Demo Student, age `18-20`): active 30-day period (`Periode Desember 2026`), over-budget (`120%`, e.g., `Rp120.000 / Rp100.000`) and under-budget (`40%`, e.g., `Rp40.000 / Rp100.000`) budgets (deliberately avoiding exact `100%` equality during happy-path demo while disclosing `F6-FIND-02` in `DEL-04`), `14` confirmed tracking days (`7/7` current & prior windows) for `HIGH` `SMA7_TREND_V1` forecast, active `BUDGET_EXCEEDED` insight, and contextual guidance mapping.
   - `budi.demo2026@example.invalid` (Secondary Demo Student): `< 5` confirmed days (`3` confirmed + `UNKNOWN`/`INCOMPLETE`) demonstrating honest `INSUFFICIENT` forecast qualification and cross-user isolation.
   - `admin.demo2026@example.invalid`: local-only admin demonstrating `/admin/guidance`, bounded WS-5 `/admin/rules`, read-only `/admin/audit`, and `/admin/analytics`.
   - Optional `6` synthetic cohort learners (`cohort01`–`cohort06.demo2026@example.invalid`) per `GATE-18-02` preference.
2. **Approved provisioning path (zero service-role key, zero `.env*` reads):**
   - Sign up synthetic users strictly via local GoTrue `POST http://127.0.0.1:55421/auth/v1/signup` using ONLY the approved in-memory local publishable key (`R018-04`).
   - Safe synthetic password handling: generate or supply the throwaway local demo password strictly in memory / interactive prompt — **never echo plaintext passwords in shell CLI arguments, terminal stdout, logs, transcripts, or committed files**.
   - Local-only admin metadata assignment: promote `admin.demo2026@example.invalid` strictly via local `docker exec supabase_db_sakuva psql` updating `auth.users.raw_app_meta_data` (`|| '{"role":"admin"}'::jsonb`), zero service-role key.
3. **Ownership inventory & narrow cleanup:**
   - Record every created UUID, email, period, module, and lesson in `%LOCALAPPDATA%\sakuva-f602-tmp\demo_inventory.json`.
   - Post-demo/rehearsal cleanup deletes ONLY explicitly inventoried non-audit records and non-admin accounts, disables `admin.demo2026@example.invalid` via accepted local-only Stage 2–4 procedure (`encrypted_password=''`, `banned_until='infinity'`, `role` stripped), and preserves immutable `admin_audit_logs` and `admin_analytics_access_logs` (`0` modified/deleted) with exact before/after counts.
4. **Fail-Closed STOP Condition:** If the approved local provisioning or narrow cleanup procedure is unavailable or insufficient without protected credentials or service-role access, **STOP** and report the blocker.

#### 3B. Explicit Loopback Binding & Connectivity Verification (`R018-06`)

Document in `DEL-01` and verify live during startup:

- **FastAPI (loopback-only):** `uvicorn app.main:app --host 127.0.0.1 --port 8000` (with `APP_ENV=development`, `ALLOW_LOCAL_SUPABASE_HTTP_OVERRIDE=true`, omitting `CORS_ALLOWED_ORIGINS` per deferred `F6-FIND-03`, and approved in-memory local publishable key per `R018-04`).
- **Next.js (loopback-only):** `next start --hostname 127.0.0.1 --port 3000` (bound to local `127.0.0.1:55421` + `127.0.0.1:8000` via in-memory process env without reading `.env*`).
- **Physical Android (`Infinix X6833B`, primary):** USB tunnel strictly via `adb -s 1027525362008986 reverse tcp:55421 tcp:55421` and `adb -s 1027525362008986 reverse tcp:8000 tcp:8000` (with `Medium_Phone_API_37.0` emulator documented as backup).
- **Mandatory Runtime Port-Binding Check:** Verify via read-only `Get-NetTCPConnection -LocalPort 8000,3000 -State Listen | Select-Object LocalAddress,LocalPort,State` that both FastAPI (`8000`) and Next.js (`3000`) listen **strictly on `127.0.0.1`** (never `0.0.0.0` or LAN IP). Do NOT edit application source or repository config (`supabase/config.toml`) to alter existing Docker container bindings; honestly document Docker's existing local port posture in `DEL-04`.
- **Fail-Closed STOP Condition:** If FastAPI or Next.js binds to a non-loopback address (`0.0.0.0`/LAN) or cannot operate on `127.0.0.1` without editing source/config, **STOP** and report the blocker.
- Include mandatory 30-second pre-presentation warmup call for `/app/guidance` & `/forecast` (mitigating cold-start `F6-FIND-01` latency and `F6-OBS-01` transient transport timeout).

### Wave 4 — Presentation Materials & Governance Disclosure Package (`PENDING PROJECT OWNER AUTHORIZATION`)

1. **`DEL-02` (`docs/demo/DEMO_PRESENTATION_SCRIPT.md`):** End-to-end 12–15 minute timed lecturer walkthrough:
   - Act 1 (Mobile Android on `Infinix X6833B`): Login → Dashboard (`5` tabs, Data Aktual, honest Safe-to-Spend placeholder) → Quick Add expense & daily tracking (`COMPLETE` / `NO_SPENDING` / anti-double-counting `409`) → Ritme Saku (`/app/insights` explainable rule metric + status update) → Prediksi Saku (`/app/forecast` `Data Aktual` vs `Estimasi Prediksi`, `HIGH` `SMA7_TREND_V1`, vs `budi` `INSUFFICIENT`) → Panduan Saku (`/app/guidance` contextual match, zero quizzes, `read -> completed`, `Buka Anggaran` deep-link).
   - Act 2 (Next.js User & Admin Portals on `127.0.0.1:3000`): Web parity on `/insights`, `/forecast`, `/guidance` → Admin portal `/admin/guidance` (non-quiz CMS), `/admin/rules` (bounded `P5-D06` editor + `409` optimistic concurrency), `/admin/audit` (immutable read-only viewer), and `/admin/analytics` (`n < 5` uniform + `C-02 complementary suppression`, zero quiz metrics).
2. **`DEL-03` (`docs/demo/DEMO_SLIDES_AND_TALKING_POINTS.md`):** Structured slide deck outline (Problem & Target Audience 17–20 → Modular-Monolith Architecture & RLS → Core Financial + Behavior + SMA-7 Forecast Engines → Contextual Financial Capability [Zero Quizzes] → Admin Governance & Privacy-Hardened Analytics → Verified Engineering Evidence Ledger [`210` pgTAP, `129` FastAPI, `117` Next.js, `226` Flutter, Physical Android UAT] → Honest Limitations & Post-Demo Roadmap).
3. **`DEL-04` (`docs/demo/KNOWN_LIMITATIONS_AND_GOVERNANCE_DISCLOSURE.md`):** Explicit, unvarnished disclosure of all retained limitations (`F6-BLK-01` `OPEN`, `F6-FIND-01`/`02`/`03` `DEFERRED`, `F6-OBS-01`, `WS-7`/`M-07` `DEFERRED / BLOCKED`, `REMOTE-C01`/`D10` `PENDING / UNVERIFIED`, `P11-D08` `OUTSTANDING`, Safe-to-Spend placeholder, WS-6 fail-closed `HTTP 502` multi-worker burst behavior, existing local Docker port posture, Windows desktop exclusion, and local-only verification scope).

### Wave 5 — Pre-Demo Checklist, December 6 Dress Rehearsal & Integrity Audit (`PENDING PROJECT OWNER AUTHORIZATION`)

1. **December 6, 2026 Timed Dress Rehearsal:**
   - Execute the complete `DEL-01` startup runbook (including `R018-06` loopback verification) and `DEL-02` timed walkthrough end-to-end on local stack + physical **`Infinix X6833B`** (recording exact elapsed duration, pass/fail per demo beat, and `0` logcat runtime/overflow errors).
   - Capture synthetic-only backup screenshots (strictly zero credentials, zero tokens, zero real data) stored outside Git so presentation continuity is guaranteed even if live hardware hiccups on `2026-12-07`.
   - Record rehearsal checklist, SHA-256 build digests, data-classification & restore parity tables, and loopback proof in `DEL-05` (`docs/demo/F6_02_RELEASE_READINESS_EVIDENCE.md`).
2. **Post-Execution Repository Integrity Audit:**
   - Clean up temporary scratch artifacts per Section 2.3 policy (`R018-05`) and stop local FastAPI/Next.js servers cleanly.
   - Confirm branch (`feature/f1-03-database-foundation`) and HEAD (`fe0f9e3ab5051986ee71d3f006bbc4788874e9be`) unchanged.
   - Confirm `0` staged files, `0` commits, `0` remote operations, `0` `.env*` reads, `0` source/test/migration/dependency/config edits.
   - Confirm exact preservation of all `21` pre-existing working-tree baseline entries + Plan 018 + ONLY the `5` authorized `docs/demo/*.md` deliverables.
   - Run `git diff --check` and whitespace/conflict-marker verification on all authorized `docs/demo/*.md` files and Plan 018 progress updates.
   - **STOP** and submit the `F6-02` Closeout & Presentation Readiness Report for Project Owner review.

---

## 5. Safety Boundaries & Verification Matrix

| Control / Verification | Requirement | Verification Procedure (`PENDING PROJECT OWNER AUTHORIZATION`) |
|---|---|---|
| `.env*` isolation (`R018-01`) | Zero `.env*` inspection, read, hash, move, rename, delete, or automatic Next.js loading | Build Next.js strictly in `%LOCALAPPDATA%\sakuva-f602-tmp\frontend-isolated-build\` (`0` `.env*` files present) and assert `0` `- Environments: .env*` lines in stdout |
| Key provenance (`R018-04`) | Approved silent in-memory local publishable/anon key only; zero service-role key; ephemeral `--dart-define-from-file` deleted in `finally` | Verify zero key strings in stdout/logs/args; verify ephemeral scratch JSON `exists() == False` post-build |
| Backup data classification (`R018-02`) | Confirm 100% synthetic local data before running `pg_dump`; never copy real user data | Record read-only classification query proof (`SYNTHETIC_LOCAL_ONLY_VERIFIED`) in `DEL-05` prior to backup |
| Restore dependency & parity (`R018-03`) | Inventory extensions/schemas/roles/functions/FKs; minimal synthetic UUID stub only (zero passwords/tokens/PII); `ON_ERROR_STOP=1` parity | Record dependency inventory, restore exit `0`, table/row parity table, clean drop of `sakuva_f602_restore_verify`, and unchanged live `postgres` counts |
| Loopback-only binding (`R018-06`) | FastAPI (`8000`) & Next.js (`3000`) bound strictly to `127.0.0.1`; Android via USB `adb reverse` | Verify `Get-NetTCPConnection -LocalPort 8000,3000 -State Listen` reports `LocalAddress == 127.0.0.1` only |
| Synthetic provisioning (`R018-07`) | `REV-05` local-only signup + local DB admin metadata; no plaintext passwords in args/logs; narrow cleanup | Record ownership inventory, exact pre/post counts, `0` audit mutations, disabled demo admin, and `0` leaked synthetic non-admin rows |
| Scratch directory hygiene (`R018-05`) | Explicit `%LOCALAPPDATA%\sakuva-f602-tmp\` outside repo; guaranteed cleanup | Confirm `%LOCALAPPDATA%\sakuva-f602-tmp\` cleaned post-wave and `0` temp files inside `D:\Flutter\sakuva\` |
| Repository baseline preservation | Exact preservation of `21` pre-existing entries + Plan 018; zero unauthorized edits/staging/commits | Compare post-run `git status --short` against Section 3.2 manifest (`0` staged, `0` unauthorized diffs) |

---

## 6. Measurable Acceptance Criteria & Fail-Closed STOP Gates (`R018-08`)

### 6.1 Measurable Acceptance Criteria for December 7, 2026 Presentation Readiness

`F6-02` (Local Demo & Release Materials) may be proposed for Project Owner closeout acceptance only when ALL 8 criteria are satisfied with recorded evidence:

1. **Startup Runbook & Loopback Verified (`DEL-01`, `R018-06`):** Cold start from the documented runbook brings up local Supabase, `127.0.0.1`-only FastAPI (`8000`) & Next.js (`3000`), and USB physical Android (`Infinix X6833B` via `adb reverse`, plus verified emulator backup instructions) cleanly with zero `.env*` reads and zero exposed credentials.
2. **End-to-End Demo Rehearsed (`DEL-02`, `2026-12-06`):** The full timed walkthrough (`10–15 min`) across Android, Web User Portal, and Admin Portal executes cleanly from start to finish with synthetic data (`ayu.demo2026`, `budi.demo2026`, `admin.demo2026`) and `0` Flutter logcat errors/overflows.
3. **Slides & Talking Points Grounded (`DEL-03`):** Every architecture statement and metric matches accepted `PH-01`–`F6-01` evidence (`0` invented metrics, `0` unverified SLA claims).
4. **Honest Limitations Disclosed (`DEL-04`):** `F6-BLK-01`, `F6-FIND-01`/`02`/`03`, `F6-OBS-01`, `WS-7`/`M-07`, `REMOTE-C01`/`D10`, `P11-D08`, Safe-to-Spend placeholder, WS-6 multi-worker fail-closed `HTTP 502`, local Docker port posture, Windows desktop exclusion, and local-only scope are explicitly documented.
5. **Isolated Local Builds Reproducible (`DEL-05`, `R018-01`, `R018-04`):** Both `.env*`-isolated `next build --webpack` (`0` `- Environments: .env*` lines) and `flutter build apk --debug` (via approved silent in-memory publishable key and deleted ephemeral scratch JSON) succeed with `exit 0` and recorded SHA-256 artifact hashes.
6. **Data-Classified Local Backup & Isolated Restore Verified (`DEL-05`, `R018-02`, `R018-03`):** Data-classification preflight confirms `SYNTHETIC_LOCAL_ONLY_VERIFIED`, dependency inventory & isolated bootstrap succeed with `ON_ERROR_STOP=1`, `sakuva_f602_restore_verify` achieves `100%` `public`-schema table/row parity with live `postgres`, ONLY `sakuva_f602_restore_verify` is dropped, and live `postgres` + immutable audits remain `100%` untouched.
7. **Zero Scope Violations:** Zero source/test/migration/dependency/config edits, zero remediation of `F6-FIND-01`/`02`/`03`, zero `F6-BLK-01` closure attempt, zero remote/production operations, zero `WS-7`/`M-07` or quiz work, and zero `.env*` access.
8. **Exact Baseline Preservation:** Branch `feature/f1-03-database-foundation`, HEAD `fe0f9e3ab5051986ee71d3f006bbc4788874e9be`, `0` staged entries, `0` commits, and all `21` pre-existing working-tree entries preserved untouched alongside Plan 018 and the `5` `docs/demo/*.md` deliverables.

### 6.2 Mandatory Fail-Closed STOP Conditions (`R018-08`)

**A failed safety gate MUST NOT be bypassed, waived by the executor, or worked around to achieve the December 7, 2026 demo milestone.** Execution MUST STOP immediately and report the blocker to the Project Owner if ANY of the following 9 conditions occurs:

| Gate ID | Mandatory STOP Trigger | Immediate Fail-Closed Action |
|---|---|---|
| `STOP-01` | **Unproven `.env*` isolation** (`R018-01`: `.env*` found in isolated mirror, Next.js emits `- Environments: .env*`, or isolated build fails) | Halt Wave 1B build check; delete temporary mirror; report blocker without touching repo `.env*` files. |
| `STOP-02` | **Unavailable publishable key provenance** (`R018-04`: silent in-memory local publishable/anon key unavailable without `.env*` or service-role key) | Halt Wave 1C APK build and live startup; never fall back to `.env*` or service-role key; report blocker. |
| `STOP-03` | **Unclassified or sensitive backup contents** (`R018-02`: local DB contains real personal/financial/auth data or cannot be verified 100% synthetic) | Halt Wave 2 before running `pg_dump`; never silently substitute a filtered dump while claiming parity; escalate to Project Owner. |
| `STOP-04` | **Incomplete restore dependencies or parity failure** (`R018-03`: missing extension/role/function/FK dependency or `ON_ERROR_STOP=1` error or row-count mismatch) | Drop `sakuva_f602_restore_verify`, delete temp backup file, never mutate live `postgres`, and report exact limitation. |
| `STOP-05` | **Failed live database integrity check** (pre/post seed mismatch, unexpected live table mutation, or any risk to immutable `admin_audit_logs` / `admin_analytics_access_logs`) | Stop immediately; preserve exact DB state without broad deletes or resets; escalate to Project Owner. |
| `STOP-06` | **Unexpected network exposure** (`R018-06`: FastAPI `8000` or Next.js `3000` listening on `0.0.0.0` or LAN IP instead of `127.0.0.1`) | Immediately stop the server process; do not edit app source/config; report binding defect. |
| `STOP-07` | **Credential or secret exposure** (any token, password, API key, service-role reference, or `.env*` content detected in command args, logs, outputs, artifacts, or screenshots) | Stop affected wave immediately; quarantine/delete temporary non-repo output; report incident transparently. |
| `STOP-08` | **Git baseline drift** (any unexpected modification to the `21` pre-existing entries, `plans/016*`, `plans/017*`, `docs/DEVELOPMENT_ROADMAP.md`, non-empty staged index, or unintended commit) | Stop immediately; do not run `git reset`/`checkout`/`clean`; report exact `git status --short` diff. |
| `STOP-09` | **Any attempted scope expansion** (request or temptation to edit source/tests/migrations/config, fix `F6-FIND-01`/`02`/`03`, close `F6-BLK-01`, activate `WS-7`/`M-07` or quizzes, sign release APK, or touch remote/production) | Stop immediately; preserve approved local-demo-only boundary; require a separate plan and explicit Project Owner approval. |

---

## 7. Risk & Mitigation Matrix

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| Next.js automatic `.env.local` loading violates zero-`.env*` boundary (`R018-01`) | Medium | High | Build strictly inside `%LOCALAPPDATA%\sakuva-f602-tmp\frontend-isolated-build\` with explicit non-`.env*` allowlist; verify `0` `- Environments: .env*` output (`STOP-01`). |
| Local `pg_dump` or isolated restore hits missing cross-schema Supabase functions/extensions/FKs (`R018-03`) | Medium | Medium | Run full dependency inventory & isolated bootstrap (extensions + `auth` stub functions + minimum synthetic UUIDs only, zero auth secrets/PII) with `ON_ERROR_STOP=1`; stop and report honestly if parity cannot be guaranteed (`STOP-04`). |
| USB cable disconnect or `adb reverse` drop on `2026-12-07` | Medium | High | Include 1-line `adb reverse` recovery command in `DEL-01`, keep `Medium_Phone_API_37.0` emulator ready as backup, and prepare synthetic-only backup screenshots/video on `2026-12-06`. |
| Cold-start lag on `/forecast/latest` or `/learning/contextual` (`F6-FIND-01`) or transient `/app/guidance` network error (`F6-OBS-01`) | Medium | Medium | Include mandatory 30-second pre-stage warmup checklist in `DEL-01` hitting `/forecast` and `/guidance` once before presenting. |
| Presenter accidentally sets `actual == budget` (`100%`) triggering `F6-FIND-02` visual mismatch | Low–Medium | Low–Medium | Design `ayu.demo2026` with clearly over-budget (`120%`) and under-budget (`40%`) demo budgets, and disclose `F6-FIND-02` explicitly in `DEL-04`. |
| Accidental credential exposure in demo slides, screenshots, or runbook (`R018-04`, `R018-07`) | Low | High | Enforce approved silent in-memory key provenance, no plaintext passwords in args/logs, zero `.env*` reads, and full redaction review of `DEL-01`–`DEL-05` & screenshots (`STOP-07`). |
| Unintended drift in pre-existing uncommitted repository files | Low | High | Verify `git status --short` before Wave 0 and after Wave 5 against Section 3.2 manifest (`STOP-08`); never run destructive Git commands. |

---

## 8. Evidence Collection, Rollback & Recovery Considerations

### 8.1 Evidence Collection Requirements (`DEL-05`)

Every executed Wave 0–5 step must record: exact command run (without secrets), exit code, `.env*`-isolation proof (`0` `- Environments: .env*` lines), artifact paths & SHA-256 digests (`app-debug.apk`, isolated Next.js build manifest, temporary `pg_dump` file), data-classification preflight proof, restore dependency inventory & parity table, loopback port-binding proof (`127.0.0.1` only), exact pre/post local DB counts, timed dress-rehearsal log (`2026-12-06`), device serial/model/API level (`Infinix X6833B` or explicit emulator fallback disclosure), scratch cleanup proof, and pre/post `git status --short` manifest comparison.

### 8.2 Rollback & Recovery Procedures

- **Isolated Restore DB (`sakuva_f602_restore_verify`):** Execute `DROP DATABASE IF EXISTS sakuva_f602_restore_verify;` — live `postgres` is never modified and requires zero rollback.
- **Local Temporary Scratch (`%LOCALAPPDATA%\sakuva-f602-tmp\`):** Delete ephemeral JSON, isolated Next.js build folder, and temporary `pg_dump` file immediately upon step completion or failure (`try ... finally`).
- **Synthetic Demo Dataset (`*.demo2026.*@example.invalid`):** Clean up ONLY explicitly inventoried `*.demo2026.*` non-audit rows and non-admin accounts; disable synthetic demo admin account via accepted local-only Stage 2–4 procedure (`encrypted_password=''`, `banned_until='infinity'`, `role` stripped) so immutable `admin_audit_logs` / `admin_analytics_access_logs` remain untouched. Never broaden deletion scope; stop and report if cleanup is incomplete.
- **Documentation Artifacts (`docs/demo/*.md`):** If approval is revoked mid-execution, stop immediately, preserve partial work per `AGENTS.md §16`, record exact repository state, and never run destructive `git reset`/`git checkout`/`git clean` commands.

---

## 9. Explicit Project Owner Decision Gates & Approval Record

### 9.1 Required Project Owner Decisions Before Execution

1. **Plan Approval Gate (`GATE-18-01`):** Explicit Project Owner approval naming **`Plan 018 Revision 2`** authorizing Waves 0–5 (`LOCAL DEMO & RELEASE MATERIALS ONLY`).
2. **Demo Cohort Choice (`GATE-18-02`, Optional Preference):** Should the synthetic demo dataset include only the `3` core accounts (`ayu.demo2026`, `budi.demo2026`, `admin.demo2026` — showing suppressed `n < 5` cards on `/admin/analytics`), OR also include `6` synthetic cohort learners (`cohort01`–`cohort06.demo2026`) so `/admin/analytics` demonstrates both unsuppressed (`n >= 5`) and suppressed (`n < 5`) metrics side-by-side? *(Default if unspecified: include `6` synthetic cohort learners.)*
3. **Post-Execution Closeout & Git Checkpoint Gate (`GATE-18-03`, Separate Later Gate):** Any subsequent update to `docs/DEVELOPMENT_ROADMAP.md` or curated local Git checkpoint commit after `F6-02` execution requires separate explicit Project Owner authorization.

### 9.2 Owner Approval Record

- **Plan ID & Revision:** `Plan 018 Revision 2`
- **Decision:** **`APPROVED`** *(Explicit Project Owner authorization for Waves 0–5, Local Demo & Release Materials Only; `GATE-18-03` remains `NOT AUTHORIZED`)*
- **F6-02 Implementation Authorization:** **`GRANTED (WAVES 0–5 LOCAL DEMO & RELEASE MATERIALS ONLY)`**
- **Approval Date/Time:** `2026-12-02` (`18:49:53 +07:00`)
- **Approval Wording (Faithful Quotation):**
  > *"The Project Owner explicitly authorizes execution of Plan 018 Revision 2, Waves 0–5. This authorization supersedes the previous `NOT AUTHORIZED` status for F6-02. ... The official pre-execution baseline is the verified post-Plan-017 working tree containing exactly 23 entries. ... Reconcile Plan 018 §3.2 and STOP-08 against this authorized 23-entry baseline. ... The Project Owner explicitly approves inclusion of all six synthetic cohort learners (`ayu.demo2026`, `budi.demo2026`, `cohort01`–`cohort06.demo2026`, `admin.demo2026`). ... GATE-18-03 remains NOT AUTHORIZED."*

---

## 10. Revision History

| Revision | Date | Status | Summary |
|---|---|---|---|
| `1` | `2026-12-02` | `PENDING_APPROVAL` *(revised in Rev 2)* | Initial bounded `F6-02` Local Demo & Release-Readiness Plan prepared for the `2026-12-07` lecturer progress presentation based on accepted `F6-01` (`COMPLETE WITH LIMITATIONS`) and `F6-02` Readiness Assessment. Strictly local demo & release materials only; `F6-FIND-01`/`02`/`03` deferred; `F6-BLK-01` retained open; zero remote operations or source remediation authorized. |
| `2` | `2026-12-02` | `PENDING_APPROVAL` | Single authorized revision cycle incorporating Project Owner review findings `R018-01` through `R018-08`: `.env*`-isolated Next.js build workspace (`R018-01`), mandatory local DB data-classification preflight before `pg_dump` (`R018-02`), full cross-schema restore dependency inventory & minimal synthetic-UUID-only isolated bootstrap (`R018-03`), explicit silent in-memory local publishable/anon key provenance with guaranteed temp-file cleanup (`R018-04`), explicit local scratch directory `%LOCALAPPDATA%\sakuva-f602-tmp\` with cleanup/retention policy (`R018-05`), explicit `127.0.0.1` loopback binding verification for FastAPI/Next.js + `adb reverse` (`R018-06`), exact approved `REV-05` synthetic account provisioning & cleanup dependency without plaintext password exposure (`R018-07`), and `9` explicit fail-closed `STOP-01`–`STOP-09` safety gates (`R018-08`). `F6-02` execution remains `NOT AUTHORIZED`. |
| `2` (Closeout) | `2026-12-02` | `COMPLETED (LOCAL DEMO & RELEASE MATERIALS — HUMAN DEC 6 DRY-RUN PENDING)` | Executed Waves 0–5 under explicit Project Owner authorization (`2026-12-02`), reconciled against the authorized `23`-entry post-Plan-017 working-tree baseline (`.agents/` + closed-out `plans/017`). Delivered `DEL-01`–`DEL-05` under `docs/demo/`, verified `.env*`-isolated Next.js build & local debug APK SHA-256 digests, verified `SYNTHETIC_LOCAL_ONLY_VERIFIED` `pg_dump` + isolated `22/22` table restore parity, verified `9`-account synthetic dataset (`n >= 5` unsuppressed + `n < 5` / `C-02` suppression), verified `127.0.0.1`-only FastAPI/Next.js bindings + physical `Infinix X6833B` launch/logcat (`0` errors), verified narrow `REV-05` cleanup & scratch removal (`%LOCALAPPDATA%\sakuva-f602-tmp\` deleted), and preserved `GATE-18-03` (`NOT AUTHORIZED`). |

---

## 11. Execution Closeout Evidence Summary (`2026-12-02`)

- **Reconciled Authoritative Baseline (§3.2 / `STOP-08`):** Verified `23`-entry post-Plan-017 working tree (`M docs/DEVELOPMENT_ROADMAP.md`, `D frontend/.env.example`, `?? .agents/` [`17` skills / `32` files], closed-out `plans/017-import-lenz-antigravity-skills.md`, `plans/018-f6-02-local-demo-and-release-readiness.md`, plus `18` other pre-existing untracked entries) on `feature/f1-03-database-foundation`, HEAD `fe0f9e3ab5051986ee71d3f006bbc4788874e9be`, `0` staged files.
- **Wave 0 (`PASS`):** After unpausing Docker Desktop (`29.9.3`), verified local Supabase (`55421`/`55422`), silent in-memory `PUBLISHABLE_KEY` provenance (`R018-04`), USB physical `Infinix X6833B` (`1027525362008986`), and `%LOCALAPPDATA%\sakuva-f602-tmp\` outside the repository.
- **Wave 1 (`PASS`):**
  - `.env*`-isolated `next build --webpack` (`robocopy /XF .env*` clean copy in `%LOCALAPPDATA%\sakuva-f602-tmp\frontend-isolated-build\`): `exit 0` (`87.76s`), `0` pre-build `.env*` files, `0` `- Environments: .env*` output lines, `17` routes, `.next/BUILD_ID` SHA-256 `1a7a45bc62905403639af5cb2eda4044530d53427cfc20ef08f2dbe868ca3546`; temporary directory deleted (`exists() == False`).
  - `flutter build apk --debug` via ephemeral scratch JSON: `exit 0` (`41.78s`), `build/app/outputs/flutter-apk/app-debug.apk` (`235,779,407` bytes, SHA-256 `d2d6318962ce70d0450616677cfb6a55598cc186d0834ffe3e3454d8113a2b56`); ephemeral JSON deleted (`exists() == False`).
- **Wave 2 (`PASS`):** Data classification `SYNTHETIC_LOCAL_ONLY_VERIFIED` (`24/24` `@example.invalid`); `pg_dump` `179,855` bytes (SHA-256 `29ac1049c5aabbb10b142b76442cfc4e04118e0582921d8d448d57ca63333ed1`); isolated restore into `sakuva_f602_restore_verify` with `ON_ERROR_STOP=1` (`exit 0`, `22/22` `public` tables exact parity); temp DB dropped, temp dump deleted, live `postgres` `100%` unchanged.
- **Wave 3 & Wave 5 Live Rehearsal (`PASS`):** All `9` approved synthetic accounts (`ayu`, `budi`, `cohort01`–`cohort06`, `admin`) provisioned via local GoTrue + local DB admin metadata; FastAPI (`127.0.0.1:8000`) & `.env*`-isolated Next.js (`127.0.0.1:3000`) verified loopback-only by `OwningProcess` (`R018-06`); physical `Infinix X6833B` `adb reverse` + APK install + launch + `0` logcat errors/overflows; Beat 0–3 all `PASS` (`6` unsuppressed `n >= 5` + `23` suppressed `n < 5`/`C-02` analytics metrics, `0` quiz metrics, `409` stale rule concurrency, `409` anti-double-counting, `HIGH` vs `INSUFFICIENT` forecast); narrow `REV-05` cleanup restored `100%` Wave 0 seed counts (`seed_diffs_vs_wave0: {}`), preserved immutable audits monotonically (`admin_audit_logs: 105 -> 203`, `admin_analytics_access_logs: 243 -> 245`), stopped servers, and removed `%LOCALAPPDATA%\sakuva-f602-tmp\`.
- **Wave 4 Deliverables (`PASS`):** Created `DEL-01` through `DEL-05` under `docs/demo/`.
- **Human Schedule Item Remaining (`NOT RUN` — Future Date `2026-12-06`):** Presenter's spoken 12–15 minute dry-run and optional synthetic-only backup screenshots remain scheduled for `2026-12-06` ahead of the `2026-12-07` presentation (checklist recorded in `DEL-05 §5`).
- **Full Evidence Ledger:** See [`docs/demo/F6_02_RELEASE_READINESS_EVIDENCE.md`](file:///d:/Flutter/sakuva/docs/demo/F6_02_RELEASE_READINESS_EVIDENCE.md).
