# SAKUVA Local Demo Startup Runbook & Synthetic Dataset Specification (`DEL-01`)

**Milestone:** Presentasi Progres Dosen (`2026-12-07`)  
**Scope:** Local Demo & Release Materials Only (Plan 018 Revision 2)  
**Baseline Commit:** `fe0f9e3ab5051986ee71d3f006bbc4788874e9be` (`feature/f1-03-database-foundation`)  
**Credential Posture:** Zero `.env*` reads, zero service-role keys, zero hardcoded or logged passwords.

---

## 1. Prerequisites & Environment Checklist

1. **Docker Desktop** running (not paused; verified on Docker `29.9.3`) with local Supabase containers healthy:
   - API Gateway (`supabase_kong_sakuva`): `127.0.0.1:55421`
   - PostgreSQL (`supabase_db_sakuva`): `127.0.0.1:55422`
2. **Local Toolchains:** Python 3.13 + FastAPI dependencies (`backend/`), Node.js + `frontend/node_modules`, Flutter SDK + Android SDK (`adb`).
3. **Android Target:**
   - **Primary:** Physical USB-connected `Infinix X6833B` (serial `1027525362008986`, Android 14 / API 34, `1080x2460`).
   - **Fallback:** Android Emulator `Medium_Phone_API_37.0` (if physical USB device is unavailable; disclose explicitly during presentation).
4. **Temporary Workspace (Strictly Outside Repository):** `%LOCALAPPDATA%\sakuva-f602-tmp\` (`C:\Users\<user>\AppData\Local\sakuva-f602-tmp\`).

---

## 2. Credential-Safe Preflight Verification (No Raw `supabase status`)

Run these read-only checks first (never run raw `supabase status` to terminal output, and never read `.env*` files):

```powershell
docker info --format "{{.ServerVersion}}"
docker ps --filter "name=supabase" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
Test-NetConnection 127.0.0.1 -Port 55421 -InformationLevel Quiet
Test-NetConnection 127.0.0.1 -Port 55422 -InformationLevel Quiet
adb devices -l
```

---

## 3. Approved Silent Key Provenance (`R018-04`)

Obtain the local publishable client key strictly in process memory from `supabase status -o json` without printing, saving, or passing it in shell arguments, and immediately discard every other field (`SERVICE_ROLE_KEY`, DB credentials, JWT secrets):

```python
import json, subprocess

raw = subprocess.run(
    ["supabase", "status", "-o", "json"],
    cwd=r"D:\Flutter\sakuva",
    capture_output=True,
    text=True,
    check=True,
)
payload = json.loads(raw.stdout)
pub_key = (payload.get("PUBLISHABLE_KEY") or payload.get("ANON_KEY") or "").strip()
payload.clear()
assert len(pub_key) > 10, "STOP-02: local publishable key unavailable"
```

Never read `.env.local`, `.env`, or `frontend/.env.example`, and never use a service-role key.

---

## 4. Loopback-Only Local Stack Startup (`R018-01`, `R018-06`)

### 4.1 FastAPI Backend (`127.0.0.1:8000` Only)

Start FastAPI bound strictly to `127.0.0.1:8000` using process-memory environment variables (omit `CORS_ALLOWED_ORIGINS` per deferred `F6-FIND-03`):

- `PYTHONPATH=D:\Flutter\sakuva\backend`
- `APP_ENV=development`
- `ALLOW_LOCAL_SUPABASE_HTTP_OVERRIDE=true`
- `SUPABASE_URL=http://127.0.0.1:55421`
- `SUPABASE_JWKS_URL=http://127.0.0.1:55421/auth/v1/.well-known/jwks.json`
- `SUPABASE_ISSUER=http://127.0.0.1:55421/auth/v1`
- `SUPABASE_AUDIENCE=authenticated`
- `SUPABASE_PUBLISHABLE_KEY=<in-memory pub_key>`

Command (working directory `D:\Flutter\sakuva\backend`):

```powershell
python -m uvicorn app.main:app --host 127.0.0.1 --port 8000
```

### 4.2 `.env*`-Isolated Next.js Web & Admin Portal (`127.0.0.1:3000` Only)

To guarantee zero automatic loading of `frontend/.env.local` (`R018-01`):

1. Copy only the non-`.env*` allowlist (`package.json`, `package-lock.json`, `next.config.ts`, `tsconfig.json`, `postcss.config.mjs`, `eslint.config.mjs`, `next-env.d.ts`, `proxy.ts`, `app/`, `components/`, `lib/`, `schemas/`, and `public/` if present) from `frontend/` into `%LOCALAPPDATA%\sakuva-f602-tmp\frontend-runtime\`.
2. Copy `frontend/node_modules` into `%LOCALAPPDATA%\sakuva-f602-tmp\frontend-runtime\node_modules` with `.env*` excluded (avoids the Windows cross-drive `C:` to `D:` Webpack junction realpath bug):
   ```powershell
   robocopy D:\Flutter\sakuva\frontend\node_modules "$env:LOCALAPPDATA\sakuva-f602-tmp\frontend-runtime\node_modules" /E /MT:16 /NFL /NDL /NJH /NJS /NP /XF .env*
   ```
3. Confirm `0` `.env*` files exist in `%LOCALAPPDATA%\sakuva-f602-tmp\frontend-runtime\`.
4. Set process-memory env vars ONLY (`NEXT_PUBLIC_SUPABASE_URL=http://127.0.0.1:55421`, `FASTAPI_BASE_URL=http://127.0.0.1:8000`, `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY=<in-memory pub_key>`, `NEXT_TELEMETRY_DISABLED=1`), run `node node_modules/next/dist/bin/next build --webpack` (verify `0` `- Environments: .env*` lines), then start:
   ```powershell
   node node_modules/next/dist/bin/next start --hostname 127.0.0.1 --port 3000
   ```

### 4.3 Mandatory Loopback Binding Check (`R018-06` / `STOP-06`)

Verify that FastAPI (`python`) on port `8000` and Next.js (`node`) on port `3000` bind strictly to `127.0.0.1`:

```powershell
Get-NetTCPConnection -LocalPort 8000,3000 -State Listen |
  ForEach-Object {
    $p = Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue
    [PSCustomObject]@{ LocalAddress=$_.LocalAddress; LocalPort=$_.LocalPort; PID=$_.OwningProcess; Process=$p.ProcessName }
  } | Format-Table -AutoSize
```

> **Note on Pre-Existing Host Listeners:** On this Windows host, Docker Desktop / WSL2 (`com.docker.backend`, `wslrelay`) may maintain pre-existing listeners on `::` / `::1` port `3000`. Do not modify repository config (`supabase/config.toml`) to alter Docker bindings; verify that SAKUVA's own `python` (`8000`) and `node` (`3000`) processes listen strictly on `127.0.0.1`.

### 4.4 Physical Android Connectivity & Recovery (`Infinix X6833B`)

```powershell
adb -s 1027525362008986 reverse tcp:55421 tcp:55421
adb -s 1027525362008986 reverse tcp:8000 tcp:8000
adb -s 1027525362008986 reverse --list
adb -s 1027525362008986 install -r D:\Flutter\sakuva\build\app\outputs\flutter-apk\app-debug.apk
```

- **1-Line USB Recovery (if cable disconnects during demo):**
  ```powershell
  adb -s 1027525362008986 reverse tcp:55421 tcp:55421; adb -s 1027525362008986 reverse tcp:8000 tcp:8000
  ```
- **Minimal Host & Device `/health` Preflight Check (`PHY-06`):**
  ```powershell
  Invoke-WebRequest -Uri "http://127.0.0.1:8000/health" -UseBasicParsing
  adb -s 1027525362008986 reverse --list
  ```
- **Emulator Fallback (`Medium_Phone_API_37.0`):** Launch AVD, confirm serial (e.g., `emulator-5554`), and run the same `adb -s emulator-5554 reverse tcp:55421 tcp:55421` and `tcp:8000 tcp:8000` commands.

---

## 5. Approved Synthetic Demo Dataset (`REV-05`, `*.demo2026@example.invalid`)

All `9` demo accounts use synthetic `@example.invalid` identities only (zero real student records). Generate or supply a throwaway local demo password interactively in memory (never echo passwords into terminal args, logs, transcripts, or committed files).

| Account | Role / Age Group | Demo Purpose |
|---|---|---|
| `ayu.demo2026@example.invalid` | Primary Student (`18-20`) | Active 30-day period (`2026-11-18` to `2026-12-17`), income `Rp1.500.000`, opening balance `Rp200.000`, `14` confirmed days (`7/7` prior & current windows: `COMPLETE`, `NO_SPENDING`, `DAILY_SUMMARY`), clearly over-budget (`Makan & Minum` `Rp120.000 / Rp100.000` = `120%`) and under-budget (`Transportasi` `Rp40.000 / Rp100.000` = `40%`, intentionally avoiding `100%` equality per deferred `F6-FIND-02`), active `BUDGET_EXCEEDED` insight, `HIGH` `SMA7_TREND_V1` forecast, and matched contextual guidance (`action_target: BUDGETS`). |
| `budi.demo2026@example.invalid` | Secondary Student (`18-20`) | Active 30-day period with only `3` confirmed days + `1` `INCOMPLETE` day (`< 5` confirmed days), demonstrating honest `INSUFFICIENT` forecast qualification, contextual guidance (`action_target: TRACKING`), and User A/B isolation (`404` on Ayu's period). |
| `cohort01`–`cohort05.demo2026@example.invalid` | Cohort Learners (`18-20`, 5 users) | Completed onboarding, active period, and `completed` progress on Demo Module 1 so `/admin/analytics` satisfies `n >= 5` and renders unsuppressed aggregate cards (`total_accounts`, `active_users`, `feature_adoption_guidance`, `account_age_group:18-20`, `guidance_learners_total`, `guidance_module_learners`). |
| `cohort06.demo2026@example.invalid` | Cohort Learner (`21-24`, 1 user) | Read-only progress on Demo Module 2 (`n = 1 < 5`), triggering `COHORT_BELOW_THRESHOLD`, `COMPLEMENTARY_SUPPRESSION` (`C-02` anti-differencing on `guidance_learners_completed` / `guidance_progress_completed`), and dynamic omission (`P5-D05` Hybrid) on `/admin/analytics`. |
| `admin.demo2026@example.invalid` | Local Admin (`app_metadata.role = "admin"`) | Promoted strictly via local `docker exec supabase_db_sakuva psql` updating `auth.users.raw_app_meta_data` (zero service-role key). Publishes the `2` demo guidance modules/lessons and demonstrates `/admin/guidance`, `/admin/rules` (`409` optimistic concurrency), `/admin/audit`, and `/admin/analytics`. |

---

## 6. Mandatory 30-Second Pre-Stage Warmup Checklist

Run once 2 minutes before presenting (mitigates cold-start latency `F6-FIND-01` and transient navigation timeout `F6-OBS-01`):

1. Open `ayu.demo2026` on physical `Infinix X6833B` and visit Dashboard, `/app/forecast`, and `/app/guidance` once.
2. Open `http://127.0.0.1:3000/login` in the presentation browser and verify `ayu.demo2026` and `admin.demo2026` views load cleanly.
3. Confirm `adb -s 1027525362008986 reverse --list` still lists both `tcp:55421` and `tcp:8000`.

---

## 7. Narrow Post-Demo Cleanup Procedure (`REV-05`)

Never run `supabase db reset` and never delete or modify `admin_audit_logs` or `admin_analytics_access_logs`:

1. Record all created synthetic UUIDs (`users`, `admin`, `modules`, `lessons`, `periods`) in `%LOCALAPPDATA%\sakuva-f602-tmp\demo_inventory.json` (zero passwords or tokens).
2. Unpublish/remove only the inventoried synthetic demo lessons and modules via `admin.demo2026` (audited transaction so `write_admin_audit_from_trigger()` remains intact).
3. Delete only the `8` inventoried non-admin `*.demo2026@example.invalid` users and their non-audit rows (`behavior_insights`, `forecast_runs`, `daily_expense_summaries`, `daily_tracking_status`, `expense_transactions`, `income_transactions`, `budgets`, `transaction_templates`, `financial_periods`, `consent_records`, `learning_progress`, `profiles`, `auth.users`).
4. Delete `admin.demo2026`'s rate-limit row (`admin_analytics_rate_limits.admin_id`) and profile, then disable `admin.demo2026@example.invalid` (`encrypted_password = ''`, `banned_until = 'infinity'`, strip `role` from `raw_app_meta_data`) so immutable audit foreign keys remain valid.
5. Stop FastAPI and Next.js processes, run `adb -s 1027525362008986 reverse --remove-all`, remove `%LOCALAPPDATA%\sakuva-f602-tmp\`, and verify seed row counts match baseline with monotonic immutable audit counts.
