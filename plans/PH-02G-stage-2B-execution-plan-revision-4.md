# SAKUVA — PH-02G Stage 2B Execution Plan Revision 4

- **Plan ID:** `PH-02G-Stage-2B`
- **Revision:** `Revision 4` — supersedes Revision 3 for owner review
- **Prior Revisions:** `Revision 1` (`plans/PH-02G-stage-2B-execution-plan-revision-1.md`), `Revision 2` (`plans/PH-02G-stage-2B-execution-plan-revision-2.md`), and `Revision 3` (`plans/PH-02G-stage-2B-execution-plan-revision-3.md`) remain preserved and unmodified
- **Authoring Mode:** Planning Only (Read-Only Inspection + Plan Revision Creation Only)
- **Status:** `PENDING_OWNER_REVIEW`
- **Implementation Status:** `IMPLEMENTATION_NOT_AUTHORIZED`
- **Project Root:** `D:\Flutter\sakuva`
- **Created:** `2026-11-24`

### Revision History

| Revision | Summary of Changes |
|---|---|
| **Revision 1** | Initial 4-stage Stage 2B plan (`/app/budgets`, `/app/tracking`, `/app/settings`, final router integration) grounded in verified backend schemas, `M-03` triggers, and `ON DELETE NO ACTION` period FKs. |
| **Revision 2** | Locked new `test/app/stage2b_router_test.dart` (excluding `test/app/router_test.dart`) and reconciled exact 12-file inventory (`settings_page_test.dart`); locked non-negative `opening_balance`; verified multi-page pagination and Tracking `PUT` status semantics (`COMPLETE`, `NO_SPENDING`, `INCOMPLETE`, `UNKNOWN`; `DAILY_SUMMARY` blocked on `PUT` & read-only); added 3-outcome mutation-vs-refresh-failure contract and sequential `2B-1 → 2B-2 → 2B-3 → 2B-4` owner gates. |
| **Revision 3** | **P1 — Mutation success survives controller disposal:** Separated read `_requestId` discard from mutation completion; confirmed writes return `true` on disposal with zero post-disposal controller state mutations/notifications.<br>**P2 — Explicit per-loader pagination cap coverage:** Mandated 4-point pagination verification across all 6 distinct loaders (`BudgetsController`: 3; `TrackingController`: 1; `SettingsController`: 2). |
| **Revision 4** | **App-scoped consent-refresh security exception after Settings disposal:** Verified `ConsentGateController` is application-scoped (`lib/main.dart`, never disposed by `SakuvaApp`/`GoRouter`/`SettingsPage`) and self-guarded against its own disposal/reset (`consent_gate.dart`). Updated Sections 6, 8.A, 8.C, 10, 11, 14, and 15 so a confirmed `200 PUT /profile` **always** triggers `ConsentGateController.refresh()`—even if `SettingsController` was disposed while `PUT /profile` was pending—while keeping disposed `SettingsController` strictly free of state mutations or notifications, returning `true`, and preserving fail-closed consent enforcement. Added explicit Cases A–D tests; scoped strictly to `SettingsController.updateProfile()` (never extended to Budgets, Tracking, period, or category mutations). |

---

## 1. Executive Summary and Authorization Boundary

Following formal verification closeout of **PH-02G Stage 2A** (`VERIFICATION_CLOSED`, owner Host PowerShell `00:08 +78: All tests passed!`, `dart format` `0` changed across `42` files, `dart analyze` `No issues found!`) and acceptance of `READY_FOR_STAGE_2B_PLANNING`, this **Revision 4** plan preserves all locked Revision 2–3 decisions and the exact **12-file** Stage 2B scope across four strictly sequential sub-stages while resolving the Settings-disposal vs. app-scoped consent-gate security invariant:

`Stage 2B-1 → Stage 2B-2 → Stage 2B-3 → Stage 2B-4`

1. **Stage 2B-1 — Budgets Management (`/app/budgets`)** (`3` files)
2. **Stage 2B-2 — Daily Tracking & Daily Summary (`/app/tracking`, `F3-01`)** (`3` files)
3. **Stage 2B-3 — Settings: Profile, Financial Periods & Categories (`/app/settings`)** (`4` files)
4. **Stage 2B-4 — Final Router Integration (`lib/app/router.dart`) & Stage 2B Verification Gate** (`2` files)

### Key Locked Decisions Preserved in Revision 4
- **Router test placement:** Create a new `test/app/stage2b_router_test.dart` in Stage 2B-4; keep `test/app/router_test.dart` completely untouched (all 14 existing router tests preserved).
- **Opening balance policy:** Non-negative integer Rupiah (`RupiahFormatter.parse(openingBalanceInput, allowZero: true, allowNegative: false)`) in Settings period creation and editing, consistent with Onboarding.
- **Verified pagination strategy (P2):** Multi-page fetching (`pageSize = 100`, bounded cap `kMaxReferencePages = 10`) with early termination (`batch.length < 100`), deduplication, explicit truncation/incomplete signaling (never silently treating partial data as complete), per-page request-generation/disposal checks, and explicit integration-level test coverage for **all 6 distinct paginated loaders**.
- **Verified Tracking mutation semantics:** Explicit separation of all 5 displayable statuses (`COMPLETE`, `NO_SPENDING`, `DAILY_SUMMARY`, `INCOMPLETE`, `UNKNOWN`), the 4 backend-supported `PUT /tracking/days/{date}` statuses (`COMPLETE`, `NO_SPENDING`, `INCOMPLETE`, `UNKNOWN`), client-side rejection of `DAILY_SUMMARY` on `PUT` (`0` HTTP requests), and read-only `DAILY_SUMMARY` presentation preventing accidental summary deletion.
- **Consistent mutation vs. refresh-failure & disposal contract (P1 + Revision 4 security exception):** Explicit distinction between (1) mutation failure (`false`), (2) confirmed mutation success with follow-up refresh/consent-refresh failure (`true` + `needsRefresh`), and (3) confirmed mutation success with controller disposal (`true`, zero post-disposal controller state mutations or `notifyListeners()`, skipping page-owned follow-up `GET`s—with the **sole narrow exception** that `SettingsController.updateProfile()` still invokes app-scoped `ConsentGateController.refresh()` after a confirmed `200 PUT /profile` so stale `isSatisfied == true` can never survive an `age_group` → `'17-18'` transition).
- **Sequential authorization cadence:** Each sub-stage (`2B-1`, `2B-2`, `2B-3`, `2B-4`) requires separate explicit owner authorization; authorizing one sub-stage never implies authorization of subsequent sub-stages.

**Authorization Boundary:** Creating Revision 4 does **not** authorize implementation of any Stage 2B sub-stage.

---

## 2. Governing References and Verified Assumptions

All architectural and contract details below were directly verified in repository source:

| Area | Inspected Source Locations | Verified Facts |
|---|---|---|
| **Plan 011 Revision 2** | [plans/011-ph02-core-financial-management.md](file:///D:/Flutter/sakuva/plans/011-ph02-core-financial-management.md#L414-L539) | `PH-02G` uses `ChangeNotifier`, `go_router`, `SakuvaTheme` M3 tokens, `SakuvaApiClient` (`package:http`); `P11-D01` Opt A includes `F3-01` Daily Tracking & Summary; `P11-D03` Opt B keeps Safe-to-Spend unavailable; `P11-D08` mandates fail-closed under-18 consent with pre-pilot institutional/legal validation. |
| **App-Scoped `ConsentGateController` Ownership & Lifecycle** | [main.dart](file:///D:/Flutter/sakuva/lib/main.dart#L28-L42), [app.dart](file:///D:/Flutter/sakuva/lib/app/app.dart#L23-L120), [router.dart](file:///D:/Flutter/sakuva/lib/app/router.dart#L244-L369), [consent_gate.dart](file:///D:/Flutter/sakuva/lib/features/profile/consent_gate.dart#L195-L375) | `ConsentGateController` is created once in `main()` at the application root and injected into `SakuvaApp` and `createAppRouter`; neither `SakuvaApp`, `GoRouter`, nor any page disposes it. Its lifetime is completely independent of page-owned `SettingsController`. Inside `ConsentGateController`, `refresh()` guards every entry/post-`await` path with its own `_disposed` and monotonic `_requestId` (`L221–L223`, `L233`, `L270`, `L320`, `L363–L367`), catches API errors internally to finish fail-closed, and `reset()` on sign-out invalidates any in-flight `refresh()` via `_requestId += 1` (`L334`). |
| **Flutter API Client & Models (Stage 1)** | [sakuva_financial_api.dart](file:///D:/Flutter/sakuva/lib/features/financial/data/sakuva_financial_api.dart#L22-L586), [financial_models.dart](file:///D:/Flutter/sakuva/lib/features/financial/models/financial_models.dart#L101-L591) | All 19 Stage 2B API methods and DTOs already exist. `listPeriods`, `listCategories`, and `listBudgets` accept `page` (`>= 1`) and `pageSize` (default `100`) and return `Future<List<T>>`. `getProfile`, `getDailyTracking`, `updateDailyTracking`, and `createDailySummary` are non-paginated. `updateDailyTracking` throws `ArgumentError` if passed `TrackingStatus.dailySummary` (`L552–L556`). |
| **Pagination Contracts (Backend)** | [deps.py](file:///D:/Flutter/sakuva/backend/app/api/deps.py#L47-L51), [pagination.py](file:///D:/Flutter/sakuva/backend/app/schemas/pagination.py#L11-L58), [repositories/periods.py](file:///D:/Flutter/sakuva/backend/app/repositories/periods.py#L15-L36), [repositories/categories.py](file:///D:/Flutter/sakuva/backend/app/repositories/categories.py#L22-L44), [services/budgets.py](file:///D:/Flutter/sakuva/backend/app/services/budgets.py#L20-L46) | `GET /periods`, `GET /categories`, and `GET /budgets` enforce `page >= 1` and `1 <= page_size <= 100`. Response `ListEnvelope[T]` contains **only** `{success, message, data}` — no `total_items`, `total_pages`, `has_more`, or cursor metadata is exposed. Deterministic backend ordering: periods `start_date.desc,id.desc`; categories `transaction_type.asc,name.asc,id.asc`; budgets slices `all_statuses[offset:offset+limit]`. |
| **Tracking Mutation Semantics (Backend & SQL)** | [schemas/tracking.py](file:///D:/Flutter/sakuva/backend/app/schemas/tracking.py#L12-L68), [api/v1/tracking.py](file:///D:/Flutter/sakuva/backend/app/api/v1/tracking.py#L23-L65), [services/tracking.py](file:///D:/Flutter/sakuva/backend/app/services/tracking.py#L76-L132), [repositories/tracking.py](file:///D:/Flutter/sakuva/backend/app/repositories/tracking.py#L133-L199), [202611190003_add_database_mechanisms.sql](file:///D:/Flutter/sakuva/supabase/migrations/202611190003_add_database_mechanisms.sql#L22-L98), [202611230003_refine_daily_tracking_triggers.sql](file:///D:/Flutter/sakuva/supabase/migrations/202611230003_refine_daily_tracking_triggers.sql#L8-L329), [test_tracking_daily_summary.py](file:///D:/Flutter/sakuva/backend/tests/integration/test_tracking_daily_summary.py#L86-L292) | `PUT /tracking/days/{date}` invokes RPC `transition_daily_tracking_status`. `COMPLETE`, `NO_SPENDING`, `INCOMPLETE`, and **`UNKNOWN`** are all backend-supported `PUT` values (`UNKNOWN` resets `confirmed_at = null`, verified in `202611190003:70–88` and `test_tracking_daily_summary.py:284–291`). `DAILY_SUMMARY` via `PUT` returns `409 CONFLICT` without a summary record and is rejected client-side. Crucially, `transition_daily_tracking_status` deletes `daily_expense_summaries` when transitioning from `DAILY_SUMMARY` (`202611190003:66–74`), so locking `PUT` buttons while `status == DAILY_SUMMARY` prevents silent summary deletion. |
| **Period Deletion & Category Auth (Backend & SQL)** | [202611190001_create_sakuva_core_schema.sql](file:///D:/Flutter/sakuva/supabase/migrations/202611190001_create_sakuva_core_schema.sql#L78-L194), [errors.py](file:///D:/Flutter/sakuva/backend/app/core/errors.py#L138), [services/categories.py](file:///D:/Flutter/sakuva/backend/app/services/categories.py#L34-L46), [schemas/categories.py](file:///D:/Flutter/sakuva/backend/app/schemas/categories.py#L13-L19) | All 7 FKs referencing `financial_periods(id, user_id)` omit `ON DELETE CASCADE` (default `ON DELETE NO ACTION` → SQLSTATE `23503` → HTTP `422 VALIDATION_ERROR` `"Referenced resource is invalid"` when child rows exist; `204` when unlinked). `Category` DTO omits `user_id`/`is_system`; mutating system categories returns `403 FORBIDDEN`. |
| **Next.js Portal Reference** | [budgets/page.tsx](file:///D:/Flutter/sakuva/frontend/app/(user)/budgets/page.tsx), [tracking/page.tsx](file:///D:/Flutter/sakuva/frontend/app/(user)/tracking/page.tsx), [settings/page.tsx](file:///D:/Flutter/sakuva/frontend/app/(user)/settings/page.tsx), [forms.ts](file:///D:/Flutter/sakuva/frontend/lib/portal/forms.ts#L44-L46), [actions-core.ts](file:///D:/Flutter/sakuva/frontend/lib/portal/actions-core.ts#L230-L749) | Confirms `ALLOWED_TRACKING_UPDATE_STATUSES = {COMPLETE, NO_SPENDING, INCOMPLETE, UNKNOWN}`, non-negative opening balance (`allowZero: true, allowNegative: false`, `forms.ts:279–282`), system-category `403` handling, and supportive Indonesian copy. |

---

## 3. Exact File Scope (Exactly 12 Unique Files)

### A. Six New Implementation Files
1. `lib/features/budgets/budgets_controller.dart` *(Stage 2B-1)*
2. `lib/features/budgets/budgets_page.dart` *(Stage 2B-1)*
3. `lib/features/tracking/tracking_controller.dart` *(Stage 2B-2)*
4. `lib/features/tracking/tracking_page.dart` *(Stage 2B-2)*
5. `lib/features/profile/settings_controller.dart` *(Stage 2B-3)*
6. `lib/features/profile/settings_page.dart` *(Stage 2B-3)*

### B. One Modified Implementation File
7. `lib/app/router.dart` *(Stage 2B-4 only — replace the 3 `_StageOneRouteSlot` placeholders for `/app/budgets`, `/app/tracking`, `/app/settings`, preserving `financialApi == null` fallback and all Stage 1 / Stage 2A routes)*

### C. Four New Test Files
8. `test/features/budgets/budgets_page_test.dart` *(Stage 2B-1 — Budgets controller unit + `BudgetsPage` widget + `320 × 640 dp` narrow-viewport tests)*
9. `test/features/tracking/tracking_page_test.dart` *(Stage 2B-2 — Tracking controller unit + `TrackingPage` widget + `320 × 640 dp` narrow-viewport tests)*
10. `test/features/profile/settings_page_test.dart` *(Stage 2B-3 — Settings controller CRUD/pagination/mutation-vs-refresh-failure/disposal unit tests + `SettingsPage` widget + `320 × 640 dp` narrow-viewport tests)*
11. `test/app/stage2b_router_test.dart` *(Stage 2B-4 — Stage 2B route wiring, tab navigation, Settings-to-Onboarding fail-closed redirect, and `financialApi == null` fallback tests)*

### D. One Modified Test File
12. `test/features/profile/onboarding_settings_security_test.dart` *(Stage 2B-3 — additive Settings security/consent-boundary tests only: `'17-18'` mandatory `consentController.refresh()`, Cases A–D Settings disposal + consent-refresh security tests, `403` system-category enforcement, `422` period FK deletion protection; all 9 existing Stage 2A onboarding tests preserved verbatim)*

### E. Explicitly Excluded Files (MUST NOT Be Modified)
- **`test/app/router_test.dart`** — **explicitly excluded and kept completely untouched** (all 14 existing PH-01 / Stage 1 router tests run unmodified as regression checks).
- All Stage 1 core/network/financial/consent/app files (`api_config.dart`, `rupiah_formatter.dart`, `api_error.dart`, `sakuva_api_client.dart`, `sakuva_financial_api.dart`, `financial_models.dart`, `consent_gate.dart`, `app.dart`, `main.dart`, `sakuva_theme.dart`).
- All Stage 2A implementation & test files (`onboarding_{controller,page}.dart`, `transactions_{controller,page}.dart`, `quick_add_page.dart`, `dashboard_{controller,page}.dart`, `quick_add_page_test.dart`, `dashboard_controller_test.dart`).
- `plans/PH-02G-stage-2B-execution-plan-revision-1.md`, `plans/PH-02G-stage-2B-execution-plan-revision-2.md`, `plans/PH-02G-stage-2B-execution-plan-revision-3.md`, `plans/011-ph02-core-financial-management.md`, and `docs/DEVELOPMENT_ROADMAP.md`.
- `pubspec.yaml`, `pubspec.lock` (zero new dependencies).
- All `backend/`, `frontend/`, `supabase/`, `contracts/`, and `web/` files.
- Git staging/commit/push/history state.

---

## 4. Stage 2B-1 — Budgets Implementation Plan (`/app/budgets`)

- **Objective:** Deliver period and category budget management consuming backend-computed `BudgetStatus` records (`ConfiguredBudgetStatus` and `UnconfiguredBudgetStatus`), with complete multi-page loading across all three loaders (`periods`, `categories`, `budgets`) and strict mutation-vs-refresh and disposal separation.
- **Exact Authorized Files (`3`):**
  - Create: `lib/features/budgets/budgets_controller.dart`
  - Create: `lib/features/budgets/budgets_page.dart`
  - Create: `test/features/budgets/budgets_page_test.dart`
- **Dependencies:** Existing `SakuvaFinancialApi` (`listPeriods`, `listCategories`, `listBudgets`, `createBudget`, `updateBudget`, `deleteBudget`), `RupiahFormatter`, `formatApiErrorMessage`, `SakuvaTheme`.
- **Implementation Tasks:**
  1. **`BudgetsController extends ChangeNotifier`:**
     - Independent monotonic read counters: `_referenceLoadId` (periods + categories), `_budgetsLoadId` (budgets). Read-generation guards apply strictly to read streams—never to discard confirmed mutation results.
     - Multi-page loading for **all three loaders** (`listPeriods`, `listCategories`, `listBudgets`) per Section 9.B (`pageSize = 100`, `kMaxReferencePages = 10`, early termination when `batch.length < 100`, deduplication by stable key, per-page `_disposed` and `requestId` checks, explicit `isPeriodsTruncated` / `isCategoriesTruncated` / `isBudgetsTruncated` flags, fail-closed error reporting on any later-page error—never silently presenting partial pages as complete).
     - State: `hasInitialized`, `periods`, `categories` (`activeExpenseCategories`), `selectedPeriodId` (nullable = `'Semua Periode'`), `budgets`, truncation flags, `isLoadingReferences`, `isLoadingBudgets`, `referenceErrorMessage`, `budgetsErrorMessage`, single-flight `isSubmitting`, `mutationErrorMessage`, `mutationSuccessMessage`, `refreshWarningMessage`, `needsRefresh`, `_disposed`.
     - Upfront validation (`0` HTTP calls on failure): non-empty `periodId`, `RupiahFormatter.parse(amountInput)` (`> 0` integer Rupiah; zero/negative/decimal rejected), optional `categoryId` (`null` = total period budget; when non-null must be an active `EXPENSE` category).
     - Single-flight mutations (`createBudget`, `updateBudget`, `deleteBudget`) implementing the Section 8.C 3-outcome + P1 disposal contract:
       - If server confirms write (`201`/`200`/`204`), mark `persisted = true`; if `_disposed` is already `true` when confirmation arrives, return `true` immediately with **zero** state mutations, **zero** `notifyListeners()`, and **zero** follow-up `GET` calls (no app-scoped consent refresh applies to Budgets).
       - If write is ambiguous/failed (even when disposed while pending), return `false` with zero post-disposal notifications.
       - If write is confirmed while alive and follow-up reload fails, return `true` with `mutationSuccessMessage` + `needsRefresh = true` + `refreshWarningMessage` (`mutationErrorMessage == null`).
       - Surface `409 CONFLICT` (duplicate `(period_id, category_id)`) cleanly.
  2. **`BudgetsPage extends StatefulWidget`:**
     - Page-owned / optional injected `BudgetsController` lifecycle (`initState`, `didUpdateWidget`, `dispose`, `hasInitialized` guard).
     - Header `'Anggaran'` + `>= 44 dp` refresh `IconButton` + `'Tambah Anggaran'` button (`>= 48 dp`).
     - Period filter `DropdownButtonFormField<String?>` (`isExpanded: true`, canonical `periodFilterOptions` list starting with `(value: null, label: 'Semua Periode')` + `selectedItemBuilder` single-line ellipsis on collapsed label only; full text in menu).
     - Explicit loading, empty (0-period card linking to `/app/settings` + empty-budgets card), truncation notice (if any `is*Truncated`), non-destructive `refreshWarningMessage` banner with `'Muat Ulang'`, and error + `'Coba Lagi'` states.
     - Budget items rendering backend values verbatim (no client utilization recomputation):
       - Configured (`configured == true`): `Expanded` title, backend utilization percentage `(utilization * 100).round()`, `LinearProgressIndicator(value: utilization.clamp(0.0, 1.0))` (`colorScheme.error` when `> 1.0`, else `colorScheme.primary`), complete untruncated Rupiah copy, and `>= 44 dp` Edit & Delete `IconButton`s.
       - Unconfigured (`configured == false`, `utilization == null`): `Expanded` title, complete untruncated actual expense, `'Anggaran belum diatur'` (zero division-by-zero), and `'Atur Anggaran'` shortcut pre-filling `(periodId, categoryId)`.
     - Create/Edit dialog (`isExpanded: true` + canonical `selectedItemBuilder` on period and category dropdowns, integer Rupiah input) and Delete confirmation dialog (`DELETE 204`).
- **Required Tests (`test/features/budgets/budgets_page_test.dart`):**
  - Upfront invalid/zero/negative/decimal Rupiah rejection (`0` HTTP calls).
  - Create/update/delete CRUD (`category_id: null` total budget, `204` delete, `409` duplicate conflict via `_errorResponse`).
  - **Per-loader pagination verification (P2) for ALL 3 loaders (`periods`, `categories`, and `budgets`):**
    1. Early termination when a page returns `< 100` records (`is*Truncated == false`, no extra page request).
    2. Truncation when page `10` returns exactly `100` records (`is*Truncated == true`, stops at page `10`).
    3. Later-page failure (`page >= 2` returns `500`) surfaced as an error, never as a complete list.
    4. No partial result silently represented as complete.
  - Mutation success + reload `500` failure: confirms write succeeded (`mutationSuccessMessage != null`, `needsRefresh == true`, `refreshWarningMessage != null`, `mutationErrorMessage == null`) without advising resubmission.
  - **P1 Disposal Races (`Completer`):**
    1. Dispose while primary `createBudget`/`updateBudget`/`deleteBudget` write is pending → complete mocked write with `201`/`200`/`204` → returns `true`, `0` follow-up `GET` calls, `0` post-disposal notifications/state updates/exceptions.
    2. Dispose while primary write is pending → complete mocked write with `500`/network error → returns `false`, `0` post-disposal notifications/exceptions.
    3. Dispose during follow-up `GET /budgets` reload after confirmed write → returns `true`, `0` post-disposal notifications/state updates/exceptions.
  - Period filter switch race discarding stale data and stale `500` error (`Completer`); deterministic `Completer<void>` single-flight guard.
  - Widget tests: configured + unconfigured budgets verbatim; 0-period empty state; injected controller initializes once and is not disposed on unmount; `320 × 640 dp` (DPR `1.0`) narrow-viewport test with 60+ char period/category names (`takeException() == null` across render & dropdown open/close, `>= 44 dp` targets, untruncated Rupiah).
- **Acceptance Criteria:** All Budgets tests pass in owner Host PowerShell `flutter test --no-pub`; sandbox `dart format` (`0` changed) and `dart analyze` (`No issues found!`) exit `0`; zero files outside the 3 Stage 2B-1 files modified.
- **Potential Failure Modes:** `selectedItemBuilder` index drift on null sentinels (`'Semua Periode'` / `'Total Periode'`); misreporting committed write as failed on disposal or reload `500`; missing pagination cap coverage on periods or categories; narrow dialog dropdown overflow.
- **Gate:** Explicit owner review and authorization required before starting Stage 2B-2.

---

## 5. Stage 2B-2 — Daily Tracking & Daily Summary Implementation Plan (`/app/tracking`)

- **Objective:** Deliver `F3-01` daily check-in across all 5 displayable statuses and read/create-only Daily Summary recording with verified backend mutation semantics, multi-page period resolution, and strict summary/detail exclusivity and disposal safety.
- **Exact Authorized Files (`3`):**
  - Create: `lib/features/tracking/tracking_controller.dart`
  - Create: `lib/features/tracking/tracking_page.dart`
  - Create: `test/features/tracking/tracking_page_test.dart`
- **Dependencies:** Existing `SakuvaFinancialApi` (`listPeriods`, `getDailyTracking`, `updateDailyTracking`, `createDailySummary`), `DailyTracking`, `DailySummary`, `TrackingStatus`, `M-03` triggers.
- **Implementation Tasks:**
  1. **`TrackingController extends ChangeNotifier`:**
     - Injectable `DateTime Function()? now` defaulting to local `_defaultJakartaNow()` (`UTC+7`).
     - Monotonic `_loadRequestId` guard (covering multi-page period load + `getDailyTracking`) + `_disposed` guard + single-flight `_isSubmitting`. Read-generation guards discard stale reads/read errors only—never confirmed mutations.
     - Explicit status separation constants:
       - **Displayable statuses (5):** `COMPLETE`, `NO_SPENDING`, `DAILY_SUMMARY`, `INCOMPLETE`, `UNKNOWN`.
       - **User-selectable `PUT /tracking/days/{date}` statuses (4):** `COMPLETE`, `NO_SPENDING`, `INCOMPLETE`, `UNKNOWN` (verified in `backend/app/schemas/tracking.py:12–18`, `202611190003:70–88`, `test_tracking_daily_summary.py:284–291`, and `frontend/lib/portal/forms.ts:44–46`).
       - **Rejected on `PUT` (1):** `DAILY_SUMMARY` — rejected upfront in `updateStatus` with `0` HTTP requests (also guarded by `SakuvaFinancialApi.updateDailyTracking`).
     - Multi-page `listPeriods` loader (`pageSize = 100`, `kMaxReferencePages = 10`, early termination on `< 100`, explicit `isPeriodsTruncated` flag on 10 full pages, fail-closed load error on any later-page error—never silently treating a partial period list as complete or falsely reporting `noCoveringPeriod`).
     - `loadForDate(String isoDate)`: validates `YYYY-MM-DD` upfront (`0` HTTP calls on invalid date); maps `404 NOT_FOUND` from `GET /tracking/days/{date}` to `noCoveringPeriod = true`, `tracking = null` (verified in `services/tracking.py:83–85`); maps `409 CONFLICT` cleanly to `loadErrorMessage`.
     - `updateStatus(TrackingStatus status)`:
       - Upfront guards (`0` HTTP calls): rejects `TrackingStatus.dailySummary`, rejects when `noCoveringPeriod == true`, and rejects when current `tracking?.status == TrackingStatus.dailySummary` (preventing accidental silent deletion of a recorded summary via `transition_daily_tracking_status`, per `202611190003:66–74`).
       - Calls `PUT /tracking/days/{date}`. On confirmed `200`, if `_disposed` is `true`, returns `true` immediately with zero state mutation/notifications; if alive, updates `tracking` from the authoritative response. On failure/error, returns `false` (with zero post-disposal notifications). Surfaces `409 CONFLICT` (e.g., `NO_SPENDING` with existing expenses) and `422 VALIDATION_ERROR` cleanly.
     - `recordDailySummary({required String totalAmountInput, String? note})`:
       - Upfront guards (`0` HTTP calls): requires `coveringPeriod != null`, `tracking?.status != TrackingStatus.dailySummary`, `RupiahFormatter.parse(totalAmountInput)` (`>= 1` integer Rupiah), `note.trim().length <= 500`.
       - Calls `POST /tracking/days/{date}/summary` (`persisted = true` on `201`).
       - **P1 + 3-outcome contract:**
         - If `_disposed` is already `true` when `201` arrives: returns `true` immediately with **zero** state mutations, **zero** `notifyListeners()`, and **zero** follow-up `GET /tracking/days/{date}` call (no app-scoped consent refresh applies to Tracking).
         - If alive: increments `_loadRequestId` and calls `GET /tracking/days/{date}` to sync `DailySummaryTracking`. If disposed during follow-up `GET`, returns `true` with `0` post-disposal notifications. If follow-up `GET` fails while alive, keeps `mutationSuccessMessage` confirming summary creation, sets `needsRefresh = true` + `refreshWarningMessage` (`mutationErrorMessage == null`), and never advises re-POSTing.
         - If `POST` fails/is ambiguous (even when disposed while pending): returns `false` (zero post-disposal notifications). Maps `409 CONFLICT` (`daily_summary_and_detail_conflict`) to clear non-judgmental guidance explaining detailed expenses already exist on that date.
  2. **`TrackingPage extends StatefulWidget`:**
     - Page-owned / optional injected `TrackingController` lifecycle.
     - Header `'Tracking Harian'` + `>= 44 dp` refresh `IconButton`.
     - Date selector card: `YYYY-MM-DD` input + previous/next day (`>= 44 dp`) + `'Hari Ini'` + `'Muat Tanggal'`.
     - Status card displaying all 5 states distinctly with supportive Indonesian copy:
       - `NO_SPENDING`: explicitly labeled `'Tidak Ada Pengeluaran (Rp0 Terkonfirmasi)'`.
       - `UNKNOWN` / `INCOMPLETE`: explicitly explains the day is unconfirmed and **not** counted as `Rp0`.
       - `COMPLETE` / `NO_SPENDING`: displays `confirmedAt` and `detailTransactionIds.length`.
       - `DAILY_SUMMARY`: displays **read-only** summary card with complete untruncated `RupiahFormatter.format(summary.totalAmount)`, optional note, `confirmedAt`, and notice that detail expenses cannot be added on the same date (zero Edit/Delete summary actions invented).
     - Status Check-in Actions card: 4 buttons (`COMPLETE`: `'Tandai Lengkap'`, `NO_SPENDING`: `'Tidak Ada Pengeluaran'`, `INCOMPLETE`: `'Tandai Belum Lengkap'`, `UNKNOWN`: `'Reset Belum Dikonfirmasi'`, each `>= 48 dp` height), disabled during `isSubmitting`, when `noCoveringPeriod`, or when `tracking.status == DAILY_SUMMARY` (with clear read-only explanation when `DAILY_SUMMARY`).
     - Daily Summary Form card: shown when `coveringPeriod != null` and `tracking?.status != TrackingStatus.dailySummary`; integer Rupiah input + optional note + `'Simpan Ringkasan Harian'` button (`>= 48 dp`).
     - Unavailable-date (`noCoveringPeriod`) card linking to `/app/settings`; truncation & `refreshWarningMessage` banners when applicable.
- **Required Tests (`test/features/tracking/tracking_page_test.dart`):**
  - Injected `Asia/Jakarta` default date; all 5 displayable statuses parsed and rendered.
  - Upfront `0`-HTTP rejections: `updateStatus(TrackingStatus.dailySummary)`, `updateStatus` while `noCoveringPeriod == true`, `updateStatus` while current status is `DAILY_SUMMARY`, invalid date format, zero/negative/decimal summary Rupiah, note `> 500` chars.
  - All 4 supported `PUT` transitions (`COMPLETE`, `NO_SPENDING`, `INCOMPLETE`, `UNKNOWN`) + `404` uncovered date + `409` `NO_SPENDING`-with-expenses conflict + `409` summary-with-expenses conflict (via `_errorResponse`).
  - **Per-loader pagination verification (P2) for `periods` loader:**
    1. Early termination when a page returns `< 100` records (`isPeriodsTruncated == false`, resolves covering period across multiple pages).
    2. Truncation when page `10` returns exactly `100` records (`isPeriodsTruncated == true`, stops at page `10`).
    3. Later-page failure (`page >= 2` returns `500`) surfaced as load error, never as a complete period list or false `noCoveringPeriod`.
    4. No partial result silently represented as complete.
  - **`updateStatus` & `recordDailySummary` P1 disposal + 3-outcome tests (`Completer`):**
    1. Dispose while `PUT /tracking/days/{date}` is pending → complete with `200` → returns `true`, `0` post-disposal notifications/state updates/exceptions.
    2. Dispose while `POST /tracking/days/{date}/summary` is pending → complete with `201` → returns `true`, `0` follow-up `GET` calls, `0` post-disposal notifications/state updates/exceptions.
    3. Dispose while `POST /summary` is pending → complete with `500`/network error → returns `false`, `0` post-disposal notifications/exceptions.
    4. `POST /summary` `201` + follow-up `GET` `500` while alive → returns `true`, `mutationSuccessMessage != null`, `needsRefresh == true`, `refreshWarningMessage != null`, `mutationErrorMessage == null`.
    5. Dispose during follow-up `GET` after confirmed `201` `POST /summary` → returns `true`, `0` post-disposal notifications/state updates/exceptions.
  - Date-switch race discarding stale data and stale `500` (`Completer`); deterministic `Completer<void>` single-flight guard.
  - Widget tests: distinguishes `NO_SPENDING` vs `UNKNOWN`/`INCOMPLETE`; read-only `DAILY_SUMMARY` card with untruncated Rupiah and zero edit/delete summary controls; `320 × 640 dp` (DPR `1.0`) narrow-viewport test (`takeException() == null`, `>= 44 dp` targets).
- **Acceptance Criteria:** All Tracking tests pass in owner Host PowerShell `flutter test --no-pub`; sandbox `dart format` (`0` changed) and `dart analyze` (`No issues found!`) exit `0`; zero files outside the 3 Stage 2B-2 files modified.
- **Potential Failure Modes:** Accidentally allowing `PUT` while `DAILY_SUMMARY` (deleting summary row silently); treating `404` as a crash; conflating `UNKNOWN`/`INCOMPLETE` with `Rp0`; returning `false` on disposal after a confirmed `201` summary or `200` status update.
- **Gate:** Explicit owner review and authorization required before starting Stage 2B-3.

---

## 6. Stage 2B-3 — Settings Implementation Plan (`/app/settings`)

- **Objective:** Deliver Profile editing (with **unconditional** app-scoped `ConsentGateController.refresh()` after every confirmed `PUT /profile`, including when `SettingsController` was disposed while `PUT` was pending), Financial Periods CRUD (strict non-negative `opening_balance`, verified `ON DELETE NO ACTION` / `422` handling), Category CRUD (verified `403` system-category restriction), complete multi-page loading for `periods` and `categories`, P1 disposal safety across all mutations, and full Settings unit/widget/security test coverage.
- **Exact Authorized Files (`4`):**
  - Create: `lib/features/profile/settings_controller.dart`
  - Create: `lib/features/profile/settings_page.dart`
  - Create: `test/features/profile/settings_page_test.dart`
  - Modify: `test/features/profile/onboarding_settings_security_test.dart` *(additive Settings security/consent tests only; all 9 existing onboarding tests untouched)*
- **Dependencies:** Existing `SakuvaFinancialApi` (`getProfile`, `updateProfile`, `list/create/update/deletePeriod`, `list/create/update/deleteCategory`), app-scoped `ConsentGateController`, `isUnder18AgeGroup`, `kUnder18PolicyValidationNote`, `kOnboardingAgeGroupOptions`, `kOnboardingEducationOptions`.
- **Implementation Tasks:**
  1. **`SettingsController extends ChangeNotifier`:**
     - Requires `SakuvaFinancialApi` and app-scoped `ConsentGateController`.
     - Independent monotonic read counters: `_profileLoadId`, `_periodsLoadId`, `_categoriesLoadId` + `_disposed` + single-flight `_isSubmitting`. Read-generation guards apply strictly to reads—never to discard confirmed mutation results.
     - Multi-page loading for **both paginated loaders** (`listPeriods` and `listCategories`, `pageSize = 100`, `kMaxReferencePages = 10`) with `< 100` early termination, deduplication, explicit `isPeriodsTruncated`/`isCategoriesTruncated` flags on 10 full pages, per-page `_disposed` & `requestId` checks, and fail-closed later-page error handling.
     - **Profile Update & Mandatory App-Scoped Consent Refresh (`updateProfile`) — Revision 4 Security Contract:**
       - Upfront validation (`0` HTTP calls on failure): `display_name` (1–120 non-blank), `education_level` (1–120 non-blank), canonical `age_group` (`'17-18'`, `'19-20'`, `'21+'`).
       - Calls `PUT /api/v1/profile`.
       - **If `PUT /profile` fails or has an unconfirmed outcome (`persisted == false`):** returns **`false`** and does **NOT** invoke `_consentController.refresh()` (zero post-disposal `SettingsController` state mutation or notification if disposed while pending).
       - **If `PUT /profile` returns confirmed `200` (`persisted = true`):**
         - **Unconditionally invokes `await _consentController.refresh()` — even if `SettingsController` has already been disposed while `PUT /profile` was pending.** Because `ConsentGateController` is application-scoped (`main.dart:34`, never disposed by `SettingsPage`) and self-guarded (`consent_gate.dart:221,364`), refreshing it updates the app-level gate without mutating disposed `SettingsController` state, preventing stale `isSatisfied == true` from surviving an `age_group` → `'17-18'` transition.
         - **If `_disposed == true` (disposed before or during `consentController.refresh()`):** performs **zero** `SettingsController` state updates, **zero** `SettingsController.notifyListeners()`, and **zero** page-owned UI updates; preserves the confirmed profile write and returns **`true`** whether `consentController.refresh()` succeeded or failed fail-closed.
         - **If alive (`!_disposed`) after `consentController.refresh()`:**
           - If `_consentController.isSatisfied == true`: sets `mutationSuccessMessage` (`'Profil berhasil diperbarui.'`), `needsRefresh = false`, returns `true`.
           - If `_consentController.gate.failureReason == ConsentGateFailureReason.consentMissing` (e.g., `age_group` changed to `'17-18'` without `guardian_acknowledgement`): `GoRouter`'s `consentRedirect` automatically redirects to `/app/onboarding`; sets `requiresGuardianOnboarding = true` and `mutationSuccessMessage` explaining redirect to Onboarding for guardian consent, returns `true`.
           - If `_consentController.refresh()` failed (`apiError`, `invalidData`, `truncatedHistory`): returns `true`, sets `mutationSuccessMessage` confirming profile save + `refreshWarningMessage` + `needsRefresh = true` (never claiming profile write failed), while **`ConsentGateController` stays fail-closed (`isSatisfied == false`)** so `_AppShellScaffold` / `consentRedirect` blocks protected access immediately until verification succeeds.
     - **Financial Periods CRUD (`createPeriod`, `updatePeriod`, `deletePeriod`):**
       - **Locked Opening Balance Policy:** Uses `RupiahFormatter.parse(openingBalanceInput, allowZero: true, allowNegative: false)` for BOTH `createPeriod` and `updatePeriod`. Zero (`0`) is valid; negative values and decimals are rejected upfront with `0` HTTP calls.
       - Validates `name` (1–120), strict `YYYY-MM-DD` `startDate`/`endDate` with `endDate >= startDate`, and `status` ∈ `{'ACTIVE', 'CLOSED', 'ARCHIVED'}` on update.
       - Handles `409 CONFLICT` (overlap via service / DB `23P01`) via `formatApiErrorMessage`.
       - **Period Deletion (`deletePeriod`):** Calls `DELETE /api/v1/periods/{id}` (`204 No Content`). When server returns `422 VALIDATION_ERROR` (verified PostgreSQL `23503` `ON DELETE NO ACTION` when linked records exist), surfaces supportive Indonesian guidance explaining periods with linked records cannot be deleted and recommending `CLOSED` or `ARCHIVED`.
       - All 3 period mutations enforce standard Section 8.C P1 disposal + 3-outcome contract (**no** app-scoped consent refresh; skip follow-up `GET /periods` if `_disposed` upon confirmation; return `true` if confirmed even on disposal or reload failure).
     - **Categories CRUD (`createCategory`, `updateCategory`, `deactivateCategory`):**
       - Validates upfront (`0` HTTP calls): `name` (1–100 non-blank, per `schemas/categories.py:32`), `CategoryTransactionType` (`INCOME`/`EXPENSE`).
       - `updateCategory` sends `name`, `transactionType`, optional `isActive` (omits null).
       - `deactivateCategory` calls `DELETE /api/v1/categories/{id}` (`204` soft deactivation `is_active = false`).
       - **System-Category Restriction (`403 FORBIDDEN`):** Surfaces `'Kategori bawaan sistem tidak dapat diubah atau dinonaktifkan.'` without mutating local category state.
       - All 3 category mutations enforce standard Section 8.C P1 disposal + 3-outcome contract (**no** app-scoped consent refresh; skip follow-up `GET /categories` if `_disposed` upon confirmation).
  2. **`SettingsPage extends StatefulWidget`:**
     - Page-owned / optional injected `SettingsController` lifecycle.
     - Header `'Pengaturan'` + `>= 44 dp` refresh `IconButton`.
     - Explicit `refreshWarningMessage` banner (`'Muat Ulang'`) and truncation notices when applicable.
     - **Section 1 — Profil & Persetujuan:** `display_name` `TextField`, `education_level` and `age_group` `DropdownButtonFormField` (`isExpanded: true` + canonical `selectedItemBuilder` from `kOnboardingEducationOptions` / `kOnboardingAgeGroupOptions`), inline under-18 notice (`kUnder18PolicyValidationNote`) when `'17-18'` is selected without accepted `guardian_acknowledgement` + `/app/onboarding` shortcut, and `'Simpan Profil'` button (`>= 48 dp`).
     - **Section 2 — Periode Keuangan:** `'Tambah Periode'` button, list of periods (name `Expanded`, status badge, date range, complete untruncated opening balance, `>= 44 dp` Edit & Delete `IconButton`s). Delete confirmation dialog accurately states deletion is permanent for unlinked periods and blocked by the server (`ON DELETE NO ACTION`) if linked financial records exist (never claiming cascade delete). Create/Edit dialog with `status` dropdown (`isExpanded: true` + canonical `selectedItemBuilder`) on edit.
     - **Section 3 — Kategori Transaksi:** `'Tambah Kategori'` button, clear note that system categories are read-only, category list (name `Expanded`, type/status badges, `>= 44 dp` Edit & `'Nonaktifkan'` actions with confirmation dialog).
- **Required Tests:**
  - **`test/features/profile/onboarding_settings_security_test.dart` (Modified — additive security/consent tests):**
    - Preserves all 9 existing onboarding tests untouched.
    - Settings profile update to `'17-18'` while alive calls `consentController.refresh()`, sets `isSatisfied == false` when `guardian_acknowledgement` is missing, and redirects to `/app/onboarding` in a `GoRouter` widget test.
    - Profile `PUT` `200` + failed `consentController.refresh()` (`500 apiError`) while alive: returns `true`, confirms profile saved (`mutationSuccessMessage != null`, `needsRefresh == true`) while `consentController.isSatisfied == false` (fail-closed).
    - **Revision 4 Settings Disposal + App-Scoped Consent Refresh Security Tests (`Completer`):**
      - **Case A — Disposal during pending profile write:** start `PUT /profile` → dispose `SettingsController` while pending → complete `PUT` with confirmed `200` (e.g., `age_group: '17-18'` without guardian consent) → assert `updateProfile()` returns `true`, `ConsentGateController.refresh()` is invoked **exactly once** (and transitions app gate fail-closed to `isSatisfied == false`), and `0` post-disposal `SettingsController` state mutations or notifications occur.
      - **Case B — Consent refresh fails after disposal:** confirm `PUT /profile` `200`, dispose `SettingsController` before or during `consentController.refresh()`, make refresh fail (`500 apiError` / network / truncated) → assert `updateProfile()` returns `true`, app-scoped `consentController.isSatisfied == false` (fail-closed), and `0` post-disposal `SettingsController` notifications or state mutations occur.
      - **Case C — Consent refresh succeeds after disposal:** confirm `PUT /profile` `200`, dispose `SettingsController` before `consentController.refresh()` completes, complete refresh with valid satisfied consent → assert `updateProfile()` returns `true`, app-scoped `consentController.isSatisfied == true`, and `0` post-disposal `SettingsController` notifications or state mutations occur.
      - **Case D — Profile mutation fails:** make `PUT /profile` return `500`/network error (both while alive and while disposed) → assert `updateProfile()` returns `false`, **zero** calls to `ConsentGateController.refresh()`, and `0` post-disposal `SettingsController` notifications.
    - Period `DELETE` `422` (`23503` FK violation) surfaces close/archive guidance; category `PUT`/`DELETE` `403 FORBIDDEN` surfaces system-category protection without mutating local state.
  - **`test/features/profile/settings_page_test.dart` (New — CRUD, per-loader pagination, P1 disposal for periods/categories, mutation-vs-refresh, and responsive widget tests):**
    - Upfront validation (`0` HTTP calls): negative opening balance (`'-5000'`), decimal opening balance (`'100.5'`), zero opening balance (`'0'` accepted!), `endDate < startDate`, blank or `> 100`-char category name.
    - Period CRUD (`201`, `200` with `CLOSED`/`ARCHIVED`, `409` overlap, `204` unlinked delete) and Category CRUD (`201`, `200`, `204` soft deactivate).
    - **Per-loader pagination verification (P2) for BOTH `periods` and `categories` loaders:**
      1. Early termination when a page returns `< 100` records (`is*Truncated == false`, no extra page request).
      2. Truncation when page `10` returns exactly `100` records (`is*Truncated == true`, stops at page `10`).
      3. Later-page failure (`page >= 2` returns `500`) surfaced as error, never as a complete list.
      4. No partial result silently represented as complete.
    - **P1 Disposal Races (`Completer`) for period and category mutations (strictly NO follow-up refresh after disposal):**
      1. Dispose while primary write (`POST /periods`, `POST /categories`) is pending → complete with `201` → returns `true`, `0` follow-up `GET` calls, `0` post-disposal notifications/state updates/exceptions.
      2. Dispose while primary write is pending → complete with `500`/network error → returns `false`, `0` post-disposal notifications/exceptions.
      3. Dispose during follow-up list `GET` reload after confirmed write → returns `true`, `0` post-disposal notifications/state updates/exceptions.
    - 3-outcome mutation-vs-refresh-failure contract on period/category writes; stale read/error discard (`Completer`); deterministic `Completer<void>` single-flight guard; injected controller lifecycle; `320 × 640 dp` (DPR `1.0`) narrow-viewport widget test (`takeException() == null` across render & dropdown open/close, `>= 44 dp` targets, untruncated Rupiah).
- **Acceptance Criteria:** All 9 existing onboarding tests + all new Settings security (including Cases A–D) & page tests pass in owner Host PowerShell `flutter test --no-pub`; sandbox `dart format` (`0` changed) and `dart analyze` (`No issues found!`) exit `0`; zero files outside the 4 Stage 2B-3 files modified.
- **Potential Failure Modes:** Skipping `consentController.refresh()` when `SettingsController` disposes during `PUT /profile`; calling `consentController.refresh()` when `PUT /profile` failed; mutating disposed `SettingsController` state after `consentController.refresh()`; allowing negative opening balance; omitting `isExpanded: true` on Settings dialogs.
- **Gate:** Explicit owner review and authorization required before starting Stage 2B-4.

---

## 7. Stage 2B-4 — Final Router Integration Plan (`lib/app/router.dart`)

- **Objective:** Replace the remaining three `_StageOneRouteSlot` placeholders (`/app/budgets`, `/app/tracking`, `/app/settings`) in `lib/app/router.dart` with live Stage 2B pages while keeping `test/app/router_test.dart` completely untouched and adding dedicated Stage 2B router verification in `test/app/stage2b_router_test.dart`.
- **Exact Authorized Files (`2`):**
  - Modify: `lib/app/router.dart` (`L347–L368`)
  - Create: `test/app/stage2b_router_test.dart`
- **Dependencies:** Stages 2B-1, 2B-2, and 2B-3 completed and verified by owner Host PowerShell test runs.
- **Implementation Tasks:**
  1. In [lib/app/router.dart](file:///D:/Flutter/sakuva/lib/app/router.dart#L347-L368):
     - `/app/budgets`: `financialApi != null ? BudgetsPage(api: financialApi) : const _StageOneRouteSlot(...)`
     - `/app/tracking`: `financialApi != null ? TrackingPage(api: financialApi) : const _StageOneRouteSlot(...)`
     - `/app/settings`: `financialApi != null && consentController != null ? SettingsPage(api: financialApi, consentController: consentController) : const _StageOneRouteSlot(...)`
  2. Preserve unchanged: `authRedirect`, `consentRedirect`, `_AppShellScaffold`, `_shellDestinations`, `_selectedDestinationIndex`, `SessionController` as sole auth owner, all Stage 1 and Stage 2A routes, and `financialApi == null` fallback.
- **Required Tests (`test/app/stage2b_router_test.dart` — New; `test/app/router_test.dart` Untouched):**
  - Signed-in satisfied user navigates via `NavigationBar` to `/app/budgets`, `/app/tracking`, and `/app/settings`, rendering `BudgetsPage`, `TrackingPage`, and `SettingsPage` cleanly (and returning to `/app` remounts a fresh `DashboardPage`).
  - Settings profile update changing `age_group` to `'17-18'` without `guardian_acknowledgement` triggers `consentController.refresh()` and automatic `GoRouter` fail-closed redirect to `/app/onboarding` with `NavigationBar` hidden.
  - Failed `consentController.refresh()` (`500 apiError`) after Settings profile update replaces protected body with `_AppShellScaffold`'s fail-closed `'Coba Lagi'` barrier and hides `NavigationBar`.
  - `financialApi == null` continues rendering `_StageOneRouteSlot` for `/app/budgets`, `/app/tracking`, and `/app/settings`.
- **Acceptance Criteria:** All 14 unmodified `test/app/router_test.dart` tests + all `stage2b_router_test.dart` tests + entire repository test suite pass in owner Host PowerShell `flutter test --no-pub`; zero live-API `_StageOneRouteSlot` placeholders remain; sandbox `dart format` and `dart analyze` exit `0`.
- **Potential Failure Modes:** Missing `consentController != null` check for `/app/settings`; breaking `router_test.dart` fallback when `financialApi == null`.
- **Gate:** Full Stage 2B closeout + `CP-05` review gate.

---

## 8. Controller Lifecycle, Cross-Screen Refresh & Mutation-Result Contract

### A. Controller Lifecycle Ownership & Read vs. Mutation Concurrency Separation
Every Stage 2B page (`BudgetsPage`, `TrackingPage`, `SettingsPage`) follows the exact Stage 2A contract:
- External injected `controller`: bound directly, never disposed by the page, initialized only if `!controller.hasInitialized`.
- Page-owned controller: instantiated in `initState`, updated/disposed in `didUpdateWidget` if `controller` or owned dependencies (`api`, `consentController`) change, disposed in `dispose()`.
- **Strict separation of Read vs. Mutation async guards (P1 + Revision 4):**
  - **Read requests** (`load*`, multi-page loops): use monotonic per-stream `_requestId` counters and `_disposed` checks after every `await` to **discard stale read results and stale read errors**.
  - **Mutation requests** (`create*`, `update*`, `delete*`, `deactivate*`, `recordDailySummary`, `updateStatus`, `updateProfile`): are guarded by single-flight `_isSubmitting` and **must NEVER have a confirmed server success reclassified as failed because of controller disposal** (nor discarded by a read counter).
  - **Page-owned vs. app-scoped refresh boundary:** Disposed page-owned controllers never mutate their own state, never call their own `notifyListeners()`, and never run page-owned follow-up `GET` reloads. The **sole narrow exception** is `SettingsController.updateProfile()`, which must still invoke application-scoped `ConsentGateController.refresh()` after a confirmed `200 PUT /profile` so the app-level consent gate can never hold stale `isSatisfied == true` state (verified safe because `ConsentGateController` is root-owned in `main.dart:34` and self-guarded in `consent_gate.dart`).

### B. Cross-Screen Refresh Strategy (`ShellRoute`)
Verified in [lib/app/router.dart](file:///D:/Flutter/sakuva/lib/app/router.dart#L298-L369):
- **Sibling tab switches (`context.go(...)` across different `/app/*` routes):** `ShellRoute` replaces the child `Page`, disposing the outgoing page and mounting a fresh incoming page (fresh owned controller → fresh server fetch).
- **Re-tapping the already-active tab:** `go_router` keeps the active `State` mounted and does **not** re-run `initState()`; every Stage 2B page therefore includes an explicit `>= 44 dp` `IconButton(Icons.refresh)`.
- **Same-page mutations:** Controllers increment affected read counters before reloading fresh server data (zero global event bus needed).

### C. Consistent Three-Outcome Mutation Contract & Narrow Disposal Exception
Every mutating controller method strictly enforces:

1. **Mutation failure (`persisted == false`):** Server did not confirm the write (validation rejection, `4xx`, `5xx`, network failure, or invalid envelope).
   - Returns `false`.
   - Initiates **zero** follow-up reloads and **zero** `ConsentGateController.refresh()` calls.
   - If alive (`!_disposed`): sets `mutationErrorMessage`, clears `mutationSuccessMessage` and `refreshWarningMessage`.
   - If disposed while pending: returns `false` with **zero** state mutations, **zero** `notifyListeners()`, and **zero** exceptions.

2. **Mutation success with follow-up refresh failure (`persisted == true`, `!_disposed`, reload/consent refresh failed):**
   - Returns `true` (write is confirmed committed).
   - Sets `mutationSuccessMessage` confirming the write succeeded.
   - Sets `needsRefresh = true` and `refreshWarningMessage` instructing the user to tap `'Muat Ulang'` (never sets `mutationErrorMessage` and never advises repeating the committed write).
   - Performs **zero** optimistic local mutations that violate server authority.
   - For `TrackingController.recordDailySummary`: confirms `201` summary save while flagging follow-up `GET /tracking/days/{date}` failure.
   - For `SettingsController.updateProfile`: confirms `200` profile save while flagging failed `consentController.refresh()`, with `ConsentGateController` remaining strictly **fail-closed** (`isSatisfied == false`).

3. **Mutation success with controller disposal (`persisted == true`, `_disposed == true`):**
   - **Standard rule (Budgets, Tracking, Period, and Category mutations):**
     - **Case 3a — Disposed while primary write was pending:** Server returns confirmed `200`/`201`/`204` after `dispose()` → returns **`true`** immediately and skips all controller state updates, `notifyListeners()`, UI updates, and follow-up `GET` reloads.
     - **Case 3b — Disposed during follow-up `GET` after confirmed write:** Preserves **`true`** return value while suppressing all post-disposal state updates, `notifyListeners()`, and exceptions.
   - **Narrow security exception — `SettingsController.updateProfile()` ONLY:**
     - **Disposed while `PUT /profile` was pending:** Server returns confirmed `200` (`persisted = true`) → **still executes `await _consentController.refresh()`** (app-scoped controller; not a mutation of disposed `SettingsController` state) → returns **`true`** regardless of whether `consentController.refresh()` succeeds or finishes fail-closed, with **zero** post-disposal `SettingsController` state updates or `notifyListeners()`.
     - **Disposed during `consentController.refresh()`:** Allows app-scoped `consentController.refresh()` to complete (succeeding or finishing fail-closed) → returns **`true`** with **zero** post-disposal `SettingsController` state updates or `notifyListeners()`.
     - **Do NOT extend this exception** to Budgets, Tracking, period, or category mutations.

---

## 9. API Contract, Pagination & Financial Integrity Requirements

### A. Verified Endpoint & Integrity Matrix

| Domain | Endpoints | Pagination | Key Contract & Integrity Rules |
|---|---|---|---|
| **Budgets** | `GET/POST /budgets`, `PUT/DELETE /budgets/{id}` | `GET`: paginated (`page >= 1`, `1 <= page_size <= 100`, `ListEnvelope` has no total/cursor) | `budget_amount >= 1` (`StrictInt`), `category_id: null` (total) or active `EXPENSE` category, `409` duplicate, `204` delete; render `BudgetStatus` configured/unconfigured verbatim (zero client utilization math, zero division-by-zero). |
| **Tracking (`F3-01`)** | `GET/PUT /tracking/days/{date}`, `POST /tracking/days/{date}/summary` | Non-paginated (`DailyTrackingEnvelope` / `DailySummaryEnvelope`) | `GET` `404` = no covering period; `PUT` supports `{COMPLETE, NO_SPENDING, INCOMPLETE, UNKNOWN}` only (`DAILY_SUMMARY` blocked client-side with `0` calls); `NO_SPENDING` rejects dates with expenses (`409`); `UNKNOWN`/`INCOMPLETE` permit partial expenses (`M-03`) and are never `Rp0`; `POST /summary` requires covering `period_id`, `total_amount >= 1`, optional `note <= 500`, rejects detail dates (`409`); `DAILY_SUMMARY` rendered read-only with `PUT` buttons disabled to prevent silent summary deletion. |
| **Profile & Consent** | `GET/PUT /profile`, `GET/POST /consents` | `GET /profile`: non-paginated; `GET /consents`: paginated inside Stage 1 `ConsentGateController` | `display_name`, `education_level`, `age_group` non-blank `<= 120`; confirmed `200 PUT /profile` **always** followed by app-scoped `consentController.refresh()`, even if `SettingsController` was disposed mid-flight. |
| **Periods** | `GET/POST /periods`, `PUT/DELETE /periods/{id}` | `GET`: paginated (`page >= 1`, `1 <= page_size <= 100`, `start_date.desc,id.desc`, no total/cursor) | `name` 1–120, `end_date >= start_date`, non-negative integer `opening_balance` (`allowZero: true, allowNegative: false`), `status` ∈ `{'ACTIVE', 'CLOSED', 'ARCHIVED'}`, `409` overlap (`23P01`), `DELETE` `204` unlinked or **`422` (`23503`, `ON DELETE NO ACTION`)** when child rows exist. |
| **Categories** | `GET/POST /categories`, `PUT/DELETE /categories/{id}` | `GET`: paginated (`page >= 1`, `1 <= page_size <= 100`, `transaction_type.asc,name.asc,id.asc`, no total/cursor) | `name` 1–100, `INCOME`/`EXPENSE`, `DELETE` `204` soft deactivation (`is_active = false`), `403 FORBIDDEN` on system categories (`owner_id IS NULL`). |

### B. Safe Multi-Page Loading Contract & Per-Loader Inventory (Finding P2)
Because FastAPI `ListEnvelope[T]` ([pagination.py](file:///D:/Flutter/sakuva/backend/app/schemas/pagination.py#L52-L58)) returns `{success, message, data}` with no `total_items` or `has_more` metadata, and `SakuvaFinancialApi` already supports `page` and `pageSize` (max `100`), the following contract applies to **all 6 distinct Stage 2B paginated loaders**:

| Controller | Distinct Paginated Loaders | Truncation Flag(s) |
|---|---|---|
| `BudgetsController` | `listPeriods`, `listCategories`, `listBudgets` (`3`) | `isPeriodsTruncated`, `isCategoriesTruncated`, `isBudgetsTruncated` |
| `TrackingController` | `listPeriods` (`1`) | `isPeriodsTruncated` |
| `SettingsController` | `listPeriods`, `listCategories` (`2`) | `isPeriodsTruncated`, `isCategoriesTruncated` |

**Mandatory behavior verified for every loader:**
1. Request `page = 1..kMaxReferencePages` (`kMaxReferencePages = 10`, `pageSize = 100`).
2. After every `await`, abort immediately if `_disposed || requestId != _streamLoadId`.
3. Deduplicate collected records by stable key (`period.id`, `category.id`, or `'${status.periodId}:${status.categoryId ?? 'TOTAL'}'`).
4. **Early termination:** Stop immediately when `batch.length < 100` (`is*Truncated = false`, no extra page request).
5. **Truncation honesty:** When page `10` (`kMaxReferencePages`) returns exactly `100` records, stop at page `10`, set `is*Truncated = true`, and display a clear UI truncation notice (never silently present a capped slice as complete).
6. **Later-page error handling:** If any page `k >= 2` fails, surface the error via the stream's error state + `'Coba Lagi'` retry—**never** silently present pages `1..k-1` as a complete list.
7. **Zero modifications to excluded Stage 1 files (`SakuvaFinancialApi`) are needed.** Do not introduce a speculative cross-feature pagination abstraction solely to reduce test count; every distinct loader must have integration-level controller test coverage verifying rules 4–6.

---

## 10. Security and Consent Requirements

1. `SessionController` remains the sole authentication owner; `SakuvaApiClient` continues forwarding request-scoped `validAccessToken` and enforcing strict `'success' == false` `ErrorEnvelope` validation.
2. `ConsentGateController` remains unmodified, application-scoped (`main.dart:34`), and fail-closed.
3. **Unconditional app-scoped consent refresh on confirmed profile write (Revision 4):**
   - Every confirmed `200 PUT /api/v1/profile` in `SettingsController.updateProfile()` **must** invoke `await consentController.refresh()`—**even if `SettingsController` was disposed while `PUT /profile` was pending**—while keeping disposed `SettingsController` strictly free of state mutations or notifications.
   - Missing `guardian_acknowledgement` after switching to `'17-18'` causes `GoRouter` to redirect fail-closed to `/app/onboarding` with `NavigationBar` hidden (even if the user navigated to another protected tab while `PUT /profile` was in flight!).
   - Failed, invalid, or truncated `consentController.refresh()` leaves `consentController.isSatisfied == false` so `_AppShellScaffold` / `consentRedirect` blocks protected access immediately—never leaving protected access authorized on stale state.
   - Failed/unconfirmed `PUT /profile` returns `false` and **never** initiates `consentController.refresh()`.
4. System categories (`user_id IS NULL`) remain protected by backend `403 FORBIDDEN` and RLS; Flutter never bypasses authorization or optimistically mutates rejected categories.
5. `kUnder18PolicyValidationNote` is shown whenever `'17-18'` is selected without accepted guardian acknowledgement.
6. Zero secrets, tokens, or real user financial data in code, tests, or fixtures.

---

## 11. Unit, Widget, Regression, and Narrow-Viewport Test Matrix

| Test File | Unit & Contract Coverage (P1 Disposal, P2 Per-Loader Pagination & Revision 4 Cases A–D) | Widget, Security & Narrow-Viewport (`320 × 640 dp`, DPR `1.0`) Coverage |
|---|---|---|
| `test/features/budgets/budgets_page_test.dart` *(New — 2B-1)* | Upfront Rupiah validation (`0` calls); CRUD (`category_id: null`, `204`, `409` duplicate); **P2 per-loader pagination for ALL 3 loaders (`periods`, `categories`, `budgets`)**: `< 100` early stop, page-10 `100`-record truncation (`is*Truncated == true`), page-2 `500` error, no silent partial list; 3-outcome mutation-vs-refresh failure; **P1 disposal**: (a) dispose during pending write → `201`/`200`/`204` returns `true` with `0` follow-up `GET`s & `0` notifications, (b) dispose during pending write → `500`/network error returns `false` with `0` notifications, (c) dispose during follow-up `GET` returns `true` with `0` notifications; filter race & stale `500` (`Completer`); `Completer<void>` single-flight. | Configured + unconfigured budgets verbatim (`'Anggaran belum diatur'`, zero div-by-zero); 0-period empty state; injected controller lifecycle; `320 × 640 dp` with 60+ char period/category names (`takeException() == null`, dropdown open/close, `>= 44 dp` targets, untruncated Rupiah). |
| `test/features/tracking/tracking_page_test.dart` *(New — 2B-2)* | Injected `Asia/Jakarta` date; all 5 displayable statuses; 4 supported `PUT` transitions (`COMPLETE`, `NO_SPENDING`, `INCOMPLETE`, `UNKNOWN`); upfront `0`-call rejection of `DAILY_SUMMARY` on `PUT`, `noCoveringPeriod`, `DAILY_SUMMARY` lock, bad date/Rupiah/note; `404` uncovered date; `409` `NO_SPENDING` & detail-vs-summary conflicts; **P2 pagination for `periods` loader**: `< 100` early stop, page-10 `100`-record truncation (`isPeriodsTruncated == true`), page-2 `500` error, no silent partial list; `recordDailySummary` 3-outcome contract; **P1 disposal** for both `updateStatus` and `recordDailySummary`: (a) dispose during pending `PUT`/`POST` → `200`/`201` returns `true` with `0` follow-up `GET`s & `0` notifications, (b) dispose during pending write → `500`/network error returns `false`, (c) dispose during follow-up `GET` returns `true` with `0` notifications; date-switch race (`Completer`); `Completer<void>` single-flight. | `NO_SPENDING` (confirmed Rp0) vs `UNKNOWN`/`INCOMPLETE` (unconfirmed, not Rp0); read-only `DAILY_SUMMARY` card with untruncated Rupiah & zero Edit/Delete summary actions; `404` empty state; `320 × 640 dp` (`takeException() == null`, `>= 44 dp` targets). |
| `test/features/profile/settings_page_test.dart` *(New — 2B-3)* | Non-negative `opening_balance` (`'0'` valid; `'-1000'`/`'12.5'` rejected with `0` calls); period CRUD (`201`, `200` `ACTIVE`/`CLOSED`/`ARCHIVED`, `409` overlap, `204` delete); category CRUD (`1–100` name validation, `204` soft deactivate); **P2 per-loader pagination for BOTH `periods` and `categories` loaders**: `< 100` early stop, page-10 `100`-record truncation (`is*Truncated == true`), page-2 `500` error, no silent partial list; 3-outcome mutation-vs-refresh failure; **P1 disposal** for period & category mutations (strictly `0` follow-up `GET`s on disposal during pending write; returns `true` on confirmed write, `false` on failed write; `0` post-disposal notifications during follow-up reload); stale read/error discard (`Completer`); `Completer<void>` single-flight. | Settings forms & dialogs; period delete confirmation accurately reflecting `ON DELETE NO ACTION`; injected controller lifecycle; `320 × 640 dp` (`takeException() == null`, dropdown open/close, `>= 44 dp` targets, untruncated Rupiah). |
| `test/features/profile/onboarding_settings_security_test.dart` *(Modified — 2B-3)* | Preserves all 9 existing onboarding tests verbatim; Settings `PUT /profile` → `'17-18'` mandatory `consentController.refresh()` (`isSatisfied == false` on missing guardian); `PUT /profile` `200` + failed `consentController.refresh()` (`500`) returns `true` confirming save while staying fail-closed (`isSatisfied == false`); **Revision 4 Cases A–D (`Completer`):** **Case A** (dispose during pending `PUT /profile` → `200` → returns `true`, `consentController.refresh()` invoked once, `0` SettingsController mutations/notifications), **Case B** (confirmed `PUT` + dispose before/during failed consent refresh → returns `true`, app consent gate fail-closed, `0` SettingsController mutations/notifications), **Case C** (confirmed `PUT` + dispose before consent refresh completes with satisfied consent → returns `true`, `0` SettingsController mutations/notifications), **Case D** (`PUT /profile` fails/network error → returns `false`, `0` consent refresh calls); `DELETE /periods/{id}` `422` FK (`23503`) close/archive guidance; `PUT`/`DELETE` category `403 FORBIDDEN` system-category protection. | Settings-to-Onboarding fail-closed redirect widget test when changing `age_group` to `'17-18'` without guardian acknowledgement. |
| `test/app/stage2b_router_test.dart` *(New — 2B-4)* | Preserves `test/app/router_test.dart` completely unmodified (all 14 existing tests). | NavigationBar transitions to `/app/budgets`, `/app/tracking`, `/app/settings` mount live Stage 2B pages; returning to `/app` remounts `DashboardPage`; Settings `'17-18'` redirect to `/app/onboarding`; failed consent refresh displays fail-closed `'Coba Lagi'` barrier; `financialApi == null` renders `_StageOneRouteSlot`. |

All mocked non-2xx API errors use local `_errorResponse({statusCode, errorCode, message})` emitting `'success': false` and canonical backend codes/messages; all single-flight tests use `Completer<void>` (zero `Future.delayed`).

---

## 12. Validation Strategy (Policy 1 — Future Authorized Execution Only)

Executed per individually authorized sub-stage (`2B-1`, `2B-2`, `2B-3`, `2B-4`):

| Step | Owner | Environment | Exact Command / Action |
|---|---|---|---|
| 1 | Antigravity | Standard Terminal Sandbox (`BypassSandbox: false`) | `dart format` strictly on the authorized files for that sub-stage. |
| 2 | Antigravity | Standard Terminal Sandbox (`BypassSandbox: false`) | Read-only `dart format --output=none --set-exit-if-changed lib test` (stop if any unauthorized file needs formatting). |
| 3 | Antigravity | Standard Terminal Sandbox (`BypassSandbox: false`) | `dart analyze` (must exit `0`, `No issues found!`). |
| 4 | Antigravity | Standard Terminal Sandbox (`BypassSandbox: false`) | Read-only `git status --short -uall -- lib test` and `git diff --stat -- lib test` scope audit; report handoff. |
| 5 | **Owner** | **Host PowerShell** | Execute `flutter test --no-pub`; verify 100% of discovered tests pass with `0` failures and `0` skipped/weakened tests. |

---

## 13. Stage Boundaries, Sequential Cadence & Acceptance Criteria

Sequential owner-gated cadence: **`Stage 2B-1 → Stage 2B-2 → Stage 2B-3 → Stage 2B-4`**. Authorization of one sub-stage never authorizes any subsequent sub-stage.

| Sub-Stage | Exact Authorized Files | Entry Gate | Acceptance Criteria |
|---|---|---|---|
| **2B-1** (`/app/budgets`) | `budgets_controller.dart`, `budgets_page.dart`, `budgets_page_test.dart` (`3`) | Explicit owner approval of Revision 4 + explicit authorization for `2B-1` | Sandbox format/analyze exit `0`; owner Host PowerShell `flutter test --no-pub` 100% pass (`0` failures, `0` skipped) including P1 disposal & P2 3-loader pagination tests; scope strictly 3 files. |
| **2B-2** (`/app/tracking`) | `tracking_controller.dart`, `tracking_page.dart`, `tracking_page_test.dart` (`3`) | `2B-1` owner-verified + explicit authorization for `2B-2` | Sandbox format/analyze exit `0`; owner Host PowerShell `flutter test --no-pub` 100% pass including P1 disposal & P2 periods pagination tests; scope strictly 3 files. |
| **2B-3** (`/app/settings`) | `settings_controller.dart`, `settings_page.dart`, `settings_page_test.dart`, `onboarding_settings_security_test.dart` (`4`) | `2B-2` owner-verified + explicit authorization for `2B-3` | Sandbox format/analyze exit `0`; owner Host PowerShell `flutter test --no-pub` 100% pass (all 9 existing onboarding tests intact, Revision 4 Cases A–D + P1 disposal + P2 2-loader pagination tests passing); scope strictly 4 files. |
| **2B-4** (Final Router) | `lib/app/router.dart`, `test/app/stage2b_router_test.dart` (`2`) | `2B-3` owner-verified + explicit authorization for `2B-4` | Sandbox format/analyze exit `0`; owner Host PowerShell `flutter test --no-pub` 100% pass (including all 14 untouched `router_test.dart` tests); zero live-API `_StageOneRouteSlot` placeholders remain; ready for `CP-05` review. |

---

## 14. Known Risks, Dependencies, and Deferred Items

### Resolved Owner Decisions (No Longer Open)
- ~~Router test placement~~ → **Resolved:** new `test/app/stage2b_router_test.dart`; `test/app/router_test.dart` untouched.
- ~~Opening balance sign policy~~ → **Resolved:** non-negative integer Rupiah (`allowZero: true, allowNegative: false`).
- ~~Execution cadence~~ → **Resolved:** strict sequential `2B-1 → 2B-2 → 2B-3 → 2B-4` with separate owner authorization per sub-stage.
- ~~Settings disposal vs. app-scoped consent refresh~~ → **Resolved (Revision 4):** verified `ConsentGateController` is root-owned (`main.dart:34`), never disposed by pages, and self-guarded (`consent_gate.dart:221,334,364`); confirmed `200 PUT /profile` unconditionally invokes `consentController.refresh()` even after `SettingsController` disposal, while disposed `SettingsController` never mutates its own state or notifies listeners.

### Technical Risks & Mitigations
- **Test teardown ordering when testing Case A/B/C:** In unit tests, `SettingsController.dispose()` must be called **before** `ConsentGateController.dispose()` (matching production where `ConsentGateController` is root-scoped); even if `ConsentGateController` is disposed concurrently, `consent_gate.dart:221` safely returns `_gate` without throwing.
- **Concurrent sign-out during mid-flight `PUT /profile`:** If the user signs out while `PUT /profile` is in flight, `SakuvaApp._syncConsentForSession()` calls `consentController.reset()`, and `SakuvaApiClient` rejects subsequent unauthenticated requests (`UnauthenticatedApiException`), so `ConsentGateController` never authorizes a signed-out session.
- **System vs. user category visibility (`GET /api/v1/categories`):** `Category` DTO omits `is_system`/`user_id`. Mitigated by informational read-only copy and clean `403 FORBIDDEN` handling (matching Next.js) without altering OpenAPI/backend.
- **Period `422` FK constraint error (`DELETE /api/v1/periods/{id}`):** Backend maps PostgreSQL `23503` to `422 VALIDATION_ERROR`. Mitigated by accurate delete confirmation copy (`ON DELETE NO ACTION`) and dedicated `422` guidance recommending `CLOSED`/`ARCHIVED`.
- **Multi-page cap (`kMaxReferencePages = 10` = `1,000` items):** Without server total/cursor metadata in `ListEnvelope`, bounding pagination prevents unbounded request loops while explicit `is*Truncated` UI banners prevent silently displaying partial data as complete.
- **Unresolved Blockers:** **None.** All Stage 2B API methods, schemas, lifecycle guarantees, and DB triggers are verified in place; no excluded files need modification.

### Preserved Governance & Deferred Items
- Stage 2A verification is **closed** (`VERIFICATION_CLOSED`).
- Stage 2B is **ready for planning** (`READY_FOR_STAGE_2B_PLANNING`); **implementation is NOT authorized**.
- Overall `PH-02G` / `CP-05` remains **OPEN** until Stage 2B completes.
- Physical Android UAT remains **deferred**.
- Under-18 institutional/legal validation (`P11-D08`) remains **mandatory prior to any real-user pilot**.
- Git baseline attribution remains limited by the uncommitted multi-phase working tree (`HEAD = 72a8537`, `P11-O07` not authorized).
- `P11-O05` ledger inconsistency in Plan 011 (`L536`) remains deferred to authorized governance closeout (`PH-02H`).
- Plan 011, `docs/DEVELOPMENT_ROADMAP.md`, and Revisions 1–3 remain completely untouched.

---

## 15. Explicit Implementation Authorization Gate

**STOP — IMPLEMENTATION IS NOT AUTHORIZED.**

This document (`PH-02G-Stage-2B` — `Revision 4`) is strictly a planning artifact pending owner review and approval. No Stage 2B implementation, test creation/editing, formatting, static analysis, or Git write operation may begin until the project owner explicitly:

1. Approves **PH-02G Stage 2B Execution Plan Revision 4** (`plans/PH-02G-stage-2B-execution-plan-revision-4.md`).
2. Explicitly authorizes **Stage 2B-1** (and subsequently authorizes `2B-2`, `2B-3`, and `2B-4` individually only after each prior sub-stage passes owner Host PowerShell `flutter test --no-pub` verification).
3. Confirms Policy 1 execution constraints (`BypassSandbox: false`, exact per-stage file scope).
