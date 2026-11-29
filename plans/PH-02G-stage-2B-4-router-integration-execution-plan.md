# SAKUVA — PH-02G Stage 2B-4 Execution Plan — Final Router Integration

## 1. Document Metadata and Authorization

- **Plan ID:** `PH-02G-Stage-2B-4`
- **Revision:** `2` *(supersedes Revision 1 for owner review)*
- **Title:** `PH-02G Stage 2B-4 Execution Plan — Final Router Integration`
- **Workstream:** `PH-02G Stage 2B-4` — Final Router Integration (`lib/app/router.dart`) & Stage 2B Verification Gate
- **Parent Plan:** `PH-02G Stage 2B Execution Plan Revision 4` ([plans/PH-02G-stage-2B-execution-plan-revision-4.md](file:///D:/Flutter/sakuva/plans/PH-02G-stage-2B-execution-plan-revision-4.md), Approved)
- **Prior Verified & Closed Sub-Stages:**
  - Stage 2B-1 — Budget Management (`/app/budgets`): [PH-02G-stage-2B-1-budget-verification-closeout-report.md](file:///D:/Flutter/sakuva/plans/PH-02G-stage-2B-1-budget-verification-closeout-report.md) (`VERIFIED`, `96` tests)
  - Stage 2B-2 — Daily Tracking & Daily Summary (`/app/tracking`, `F3-01`): [PH-02G-stage-2B-2-daily-tracking-verification-closeout-report.md](file:///D:/Flutter/sakuva/plans/PH-02G-stage-2B-2-daily-tracking-verification-closeout-report.md) (`VERIFIED`, `119` tests)
  - Stage 2B-3 — Settings (`/app/settings`): [PH-02G-stage-2B-3-settings-verification-closeout-report.md](file:///D:/Flutter/sakuva/plans/PH-02G-stage-2B-3-settings-verification-closeout-report.md) (`VERIFIED — MILESTONE CLOSED`, `139` tests, `AUDITED AND VALIDATED`)
- **Sequential Cadence:** `Stage 2B-1 → Stage 2B-2 → Stage 2B-3 → Stage 2B-4`
- **Project Root:** `D:\Flutter\sakuva`
- **Created:** `2026-11-25`
- **Status:** `PREPARED — PENDING_OWNER_APPROVAL`
- **Implementation Authorization:** `NOT_AUTHORIZED` *(this document authorizes zero code, test, or repository edits; explicit separate owner approval is mandatory before implementation)*

### Revision History

| Revision | Date | Summary |
| --- | --- | --- |
| **Revision 1** | `2026-11-25` | Initial detailed Stage 2B-4 execution plan grounded directly in Parent Plan Revision 4 (`§3, §7, §8, §10, §11, §12, §13`), live `lib/app/router.dart`, `lib/app/app.dart`, `lib/main.dart`, `BudgetsPage`, `TrackingPage`, `SettingsPage`, `DashboardPage`, `ConsentGateController`, and `test/app/router_test.dart`. |
| **Revision 2** | `2026-11-25` | Supersedes Revision 1 for owner review. Integrates the three technical clarifications from the owner's read-only review: (A) explicit `DashboardPage` request progression (`1 → 1 → 2`) and `WidgetTester` `State` identity inequality check for fresh remounting; (B) phase-bucketed `MockClient` consent-refresh instrumentation (`bootstrapConsentGets`, `postPutConsentGets`, `retryConsentGets`, `putProfileCalls`) and 5-stage request progression table for shell retry isolation; and (C) verified `GET /api/v1/consents` `truncatedHistory` pagination fixture specification (`page=1..5`, `page_size=100`, `kConsentPageSize = 100`, `kMaxConsentPages = 5`, zero extra metadata, UUID IDs, and backend `ALLOWED_CONSENT_TYPES` fixtures). Preserves exact 2-file scope and all protected boundaries unchanged. |

---

## 2. Objective

Wire the three completed and verified Stage 2B feature screens — `BudgetsPage`, `TrackingPage`, and `SettingsPage` — into the production `ShellRoute` inside [lib/app/router.dart](file:///D:/Flutter/sakuva/lib/app/router.dart), replacing the final three `_StageOneRouteSlot` live-API placeholders (`/app/budgets`, `/app/tracking`, `/app/settings`) while preserving:

1. All existing Stage 1 and Stage 2A routes, redirects, shell chrome, and fallback behaviors (`financialApi == null` and `consentController == null`).
2. `SessionController` as the sole authentication owner and root-scoped `ConsentGateController` as the fail-closed consent enforcement owner.
3. All `14` existing tests in [test/app/router_test.dart](file:///D:/Flutter/sakuva/test/app/router_test.dart) completely unmodified.
4. Comprehensive end-to-end production-router integration verification in a dedicated new test file `test/app/stage2b_router_test.dart`, explicitly covering `_AppShellScaffold` navigation, fail-closed consent redirects and retry barriers, async `SettingsController` disposal safety during mid-refresh shell unmounting, dependency fallbacks, and cross-screen `context.go('/app/settings')` flows.

---

## 3. Verified Repository Baseline

All facts below were directly verified against the repository on `2026-11-25` (no tests executed during plan preparation):

| Baseline Item | Verified Location / Evidence | Confirmed State |
| --- | --- | --- |
| **Git Branch / HEAD** | `feature/f1-03-database-foundation` @ `72a8537` | Multi-phase uncommitted working tree preserved; zero Git write operations performed. |
| **Current Router Placeholders** | [lib/app/router.dart](file:///D:/Flutter/sakuva/lib/app/router.dart#L347-L368) (`372` lines) | `/app/budgets` (`L347–L353`), `/app/tracking` (`L354–L360`), and `/app/settings` (`L361–L367`) unconditionally build `const _StageOneRouteSlot(...)`. |
| **Shell Destinations & Index Map** | [lib/app/router.dart](file:///D:/Flutter/sakuva/lib/app/router.dart#L72-L104) | `_shellDestinations` already exposes all 5 tabs (`Dashboard` → `/app`, `Transaksi` → `/app/transactions`, `Anggaran` → `/app/budgets`, `Tracking` → `/app/tracking`, `Pengaturan` → `/app/settings`); `_selectedDestinationIndex` maps `/app/budgets` → `2`, `/app/tracking` → `3`, `/app/settings` → `4`. |
| **Root DI & App Shell** | [lib/main.dart](file:///D:/Flutter/sakuva/lib/main.dart#L28-L42), [lib/app/app.dart](file:///D:/Flutter/sakuva/lib/app/app.dart#L38-L80) | `main()` creates root-scoped `SessionController`, `SakuvaFinancialApi`, and `ConsentGateController` and passes them into `SakuvaApp`, which passes all three into `createAppRouter(...)`. |
| **Stage 2B Page Constructors** | [budgets_page.dart](file:///D:/Flutter/sakuva/lib/features/budgets/budgets_page.dart#L9-L19), [tracking_page.dart](file:///D:/Flutter/sakuva/lib/features/tracking/tracking_page.dart#L9-L21), [settings_page.dart](file:///D:/Flutter/sakuva/lib/features/profile/settings_page.dart#L11-L23) | `BudgetsPage({required api, controller, onNavigateToSettings})`, `TrackingPage({required api, controller, now, onNavigateToSettings})`, `SettingsPage({required api, required consentController, controller, onNavigateToOnboarding})`. |
| **In-Page Router Hooks** | [budgets_page.dart](file:///D:/Flutter/sakuva/lib/features/budgets/budgets_page.dart#L80), [tracking_page.dart](file:///D:/Flutter/sakuva/lib/features/tracking/tracking_page.dart#L108), [settings_page.dart](file:///D:/Flutter/sakuva/lib/features/profile/settings_page.dart#L127) | `BudgetsPage` (`Key('budgets_go_settings_button')`) and `TrackingPage` (`Key('tracking_go_settings_button')`) call `context.go('/app/settings')`; `SettingsPage` (`Key('settings_go_onboarding_button')`) calls `context.go('/app/onboarding')`. |
| **Existing Router Regression Suite** | [test/app/router_test.dart](file:///D:/Flutter/sakuva/test/app/router_test.dart) (`502` lines, `14` tests) | Covers `authRedirect`, `consentRedirect`, `SakuvaApp` lifecycle, `ShellRoute` `/app` & `/app/onboarding` loading/satisfied/`apiError`/logout transitions. Must remain untouched. |
| **Stage 2B-4 Test File** | `test/app/stage2b_router_test.dart` | Absent (`does not exist`). |
| **Full Test Inventory Baseline** | `19` test files under `test/` | `139` static test definitions (`14` in `router_test.dart`, `18` in `budgets_page_test.dart`, `23` in `tracking_page_test.dart`, `12` in `settings_page_test.dart`, `17` in `onboarding_settings_security_test.dart`, `55` across prior Stage 1/2A suites). Owner-confirmed Stage 2B-3 host baseline: `00:16 +139: All tests passed!`. |
| **Roadmap Reference** | [docs/DEVELOPMENT_ROADMAP.md](file:///D:/Flutter/sakuva/docs/DEVELOPMENT_ROADMAP.md#L140-L173) | Remains at `PH-02D` / `CP-02` checkpoint; roadmap synchronization is explicitly deferred to `PH-02H` and excluded from Stage 2B-4. |

---

## 4. Authoritative Scope and Deliverables

Per [PH-02G-stage-2B-execution-plan-revision-4.md](file:///D:/Flutter/sakuva/plans/PH-02G-stage-2B-execution-plan-revision-4.md) (`§3, §7, §13`), Stage 2B-4 authorizes **exactly 2 files** (only after explicit owner approval):

| # | File Path | Action | Bounded Scope |
| --- | --- | --- | --- |
| 1 | [lib/app/router.dart](file:///D:/Flutter/sakuva/lib/app/router.dart) | **MODIFY** | Add imports for `BudgetsPage`, `TrackingPage`, and `SettingsPage`; replace only the three route builders at `/app/budgets` (`L347–L353`), `/app/tracking` (`L354–L360`), and `/app/settings` (`L361–L367`) with conditional live-page vs. `_StageOneRouteSlot` fallback wiring. |
| 2 | `test/app/stage2b_router_test.dart` | **CREATE** | Dedicated Stage 2B production-router integration test suite exercising `createAppRouter()` / `SakuvaApp` across all 13 required navigation, consent-gate, async disposal, fallback, and cross-screen scenarios. |

---

## 5. Explicitly Protected Files and Exclusions

The following files and directories are **strictly protected** and **MUST NOT** be created, modified, renamed, or deleted during Stage 2B-4:

- [test/app/router_test.dart](file:///D:/Flutter/sakuva/test/app/router_test.dart) — all `14` existing tests must remain completely unmodified.
- [lib/app/app.dart](file:///D:/Flutter/sakuva/lib/app/app.dart) and [lib/main.dart](file:///D:/Flutter/sakuva/lib/main.dart).
- [lib/features/profile/consent_gate.dart](file:///D:/Flutter/sakuva/lib/features/profile/consent_gate.dart).
- Inside [lib/app/router.dart](file:///D:/Flutter/sakuva/lib/app/router.dart): `authRedirect`, `consentRedirect`, `_shellDestinations`, `_selectedDestinationIndex`, `_AppShellScaffold`, `_StageOneRouteSlot`, `createAppRouter` signature, `refreshListenable`, `redirect`, and all routes outside `L347–L368` (`/auth/loading`, `/login`, `/register`, `/app`, `/app/onboarding`, `/app/transactions`, `/app/quick-add`).
- All Stage 2B-1 Budgets implementation and tests (`lib/features/budgets/*`, `test/features/budgets/*`).
- All Stage 2B-2 Tracking implementation and tests (`lib/features/tracking/*`, `test/features/tracking/*`).
- All Stage 2B-3 Settings implementation and tests (`lib/features/profile/settings_*`, `test/features/profile/settings_page_test.dart`, `test/features/profile/onboarding_settings_security_test.dart`).
- All Stage 2A Onboarding, Dashboard, and Transactions implementation and tests.
- All Stage 1 core/config/network/financial/auth files.
- `pubspec.yaml`, `pubspec.lock` (zero new dependencies).
- `backend/`, `frontend/`, `supabase/`, `contracts/`, `web/`.
- `docs/DEVELOPMENT_ROADMAP.md` and all existing execution plans and verification closeout reports under `plans/`.
- Git staging, commits, branches, tags, pushes, resets, or history modifications.

If any unexpected issue appears to require modifying any excluded file, implementation must stop immediately and report the conflict to the project owner.

---

## 6. Architecture and Dependency Analysis

### Route Wiring Symmetry in `lib/app/router.dart`

Existing Stage 2A routes in [lib/app/router.dart](file:///D:/Flutter/sakuva/lib/app/router.dart#L306-L346) establish two exact conditional patterns:

1. **API-only screens** (`/app`, `/app/transactions`, `/app/quick-add`):
   ```dart
   financialApi != null
       ? FeaturePage(api: financialApi)
       : const _StageOneRouteSlot(title: ..., subtitle: ...)
   ```
   - Applies directly to `/app/budgets` (`BudgetsPage(api: financialApi)`) and `/app/tracking` (`TrackingPage(api: financialApi)`).
2. **API + ConsentGateController screens** (`/app/onboarding` at `L318–L326`):
   ```dart
   financialApi != null && consentController != null
       ? OnboardingPage(
           api: financialApi,
           consentController: consentController,
         )
       : const _StageOneRouteSlot(title: ..., subtitle: ...)
   ```
   - Applies directly to `/app/settings` (`SettingsPage(api: financialApi, consentController: consentController)`), ensuring null-safe fallback when either `financialApi == null` or `consentController == null`.

### Production Dependency Graph (No Changes Needed)

- `SakuvaApp` (`lib/app/app.dart`) listens to `SessionController`, triggers `consentController.refresh()` when `AuthStatus.signedIn` and `phase == idle`, triggers `consentController.reset()` on `signedOut`/`failure`, and passes `sessionController`, `financialApi`, and `consentController` into `createAppRouter(...)`.
- `GoRouter` (`lib/app/router.dart:249–272`) merges `[session, consentController]` into `refreshListenable`, evaluating `authRedirect` first and `consentRedirect` second.
- `_AppShellScaffold` (`lib/app/router.dart:106–218`) listens to `consentController` via `ListenableBuilder`, hiding `NavigationBar` whenever `isOnboarding` or `!consent.isSatisfied`, rendering the loading indicator when `phase != loaded`, and rendering the fail-closed `'Coba Lagi'` barrier (`onPressed: () => consent.refresh()`) when `gate.failureReason == ConsentGateFailureReason.apiError`.
- `ShellRoute` replaces the active child page when navigating to a sibling `/app/*` path via `context.go(...)`, disposing the outgoing page-owned controller and mounting a fresh incoming page-owned controller (so returning to `/app` mounts a fresh `DashboardPage` and fetches fresh server data).

---

## 7. Detailed Implementation Sequence

Implementation is divided into **3 small, independently reviewable steps** strictly within the 2 authorized files:

### Step 1 — Wire Live Stage 2B Routes in `lib/app/router.dart`

- **Objective:** Replace the final three `_StageOneRouteSlot` live-API placeholders in `ShellRoute` with `BudgetsPage`, `TrackingPage`, and `SettingsPage` while preserving all existing routes, redirects, shell behavior, and null-dependency fallbacks.
- **Exact Authorized File:** [lib/app/router.dart](file:///D:/Flutter/sakuva/lib/app/router.dart)
- **Expected Change:**
  1. Add three imports in alphabetical order alongside existing feature imports (`L4–L13`):
     - `import '../features/budgets/budgets_page.dart';`
     - `import '../features/profile/settings_page.dart';`
     - `import '../features/tracking/tracking_page.dart';`
  2. Update `L347–L367`:
     - `/app/budgets`: `builder: (context, state) => financialApi != null ? BudgetsPage(api: financialApi) : const _StageOneRouteSlot(title: 'Anggaran', subtitle: 'Pengelolaan anggaran periode dan kategori.')`
     - `/app/tracking`: `builder: (context, state) => financialApi != null ? TrackingPage(api: financialApi) : const _StageOneRouteSlot(title: 'Tracking Harian', subtitle: 'Check-in harian dan ringkasan pengeluaran.')`
     - `/app/settings`: `builder: (context, state) => financialApi != null && consentController != null ? SettingsPage(api: financialApi, consentController: consentController) : const _StageOneRouteSlot(title: 'Pengaturan', subtitle: 'Profil, periode keuangan, dan kategori.')`
- **Relevant Existing Symbols / Functions:** `createAppRouter`, `ShellRoute`, `_AppShellScaffold`, `_StageOneRouteSlot`, `authRedirect`, `consentRedirect`, `_shellDestinations`, `_selectedDestinationIndex`, `BudgetsPage`, `TrackingPage`, `SettingsPage`.
- **Tests Validating the Change:** All `14` unmodified tests in `test/app/router_test.dart` + all tests in `test/app/stage2b_router_test.dart`.
- **Risks & Mitigation:**
  - *Risk:* Omitting `consentController != null` on `/app/settings` could throw a null-check error when `financialApi != null` and `consentController == null`. *Mitigation:* Mirror `/app/onboarding` (`L318`) verbatim (`financialApi != null && consentController != null`) and add a dedicated fallback test.
  - *Risk:* Unintended edit to `_AppShellScaffold`, `consentRedirect`, or Stage 2A routes breaks `router_test.dart`. *Mitigation:* Confine diff strictly to the 3 imports and `L347–L367`.
- **Completion Criteria:** Exact minimal diff in `lib/app/router.dart`; zero remaining unconditional `_StageOneRouteSlot` routes; `dart analyze` clean.

### Step 2 — Create Production-Router Integration Suite (`test/app/stage2b_router_test.dart`)

- **Objective:** Add deterministic, idiomatic integration tests exercising the actual production `createAppRouter()` / `SakuvaApp` across all 13 required scenarios from Section 8 & Section 9.
- **Exact Authorized File:** `test/app/stage2b_router_test.dart` *(new file)*
- **Expected Change:** Create a self-contained test file reusing established SAKUVA test conventions (`_TestAuthService` implementing `AuthService` as in `router_test.dart:20–53`, local `_jsonResponse` with explicit `'message': 'OK'`, local `_errorResponse` with `'success': false`, `MockClient`, and `Completer` synchronization — zero `Future.delayed` and zero shared-test-helper overengineering).
- **Relevant Existing Symbols / Functions:** `SakuvaApp`, `createAppRouter`, `SessionController`, `AuthService`, `SdkAuthEvent`, `SakuvaApiClient`, `SakuvaFinancialApi`, `ConsentGateController`, `ConsentGateFailureReason`, `DashboardPage`, `BudgetsPage`, `TrackingPage`, `SettingsPage`, `OnboardingPage`, `NavigationBar`.
- **Tests Validating the Change:** All test cases inside `test/app/stage2b_router_test.dart` (detailed in Section 8).
- **Risks & Mitigation:**
  - *Risk:* Invalid mock response envelopes (missing `'message'`, wrong `/api/v1/financial-periods` path, lowercase `'expense'`, or missing `DashboardSummary` required fields) causing spurious `InvalidResponseApiException`. *Mitigation:* Follow the verified API & DTO contract table in Section 8 strictly.
  - *Risk:* Teardown order bugs disposing `ConsentGateController` before `SakuvaApp` unmounts or leaking `StreamController`. *Mitigation:* Follow `router_test.dart`'s exact `addTearDown` pattern (`await tester.pumpWidget(const SizedBox.shrink())` if needed, `consent.dispose()`, `session.dispose()`, `await stream.close()`).
- **Completion Criteria:** All 13 required integration scenarios implemented cleanly with zero `Future.delayed`, zero skipped tests, and `dart format` / `dart analyze` passing cleanly.

### Step 3 — Sandbox Formatting, Static Analysis, Scope Audit & Owner Host Verification Handoff

- **Objective:** Verify formatting, static analysis, and exact 2-file scope inside the Standard Terminal Sandbox (`BypassSandbox: false`), then hand off to the owner for Host PowerShell test execution per Policy 1.
- **Exact Authorized Files:** Read-only validation across `lib/` and `test/` after formatting strictly `lib/app/router.dart` and `test/app/stage2b_router_test.dart`.
- **Expected Change:** No source changes unless a formatting or analyzer issue is reported within the 2 authorized files.
- **Completion Criteria:** Exact 2-file scope confirmed; `dart format --output=none --set-exit-if-changed lib test` exits `0` (`0` changed across `52` files); `dart analyze` exits `0` (`No issues found!`); owner Host PowerShell `flutter test --no-pub` passes 100% (`0` failures, `0` skipped).

---

## 8. Detailed Test Strategy

### Verified API & Fixture Contract Table for `test/app/stage2b_router_test.dart`

All fixtures in `stage2b_router_test.dart` must strictly conform to verified production parsers (`lib/features/financial/data/sakuva_financial_api.dart` and `lib/features/financial/models/financial_models.dart`):

| Endpoint | Method | Required Envelope & Model Fields |
| --- | --- | --- |
| `/api/v1/profile` | `GET`, `PUT` | `{'success': true, 'message': 'OK', 'data': {'id', 'display_name', 'education_level', 'age_group', 'created_at'}}` |
| `/api/v1/consents` | `GET` | `{'success': true, 'message': 'OK', 'data': [{'id', 'consent_type', 'status', 'policy_version', 'recorded_at'}]}` |
| `/api/v1/periods` | `GET` | `{'success': true, 'message': 'OK', 'data': [{'id', 'name', 'start_date', 'end_date', 'opening_balance', 'status'}]}` *(never `/api/v1/financial-periods`)* |
| `/api/v1/categories` | `GET` | `{'success': true, 'message': 'OK', 'data': [{'id', 'name', 'transaction_type': 'EXPENSE' / 'INCOME', 'is_active'}]}` *(uppercase enum)* |
| `/api/v1/budgets` | `GET` | `{'success': true, 'message': 'OK', 'data': [...]}` |
| `/api/v1/tracking/days/{date}` | `GET` | `200`: `{'success': true, 'message': 'OK', 'data': {'tracking_date', 'status': 'UNKNOWN', 'confirmed_at': null}}`; uncovered date: `404` `_errorResponse` (`error_code: 'NOT_FOUND'`) |
| `/api/v1/dashboard/summary` | `GET` | `{'success': true, 'message': 'OK', 'data': {'period_id', 'opening_balance', 'total_income', 'total_expense', 'available_balance', 'budget_status': [], 'tracking_status': 'UNKNOWN'}}` |
| `/api/v1/dashboard/categories` | `GET` | `{'success': true, 'message': 'OK', 'data': []}` |
| `/api/v1/dashboard/trends` | `GET` | `{'success': true, 'message': 'OK', 'data': []}` |
| Non-2xx errors | Any | `{'success': false, 'error_code': ..., 'message': ...}` via local `_errorResponse(...)` |

### Planned Test Cases (Mapping All 13 Mandatory Scenarios)

Organized cleanly in `test/app/stage2b_router_test.dart` using `SakuvaApp` + production `createAppRouter()` (and direct `createAppRouter()` where verifying `consentController == null`):

1. **Test 1 — Live NavigationBar Tab Traversal & Fresh `DashboardPage` Remount (Scenarios 1, 2, 3 — Clarification A):**
   - Signed-in satisfied `'19-20'` user lands on `/app` (`DashboardPage`, `NavigationBar` visible with `selectedIndex == 0`).
   - Capture the original `DashboardPage` `State` via `WidgetTester` before navigating away (`final originalDashboardState = tester.state(find.byType(DashboardPage));`) — without modifying production code to expose lifecycle internals.
   - Tap `NavigationDestination` `'Anggaran'` → renders `BudgetsPage` (`selectedIndex == 2`, `find.byType(BudgetsPage)` finds 1, `find.text('Anggaran')` present).
   - Tap `NavigationDestination` `'Tracking'` → renders `TrackingPage` (`selectedIndex == 3`, `find.byType(TrackingPage)` finds 1).
   - Tap `NavigationDestination` `'Pengaturan'` → renders `SettingsPage` (`selectedIndex == 4`, `find.byType(SettingsPage)` finds 1).
   - Tap `NavigationDestination` `'Dashboard'` → returns to `/app` (`selectedIndex == 0`), remounting a **fresh** `DashboardPage`.
   - Assert exact `GET /api/v1/dashboard/summary` request progression without relying on unstable timing:

     | Navigation stage | Expected `dashboardSummaryCalls` |
     | --- | ---: |
     | Initial `DashboardPage` mount | `1` |
     | After navigating to Budgets, Tracking, and Settings | `1` |
     | After returning to `DashboardPage` | `2` |

   - Capture the new `DashboardPage` `State` (`final remountedDashboardState = tester.state(find.byType(DashboardPage));`) and assert `expect(identical(remountedDashboardState, originalDashboardState), isFalse)` alongside `dashboardSummaryCalls == 2`.
   - Optionally return an updated KPI value (e.g., distinct `available_balance`) on the second `/api/v1/dashboard/summary` response and assert the updated value is rendered on screen.
2. **Test 2 — Settings `17-18` Profile Update Triggers Consent Refresh & Fail-Closed Redirect to `/app/onboarding` (Scenarios 4, 6, 10):**
   - Navigate via `NavigationBar` to `/app/settings` (`SettingsPage` mounted).
   - Select `'17–18 tahun'` in `Key('settings_age_group_dropdown')`, `ensureVisible` + tap `Key('settings_save_profile_button')`.
   - Hold the post-`PUT` `GET /api/v1/consents` response with `Completer<void> consentReached` + `Completer<http.Response> consentGate`.
   - Pump while pending: confirm `_AppShellScaffold` replaces `SettingsPage` with `'Memverifikasi profil dan persetujuan...'` (unmounting `SettingsPage` and disposing page-owned `SettingsController` mid-refresh) and hides `NavigationBar`.
   - Release `consentGate` with `privacy_notice` only (missing `guardian_acknowledgement`).
   - Assert: `putProfileCalls == 1`, `consentController.isSatisfied == false` (`ConsentGateFailureReason.consentMissing`), automatic `GoRouter` redirect to `/app/onboarding` rendering `OnboardingPage`, `NavigationBar` remains hidden (`findsNothing`), and `tester.takeException()` is `null` (zero post-disposal `SettingsController` notifications or errors).
3. **Test 3 — Consent Refresh Isolation, `500 apiError` Shell Barrier, Retry Without Duplicate `PUT`, and Persisted Profile Recovery (Scenarios 5, 6, 7, 8, 10 — Clarification B):**
   - Distinguish three independent consent refresh phases using phase-bucketed `MockClient` instrumentation (or equivalent deterministic phase tagging) with zero production-only test hooks:
     - `bootstrapConsentGets` — initial signed-in bootstrap consent refresh.
     - `postPutConsentGets` — consent refresh triggered by `SettingsController.updateProfile()` after confirmed `200 PUT /api/v1/profile`.
     - `retryConsentGets` — user-triggered shell-level `'Coba Lagi'` refresh (`_AppShellScaffold` → `consent.refresh()`).
     - `putProfileCalls` — total `PUT /api/v1/profile` requests across all phases (optional per-phase `GET /api/v1/profile` counters may also be recorded).
   - Required synchronization and verification sequence:
     1. Set mock phase to bootstrap, emit `initialSession(hasSession: true)`, and `await tester.pumpAndSettle()` so bootstrap settles completely before `SettingsPage` is opened.
     2. Navigate to `/app/settings` (`await tester.pumpAndSettle()`); confirm `SettingsPage` opens with zero additional consent GETs and zero profile PUTs.
     3. Update `display_name` to `'Alya Terbaru'`, switch mock phase to post-`PUT`, and tap `Key('settings_save_profile_button')` (`PUT /api/v1/profile` returns `200`, persisting `'Alya Terbaru'` in the mock state).
     4. Synchronize the pending post-`PUT` `GET /api/v1/consents` via `Completer<void> postPutConsentReached` + `Completer<http.Response> postPutConsentGate`: await `postPutConsentReached.future` (confirming the post-`PUT` refresh has actually started before completing its response), pump frames, and verify `_AppShellScaffold` replaces `SettingsPage` with `'Memverifikasi profil dan persetujuan...'` while hiding `NavigationBar` (disposing page-owned `SettingsController` safely).
     5. Complete `postPutConsentGate` with HTTP `500` `_errorResponse` (`apiError`) and `await tester.pumpAndSettle()`: verify `_AppShellScaffold` renders the `'Coba Lagi'` retry barrier, `SettingsPage` and `OnboardingPage` are absent, `NavigationBar` remains hidden, and `tester.takeException() == null`.
     6. Switch mock phase to shell retry (mock consents returns satisfied `200`), tap `'Coba Lagi'`, and `await tester.pumpAndSettle()`: verify retry invokes `ConsentGateController.refresh()` without repeating `PUT /api/v1/profile` (final `putProfileCalls == 1`), `consentController.isSatisfied == true`, `NavigationBar` reappears (`selectedIndex == 4`), `SettingsPage` remounts with persisted `'Alya Terbaru'` in `Key('settings_display_name_input')`, and `tester.takeException() == null`.
   - Required exact request-count progression:

     | Phase | `bootstrapConsentGets` | `postPutConsentGets` | `retryConsentGets` | `putProfileCalls` |
     | --- | ---: | ---: | ---: | ---: |
     | Bootstrap settled | `1` | `0` | `0` | `0` |
     | `SettingsPage` opened | `1` | `0` | `0` | `0` |
     | Profile `PUT` completed; consent refresh pending | `1` | `1` | `0` | `1` |
     | Consent refresh returns API error | `1` | `1` | `0` | `1` |
     | User taps `Coba Lagi`; consent becomes satisfied | `1` | `1` | `1` | `1` |

4. **Test 4 — `invalidData` and `truncatedHistory` Consent Refresh Outcomes Follow Production Fail-Closed `consentRedirect` Behavior Without Post-Disposal Exceptions (Scenarios 6, 9, 10 — Clarification C):**
   - Exercises both failure modes through `SettingsPage` inside production `SakuvaApp` / `createAppRouter()` using `Completer` synchronization during the mid-refresh shell unmount:
     - **`invalidData`:** Post-`PUT` `GET /api/v1/consents` returns malformed `recorded_at: 'not-a-timestamp'` → `consentController.gate.failureReason == ConsentGateFailureReason.invalidData` → production `consentRedirect` (`router.dart:66–69`) redirects fail-closed to `/app/onboarding` (`OnboardingPage`), hides `NavigationBar`, `tester.takeException() == null`.
     - **`truncatedHistory` (verified production pagination contract — `kConsentPageSize = 100`, `kMaxConsentPages = 5`):**
       - Production `ConsentGateController.refresh()` (`consent_gate.dart:8–9, 265–297`) fetches `GET /api/v1/consents` sequentially for `page=1` through `page=5` with `page_size=100`, setting `truncated = true` only when page `5` returns a full `100` valid records and at least one required consent remains unresolved.
       - Required requested query sequence: `page=1&page_size=100`, `page=2&page_size=100`, `page=3&page_size=100`, `page=4&page_size=100`, `page=5&page_size=100`.
       - Response envelope must contain **only** contract-supported fields (`success`, `message`, `data`) — zero invented pagination metadata (`total_pages`, `has_more`, `total_items`).
       - Each of the 5 pages must return **exactly 100 valid records**, each with a unique valid UUID-formatted `id`, valid ISO-8601 `recorded_at`, and non-blank `consent_type`, `status`, and `policy_version`.
       - **Preferred backend `ALLOWED_CONSENT_TYPES` fixture (do not use `marketing_opt_in` without a specific test rationale):**
         - Adult profile (`age_group: '19-20'`): return `guardian_acknowledgement` records across all 5 pages while leaving `privacy_notice` unresolved; **or**
         - Under-18 profile (`age_group: '17-18'`): return `privacy_notice` records across all 5 pages while leaving `guardian_acknowledgement` unresolved.
       - Required assertions:
         1. All 5 page requests occur in exact order `[1, 2, 3, 4, 5]`.
         2. Every request sends `page_size=100`.
         3. Zero request for `page=6` occurs.
         4. Final gate state is fail-closed with `consentController.isSatisfied == false` and `consentController.gate.failureReason == ConsentGateFailureReason.truncatedHistory`.
         5. Production `consentRedirect` (`router.dart:66–69`) redirects fail-closed to `/app/onboarding` (`OnboardingPage`), hides `NavigationBar`, and `tester.takeException() == null`.
5. **Test 5 — Satisfied Profile Update Mid-Refresh Unmount Remounts `SettingsPage` with Persisted Data and Zero Post-Disposal Exceptions (Scenarios 8, 10):**
   - Navigate to `/app/settings`; update `display_name` to `'Alya Selesai'` (`'19-20'`); hold post-`PUT` consent refresh via `Completer`.
   - Confirm `_AppShellScaffold` transitions to loading (unmounting `SettingsPage` / disposing `SettingsController`) and hides `NavigationBar`.
   - Complete `consentGate` with satisfied `privacy_notice`.
   - Assert: `putProfileCalls == 1`, `consentController.isSatisfied == true`, `SettingsPage` mounts again with `'Alya Selesai'` hydrated from server, `NavigationBar` is visible (`selectedIndex == 4`), and `tester.takeException() == null`.
6. **Test 6 — Dependency Fallbacks: `financialApi == null` and `financialApi != null && consentController == null` (Scenarios 11, 12):**
   - **Sub-case A (`financialApi == null`, `consentController == null`):** Signed-in `SakuvaApp(sessionController: session)` navigates via `NavigationBar` to `/app/budgets`, `/app/tracking`, and `/app/settings` → renders `_StageOneRouteSlot` titles (`'Anggaran'`, `'Tracking Harian'`, `'Pengaturan'`) and subtitles verbatim; `BudgetsPage`, `TrackingPage`, and `SettingsPage` are never mounted.
   - **Sub-case B (`financialApi != null`, `consentController == null`):** `SakuvaApp(sessionController: session, financialApi: api)` navigates via `NavigationBar`:
     - `/app/budgets` renders live `BudgetsPage`.
     - `/app/tracking` renders live `TrackingPage`.
     - `/app/settings` preserves `_StageOneRouteSlot` (`'Pengaturan'` / `'Profil, periode keuangan, dan kategori.'`) and does **not** mount `SettingsPage`.
7. **Test 7 — Cross-Screen Navigation from `BudgetsPage` and `TrackingPage` to `/app/settings` via Production Router (Scenario 13):**
   - With `GET /api/v1/periods` returning `[]` and `GET /api/v1/tracking/days/{date}` returning `404`:
     - Navigate to `/app/budgets` → empty-period card shows `Key('budgets_go_settings_button')` (`'Buka Pengaturan'`). Tap it → production `context.go('/app/settings')` mounts `SettingsPage` and updates `NavigationBar` `selectedIndex` to `4`.
     - Navigate to `/app/tracking` → uncovered-date card shows `Key('tracking_go_settings_button')` (`'Buka Pengaturan'`). Tap it → production `context.go('/app/settings')` mounts `SettingsPage` and updates `NavigationBar` `selectedIndex` to `4`.

---

## 9. Async Lifecycle and Consent Integration Scenarios

This section locks the exact interaction between `SettingsController.updateProfile()`, `ConsentGateController.refresh()`, `_AppShellScaffold`, and `consentRedirect` inside production `createAppRouter()`:

```text
User taps 'Simpan Profil' on /app/settings (SettingsPage inside _AppShellScaffold)
  │
  ▼
SettingsController.updateProfile() -> PUT /api/v1/profile (HTTP 200 confirmed)
  │
  ▼
SettingsController unconditionally invokes: await _consentController.refresh()
  │
  ▼ (Synchronous entry of ConsentGateController.refresh())
_phase = ConsentLoadPhase.loading; notifyListeners()
  │
  ▼ (_AppShellScaffold ListenableBuilder rebuilds immediately)
_AppShellScaffold swaps body = SettingsPage -> CircularProgressIndicator
  ├─ NavigationBar hidden (showNavBar == false)
  └─ SettingsPage unmounts -> SettingsController.dispose() runs while refresh() is STILL PENDING
  │
  ▼ (ConsentGateController.refresh() resolves asynchronously; SettingsController is disposed ->
     0 SettingsController state mutations, 0 SettingsController.notifyListeners(), returns true)
  ├─ Outcome 1: satisfied          -> _AppShellScaffold remounts SettingsPage (fresh load of persisted profile) + NavigationBar visible
  ├─ Outcome 2: consentMissing     -> consentRedirect returns '/app/onboarding' -> OnboardingPage + NavigationBar hidden
  ├─ Outcome 3: apiError           -> consentRedirect returns null -> _AppShellScaffold shows 'Coba Lagi' barrier + NavigationBar hidden
  │                                   (tapping 'Coba Lagi' invokes consent.refresh() ONLY -> 0 duplicate PUT /profile)
  ├─ Outcome 4: invalidData        -> consentRedirect returns '/app/onboarding' (router.dart:66-69) -> OnboardingPage + NavigationBar hidden
  └─ Outcome 5: truncatedHistory   -> consentRedirect returns '/app/onboarding' (router.dart:66-69) -> OnboardingPage + NavigationBar hidden
```

### Key Non-Modification Invariant

- `consentRedirect`, `_AppShellScaffold`, `ConsentGateController`, `SettingsController`, and `SettingsPage` are **not modified** to make Stage 2B-4 tests pass.
- Tests in `stage2b_router_test.dart` assert the actual production shell behavior above and must **not** erroneously expect `SettingsPage`'s inline `settings_consent_refresh_warning_banner` to remain mounted after `_AppShellScaffold` replaces the protected body during `ConsentLoadPhase.loading` / `apiError`.

---

## 10. Regression and Compatibility Strategy

1. **`test/app/router_test.dart` Unmodified Regression Gate:**
   - All `14` existing router tests in [test/app/router_test.dart](file:///D:/Flutter/sakuva/test/app/router_test.dart) remain byte-for-byte untouched.
   - Because `L347–L367` are the only modified route builders and `_StageOneRouteSlot` fallbacks remain intact when `financialApi == null`, every PH-01 / Stage 1 / Stage 2A test continues passing without alteration.
2. **Stage 1 / Stage 2A / Stage 2B-1 / 2B-2 / 2B-3 Preservation:**
   - Zero edits to any feature controller, page, model, API client, or existing feature test (`139` existing tests remain untouched and run as part of the full Host PowerShell regression suite).
3. **No New Dependencies or Architecture Shifts:**
   - Uses existing `go_router`, `flutter/material.dart`, `flutter_test`, `http/testing.dart`, and existing SAKUVA classes only.

---

## 11. Validation and Acceptance Criteria

### Intended Verification Sequence (Respecting Policy 1 Sandbox vs. Host PowerShell Separation)

> **Note:** No tests or formatting commands have been executed during plan preparation. The sequence below applies strictly **after** explicit owner approval and implementation of Stage 2B-4.

| Order | Environment | Owner | Exact Command / Check | Pass Criterion |
| --- | --- | --- | --- | --- |
| 1 | Standard Terminal Sandbox (`BypassSandbox: false`) | Antigravity | `dart format lib/app/router.dart test/app/stage2b_router_test.dart` | Exit `0`; only the 2 authorized files formatted. |
| 2 | Standard Terminal Sandbox (`BypassSandbox: false`) | Antigravity | `dart format --output=none --set-exit-if-changed lib test` | Exit `0`; `0` files changed across all `52` files (`51` prior + `1` new). |
| 3 | Standard Terminal Sandbox (`BypassSandbox: false`) | Antigravity | `dart analyze` | Exit `0`; `No issues found!` (`0` errors, `0` warnings, `0` lints). |
| 4 | Standard Terminal Sandbox (`BypassSandbox: false`) | Antigravity | Read-only scope audit: `git status --short -uall -- lib test`, `git diff --stat -- lib/app/router.dart test/app/router_test.dart` | Confirms **exact 2-file delta** (`lib/app/router.dart` modified, `test/app/stage2b_router_test.dart` created); `test/app/router_test.dart` unchanged; zero other files modified. |
| 5 | **Host PowerShell** *(never inside sandbox)* | **Project Owner** | Focused Stage 2B-4 router integration tests: `flutter test --no-pub test/app/stage2b_router_test.dart` | Exit `0`; 100% pass, `0` failures, `0` skipped. |
| 6 | **Host PowerShell** | **Project Owner** | Unmodified router regression suite: `flutter test --no-pub test/app/router_test.dart` | Exit `0`; all `14` existing tests pass, `0` failures, `0` skipped. |
| 7 | **Host PowerShell** | **Project Owner** | Full Flutter test suite: `flutter test --no-pub` | Exit `0`; 100% pass (`139` prior + all new `stage2b_router_test.dart` tests), `0` failures, `0` skipped. |

### Formal Acceptance Criteria (from Parent Plan Revision 4 `§7` & `§13`)

Stage 2B-4 is complete and eligible for verification closeout only when ALL of the following hold:
1. Only `lib/app/router.dart` and `test/app/stage2b_router_test.dart` are modified/created.
2. Zero live-API `_StageOneRouteSlot` placeholders remain in `lib/app/router.dart` when `financialApi != null` (and `consentController != null` for `/app/settings` and `/app/onboarding`).
3. `financialApi == null` (and `consentController == null` for `/app/settings`) preserves `_StageOneRouteSlot` fallbacks verbatim.
4. `test/app/router_test.dart` (`14` tests) is completely untouched and passes verbatim.
5. All 13 required Stage 2B-4 integration scenarios pass deterministically in owner Host PowerShell `flutter test --no-pub` with `0` failures and `0` skipped tests.
6. Sandbox `dart format --output=none --set-exit-if-changed lib test` and `dart analyze` both exit `0`.
7. Zero Git write operations performed.

---

## 12. Risks and Mitigation

| Risk | Likelihood | Impact | Mitigation |
| --- | --- | --- | --- |
| **Mock fixture mismatch in `stage2b_router_test.dart`** (e.g., missing `'message': 'OK'`, missing `DashboardSummary` keys, lowercase `'expense'`, wrong `/api/v1/financial-periods` path) | Low | Medium (test failure requiring repair cycle) | Follow the verified Section 8 API & DTO contract table verbatim; audit every mock response before sandbox handoff. |
| **Off-screen tap miss on `settings_save_profile_button`** when `settings_under18_notice` expands on `'17-18'` selection | Low | Low | Always call `await tester.ensureVisible(saveBtn)` before `tester.tap(saveBtn)` (established Stage 2B-3 pattern). |
| **Flaky async timing during mid-refresh shell unmount** | Low | High | Synchronize every async consent refresh boundary with deterministic `Completer<void>` + `Completer<http.Response>` (zero `Future.delayed`). |
| **Teardown disposal ordering** (`StreamController` / `SessionController` / `ConsentGateController` / `GoRouter`) | Low | Medium | Mirror `router_test.dart`'s verified `addTearDown` sequence; unmount widget tree before disposing injected `ConsentGateController` where needed. |
| **Accidental scope creep into `router_test.dart`, `consentRedirect`, or `_AppShellScaffold`** | Low | High (governance violation) | Keep `lib/app/router.dart` diff strictly restricted to the 3 imports and `L347–L367`; verify via read-only `git diff` audit before handoff. |

---

## 13. Rollback and Recovery Strategy

Because Stage 2B-4 is strictly bounded to 2 files and performs zero Git commits, database migrations, or dependency changes:

- **If `lib/app/router.dart` causes an unexpected regression:** Revert strictly the 3 added imports and `L347–L367` back to their pre-Stage-2B-4 `_StageOneRouteSlot` builders (never using destructive `git checkout`/`git reset` that could discard pre-existing Stage 1 / Stage 2A changes in `lib/app/router.dart`).
- **If `test/app/stage2b_router_test.dart` encounters a fixture or test issue:** Repair only `test/app/stage2b_router_test.dart` under owner guidance without modifying production code unless an independent production defect is demonstrated.
- **Preservation of Prior Stages:** Stages 2B-1, 2B-2, and 2B-3 remain completely isolated and unaffected.

---

## 14. Expected Deliverables (Upon Future Implementation Authorization)

1. Updated [lib/app/router.dart](file:///D:/Flutter/sakuva/lib/app/router.dart) wiring live `BudgetsPage`, `TrackingPage`, and `SettingsPage` routes with preserved null-dependency fallbacks.
2. New `test/app/stage2b_router_test.dart` covering all 13 required integration, consent-gate, mid-refresh disposal, fallback, and cross-screen navigation scenarios.
3. Stage 2B-4 Implementation & Sandbox Validation Report (exact 2-file scope audit, `dart format` and `dart analyze` outputs, and Host PowerShell test handoff).
4. Post-host-verification Stage 2B-4 closeout report (under separate documentation authorization), completing Stage 2B and enabling `CP-05` review.

---

## 15. Implementation Approval Gate

**STOP — IMPLEMENTATION IS NOT AUTHORIZED.**

This document (`PH-02G-Stage-2B-4` — `Revision 2`, superseding Revision 1 for owner review) is a **planning artifact only**. Revising this plan does **not** authorize editing `lib/app/router.dart`, creating `test/app/stage2b_router_test.dart`, running implementation steps, or modifying any other file.

Implementation of **PH-02G Stage 2B-4** may begin **only after** the project owner explicitly:

1. Reviews and approves **`PH-02G-Stage-2B-4` — `Revision 2`** (`plans/PH-02G-stage-2B-4-router-integration-execution-plan.md`).
2. Grants explicit implementation authorization strictly for the **2** authorized files (`lib/app/router.dart` and `test/app/stage2b_router_test.dart`).
3. Confirms Policy 1 execution constraints (`BypassSandbox: false`, no sandbox `flutter test`, no Git write operations, `test/app/router_test.dart` untouched).
