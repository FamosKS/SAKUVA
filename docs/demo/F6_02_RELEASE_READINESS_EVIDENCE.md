# SAKUVA F6-02 Build Reproducibility, Backup/Restore & Rehearsal Evidence Ledger (`DEL-05`)

**Execution Date:** `2026-12-02` (`Asia/Jakarta`, UTC+07:00)  
**Plan:** `Plan 018 Revision 2` (Authorized Waves 0–5, Local Demo & Release Materials Only)  
**Branch / Checkpoint HEAD:** `feature/f1-03-database-foundation` / `fe0f9e3ab5051986ee71d3f006bbc4788874e9be`  
**Credential Posture:** Zero `.env*` files read/hashed/copied/modified, zero service-role keys used, zero passwords or tokens printed or persisted.

---

## 1. Wave 0 — Credential-Safe Preflight & Reconciled 23-Entry Baseline (`PASS`)

- **Git Baseline Locked:** Branch `feature/f1-03-database-foundation`, HEAD `fe0f9e3ab5051986ee71d3f006bbc4788874e9be`, `0` staged files, exact `23` working-tree entries (including `?? .agents/` with `17` imported skills / `32` files and closed-out `plans/017-import-lenz-antigravity-skills.md`).
- **Docker & Local Supabase:** Docker Desktop `29.9.3` active (unpaused prior to execution), `supabase_kong_sakuva` (`127.0.0.1:55421` TCP reachable) and `supabase_db_sakuva` (`127.0.0.1:55422` TCP reachable) healthy; raw `supabase status` omitted from stdout.
- **Approved Key Provenance (`R018-04`):** Silent in-memory `supabase status -o json` verified valid `PUBLISHABLE_KEY` and discarded all other fields in RAM.
- **Physical Android Target:** USB-connected `Infinix X6833B` (`1027525362008986`, `device`) detected via `adb devices -l`.
- **External Scratch Directory (`R018-05`):** `%LOCALAPPDATA%\sakuva-f602-tmp\` created strictly outside `D:\Flutter\sakuva\`.

---

## 2. Wave 1 — `.env*`-Isolated Next.js Build & Local Debug APK (`PASS`)

### 2.1 `.env*`-Isolated Next.js Webpack Build (`R018-01`)
- **Isolated Workspace:** `%LOCALAPPDATA%\sakuva-f602-tmp\frontend-isolated-build\` (copied non-`.env*` allowlist + clean `robocopy` of `frontend/node_modules` with `/XF .env*`, resolving Windows cross-drive `C:` to `D:` Webpack junction realpath resolution).
- **Pre-Build `.env*` File Count in Mirror:** `0`
- **Build Command:** `node node_modules/next/dist/bin/next build --webpack` (process-memory env vars only)
- **Exit Code / Duration:** `exit 0` (`87.76s`)
- **`.env*` Load Proof:** **`0` `- Environments: .env*` lines** in build stdout/stderr (`env_mentions_in_output: []`).
- **Compiled Routes (`17`):** `/(user)/page`, `/(user)/budgets/page`, `/(user)/forecast/page`, `/(user)/guidance/page`, `/(user)/insights/page`, `/(user)/onboarding/page`, `/(user)/settings/page`, `/(user)/tracking/page`, `/(user)/transactions/page`, `/admin/page`, `/admin/analytics/page`, `/admin/audit/page`, `/admin/guidance/page`, `/admin/rules/page`, `/login/page`, `/_not-found/page`, `/_global-error/page` (plus `Proxy` middleware).
- **Recorded Build Artifact Digests:**

| Isolated Artifact | Bytes | SHA-256 |
|---|---|---|
| `.next/BUILD_ID` | `21` | `1a7a45bc62905403639af5cb2eda4044530d53427cfc20ef08f2dbe868ca3546` |
| `.next/routes-manifest.json` | `3571` | `20f4ca7242ae28776cf3e42e773ad3cf6680f7f0ec8c09d003d1d26a4c4af97f` |
| `.next/server/app-paths-manifest.json` | `908` | `fa01eda97f58631d421826041e375cf1059a8b5ac3becc0fa0a5d22302145dca` |
| `.next/build-manifest.json` | `510` | `ad5a8821faa54756435344ce82fb20b57477a465e0672093dd86e4387609c7da` |

- **Post-Build Cleanup:** `%LOCALAPPDATA%\sakuva-f602-tmp\frontend-isolated-build\` deleted (`exists() == False`).

### 2.2 Local Debug APK Reproducibility (`R018-04`)
- **Command:** `flutter build apk --debug --dart-define-from-file=%LOCALAPPDATA%\sakuva-f602-tmp\sakuva_f602_dd.json`
- **Exit Code / Duration:** `exit 0` (`41.78s`)
- **Artifact Path:** `d:\Flutter\sakuva\build\app\outputs\flutter-apk\app-debug.apk`
- **Artifact Size / SHA-256:** `235,779,407` bytes / `d2d6318962ce70d0450616677cfb6a55598cc186d0834ffe3e3454d8113a2b56`
- **Ephemeral Scratch JSON Cleanup:** `sakuva_f602_dd.json` unconditionally deleted inside `finally` (`exists() == False`).
- **Release Posture:** Debug APK only; zero release keystore signing; compile-time release HTTPS guards (`D-03`/`P11-D05`) untouched.

---

## 3. Wave 2 — Data-Classified Local Backup & Isolated Restore Verification (`PASS`)

### 3.1 Data-Classification Preflight (`R018-02` / `STOP-03`)
- **Classification Verdict:** **`SYNTHETIC_LOCAL_ONLY_VERIFIED`**
- **`auth.users` Total / Distinct Email Domains:** `24` users, `100%` `@example.invalid` (`unexpected_domains: []`; zero real personal/financial/production PII rows).

### 3.2 Dependency Inventory & Isolated Bootstrap (`R018-03` / `STOP-04`)
- **Inventoried Extensions:** `btree_gist` `1.7` (`extensions`), `pgcrypto` `1.3` (`extensions`), `uuid-ossp` `1.1` (`extensions`), `pg_stat_statements` `1.11` (`extensions`), `supabase_vault` `0.3.1` (`vault`).
- **Cluster Roles:** `anon`, `authenticated`, `postgres`, `service_role`, `supabase_admin`.
- **`public` Schema Objects:** `22` tables, `28` RLS policies, `38` triggers, `22` functions.
- **`pg_dump` Artifact:** `docker exec supabase_db_sakuva pg_dump -U postgres -d postgres --schema=public --no-owner --no-privileges` -> `179,855` bytes, SHA-256 `29ac1049c5aabbb10b142b76442cfc4e04118e0582921d8d448d57ca63333ed1`.
- **Isolated Restore DB (`sakuva_f602_restore_verify`):** Bootstrapped extensions (`btree_gist`, `pgcrypto`, `uuid-ossp` in `extensions`), `auth` schema stubs (`auth.uid()`, `auth.role()`, `auth.jwt()`), and minimal `auth.users(id uuid PRIMARY KEY)` with `24` synthetic reference UUIDs only (zero passwords, hashes, tokens, emails, or PII).
- **Restore Execution:** `psql -v ON_ERROR_STOP=1` -> **`exit 0`** (`0` SQL/constraint errors).

### 3.3 Exact `22/22` `public` Table Row-Count Parity (`PASS`)

| `public` Table | Live `postgres` | Isolated Restore | Parity |
|---|---|---|---|
| `admin_analytics_access_logs` | `243` | `243` | `MATCH` |
| `admin_analytics_rate_limits` | `0` | `0` | `MATCH` |
| `admin_audit_logs` | `105` | `105` | `MATCH` |
| `behavior_insights` | `0` | `0` | `MATCH` |
| `behavior_rules` | `3` | `3` | `MATCH` |
| `budgets` | `0` | `0` | `MATCH` |
| `categories` | `11` | `11` | `MATCH` |
| `consent_records` | `0` | `0` | `MATCH` |
| `daily_expense_summaries` | `0` | `0` | `MATCH` |
| `daily_tracking_status` | `1` | `1` | `MATCH` |
| `expense_transactions` | `1` | `1` | `MATCH` |
| `financial_periods` | `1` | `1` | `MATCH` |
| `forecast_runs` | `0` | `0` | `MATCH` |
| `guidance_context_mappings` | `0` | `0` | `MATCH` |
| `income_transactions` | `0` | `0` | `MATCH` |
| `learning_modules` | `1` | `1` | `MATCH` |
| `learning_progress` | `0` | `0` | `MATCH` |
| `lessons` | `1` | `1` | `MATCH` |
| `profiles` | `3` | `3` | `MATCH` |
| `quiz_attempts` | `0` | `0` | `MATCH` |
| `quiz_questions` | `3` | `3` | `MATCH` |
| `transaction_templates` | `0` | `0` | `MATCH` |

- **Teardown Verification:** `DROP DATABASE IF EXISTS sakuva_f602_restore_verify` (`True`), temporary dump deleted (`True`), live `postgres` `100%` unchanged (`admin_audit_logs = 105`, `admin_analytics_access_logs = 243`).

---

## 4. Wave 3 & Wave 5 — Loopback Proof, 9-Account Synthetic Dataset & Timed Live Rehearsal (`PASS`)

### 4.1 Loopback-Only Port-Binding Verification (`R018-06` / `STOP-06`)

| Process | Port | Verified `LocalAddress` | Status |
|---|---|---|---|
| SAKUVA FastAPI (`python`) | `8000` | `127.0.0.1` | **`PASS`** |
| SAKUVA Next.js (`node`, `.env*`-isolated runtime) | `3000` | `127.0.0.1` | **`PASS`** |
| Pre-existing host Docker/WSL (`com.docker.backend`, `wslrelay`) | `3000` | `::` / `::1` | Disclosed in `DEL-04` (untouched) |

### 4.2 Timed End-to-End Rehearsal Results (`2026-12-02` Technical Verification)

| Beat | Scope | Outcome | Elapsed | Key Verified Evidence |
|---|---|---|---|---|
| **Beat 0** | Pre-stage warmup (`/forecast/latest` & `/learning/contextual`) | **`PASS`** | `661.3 ms` | Both `HTTP 200`; mitigates cold-start latency (`F6-FIND-01`). |
| **Beat 1** | Physical Android `Infinix X6833B` (`1027525362008986`, Android 14 / API 34) | **`PASS`** | `19.71 s` | `adb reverse` (`tcp:55421`, `tcp:8000`), fresh Wave 1 APK install (`rc=0`), launch (`rc=0`), live running process, **`0` FATAL exceptions or RenderFlex overflows in logcat**. |
| **Beat 2** | Act 1 Student flows (`ayu.demo2026` & `budi.demo2026`) | **`PASS`** | `2.28 s` | Dashboard `200` (`available_balance = Rp1.500.000`, `total_income = Rp1.500.000`, `total_expense = Rp200.000`, Safe-to-Spend omitted per `P11-D03` Option B), budgets `[17%, 40%, 120%]`, anti-double-count **`409`**, active **`BUDGET_EXCEEDED`**, `ayu` **`HIGH`** `SMA7_TREND_V1` vs `budi` **`INSUFFICIENT`**, `ayu` contextual match (`BUDGETS`) + `read -> completed`, `budi` contextual match (`TRACKING`), User A/B isolation **`404`**, non-admin analytics **`403`**. |
| **Beat 3** | Act 2 Next.js SSR Loopback + Admin CMS, Rules, Audit & Privacy Analytics (`9` accounts) | **`PASS`** | `1.75 s` | `/login` `200`, `/` & `/admin` fail-closed `307 -> /login`; `3` rules + stale `expected_version` **`409 Conflict`**; immutable audit `200`; `/admin/dashboard/{overview,learning}?window=LAST_30_DAYS` returned **`6` unsuppressed (`n >= 5`)** metrics (`total_accounts=11`, `active_users=8`, `feature_adoption_guidance=7`, `account_age_group:18-20=8`, `guidance_learners_total=7`, `guidance_module_learners=6`) alongside **`23` suppressed** metrics (`COHORT_BELOW_THRESHOLD` + `COMPLEMENTARY_SUPPRESSION` `C-02`), **`0` quiz metrics**. |

### 4.3 Narrow `REV-05` Cleanup & Scratch Hygiene (`PASS`)
- Authenticated Admin CMS cleanup deleted synthetic lessons/modules cleanly (`4x HTTP 204` + audited SQL cleanup of unpublished synthetic rows).
- All `8` non-admin `*.demo2026@example.invalid` users and their non-audit rows removed (`cleanup_rc = 0`); `admin.demo2026@example.invalid` disabled (`encrypted_password = ''`, `banned_until = 'infinity'`, `role` stripped) to preserve immutable audit FK integrity (`auth.users`: `24 -> 25`).
- **Seed Restoration Parity vs. Wave 0:** **`0` mismatches** (`profiles=3`, `behavior_rules=3`, `categories=11`, `learning_modules=1`, `lessons=1`, `financial_periods=1`, `expense_transactions=1`, `daily_tracking_status=1`, `budgets=0`, `behavior_insights=0`, `forecast_runs=0`, `learning_progress=0`, `guidance_context_mappings=0`, `admin_analytics_rate_limits=0`).
- **Immutable Audit Logs Preserved Monotonically (`0` deleted/modified):** `admin_audit_logs`: `105 -> 203`; `admin_analytics_access_logs`: `243 -> 245`.
- **Temporary Scratch Cleanup (`R018-05`):** `%LOCALAPPDATA%\sakuva-f602-tmp\` completely removed (`Test-Path == False`); FastAPI & Next.js stopped; `adb reverse --remove-all` executed.

---

## 5. Presenter Pre-Demo Checklist for `2026-12-06` Dry-Run & `2026-12-07` Presentation

> **Honest Schedule Disclosure:** Automated and live local-stack + physical-device (`Infinix X6833B`) technical rehearsal passed on `2026-12-02` above. The human presenter's spoken dry-run and optional synthetic-only backup screenshot capture remain scheduled for **`2026-12-06`** ahead of the **`2026-12-07`** lecturer presentation.

- [ ] Confirm Docker Desktop is unpaused and local Supabase (`55421`/`55422`) is healthy (`DEL-01 §2`).
- [ ] Start loopback-only FastAPI (`127.0.0.1:8000`) and `.env*`-isolated Next.js (`127.0.0.1:3000`), and verify `Get-NetTCPConnection` (`DEL-01 §4`).
- [ ] Connect `Infinix X6833B`, apply `adb reverse` (`55421`, `8000`), and verify `app-debug.apk` launches cleanly.
- [ ] Provision the `9` synthetic `*.demo2026@example.invalid` accounts with an interactive throwaway password (`DEL-01 §5`).
- [ ] Run the 30-second pre-stage warmup on `/app/forecast` and `/app/guidance` (`DEL-01 §6`).
- [ ] Complete timed 12–15 minute spoken dry-run (`DEL-02`) on `2026-12-06` and capture synthetic-only backup screenshots outside Git.
- [ ] Execute narrow `REV-05` cleanup after `2026-12-07` presentation (`DEL-01 §7`).
