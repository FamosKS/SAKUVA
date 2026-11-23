# Plan 010 — PH-01 Stabilization, Verification & Baseline Checkpoint

## 1. Plan Metadata

- **Plan ID:** `010`
- **Revision:** `3`
- **Status:** `COMPLETED` *(all mandatory `PH-01A`–`PH-01E` implementation, verification, and documentation closeout criteria passed on `2026-11-23`; optional operational items `D-01`, `D-06`, `D-09`, `D-10`, and `D-12` remain explicitly deferred)*
- **Related phase:** `PH-01 — Foundation and contracts`
- **Related roadmap tasks:** `F1-03`, `F1-04`, `F1-05`, `F1-06` (stabilization, verification, and documentation closeout; no restart of completed work)
- **Priority:** `P0`
- **Date:** `2026-11-23`
- **Approval required from:** Project owner
- **Implementation authorization:** Granted for Revision 3 (`2026-11-23 19:31:36 +07:00`, plus Final Stabilization & Closeout Authorization on `2026-11-23` applying owner design decisions `D-02`, `D-03`, `D-04`, `D-05`, `D-07` Option B, `D-08`, and `D-11`)
- **Operational authorization:** Scoped strictly to **`npm ci` inside `frontend/`** using the existing `frontend/package-lock.json` (`2026-11-23`; zero manifest/lockfile changes). All other operational actions (`D-01` secondary worktree inspection/mutation, `D-06` live JWKS HTTP fetch, `D-09` local Docker/Supabase reset/pgTAP/migrations, `D-10` remote Supabase inspection/writes, and `D-12` Git staging/commit/push/branch operations) remained **NOT AUTHORIZED / DEFERRED**.

---

## 2. Objective and Expected Outcome

Stabilize, independently verify, and checkpoint the existing `PH-01` Foundation and Contracts baseline across Flutter (`F1-06`), Next.js (`F1-05`), FastAPI (`F1-04`), Supabase (`F1-03`), and repository governance/documentation before beginning `PH-02` (`F2-01`).

This plan does **not** restart or redesign `F1-03`, `F1-04`, `F1-05`, or `F1-06`. Its expected outcomes are:

1. **Repository safety secured:** Secret-bearing local runtime files (notably `supabase/.temp/start-secrets/supabase_edge_runtime_sakuva/env/docker.env`) and caches are protected by root `.gitignore`; every modified and untracked file is classified; the secondary worktree is inspected safely without deletion or pruning.
2. **Flutter `F1-06` defects resolved:** Authentication redirects reliably exit `/auth/loading` after `initialSession`, `GoRouter` persists across widget rebuilds, minimal auth navigation and logout work cleanly, optional local-dev HTTP handling does not weaken production HTTPS rules, and widget-level router transition tests verify real `GoRouter` behavior.
3. **Next.js `F1-05` defects resolved:** Brand color tokens match SAKUVA's locked design system, protected layouts fail closed with proper redirect/forbidden handling rather than uncaught exceptions, Server Component cookie writes are guarded, login `?error=` and logout controls work, explicit `cache: "no-store"` and cache-isolation tests are in place, and the Tailwind CSS v4 / shadcn/ui decision is explicitly resolved.
4. **FastAPI `F1-04` and cross-stack behavior verified:** Actual Supabase JWKS signing algorithm is verified (not assumed), consistent `ErrorEnvelope` responses cover non-401 HTTP/validation errors per `contracts/openapi.json`, the `public.profiles` initialization strategy for new users is settled, and local vs. remote migration verification is clearly distinguished.
5. **Documentation reconciled & baseline checkpointed:** `docs/DEVELOPMENT_ROADMAP.md` and Plans `004`–`009` accurately reflect verified repository evidence and real approval history (without fabricating retroactive approvals), all local test suites pass with captured output, and—only after separate explicit Git authorization—the clean `PH-01` baseline is committed.

---

## 3. Current Repository Baseline

Verified directly via read-only repository inspection on `2026-11-23`:

### Branch, HEAD, and Git Status

- **Current branch:** `feature/f1-03-database-foundation`
- **HEAD commit:** `2aa090cf0d36a8566a6b6e0397e37b203af89437` (`Complete F1-02 core contract and fixtures`), matching `master`.
- **Prior commit:** `955607411ec4a31fb597903bea56cb2a1ad942e7` (`chore: initialize SAKUVA project`).
- **Staged files:** `0`.
- **Modified tracked files (`10`):**
  - `docs/DEVELOPMENT_ROADMAP.md`
  - `lib/main.dart`, `pubspec.yaml`, `pubspec.lock`, `test/widget_test.dart`
  - `linux/flutter/generated_plugin_registrant.cc`, `linux/flutter/generated_plugins.cmake`
  - `macos/Flutter/GeneratedPluginRegistrant.swift`
  - `windows/flutter/generated_plugin_registrant.cc`, `windows/flutter/generated_plugins.cmake`
- **Untracked files (`111` prior to creating this Plan 010 file):**
  - Governance/reports (`3`): `AGENTS.md`, `.github/copilot-instructions.md`, `batch-report.yaml`
  - Plans (`10`): `plans/001` through `plans/009` (including two `005` files)
  - Supabase schema/config/seed/tests (`10`): `supabase/config.toml`, `migrations/202611190001`–`0006`, `seed.sql`, 2 pgTAP test files
  - Supabase local temp/runtime (`11`, unignored in root `.gitignore`): `supabase/.branches/_current_branch` and `supabase/.temp/**` including `supabase/.temp/start-secrets/supabase_edge_runtime_sakuva/env/docker.env`
  - Backend (`27`): `backend/app/**`, `backend/tests/**`, `backend/requirements.txt`, `backend/.env.example`
  - Frontend (`31`): `frontend/app/**`, `frontend/lib/**`, `frontend/tests/**`, `frontend/proxy.ts`, config/manifest/lockfile
  - Flutter (`19`): `lib/app/**`, `lib/core/**`, `lib/features/auth/**`, `test/app/**`, `test/core/**`, `test/features/auth/**`, `test/integration/**`
- **Ignored local directories present on disk:** `.github/modernize/java-upgrade/` (self-ignored via `**/*`), `.superpowers/sdd/`, `.pytest_cache/`, `frontend/node_modules/`, `frontend/.next/`, `build/`, `.dart_tool/`.

### Existing Worktrees

1. `D:/Flutter/sakuva` — branch `feature/f1-03-database-foundation`, HEAD `2aa090c`.
2. `D:/Flutter/sakuva.worktrees/sakuva-minimal-f1-02-execution-plan-we-acknowled` — branch `agents/sakuva-minimal-f1-02-execution-plan-we-acknowled`, HEAD `9556074`.
   - Direct `git -C` inspection returned `Permission denied` inside the sandbox.
   - Directory listing confirmed `contracts/openapi.json` (`97,778` bytes, `2026-11-11 12:05:29`) vs. primary workspace `contracts/openapi.json` (`97,748` bytes, `2026-11-11 12:56:59`, a 30-byte difference), `contracts/fixtures/f1-02-core.json` (`24,888` bytes, same size), `pubspec.lock` (`2026-11-11 12:52:38`), and `android/.gradle/` / `build/` (`2026-11-19`). Its Git status remains unverified.

### Existing Implementation State

- **`F1-01` (Flutter scaffold):** Verified complete and committed (`9556074`).
- **`F1-02` (OpenAPI & fixtures):** Verified complete and committed (`2aa090c`). OpenAPI `3.1.0` (`43` paths, `67` operations, `97` schemas) and `f1-02-core.json` (`3` forecasts, `7` scenarios) parse cleanly.
- **`F1-03` (Supabase schema & RLS):** Migrations `0001`–`0006`, `config.toml`, synthetic `seed.sql`, and 2 pgTAP suites (`33 + 17 = 50` planned assertions) exist on disk. Local reset, 50 pgTAP tests, lint, and remote push to `zustwhsvmpxkqkzwmhva` are **reported but not independently re-executed**. No `auth.users` → `public.profiles` trigger exists.
- **`F1-04` (FastAPI vertical slice):** `backend/` implements settings validation, JWKS verification (`RS256` only, hardcoded `AUTHORIZED_SUPABASE_HOST`), request-scoped `PostgRESTClient`, `GET /api/v1/me`, and `14` tests across 6 test files. Test pass and Uvicorn 401 probe are **reported but not independently re-executed**. Only HTTP `401` uses `ErrorEnvelope`; `404` and other HTTP/validation errors do not.
- **`F1-05` (Next.js foundation):** `frontend/` implements Next.js `16.4.6`, `proxy.ts`, `@supabase/ssr` clients, `requireUser`/`requireAdmin`, server-only `getMeForCurrentSession`/`getMeForVerifiedSession`, and `16` tests across 6 test files. Test/lint/typecheck/build passes are **reported but not independently re-executed**. Verified defects exist in `globals.css` (wrong HEX tokens), missing Tailwind v4 / shadcn/ui, uncaught auth guard exceptions in layouts, unrendered `/login?error=`, missing logout button, unguarded `cookieStore.set()` in `lib/supabase/server.ts`, missing explicit `cache: "no-store"`, and missing cache-isolation tests.
- **`F1-06` (Flutter foundation):** `lib/` and `test/` implement `SakuvaTheme`, `SakuvaApp`, `router.dart`, `SupabaseConfig`, `AuthState`, `AuthErrorMapper`, `AuthService`, `SupabaseAuthService`, `SessionController`, `LoginPage`, `RegisterPage`, and `24` tests across 9 test files; `build/app/outputs/flutter-apk/app-debug.apk` exists on disk (`2026-11-20`). Test/analyze/build/Chrome results are **reported but not independently re-executed**. Verified defects include the critical `/auth/loading` redirect dead-end in `lib/app/router.dart`, `GoRouter` recreation inside `SakuvaApp.build()`, missing logout and `/login`↔`/register` navigation, HTTPS-only `SupabaseConfig.validate` blocking local Supabase, and narrow unit/integration coverage.

### Documentation and Approval Records Baseline

- `plans/001-plan-approval-governance.md` (`COMPLETED`, Rev 2) — approved governance baseline.
- `plans/002-custom-sakuva-skills-architecture.md` (`PENDING_APPROVAL`, Rev 0) — stale note claiming Plan 001 is unimplemented; `.github/skills/` absent.
- `plans/003-development-roadmap.md` (`COMPLETED`, Rev 0).
- `plans/004-f1-02-core-data-contract.md` (`APPROVED`, Rev 0) — still says `Implementation status: Not started` despite F1-02 being committed.
- `plans/005-f1-03-database-foundation.md` (`PENDING_APPROVAL`, Rev 1) & `plans/005-f1-03-database-foundation-revision-3.md` (`IN_PROGRESS`, Rev 3) — duplicate Plan 005 files; superseded operationally by `plans/006` (`COMPLETED`).
- `batch-report.yaml` — states `status: "remote_deployment_passed"` while still listing `database_remote_operation` under `required_operational_authorizations_not_obtained`.
- `plans/007-f1-04-fastapi-vertical-slice.md` — header says `PENDING_APPROVAL`, footer says non-standard `IMPLEMENTATION_COMPLETE`, checkboxes unchecked, Rev history cites 12 tests vs. 14 tests in notes.
- `plans/008-f1-05-nextjs-web-foundation.md` — `PENDING_APPROVAL` (Rev 3), `Decision: Not approved`, `Implementation authorization: Not granted`, all checkboxes unchecked, zero verification recorded despite `frontend/` existing.
- `plans/009-f1-06-flutter-foundation.md` — `COMPLETED` (Rev 2), lacks exact approval quotation/timestamp per Plan 001, says `Operational authorization: Not granted` despite `pubspec.yaml` changes, and has stale pre-implementation findings in lines 32–35.
- `docs/DEVELOPMENT_ROADMAP.md` — `Last verified: 2026-11-19`; still lists `F1-05` and `F1-06` as `NOT_STARTED`, `Current active task: F1-05`, stale PH-01 summary, Test Record stopping at `2026-11-11`, and Change History stopping at `F1-03`.

---

## 4. Scope and Explicit Exclusions

### In Scope

1. Root `.gitignore` hardening and complete file classification (`PH-01A`).
2. Safe, read-only inspection procedure for the secondary worktree and owner disposition of `.github/modernize/` (`PH-01A`).
3. Surgical fixes and tests for verified `F1-06` Flutter auth/routing defects (`PH-01B`).
4. Surgical fixes and tests for verified `F1-05` Next.js auth/SSR/token/cache defects (`PH-01C`).
5. FastAPI JWKS algorithm verification, contract-consistent `ErrorEnvelope` handling, `public.profiles` initialization resolution, and local cross-stack verification (`PH-01D`).
6. Roadmap and Plan `004`–`009` documentation reconciliation, full local verification suite execution, and—subject to separate explicit Git authorization—scoped baseline checkpoint commit(s) (`PH-01E`).

### Explicit Exclusions

- No `PH-02`–`PH-06` domain features (profiles CRUD beyond resolving `/me` bootstrap decision, consents, financial periods, categories, transactions, budgets, dashboard, daily tracking, behavior engine, forecasting, learning, quizzes, admin analytics).
- No Flutter FastAPI domain HTTP client (deferred to `F2-01` per Plan 009; `F1-06` only exposes SDK session/token boundary).
- No modification to `contracts/openapi.json` or `contracts/fixtures/f1-02-core.json` (unless a separately approved contract-conflict revision is authorized).
- No modification to `web/` (Flutter Web scaffold) or deletion/pruning of any Git worktree.
- No replacement of Supabase Auth, `@supabase/ssr`, `supabase_flutter`, `proxy.ts`, `ChangeNotifier`, or `go_router`; no Alembic, custom JWT issuance, or service-role normal user paths.
- No remote Supabase mutation, `supabase db push`, remote reset, or deployment without separate explicit operational authorization.
- No Plan 002 skill creation (separate pending plan).
- No broad refactors or speculative visual polish outside `PH-01` stabilization criteria.

---

## 5. Implementation Work Packages

### Work Package Ordering Note

The official execution sequence for Plan 010 is strictly sequential: **`PH-01A` → `PH-01B` → `PH-01C` → `PH-01D` → `PH-01E`**. While `PH-01B` (Flutter), `PH-01C` (Next.js), and `PH-01D` (FastAPI) operate on technically independent codebases, official execution remains sequential so verification outputs, diffs, and documentation updates are easier to audit step by step. Acceptance criteria and scope are not altered to support parallelization.

---

### PH-01A — Repository Safety & Governance

- **Objective:** Prevent accidental staging or exposure of local secrets/temp artifacts, classify every modified and untracked file, establish a safe read-only inspection procedure for the secondary worktree, and settle handling of `.github/modernize/`.
- **Exact files / components expected to change:**
  - Modify: `.gitignore` (root)
  - Inspect read-only (outside sandbox if required by owner): `D:/Flutter/sakuva.worktrees/sakuva-minimal-f1-02-execution-plan-we-acknowled`
  - Inspect / decide only (no deletion without owner decision): `.github/modernize/java-upgrade/`
- **Required implementation steps:**
  1. Re-capture `git status --short --branch --untracked-files=all` before any edit.
  2. Update root `.gitignore` narrowly to ignore:
     - `supabase/.temp/` and `supabase/.branches/` (protecting `supabase/.temp/start-secrets/supabase_edge_runtime_sakuva/env/docker.env`)
     - `.env`, `.env.*` (with negation `!.env.example` and `!**/.env.example`)
     - `__pycache__/`, `*.py[cod]`, `.pytest_cache/`, `.venv/`, `venv/`
     - `.superpowers/` (if owner approves root-level ignore in addition to `.superpowers/sdd/.gitignore`)
  3. Confirm via `git status --short --untracked-files=all` that `supabase/.temp/**` and `supabase/.branches/**` no longer appear as untracked, and confirm no `.env` or secret file is visible to Git.
  4. Produce an explicit **File Classification Table** inside Plan 010's progress section grouping all remaining tracked/untracked files into:
     - Governance & plans (`AGENTS.md`, `.github/copilot-instructions.md`, `plans/*`)
     - `F1-03` Supabase (`supabase/config.toml`, `supabase/migrations/*`, `supabase/seed.sql`, `supabase/tests/*`, `batch-report.yaml` — clarify whether `batch-report.yaml` should be committed or kept local)
     - `F1-04` Backend (`backend/**`)
     - `F1-05` Frontend (`frontend/**`)
     - `F1-06` Flutter (`pubspec.yaml`, `pubspec.lock`, `lib/**`, `test/**`, generated platform registrants)
     - Local/ignored tool artifacts (`.github/modernize/java-upgrade/`, `.superpowers/sdd/`)
  5. **Secondary worktree safe inspection procedure (read-only; non-blocking if blocked; never delete or prune):**
     - Primary-worktree file classification and downstream stabilization (`PH-01B`–`PH-01D`) are **permitted to proceed** even if secondary-worktree inspection remains blocked by environment permissions.
     - Because sandbox permissions blocked `git -C` on `D:/Flutter/sakuva.worktrees/sakuva-minimal-f1-02-execution-plan-we-acknowled`, the project owner (or an explicitly authorized unsandboxed read-only command under `D-01`) may run:
       - `git -C "D:/Flutter/sakuva.worktrees/sakuva-minimal-f1-02-execution-plan-we-acknowled" status --short --branch`
       - `git -C "D:/Flutter/sakuva.worktrees/sakuva-minimal-f1-02-execution-plan-we-acknowled" diff --stat`
       - Read-only diff comparing `D:/Flutter/sakuva.worktrees/sakuva-minimal-f1-02-execution-plan-we-acknowled/contracts/openapi.json` against `D:/Flutter/sakuva/contracts/openapi.json` to inspect the 30-byte difference.
     - If inspection cannot be performed during execution, explicitly record the secondary worktree status in Plan 010 as **`INSPECTION_BLOCKED`** (with the exact permission/environment error) rather than stalling `PH-01A`.
     - **Never delete, modify, or prune the secondary worktree** under any condition in Plan 010.
  6. Record owner decision on `.github/modernize/java-upgrade/` (keep ignored locally vs. owner removes extension folder) and on `batch-report.yaml` (track in Git vs. ignore/leave local).
- **Dependencies:** Explicit approval of Plan 010 Revision 3 (and resulting implementation authorization); owner design decision `D-02` (`.github/modernize/` & `batch-report.yaml` handling); optional operational authorization `D-01` (secondary worktree inspection—if not granted or blocked, record `INSPECTION_BLOCKED` and continue primary-worktree classification).
- **Acceptance criteria:**
  1. `git check-ignore -v supabase/.temp/start-secrets/supabase_edge_runtime_sakuva/env/docker.env` matches root `.gitignore` (`git 2.46.2.windows.1`, `-v` verified).
  2. `git status --short --untracked-files=all` lists zero files under `supabase/.temp/`, `supabase/.branches/`, or any non-example `.env` file.
  3. Every remaining modified/untracked path in the primary worktree is classified by task (`Governance`, `F1-03`, `F1-04`, `F1-05`, `F1-06`) with zero unclassified files.
  4. Secondary worktree status is either (a) recorded with its `git status` and 30-byte `openapi.json` diff, or (b) explicitly recorded as `INSPECTION_BLOCKED` with exact blocker evidence; in both cases the secondary worktree is neither deleted nor pruned.
  5. No secret values are printed or written to any file.
- **Tests and verification commands:**
  ```powershell
  git status --short --branch --untracked-files=all
  git check-ignore -v supabase/.temp/start-secrets/supabase_edge_runtime_sakuva/env/docker.env
  git check-ignore -v supabase/.branches/_current_branch
  git check-ignore -v backend/.env
  git check-ignore -v backend/.env.example   # expected: NOT ignored (exit 1)
  git diff -- .gitignore
  ```
- **Risks and rollback considerations:**
  - *Risk:* Over-broad `.gitignore` pattern accidentally hides `.env.example` or `supabase/migrations/`. *Mitigation:* Verify with `git check-ignore -v` on both excluded and must-track files.
  - *Rollback:* Restore prior `.gitignore` lines only (never `git checkout -- .` or broad restore); zero impact on untracked files.

---

### PH-01B — Flutter Authentication & Routing Stabilization (`F1-06`)

- **Objective:** Fix the verified `/auth/loading` redirect dead-end, stabilize `GoRouter` lifecycle across rebuilds, add minimal supported auth navigation and logout controls, safely support local-dev HTTP Supabase URLs without weakening production HTTPS enforcement, and add widget/integration-level router transition tests.
- **Exact files / components expected to change:**
  - Modify: `lib/app/router.dart`
  - Modify: `lib/app/app.dart`
  - Modify: `lib/features/auth/login_page.dart`
  - Modify: `lib/features/auth/register_page.dart`
  - Modify (conditional on decision `D-03`): `lib/core/config/supabase_config.dart`
  - Modify / expand tests:
    - `test/app/router_test.dart`
    - `test/core/config/supabase_config_test.dart`
    - `test/features/auth/login_page_test.dart`
    - `test/features/auth/register_page_test.dart`
    - `test/widget_test.dart`
  - Preserve unchanged: `lib/app/theme/sakuva_theme.dart`, `lib/features/auth/session_controller.dart`, `lib/features/auth/supabase_auth_service.dart`, `lib/features/auth/auth_error_mapper.dart`, `pubspec.yaml`, `pubspec.lock`, `web/`.
- **Required implementation steps:**
  1. **Fix `authRedirect` in `lib/app/router.dart`:**
     - Define `isLoadingRoute = location == '/auth/loading'`.
     - While `status == AuthStatus.loading`: return `null` if on `/auth/loading`, else `'/auth/loading'`.
     - When `status == AuthStatus.signedOut`: redirect to `'/login'` if `isProtectedRoute || isLoadingRoute || location == '/'`; allow `/login` and `/register` without loop.
     - When `status == AuthStatus.failure`: redirect to `'/login'` (or safe error state) if `isProtectedRoute || isLoadingRoute || location == '/'`; never expose `/app`.
     - When `status == AuthStatus.signedIn`: redirect to `'/app'` if `isAuthRoute || isLoadingRoute || location == '/'`.
     - Keep `SessionController` as the sole auth state owner (`GoRouter.refreshListenable`); do not add a second auth boolean.
  2. **Stabilize `GoRouter` ownership and lifecycle in `lib/app/app.dart`:**
     - Convert `SakuvaApp` to a `StatefulWidget` that explicitly defines `GoRouter` ownership:
       - **Creation:** When `widget.sessionController != null`, `_SakuvaAppState` creates and owns a single `GoRouter` instance once in `initState()` via `createAppRouter(widget.sessionController!)`. (If an optional external `GoRouter` is ever injected for tests, mark it non-owned so `_SakuvaAppState` never disposes an externally owned router.)
       - **Update:** In `didUpdateWidget(covariant SakuvaApp oldWidget)`, recreate the owned `GoRouter` **only** if `oldWidget.sessionController != widget.sessionController` (disposing any prior owned router before creating the new one, or clearing it when `sessionController` becomes `null`). Ordinary parent rebuilds with the same `SessionController` instance reuse the existing `GoRouter` without resetting navigation state.
       - **Disposal:** In `dispose()`, call `_ownedRouter?.dispose()` and release the reference. `_SakuvaAppState` does **not** dispose `widget.sessionController` (which remains owned by its caller/entrypoint).
     - Preserve `SessionController` as the **single authentication state owner**; neither `SakuvaApp` nor `GoRouter` may store a duplicate signed-in/signed-out state variable.
  3. **Minimal auth navigation & logout UI (only within F1-06 foundation scope):**
     - Add navigation links between `/login` and `/register` (`LoginPage` → `/register`, `RegisterPage` → `/login`) using `go_router` navigation callbacks/actions without injecting Supabase SDK into widgets.
     - Add a minimal Logout button in the `/app` placeholder shell invoking `session.signOut()`, verifying logout triggers `signedOut` → `/login` redirect via `SessionController`.
     - Preserve Material 3 + `SakuvaTheme` tokens, non-judgmental Indonesian copy, and >=44dp touch targets.
  4. **Explicit development-only HTTP URL validation (`REQUIRES_USER_DECISION` `D-03`):**
     - Production/default validation in `SupabaseConfig.validate()` **always requires `https://`** for all hosts.
     - If `D-03` approves local HTTP support, require an **explicit development-only opt-in** (e.g., `--dart-define=ALLOW_INSECURE_LOCAL_HTTP=true` combined with a non-release guard such as `!kReleaseMode` or explicit `allowInsecureLocalHttp: bool` parameter defaulting to `false`) **and** distinguish two explicitly named local host categories:
       - **Actual loopback hosts:** `localhost`, `127.0.0.1`, `::1`
       - **Android Emulator host alias (distinct from loopback):** `10.0.2.2` (virtual router alias to host loopback, permitted only when explicitly opted into development-only local HTTP)
     - Reject `http://` for every non-allowlisted host (and for all hosts, including loopback and `10.0.2.2`, whenever the explicit development-only opt-in is `false` or in release builds). If `D-03` is not approved, keep strict HTTPS-only validation unconditionally.
  5. **Add real `GoRouter` widget & auth interaction tests:**
     - In `test/app/router_test.dart`: add unit cases for `authRedirect(signedOut/signedIn/failure, '/auth/loading')` **plus** widget tests pumping `SakuvaApp(sessionController: controller)` with a controlled `StreamController<SdkAuthEvent>` proving:
       - Boot stays on `/auth/loading` before `initialSession`.
       - `initialSession(hasSession: false)` transitions widget tree from `/auth/loading` → `LoginPage` (`/login`).
       - `initialSession(hasSession: true)` transitions widget tree from `/auth/loading` → `/app` shell.
       - Subsequent `signedOut` event (and Logout button tap) transitions `/app` → `LoginPage`.
       - Unexpected stream `close()` (`AuthStatus.failure`) transitions `/app` → `/login` with zero protected content visible.
       - Parent widget rebuild with the same `SessionController` preserves `GoRouter` state; swapping `SessionController` updates the router cleanly; unmounting `SakuvaApp` disposes the owned router cleanly without disposing the caller-owned `SessionController`.
     - In `test/core/config/supabase_config_test.dart`: if `D-03` is approved, test that loopback (`localhost`, `127.0.0.1`, `::1`) and Android Emulator alias (`10.0.2.2`) HTTP URLs fail closed by default and succeed only when explicit development-only HTTP opt-in is enabled, while non-local HTTP URLs always fail.
     - In `test/features/auth/login_page_test.dart` & `register_page_test.dart`: test form submission callbacks, mapped `AuthError` rendering, and navigation callbacks between `/login` and `/register`.
     - Retain and clearly label `test/integration/supabase_session_integration_test.dart` for what it actually verifies (synthetic SDK initialization and initial null session with `persistSession: false`, `autoRefreshToken: false`—do not overclaim persistence/refresh coverage).
- **Dependencies:** `PH-01A` complete (primary worktree classified); Plan 010 Revision 3 approval; owner design decision `D-03` (development-only HTTP opt-in). No new Dart/Flutter packages required.
- **Acceptance criteria:**
  1. `authRedirect` exits `/auth/loading` deterministically for `signedIn` → `/app`, `signedOut` → `/login`, and `failure` → `/login` with zero redirect loops.
  2. Pumping `SakuvaApp(sessionController: ...)` verifies live `GoRouter` transitions from `/auth/loading` to `/login` and `/app`, and logout back to `/login`, with `SessionController` remaining the sole auth state owner.
  3. Rebuilding `SakuvaApp` with the same `SessionController` preserves the active `GoRouter` instance and location; updating/disposing cleans up owned routers without leaking or disposing external controllers.
  4. `LoginPage`, `RegisterPage`, and `/app` provide working navigation between login/register and logout without exposing raw Supabase exceptions.
  5. HTTP URLs remain rejected by default (including loopback and `10.0.2.2`), and non-local HTTP URLs are always rejected even when dev opt-in is enabled.
  6. After confirming installed Dart/Flutter CLI flags in the execution environment (`flutter --version`, `dart format --help`), formatting, static analysis, and unit/widget tests pass with exact commands, exit codes, and test counts recorded.
- **Tests and verification commands:**
  *(Note: `dart` and `flutter` CLIs timed out in this read-only sandbox during Revision 1 verification; confirm `flutter --version` and `dart format --help` in the execution environment before running.)*
  ```powershell
  # Mandatory local verification (after confirming CLI availability/help):
  flutter --version
  dart format --help
  dart format --output=none --set-exit-if-changed lib test
  flutter analyze
  flutter test
  # Optional build verification (record outcome or mark unrun):
  flutter build apk --debug
  ```
- **Risks and rollback considerations:**
  - *Risk:* Changing `SakuvaApp` to `StatefulWidget` could leak `GoRouter` or accidentally dispose caller-owned `SessionController`. *Mitigation:* Track ownership explicitly (`_ownedRouter`), dispose only `_ownedRouter` on `didUpdateWidget`/`dispose`, and cover rebuild/swap/unmount in widget tests.
  - *Risk:* Permitting `http://` too broadly weakens transport security or leaks into release builds. *Mitigation:* Default `false`, require explicit dev-only opt-in + non-release guard, distinguish loopback (`localhost`/`127.0.0.1`/`::1`) from Android Emulator alias (`10.0.2.2`), and add negative tests.
  - *Rollback:* Changes are isolated to 5 files under `lib/` and tests under `test/`; revert only those files if a regression appears.

---

### PH-01C — Next.js Authentication & UI Stabilization (`F1-05`)

- **Objective:** Align `frontend/` with SAKUVA's locked brand tokens and Plan 008's fail-closed security/caching guarantees without altering Next.js 16, `proxy.ts`, `@supabase/ssr`, or the verified-snapshot FastAPI token forwarding model.
- **Exact files / components expected to change:**
  - Modify: `frontend/app/globals.css`
  - Modify: `frontend/lib/supabase/server.ts`
  - Modify: `frontend/lib/api/client.ts`
  - Modify: `frontend/app/(user)/layout.tsx`, `frontend/app/(user)/page.tsx`
  - Modify: `frontend/app/admin/layout.tsx`, `frontend/app/admin/page.tsx`
  - Modify: `frontend/app/login/page.tsx`
  - Create (minimal reusable shells per Plan 008):
    - `frontend/components/app-shell.tsx` — **authenticated application shell** (shared chrome/navigation and Logout form control for authenticated `(user)` and `admin` areas only)
    - `frontend/components/auth-shell.tsx` — **unauthenticated login/register presentation shell** (clean centered layout for `/login` and future `/register`; contains **no** logout control or authenticated navigation)
  - Modify / add tests: `frontend/tests/auth-guards.test.mjs`, `frontend/tests/fastapi-client.test.mjs`, `frontend/tests/smoke.test.mjs`, `frontend/tests/supabase-clients.test.mjs`
  - Conditional (ONLY if owner approves `D-04` + separate dependency authorization): `frontend/package.json`, `frontend/package-lock.json`, Tailwind v4 config.
  - Preserve unchanged: `frontend/proxy.ts` (unless a verified defect is found), `frontend/lib/supabase/browser.ts`, `frontend/lib/auth/guards.ts`, `frontend/lib/auth/actions.ts`, `web/`.
- **Required implementation steps:**
  1. **Fix SAKUVA semantic brand tokens in `frontend/app/globals.css`:**
     - Align CSS custom properties to the locked tokens in `docs/AGENTS.md` §7 and `lib/app/theme/sakuva_theme.dart`:
       - `--deep-forest: #143D35`
       - `--fresh-mint: #64D8A3`
       - `--warm-amber: #F2B95E`
       - `--dark-neutral: #172B27`
     - Keep light surface/text/focus contrast accessible (`#F7F9F7` background, `#172B27` text).
  2. **Fix Server Component cookie mutation handling in `frontend/lib/supabase/server.ts` without suppressing unrelated errors:**
     - Separate read-only Server Component cookie handling from mutable Server Action / Proxy cookie handling (or narrow error handling explicitly):
       - In `getServerSupabaseClient()` (used by Server Components), handle **only** the specific Next.js read-only Server Component cookie-mutation constraint (e.g., a dedicated read-only `setAll` no-op or a typed/message-checked guard that ignores only Next.js's *"Cookies can only be modified in a Server Action or Route Handler"* error and **rethrows** any unrelated error).
       - Never use a bare catch-all that silently swallows unexpected runtime, config, or cookie-serialization errors.
       - Keep direct, unmasked `cookieStore.set(...)` in Server Actions (`app/login/actions.ts`, `app/logout/actions.ts`) and `proxy.ts` so session-cookie persistence failures fail visibly.
  3. **Fix protected layout fail-closed handling (`(user)/layout.tsx` & `admin/layout.tsx`):**
     - In `app/(user)/layout.tsx`: catch `AuthenticationRequiredError` and call `redirect("/login")` (never leak children or crash with an unhandled 500). Render authenticated children inside `AppShell` (`components/app-shell.tsx`).
     - In `app/admin/layout.tsx`: catch `AuthenticationRequiredError` → `redirect("/login")`; catch `ForbiddenError` → render an explicit, non-judgmental Forbidden UI state (no admin content, no admin API calls, and no authenticated admin shell exposed). Render verified admin children inside `AppShell` with admin context.
     - Keep `requireUser` / `requireAdmin` in `lib/auth/guards.ts` relying exclusively on `getUser()` and `app_metadata?.role === "admin"`.
  4. **Complete minimal Login, Logout, and User/Admin shell UX:**
     - Wrap `app/login/page.tsx` in `AuthShell` (`components/auth-shell.tsx`, unauthenticated presentation shell only—no logout control) and update it to read Next.js 16 async `searchParams` (`await searchParams`) and safely render `?error=` messages (plain text via React escaping, never raw HTML or provider internals).
     - Place the Logout form button (wired to `app/logout/actions.ts`) **exclusively inside `AppShell` (`components/app-shell.tsx`)** for authenticated `(user)` and `admin` areas, with accessible focus and >=44px touch targets.
     - Handle FastAPI `/api/v1/me` failure gracefully in `app/(user)/page.tsx` (e.g., if backend is unavailable or returns `404` `PROFILE_NOT_FOUND` under `D-07` Option B, render a safe error/onboarding-pending notice inside the authenticated shell rather than an unhandled crash).
  5. **Enforce cache isolation in `frontend/lib/api/client.ts` and protected routes:**
     - Explicitly pass `cache: "no-store"` in `getMeForVerifiedSession()` `fetch` options so Next.js Data Cache can never cache personal authenticated responses across users.
     - Export `dynamic = "force-dynamic"` in protected user/admin layouts or pages to guarantee dynamic per-request rendering.
     - Add focused tests in `frontend/tests/fastapi-client.test.mjs`, `frontend/tests/supabase-clients.test.mjs`, and `frontend/tests/auth-guards.test.mjs` verifying:
       - `cache: "no-store"` is sent on every FastAPI request.
       - A failed first concurrent request does not leak or corrupt the second caller's `Authorization` header.
       - Untrusted/empty/invalid token snapshots make zero FastAPI calls.
       - Verified token passed to `getClaims(accessToken)` equals the exact `Authorization` Bearer token sent to FastAPI.
       - Read-only Server Component cookie-mutation guard ignores only the expected read-only cookie-context error and rethrows unrelated errors.
       - Non-admin callers to `/admin` fail closed and cannot render admin shell content.
  6. **Resolve Tailwind CSS v4 / shadcn/ui & env-var naming (`REQUIRES_USER_DECISION` `D-04`, `D-05`):**
     - `D-04`: Decide whether to defer Tailwind CSS v4 + shadcn/ui installation to `F2-01` (keeping `PH-01` zero-dependency-change) or install them now under separate dependency authorization. Any deferral must be recorded as a temporary deviation from `docs/ARCHITECTURE_TECH_STACK_SAKUVA_v1.2.md` §1 in `PH-01E`.
     - `D-05`: Confirm keeping server-only `FASTAPI_BASE_URL` in `frontend/.env.example` (safer for server-only API client) and documenting the naming divergence from `ARCHITECTURE §10`'s `NEXT_PUBLIC_API_BASE_URL` in `PH-01E`.
- **Dependencies:** `PH-01A` and `PH-01B` complete (official sequential order); Plan 010 Revision 3 approval; owner design decisions `D-04` and `D-05` (selecting installation under `D-04` does not authorize installation by itself—a separate explicit dependency operational authorization is still required before modifying `frontend/package.json` or running `npm install`).
- **Acceptance criteria:**
  1. `frontend/app/globals.css` contains exact SAKUVA HEX tokens `#143D35`, `#64D8A3`, `#F2B95E`, `#172B27`.
  2. `components/app-shell.tsx` wraps authenticated user/admin areas with the Logout control; `components/auth-shell.tsx` wraps `/login` with zero logout controls or protected navigation.
  3. Unauthenticated requests to `/` or `/admin` redirect cleanly to `/login` (fail closed); non-admin authenticated requests to `/admin` render a Forbidden state without exposing admin content.
  4. `/login?error=...` renders the safe error message; Logout triggers `logout()` Server Action and redirects to `/login`.
  5. `getServerSupabaseClient()` handles the Next.js read-only Server Component cookie-mutation error without silently suppressing unrelated errors; Server Actions and `proxy.ts` keep unmasked cookie writes.
  6. `getMeForVerifiedSession()` sends `cache: "no-store"`, verifies and forwards the exact same token snapshot, and isolates concurrent callers (including when one fails).
  7. Mandatory local checks (`npm --prefix frontend test`, `typecheck`, `lint`, `build`, all verified against `frontend/package.json` scripts on Node `v24.20.0` / npm `11.19.0`) pass with exact commands, exit codes, and test counts recorded.
- **Tests and verification commands:**
  *(Verified CLI commands: `node v24.20.0`, `npm 11.19.0`, scripts confirmed in `frontend/package.json`.)*
  ```powershell
  npm --prefix frontend test
  npm --prefix frontend run typecheck
  npm --prefix frontend run lint
  npm --prefix frontend run build
  ```
- **Risks and rollback considerations:**
  - *Risk:* Broad `catch {}` around `cookieStore.set` would mask real bugs or cookie-serialization failures. *Mitigation:* Handle only the specific read-only Server Component cookie-context error (or use a dedicated read-only Server Component adapter) and test that unrelated errors still throw; keep Server Actions (`login`/`logout`) and `proxy.ts` unmasked.
  - *Risk:* `next build` static pre-rendering could fail if protected pages lack `force-dynamic`. *Mitigation:* Verify with `npm --prefix frontend run build`.
  - *Rollback:* Changes are isolated inside `frontend/` with zero impact on Flutter, FastAPI, or Supabase.

---

### PH-01D — FastAPI & Cross-Stack Verification (`F1-04` + `F1-03` Local Verification)

- **Objective:** Verify the actual JWT signing algorithm used by the configured Supabase project (without guessing), standardize FastAPI `ErrorEnvelope` responses per `contracts/openapi.json`, settle the `public.profiles` initialization strategy for new users, enable safe local cross-stack testing, and independently verify local Supabase and FastAPI behavior while keeping remote operations strictly separated.
- **Exact files / components expected to change:**
  - Modify: `backend/app/main.py` (consistent `ErrorEnvelope` exception handlers)
  - Modify (conditional on JWKS inspection & decision `D-06`): `backend/app/core/config.py`, `backend/app/core/auth.py`
  - Modify (conditional on decision `D-07`): `backend/app/repositories/profiles.py`, `backend/app/api/v1/me.py`, and/or a new forward-only migration in `supabase/migrations/` **only if separately authorized**
  - Modify / expand tests:
    - `backend/tests/unit/test_auth.py`
    - `backend/tests/unit/test_config.py`
    - `backend/tests/integration/test_me.py`
    - `backend/tests/integration/test_me_production_wiring.py`
  - Preserve unchanged: `contracts/openapi.json`, `supabase/migrations/202611190001`–`0006` (forward-only rule; never edit deployed migrations).
- **Required implementation steps:**
  1. **Verify actual Supabase JWKS algorithm (conditional on optional operational authorization `D-06`):**
     - Do **not** assume `RS256` or `ES256`.
     - **Scope boundary of `D-06`:** `D-06` authorizes **only** a read-only public HTTP GET to `https://zustwhsvmpxkqkzwmhva.supabase.co/auth/v1/.well-known/jwks.json` (public signing keys only—no secrets). `D-06` does **not** require `D-10`, does **not** authorize remote migration inspection, and does **not** permit remote database writes.
     - **If `D-06` is granted (or owner supplies verified `alg`/`kty`):** Record the observed `alg` and `kty`/`crv` values; update `Settings.allowed_jwt_algorithms` in `backend/app/core/config.py` only to match the verified asymmetric algorithm(s) (never `"none"` or `"HS256"`); add unit tests in `backend/tests/unit/test_auth.py` for the verified algorithm(s) and `alg`/`kty` compatibility.
     - **If `D-06` is NOT granted or is deferred:** `PH-01D` still proceeds with all work that does not require live JWKS (Step 2 `ErrorEnvelope`, Step 3 `D-07` profile handling, Step 4 `D-08` local host option, and Step 5 independent local tests). Record **`UNVERIFIED_LIVE_JWKS`**, do **not** claim live Supabase compatibility, and do **not** expand `Settings.allowed_jwt_algorithms` based on assumptions.
  2. **Standardize `ErrorEnvelope` in `backend/app/main.py`:**
     - Align all `HTTPException` (`401`, `403`, `404`, `409`, etc.) and `RequestValidationError` (`422`) handlers to return `ErrorEnvelope(success=False, message=..., error_code=...)`, matching `contracts/openapi.json` (`components.responses.Unauthorized`, `Forbidden`, `NotFound`, `Conflict`, `ValidationError`).
     - Ensure no internal exception strings, stack traces, or PostgREST internals leak in error messages.
  3. **Resolve `public.profiles` initialization for newly registered users (`REQUIRES_USER_DECISION` `D-07`):**
     - **Verified contract evidence (`contracts/openapi.json`):**
       - `servers[0].url` is `/api/v1`, and **`PUT /api/v1/profile` DOES exist** (`operationId: "updateProfile"`, tag `"Profile and consent"`, summary `"Update the caller's application profile"`, request body `ProfileUpdate`: `{display_name, education_level, age_group}`, responses `200 Profile`, `401 Unauthorized`, `422 ValidationError`).
       - However, `contracts/openapi.json` describes `PUT /api/v1/profile` as an *update* without explicitly specifying upsert/initial-creation semantics when no `public.profiles` row exists, and `GET /api/v1/me` (`getVerifiedIdentity`) declares only `200` (`Identity`, non-nullable `profile: Profile`) and `401` (`Unauthorized`)—it does **not** declare a `404` response.
       - Migrations `0001`–`0006` contain no `auth.users` signup trigger, and `backend/app/repositories/profiles.py` currently raises HTTP `404` when no profile row exists.
     - Present concrete options to the project owner before coding (**Plan 010 does not modify `contracts/openapi.json`**):
       - **Option B (Recommended — application-layer handling; no DB migration in Plan 010):** Keep the database schema unchanged in `PH-01`; return contract-shaped `404` `ErrorEnvelope(error_code="PROFILE_NOT_FOUND")` from `GET /api/v1/me` when no profile row exists yet; handle `404` cleanly in `frontend/app/(user)/page.tsx` (onboarding-pending notice). Because `GET /api/v1/me` in `contracts/openapi.json` currently declares only `200` and `401` (not `404`), selecting Option B introduces a **temporary API contract deviation** that **must** be explicitly documented in `PH-01E` (in `docs/DEVELOPMENT_ROADMAP.md` and Plan 010), with both **(a) OpenAPI response synchronization for `GET /api/v1/me`** and **(b) initial-profile creation / upsert semantics on `PUT /api/v1/profile`** added to the explicit **`F2-01` decisions list**. Plan 010 does **not** edit `contracts/openapi.json`.
       - **Option A (Database trigger — design choice only; requires separate explicit migration operational authorization):** Add forward-only migration `202611230001_auto_create_profile_on_signup.sql` (`AFTER INSERT ON auth.users` `SECURITY DEFINER` with fixed `search_path = pg_catalog, public`, inserting `(new.id)` into `public.profiles` with `ON CONFLICT DO NOTHING`), tested locally via local reset + pgTAP (and pushed remotely only with separate future operator approval; remote push remains strictly prohibited in Plan 010). Selecting Option A under `D-07` does **not** automatically authorize migration creation—a separate explicit migration operational authorization is required.
     - Implement only the owner-selected option after explicit `D-07` design decision (and separate migration operational authorization if Option A is chosen).
  4. **Local Supabase configuration support (`REQUIRES_USER_DECISION` `D-08`):**
     - Decide independently under `D-08` whether `backend/app/core/config.py` should keep `AUTHORIZED_SUPABASE_HOST` strictly locked to `zustwhsvmpxkqkzwmhva.supabase.co` or also accept loopback `http://127.0.0.1:<port>` / `http://localhost:<port>` when an explicit local test mode is enabled so FastAPI can be tested end-to-end against local Supabase (`port = 55421`).
  5. **Independent local verification & CLI syntax guard (strictly distinguishing local vs. remote):**
     - **Mandatory local checks (CLI verified: Python `3.13.7`, pytest `8.4.2`):**
       - Run `python -m json.tool contracts\openapi.json > $null` and `python -m json.tool contracts\fixtures\f1-02-core.json > $null`.
       - Run `$env:PYTHONPATH="backend"; python -m pytest backend\tests -q`.
       - Start Uvicorn locally with synthetic env and verify unauthenticated `GET /api/v1/me` returns HTTP `401` with exact `ErrorEnvelope`.
     - **Optional Supabase CLI local verification (`D-09` separate authorization required; CLI help unverified in sandbox):**
       - During Revision 1 inspection, invoking `supabase --version` / `supabase test db --help` / `supabase db reset --help` / `supabase db lint --help` / `supabase migration list --help` failed inside the sandbox with `EPERM: operation not permitted, mkdir 'C:\Users\A1404VA\.supabase'` (Bun v1.4.4 binary).
       - Consequently, Supabase CLI command syntax cited from Plan 006 is **not** treated as a verified acceptance criterion until `supabase --version` and `supabase <subcommand> --help` are run and verified in the authorized execution environment. Only after confirming exact supported flags may local reset, pgTAP tests, and public-schema lint be executed.
     - **Remote Supabase migration-list verification (`zustwhsvmpxkqkzwmhva`) is strictly separated and read-only if authorized (`D-10`):** `D-10` authorizes **only** a read-only remote migration-list check (after verifying `supabase migration list --help`). `D-10` does **not** authorize JWKS inspection (`D-06`), and `D-06` does **not** require `D-10`. If `D-10` is deferred, record remote migration state as `REPORTED_UNVERIFIED`. **Remote database writes (`supabase db push`, remote reset, remote SQL mutations) remain strictly prohibited under Plan 010.**
- **Dependencies:** `PH-01A`, `PH-01B`, and `PH-01C` complete (official sequential order); Plan 010 Revision 3 approval; relevant owner design decisions `D-07` and `D-08` (selecting Option A under `D-07` does not authorize migration creation by itself—a separate explicit migration operational authorization is required); optional/conditional operational authorizations `D-06` (read-only public JWKS HTTP GET; deferrable as `UNVERIFIED_LIVE_JWKS`), `D-09` (local Docker/Supabase; deferrable), and `D-10` (read-only remote migration list; deferrable as `REPORTED_UNVERIFIED`).
- **Acceptance criteria:**
  1. If `D-06` is authorized (or owner supplies verified `alg`/`kty`), actual Supabase JWKS `alg`/`kty` is verified from evidence and covered by unit + production-wiring tests; if `D-06` is deferred, status is recorded explicitly as `UNVERIFIED_LIVE_JWKS`, no live Supabase compatibility is claimed, and `allowed_jwt_algorithms` is not expanded by assumption.
  2. FastAPI returns `ErrorEnvelope` (`success: false`, `message`, `error_code`) for `401`, `404`, and `422` without leaking internals.
  3. `public.profiles` initialization behavior for new users matches the owner's explicit `D-07` design decision and is tested without modifying `contracts/openapi.json`; if Option B is chosen, `GET /api/v1/me` returning `404 PROFILE_NOT_FOUND` is flagged for temporary API contract deviation documentation in `PH-01E`.
  4. Mandatory local backend verification (`contracts` JSON validation, `pytest backend\tests -q`, local Uvicorn `401` probe) passes with exact commands, exit codes, and test counts recorded, regardless of whether optional `D-06`, `D-09`, or `D-10` are deferred.
  5. Optional local/remote Supabase CLI commands are run only if separately authorized (`D-09`/`D-10`) and only after verifying exact CLI help syntax; remote database writes (`supabase db push`, remote reset, remote SQL mutations) are never executed; local vs. remote verification states are explicitly separated.
- **Tests and verification commands:**
  ```powershell
  # Mandatory local verification (verified CLIs: Python 3.13.7, pytest 8.4.2):
  python -m json.tool contracts\openapi.json > $null
  python -m json.tool contracts\fixtures\f1-02-core.json > $null
  $env:PYTHONPATH="backend"; python -m pytest backend\tests -q
  # Local Uvicorn smoke probe (synthetic config, unauthenticated GET /api/v1/me -> 401 ErrorEnvelope)

  # Optional local Supabase verification (ONLY if D-09 authorized; verify --help syntax FIRST):
  # supabase --version
  # supabase db reset --help
  # supabase test db --help
  # supabase db lint --help
  # (Run exact verified reset / pgTAP / lint commands from --help output)

  # Optional remote read-only check (ONLY if D-10 authorized; verify --help syntax FIRST; NO db push):
  # supabase migration list --help
  ```
- **Risks and rollback considerations:**
  - *Risk:* Allowing `HS256` or deriving algorithm from JWT header would introduce JWT forgery vulnerabilities. *Mitigation:* Permit only explicitly configured asymmetric algorithms and enforce `alg`/`kty` compatibility.
  - *Risk:* Relying on unverified Supabase CLI flags could fail or behave unexpectedly across CLI versions. *Mitigation:* Verify `supabase --version` and `<subcommand> --help` before running any optional Supabase command.
  - *Risk:* Adding a DB trigger without remote parity could cause local/remote schema drift. *Mitigation:* Recommend Option B (no schema change in `PH-01`); Option A requires separate migration authorization and explicit tracking of unpushed local migration status because remote writes are prohibited in Plan 010.
  - *Rollback:* Backend edits are confined to `backend/app/` and `backend/tests/`; no existing migration (`0001`–`0006`) is edited.

---

### PH-01E — Roadmap Reconciliation, Final Verification & Baseline Checkpoint

- **Objective:** Reconcile `docs/DEVELOPMENT_ROADMAP.md` and Plans `004`–`009` against verified repository evidence and honest approval records, execute the complete final verification suite across all PH-01 components, and—only after separate explicit Git authorization—commit a clean, scoped `PH-01` baseline.
- **Exact files / components expected to change:**
  - Modify: `docs/DEVELOPMENT_ROADMAP.md`
  - Modify (status/closeout notes only, preserving original revision history and never fabricating approvals):
    - `plans/004-f1-02-core-data-contract.md`
    - `plans/005-f1-03-database-foundation.md` (mark `SUPERSEDED` by Plan 005 Rev 3 / Plan 006 if owner confirms)
    - `plans/005-f1-03-database-foundation-revision-3.md` (cross-reference Plan 006 completion)
    - `plans/007-f1-04-fastapi-vertical-slice.md` (align header/footer status to `COMPLETED` and test count `14`)
    - `plans/008-f1-05-nextjs-web-foundation.md` (record actual owner-confirmed approval evidence or explicitly document missing retroactive approval record per `D-11`, plus actual implementation/verification evidence)
    - `plans/009-f1-06-flutter-foundation.md` (record stabilization follow-up reference to Plan 010 and actual verification evidence)
    - `plans/010-ph01-stabilization-verification-checkpoint.md` (progress, verification results, closeout)
    - `batch-report.yaml` (if retained, reconcile contradictory `required_operational_authorizations_not_obtained` field)
  - Preserve unchanged: `docs/BRD.md`, `docs/PRD.md`, `docs/TDD.md`, `docs/ARCHITECTURE_TECH_STACK_SAKUVA_v1.2.md`, `docs/AGENTS.md`, `docs/copilot-instructions.md`, `plans/002-custom-sakuva-skills-architecture.md`.
- **Required implementation steps:**
  1. **Re-run the full local verification suite** across all changed and untouched `PH-01` layers (contract JSON, FastAPI pytest, Next.js test/typecheck/lint/build, Flutter format/analyze/test, and local Supabase reset/pgTAP if `D-09` authorized). Capture exact commands, exit codes, pass counts, and any unrun checks (e.g., physical Android device, Windows Developer Mode).
  2. **Reconcile `docs/DEVELOPMENT_ROADMAP.md`:**
     - Update `Last verified` date.
     - Update `F1-05` and `F1-06` tracker rows (`Status`, `Implementation notes`, `Verification result`) based strictly on executed evidence—distinguishing implementation completion from verification completion and recording exact commands, exit codes, test counts, and remaining limitations (no Android device/emulator, Windows Developer Mode symlink policy, local vs. remote DB verification state).
     - **Document architecture-doc and temporary API contract deviations resulting from `D-04`, `D-05`, or `D-07`:** Without editing authoritative `docs/ARCHITECTURE_TECH_STACK_SAKUVA_v1.2.md`, `docs/AGENTS.md`, or `contracts/openapi.json`, record clearly in `docs/DEVELOPMENT_ROADMAP.md` and Plan 010:
       - If `D-04` defers Tailwind CSS v4 + shadcn/ui to `F2-01`: note the intentional temporary `PH-01` deviation from `ARCHITECTURE §1` (`Styling web: Tailwind CSS v4 + shadcn/ui`) and track adoption in `PH-02`.
       - If `D-05` keeps server-only `FASTAPI_BASE_URL`: note the explicit divergence from `ARCHITECTURE §10` (`NEXT_PUBLIC_API_BASE_URL`), explaining why a server-only env var is used and flagging `ARCHITECTURE §10` for future owner-approved documentation alignment.
       - If `D-07` selects Option B: explicitly record `GET /api/v1/me` returning `404 PROFILE_NOT_FOUND` (when no `public.profiles` row exists yet) as a **temporary API contract deviation** because `GET /me` in `contracts/openapi.json` currently declares only `200` and `401`. Add both **(a) OpenAPI response synchronization for `GET /api/v1/me`** and **(b) initial-profile creation / upsert semantics on `PUT /api/v1/profile`** to the explicit **`F2-01` decisions list**. Reaffirm that Plan 010 does **not** modify `contracts/openapi.json`.
     - Update Section 3 `PH-01` status/summary (`COMPLETED` only if all `PH-01` acceptance criteria pass; otherwise keep `IN_PROGRESS` with exact open items).
     - Update Section 5 (`Current development position`, `Last completed task`, `Current active task` → `F2-01` once `PH-01` closes, retaining open `PH-02+` product blockers and any `F2-01` contract decisions queued by `D-07` Option B).
     - Append executed checks for `F1-03`–`F1-06` and Plan 010 to Section 6 Test Record and Section 7 Change History.
  3. **Reconcile Plans `004`–`009` truthfully (`REQUIRES_USER_DECISION` `D-11`):**
     - **Never fabricate historical approvals, wording, or timestamps.** Preserve every existing revision-history table row intact (append-only).
     - **Plan 008 (`F1-05`) — separate two distinct records:**
       1. *Document revision approval* (whether Plan 008 Revision 3 itself was approved); and
       2. *Frontend implementation & npm dependency authorization* (whether implementing `frontend/` and installing npm dependencies was separately authorized).
       Record only owner-provided historical facts for each, or explicitly state *"not recorded in Plan 008 prior to 2026-11-23 audit; reconciled under Plan 010"*.
     - **Plan 009 (`F1-06`) — reconcile two records independently:**
       1. *Plan implementation approval* (line 517 records owner approval on `2026-11-20` without exact revision/timestamp/quotation); and
       2. *Separate dependency operational authorization* for adding `supabase_flutter` and `go_router` to `pubspec.yaml`/`pubspec.lock` (currently contradicts line 520 `Operational authorization: Not granted`).
       Record owner-confirmed facts for each independently, plus cross-reference to Plan 010 stabilization.
     - **Plans `004`, `005`, `007`:** Reconcile status labels to Plan 001's exact lifecycle vocabulary (`COMPLETED` / `SUPERSEDED`) and fix Plan 007's `12` vs. `14` test-count mismatch without erasing prior revision rows.
  4. **Baseline Git checkpoint (`REQUIRES_USER_DECISION` `D-12` — separate explicit Git operational authorization required):**
     - Do **not** run `git add .` or stage any file without explicit Git authorization.
     - Confirm branch strategy with owner (`D-12`): commit on current branch `feature/f1-03-database-foundation`, rename/create a checkpoint branch (e.g. `checkpoint/ph01-baseline`), or merge to `master` later.
     - Stage **explicit file paths only** (grouped into clean task-scoped commits—e.g., governance/plans, `F1-03`, `F1-04`, `F1-05`, `F1-06`, Plan 010 stabilization—or one owner-approved PH-01 checkpoint commit).
     - Before committing, run `git diff --cached --name-only` and secret-pattern check on staged files to verify zero secrets, zero `supabase/.temp/**`, zero `.env`, and zero unintended artifacts.
     - Never push to any remote unless separately and explicitly authorized.
- **Dependencies:** `PH-01A`, `PH-01B`, `PH-01C`, `PH-01D` complete; Plan 010 Revision 3 approval; owner design decision `D-11` (independent reconciliation of Plan 008/009 approvals & operational authorizations); optional separate operational authorization `D-12` (Git checkpoint & branch authorization—if deferred, `PH-01E` completes documentation reconciliation and final local verification without performing any Git staging or commit).
- **Acceptance criteria:**
  1. Every status in `docs/DEVELOPMENT_ROADMAP.md` matches verified execution evidence with exact commands, exit codes, test counts, and limitations; no unrun check is marked passed.
  2. Architecture-document inconsistencies arising from `D-04` or `D-05`—and, if `D-07` Option B is chosen, the temporary API contract deviation (`GET /api/v1/me` returning `404 PROFILE_NOT_FOUND`) plus the queued `F2-01` OpenAPI/`PUT /api/v1/profile` upsert decisions—are explicitly documented in `docs/DEVELOPMENT_ROADMAP.md` and Plan 010 without modifying authoritative docs or `contracts/openapi.json`.
  3. Plans `004`–`009` and `010` use valid Plan 001 lifecycle statuses, preserve all prior revision-history entries, distinguish document approval from implementation/dependency authorization on Plans 008 and 009, and contain zero fabricated approvals or timestamps.
  4. All mandatory local verification suites pass in a clean re-run after final edits.
  5. If Git checkpointing (`D-12`) is authorized, `git status --short` shows zero unintended staged/untracked project source files, zero secrets staged, and a verified diff; if Git checkpointing is deferred, the working tree is cleanly classified and ready for manual commit.
- **Tests and verification commands:**
  ```powershell
  # Mandatory local verification (Git 2.46.2, Python 3.13.7, pytest 8.4.2, Node v24.20.0, npm 11.19.0 verified;
  # confirm Dart/Flutter CLI availability & --help before executing Flutter commands):
  python -m json.tool contracts\openapi.json > $null
  python -m json.tool contracts\fixtures\f1-02-core.json > $null
  $env:PYTHONPATH="backend"; python -m pytest backend\tests -q
  npm --prefix frontend test
  npm --prefix frontend run typecheck
  npm --prefix frontend run lint
  npm --prefix frontend run build
  dart format --output=none --set-exit-if-changed lib test
  flutter analyze
  flutter test
  git status --short --branch --untracked-files=all
  ```
- **Risks and rollback considerations:**
  - *Risk:* Accidental staging of secrets or unrelated local artifacts during checkpoint. *Mitigation:* Explicit path-by-path staging only (no `git add .`), mandatory pre-commit `git diff --cached --name-only` review, and `.gitignore` verification from `PH-01A`.
  - *Risk:* Overstating `PH-01` readiness while remote Supabase state or Android hardware remains unverified. *Mitigation:* Explicitly list unrun checks and environment limits in the roadmap and Plan 010 closeout.
  - *Rollback:* Documentation edits can be adjusted cleanly; do not use destructive Git commands (`reset --hard`, `clean -fd`, `force-push`).

---

## 6. Security Requirements

All work packages must enforce these non-negotiable security invariants:

1. **Zero secret exposure:** Never read, print, log, or stage `supabase/.temp/start-secrets/supabase_edge_runtime_sakuva/env/docker.env`, `.env`, database passwords, JWT secrets, service-role keys, or real access/refresh tokens. Only publishable keys (`SUPABASE_PUBLISHABLE_KEY` / `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY`) and synthetic placeholders may appear in client config, tests, or `.env.example`.
2. **Supabase Auth ownership:** Do not introduce password tables, custom JWT issuance, custom refresh timers, or FastAPI `/auth/*` endpoints.
3. **Strict JWT verification:** FastAPI must verify JWT signatures against configured Supabase JWKS using an explicit allowlisted asymmetric algorithm set (`alg` never derived from token header; `alg`/`kty` compatibility enforced; `iss`, `aud`, `exp`, `sub` validated; one JWKS refresh on unknown `kid`).
4. **Trusted admin authorization:** Admin access in PostgreSQL RLS, FastAPI, and Next.js (`requireAdmin`) must read **only** `app_metadata.role === "admin"`. `user_metadata` and client-supplied fields must never grant admin access.
5. **Caller-scoped PostgREST & RLS preservation:** FastAPI forwards the verified caller's exact Bearer token with the publishable `apikey` via request-scoped HTTPX clients. Service-role keys are prohibited for routine user operations.
6. **Next.js SSR & cache isolation:** `proxy.ts` performs session refresh/cookie propagation only; protected server layouts/pages enforce verified identity via `getUser()`/`getClaims()`. The exact verified access-token snapshot is forwarded per request with `cache: "no-store"` and dynamic rendering so personal data cannot leak across users.
7. **Fail-closed behavior:** Missing, invalid, expired, or unverifiable sessions—and unexpected Flutter auth stream completion—must never render protected content or invoke FastAPI.
8. **Transport security:** Production Supabase and PostgREST URLs **always require HTTPS**. For Flutter (`PH-01B`), **actual loopback hosts** (`localhost`, `127.0.0.1`, `::1`) and the **Android Emulator host alias** (`10.0.2.2` — explicitly distinct from a loopback host) may use HTTP **only** with an explicit development-only opt-in, non-release enforcement, and owner design decision `D-03`. For FastAPI (`PH-01D`), local backend endpoint allowance follows owner design decision `D-08` independently (`localhost` / `127.0.0.1` only if `D-08` approves explicit local test mode).
9. **Safe Git & remote boundaries:** Never run `git add .`, destructive Git commands, or remote Supabase mutations without separate explicit authorization.

---

## 7. Testing and Verification Matrix

All verification results recorded during implementation **must** capture the exact command executed, exit code, pass/fail test count, and environment limitations (e.g., no Android device/emulator, Windows Developer Mode symlink restriction). **No CLI command whose syntax was unverified in this planning session may be treated as a binding acceptance criterion until its `--version`/`--help` output is verified in the execution environment.**

### A. Mandatory Local Verification Tests (Authorized Upon Plan 010 Revision 3 Approval)

| Layer / Package | Check / Command | CLI Verification Status | Scope Verified | Local / Remote |
|---|---|---|---|---|
| **PH-01A** Repo Safety | `git status --short --branch --untracked-files=all` & `git check-ignore -v ...` | **Verified** (`git 2.46.2.windows.1`) | Secrets/temp ignored; `.env.example` tracked; primary worktree classified | Local |
| **F1-02** Contracts | `python -m json.tool contracts\openapi.json` & `f1-02-core.json` | **Verified** (`Python 3.13.7`) | JSON validity; no accidental contract drift | Local |
| **PH-01B** Flutter | `dart format --output=none --set-exit-if-changed lib test`, `flutter analyze`, `flutter test` | **Unverified in sandbox** (timed out); verify `flutter --version` & `dart format --help` first | Theme, config (HTTPS default + dev-only HTTP opt-in if `D-03`), auth service, controller, login/register pages, live `GoRouter` transitions out of `/auth/loading`, `SakuvaApp` rebuild/dispose lifecycle, synthetic SDK init | Local synthetic |
| **PH-01C** Next.js | `npm --prefix frontend test`, `typecheck`, `lint`, `build` | **Verified** (`Node v24.20.0`, `npm 11.19.0`, scripts in `frontend/package.json`) | Smoke, config, SSR clients (narrow cookie guard), auth actions, route guards, `app-shell`/`auth-shell` boundaries, token-snapshot identity, concurrent & failed-request isolation, `cache: "no-store"`, TS/ESLint/Next 16 build | Local synthetic |
| **PH-01D** FastAPI | `$env:PYTHONPATH="backend"; python -m pytest backend\tests -q` | **Verified** (`Python 3.13.7`, `pytest 8.4.2`) | Settings validation, JWKS verification (`alg`/`kty`), PostgREST header/lifecycle isolation, `/api/v1/me` contract, `ErrorEnvelope` (`401`/`404`/`422`), `D-07` profile handling, production wiring | Local synthetic |
| **PH-01D** FastAPI Runtime | Local Uvicorn + unauthenticated `GET /api/v1/me` probe | **Verified** (`Python 3.13.7`, Uvicorn in `backend/requirements.txt`) | Startup config validation + HTTP `401` `ErrorEnvelope` | Local |

### B. Optional Verification Checks Requiring Additional Authorization

*(Deferring any check below does **not** block independent work in `PH-01A`–`PH-01E`; unrun checks must be explicitly recorded with their deferral status.)*

| Layer / Package | Check / Command | CLI Verification Status | Required Separate Authorization & Deferral Outcome | Local / Remote |
|---|---|---|---|---|
| **PH-01A** Secondary Worktree | `git -C "<secondary-worktree>" status --short` + read-only `openapi.json` diff | **Blocked in sandbox** (`Permission denied`) | `D-01` (owner manual run or unsandboxed read-only auth); if deferred/blocked, record `INSPECTION_BLOCKED` and never delete/prune | Local (external path) |
| **PH-01B** Flutter APK Build | `flutter build apk --debug` | **Unverified in sandbox** (timed out); verify `flutter build apk --help` first | Optional build check (no Android device/emulator available; Windows blocked by Developer Mode symlink policy) | Local |
| **PH-01D** Public JWKS Check | Read-only GET `https://zustwhsvmpxkqkzwmhva.supabase.co/auth/v1/.well-known/jwks.json` | Public HTTP endpoint | `D-06` **only** (read-only public JWKS HTTP GET; does **not** require `D-10`; no remote DB writes); if deferred, record `UNVERIFIED_LIVE_JWKS` without claiming live compatibility or expanding allowed algorithms | Remote read-only (public) |
| **PH-01D** Supabase Local DB | Local reset, pgTAP tests, public-schema lint | **Unverified in sandbox** (`EPERM mkdir C:\Users\A1404VA\.supabase`); verify `supabase --version` & `<subcommand> --help` first | `D-09` (separate local Docker/Supabase execution auth); if deferred, record local Supabase re-run as unexecuted | Local |
| **PH-01D** Supabase Remote Read-Only | Remote migration list on `zustwhsvmpxkqkzwmhva` | **Unverified in sandbox** (`EPERM`); verify `supabase migration list --help` first | `D-10` **only** (separate read-only remote migration-list auth; does **not** authorize JWKS inspection `D-06`; **remote writes strictly prohibited**); if deferred, record `REPORTED_UNVERIFIED` | Remote read-only |

---

## 8. Execution Order and Dependencies

### Official Sequential Execution Order

```text
[1. Explicit Plan Approval & Implementation Authorization: Plan 010 Revision 3]
[2. Relevant Owner Design Decisions for Selected Options (D-02, D-03, D-04, D-05, D-07, D-08, D-11)]
                                       │
                                       ▼
                     PH-01A: Repository Safety & Governance
                     (.gitignore hardening, primary-worktree classification,
                      .github/modernize/ & batch-report.yaml disposition;
                      optional D-01 -> else record INSPECTION_BLOCKED)
                                       │
                                       ▼
                     PH-01B: Flutter Authentication & Routing Stabilization
                     (/auth/loading redirect fix, GoRouter ownership/lifecycle,
                      minimal nav/logout, D-03 dev-only HTTP opt-in, tests)
                                       │
                                       ▼
                     PH-01C: Next.js Authentication & UI Stabilization
                     (brand HEX tokens, app-shell vs. auth-shell, fail-closed
                      layouts, narrow cookie guard, cache: no-store, tests;
                      separate dependency operational auth if D-04 selects install)
                                       │
                                       ▼
                     PH-01D: FastAPI & Cross-Stack Verification
                     (ErrorEnvelope 401/404/422, D-07 profiles design choice,
                      D-08 local host option, mandatory local pytest/Uvicorn;
                      separate migration operational auth if D-07 selects Option A;
                      conditional D-06 -> else UNVERIFIED_LIVE_JWKS;
                      optional D-09 local DB; optional D-10 remote list only)
                                       │
                                       ▼
                     PH-01E: Roadmap Reconciliation, Final Verification &
                     Baseline Checkpoint
                     (roadmap & Plans 004-010 reconciliation per D-11,
                      D-04/D-05/D-07 deviation logging, mandatory final checks;
                      optional D-12 -> else defer Git checkpoint cleanly)
```

### Four-Layer Authorization and Dependency Model

Plan 010 explicitly distinguishes four separate governance concepts so optional operational checks never block independent work and design choices never imply operational permission:

1. **Plan approval:** Explicit project-owner approval of **`Plan 010 Revision 3`**. Mandatory before any implementation begins. Not yet granted (`Status: PENDING_APPROVAL`).
2. **Implementation authorization:** Authorization to edit the bounded files in `PH-01A`–`PH-01E`. Granted **only** upon explicit approval of Plan 010 Revision 3; never inferred from planning, silence, or approval of another plan/revision.
3. **Owner design decisions (strictly design choices, never operational authorizations):** Only decisions that determine the chosen implementation option for an affected package are required before that package's conditional code path executes:
   - `D-02` (`PH-01A`), `D-03` (`PH-01B`), `D-04` and `D-05` (`PH-01C`), `D-07` and `D-08` (`PH-01D`), and `D-11` (`PH-01E`).
   - **`D-04` and `D-07` are strictly owner design decisions—not operational authorizations.** Selecting installation under `D-04` does **not** authorize running `npm install` / modifying `package.json`; selecting Option A under `D-07` does **not** authorize creating a database migration. Each consequential action requires its own separate explicit operational authorization below.
4. **Separate explicit operational authorizations (independent and non-blocking when deferred):**
   - `D-01` (secondary worktree unsandboxed read-only inspection) — may end as `INSPECTION_BLOCKED`; never delete or prune.
   - `D-06` (read-only public JWKS HTTP GET) — **conditional**; may be deferred as `UNVERIFIED_LIVE_JWKS` without blocking `PH-01D`'s local work, claiming live compatibility, or expanding `allowed_jwt_algorithms` by assumption. Independent of `D-10`.
   - `D-09` (local Docker/Supabase execution) — may be deferred without blocking mandatory local tests.
   - `D-10` (read-only remote migration-list inspection) — may be deferred as `REPORTED_UNVERIFIED`; independent of `D-06`; never permits remote writes.
   - `D-12` (Git staging/commits/branch checkpoint) — may be deferred so `PH-01E` completes documentation reconciliation and verification without performing any Git write.
   - **Separate explicit dependency operational authorization** *(distinct from design decision `D-04`)* — required **only** if `D-04` selects installing Tailwind CSS v4 / shadcn/ui in `frontend/`.
   - **Separate explicit migration operational authorization** *(distinct from design decision `D-07`)* — required **only** if `D-07` selects Option A instead of Recommended Option B.

**Sequencing rationale:**
1. `PH-01A` runs first to secure `.gitignore` and classify all primary-worktree files before any code edit.
2. Although `PH-01B` (`lib/`+`test/`), `PH-01C` (`frontend/`), and `PH-01D` (`backend/`) have technically independent codebases, official execution follows the strict sequential order **`PH-01A` → `PH-01B` → `PH-01C` → `PH-01D` → `PH-01E`** so every work package is independently verified, reviewed, and documented in audit order without expanding scope or changing acceptance criteria for parallelization.
3. `PH-01E` executes last so roadmap updates, plan reconciliation, deviation records, and any separately authorized Git checkpoint reflect verified post-stabilization evidence.

---

## 9. Explicit Approval Boundaries

Per `AGENTS.md` §16 and `plans/001-plan-approval-governance.md`, **plan approval, implementation authorization, owner design decisions, and operational authorization are four distinct gates**—satisfying one never substitutes for another:

1. **Plan Approval & Implementation Authorization (`Plan 010 Revision 3` — mandatory before any edit):**
   - Must explicitly name `Plan 010` and `Revision 3` (e.g., *"Approve Plan 010 Revision 3"*).
   - Authorizes **only** the bounded stabilization, mandatory local verification, and documentation edits in `PH-01A`–`PH-01E` matching the owner-selected design options.
   - Silence, partial feedback, or approval of another plan or revision (`Revision 0`/`Revision 1`/`Revision 2`) is **not** approval.
   - Plan approval **never** implies any operational authorization listed below.
2. **Owner Design Decisions (`D-02`, `D-03`, `D-04`, `D-05`, `D-07`, `D-08`, `D-11` — design choices only):**
   - These select design or documentation options only and **never** constitute automatic operational authorization.
   - In particular, `D-04` and `D-07` are **owner design decisions, not operational authorizations**: choosing Tailwind/shadcn installation under `D-04` still requires a separate explicit dependency operational authorization, and choosing Option A under `D-07` still requires a separate explicit migration operational authorization.
3. **Separate Explicit Operational Authorizations (independent and non-blocking when deferred):**
   - **Secondary worktree unsandboxed read-only inspection (`D-01`):** Optional; if ungranted or blocked, record `INSPECTION_BLOCKED`. **Worktree deletion or pruning remains strictly prohibited.**
   - **Separate explicit dependency operational authorization:** Required **only** if owner design decision `D-04` selects installing Tailwind CSS v4 / shadcn/ui in `frontend/`; never implied by approving `D-04`.
   - **Public JWKS read-only HTTP GET (`D-06`):** Authorizes **only** a read-only HTTP GET to `https://zustwhsvmpxkqkzwmhva.supabase.co/auth/v1/.well-known/jwks.json`. Does **not** require `D-10`, does **not** authorize remote migration inspection, and does **not** authorize remote database writes. If ungranted/deferred, record `UNVERIFIED_LIVE_JWKS`.
   - **Separate explicit migration operational authorization:** Required **only** if owner design decision `D-07` selects Option A; never implied by approving `D-07`. Remote migration push remains strictly prohibited under Plan 010.
   - **Local Docker/Supabase execution (`D-09`):** Optional; authorizes local Supabase reset/pgTAP/lint only after verifying installed `supabase` CLI `--help` syntax.
   - **Remote Supabase read-only migration-list inspection (`D-10`):** Authorizes **only** a read-only remote migration-list check on `zustwhsvmpxkqkzwmhva` (after verifying `supabase migration list --help`). Does **not** authorize JWKS inspection (`D-06`). **Remote database writes (`supabase db push`, remote reset, and remote SQL mutations) remain strictly prohibited under Plan 010.**
   - **Git staging, commits, and branch operations (`D-12`):** Required before running `git add`, `git commit`, branch creation/renaming, or merging. If deferred, no Git write occurs. **Git push remains strictly prohibited unless separately authorized.**

---

## 10. Definition of Done

Plan 010 is `COMPLETED` only when all of the following are evidenced:

1. Root `.gitignore` excludes `supabase/.temp/**`, `supabase/.branches/**`, non-example `.env` files, and Python caches, confirmed via `git check-ignore -v` and `git status --short --untracked-files=all`.
2. Every modified/untracked file in the primary worktree is classified; secondary worktree state (inspected or `INSPECTION_BLOCKED`) and `.github/modernize/` disposition are recorded without deleting or pruning the worktree.
3. Flutter `F1-06` exits `/auth/loading` reliably in real `GoRouter` widget tests, owns/updates/disposes `GoRouter` cleanly in `SakuvaApp` with `SessionController` as sole auth state owner, enforces HTTPS-by-default (with explicit dev-only HTTP opt-in and non-release guard for loopback hosts vs. Android Emulator alias `10.0.2.2` only if `D-03` approved), supports minimal login/register/logout navigation, and passes verified formatting, analysis, and test commands.
4. Next.js `F1-05` uses exact SAKUVA HEX tokens, separates `app-shell.tsx` (authenticated, with Logout) from `auth-shell.tsx` (unauthenticated, no Logout), fails closed cleanly in `(user)` and `admin` layouts, handles read-only Server Component cookie errors without suppressing unrelated errors, renders login errors, sends `cache: "no-store"`, and passes `npm test`, `typecheck`, `lint`, and `build`.
5. FastAPI `F1-04` returns contract-aligned `ErrorEnvelope` responses for `401`/`404`/`422`, reflects the owner-approved `D-07` `public.profiles` design choice without modifying `contracts/openapi.json`, passes `pytest` plus local Uvicorn `401` probe, and either (a) verifies the observed Supabase JWKS algorithm under `D-06`, or (b) records `UNVERIFIED_LIVE_JWKS` without claiming live compatibility or expanding allowlisted algorithms by assumption.
6. Mandatory local vs. optional authorized verification outcomes are recorded with exact commands, exit codes, test counts, and environment limitations; no unverified CLI syntax or unrun check is reported as passed.
7. `docs/DEVELOPMENT_ROADMAP.md` and Plans `004`–`010` are synchronized with verified evidence, independent Plan 008/009 approval-vs-authorization records, preserved revision histories, explicit documentation of any `D-04`/`D-05` architecture-doc divergence, and (if `D-07` Option B is selected) explicit documentation of the temporary `GET /api/v1/me` `404 PROFILE_NOT_FOUND` API contract deviation plus the queued `F2-01` OpenAPI/`PUT /api/v1/profile` upsert decisions.
8. If Git checkpointing (`D-12`) is authorized, scoped commit(s) are created without `git add .` and verified clean of secrets/temp files; if deferred, the working tree is documented as checkpoint-ready with zero Git writes performed.
9. No out-of-scope `PH-02` feature, OpenAPI contract mutation, remote database write, or worktree deletion/pruning occurred.

---

## 11. Known Unresolved Questions and Decisions Requiring User Approval

All items below are marked `REQUIRES_USER_DECISION`. No silent decision has been made. **Owner design decisions (`D-02`, `D-03`, `D-04`, `D-05`, `D-07`, `D-08`, `D-11`) are strictly design choices and never grant operational authority by themselves.** Optional operational authorizations (`D-01`, `D-06`, `D-09`, `D-10`, `D-12`, plus any separate dependency or migration operational authorization triggered by `D-04`/`D-07`) are independent gates and do not block unrelated work when deferred.

| Decision ID | Category | Area | Question / Options & Deferral / Operational Consequence | Status |
|---|---|---|---|---|
| **D-01** | Optional Operational Authorization | Secondary worktree (`PH-01A`) | Inspect `D:/Flutter/sakuva.worktrees/sakuva-minimal-f1-02-execution-plan-we-acknowled` (30-byte `openapi.json` diff; sandbox `git -C` blocked) manually or via separate unsandboxed read-only auth. **Outcome:** Recorded `INSPECTION_BLOCKED`; never modified, deleted, or pruned. | `DEFERRED (NOT_AUTHORIZED)` |
| **D-02** | Owner Design Decision | Local artifacts (`PH-01A`) | **Approved direction (`2026-11-23`):** Preserve current `.github/modernize/` and `batch-report.yaml` state untouched (do not delete, move, track, ignore, or modify); record classification and deferred handling. | `APPROVED` |
| **D-03** | Owner Design Decision | Flutter local URL (`PH-01B`) | **Approved direction (`2026-11-23`):** Keep Flutter `SupabaseConfig` strictly HTTPS-only; no HTTP development exception. | `APPROVED` |
| **D-04** | Owner Design Decision | Next.js styling (`PH-01C` / `PH-01E`) | **Approved direction (`2026-11-23`):** Defer Tailwind CSS v4 and shadcn/ui installation to `F2-01`. Recorded as temporary `ARCHITECTURE §1` deviation in Plan 010 and `docs/DEVELOPMENT_ROADMAP.md`. | `APPROVED` |
| **D-05** | Owner Design Decision | Frontend env var (`PH-01C` / `PH-01E`) | **Approved direction (`2026-11-23`):** Retain server-only `FASTAPI_BASE_URL` (no `NEXT_PUBLIC_API_BASE_URL`). Documented approved divergence from `ARCHITECTURE §10`. | `APPROVED` |
| **D-06** | Optional Operational Authorization *(Conditional)* | Public JWKS HTTP GET (`PH-01D`) | Read-only public HTTP GET to `https://zustwhsvmpxkqkzwmhva.supabase.co/auth/v1/.well-known/jwks.json`. **Outcome:** Recorded `UNVERIFIED_LIVE_JWKS`; no live compatibility claimed and no `allowed_jwt_algorithms` assumption changes made. | `DEFERRED (NOT_AUTHORIZED)` |
| **D-07** | Owner Design Decision | New-user `profiles` init (`PH-01D` / `PH-01E`) | **Approved direction (`2026-11-23`) — Option B:** Authenticated caller with no `public.profiles` row receives HTTP `404` `{"success": false, "message": "Profile not found", "error_code": "PROFILE_NOT_FOUND"}` from `GET /api/v1/me` (distinct from `401 UNAUTHORIZED` and generic `404 NOT_FOUND`); handled cleanly in `frontend/app/(user)/page.tsx` without treating as auth failure; no DB trigger/migration; `contracts/openapi.json` unchanged; temporary API contract deviation recorded and `GET /api/v1/me` OpenAPI sync + `PUT /api/v1/profile` upsert queued to `F2-01`. | `APPROVED (Option B)` |
| **D-08** | Owner Design Decision | FastAPI local host (`PH-01D`) | **Approved direction (`2026-11-23`):** Preserve existing FastAPI Supabase URL restriction (`AUTHORIZED_SUPABASE_HOST = "zustwhsvmpxkqkzwmhva.supabase.co"`); no loopback config; no JWT algorithm assumption changes. | `APPROVED` |
| **D-09** | Optional Operational Authorization | Local Supabase test run (`PH-01D`) | Local Docker/Supabase reset, pgTAP, and lint re-execution. **Outcome:** Not executed; prior Plan 006 evidence preserved without re-run. | `DEFERRED (NOT_AUTHORIZED)` |
| **D-10** | Optional Operational Authorization | Remote read-only migration list (`PH-01D`) | Read-only remote migration-list check on `zustwhsvmpxkqkzwmhva`. **Outcome:** Recorded `REPORTED_UNVERIFIED`; zero remote DB operations performed. | `DEFERRED (NOT_AUTHORIZED)` |
| **D-11** | Owner Design Decision | Plan 008 & 009 approval records (`PH-01E`) | **Approved direction (`2026-11-23`):** Reconciled Plans `005*`, `008`, and `009` strictly from actual repository evidence; explicitly recorded missing historical approval/operational authorizations as undocumented without fabricating approvals/dates/wording; preserved all prior revision histories. | `APPROVED` |
| **D-12** | Optional Operational Authorization | Baseline Git checkpoint (`PH-01E`) | Git staging/commits/branch checkpointing. **Outcome:** Deferred cleanly; zero Git staging, commit, push, or branch mutations performed. | `DEFERRED (NOT_AUTHORIZED)` |

*(Note: Open product decisions in `docs/DEVELOPMENT_ROADMAP.md` §5—under-18 consent process, behavior-rule thresholds, forecast data-quality mapping, minimum Android OS, release hosting—remain out of `PH-01` scope and are tracked as prerequisites for `PH-02`–`PH-06`.)*

---

## 12. Approval and Revision History

### Approval Record

- **Plan ID:** `010`
- **Revision:** `3`
- **Decision:** `APPROVED`
- **Status:** `COMPLETED` *(all mandatory `PH-01A`–`PH-01E` acceptance criteria verified on `2026-11-23`)*
- **Approver:** Project owner
- **Initial Implementation Approval Recorded:** `2026-11-23 19:31:36 +07:00`
- **Initial Evidence:** “Saya menyetujui Plan 010 Revision 3 — PH-01 Stabilization, Verification & Baseline Checkpoint.” / “Persetujuan ini memberikan implementation authorization untuk cakupan Plan 010 Revision 3, tetapi tidak memberikan operational authorization tambahan.”
- **Final Stabilization & Closeout Authorization Recorded:** `2026-11-23`
- **Closeout Authorization Evidence:** “Execution Authorization — Plan 010 Revision 3: PH-01 Final Stabilization & Closeout” — `Project Owner Decision: APPROVED`, approving `D-02`, `D-03`, `D-04`, `D-05`, `D-07` (Option B), `D-08`, and `D-11`; deferring `D-12`; granting separate explicit operational authorization **only** for `npm ci` inside `frontend/` using the existing `frontend/package-lock.json`; keeping `D-01`, `D-06`, `D-09`, `D-10`, and `D-12` unauthorized/deferred.
- **Implementation authorization:** Granted for Revision 3 (full approved `PH-01A`–`PH-01E` scope)
- **Operational authorization:** Scoped exclusively to `npm ci` inside `frontend/` using existing `frontend/package-lock.json` (`0` manifest/lockfile changes)

### Revision History

| Revision | Date | Status | Summary |
|---:|---|---|---|
| 0 | 2026-11-23 | `PENDING_APPROVAL` | Initial Plan 010 drafted from the 2026-11-23 baseline audit covering PH-01A through PH-01E, security boundaries, verification matrix, conflicts, and 12 explicit `REQUIRES_USER_DECISION` gates. No implementation or project-state modification performed. |
| 1 | 2026-11-23 | `PENDING_APPROVAL` | Technical-review revision: allowed primary-worktree classification to proceed with `INSPECTION_BLOCKED` when secondary worktree is blocked (`PH-01A`); distinguished loopback hosts from Android Emulator alias `10.0.2.2`, required explicit dev-only HTTP opt-in, and clarified `GoRouter` ownership/update/disposal (`PH-01B`); defined `app-shell.tsx` vs. `auth-shell.tsx`, restricted logout to authenticated areas, and narrowed Server Component cookie error handling (`PH-01C`); verified `PUT /api/v1/profile` exists in `contracts/openapi.json` (while flagging missing upsert/`404` semantics), kept Option B recommended for `D-07`, and recorded sandbox inability to verify Supabase/Dart/Flutter CLI help (`PH-01D`); separated Plan 008/009 document vs. implementation/dependency authorizations and documented `D-04`/`D-05` architecture-doc deviations (`PH-01E`); split mandatory local vs. optional authorized verification checks with CLI verification status. |
| 2 | 2026-11-23 | `PENDING_APPROVAL` | Final technical and governance correction: replaced all-D-prerequisite diagram in Section 8 with official sequential execution order (`PH-01A` → `PH-01B` → `PH-01C` → `PH-01D` → `PH-01E`) and explicit four-layer model distinguishing plan approval, implementation authorization, relevant owner design decisions, and non-blocking optional operational authorizations (`D-01`, `D-06`, `D-09`, `D-10`, `D-12`); resolved `D-06`/`D-10` conflation so `D-06` covers public JWKS HTTP GET only and `D-10` covers remote read-only migration-list inspection only (neither requires the other; neither permits remote DB writes); made `D-06` explicitly conditional in `PH-01D` with `UNVERIFIED_LIVE_JWKS` deferral rules; updated Section 7A heading to `Authorized Upon Plan 010 Revision 2 Approval`; audited full consistency across `D-01`–`D-12` and Sections 1–12. |
| 3 | 2026-11-23 | `PENDING_APPROVAL` | Final consistency revision: aligned Section 6 item 8 to distinguish actual loopback hosts (`localhost`, `127.0.0.1`, `::1`) from Android Emulator host alias `10.0.2.2` with explicit dev-only opt-in, non-release enforcement, and `D-03`, while keeping FastAPI local endpoints independently governed by `D-08` and production strictly HTTPS; documented `D-07` Option B (`GET /api/v1/me` returning `404 PROFILE_NOT_FOUND`) as a temporary API contract deviation requiring explicit `PH-01E` recording and queueing `GET /me` OpenAPI sync + `PUT /api/v1/profile` initial-creation/upsert semantics into `F2-01` decisions without modifying `contracts/openapi.json`; harmonized Sections 8, 9, and 11 so `D-04` and `D-07` are strictly categorized as `Owner Design Decision`s (never operational authorizations), requiring separate explicit dependency/migration operational authorizations if those options are chosen. |
| 3 execution | 2026-11-23 | `APPROVED` → `IN_PROGRESS` → `BLOCKED` | Owner explicitly approved Plan 010 Revision 3 (implementation authorization only; zero additional operational authorization). Completed unconditional `PH-01A`–`PH-01D` and partial `PH-01E` stabilization/verification. Paused at `BLOCKED` pending `frontend/` `npm ci` authorization (missing `frontend/node_modules/`) and owner decisions `D-02`, `D-03`, `D-04`, `D-05`, `D-07`, `D-08`, `D-11` (plus any desired optional `D-01`, `D-06`, `D-09`, `D-10`, `D-12`). |
| 3 closeout | 2026-11-23 | `BLOCKED` → `IN_PROGRESS` → `COMPLETED` | Owner issued Final Stabilization & Closeout Execution Authorization approving `D-02`, `D-03`, `D-04`, `D-05`, `D-07` (Option B), `D-08`, and `D-11`, deferring `D-12`, and granting operational authorization exclusively for `npm ci` in `frontend/`. Implemented `D-07` Option B (`404 PROFILE_NOT_FOUND`), restored `frontend/node_modules` via `npm ci` (`365` packages, unchanged SHA-256 lockfile hashes), passed all mandatory frontend (`24/24` tests, `typecheck`, `lint`, `next build`), backend (`17/17` pytest + Uvicorn `401`/`404` probe), Flutter (`33/33` tests + `flutter analyze` + `dart format`), contract JSON, and `.gitignore` checks, reconciled Plans `005*`/`008`/`009`/`010` and `docs/DEVELOPMENT_ROADMAP.md`, and closed `F1-05`, `PH-01`, and Plan 010 as `COMPLETED`. Zero Git writes performed. |

---

## 13. Execution Progress, File Classification, and Verification Log (2026-11-23)

### A. Primary-Worktree File Classification Table (`PH-01A` / Final Closeout)

| Category | Exact Paths (Modified Tracked + Untracked) | Disposition |
|---|---|---|
| **Governance & Plans** | `.gitignore` (modified), `AGENTS.md`, `.github/copilot-instructions.md`, `plans/001`–`010` (`11` files), `docs/DEVELOPMENT_ROADMAP.md` (modified) | Reconciled; ready for future separately authorized Git checkpoint (`D-12` deferred) |
| **`F1-03` Supabase** | `supabase/config.toml`, `supabase/migrations/202611190001`–`0006`, `supabase/seed.sql`, `supabase/tests/database_foundation_test.sql`, `supabase/tests/database_foundation_behavior_test.sql` | Unmodified during Plan 010; `supabase/.temp/` and `supabase/.branches/` ignored by root `.gitignore` |
| **`F1-04` FastAPI** | `backend/.env.example`, `backend/requirements.txt`, `backend/app/**`, `backend/tests/**` | Stabilized (`ErrorEnvelope` + `D-07` Option B `404 PROFILE_NOT_FOUND` + `D-08` host lock); verified `17/17` pytest + Uvicorn `401`/`404` probe |
| **`F1-05` Next.js** | `frontend/.env.example`, `frontend/.gitignore`, `frontend/eslint.config.mjs`, `frontend/next-env.d.ts`, `frontend/next.config.ts`, `frontend/package-lock.json`, `frontend/package.json`, `frontend/proxy.ts`, `frontend/tsconfig.json`, `frontend/app/**`, `frontend/components/app-shell.tsx`, `frontend/components/auth-shell.tsx`, `frontend/lib/**`, `frontend/tests/**` | Stabilized & restored via `npm ci` (`365` packages, unchanged lockfile hashes); verified `24/24` tests, `typecheck`, `lint`, `next build` |
| **`F1-06` Flutter** | `pubspec.yaml`, `pubspec.lock`, `lib/main.dart`, `lib/app/**`, `lib/core/**`, `lib/features/auth/**`, `test/**`, generated Linux/macOS/Windows plugin registrants | Stabilized (`PH-01B`, `D-03` strictly HTTPS-only); verified `dart format` clean, `flutter analyze` `0` issues, `flutter test` `33/33` passed |
| **Preserved Local Artifacts (`D-02`)** | `batch-report.yaml` (untracked, preserved untouched), `.github/modernize/java-upgrade/` (self-ignored via `**/*`, preserved untouched) | Approved disposition `D-02`: preserved untouched with deferred handling |
| **Secondary Worktree (`D-01`)** | `D:/Flutter/sakuva.worktrees/sakuva-minimal-f1-02-execution-plan-we-acknowled` | **`INSPECTION_BLOCKED`** (`D-01` not authorized; never inspected unsandboxed, modified, deleted, or pruned) |

### B. Exact Files Modified / Created During Plan 010 Revision 3 Execution

- **`PH-01A`:** `.gitignore` (modified)
- **`PH-01B`:** `lib/app/router.dart`, `lib/app/app.dart`, `lib/features/auth/login_page.dart`, `lib/features/auth/register_page.dart`, `test/app/router_test.dart`, `test/features/auth/login_page_test.dart`, `test/features/auth/register_page_test.dart` (all modified; `lib/core/config/supabase_config.dart` kept strictly HTTPS-only per `D-03`)
- **`PH-01C`:** `frontend/app/globals.css`, `frontend/lib/supabase/server.ts`, `frontend/lib/api/client.ts`, `frontend/app/(user)/layout.tsx`, `frontend/app/(user)/page.tsx`, `frontend/app/admin/layout.tsx`, `frontend/app/login/page.tsx`, `frontend/tests/smoke.test.mjs`, `frontend/tests/supabase-clients.test.mjs`, `frontend/tests/fastapi-client.test.mjs` (modified); `frontend/components/app-shell.tsx`, `frontend/components/auth-shell.tsx`, `frontend/lib/supabase/cookie-store.ts`, `frontend/tests/cookie-store.test.mjs` (created). `frontend/package.json`, `frontend/package-lock.json`, and `frontend/.env.example` kept untouched per `D-04`/`D-05`.
- **`PH-01D` & `PH-01E-01` (`D-07` Option B):** `backend/app/main.py`, `backend/app/repositories/profiles.py`, `backend/tests/integration/test_me.py`, `frontend/lib/api/client.ts`, `frontend/lib/api/server.ts`, `frontend/app/(user)/page.tsx`, `frontend/tests/fastapi-client.test.mjs` (modified; `backend/app/core/config.py`, `backend/app/core/auth.py`, `contracts/openapi.json`, and `supabase/migrations/` preserved untouched per `D-06`–`D-10`).
- **`PH-01E-02` (Dependency Restoration):** `Set-Location frontend; npm ci` (`npm 11.19.0`, `365` packages restored into ignored `frontend/node_modules/`). Pre- and post-execution SHA-256 hashes matched identically:
  - `frontend/package.json`: `CB4F7D7F2060FCFF14F1DAD8ED11E29F32CD8C99EDE1A1D9C93907EB2B280C50`
  - `frontend/package-lock.json`: `A31CBF4F1E6330ECB3A8FFEDC14CE316F33BF3DBBBF0C6D2AC4C0BCBF2158356`
- **`PH-01E-05` (Documentation Reconciliation):** `docs/DEVELOPMENT_ROADMAP.md`, `plans/004-f1-02-core-data-contract.md`, `plans/005-f1-03-database-foundation.md`, `plans/005-f1-03-database-foundation-revision-3.md`, `plans/007-f1-04-fastapi-vertical-slice.md`, `plans/008-f1-05-nextjs-web-foundation.md`, `plans/009-f1-06-flutter-foundation.md`, `plans/010-ph01-stabilization-verification-checkpoint.md` (modified; `batch-report.yaml`, `.github/modernize/`, `contracts/`, and authoritative `docs/` preserved untouched; zero Git writes performed per `D-12`).

### C. Final Executed Verification Matrix (2026-11-23)

| Package | Command | Exit Code | Result / Notes |
|---|---|---:|---|
| **PH-01A** | `git check-ignore -v supabase/.temp/start-secrets/supabase_edge_runtime_sakuva/env/docker.env` | `0` | Matched `.gitignore:51:supabase/.temp/` |
| **PH-01A** | `git check-ignore -v supabase/.branches/_current_branch` | `0` | Matched `.gitignore:52:supabase/.branches/` |
| **PH-01A** | `git check-ignore -v backend/.env` | `0` | Matched `.gitignore:55:.env` |
| **PH-01A** | `git check-ignore -v backend/.env.example` & `frontend/.env.example` | `0` | Negated by `.gitignore:58:!**/.env.example` (remains trackable) |
| **PH-01E-02** | `Set-Location frontend; npm ci` | `0` | `added 365 packages in 1m` (`npm 11.19.0`); `frontend/node_modules` present (`True`); `package.json` & `package-lock.json` SHA-256 unchanged |
| **PH-01E-03** | `Set-Location frontend; npm test` | `0` | `24/24` tests passed in `786.878ms` (all 7 test files including `supabase-clients.test.mjs` and `404 PROFILE_NOT_FOUND`) |
| **PH-01E-03** | `Set-Location frontend; npm run typecheck` | `0` | `tsc --noEmit` passed with 0 errors |
| **PH-01E-03** | `Set-Location frontend; npm run lint` | `0` | `eslint .` passed with 0 errors |
| **PH-01E-03** | `Set-Location frontend; npm run build` | `0` | `next build` (Next.js `16.4.6` Turbopack) compiled in `3.3s`; TypeScript `2.2s`; static pages `3/3` in `844ms`; dynamic `ƒ /`, `ƒ /admin`, `ƒ /login`, `ƒ Proxy`, static `○ /_not-found` |
| **PH-01E-04** | `D:\Flutter\flutter\bin\cache\dart-sdk\bin\dart.exe --suppress-analytics format --output=none --set-exit-if-changed lib test` | `0` | `Formatted 21 files (0 changed) in 0.06 seconds.` |
| **PH-01E-04** | `flutter analyze` | `0` | `No issues found! (ran in 6.0s)` |
| **PH-01E-04** | `flutter test` | `0` | `33/33` tests passed (including live `GoRouter` widget transitions & synthetic SDK init) |
| **PH-01E-04** | `python -m json.tool contracts\openapi.json > $null` & `contracts\fixtures\f1-02-core.json > $null` | `0` | Valid JSON; `git diff -- contracts/` empty (unmodified) |
| **PH-01E-04** | `$env:PYTHONPATH="backend"; python -m pytest backend\tests -q` | `0` | `17 passed in 1.09s` (including `401 UNAUTHORIZED`, `404 PROFILE_NOT_FOUND`, `404 NOT_FOUND`, `422 VALIDATION_ERROR`) |
| **PH-01E-04** | Post-edit local Uvicorn (`127.0.0.1:8012`) runtime probe | `0` | `/api/v1/me` → `401 {"success":false,"message":"Unauthorized","error_code":"UNAUTHORIZED"}`; `/api/v1/nonexistent-resource` → `404 {"success":false,"message":"Resource not found","error_code":"NOT_FOUND"}` |
| **PH-01E-04** | `git diff --cached --name-only` & `git diff --check` | `0` | `0` staged files; `git diff --check` exit `0`; `batch-report.yaml` & `.github/modernize/` untouched |
| **Deferred** | `D-01` secondary worktree, `D-06` live JWKS, `D-09` local Supabase reset/pgTAP, `D-10` remote migration list, `D-12` Git checkpoint, `flutter build apk --debug`, Android hardware, Windows Flutter run | Not run | Explicitly deferred per owner authorization (`INSPECTION_BLOCKED`, `UNVERIFIED_LIVE_JWKS`, `REPORTED_UNVERIFIED`) or local environment limits |

### D. Documented Temporary Deviations & `F2-01` Handoff Backlog

1. **`D-04` (`ARCHITECTURE §1` temporary deviation):** Tailwind CSS v4 + shadcn/ui deferred to `F2-01`; `frontend/` currently uses semantic CSS tokens in `frontend/app/globals.css`.
2. **`D-05` (`ARCHITECTURE §10` approved divergence):** `frontend/` retains server-only `FASTAPI_BASE_URL` instead of `NEXT_PUBLIC_API_BASE_URL` to keep backend origin server-side; flag `ARCHITECTURE §10` for future owner-approved documentation alignment.
3. **`D-07` Option B (temporary API contract deviation vs. `contracts/openapi.json`):** `GET /api/v1/me` returns HTTP `404` `PROFILE_NOT_FOUND` when no `public.profiles` row exists yet, while `contracts/openapi.json` currently declares only `200`/`401` on `GET /me` and does not specify upsert semantics on `PUT /api/v1/profile`. `contracts/openapi.json` was not modified in Plan 010. Queued to `F2-01`:
   - OpenAPI `GET /api/v1/me` response synchronization (`404 PROFILE_NOT_FOUND` vs. profile bootstrap contract).
   - `PUT /api/v1/profile` initial-creation/upsert semantics and schema verification.
   - Tailwind CSS v4 + shadcn/ui installation (with separate dependency operational authorization).
