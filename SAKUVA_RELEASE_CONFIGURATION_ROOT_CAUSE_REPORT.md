# SAKUVA — Release APK Configuration Root-Cause Investigation Report

**Date:** 2026-12-08 (`Asia/Jakarta`, UTC+07:00)  
**Repository:** `D:\Flutter\sakuva`  
**Branch / HEAD:** `feature/f1-03-database-foundation` / `fe0f9e3ab5051986ee71d3f006bbc4788874e9be` (`STAGED = 0`)  
**Reported Diagnostic Error:** `SUPABASE_HTTPS_REQUIRED` (`"Konfigurasi aplikasi tidak tersedia atau tidak valid."`)  
**Root-Cause Classification:** **`MULTIPLE_CONFIGURATION_FAILURES`** *(Immediate runtime trigger: `HTTP_ENDPOINT_NOT_ALLOWED` inside a mismatched/stale `DEBUGGABLE` APK installed on the device, compounded by `STALE_APK` on local `app-release.apk`, absence of any automated release build script, and an unavailable production HTTPS FastAPI endpoint.)*  
**Resolution Status:** **`UNRESOLVED / BLOCKED`** *(A legitimate production release APK has NOT been built or started against production HTTPS endpoints.)*

---

## 1. Exact Root Cause

Forensic inspection of Flutter's validation code, local APK build artifacts, Dart kernel build caches, and the package currently installed on the USB-connected `Infinix X6833B` (`1027525362008986`) established **two distinct, compounding causes**:

### 1.1 Immediate Trigger of `SUPABASE_HTTPS_REQUIRED` on the Device (`HTTP_ENDPOINT_NOT_ALLOWED` + Wrong/Stale APK Variant)
1. **The APK currently installed on `Infinix X6833B` is NOT `app-release.apk` — it is `app-debug.apk`:**
   - `adb -s 1027525362008986 shell dumpsys package com.example.sakuva` confirmed:
     - `lastUpdateTime = 2026-12-08 11:44:50`
     - `flags = [ DEBUGGABLE HAS_CODE ALLOW_CLEAR_USER_DATA ALLOW_BACKUP ]`
   - SHA-256 comparison between the installed device package and local build outputs proved an exact byte-for-byte match with `app-debug.apk` (built `2026-12-08 10:36:58 +07:00` during the earlier headless emulator check):
     - Installed device APK SHA-256: `29927c5c5bc69e121885b5dc9cbe94fbc027f8cde32d7ba60077aed00b1d287a`
     - Local `build/app/outputs/flutter-apk/app-debug.apk`: `29927c5c5bc69e121885b5dc9cbe94fbc027f8cde32d7ba60077aed00b1d287a` (**`MATCH`**)
     - Local `build/app/outputs/flutter-apk/app-release.apk`: `1bf6c64ec6be493c1c32fbabf4c05ad8129bbfb576596caf96edb6e0b36c607b` (**`MISMATCH`**)
2. **Why that installed APK throws `SUPABASE_HTTPS_REQUIRED`:**
   - Inspection of its compiled build cache (`.dart_tool/flutter_build/41b2296415efa063c9da0093aabe4658/app.dill`, `2026-12-08 10:36:49`) confirmed it was compiled with synthetic HTTP emulator defines (`http://10.0.2.2:54321`, `http://10.0.2.2:8000`, non-empty synthetic key) **without** `ALLOW_LOCAL_LOOPBACK_HTTP=true` and `SAKUVA_ENV=development` (and `10.0.2.2` is also excluded from `approvedLocalLoopbackHosts`).
   - In [supabase_config.dart](file:///d:/Flutter/sakuva/lib/core/config/supabase_config.dart#L43-L96), because both `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` are non-empty (skipping `SUPABASE_DEFINE_MISSING` at line 46), `allowLocalLoopbackHttp` defaults to `false` (skipping `SUPABASE_RELEASE_LOOPBACK_FORBIDDEN` at line 62), and the URL is a syntactically valid `http://` URI (skipping `SUPABASE_URL_INVALID` at line 73), execution falls directly into lines 81–93 and throws **`SUPABASE_HTTPS_REQUIRED`**.
   - [main.dart](file:///d:/Flutter/sakuva/lib/main.dart#L43-L44) catches `MissingSupabaseConfiguration` and renders `SakuvaBootstrapErrorApp`, whose fixed helper text at [main.dart](file:///d:/Flutter/sakuva/lib/main.dart#L82) states `"...dan menggunakan HTTPS pada build release."` — making a debug-APK HTTP rejection appear to be a release-APK error.
   - *(Note: The exact same `SUPABASE_HTTPS_REQUIRED` error also occurs in any true `--release` build if an operator passes a non-empty `http://...` `SUPABASE_URL` together with a non-empty `SUPABASE_PUBLISHABLE_KEY` while leaving `ALLOW_LOCAL_LOOPBACK_HTTP` unset/false. By contrast, running `flutter build apk --release` with **no** `--dart-define`s produces **`SUPABASE_DEFINE_MISSING`**, not `SUPABASE_HTTPS_REQUIRED`.)*

### 1.2 Why the Existing `app-release.apk` on Disk Cannot Be Used Either (`STALE_APK` + Synthetic Placeholders + External Blockers)
- Local `build/app/outputs/flutter-apk/app-release.apk` (`2026-12-08 04:40:13 +07:00`, SHA-256 `1bf6c64ec6be493c1c32fbabf4c05ad8129bbfb576596caf96edb6e0b36c607b`) was compiled with an HTTPS `SUPABASE_URL` (so it does **not** throw `SUPABASE_HTTPS_REQUIRED`), **but**:
  1. It is **stale** (built prior to Wave 1 UI Polish and Visual Acceptance Flutter changes).
  2. It contains **synthetic non-production placeholders** for `SUPABASE_PUBLISHABLE_KEY` and `API_BASE_URL` (built strictly for compile verification during Final Stabilization).
  3. There is **no deployed production HTTPS FastAPI endpoint** (`API_BASE_URL`) available yet.
  4. [android/app/build.gradle.kts](file:///d:/Flutter/sakuva/android/app/build.gradle.kts#L19-L37) still uses placeholder `applicationId = "com.example.sakuva"` and `signingConfig = signingConfigs.getByName("debug")` for `release`.

---

## 2. Relevant Source Files and Line Numbers

| File | Line(s) | Role in Configuration Loading / Failure |
|---|---|---|
| [lib/main.dart](file:///d:/Flutter/sakuva/lib/main.dart#L18-L25) | `18–25` | Calls `SupabaseConfig.fromDartDefines()` (line 19) **before** `ApiConfig.fromDartDefines()` (line 20) and `Supabase.initialize(...)` (lines 22–25). Failure on line 19 short-circuits API config validation. |
| [lib/main.dart](file:///d:/Flutter/sakuva/lib/main.dart#L43-L51) | `43–51` | Catches `MissingSupabaseConfiguration` / `MissingApiConfiguration` and mounts `SakuvaBootstrapErrorApp(diagnosticCode: error.code)`. |
| [lib/main.dart](file:///d:/Flutter/sakuva/lib/main.dart#L71-L84) | `71–84` | Displays `"Konfigurasi aplikasi tidak tersedia atau tidak valid."`, `"Kode diagnostik: $diagnosticCode"`, and the compile-time `--dart-define` hint. |
| [lib/core/config/supabase_config.dart](file:///d:/Flutter/sakuva/lib/core/config/supabase_config.dart#L25-L34) | `25–34` | Defines `approvedLocalLoopbackHosts = {'127.0.0.1', 'localhost', '::1'}` (excludes `10.0.2.2` and LAN IPs) and `_overrideEnvironments = {'development', 'test'}`. |
| [lib/core/config/supabase_config.dart](file:///d:/Flutter/sakuva/lib/core/config/supabase_config.dart#L43-L47) | `43–47` | Rejects empty `SUPABASE_URL` or `SUPABASE_PUBLISHABLE_KEY` with **`SUPABASE_DEFINE_MISSING`**. |
| [lib/core/config/supabase_config.dart](file:///d:/Flutter/sakuva/lib/core/config/supabase_config.dart#L52-L64) | `52–64` | Enforces compile-time `effectiveReleaseBuild = kReleaseMode \|\| !kDebugMode`; rejects `ALLOW_LOCAL_LOOPBACK_HTTP=true` in release or non-dev/test envs with **`SUPABASE_RELEASE_LOOPBACK_FORBIDDEN`**. |
| [lib/core/config/supabase_config.dart](file:///d:/Flutter/sakuva/lib/core/config/supabase_config.dart#L66-L74) | `66–74` | Rejects malformed URLs (missing scheme/host, userInfo, query, fragment) with **`SUPABASE_URL_INVALID`**. |
| [lib/core/config/supabase_config.dart](file:///d:/Flutter/sakuva/lib/core/config/supabase_config.dart#L76-L96) | `76–96` | Accepts `https` (lines 77–79); rejects `http` (unless debug + explicit loopback override + approved loopback host) at **line 93** and any other non-HTTPS scheme at **line 96** with **`SUPABASE_HTTPS_REQUIRED`**. |
| [lib/core/config/supabase_config.dart](file:///d:/Flutter/sakuva/lib/core/config/supabase_config.dart#L99-L115) | `99–115` | `SupabaseConfig.fromDartDefines()` reads `SAKUVA_ENV`, `ALLOW_LOCAL_LOOPBACK_HTTP`, `SUPABASE_URL`, and `SUPABASE_PUBLISHABLE_KEY` via `const String.fromEnvironment` / `const bool.fromEnvironment`. |
| [lib/core/config/api_config.dart](file:///d:/Flutter/sakuva/lib/core/config/api_config.dart#L36-L107) | `36–107` | Mirrors identical compile-time validation for `API_BASE_URL` (`API_DEFINE_MISSING`, `API_RELEASE_LOOPBACK_FORBIDDEN`, `API_URL_INVALID`, `API_HTTPS_REQUIRED`). |
| [pubspec.yaml](file:///d:/Flutter/sakuva/pubspec.yaml#L30-L39) | `30–39` | Lists only `flutter`, `cupertino_icons`, `supabase_flutter`, `go_router`, and `http` — **no `flutter_dotenv` or `.env` asset bundle**. |
| [android/app/build.gradle.kts](file:///d:/Flutter/sakuva/android/app/build.gradle.kts#L17-L38) | `17–38` | Defines `applicationId = "com.example.sakuva"` and `release { signingConfig = signingConfigs.getByName("debug") }`; injects **zero** default Dart defines or `.env` reads. |
| [android/app/src/main/AndroidManifest.xml](file:///d:/Flutter/sakuva/android/app/src/main/AndroidManifest.xml#L2-L5) | `2–5` | Declares `<uses-permission android:name="android.permission.INTERNET"/>` and `android:label="SAKUVA"` (no cleartext override in release). |
| [render.yaml](file:///d:/Flutter/sakuva/render.yaml#L1-L27) | `1–27` | Blueprint for `sakuva-api` FastAPI Docker web service (`autoDeploy: false`, all secret/URL env vars `sync: false`). |
| [supabase/config.toml](file:///d:/Flutter/sakuva/supabase/config.toml#L5) | `5` | Configures local Supabase API port as `55421` (not default `54321`). |

---

## 3. Configuration-Loading Mechanism

Flutter in this repository uses **compile-time Dart environment declarations exclusively** (`const String.fromEnvironment(...)` and `const bool.fromEnvironment(...)`):

- `SUPABASE_URL` — `const String.fromEnvironment('SUPABASE_URL')` ([supabase_config.dart](file:///d:/Flutter/sakuva/lib/core/config/supabase_config.dart#L109))
- `SUPABASE_PUBLISHABLE_KEY` — `const String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY')` ([supabase_config.dart](file:///d:/Flutter/sakuva/lib/core/config/supabase_config.dart#L110))
- `API_BASE_URL` — `const String.fromEnvironment('API_BASE_URL')` ([api_config.dart](file:///d:/Flutter/sakuva/lib/core/config/api_config.dart#L102))
- `SAKUVA_ENV` — `const String.fromEnvironment('SAKUVA_ENV', defaultValue: 'production')` ([supabase_config.dart](file:///d:/Flutter/sakuva/lib/core/config/supabase_config.dart#L100), [api_config.dart](file:///d:/Flutter/sakuva/lib/core/config/api_config.dart#L93))
- `ALLOW_LOCAL_LOOPBACK_HTTP` — `const bool.fromEnvironment('ALLOW_LOCAL_LOOPBACK_HTTP', defaultValue: false)` ([supabase_config.dart](file:///d:/Flutter/sakuva/lib/core/config/supabase_config.dart#L104), [api_config.dart](file:///d:/Flutter/sakuva/lib/core/config/api_config.dart#L97))

Values **must** be supplied at `flutter build` / `flutter run` invocation time via `--dart-define=KEY=VALUE` or `--dart-define-from-file=<json_or_env_file>`. They are baked into the Dart kernel / AOT snapshot (`libapp.so`) at build time and cannot be supplied via OS environment variables or runtime `.env` files.

---

## 4. Does `.env` Versus `.env.local` Actually Matter in This Repository?

**No — `.env` versus `.env.local` has ZERO automatic effect on Flutter builds in this repository.**

1. **No `.env` loader exists in Flutter:** [pubspec.yaml](file:///d:/Flutter/sakuva/pubspec.yaml) contains no `flutter_dotenv` package and no `.env` asset entry; [android/build.gradle.kts](file:///d:/Flutter/sakuva/android/build.gradle.kts), [android/app/build.gradle.kts](file:///d:/Flutter/sakuva/android/app/build.gradle.kts), [android/gradle.properties](file:///d:/Flutter/sakuva/android/gradle.properties), and [android/settings.gradle.kts](file:///d:/Flutter/sakuva/android/settings.gradle.kts) never read `.env` or `.env.local`.
2. **Only two `.env*` files exist in the repository (metadata verified without reading contents):**
   - `D:\Flutter\sakuva\frontend\.env.local` (`192` bytes, `2026-11-25`) — used by Next.js Web only.
   - `D:\Flutter\sakuva\backend\.env.example` (`335` bytes, `2026-11-19`) — backend documentation template only.
   - There is **no** root `.env`, **no** `frontend/.env`, and **no** `backend/.env`.
3. **Key-name incompatibility even if passed manually:** Next.js web configuration uses `NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY`, and `FASTAPI_BASE_URL` (documented in [LOCAL_DEMO_RUNBOOK.md](file:///d:/Flutter/sakuva/docs/demo/LOCAL_DEMO_RUNBOOK.md#L92)), whereas Flutter strictly reads `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, and `API_BASE_URL`. Renaming `frontend/.env.local` to `.env` would **not** resolve the Flutter error.

---

## 5. Are All Three Compile-Time Definitions Passed Correctly?

**No.** Audit of the repository build pipeline and artifacts shows:

- **No release build scripts or CI workflows exist:** There is no `scripts/` directory, no PowerShell/Bash Flutter build script, no `.github/workflows/` directory, and no `.vscode/` launch configuration in the repository. Every Flutter build currently depends on manually supplied CLI flags.
- **OS environment variables:** Process, User, and Machine environment scopes contain none of `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, `API_BASE_URL`, `SAKUVA_ENV`, or `ALLOW_LOCAL_LOOPBACK_HTTP` (and Flutter ignores OS env vars for `String.fromEnvironment` anyway).
- **Per-artifact status:**
  - **Device-installed APK (`Infinix X6833B`, installed `2026-12-08 11:44:50`, `DEBUGGABLE`):** Matches local `app-debug.apk` (`10:36:58`). Passed HTTP emulator URLs (`http://10.0.2.2:54321` & `http://10.0.2.2:8000`) + synthetic key without `ALLOW_LOCAL_LOOPBACK_HTTP=true` / `SAKUVA_ENV=development` → **triggers `SUPABASE_HTTPS_REQUIRED`**.
  - **Local `app-release.apk` (`2026-12-08 04:40:13`):** Passed an HTTPS `SUPABASE_URL`, but used synthetic placeholders for `SUPABASE_PUBLISHABLE_KEY` and `API_BASE_URL` → passes startup validation only superficially, is **stale** (pre-Wave 1 / pre-Visual Acceptance), and cannot authenticate or reach a live backend.
  - **Older `2026-12-04 18:25` release build cache (`.dart_tool/flutter_build/0aee9426...`):** Contained neither HTTPS nor HTTP Supabase URL defines → built without required defines (would trigger `SUPABASE_DEFINE_MISSING`).

---

## 6. Safe Validation Results (Zero Values Disclosed)

All checks below ran strictly on metadata, SHA-256 hashes, and boolean scheme predicates — **zero `.env*` files were read, printed, parsed, copied, or hashed**, and **zero URLs, keys, or credentials were exposed**:

| Check Target | Timestamp | Size / Metadata | Safe Scheme & Config Verdict |
|---|---|---|---|
| Installed APK on `Infinix X6833B` (`com.example.sakuva`) | `2026-12-08 11:44:50` | `flags=[DEBUGGABLE ...]`, SHA-256 `29927c5c...0b1d287a` | **Exact match to local `app-debug.apk`** (`MATCHES_LOCAL_DEBUG=True`, `MATCHES_LOCAL_RELEASE=False`) |
| Local `build/app/outputs/flutter-apk/app-debug.apk` + cache `41b22964...` | `2026-12-08 10:36:58 +07:00` | `236,000,169` bytes, SHA-256 `29927c5c...0b1d287a` | `has_https_supabase=False`; contains synthetic `http://10.0.2.2` URLs + synthetic key, missing loopback override → **triggers `SUPABASE_HTTPS_REQUIRED`** |
| Local `build/app/outputs/flutter-apk/app-release.apk` + cache `381c4190...` | `2026-12-08 04:40:13 +07:00` | `57,672,554` bytes, SHA-256 `1bf6c64e...0b36c607b` | `has_https_supabase=True`, `has_http_supabase=False`, `has_http_55421=False`, `has_synthetic_key=True`, `has_synthetic_api=True` → **stale & non-production synthetic build** |
| Historical release cache `0aee9426...` | `2026-12-04 18:25:38 +07:00` | `app.dill` | `https_supabase=False`, `http_supabase=False`, `http_local=False` → **missing defines** |
| Windows env vars (`Process`/`User`/`Machine`) | Live check | 5 SAKUVA keys checked | **0 present** |
| Repository `.env*` presence (metadata only) | Live check | `frontend/.env.local`, `backend/.env.example` only | **0 root `.env` files; Flutter reads none of them** |

---

## 7. Is a Valid HTTPS FastAPI Endpoint Available for Release Use?

**No — External Release Blocker.**

- [render.yaml](file:///d:/Flutter/sakuva/render.yaml) defines `sakuva-api` (`runtime: docker`, `rootDir: backend`, `autoDeploy: false`), with all environment variables marked `sync: false`.
- As verified in Wave R2 ([SAKUVA_Wave_R2_Execution_Report.md](file:///C:/Users/A1404VA/.gemini/antigravity/brain/748a2758-2c5c-4a1d-8f95-410394ecc4d7/SAKUVA_Wave_R2_Execution_Report.md)) and Final Stabilization ([SAKUVA_FINAL_STABILIZATION_RELEASE_READINESS_REPORT.md](file:///d:/Flutter/sakuva/SAKUVA_FINAL_STABILIZATION_RELEASE_READINESS_REPORT.md#L288-L295)), FastAPI has **not yet been deployed to Render HTTPS** (and `render.yaml` / `backend/Dockerfile` are not yet committed or pushed).
- No valid production HTTPS `API_BASE_URL` exists. In accordance with security and release-integrity rules, no localhost, `127.0.0.1`, private LAN HTTP address, placeholder domain, or unapproved tunnel was substituted, and no release APK was built with placeholder/dev credentials.

---

## 8. Implemented Local Fixes

**None implemented in this investigation pass.**

- No defect was found in [supabase_config.dart](file:///d:/Flutter/sakuva/lib/core/config/supabase_config.dart) or [api_config.dart](file:///d:/Flutter/sakuva/lib/core/config/api_config.dart) — both enforce `D-03` and `P11-D05` HTTPS release fail-closed semantics exactly as specified.
- No existing local Flutter release build script exists in the repository to patch, and creating new build artifacts or building a release APK without legitimate production HTTPS values is outside authorized scope.
- **Proposed Smallest Safe Local Improvement (once authorized via plan approval):**
  1. Add a thin, credential-safe PowerShell release build wrapper (e.g., `scripts/build-release-apk.ps1`) that accepts an out-of-repo JSON file path via parameter, validates strictly in memory (without printing values) that `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, and `API_BASE_URL` are non-empty, both URLs use `https://`, and `ALLOW_LOCAL_LOOPBACK_HTTP` is absent/false, then invokes `flutter build apk --release --dart-define-from-file=<path>` and prints only the resulting APK path, timestamp, and SHA-256.
  2. Optionally clarify [main.dart](file:///d:/Flutter/sakuva/lib/main.dart#L82) so debug builds also note `ALLOW_LOCAL_LOOPBACK_HTTP=true` + `SAKUVA_ENV=development` + `127.0.0.1`, preventing debug-APK HTTP failures from looking like release-APK failures.

---

## 9. Remaining Blockers

| # | Blocker | Type | Required Owner Input / Decision |
|---|---|---|---|
| 1 | **No Deployed HTTPS FastAPI Endpoint (`API_BASE_URL`)** | External Infrastructure Blocker | Authorize Git commit/push of backend Docker/Render config, deploy `sakuva-api` to Render HTTPS, verify `GET https://<host>/health -> 200`, and provide the live HTTPS base URL. |
| 2 | **Remote Production Supabase Migration Parity (`6/14` applied)** | External Database Blocker (`BLK-01`) | Approve backup waiver or Supabase plan upgrade, then authorize `supabase db push` for the 8 pending migrations on production project `zustwhsvmpxkqkzwmhva`. |
| 3 | **Production Release `--dart-define` Values (Out-of-Repo)** | Operator Secret / Config Input | Operator must supply the legitimate production HTTPS `SUPABASE_URL`, production `SUPABASE_PUBLISHABLE_KEY`, and live HTTPS `API_BASE_URL` via an out-of-repo `--dart-define-from-file` JSON at build time (never committed to Git). |
| 4 | **Android Production `applicationId` & Release Signing Keystore** | Release Packaging Blocker (`BLK-03`) | Replace `com.example.sakuva` and `signingConfigs.getByName("debug")` in [android/app/build.gradle.kts](file:///d:/Flutter/sakuva/android/app/build.gradle.kts#L19-L37) with the official application ID and out-of-repo release keystore before distribution. |
| 5 | **Live Release APK Startup Verification** | Verification Gate | Install the freshly built production `app-release.apk` on `Infinix X6833B` and confirm it bypasses `SakuvaBootstrapErrorApp` and loads the login screen cleanly against live HTTPS endpoints. |

---

## 10. Exact Recommended Next Actions

### A. For True Production Release APK (`app-release.apk`) — Required Sequence
1. **Unblock production infrastructure:** Push and deploy FastAPI (`sakuva-api`) to Render HTTPS and confirm `GET https://<render-host>/health` returns HTTP `200`, and complete the 8 pending Supabase migrations on `zustwhsvmpxkqkzwmhva`.
2. **Prepare an out-of-repo release defines JSON** (outside `D:\Flutter\sakuva`, e.g., `%LOCALAPPDATA%\sakuva-release\prod_defines.json`, deleted after build) containing strictly the 3 production keys:
   - `SUPABASE_URL`: production `https://...supabase.co` URL
   - `SUPABASE_PUBLISHABLE_KEY`: production publishable key
   - `API_BASE_URL`: deployed production `https://...` FastAPI URL
3. **Build and verify the release APK:**
   ```powershell
   flutter build apk --release --dart-define-from-file="$env:LOCALAPPDATA\sakuva-release\prod_defines.json"
   ```
   Confirm `build\app\outputs\flutter-apk\app-release.apk` timestamp/SHA-256, uninstall any previous `DEBUGGABLE` build if signing changed, install `app-release.apk` onto `Infinix X6833B`, launch SAKUVA, and verify zero `SakuvaBootstrapErrorApp` errors.

### B. If You Only Intended to Test Locally on `Infinix X6833B` Right Now (Debug APK Only)
Because `Infinix X6833B` currently has the `10:36:58` synthetic emulator `app-debug.apk` installed (`http://10.0.2.2:54321` without loopback override), local USB device testing requires rebuilding **`app-debug.apk`** per [LOCAL_DEMO_RUNBOOK.md](file:///d:/Flutter/sakuva/docs/demo/LOCAL_DEMO_RUNBOOK.md#L111-L118) with:
- `SAKUVA_ENV=development`
- `ALLOW_LOCAL_LOOPBACK_HTTP=true`
- `SUPABASE_URL=http://127.0.0.1:55421`
- `API_BASE_URL=http://127.0.0.1:8000`
- `SUPABASE_PUBLISHABLE_KEY=<local key obtained silently in memory via R018-04>`
- Plus `adb -s 1027525362008986 reverse tcp:55421 tcp:55421` and `adb -s 1027525362008986 reverse tcp:8000 tcp:8000`.
*(This is strictly for local debug testing and is NOT a release APK.)*
