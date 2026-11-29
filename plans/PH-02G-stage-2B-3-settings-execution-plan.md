# SAKUVA — PH-02G Stage 2B-3 Execution Plan: Settings — Profile, Periods & Categories (`/app/settings`) — Revision 1

## 1. Plan Metadata and Revision History

- **Plan ID:** `PH-02G-Stage-2B-3`
- **Revision:** `Revision 1`
- **Governing Parent Plan:** [plans/PH-02G-stage-2B-execution-plan-revision-4.md](file:///D:/Flutter/sakuva/plans/PH-02G-stage-2B-execution-plan-revision-4.md) (Approved)
- **Prior Verified Stages:**
  - Stage 2B-1 Budget Management ([PH-02G-stage-2B-1-budget-verification-closeout-report.md](file:///D:/Flutter/sakuva/plans/PH-02G-stage-2B-1-budget-verification-closeout-report.md), `VERIFIED — READY FOR FORMAL STAGE 2B-1 CLOSURE`, `96` tests)
  - Stage 2B-2 Daily Tracking & Daily Summary ([PH-02G-stage-2B-2-daily-tracking-verification-closeout-report.md](file:///D:/Flutter/sakuva/plans/PH-02G-stage-2B-2-daily-tracking-verification-closeout-report.md), `VERIFIED — READY FOR FORMAL STAGE 2B-2 CLOSURE`, owner Host PowerShell `00:10 +119: All tests passed!`)
- **Stage:** `2B-3`
- **Target Route:** `/app/settings`
- **Planning Status:** `PREPARED — PENDING OWNER REVIEW`
- **Implementation Authorization:** `NOT GRANTED`
- **Sequential Cadence:** `Stage 2B-1 → Stage 2B-2 → Stage 2B-3 → Stage 2B-4` (**Stage 2B-3 and Stage 2B-4 remain unauthorized**)
- **Project Root:** `D:\Flutter\sakuva`
- **Created:** `2026-11-25`

### Revision History

| Revision | Date | Summary of Changes |
|---|---|---|
| **Revision 1** | `2026-11-25` | Initial detailed Stage 2B-3 execution plan verified directly against repository source (`consent_gate.dart`, `onboarding_controller.dart`, `sakuva_financial_api.dart`, `financial_models.dart`, `rupiah_formatter.dart`, `router.dart`, backend schemas, and `onboarding_settings_security_test.dart`), incorporating Parent Plan Revision 4's app-scoped consent-refresh security contract (Cases A–D), P2 2-loader pagination, P1 disposal rules, and Stage 2B-1's dedicated `StatefulWidget` dialog lifecycle pattern. |

---

## 2. Objective and Authorization Boundary

### Objective
Deliver `/app/settings` functionality for SAKUVA Flutter covering:
1. **Profile & Consent Management:** Viewing and updating `display_name`, `education_level`, and `age_group` with mandatory unconditional app-scoped `ConsentGateController.refresh()` after every confirmed `200 PUT /api/v1/profile` (including after `SettingsController` disposal) and fail-closed under-18 guardian enforcement.
2. **Financial Periods CRUD:** Bounded multi-page listing, creation, editing (including `ACTIVE`/`CLOSED`/`ARCHIVED` status), non-negative integer Rupiah `opening_balance` (`allowZero: true, allowNegative: false`), `409` overlap handling, and `204`/`422` (`ON DELETE NO ACTION`) period deletion with close/archive guidance.
3. **Transaction Categories CRUD:** Bounded multi-page listing, creation, editing, soft deactivation (`DELETE` `204`), `1–100` char name validation, and `403 FORBIDDEN` system-category protection without inventing missing DTO fields.

### Strict Authorization Boundary
- This document is a **planning artifact only**. Creating this plan does **not** authorize implementation of Stage 2B-3.
- **Stage 2B-4 (`lib/app/router.dart` integration and `test/app/stage2b_router_test.dart`) remains strictly unauthorized** and excluded from Stage 2B-3.

---

## 3. Governing References and Verified Assumptions

All symbols, signatures, and constraints below were directly verified in current repository source (not assumed solely from Parent Plan text):

| Area | Verified Source Location | Confirmed Declarations & Behavior |
|---|---|---|
| **Parent Plan Revision 4** | [PH-02G-stage-2B-execution-plan-revision-4.md](file:///D:/Flutter/sakuva/plans/PH-02G-stage-2B-execution-plan-revision-4.md) (`§3, §6, §8, §9, §10, §11, §12, §13, §14, §15`) | Exact 4-file Stage 2B-3 boundary, Revision 4 app-scoped consent refresh exception (Cases A–D), P1 disposal rules for period/category writes, P2 2-loader pagination (`periods`, `categories`), non-negative opening balance (`allowZero: true, allowNegative: false`), Policy 1 validation. |
| **`ConsentGateController` & Under-18 Helpers** | [consent_gate.dart](file:///D:/Flutter/sakuva/lib/features/profile/consent_gate.dart#L11-L375) | `ConsentGateController(this._api)` is root-scoped in `main.dart:34` (never disposed by pages). `Future<ConsentGateStatus> refresh()` guards entry and every post-`await` path with `_disposed` / `_requestId` (`L218–L223`, `L233`, `L270`, `L320`, `L363–L367`) and catches all API/parse exceptions internally via `_finishFailClosed(...)` (never throws unhandled exceptions). `isSatisfied` is `phase == ConsentLoadPhase.loaded && gate.isSatisfied`. Exports `isUnder18AgeGroup(String?)`, `kUnder18PolicyValidationNote`, and `ConsentGateFailureReason` (`profileMissing`, `consentMissing`, `apiError`, `invalidData`, `truncatedHistory`). |
| **Onboarding Constants & Path Verification** | [onboarding_controller.dart](file:///D:/Flutter/sakuva/lib/features/profile/onboarding_controller.dart#L9-L21) | Exports `OnboardingOption`, `kOnboardingAgeGroupOptions` (`'17-18'`, `'19-20'`, `'21+'`), and `kOnboardingEducationOptions` (`'SMA/SMK'`, `'Mahasiswa'`, `'Lainnya'`). *Repository path note:* Onboarding files live under `lib/features/profile/` (there is no separate `lib/features/onboarding/` or `test/features/onboarding/` directory), matching Parent Plan Revision 4 Section 3. |
| **Stage 1 API & Models** | [sakuva_financial_api.dart](file:///D:/Flutter/sakuva/lib/features/financial/data/sakuva_financial_api.dart#L22-L203), [financial_models.dart](file:///D:/Flutter/sakuva/lib/features/financial/models/financial_models.dart#L101-L220) | All 10 required API methods already exist verbatim: `getProfile`, `updateProfile`, `listPeriods`, `createPeriod`, `updatePeriod` (omits null `status`), `deletePeriod` (`204`), `listCategories`, `createCategory`, `updateCategory` (omits null `isActive`), `deleteCategory` (`204`). `UserProfile` fields (`displayName`, `educationLevel`, `ageGroup`) are `String?`. `FinancialCategory` contains only `{id, name, transactionType, isActive}` (no `user_id`/`is_system`). Zero Stage 1 edits needed. |
| **`RupiahFormatter`** | [rupiah_formatter.dart](file:///D:/Flutter/sakuva/lib/core/format/rupiah_formatter.dart#L15-L77) | `RupiahFormatter.parse(raw, allowZero: true, allowNegative: false)` accepts `'0'` and positive grouped/plain Rupiah (`'500.000'`, `'Rp 500000'`), and returns `null` for negatives (`'-5000'`), decimals (`'100.5'`, `'100,5'`), empty, or non-numeric strings. |
| **Backend Schemas & Error Mapping** | [profile.py](file:///D:/Flutter/sakuva/backend/app/schemas/profile.py#L21-L39), [periods.py](file:///D:/Flutter/sakuva/backend/app/schemas/periods.py#L11-L91), [categories.py](file:///D:/Flutter/sakuva/backend/app/schemas/categories.py#L10-L60), [errors.py](file:///D:/Flutter/sakuva/backend/app/core/errors.py#L133-L143) | Profile text fields: non-blank `<= 120` chars. Period `name`: non-blank `<= 120` chars; `end_date >= start_date`; `status` ∈ `{'ACTIVE', 'CLOSED', 'ARCHIVED'}`; `409` on overlap (`23P01`); `DELETE` returns `204` if unlinked or `422 VALIDATION_ERROR` (`23503`, `ON DELETE NO ACTION`) if linked rows exist. Category `name`: non-blank `<= 100` chars; `transaction_type` ∈ `{'INCOME', 'EXPENSE'}`; `DELETE` returns `204` soft deactivation (`is_active = false`); system category mutation returns `403 FORBIDDEN`. |
| **Router Consent Redirect** | [router.dart](file:///D:/Flutter/sakuva/lib/app/router.dart#L244-L369) | `createAppRouter` merges `[session, consentController]` as `refreshListenable`. When `consentController.refresh()` updates `gate.failureReason` to `consentMissing`, `consentRedirect` automatically redirects signed-in users to `/app/onboarding` with `NavigationBar` hidden; when `apiError`/`invalidData`/`truncatedHistory`, `_AppShellScaffold` blocks protected content fail-closed with `'Coba Lagi'`. `/app/settings` currently stays on `_StageOneRouteSlot` until Stage 2B-4. |
| **Existing Security Test Baseline** | [onboarding_settings_security_test.dart](file:///D:/Flutter/sakuva/test/features/profile/onboarding_settings_security_test.dart#L1-L946) | Contains **exact `9` existing Stage 2A onboarding tests** (`2` `OnboardingPage` widget tests + `7` `OnboardingController` unit tests) plus shared local helpers (`_jsonResponse`, `_errorResponse`, `_profileData`, `_consentData`, `_buildApi`). All `9` existing tests must remain completely unmodified. |
| **Next.js Portal Reference** | [frontend/app/(user)/settings/page.tsx](file:///D:/Flutter/sakuva/frontend/app/(user)/settings/page.tsx#L83-L350) | Confirms supportive Indonesian copy across Profile, Financial Periods, and Transaction Categories, explicit under-18 guardian onboarding notice, non-overlap period copy, and system-category read-only handling. |

**Discrepancies Found Against Parent Plan Revision 4:** **None.** Every Stage 2B-3 assumption in Parent Plan Revision 4 matches the live repository source verbatim.

---

## 4. Exact File Inventory and Exclusions

### Authorized Implementation Scope (Exactly 4 Files — Only After Owner Approval)

| # | File Path | Action | Scope Constraint |
|---|---|---|---|
| 1 | `lib/features/profile/settings_controller.dart` | **CREATE** | `SettingsController` (Profile, Periods, Categories, P2 2-loader pagination, Revision 4 consent-refresh invariant, P1 disposal for period/category writes). |
| 2 | `lib/features/profile/settings_page.dart` | **CREATE** | `SettingsPage` Material 3 UI (Profile & Consent, Financial Periods, Transaction Categories) + dedicated private `_PeriodDialog` and `_CategoryDialog` `StatefulWidget`s. |
| 3 | `test/features/profile/settings_page_test.dart` | **CREATE** | Settings controller CRUD, P2 2-loader pagination (4 dimensions each), P1 disposal for period/category writes, 3-outcome contract, stale read races, single-flight `Completer`, widget dialogs/forms, lifecycle, and `320 × 640 dp` responsive tests. |
| 4 | `test/features/profile/onboarding_settings_security_test.dart` | **MODIFY ADDITIVELY** | Preserve all **9** existing Stage 2A onboarding tests verbatim; append Settings consent security tests (including Revision 4 Cases A–D, `'17-18'` fail-closed `GoRouter` redirect, `422` period FK protection, and `403` system-category protection). |

### Explicitly Excluded Files (MUST NOT Be Created or Modified)
- `lib/app/router.dart` and `test/app/router_test.dart` (Stage 2B-4 only; `test/app/stage2b_router_test.dart` remains absent).
- All Stage 1, Stage 2A, Stage 2B-1, and Stage 2B-2 source and test files (including `consent_gate.dart`, `onboarding_controller.dart`, `onboarding_page.dart`, `sakuva_financial_api.dart`, `financial_models.dart`, `rupiah_formatter.dart`, `api_error.dart`, `sakuva_theme.dart`, `lib/features/budgets/*`, `lib/features/tracking/*`).
- `pubspec.yaml`, `pubspec.lock` (zero new dependencies).
- `backend/`, `frontend/`, `supabase/`, `contracts/`, `plans/011-ph02-core-financial-management.md`, `plans/PH-02G-stage-2B-execution-plan-revision-{1,2,3,4}.md`, and `docs/DEVELOPMENT_ROADMAP.md`.
- Git staging, commits, pushes, resets, or history modifications.

---

## 5. Existing Architecture and Reusable Patterns

Stage 2B-3 will follow the established Stage 2A / 2B-1 / 2B-2 conventions without introducing cross-feature speculative abstractions or new dependencies:

1. **`ChangeNotifier` + `required this._api`:** Matching `BudgetsController` and `TrackingController` (Dart `^3.13.2` private named initializing formals).
2. **Independent monotonic read-generation counters:** Separate `_profileLoadId`, `_periodsLoadId`, and `_categoriesLoadId` counters guard read streams only and never discard confirmed mutation results.
3. **Bounded multi-page pagination helper (P2):** Private `_fetchAllPages<T>` (`pageSize = 100`, `kMaxReferencePages = 10`) modeled directly on `BudgetsController._fetchAllPages` — deduplicates by stable ID, stops early on `< 100`, sets explicit `isPeriodsTruncated` / `isCategoriesTruncated` flags on page-10 full batch, checks `_disposed || requestId != _streamLoadId` after every `await`, and fails closed on any page `>= 2` error without silently presenting partial pages as complete.
4. **Dedicated `StatefulWidget` modal dialogs (Stage 2B-1 Remediation Pattern):** Both Period Create/Edit (`_PeriodDialog` → immutable value-only `_PeriodDialogResult`) and Category Create/Edit (`_CategoryDialog` → immutable value-only `_CategoryDialogResult`) own their `TextEditingController`s exclusively inside their `State.initState()` / `State.dispose()` and capture text snapshots before `Navigator.of(context).pop(result)` — completely preventing post-disposal `TextEditingController` exceptions during route exit transitions.
5. **Canonical Dropdown Presentation:** Every `DropdownButtonFormField` uses `isExpanded: true`, `initialValue:`, and `selectedItemBuilder` derived from the exact same option list as `items` (single-line ellipsis on collapsed label only; full text in popup items).
6. **Page-Owned vs. Injected Controller Lifecycle:** `SettingsPage` accepts optional `SettingsController? controller` (initialized once if `!hasInitialized`, never disposed on unmount) or creates/disposes `_ownedController` in `initState` / `didUpdateWidget` / `dispose`.

---

## 6. `SettingsController` Implementation Tasks

- **Target File:** `lib/features/profile/settings_controller.dart`
- **Dependencies:** `SakuvaFinancialApi`, app-scoped `ConsentGateController`, `UserProfile`, `FinancialPeriod`, `FinancialCategory`, `CategoryTransactionType`, `RupiahFormatter`, `formatApiErrorMessage`, `isUnder18AgeGroup`, `ConsentGateFailureReason`.
- **Corresponding Tests:** `test/features/profile/settings_page_test.dart` and additive section of `test/features/profile/onboarding_settings_security_test.dart`.

### Task 6.1 — State, Constants, and Read Loaders (`loadInitial`, `loadProfile`, `loadPeriods`, `loadCategories`, `refresh`)
- **Constants:** `kSettingsPageSize = 100`, `kMaxReferencePages = 10`, `kSettingsPeriodStatuses = <String>['ACTIVE', 'CLOSED', 'ARCHIVED']`, `_kCanonicalAgeGroupValues = <String>{'17-18', '19-20', '21+'}`, `_kMaxProfileOrPeriodNameLength = 120`, `_kMaxCategoryNameLength = 100`.
- **Constructor:** `SettingsController({required this._api, required this._consentController})`.
- **Exposed State:**
  - `hasInitialized`, `profile`, `periods`, `categories`
  - `isPeriodsTruncated`, `isCategoriesTruncated`, `hasTruncatedData`
  - `isLoadingProfile`, `isLoadingPeriods`, `isLoadingCategories`
  - `profileErrorMessage`, `periodsErrorMessage`, `categoriesErrorMessage`
  - `isSubmitting`, `mutationErrorMessage`, `mutationSuccessMessage`, `refreshWarningMessage`, `needsRefresh`, `requiresGuardianOnboarding`
  - `hasAcceptedGuardianAcknowledgement` (delegates to `_consentController.gate.hasAcceptedGuardianAcknowledgement`)
- **Loaders:**
  - `loadProfile()`: monotonic `_profileLoadId`; fetches `_api.getProfile()`; discards stale/disposed results & errors.
  - `loadPeriods()`: monotonic `_periodsLoadId`; uses `_fetchAllPages<FinancialPeriod>` (`pageSize = 100`, `kMaxReferencePages = 10`, deduplicated by `period.id`); returns internal outcome (`succeeded`, `failed`, `superseded`) for mutation follow-up coordination; sets `isPeriodsTruncated` on 10 full pages; fails closed on any page `>= 2` error without committing partial pages.
  - `loadCategories()`: monotonic `_categoriesLoadId`; uses `_fetchAllPages<FinancialCategory>` (`pageSize = 100`, `kMaxReferencePages = 10`, deduplicated by `category.id`); returns internal outcome (`succeeded`, `failed`, `superseded`); sets `isCategoriesTruncated` on 10 full pages; fails closed on any page `>= 2` error without committing partial pages.
  - `loadInitial()` sets `_hasInitialized = true` and runs `Future.wait([loadProfile(), loadPeriods(), loadCategories()])`.
  - `refresh()` runs `Future.wait([loadProfile(), loadPeriods(), loadCategories()])` (never blocked by `_isSubmitting`).
  - `dispose()` sets `_disposed = true`, increments `_profileLoadId`, `_periodsLoadId`, and `_categoriesLoadId`, and calls `super.dispose()` (**never** disposes `_consentController`!).

### Task 6.2 — Profile Update & Mandatory App-Scoped Consent Refresh (`updateProfile`)
- **Upfront Validation (`0` HTTP calls):**
  - `displayName`: trimmed non-empty, `<= 120` chars.
  - `educationLevel`: trimmed non-empty, `<= 120` chars.
  - `ageGroup`: trimmed value must be in `{'17-18', '19-20', '21+'}`.
- **Single-Flight & Execution:** Enforces `_disposed || _isSubmitting` guard; calls `await _api.updateProfile(...)`; executes exact Revision 4 consent security contract detailed in Section 8 below.

### Task 6.3 — Financial Periods CRUD (`createPeriod`, `updatePeriod`, `deletePeriod`)
- **Upfront Validation (`0` HTTP calls):**
  - `name`: trimmed non-empty, `<= 120` chars.
  - `startDate`, `endDate`: strict calendar `YYYY-MM-DD` validation (rejecting impossible dates like `2026-02-30`), and `endDate >= startDate`.
  - `openingBalanceInput`: **strictly `RupiahFormatter.parse(openingBalanceInput, allowZero: true, allowNegative: false)`** for BOTH `createPeriod` and `updatePeriod` (`'0'` accepted; negative and decimal values rejected upfront with `0` HTTP calls).
  - `updatePeriod` `status` (when non-null): normalized uppercase must be in `{'ACTIVE', 'CLOSED', 'ARCHIVED'}`.
  - `periodId` (on update/delete): non-blank.
- **Error Mapping:**
  - `409 CONFLICT` (overlap `23P01`) → surfaced cleanly via `formatApiErrorMessage`.
  - `deletePeriod` `422 VALIDATION_ERROR` (verified PostgreSQL `23503` `ON DELETE NO ACTION` when linked records exist) → surfaces supportive Indonesian guidance: `'Periode ini tidak dapat dihapus karena masih memiliki data transaksi, anggaran, atau tracking terkait. Ubah status periode menjadi CLOSED atau ARCHIVED sebagai gantinya.'`
- **Standard P1 Disposal & 3-Outcome Contract (NO consent refresh):**
  - On confirmed `201`/`200`/`204`: `persisted = true`. If `_disposed` → return `true` immediately with **`0` follow-up `GET /periods` calls** and **`0` post-disposal notifications/state mutations**.
  - If alive: invalidate older period reads (`_periodsLoadId += 1`) before reloading `loadPeriods()`. If reload fails while alive → return `true`, keep `mutationSuccessMessage`, set `needsRefresh = true` + `refreshWarningMessage` (`'Muat Ulang'`), keep `mutationErrorMessage == null` (no optimistic row fabrication). If disposed during reload → return `true`, `0` post-disposal notifications.
  - If write fails/ambiguous (`persisted == false`): return `false` (`0` post-disposal notifications if disposed; sets `mutationErrorMessage` if alive).

### Task 6.4 — Transaction Categories CRUD (`createCategory`, `updateCategory`, `deactivateCategory`)
- **Upfront Validation (`0` HTTP calls):**
  - `name`: trimmed non-empty, `<= 100` chars (verified in `backend/app/schemas/categories.py:32,51`).
  - `transactionType`: `CategoryTransactionType.income` or `CategoryTransactionType.expense`.
  - `categoryId` (on update/deactivate): non-blank.
- **API Calls:**
  - `createCategory` → `_api.createCategory(name: trimmedName, transactionType: transactionType)` (`201`).
  - `updateCategory` → `_api.updateCategory(categoryId: id, name: trimmedName, transactionType: transactionType, isActive: isActive)` (`200`, omitting null `isActive`).
  - `deactivateCategory` → `_api.deleteCategory(id)` (`204`, soft deactivation `is_active = false`).
- **System-Category Restriction (`403 FORBIDDEN`):**
  - Does **not** infer system ownership from non-existent DTO fields.
  - When `PUT` or `DELETE` returns `SakuvaApiException` with `statusCode == 403`, surfaces `'Kategori bawaan sistem tidak dapat diubah atau dinonaktifkan.'` without mutating `_categories`.
- **Standard P1 Disposal & 3-Outcome Contract (NO consent refresh):** Identical to Task 6.3 (`_categoriesLoadId += 1` + `loadCategories()` only when alive after confirmed write; `0` follow-up `GET`s on disposal during pending write).

---

## 7. `SettingsPage` Implementation Tasks

- **Target File:** `lib/features/profile/settings_page.dart`
- **Dependencies:** `SettingsController`, `SakuvaFinancialApi`, `ConsentGateController`, `FinancialPeriod`, `FinancialCategory`, `CategoryTransactionType`, `RupiahFormatter`, `isUnder18AgeGroup`, `kUnder18PolicyValidationNote`, `kOnboardingAgeGroupOptions`, `kOnboardingEducationOptions`, `GoRouter`.
- **Corresponding Tests:** `test/features/profile/settings_page_test.dart` and `test/features/profile/onboarding_settings_security_test.dart`.

### Task 7.1 — Page Lifecycle & Profile Form State
- `SettingsPage extends StatefulWidget` with `required this.api`, `required this.consentController`, optional `this.controller`, optional `this.onNavigateToOnboarding`.
- `_SettingsPageState` owns `_displayNameController` (`TextEditingController`, disposed in `dispose()`), `_educationLevel`, `_ageGroup`, and `_hydratedProfileKey` (hydrating profile fields once when `profile` loads without overwriting user edits).
- Uses canonical dropdowns from `kOnboardingEducationOptions` and `kOnboardingAgeGroupOptions` with `isExpanded: true` and `selectedItemBuilder` (collapsed single-line ellipsis only; full popup items).

### Task 7.2 — Header, Banners, and Section 1 (Profil & Persetujuan)
- Header `Row`: `Expanded(child: Text('Pengaturan', ...))` + `>= 44 dp` refresh `IconButton` (`Key('settings_refresh_button')`, enabled during `isSubmitting`).
- Status banners: `mutationErrorMessage`, `mutationSuccessMessage`, `refreshWarningMessage` (with `>= 44 dp` `'Muat Ulang'` button), `hasTruncatedData` notice, and section error retry banners (`'Coba Lagi'`).
- Section 1 Card (`Key('settings_profile_section')`):
  - `display_name` `TextField` (`Key('settings_display_name_input')`), `education_level` `DropdownButtonFormField<String>` (`Key('settings_education_dropdown')`), `age_group` `DropdownButtonFormField<String>` (`Key('settings_age_group_dropdown')`).
  - Whenever `isUnder18AgeGroup(_ageGroup)` is `true` and `!_activeController.hasAcceptedGuardianAcknowledgement`, displays inline notice containing `kUnder18PolicyValidationNote` (`Key('settings_under18_notice')`) and `>= 44 dp` `'Buka Onboarding'` button (`Key('settings_go_onboarding_button')`).
  - Full-width `48 dp` `'Simpan Profil'` `FilledButton` (`Key('settings_save_profile_button')`, disabled while `isSubmitting`).

### Task 7.3 — Section 2 (Periode Keuangan) & Dedicated `_PeriodDialog`
- Section 2 Card (`Key('settings_periods_section')`):
  - Full-width `48 dp` `'Tambah Periode'` `FilledButton.icon` (`Key('settings_add_period_button')`).
  - Flat period items (no unnecessary nested cards): `Expanded` period name, status text/badge (`ACTIVE`/`CLOSED`/`ARCHIVED`), date range (`startDate – endDate`), complete untruncated `RupiahFormatter.format(period.openingBalance)`, and `>= 44 dp` Edit (`Key('settings_edit_period_${period.id}')`) & Delete (`Key('settings_delete_period_${period.id}')`) `IconButton`s.
- **Dedicated Private `_PeriodDialog extends StatefulWidget` + immutable `_PeriodDialogResult`:**
  - Owns `_nameController`, `_startDateController`, `_endDateController`, `_openingBalanceController` inside `_PeriodDialogState` (`initState`/`dispose`).
  - When editing (`isEditing == true`), includes status `DropdownButtonFormField<String>` (`Key('period_dialog_status')`, `isExpanded: true`, canonical `kSettingsPeriodStatuses` + `selectedItemBuilder`).
  - Captures immutable value-only `_PeriodDialogResult(name, startDate, endDate, openingBalanceInput, status)` before `Navigator.of(context).pop(result)`.
- **Period Delete Confirmation `AlertDialog`:**
  - Explicitly and accurately states: deletion is permanent for periods without linked records, and the server blocks deletion (`ON DELETE NO ACTION`) if linked transactions, budgets, or tracking records exist — recommending `CLOSED` or `ARCHIVED` instead (never claiming cascade delete).

### Task 7.4 — Section 3 (Kategori Transaksi) & Dedicated `_CategoryDialog`
- Section 3 Card (`Key('settings_categories_section')`):
  - Clear informational note explaining that system default categories are read-only and protected by the server.
  - Full-width `48 dp` `'Tambah Kategori'` `FilledButton.icon` (`Key('settings_add_category_button')`).
  - Flat category items: `Expanded` category name, type & active status text (`Pengeluaran`/`Pemasukan`, `Aktif`/`Nonaktif`), `>= 44 dp` Edit (`Key('settings_edit_category_${category.id}')`) and Deactivate (`Key('settings_deactivate_category_${category.id}')`) actions with confirmation dialog (`'Nonaktifkan Kategori'`).
- **Dedicated Private `_CategoryDialog extends StatefulWidget` + immutable `_CategoryDialogResult`:**
  - Owns `_nameController` and `_transactionType` (plus `_isActive` toggle when editing) inside `_CategoryDialogState` (`initState`/`dispose`).
  - Type `DropdownButtonFormField<CategoryTransactionType>` uses `isExpanded: true` + canonical `selectedItemBuilder`.
  - Captures immutable value-only `_CategoryDialogResult(name, transactionType, isActive)` before `Navigator.of(context).pop(result)`.

---

## 8. Mandatory Consent Security Invariant and Cases A–D (Parent Plan Revision 4)

This is the highest-priority security contract for Stage 2B-3:

1. **Ownership Boundary:** `ConsentGateController` is created once in `lib/main.dart:34` (application-scoped) and injected into `SettingsPage` / `SettingsController`. `SettingsController.dispose()` **never** disposes `_consentController`.
2. **Unconditional App-Scoped Refresh After Confirmed `200 PUT /profile`:**
   - Whenever `_api.updateProfile(...)` returns confirmed `200` (`persisted = true`), `SettingsController.updateProfile()` **MUST** execute `await _consentController.refresh()` — **even if `SettingsController` was already disposed while `PUT /profile` was pending**.
   - **Never** execute `_consentController.refresh()` when `PUT /profile` failed or had an unconfirmed outcome (`persisted == false`).
3. **Strict Isolation of Disposed `SettingsController`:**
   - If `_disposed == true` before or during `await _consentController.refresh()`, `SettingsController` performs **zero** state mutations and **zero** `notifyListeners()` calls, and returns **`true`** (preserving the confirmed profile write).
4. **Fail-Closed Guarantee on Refresh Failure or Missing Guardian Consent:**
   - If `_consentController.refresh()` finishes with `consentMissing` (e.g., `age_group` → `'17-18'` without accepted `guardian_acknowledgement`), `ConsentGateController.isSatisfied` becomes `false` and `GoRouter`'s `consentRedirect` redirects to `/app/onboarding` with `NavigationBar` hidden — even if the user switched tabs away from Settings mid-flight!
   - If `_consentController.refresh()` fails (`apiError`, `invalidData`, `truncatedHistory`), `ConsentGateController` finishes strictly fail-closed (`isSatisfied == false`), while alive `SettingsController` still returns `true`, confirms profile persistence (`mutationSuccessMessage != null`), sets `needsRefresh = true` + `refreshWarningMessage`, and keeps `mutationErrorMessage == null`.

### Mandatory Deterministic `Completer` Security Test Cases (Cases A–D)

| Case | Setup (`Completer`-Synchronized, Zero `Future.delayed`) | Mandatory Assertions |
|---|---|---|
| **Case A — Disposed while `PUT /profile` pending (`200` succeeds)** | Start `updateProfile(ageGroup: '17-18', ...)` → wait `putReached.future` → `settingsController.dispose()` (keeping root `consentController` alive!) → complete `PUT` with `200` (`age_group: '17-18'`, no `guardian_acknowledgement` on server). | `updateProfile()` returns **`true`**; `consentController.refresh()` is invoked **exactly once**; `consentController.isSatisfied == false` (`failureReason == consentMissing`); **`0`** post-disposal `SettingsController` state mutations or `notifyListeners()`. |
| **Case B — Confirmed `PUT` + disposed + `consentController.refresh()` fails** | Confirm `PUT /profile` `200` → dispose `settingsController` before/during `consentController.refresh()` → make refresh fail (`500 apiError` / network / truncated). | `updateProfile()` returns **`true`**; app-scoped `consentController.isSatisfied == false` (fail-closed); **`0`** post-disposal `SettingsController` state mutations or `notifyListeners()`. |
| **Case C — Confirmed `PUT` + disposed + `consentController.refresh()` succeeds** | Confirm `PUT /profile` `200` → dispose `settingsController` before `consentController.refresh()` completes → complete refresh with valid satisfied consent. | `updateProfile()` returns **`true`**; app-scoped `consentController.isSatisfied == true`; **`0`** post-disposal `SettingsController` state mutations or `notifyListeners()`. |
| **Case D — `PUT /profile` fails or unconfirmed (alive AND disposed)** | Make `PUT /profile` fail (`500`, `422`, and `http.ClientException` network drop), tested both while alive and while disposed during pending `PUT`. | `updateProfile()` returns **`false`**; **`0`** calls to `consentController.refresh()`; **`0`** post-disposal `SettingsController` notifications/state mutations when disposed. |

---

## 9. Detailed Test Matrix

All non-2xx mocks use local `_errorResponse({statusCode, errorCode, message})` emitting `'success': false`; all concurrency/disposal tests use deterministic `Completer` synchronization with **zero `Future.delayed`**.

### A. Additive Security Tests in `test/features/profile/onboarding_settings_security_test.dart`
*(All **9** existing Stage 2A onboarding tests preserved verbatim and unmodified.)*

1. **Settings `'17-18'` fail-closed `GoRouter` redirect widget test:** Signed-in satisfied `'19-20'` user updates `age_group` to `'17-18'` without `guardian_acknowledgement` → `consentController.refresh()` sets `isSatisfied == false` (`consentMissing`) → `GoRouter` automatically redirects to `/app/onboarding` with `NavigationBar` hidden.
2. **Profile `200` + failed `consentController.refresh()` (`500 apiError`) while alive:** Returns `true`, confirms profile saved (`mutationSuccessMessage != null`, `needsRefresh == true`, `refreshWarningMessage != null`, `mutationErrorMessage == null`) while `consentController.isSatisfied == false` (fail-closed).
3. **Revision 4 Case A (`Completer`):** Dispose `SettingsController` during pending `PUT /profile` → `200` (`'17-18'`) → returns `true`, `consentController.refresh()` called once (`isSatisfied == false`), `0` `SettingsController` post-disposal mutations/notifications.
4. **Revision 4 Case B (`Completer`):** Confirmed `PUT /profile` `200` + dispose before/during failing `consentController.refresh()` (`500` / network) → returns `true`, `consentController.isSatisfied == false` (fail-closed), `0` `SettingsController` post-disposal mutations/notifications.
5. **Revision 4 Case C (`Completer`):** Confirmed `PUT /profile` `200` + dispose before `consentController.refresh()` resolves satisfied → returns `true`, `consentController.isSatisfied == true`, `0` `SettingsController` post-disposal mutations/notifications.
6. **Revision 4 Case D (`Completer`):** `PUT /profile` fails (`500` and network error, both alive and disposed) → returns `false`, `0` calls to `consentController.refresh()`, `0` post-disposal `SettingsController` notifications.
7. **Period `DELETE` `422` (`23503` `ON DELETE NO ACTION`) & Category `PUT`/`DELETE` `403 FORBIDDEN`:** Verifies `422` surfaces `CLOSED`/`ARCHIVED` guidance and `403` surfaces system-category protection without mutating local `categories` state.

### B. New Feature & Responsive Tests in `test/features/profile/settings_page_test.dart`

1. **Upfront `0`-HTTP validation:**
   - Profile: blank/`> 120` `display_name`, blank/`> 120` `education_level`, invalid `age_group`.
   - Period: blank/`> 120` name, invalid calendar dates (`2026-02-30`), `endDate < startDate`, negative opening balance (`'-5000'`), decimal opening balance (`'100.5'`), invalid update status; verifies **`'0'` opening balance IS accepted**!
   - Category: blank and `> 100`-char name.
2. **Period CRUD (`201`, `200` with `ACTIVE`/`CLOSED`/`ARCHIVED`, `409` overlap, `204` unlinked delete) & Category CRUD (`201`, `200` omitting null `is_active`, `204` soft deactivate).**
3. **P2 Per-Loader Pagination — `periods` loader (all 4 dimensions):**
   - Early termination on `< 100` batch with deduplication (`isPeriodsTruncated == false`).
   - Page-10 `100`-item cap (`isPeriodsTruncated == true`, stops at page `10`).
   - Page-2 `500` failure surfaced in `periodsErrorMessage`.
   - No silent partial data presented as complete (`periods` remains empty on failed initial page-2 load).
4. **P2 Per-Loader Pagination — `categories` loader (all 4 dimensions):**
   - Early termination on `< 100` batch with deduplication (`isCategoriesTruncated == false`).
   - Page-10 `100`-item cap (`isCategoriesTruncated == true`, stops at page `10`).
   - Page-2 `500` failure surfaced in `categoriesErrorMessage`.
   - No silent partial data presented as complete (`categories` remains empty on failed initial page-2 load).
5. **3-Outcome Mutation-vs-Refresh Failure Contract (Period & Category writes):**
   - Confirmed `POST /periods` (`201`) + failed follow-up `GET /periods` (`500`) → returns `true`, `mutationSuccessMessage != null`, `needsRefresh == true`, `refreshWarningMessage != null`, `mutationErrorMessage == null`.
   - Confirmed `POST /categories` (`201`) + failed follow-up `GET /categories` (`500`) → same guarantees.
6. **P1 Disposal Races (`Completer`) for Period & Category Writes (Strictly NO Follow-Up `GET` and NO Consent Refresh):**
   - Dispose while primary write (`POST /periods`, `POST /categories`) is pending → `201` returns `true` with `0` follow-up `GET`s, `0` consent refreshes, `0` post-disposal notifications; `500`/network error returns `false` with `0` notifications.
   - Dispose during follow-up list `GET` reload after confirmed write → returns `true` with `0` post-disposal notifications (both `200` and `500` reload).
7. **Stale read & stale `500` error discard (`Completer`)** across overlapping `loadPeriods()` / `loadCategories()` / `loadProfile()` calls.
8. **Deterministic single-flight guard (`Completer<void> firstRequestReachedTransport`)** blocking overlapping Settings writes (`updateProfile`, `createPeriod`, `createCategory`).
9. **Widget & Dialog Lifecycle Tests (`SettingsPage`):**
   - Period Create/Edit (`_PeriodDialog`) and Category Create/Edit (`_CategoryDialog`) submit exact payloads and cancel cleanly after typing with `0` mutations and `tester.takeException() == null` (no disposed-controller exception).
   - Period delete confirmation dialog accurately explains `ON DELETE NO ACTION` (never claiming cascade delete).
   - Under-18 selection reveals `kUnder18PolicyValidationNote` and `'Buka Onboarding'` CTA.
   - Injected `SettingsController` initializes once across parent rebuilds and is not disposed on unmount.
10. **`320 × 640 dp` (`devicePixelRatio = 1.0`, `addTearDown(tester.view.reset)`) Narrow-Viewport & Accessibility Test:**
    - Renders Profile, Periods (with 60+ char period name and large opening balance `Rp1.500.000`), and Categories (with 60+ char category name) with `tester.takeException() == null` across initial render, dropdown open/close, and dialog open/close, `>= 44 dp` touch targets (`48 dp` primary CTAs), and untruncated Rupiah amounts.

---

## 10. Dependency and Lifecycle Considerations

- **Zero new dependencies:** Uses only existing `flutter`, `go_router`, `http` (dev/test `MockClient`), and Stage 1/2A modules.
- **Root vs. Page Controller Teardown Order:** Production root (`main.dart:34`) keeps `ConsentGateController` alive across all page lifecycles; unit tests for Cases A–C must dispose `SettingsController` *before* disposing `ConsentGateController` in `addTearDown`.
- **Dialog Controller Lifecycle:** `_PeriodDialog` and `_CategoryDialog` own their `TextEditingController`s strictly inside their `State` classes, matching Stage 2B-1's proven remediation architecture.
- **Clean Separation from Stage 2B-4:** `SettingsPage` accepts `onNavigateToOnboarding` (falling back to `context.go('/app/onboarding')` when mounted) and is tested directly + inside a test `GoRouter` without modifying `lib/app/router.dart`.

---

## 11. Validation Strategy (Policy 1 — Future Authorized Execution Only)

| Step | Owner | Environment | Exact Command | Expected Outcome |
|---|---|---|---|---|
| 1 | Antigravity | Standard Terminal Sandbox (`BypassSandbox: false`) | `dart format lib/features/profile/settings_controller.dart lib/features/profile/settings_page.dart test/features/profile/settings_page_test.dart test/features/profile/onboarding_settings_security_test.dart` | Exit `0` |
| 2 | Antigravity | Standard Terminal Sandbox (`BypassSandbox: false`) | `dart format --output=none --set-exit-if-changed lib test` | Exit `0`, `0` files changed across `51` files |
| 3 | Antigravity | Standard Terminal Sandbox (`BypassSandbox: false`) | `dart analyze` | Exit `0`, `No issues found!` |
| 4 | Antigravity | Standard Terminal Sandbox (`BypassSandbox: false`) | Read-only `git status --short -uall -- lib test` and `git diff --stat -- lib test` | Exit `0`; strictly the 4 authorized Stage 2B-3 files affected |
| 5 | **Owner** | **Host PowerShell** | `flutter test --no-pub` | Exit `0`; `100%` of discovered tests pass (all `9` existing onboarding tests intact + all new Settings security/CRUD/pagination/responsive tests passing), `0` failures, `0` skipped |

---

## 12. Risks, Mitigations, and Unresolved Discrepancies

| Risk | Impact | Mitigation |
|---|---|---|
| Skipping `consentController.refresh()` when `SettingsController` disposes mid-`PUT /profile` | Stale `isSatisfied == true` could allow under-18 access without guardian consent | Unconditionally `await _consentController.refresh()` after confirmed `200 PUT /profile` even when `_disposed == true`, gated strictly so disposed `SettingsController` performs `0` state mutations/notifications (covered by Cases A–C). |
| Calling `consentController.refresh()` after failed `PUT /profile` | Unnecessary traffic / masks failed write | Invoke `_consentController.refresh()` ONLY when `persisted == true` (covered by Case D). |
| `TextEditingController` disposed while Period/Category dialog exit animation runs | Runtime `TextEditingController used after being disposed` crash | Use dedicated private `_PeriodDialog` / `_CategoryDialog` `StatefulWidget`s owning controllers in `State.dispose()` with value-only immutable results. |
| System category mutation (`403`) or linked period deletion (`422`) misreported | Confuses user or corrupts local UI state | Dedicated `403` system-category message (no local mutation) and dedicated `422` `CLOSED`/`ARCHIVED` guidance + accurate delete confirmation copy. |
| Narrow-viewport (`320 × 640 dp`) overflow in Settings cards or dialogs | `RenderFlex` overflow in `Ahem` / small Android phones | `Expanded` titles, stacked vertical card metadata, `isExpanded: true` + `selectedItemBuilder` on every dropdown, `>= 44 dp`/`48 dp` buttons, verified at `320 × 640 dp`. |

- **Unresolved Discrepancies / Blockers:** **None.** (Only repository-structure note: onboarding lives in `lib/features/profile/`, not `lib/features/onboarding/`, consistent with Parent Plan Revision 4.)

---

## 13. Acceptance Criteria

1. Strictly the **4** authorized Stage 2B-3 files (`settings_controller.dart`, `settings_page.dart`, `settings_page_test.dart`, additive `onboarding_settings_security_test.dart`) are created/modified; all **9** existing Stage 2A onboarding tests remain completely untouched; zero other files (including `lib/app/router.dart`) are modified.
2. Confirmed `200 PUT /profile` unconditionally invokes app-scoped `ConsentGateController.refresh()` (Cases A–C pass); failed/unconfirmed `PUT /profile` never calls `consentController.refresh()` (Case D passes); disposed `SettingsController` emits zero state mutations or `notifyListeners()`.
3. Under-18 (`'17-18'`) profile update without accepted `guardian_acknowledgement` transitions `ConsentGateController` to `isSatisfied == false` (`consentMissing`) and triggers automatic fail-closed `GoRouter` redirect to `/app/onboarding`; failed consent refresh keeps `ConsentGateController` fail-closed while confirming profile save (`needsRefresh == true`).
4. Period CRUD accepts `0` opening balance (`allowZero: true, allowNegative: false`), rejects negative/decimal opening balance and invalid dates/ranges with `0` HTTP calls, handles `409` overlap and `422` (`ON DELETE NO ACTION`) with `CLOSED`/`ARCHIVED` guidance.
5. Category CRUD validates `1–100` char names (`0` calls on failure), supports create/update/soft-deactivate (`204`), and handles `403 FORBIDDEN` system-category protection cleanly without inferring missing DTO fields.
6. Both `periods` and `categories` paginated loaders satisfy all 4 P2 pagination dimensions (early stop `< 100`, page-10 truncation, page-2 `500` fail-closed error, no silent partial data), and period/category writes satisfy P1 disposal + 3-outcome refresh separation (with zero consent refresh).
7. `SettingsPage` renders cleanly at `320 × 640 dp` (`DPR 1.0`) with zero exceptions, `>= 44 dp` touch targets, untruncated Rupiah amounts, and leak-free `_PeriodDialog` / `_CategoryDialog` lifecycles.
8. Sandbox `dart format` (`0` changed) and `dart analyze` (`No issues found!`) exit `0`; owner Host PowerShell `flutter test --no-pub` passes 100% (`0` failures, `0` skipped).

---

## 14. Explicit Owner Authorization Gate

**STOP — IMPLEMENTATION IS NOT AUTHORIZED.**

This document (`PH-02G-Stage-2B-3` — `Revision 1`, status `PREPARED — PENDING OWNER REVIEW`) is strictly a planning artifact. Implementation authorization for **Stage 2B-3** is **NOT GRANTED**, and **Stage 2B-4** remains strictly unauthorized. No source, test, formatting, analysis, or Git write operations may begin until the project owner explicitly approves this plan and authorizes execution of the exact 4 Stage 2B-3 files under Policy 1 constraints (`BypassSandbox: false`).
