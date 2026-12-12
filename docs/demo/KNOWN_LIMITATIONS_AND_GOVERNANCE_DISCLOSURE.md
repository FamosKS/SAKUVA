# SAKUVA Known Limitations & Governance Disclosure Sheet (`DEL-04`)

**Milestone:** Lecturer Progress Presentation (`2026-12-07`)  
**Controlling Plan:** `Plan 018 Revision 2` (Local Demo & Release Materials Only)  
**Baseline Commit:** `fe0f9e3ab5051986ee71d3f006bbc4788874e9be` (`feature/f1-03-database-foundation`)

This disclosure sheet records every open blocker, deferred finding, unverified remote boundary, and external governance prerequisite honestly and without embellishment.

---

## 1. Open Environmental & External Prerequisites

| ID | Status | Description & Operational Impact | Current Handling |
|---|---|---|---|
| **`F6-BLK-01`** | **`OPEN`** *(Environmental Limitation)* | Interactive Chrome DevTools visual responsive viewport verification (`375x812`, `768x1024`, `1440x900`) was blocked by `chrome_devtools` MCP timeout during `F6-01` (live Next.js SSR verification passed `9/9` user and `5/5` admin routes). | Excluded from Plan 018; disclosed honestly; static inspection also noted multi-row mobile top-nav wrapping (`app-shell.tsx`) and dark-header `:focus-visible` contrast (`globals.css`) for post-demo polish. |
| **`P11-D08`** | **`OUTSTANDING`** *(External Legal/Institutional Gate)* | Under-18 student consent policy (`guardian_acknowledgement`) requires institutional and legal validation prior to any real-user pilot. | Local demo uses synthetic `@example.invalid` accounts only; zero real student data collected or processed. |
| **Windows Desktop Target** | **`EXCLUDED`** | Flutter Windows desktop builds are blocked by OS Developer Mode symlink policy and remain outside the Android + Web MVP target. | Android (`Infinix X6833B` physical / `Medium_Phone_API_37.0` emulator) and Next.js Web are the verified channels. |

---

## 2. Deferred Technical Findings (`F6-01`, Post-Demo Remediation Queue)

Zero source-code remediation was authorized before the `2026-12-07` presentation so the verified `fe0f9e3` checkpoint remains stable.

| ID | Status | Verified Observation | Demo Mitigation |
|---|---|---|---|
| **`F6-FIND-01`** | **`DEFERRED`** | In `F6-01` local Docker/Windows benchmarks, `6/8` API endpoints met `p95 <= 1500ms` (`544ms` to `855ms`) and `POST /forecast/run` passed at `p95 = 891.70ms <= 2000ms`, while `2/8` exceeded `1500ms` locally (`GET /api/v1/forecast/latest` `p95 = 2946.17ms`, `GET /api/v1/learning/contextual` `p95 = 1656.68ms`) due to sequential PostgREST calls (up to 7 calls in `learning.py`). | `DEL-01` enforces a 30-second pre-stage warmup call (`Beat 0` completed in `661.3ms` during F6-02 rehearsal). Post-demo parallelization (`asyncio.gather`) queued for a separate bounded plan. |
| **`F6-FIND-02`** | **`DEFERRED`** | At exact `100%` utilization (`actual_expense == budget_amount`), backend `BUDGET_EXCEEDED` triggers at `>= 100%`, whereas `frontend/app/(user)/page.tsx#L323` and `frontend/app/(user)/budgets/page.tsx#L255` check `>`. | Demo dataset (`ayu.demo2026`) uses clearly over-budget (`120%`) and under-budget (`40%`) examples during the happy-path walkthrough while disclosing this boundary explicitly. |
| **`F6-FIND-03`** | **`DEFERRED`** | Passing `CORS_ALLOWED_ORIGINS` as an env var triggers a parsing conflict between Pydantic v2 JSON decoding in `backend/app/core/config.py` and comma-separated parsing in `backend/app/main.py`. | `DEL-01` omits `CORS_ALLOWED_ORIGINS` for local loopback startup (Next.js calls FastAPI server-side; Flutter connects directly). |
| **`F6-OBS-01`** | **`OBSERVED`** | During `F6-01` Wave 3, one initial back-to-back Flutter navigation (`/app/forecast` -> Dashboard -> `/app/guidance`) over USB `adb reverse` hit a transient `Koneksi ke server gagal` error before succeeding cleanly on focused re-run. | Mitigated by pre-stage warmup and clean retry control on `/app/guidance`. |

---

## 3. Deferred / Blocked Remote, Database & Scope Boundaries

| ID | Status | Disclosure |
|---|---|---|
| **`WS-7` / `M-07`** | **`DEFERRED / BLOCKED`** | Destructive removal of legacy quiz database tables (`M-07`) remains blocked until `REMOTE-C01` reaches `VERIFIED_PASS` and separate explicit destructive authorization is granted. Quiz features remain removed (`FR-19 REMOVED`) and frozen at the DB layer (`M-06`). |
| **`REMOTE-C01` & `REMOTE-D10`** | **`PENDING / UNVERIFIED`** | The `8` local migrations post-`0006` (`M-01`, `M-03`, `M-04`, `M-05`, `M-06`, `WS-5` x2, `WS-6`) have been verified locally on `127.0.0.1:55422` only. Remote Supabase (`zustwhsvmpxkqkzwmhva`) has not been inspected, pushed, or modified. |
| **Production & Release Signing** | **`NOT AUTHORIZED`** | No production/staging web, API, or database deployment and no Android release keystore signing or Play Store publication have been performed. Wave 1 produced a local `app-debug.apk` only (`D-03`/`P11-D05` compile-time release HTTPS guards remain intact). |
| **Safe-to-Spend (`P11-D03` Option B / `P4-D07`)** | **`PLACEHOLDER (MVP)`** | Safe-to-Spend remains explicitly unavailable as an MVP placeholder until a dedicated flexible-budget configuration is introduced; it is never derived from raw account balance. |
| **`WS-6` Multi-Worker High-Concurrency Posture** | **`ACCEPTED WITH LIMITATIONS`** | Single-process local bursts (`1`/`4`/`8`/`12` concurrent requests) passed `200 OK` with zero leaks (`F6-C03`), while bursts exceeding PostgREST's 10-connection pool past `httpx`'s 5-second timeout serialize on the PostgreSQL rate-limit row lock and fail closed with `HTTP 502`. |
| **Local Host Docker / WSL Port Posture (`R018-06`)** | **`DISCLOSED`** | SAKUVA's own FastAPI (`python`, port `8000`) and Next.js (`node`, port `3000`) processes bind strictly to `127.0.0.1`. Pre-existing local Docker Desktop / WSL2 host processes (`supabase_*` containers on `0.0.0.0:55421`/`55422`/`55423`/`55424`/`55427`, plus `com.docker.backend` / `wslrelay` on `:::3000` / `::1:3000`) are documented without modifying `supabase/config.toml` or host Docker networking. |
| **Future Backlog (`FUT-01`–`FUT-04`)** | **`NOT_STARTED`** | Savings goals, what-if purchase simulation, voice/OCR/import, and bank/e-wallet integrations remain outside the 6-week MVP. |
| **Other Preserved Governance Items** | **`PRESERVED`** | `P11-O05` remains `NOT_AUTHORIZED`; `D-01` remains `INSPECTION_BLOCKED`; unstaged `D frontend/.env.example` and `23`-entry working-tree baseline are preserved untouched; `GATE-18-03` (roadmap update & Git checkpoint) remains `NOT AUTHORIZED`. |
