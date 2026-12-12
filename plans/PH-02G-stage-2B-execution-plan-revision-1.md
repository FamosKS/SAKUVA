# SAKUVA — PH-02G Stage 2B Execution Plan Revision 1

- **Plan ID:** `PH-02G-Stage-2B`
- **Revision:** `Revision 1`
- **Status:** `PENDING_APPROVAL` (`IMPLEMENTATION_NOT_AUTHORIZED`)
- **Project Root:** `D:\Flutter\sakuva`
- **Created:** `2026-11-24`
- **Authoring Mode:** Planning Only (Read-Only Investigation + Plan Creation Only)

---

## 1. Executive Summary and Authorization Boundary

Following formal verification closeout of **PH-02G Stage 2A** (`VERIFICATION_CLOSED`, owner Host PowerShell `00:08 +78: All tests passed!`, `dart format` `0` changed across `42` files, `dart analyze` `No issues found!`) and acceptance of `READY_FOR_STAGE_2B_PLANNING`, this document defines the reviewable, staged implementation plan for **PH-02G Stage 2B**:

1. **Stage 2B-1 — Budgets Management (`/app/budgets`)**
2. **Stage 2B-2 — Daily Tracking & Daily Summary (`/app/tracking`, `F3-01`)**
3. **Stage 2B-3 — Settings: Profile, Financial Periods & Categories (`/app/settings`)**
4. **Stage 2B-4 — Final Router Integration (`lib/app/router.dart`) & Stage 2B Verification Gate**

**Authorization Boundary:** Creating this plan does **not** authorize implementation of any Stage 2B sub-stage. Implementation may begin only after explicit owner approval specifying this Plan ID, Revision (`Revision 1`), and which sub-stage(s) are authorized.

---

## 2. Governing References and Verified Assumptions

All dependencies below were directly verified in the current repository source:

| Reference | Inspected Source Location | Verified Fact |
|---|---|---|
| **Plan 011 Revision 2** | [plans/011-ph02-core-financial-management.md](file:///D:/Flutter/sakuva/plans/011-ph02-core-financial-management.md#L414-L539) | `PH-02G` covers Flutter Android flows (`ChangeNotifier`, `go_router`, `SakuvaTheme` M3 tokens, `SakuvaApiClient` via `package:http`); `P11-D01` Opt A includes `F3-01` Daily Tracking & Summary; `P11-D03` Opt B keeps Safe-to-Spend explicitly unavailable; `P11-D08` mandates fail-closed under-18 consent with pre-pilot legal/institutional validation. |
| **Flutter API Client & Models (Stage 1)** | [sakuva_financial_api.dart](file:///D:/Flutter/sakuva/lib/features/financial/data/sakuva_financial_api.dart#L22-L586), [financial_models.dart](file:///D:/Flutter/sakuva/lib/features/financial/models/financial_models.dart#L101-L591) | All 19 Stage 2B API methods (`list/create/update/delete` for Budgets, Periods, Categories; `get/updateDailyTracking`, `createDailySummary`; `get/updateProfile`, `list/recordConsent`) and all DTOs (`Budget`, `BudgetStatus`, `DailyTracking`, `DailySummary`, `TrackingStatus`, `FinancialPeriod`, `FinancialCategory`, `UserProfile`, `ConsentRecord`) already exist and are strictly typed. |
| **Router & Consent Gate (Stage 1 & 2A)** | [router.dart](file:///D:/Flutter/sakuva/lib/app/router.dart#L52-L372), [consent_gate.dart](file:///D:/Flutter/sakuva/lib/features/profile/consent_gate.dart#L195-L375) | `ShellRoute` (not `StatefulShellRoute`) mounts `/app/budgets`, `/app/tracking`, `/app/settings` currently on `_StageOneRouteSlot` (`L348–L367`); `SessionController` is sole auth owner; `consentRedirect` and `_AppShellScaffold` enforce fail-closed behavior on `consentMissing`, `apiError`, `invalidData`, and `truncatedHistory`. |
| **Backend Routes, Schemas & Services** | [budgets.py](file:///D:/Flutter/sakuva/backend/app/api/v1/budgets.py), [services/budgets.py](file:///D:/Flutter/sakuva/backend/app/services/budgets.py), [schemas/budgets.py](file:///D:/Flutter/sakuva/backend/app/schemas/budgets.py), [tracking.py](file:///D:/Flutter/sakuva/backend/app/api/v1/tracking.py), [services/tracking.py](file:///D:/Flutter/sakuva/backend/app/services/tracking.py), [schemas/tracking.py](file:///D:/Flutter/sakuva/backend/app/schemas/tracking.py), [periods.py](file:///D:/Flutter/sakuva/backend/app/api/v1/periods.py), [repositories/periods.py](file:///D:/Flutter/sakuva/backend/app/repositories/periods.py), [schemas/periods.py](file:///D:/Flutter/sakuva/backend/app/schemas/periods.py), [categories.py](file:///D:/Flutter/sakuva/backend/app/api/v1/categories.py), [services/categories.py](file:///D:/Flutter/sakuva/backend/app/services/categories.py), [schemas/categories.py](file:///D:/Flutter/sakuva/backend/app/schemas/categories.py), [profile.py](file:///D:/Flutter/sakuva/backend/app/api/v1/profile.py), [schemas/profile.py](file:///D:/Flutter/sakuva/backend/app/schemas/profile.py), [errors.py](file:///D:/Flutter/sakuva/backend/app/core/errors.py) | 100% of required Stage 2B endpoints are live with strict Pydantic schemas (`extra="forbid"`, `StrictInt`), caller-scoped PostgREST JWT forwarding, and canonical `ErrorEnvelope` (`success: false`, `error_code`, `message`). Zero backend or OpenAPI changes are required. |
| **Database Schema & `M-03` Triggers** | [202611190001_create_sakuva_core_schema.sql](file:///D:/Flutter/sakuva/supabase/migrations/202611190001_create_sakuva_core_schema.sql#L78-L194), [202611230003_refine_daily_tracking_triggers.sql](file:///D:/Flutter/sakuva/supabase/migrations/202611230003_refine_daily_tracking_triggers.sql#L8-L329) | All 7 FKs referencing `financial_periods(id, user_id)` omit `ON DELETE CASCADE` (default PostgreSQL `ON DELETE NO ACTION` → SQLSTATE `23503` → HTTP `422 VALIDATION_ERROR` when child rows exist). `M-03` enforces mutual exclusivity between `expense_transactions`, `daily_expense_summaries`, and `NO_SPENDING`, while permitting partial expenses under `INCOMPLETE`/`UNKNOWN`. |
| **Next.js Portal Reference** | [budgets/page.tsx](file:///D:/Flutter/sakuva/frontend/app/(user)/budgets/page.tsx), [tracking/page.tsx](file:///D:/Flutter/sakuva/frontend/app/(user)/tracking/page.tsx), [settings/page.tsx](file:///D:/Flutter/sakuva/frontend/app/(user)/settings/page.tsx), [actions-core.ts](file:///D:/Flutter/sakuva/frontend/lib/portal/actions-core.ts) | Establishes Indonesian non-judgmental copy, status descriptions, system-category `403` handling (since `Category` DTO omits `is_system`), and under-18 Settings-to-Onboarding guardian consent recovery. |

---

## 3. Exact File Scope

### A. New Implementation Files (6)
1. `lib/features/budgets/budgets_controller.dart` *(Stage 2B-1)*
2. `lib/features/budgets/budgets_page.dart` *(Stage 2B-1)*
3. `lib/features/tracking/tracking_controller.dart` *(Stage 2B-2)*
4. `lib/features/tracking/tracking_page.dart` *(Stage 2B-2)*
5. `lib/features/profile/settings_controller.dart` *(Stage 2B-3)*
6. `lib/features/profile/settings_page.dart` *(Stage 2B-3)*

### B. Modified Existing Implementation Files (1)
7. `lib/app/router.dart` *(Stage 2B-4 only — replace the 3 `_StageOneRouteSlot` placeholders for `/app/budgets`, `/app/tracking`, `/app/settings` while preserving `financialApi == null` fallback and all Stage 1 / Stage 2A routes)*

### C. New & Modified Test Files (4)
8. `test/features/budgets/budgets_page_test.dart` *(New — Stage 2B-1)*
9. `test/features/tracking/tracking_page_test.dart` *(New — Stage 2B-2)*
10. `test/features/profile/onboarding_settings_security_test.dart` *(Modified — Stage 2B-3: add Settings-specific security, age-group consent refresh, period FK `422`, category `403`, and narrow-viewport tests while keeping all 9 Stage 2A onboarding tests intact)*
11. `test/app/router_test.dart` *(Modified — Stage 2B-4: additive tests for `/app/budgets`, `/app/tracking`, `/app/settings` route wiring & fallback, keeping all 14 existing tests intact. Alternative if owner prefers leaving `router_test.dart` untouched: create `test/app/stage2b_router_test.dart` instead — see Section 14.)*

### D. Explicitly Excluded Files (MUST NOT Be Modified)
- All Stage 1 core/network/financial/consent files (`lib/core/config/api_config.dart`, `lib/core/format/rupiah_formatter.dart`, `lib/core/network/api_error.dart`, `lib/core/network/sakuva_api_client.dart`, `lib/features/financial/data/sakuva_financial_api.dart`, `lib/features/financial/models/financial_models.dart`, `lib/features/profile/consent_gate.dart`, `lib/app/app.dart`, `lib/main.dart`, `lib/app/theme/sakuva_theme.dart`).
- All Stage 2A implementation & test files (`onboarding_{controller,page}.dart`, `transactions_{controller,page}.dart`, `quick_add_page.dart`, `dashboard_{controller,page}.dart`, `quick_add_page_test.dart`, `dashboard_controller_test.dart`).
- `pubspec.yaml`, `pubspec.lock` (zero new dependencies).
- All `backend/`, `frontend/`, `supabase/`, `contracts/`, `web/` files.
- `plans/011-ph02-core-financial-management.md` and `docs/DEVELOPMENT_ROADMAP.md` (deferred to `PH-02H` closeout).
- Git staging/commit/push/history state.

---

## 4. Stage 2B-1 — Budgets Implementation Plan (`/app/budgets`)

- **Objective:** Deliver full period and category budget management consuming backend-computed `BudgetStatus` records (`ConfiguredBudgetStatus` and `UnconfiguredBudgetStatus`).
- **Exact Files:**
  - Create: `lib/features/budgets/budgets_controller.dart`, `lib/features/budgets/budgets_page.dart`, `test/features/budgets/budgets_page_test.dart`.
- **Dependencies:** Existing `SakuvaFinancialApi` (`listPeriods`, `listCategories`, `listBudgets`, `createBudget`, `updateBudget`, `deleteBudget`), `RupiahFormatter`, `formatApiErrorMessage`, `SakuvaTheme`.
- **Implementation Tasks:**
  1. **`BudgetsController extends ChangeNotifier`:**
     - Independent monotonic read counters: `_referenceLoadId` (`/periods`, `/categories`), `_budgetsLoadId` (`/budgets`).
     - State: `hasInitialized`, `periods`, `categories` (`activeExpenseCategories`), `selectedPeriodId` (nullable = `'Semua Periode'`), `budgets` (`List<BudgetStatus>`), `isLoadingReferences`, `isLoadingBudgets`, `referenceErrorMessage`, `budgetsErrorMessage`, single-flight `isSubmitting`, `mutationErrorMessage`, `mutationSuccessMessage`, `_disposed`.
     - `loadInitial()` loads references + budgets in parallel; `selectPeriodFilter(String? periodId)` updates filter and reloads `/budgets` (invalidating older `_budgetsLoadId` so stale reads/errors are discarded).
     - Label helpers: `periodNameById(String periodId)` and `budgetLabelFor(BudgetStatus status)` (`categoryId == null` → `'Total Periode'`, else category name).
     - Upfront validation before mutations (`0` HTTP calls on failure): `periodId` non-empty, `budgetAmount` parsed via `RupiahFormatter.parse(amountInput)` (`> 0` integer Rupiah only; zero/negative/decimal rejected), optional `categoryId` (`null` = total period budget; when non-null must be an active `EXPENSE` category).
     - Single-flight mutations (`createBudget`, `updateBudget`, `deleteBudget`): track `persisted` boolean so successful writes return `true` even if disposed during reload; increment `_budgetsLoadId` prior to reloading `/budgets`; surface `409 CONFLICT` (duplicate `(period_id, category_id)`) cleanly via `formatApiErrorMessage`.
  2. **`BudgetsPage extends StatefulWidget`:**
     - Page-owned / optional injected `BudgetsController` lifecycle (`initState`, `didUpdateWidget`, `dispose`, `hasInitialized` guard).
     - Header `'Anggaran'` + `>= 44 dp` refresh `IconButton` + primary `'Tambah Anggaran'` button (`>= 48 dp` height).
     - Period filter `DropdownButtonFormField<String?>` (`isExpanded: true`, canonical `periodFilterOptions` list starting with `(value: null, label: 'Semua Periode')` + `selectedItemBuilder` single-line ellipsis on collapsed label only).
     - Loading spinner, non-destructive error banner with `'Coba Lagi'`, 0-period empty card linking to `/app/settings` (or `/app/onboarding`), and empty-budgets state.
     - Budget list rendering **backend-provided values verbatim** (no client utilization recomputation):
       - Configured (`status.configured == true`): title (`Expanded`), backend utilization percentage (`(status.utilization! * 100).round()`), `LinearProgressIndicator(value: status.utilization!.clamp(0.0, 1.0))` using `colorScheme.error` when `> 1.0` else `colorScheme.primary`, complete untruncated Rupiah copy (`'${RupiahFormatter.format(status.actualExpense)} dari ${RupiahFormatter.format(status.budgetAmount!)}'`), and `>= 44 dp` Edit & Delete `IconButton`s.
       - Unconfigured (`status.configured == false`, `utilization == null`): title (`Expanded`), complete untruncated `RupiahFormatter.format(status.actualExpense)`, `'Anggaran belum diatur'` (zero division-by-zero), and quick `'Atur Anggaran'` action pre-selecting `(status.periodId, status.categoryId)`.
     - Create/Edit dialog with `isExpanded: true` + canonical `selectedItemBuilder` on period and category (`'Total Periode'` sentinel + `activeExpenseCategories`) dropdowns, integer Rupiah input, and explicit Delete confirmation dialog (`DELETE 204`).
- **Required Tests (`budgets_page_test.dart`):**
  - Controller unit tests: upfront invalid/zero/decimal Rupiah rejection (`0` calls); create/update/delete CRUD contracts (`category_id: null` for total budget, `204` delete, `409` duplicate conflict); period filter switch race discarding stale data and stale `500` error (`Completer`); single-flight guard (`Completer<void>`) & disposal safety.
  - Widget tests: renders configured & unconfigured budgets (`'Anggaran belum diatur'`, zero division-by-zero, verbatim backend utilization); 0-period empty state; injected controller initializes once and is not disposed on unmount; narrow-viewport (`320 × 640 dp`, DPR `1.0`) regression test with long period/category names verifying `tester.takeException() == null` and `>= 44 dp` targets.
- **Acceptance Criteria:** All Budgets CRUD, filter, unconfigured-state, race, disposal, and narrow-viewport tests pass; zero client-side utilization recomputation; `dart format` & `dart analyze` clean.
- **Potential Failure Modes:** `selectedItemBuilder` index drift on `'Semua Periode'` / `'Total Periode'` null sentinels; `409` duplicate budget not surfaced clearly; narrow dialog dropdown overflow.
- **Checkpoint / Owner Review:** Independent owner Host PowerShell `flutter test --no-pub` validation recommended before authorizing Stage 2B-2.

---

## 5. Stage 2B-2 — Daily Tracking & Daily Summary Implementation Plan (`/app/tracking`)

- **Objective:** Deliver `F3-01` daily check-in across all 5 `TrackingStatus` states and read/create-only Daily Summary recording without violating summary/detail exclusivity.
- **Exact Files:**
  - Create: `lib/features/tracking/tracking_controller.dart`, `lib/features/tracking/tracking_page.dart`, `test/features/tracking/tracking_page_test.dart`.
- **Dependencies:** Existing `SakuvaFinancialApi` (`listPeriods`, `getDailyTracking`, `updateDailyTracking`, `createDailySummary`), `DailyTracking`, `DailySummary`, `TrackingStatus`, `M-03` DB trigger contract.
- **Implementation Tasks:**
  1. **`TrackingController extends ChangeNotifier`:**
     - Injectable `DateTime Function()? now` defaulting to local `_defaultJakartaNow()` (`UTC+7`, zero cross-feature import).
     - Monotonic `_loadRequestId` guard (protecting date switches) + `_disposed` guard + single-flight `_isSubmitting`.
     - State: `hasInitialized`, `selectedDate` (defaults to `Asia/Jakarta` today `YYYY-MM-DD`), `periods`, `coveringPeriod` (derived from `periods` where `startDate <= selectedDate <= endDate`), `tracking` (`DailyTracking?`), `noCoveringPeriod` (`bool`), `isLoading`, `loadErrorMessage`, `isSubmitting`, `mutationErrorMessage`, `mutationSuccessMessage`.
     - `loadForDate(String isoDate)`:
       - Validates strict `YYYY-MM-DD` upfront (`0` HTTP calls if invalid).
       - Loads `/periods` (if not yet loaded or on refresh) and `GET /api/v1/tracking/days/{date}`.
       - **Verified `404` handling ([services/tracking.py](file:///D:/Flutter/sakuva/backend/app/services/tracking.py#L83-L85)):** When `GET /tracking/days/{date}` returns `404 NOT_FOUND`, sets `noCoveringPeriod = true` and `tracking = null` (non-judgmental unavailable-date state, not a crash or fake `UNKNOWN`).
       - Handles `409 CONFLICT` on data inconsistency cleanly via `loadErrorMessage`.
     - `updateStatus(TrackingStatus status)`:
       - Rejects `TrackingStatus.dailySummary` upfront (must use `recordDailySummary`).
       - Guards `noCoveringPeriod == false` upfront (`0` HTTP calls when no period covers the selected date).
       - Calls `PUT /api/v1/tracking/days/{date}`, updates `tracking` from response, handles `409` (e.g., `NO_SPENDING` with existing expenses or `DAILY_SUMMARY` conflict) and `422` cleanly.
     - `recordDailySummary({required String totalAmountInput, String? note})`:
       - Validates upfront (`0` HTTP calls on failure): `coveringPeriod != null`, `RupiahFormatter.parse(totalAmountInput)` (`>= 1` integer Rupiah), `note.trim().length <= 500`, and current `tracking?.status != TrackingStatus.dailySummary`.
       - Calls `POST /api/v1/tracking/days/{date}/summary` with `periodId: coveringPeriod.id`, `totalAmount`, optional trimmed `note`, then increments `_loadRequestId` and reloads `getDailyTracking(selectedDate)` so `tracking` reflects authoritative `DAILY_SUMMARY` + `confirmedAt`.
       - Surfaces `409 CONFLICT` (`daily_summary_and_detail_conflict` when detailed expenses exist on that date) with clear supportive explanation (never attempts to delete/archive expenses).
  2. **`TrackingPage extends StatefulWidget`:**
     - Page-owned / optional injected `TrackingController` lifecycle.
     - Header `'Tracking Harian'` + `>= 44 dp` refresh `IconButton`.
     - Date selector card: `YYYY-MM-DD` input + previous/next day (`>= 44 dp`) and `'Hari Ini'` shortcut + `'Muat Tanggal'` button.
     - Explicit status presentation card with supportive Indonesian copy (mirroring [tracking/page.tsx](file:///D:/Flutter/sakuva/frontend/app/(user)/tracking/page.tsx#L32-L66)):
       - Clearly distinguishes `NO_SPENDING` (`Tidak Ada Pengeluaran — Rp0 Terkonfirmasi`) from `UNKNOWN` (`Belum Dikonfirmasi — bukan Rp0`) and `INCOMPLETE` (`Belum Lengkap — bukan Rp0`).
       - For `COMPLETE` / `NO_SPENDING`, shows confirmation timestamp and count of linked detail transactions (`detailTransactionIds.length`).
       - For `DAILY_SUMMARY`, shows **read-only** summary card with complete untruncated `RupiahFormatter.format(summary.totalAmount)`, note (if present), confirmation timestamp, and explicit note that detailed expenses cannot be added on the same date (never invents Edit/Delete summary controls).
     - Status Check-in Actions card (`COMPLETE`, `NO_SPENDING`, `INCOMPLETE`, `UNKNOWN`, each `>= 48 dp` height), disabled during `isSubmitting` or when `noCoveringPeriod` or when current status is `DAILY_SUMMARY` (preventing blind `409` traps while explaining why).
     - Daily Summary Form card: visible only when `coveringPeriod != null` and `tracking?.status != TrackingStatus.dailySummary`; displays non-judgmental note explaining that Daily Summary is for dates without detailed expenses and cannot be combined with detail entries; integer Rupiah input + optional note + explicit `'Simpan Ringkasan Harian'` button.
     - Unavailable-date / no-covering-period empty state card with link to `/app/settings` to create or adjust a financial period.
- **Required Tests (`tracking_page_test.dart`):**
  - Controller unit tests: `Asia/Jakarta` injected default date; all 5 `TrackingStatus` responses parsed and rendered distinctly; `404 NOT_FOUND` sets `noCoveringPeriod = true`; `PUT /tracking/days/{date}` rejects `DAILY_SUMMARY` client-side (`0` calls); `POST /tracking/days/{date}/summary` upfront Rupiah/note validation (`0` calls) + `409` detail-conflict message; date-switch race discarding stale data and stale `500` error (`Completer`); single-flight (`Completer<void>`) & disposal safety.
  - Widget tests: renders `UNKNOWN`/`INCOMPLETE` non-zero disclaimer, `NO_SPENDING` confirmed Rp0 distinction, and read-only `DAILY_SUMMARY` card with untruncated Rupiah and zero Edit/Delete summary buttons; narrow-viewport (`320 × 640 dp`, DPR `1.0`) regression test verifying `tester.takeException() == null` and `>= 44 dp` targets.
- **Acceptance Criteria:** All 5 tracking states, Daily Summary create/read-only presentation, `404`/`409`/`422` handling, date-switch race safety, and narrow-viewport tests pass.
- **Potential Failure Modes:** Treating `404` on an uncovered date as an unhandled API error; allowing `PUT` with `DAILY_SUMMARY`; conflating `INCOMPLETE`/`UNKNOWN` with `Rp0`; exposing non-existent edit/delete summary controls.
- **Checkpoint / Owner Review:** Independent owner Host PowerShell `flutter test --no-pub` validation recommended before authorizing Stage 2B-3.

---

## 6. Stage 2B-3 — Settings Implementation Plan (`/app/settings`)

- **Objective:** Deliver Profile editing (with mandatory `ConsentGateController` refresh and fail-closed under-18 handling), Financial Periods CRUD (with verified `ON DELETE NO ACTION` / `422` handling), Category CRUD (with verified `403` system-category restriction), and complete the deferred Settings security tests.
- **Exact Files:**
  - Create: `lib/features/profile/settings_controller.dart`, `lib/features/profile/settings_page.dart`.
  - Modify: `test/features/profile/onboarding_settings_security_test.dart` (additive Settings tests; all 9 existing onboarding tests preserved verbatim).
- **Dependencies:** Existing `SakuvaFinancialApi` (`getProfile`, `updateProfile`, `list/create/update/deletePeriod`, `list/create/update/deleteCategory`), `ConsentGateController`, `isUnder18AgeGroup`, `kUnder18PolicyValidationNote`, `kOnboardingAgeGroupOptions`, `kOnboardingEducationOptions`.
- **Implementation Tasks:**
  1. **`SettingsController extends ChangeNotifier`:**
     - Requires `SakuvaFinancialApi` and `ConsentGateController`.
     - Independent monotonic read counters: `_profileLoadId`, `_periodsLoadId`, `_categoriesLoadId` + `_disposed` + single-flight `_isSubmitting`.
     - **Profile Update & Consent Refresh Contract:**
       - Validates `display_name` (1–120 non-blank), `education_level` (1–120 non-blank), and canonical `age_group` (`'17-18'`, `'19-20'`, `'21+'`) upfront (`0` HTTP calls on failure).
       - Calls `PUT /api/v1/profile`.
       - **Mandatory post-update consent refresh:** Whenever `PUT /api/v1/profile` succeeds—especially on any `age_group` change—immediately executes `await _consentController.refresh()`.
       - Evaluates post-refresh consent state fail-closed:
         - If `_consentController.isSatisfied` is `true`: marks profile updated cleanly.
         - If `_consentController.gate.failureReason == ConsentGateFailureReason.consentMissing` (e.g., user changed `age_group` to `'17-18'` without accepted `guardian_acknowledgement`): `GoRouter`'s `consentRedirect` automatically redirects to `/app/onboarding`; controller also exposes `requiresGuardianOnboarding = true` for direct UI/unit-test verification.
         - If `_consentController.refresh()` fails (`apiError`, `invalidData`, `truncatedHistory`): `ConsentGateController` transitions to `isSatisfied == false` (fail-closed) so `_AppShellScaffold` / `consentRedirect` blocks protected access immediately; controller surfaces a clear error message and never reports `profileSyncComplete`.
     - **Financial Periods CRUD:**
       - Validates upfront: `name` (1–120), strict `YYYY-MM-DD` `startDate`/`endDate` with `endDate >= startDate`, `RupiahFormatter.parse(openingBalanceInput, allowZero: true, allowNegative: true)` (matching backend `PeriodCreate.opening_balance: StrictInt` per [schemas/periods.py](file:///D:/Flutter/sakuva/backend/app/schemas/periods.py#L33) — note: decide cleanly whether UI allows `allowZero: true` and `allowNegative: false` for consistency with Onboarding, or `allowNegative: true`; **recommended:** `allowZero: true` matching Onboarding unless negative opening balance is requested), and `status` ∈ `{'ACTIVE', 'CLOSED', 'ARCHIVED'}` on update.
       - Handles `409 CONFLICT` (overlap via service / DB `23P01`) cleanly via `formatApiErrorMessage`.
       - **Period Deletion (`deletePeriod(String periodId)`):** Calls `DELETE /api/v1/periods/{id}` (`204 No Content`). When backend returns `422 VALIDATION_ERROR` (PostgreSQL `23503` `ON DELETE NO ACTION` because linked transactions, budgets, daily tracking, or summaries exist) or `404 NOT_FOUND`, maps `422` into a clear Indonesian explanation: period cannot be deleted while linked financial records exist, recommending changing its status to `CLOSED` or `ARCHIVED` instead.
     - **Categories CRUD:**
       - Validates upfront: `name` (1–100 non-blank, matching [schemas/categories.py](file:///D:/Flutter/sakuva/backend/app/schemas/categories.py#L32)), `CategoryTransactionType` (`INCOME`/`EXPENSE`).
       - `updateCategory` sends `name`, `transactionType`, optional `isActive` (never sends explicit null on omitted fields).
       - `deactivateCategory(String categoryId)` calls `DELETE /api/v1/categories/{id}` (`204` soft deactivation `is_active = false`).
       - **System-Category Restriction (`403 FORBIDDEN`):** Because `Category` DTO ([schemas/categories.py](file:///D:/Flutter/sakuva/backend/app/schemas/categories.py#L13-L19)) does not expose `user_id`/`is_system`, if the backend returns `403 FORBIDDEN` (`"System categories cannot be modified"`), controller surfaces a clear, supportive Indonesian message (`'Kategori bawaan sistem tidak dapat diubah atau dinonaktifkan.'`) without weakening backend authorization or mutating local state optimistically.
  2. **`SettingsPage extends StatefulWidget`:**
     - Page-owned / optional injected `SettingsController` lifecycle.
     - Header `'Pengaturan'` + `>= 44 dp` refresh `IconButton`.
     - **Section 1 — Profil & Persetujuan:** `TextField` (`display_name`), `DropdownButtonFormField` for `education_level` and `age_group` (both `isExpanded: true` + canonical `selectedItemBuilder` using `kOnboardingEducationOptions` / `kOnboardingAgeGroupOptions`), inline under-18 guardian notice (`kUnder18PolicyValidationNote`) when `'17-18'` is selected without accepted `guardian_acknowledgement` + shortcut button to `/app/onboarding`, and `'Simpan Profil'` button (`>= 48 dp`).
     - **Section 2 — Periode Keuangan:** `'Tambah Periode'` button, list of periods with status badge (`ACTIVE`/`CLOSED`/`ARCHIVED`), date range, untruncated opening balance, Edit & Delete `>= 44 dp` `IconButton`s. Explicit Delete confirmation dialog stating accurately that deletion is permanent for periods with no linked records and blocked by the server if transactions/budgets/tracking exist (never claiming cascade deletion). Create/Edit dialog with `status` dropdown (`isExpanded: true` + canonical `selectedItemBuilder`) on edit.
     - **Section 3 — Kategori Transaksi:** `'Tambah Kategori'` button, note explaining system categories are read-only, list of categories with type (`INCOME`/`EXPENSE`) and active status badges, Edit & Deactivate (`Nonaktifkan`) `>= 44 dp` actions with confirmation dialog for deactivation.
- **Required Tests (additive in `onboarding_settings_security_test.dart`):**
  - Profile update changing `age_group` to `'17-18'` triggers `consentController.refresh()`, sets `isSatisfied == false` when `guardian_acknowledgement` is absent, and triggers `GoRouter` redirect to `/app/onboarding` in a widget test.
  - Failed `consentController.refresh()` (`500 apiError`) after profile update fails closed (`consentController.isSatisfied == false`, never silently permits protected access).
  - Period CRUD: upfront date-range validation (`0` calls), `409` overlap conflict, `204` successful deletion of unlinked period, and `422` FK constraint (`23503`) handling surfacing supportive guidance to close/archive instead.
  - Category CRUD: upfront name validation (`1–100` chars), `204` soft deactivation, and `403 FORBIDDEN` system-category restriction handling without corrupting category list.
  - Stale read / stale `500` discard (`Completer`), single-flight guard (`Completer<void>`), disposal safety, and `320 × 640 dp` narrow-viewport regression test (`tester.takeException() == null`, `>= 44 dp` targets).
- **Acceptance Criteria:** All existing 9 onboarding tests + all new Settings tests pass; fail-closed consent refresh verified under both missing guardian consent and refresh failure; period deletion copy matches actual `ON DELETE NO ACTION` DB behavior.
- **Potential Failure Modes:** Forgetting `consentController.refresh()` after profile edit; claiming period delete cascades transactions; sending blank or `> 100` char category name; failing to handle `403` cleanly on system categories.
- **Checkpoint / Owner Review:** Independent owner Host PowerShell `flutter test --no-pub` validation recommended before authorizing Stage 2B-4.

---

## 7. Stage 2B-4 — Final Router Integration Plan (`lib/app/router.dart`)

- **Objective:** Replace the remaining three `_StageOneRouteSlot` placeholders (`/app/budgets`, `/app/tracking`, `/app/settings`) with live Stage 2B pages while preserving every Stage 1 and Stage 2A route and guard.
- **Exact Files:**
  - Modify: `lib/app/router.dart` (`L347–L368`).
  - Modify (or Create — see decision in Section 14): `test/app/router_test.dart` (additive Stage 2B route tests only; all 14 existing tests untouched).
- **Dependencies:** Stages 2B-1, 2B-2, and 2B-3 completed and verified.
- **Implementation Tasks:**
  1. In [lib/app/router.dart](file:///D:/Flutter/sakuva/lib/app/router.dart#L347-L368):
     - `/app/budgets`: `financialApi != null ? BudgetsPage(api: financialApi) : const _StageOneRouteSlot(...)`
     - `/app/tracking`: `financialApi != null ? TrackingPage(api: financialApi) : const _StageOneRouteSlot(...)`
     - `/app/settings`: `financialApi != null && consentController != null ? SettingsPage(api: financialApi, consentController: consentController) : const _StageOneRouteSlot(...)`
  2. Preserve unchanged:
     - `authRedirect`, `consentRedirect`, `_AppShellScaffold` (`ListenableBuilder` on `consent`), `_shellDestinations`, `_selectedDestinationIndex`, `SessionController` as sole auth owner, and `financialApi == null` fallback for PH-01 router tests.
- **Required Tests:**
  - Signed-in satisfied user navigating via `NavigationBar` to `/app/budgets`, `/app/tracking`, and `/app/settings` renders `BudgetsPage`, `TrackingPage`, and `SettingsPage` respectively (and returns cleanly to `/app` with fresh load).
  - Signed-in user changing `age_group` to `'17-18'` in `/app/settings` without `guardian_acknowledgement` is automatically redirected by `GoRouter` to `/app/onboarding` (`NavigationBar` hidden).
  - `financialApi == null` continues rendering `_StageOneRouteSlot` for backward compatibility.
- **Acceptance Criteria:** All existing PH-01/Stage 1/Stage 2A tests + all Stage 2B tests pass (`0` failures, `0` skipped); `dart format` & `dart analyze` exit `0`; zero `_StageOneRouteSlot` live-API placeholders remain in `/app/*`.
- **Potential Failure Modes:** Breaking existing `router_test.dart` minimal mock responses if a navigated page crashes on unexpected mock shapes; missing `consentController` null-check on `/app/settings`.
- **Checkpoint / Owner Review:** Full Stage 2B closeout + `CP-05` review gate.

---

## 8. Controller Lifecycle and Cross-Screen Refresh Strategy

### A. Controller Lifecycle Ownership (Consistent Across All Stage 2A & 2B Pages)
Every Stage 2B `StatefulWidget` (`BudgetsPage`, `TrackingPage`, `SettingsPage`) follows the exact verified Stage 2A contract:
- Accepts `required SakuvaFinancialApi api` (plus `required ConsentGateController consentController` on `SettingsPage`) and optional `controller` for test injection.
- If `widget.controller != null`: binds `_activeController = widget.controller!`, sets `_ownedController = null`, never disposes it on unmount, and triggers initial load **only** when `!_activeController.hasInitialized`.
- If `widget.controller == null`: instantiates `_ownedController`, initializes once, disposes and recreates only if `didUpdateWidget` swaps `widget.controller` or owned dependencies (`widget.api` / `widget.consentController`), and disposes `_ownedController` in `dispose()`.
- Every controller guards all post-`await` state mutations and `notifyListeners()` with `_disposed` and per-stream monotonic `_requestId` counters (discarding both stale data and stale errors from superseded requests), tracks `persisted` on mutations so disposal during post-mutation reload does not misreport a committed write as failed, and enforces single-flight `_isSubmitting`.

### B. Verified `go_router` `ShellRoute` & Cross-Screen Refresh Mechanics
Verified directly in [lib/app/router.dart](file:///D:/Flutter/sakuva/lib/app/router.dart#L298-L369):
1. **Cross-tab navigation (`context.go('/app/budgets')` from `/app`, etc.):** Because `createAppRouter` uses `ShellRoute` (NOT `StatefulShellRoute.indexedStack`), switching between distinct sibling `GoRoute` paths replaces the child `Page` in the shell `Navigator`, disposing the outgoing page's `State` (and owned controller) and mounting a fresh incoming `State` whose `initState()` runs `_ensureInitialized()` to fetch current server data.
2. **Same-tab re-selection (`NavigationBar` tapping the active route):** `go_router` preserves the active `Page` key and does **not** recreate `State` or re-run `initState()`. Every Stage 2B page therefore provides an explicit `IconButton(Icons.refresh)` (`>= 44 dp`) for on-demand refresh.
3. **In-page mutations:** Every successful create/update/delete mutation increments the affected read-stream counter(s) before reloading fresh server data (e.g., `SettingsController` reloads periods/categories after period/category mutations and calls `consentController.refresh()` after profile updates).
4. **Injected external controllers (tests):** When `controller.hasInitialized == true`, mounting does not re-fetch; callers/tests invoke explicit `refresh()` or mutation reloads.
5. **No global event bus:** Because `ShellRoute` naturally remounts sibling routes on tab change and same-screen mutations reload their own streams, no global mutable store or event bus is justified or added.

---

## 9. API Contract and Financial Integrity Requirements

| Domain | Verified Endpoint & Method | Key Contract & Integrity Rules |
|---|---|---|
| **Budgets** | `GET /api/v1/budgets?period_id=...&page=1&page_size=100` | Returns `ListEnvelope[BudgetStatus]` (`configured: true` has `id`, `budget_amount >= 1`, `actual_expense >= 0`, `utilization >= 0.0`; `configured: false` has `id: null`, `budget_amount: null`, `utilization: null`). Display backend utilization verbatim; never divide by zero. |
| **Budgets CRUD** | `POST /api/v1/budgets` (`201`), `PUT /api/v1/budgets/{id}` (`200`), `DELETE /api/v1/budgets/{id}` (`204`) | Integer Rupiah `budget_amount >= 1`; `category_id: null` = total-period budget; `category_id != null` = active `EXPENSE` category; `409 CONFLICT` on duplicate `(period_id, category_id)`. |
| **Daily Tracking** | `GET /api/v1/tracking/days/{date}` (`200` / `404` / `409`), `PUT /api/v1/tracking/days/{date}` (`200` / `409` / `422`) | Non-paginated; `404 NOT_FOUND` means no covering financial period; `UNKNOWN` and `INCOMPLETE` are unconfirmed (never `Rp0`); `NO_SPENDING` is confirmed `Rp0` (rejects expenses); `PUT` forbids `DAILY_SUMMARY` client-side (`ArgumentError` in `SakuvaFinancialApi`). |
| **Daily Summary** | `POST /api/v1/tracking/days/{date}/summary` (`201` / `409` / `422`) | Requires covering `period_id`, `total_amount >= 1` (integer Rupiah), optional `note <= 500`; fails closed with `409 CONFLICT` if detailed expenses exist on that date (`M-03`); **no update/delete summary endpoint exists in MVP** — render `DAILY_SUMMARY` read-only once recorded. |
| **Profile & Consent** | `GET/PUT /api/v1/profile`, `GET /api/v1/consents` | `display_name`, `education_level`, `age_group` non-blank `<= 120` chars; `PUT /profile` always followed by `consentController.refresh()`. |
| **Periods** | `GET/POST /api/v1/periods`, `PUT/DELETE /api/v1/periods/{id}` | `name` 1–120, `end_date >= start_date`, integer `opening_balance`, `status` ∈ `{'ACTIVE', 'CLOSED', 'ARCHIVED'}` (`PUT`), `409 CONFLICT` on overlap (`23P01`). **`DELETE` (`204`) has `ON DELETE NO ACTION` on all 7 child FKs (`202611190001`):** deletes unlinked periods cleanly and returns **`422 VALIDATION_ERROR` (`23503`)** when any linked transaction/budget/tracking/summary exists (never cascade-deletes linked rows). |
| **Categories** | `GET/POST /api/v1/categories`, `PUT/DELETE /api/v1/categories/{id}` | `name` 1–100, `transaction_type` ∈ `{'INCOME', 'EXPENSE'}`; `DELETE` (`204`) soft-deactivates (`is_active = false`); mutating system categories (`owner_id IS NULL`) returns **`403 FORBIDDEN`** (`"System categories cannot be modified"`). |

---

## 10. Security and Consent Requirements

1. **Sole Auth Owner:** `SessionController` remains the sole authentication/session owner; `SakuvaApiClient` continues forwarding request-scoped `validAccessToken` with zero mutable shared headers.
2. **Fail-Closed Consent Gate:** `ConsentGateController` remains untouched and fail-closed. Updating `age_group` in Settings to `'17-18'` without accepted `guardian_acknowledgement` forces `consentController.refresh()` → `isSatisfied == false` → automatic `GoRouter` redirect to `/app/onboarding`.
3. **Failed Refresh Never Permits Access:** If `consentController.refresh()` fails after a profile edit (`apiError`, `invalidData`, `truncatedHistory`), `ConsentGateController` transitions to `isSatisfied == false` and `_AppShellScaffold` / `consentRedirect` immediately blocks protected UI until verified.
4. **Strict `ErrorEnvelope` Validation:** `SakuvaApiClient` continues requiring `'success' == false` on all non-2xx API error envelopes; tests must use canonical `_errorResponse(...)` helpers matching backend `ErrorEnvelope`.
5. **Under-18 Disclosure:** Surface `kUnder18PolicyValidationNote` whenever `'17-18'` is selected in Settings without accepted guardian acknowledgement.
6. **System Category Authorization:** Never bypass or mask backend `403 FORBIDDEN` enforcement for system categories (`user_id IS NULL`); show clear supportive Indonesian feedback instead.
7. **Synthetic Test Data Only:** Zero real personal data, tokens, or credentials in code or tests.

---

## 11. Unit, Widget, Regression, and Narrow-Viewport Test Matrix

| Test File | Unit Tests (Controller & Contracts) | Widget & Narrow-Viewport (`320 × 640 dp`, DPR `1.0`) Tests |
|---|---|---|
| `test/features/budgets/budgets_page_test.dart` *(New)* | Upfront Rupiah validation (`0` calls on `0`/negative/decimal); create/update/delete CRUD (`category_id: null` total budget, `204` delete, `409` duplicate); period filter race discarding stale data & stale `500` (`Completer`); deterministic `Completer<void>` single-flight & disposal safety. | Renders configured + unconfigured (`'Anggaran belum diatur'`, zero division-by-zero) budgets verbatim; 0-period empty state; injected controller initializes once & stays alive on unmount; `320 × 640 dp` with 60+ char period/category names (`takeException() == null`, open/close dropdowns, `>= 44 dp` targets, untruncated Rupiah). |
| `test/features/tracking/tracking_page_test.dart` *(New)* | Injected `Asia/Jakarta` date default; all 5 `TrackingStatus` parses; `404` → `noCoveringPeriod = true`; `PUT` blocks `DAILY_SUMMARY` client-side (`0` calls); `POST /summary` upfront Rupiah/note validation (`0` calls) + `409` detail-conflict message; date-switch race discarding stale data & stale `500` (`Completer`); `Completer<void>` single-flight & disposal safety. | Distinguishes `NO_SPENDING` (confirmed Rp0) from `UNKNOWN`/`INCOMPLETE` (unconfirmed, not Rp0); renders `DAILY_SUMMARY` read-only with untruncated Rupiah and zero Edit/Delete buttons; `404` unavailable-date empty state; `320 × 640 dp` (`takeException() == null`, `>= 44 dp` targets). |
| `test/features/profile/onboarding_settings_security_test.dart` *(Modified — additive)* | Preserves all 9 existing onboarding tests verbatim; adds Settings profile update + mandatory `consentController.refresh()` (`'17-18'` missing guardian → `isSatisfied == false`; failed refresh `500` → fail-closed); period CRUD (`409` overlap, `204` delete, `422` FK constraint `23503` guidance); category CRUD (`204` soft deactivate, `403` system category); race, `Completer<void>` single-flight, and disposal safety. | Settings widget renders profile/periods/categories, displays under-18 guardian notice when selecting `'17-18'`, triggers fail-closed redirect to `/app/onboarding` on `'17-18'` save without guardian consent; `320 × 640 dp` (`takeException() == null`, dropdown open/close, `>= 44 dp` targets, untruncated Rupiah). |
| `test/app/router_test.dart` *(or `stage2b_router_test.dart` — Stage 2B-4)* | Preserves all 14 existing tests verbatim. | Signed-in satisfied user navigates to `/app/budgets`, `/app/tracking`, `/app/settings` rendering real Stage 2B pages; `financialApi == null` preserves `_StageOneRouteSlot` fallback; Settings `'17-18'` change without guardian consent redirects to `/app/onboarding`. |

All non-2xx mocked API errors across all Stage 2B tests **must** use a local `_errorResponse({statusCode, errorCode, message})` helper emitting `'success': false` and canonical backend `error_code`/`message` strings; single-flight tests **must** use `Completer<void>` (never `Future.delayed`).

---

## 12. Validation Strategy (Policy 1 — Future Authorized Execution Only)

For each authorized Stage 2B sub-stage (2B-1 through 2B-4):

| Step | Owner | Environment | Exact Validation Action |
|---|---|---|---|
| 1 | Antigravity | Standard Terminal Sandbox (`BypassSandbox: false`) | `dart format` strictly on the files authorized for that sub-stage. |
| 2 | Antigravity | Standard Terminal Sandbox (`BypassSandbox: false`) | Read-only `dart format --output=none --set-exit-if-changed lib test` (stop immediately if any unauthorized file needs formatting). |
| 3 | Antigravity | Standard Terminal Sandbox (`BypassSandbox: false`) | `dart analyze` (must exit `0`, `No issues found!`). |
| 4 | Antigravity | Standard Terminal Sandbox (`BypassSandbox: false`) | Read-only `git status --short -uall -- lib test` and `git diff --stat -- lib test` scope audit; hand off report. |
| 5 | **Owner** | **Host PowerShell** | Execute `flutter test --no-pub` and provide the complete discovered test count and pass/fail/skip output (never run `flutter test` inside the sandbox; never use `BypassSandbox: true`). |

---

## 13. Stage Boundaries and Acceptance Criteria

| Sub-Stage | Scope | Entry Gate | Exit / Acceptance Criteria |
|---|---|---|---|
| **2B-1** | Budgets (`/app/budgets`) | Owner approves Plan + authorizes 2B-1 | `budgets_controller.dart`, `budgets_page.dart`, `budgets_page_test.dart` pass sandbox format/analyze (`0` issues) and owner Host PowerShell `flutter test --no-pub` (100% pass, `0` skipped/weakened). |
| **2B-2** | Tracking (`/app/tracking`) | 2B-1 verified + owner authorizes 2B-2 | `tracking_controller.dart`, `tracking_page.dart`, `tracking_page_test.dart` pass sandbox format/analyze and owner Host PowerShell `flutter test --no-pub` (100% pass). |
| **2B-3** | Settings (`/app/settings`) | 2B-2 verified + owner authorizes 2B-3 | `settings_controller.dart`, `settings_page.dart`, updated `onboarding_settings_security_test.dart` pass sandbox format/analyze and owner Host PowerShell `flutter test --no-pub` (100% pass, all 9 onboarding tests intact). |
| **2B-4** | Router Wiring + `CP-05` Prep | 2B-3 verified + owner authorizes 2B-4 | `router.dart` wired cleanly + router tests pass; zero live-API `_StageOneRouteSlot` placeholders remain; 100% of discovered tests pass in Host PowerShell; ready for `CP-05` review & optional debug APK build. |

---

## 14. Known Risks, Dependencies, and Deferred Items

### Open Owner Decisions to Confirm Before Authorizing Implementation
1. **Stage 2B-4 Router Test File Placement:** Confirm whether additive Stage 2B router tests should extend `test/app/router_test.dart` (preserving all 14 existing tests) OR live in a new `test/app/stage2b_router_test.dart` to keep `router_test.dart` completely unmodified.
2. **Period `opening_balance` Sign Policy in Settings UI:** Backend `PeriodCreate`/`PeriodUpdate` accepts `StrictInt` (including negative values), while Onboarding validates `opening_balance >= 0` (`allowZero: true`). Confirm whether Settings should match Onboarding (`allowZero: true`, non-negative Rupiah) or also allow negative opening balances.
3. **Sub-Stage Execution Cadence:** Confirm whether to authorize Stages 2B-1, 2B-2, 2B-3, and 2B-4 sequentially one by one (recommended for smallest reviewable diffs) or grouped.

### Known Risks
- **System vs. Custom Category UX (`GET /api/v1/categories`):** Without `is_system` in the OpenAPI `Category` schema, Edit/Deactivate actions appear on all categories and rely on backend `403 FORBIDDEN` rejection for system categories (matching Next.js). Mitigated by an explicit read-only info note and supportive `403` error copy.
- **Period `422` FK Error Disambiguation:** Backend maps SQLSTATE `23503` to `422 VALIDATION_ERROR` (`"Referenced resource is invalid"`). On `DELETE /api/v1/periods/{id}`, the only valid cause of `422` is child FK references, so `SettingsController` can safely translate `422` on period deletion into specific Indonesian guidance recommending `CLOSED`/`ARCHIVED`.
- **Narrow-Viewport (`320 × 640 dp`) Multi-Control Cards:** Cards with title + badge + edit/delete `IconButton`s can overflow horizontally if title text is not `Expanded` or actions are not wrapped cleanly. Mitigated by enforcing `Expanded` on titles, `Wrap` where needed, untruncated Rupiah amounts, and mandatory `320 × 640 dp` widget tests in every sub-stage.

### Preserved Governance & Deferred Items
- Stage 2A verification is **closed** (`VERIFICATION_CLOSED`).
- Stage 2B is **ready for planning** (`READY_FOR_STAGE_2B_PLANNING`); **implementation is NOT authorized**.
- Overall `PH-02G` / `CP-05` remains **OPEN** until Stage 2B completes.
- Physical Android device UAT remains **deferred**.
- Under-18 institutional/legal validation (`P11-D08`) remains **mandatory before any real-user pilot**.
- Git baseline attribution remains limited by the uncommitted multi-phase working tree (`HEAD = 72a8537`, `P11-O07` not authorized).
- `P11-O05` ledger inconsistency in Plan 011 (`L536`) remains deferred to authorized governance/closeout work (`PH-02H`).
- Plan 011 and `docs/DEVELOPMENT_ROADMAP.md` remain untouched under this task.

---

## 15. Explicit Implementation Authorization Gate

**STOP — IMPLEMENTATION IS NOT AUTHORIZED.**

No code, test, formatting, analysis, or Git write operation may be executed under this plan until the project owner explicitly approves:
1. **Plan ID & Revision:** `PH-02G-Stage-2B` — `Revision 1` (`plans/PH-02G-stage-2B-execution-plan-revision-1.md`).
2. **Decisions on Section 14 items #1–#3** (router test file placement, opening balance non-negative vs. signed policy, and which sub-stage(s) to authorize first).
3. **Explicit authorization scope** confirming exact permitted files and Policy 1 sandbox constraints (`BypassSandbox: false`).
