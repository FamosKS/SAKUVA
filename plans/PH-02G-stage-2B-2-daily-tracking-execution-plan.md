# SAKUVA — PH-02G Stage 2B-2 Execution Plan: Daily Tracking & Daily Summary (`/app/tracking`, `F3-01`) — Revision 3

- **Plan ID:** `PH-02G-Stage-2B-2`
- **Revision:** `Revision 3` (incorporates final technical clarifications on single-flight vs. date navigation and ambiguous `POST` outcomes)
- **Governing Parent Plan:** [plans/PH-02G-stage-2B-execution-plan-revision-4.md](file:///D:/Flutter/sakuva/plans/PH-02G-stage-2B-execution-plan-revision-4.md) (Approved)
- **Prior Verified Stage:** Stage 2B-1 Budget Management ([plans/PH-02G-stage-2B-1-budget-verification-closeout-report.md](file:///D:/Flutter/sakuva/plans/PH-02G-stage-2B-1-budget-verification-closeout-report.md), `VERIFIED — READY FOR FORMAL STAGE 2B-1 CLOSURE`, owner Host PowerShell `00:11 +96: All tests passed!`)
- **Stage:** `2B-2`
- **Target Feature / Route:** Daily Tracking & Daily Summary (`/app/tracking`, roadmap `F3-01`)
- **Planning Status:** `PREPARED — PENDING OWNER REVIEW`
- **Implementation Authorization:** `NOT GRANTED`
- **Sequential Cadence:** `Stage 2B-1 → Stage 2B-2 → Stage 2B-3 → Stage 2B-4` (each sub-stage requires separate explicit owner authorization; **Stage 2B-3 and Stage 2B-4 remain unauthorized**)
- **Project Root:** `D:\Flutter\sakuva`
- **Updated:** `2026-11-25`

### Revision History

| Revision | Summary of Changes |
|---|---|
| **Revision 1** | Initial Stage 2B-2 execution plan for `tracking_controller.dart`, `tracking_page.dart`, and `tracking_page_test.dart` covering all 5 display statuses, 4 `PUT` transitions, read-only `DAILY_SUMMARY`, P1 disposal, and P2 `periods` pagination. |
| **Revision 2** | **P0:** Added immutable mutation request snapshots and 3-domain state separation protecting Date B's view, feedback, and in-flight reads from late Date A mutations. **P1:** Added 3-outcome matrix for `recordDailySummary()`. **P2:** Added 6 mandatory `Completer` concurrency tests and reframed test counts as estimates. |
| **Revision 3** | **Clarification 1 — Single-Flight Write Guard vs. Date Navigation:** Explicitly decoupled `_isSubmitting` (write single-flight only) from `_isLoading` (selected-date read/navigation lifecycle); ensured date navigation and reads remain enabled during a pending Date A write while write controls remain single-flight and re-enable cleanly via `finally` without touching Date B's view/read state or disposed controllers.<br>**Clarification 2 — Definitive Rejection vs. Ambiguous `POST` Outcomes & Safe `GET` Reconciliation:** Verified `create_daily_summary` RPC (`202611230003_refine_daily_tracking_triggers.sql:8–90`, no idempotency key; upsert on `(user_id, tracking_date)`), `errors.py`, and `sakuva_api_client.dart`. Separated `4xx` definitive rejections from ambiguous `5xx`/network/invalid-envelope outcomes; prohibited automatic `POST` retry and false "not persisted" claims; specified bounded single-call read-only `GET /tracking/days/$targetDate` reconciliation with explicit limitations, date-switch/disposal guards, and non-duplicative user feedback. |

---

## 1. Current Implementation Assessment

Read-only repository inspection confirmed the exact Stage 2B-2 starting baseline:

| Layer | Inspected Source | Verified Current State |
|---|---|---|
| **Target Stage 2B-2 Files** | `lib/features/tracking/tracking_controller.dart`, `lib/features/tracking/tracking_page.dart`, `test/features/tracking/tracking_page_test.dart` | **None exist yet** (`Test-Path` returned `False` for all 3). Stage 2B-2 is a clean greenfield creation within the exact 3-file boundary. |
| **Flutter Stage 1 API & DTOs** | [sakuva_financial_api.dart](file:///D:/Flutter/sakuva/lib/features/financial/data/sakuva_financial_api.dart#L85-L97), [sakuva_financial_api.dart](file:///D:/Flutter/sakuva/lib/features/financial/data/sakuva_financial_api.dart#L539-L586), [financial_models.dart](file:///D:/Flutter/sakuva/lib/features/financial/models/financial_models.dart#L418-L522), [sakuva_api_client.dart](file:///D:/Flutter/sakuva/lib/core/network/sakuva_api_client.dart#L123-L160) | All required endpoints and DTOs are already implemented and tested: `listPeriods`, `getDailyTracking`, `updateDailyTracking` (throws `ArgumentError` if passed `TrackingStatus.dailySummary`), `createDailySummary`, `TrackingStatus`, `DailyTracking`, and `DailySummary`. `SakuvaApiClient` maps transport failures to `NetworkApiException` (`statusCode: 0`) and malformed payloads to `InvalidResponseApiException` (`statusCode: 502`). Zero Stage 1 edits required. |
| **Router Slot (`/app/tracking`)** | [lib/app/router.dart](file:///D:/Flutter/sakuva/lib/app/router.dart#L85-L99), [lib/app/router.dart](file:///D:/Flutter/sakuva/lib/app/router.dart#L355-L359) | Navigation tab (`Tracking`, index `3`) exists; `/app/tracking` currently renders `_StageOneRouteSlot`. Router replacement is strictly deferred to **Stage 2B-4** (do NOT touch `router.dart` in Stage 2B-2). |
| **FastAPI Contracts, Errors & SQL RPC** | [schemas/tracking.py](file:///D:/Flutter/sakuva/backend/app/schemas/tracking.py#L12-L112), [api/v1/tracking.py](file:///D:/Flutter/sakuva/backend/app/api/v1/tracking.py#L23-L65), [services/tracking.py](file:///D:/Flutter/sakuva/backend/app/services/tracking.py#L30-L132), [repositories/tracking.py](file:///D:/Flutter/sakuva/backend/app/repositories/tracking.py#L133-L199), [errors.py](file:///D:/Flutter/sakuva/backend/app/core/errors.py#L92-L179), [202611230003_refine_daily_tracking_triggers.sql](file:///D:/Flutter/sakuva/supabase/migrations/202611230003_refine_daily_tracking_triggers.sql#L8-L90) | `GET/PUT /api/v1/tracking/days/{tracking_date}` and `POST /api/v1/tracking/days/{tracking_date}/summary` (`201`) are live and locked. `errors.py` maps client/domain rejections strictly to `4xx` (`400`/`401`/`403`/`404`/`409`/`422`) and upstream failures to `502`. Verified SQL RPC `create_daily_summary` has **no idempotency key**; it executes `INSERT ... ON CONFLICT (user_id, tracking_date) DO UPDATE` inside `tracking_advisory_lock` and updates `daily_tracking_status` to `DAILY_SUMMARY`. |
| **Next.js Portal Reference** | [frontend/app/(user)/tracking/page.tsx](file:///D:/Flutter/sakuva/frontend/app/(user)/tracking/page.tsx#L32-L320) | Confirms supportive Indonesian copy across all 5 statuses, 4 check-in `PUT` options (`COMPLETE`, `NO_SPENDING`, `INCOMPLETE`, `UNKNOWN`), `NO_SPENDING` vs. `INCOMPLETE`/`UNKNOWN` semantics, and `404` uncovered-date guidance linking to Settings. |
| **Stage 2B-1 Closeout Alignment** | [PH-02G-stage-2B-1-budget-verification-closeout-report.md](file:///D:/Flutter/sakuva/plans/PH-02G-stage-2B-1-budget-verification-closeout-report.md) | Establishes locked Stage 2B patterns: `ChangeNotifier` with `required this._api`, P1 disposal-safe mutations, P2 bounded multi-page pagination (`100` × `10`), `State`-owned `TextEditingController` lifecycle, `_errorResponse` test helper (`'success': false`), `Completer<void>` single-flight synchronization, and `320 × 640 dp` narrow-viewport tests. |

---

## 2. Exact Permitted Implementation Scope (3 Files Only)

When separately authorized, Stage 2B-2 implementation is strictly limited to creating these **exact 3 files**:

1. Create: `lib/features/tracking/tracking_controller.dart`
2. Create: `lib/features/tracking/tracking_page.dart`
3. Create: `test/features/tracking/tracking_page_test.dart`

### Explicitly Excluded Files (MUST NOT Be Created or Modified)
- `lib/app/router.dart` and `test/app/router_test.dart` (Stage 2B-4 only).
- All Stage 1, Stage 2A, and Stage 2B-1 source and test files (including `sakuva_financial_api.dart`, `financial_models.dart`, `rupiah_formatter.dart`, `api_error.dart`, `sakuva_theme.dart`, and `lib/features/budgets/*`).
- All Stage 2B-3 (`settings_*`, `onboarding_settings_security_test.dart`) and Stage 2B-4 (`stage2b_router_test.dart`) files.
- `pubspec.yaml`, `pubspec.lock` (zero new dependencies).
- `backend/`, `frontend/`, `supabase/`, `contracts/`, `plans/011-ph02-core-financial-management.md`, `plans/PH-02G-stage-2B-execution-plan-revision-*.md`, and `docs/DEVELOPMENT_ROADMAP.md`.
- Git staging, commits, pushes, resets, or history modifications.

---

## 3. Functional Requirements and Critical Business Rules

All rules below are verified directly against `backend/app/schemas/tracking.py`, `backend/app/services/tracking.py`, `supabase/migrations/202611190003_add_database_mechanisms.sql`, `202611230003_refine_daily_tracking_triggers.sql`, and Revision 4 (Sections 2, 5, 8, and 9):

### A. Five Displayable Statuses vs. Four Supported `PUT` Statuses
| Status | Displayable | Allowed in `PUT /tracking/days/{date}` | Semantics & User Copy |
|---|:---:|:---:|---|
| `COMPLETE` | Yes | **Yes** | Confirmed complete detail recording; shows `confirmedAt` and `detailTransactionIds.length`. |
| `NO_SPENDING` | Yes | **Yes** | Confirmed Rp0 day (`'Tidak Ada Pengeluaran (Rp0 Terkonfirmasi)'`); backend rejects with `409` if detailed expenses exist on that date. |
| `DAILY_SUMMARY` | Yes | **NO (Blocked Client-Side)** | Read-only confirmed aggregate day (`summary.totalAmount`, optional `summary.note`, `confirmedAt`). Created **only** via `POST /tracking/days/{date}/summary`. |
| `INCOMPLETE` | Yes | **Yes** | Unconfirmed partial day (`confirmedAt == null`); explicitly explained as **not counted as Rp0** in spending trends or forecasts. |
| `UNKNOWN` | Yes | **Yes** | Unconfirmed day (`confirmedAt == null`; resets `confirmed_at = null` on `PUT`); explicitly explained as **not counted as Rp0**. |

### B. Read-Only `DAILY_SUMMARY` and Zero Double-Counting Rules
1. **`DAILY_SUMMARY` MUST NOT be submitted via `PUT`:** `TrackingController.updateStatus(TrackingStatus.dailySummary)` rejects immediately with `0` HTTP calls (matching `SakuvaFinancialApi.updateDailyTracking`'s `ArgumentError` guard).
2. **Prevent silent summary deletion when current status is `DAILY_SUMMARY`:** Because PostgreSQL RPC `transition_daily_tracking_status` deletes `daily_expense_summaries` when transitioning away from `DAILY_SUMMARY`, `TrackingController.updateStatus(...)` rejects all `PUT` requests upfront (`0` HTTP calls) while `tracking?.status == TrackingStatus.dailySummary`, and `TrackingPage` disables the 4 check-in buttons with clear read-only explanation.
3. **No invented Edit/Delete summary actions:** Backend exposes only `POST /tracking/days/{date}/summary` (no `PUT` or `DELETE` summary endpoints). `DAILY_SUMMARY` is displayed strictly read-only with complete untruncated `RupiahFormatter.format(summary.totalAmount)`, optional note, `confirmedAt`, and clear guidance that separate detail expenses cannot be added on the same date.
4. **Mutual exclusivity with detailed expenses:** `POST /tracking/days/{date}/summary` is rejected upfront (`0` HTTP calls) when `coveringPeriod == null` or `tracking?.status == TrackingStatus.dailySummary`. When detailed expenses already exist on that date, backend returns `409 CONFLICT` (`Daily summary and detailed expenses cannot exist on the same date`), surfaced with supportive non-judgmental Indonesian guidance.

### C. Date & Rupiah Accuracy Rules
- Default date uses injectable `DateTime Function()? now` defaulting to `_defaultJakartaNow()` (`UTC+7` / `Asia/Jakarta`), formatted strictly as `YYYY-MM-DD`.
- Strict calendar date validation (`YYYY-MM-DD`, rejecting impossible dates such as `2026-02-30` or `2026-13-01`) runs upfront with `0` HTTP calls on invalid input.
- Daily Summary `totalAmount` uses `RupiahFormatter.parse(totalAmountInput)` (`allowZero: false, allowNegative: false`), requiring integer Rupiah `>= 1` (rejecting empty, `0`, negative, decimal, and non-numeric values with `0` HTTP calls).
- Optional `note` is trimmed (`''` normalized to `null`) and validated to `<= 500` characters (`0` HTTP calls on violation), matching `backend/app/schemas/tracking.py:10,21–29`.

---

## 4. Controller Responsibilities, State Separation, and Concurrency Design (`TrackingController`)

File: `lib/features/tracking/tracking_controller.dart`

### A. Constants & Constructor
- `const int kTrackingPageSize = 100;`
- `const int kMaxReferencePages = 10;`
- `const int kMaxDailySummaryNoteLength = 500;`
- `const List<TrackingStatus> kTrackingPutStatuses = <TrackingStatus>[TrackingStatus.complete, TrackingStatus.noSpending, TrackingStatus.incomplete, TrackingStatus.unknown];`
- `TrackingController({required this._api, DateTime Function()? now})` (`_now = now ?? _defaultJakartaNow`).

### B. Explicit Three-Domain State Separation & Single-Flight vs. Navigation Contract (Revision 2 P0 + Revision 3 Clarification 1)

| State Domain | Fields / Scope | Ownership & Concurrency Invariants |
|---|---|---|
| **1. Mutation-In-Progress & Persistence State** | Single-flight `_isSubmitting` + method-local `persisted` | `_isSubmitting` enforces **strict single-flight writes** across the controller (preventing concurrent writes on the same or different dates; no concurrent-write queue is introduced). `_isSubmitting` **never** blocks read or date-navigation operations (`loadForDate`, `stepDate`, `selectToday`, `refresh`). `persisted` is never invalidated by `_loadRequestId`, disposal, or date navigation. |
| **2. Current Selected-Date Read/View State** | `_selectedDate`, `_periods`, `_isPeriodsTruncated`, `_tracking`, `_noCoveringPeriod`, `_isLoading`, `_loadErrorMessage`, monotonic `_loadRequestId` | `_isLoading` tracks **only** active reads for `_selectedDate` (independent of `_isSubmitting`). Read requests check `_disposed || requestId != _loadRequestId` after every `await`. A mutation for `targetDate` **MUST NOT** modify any selected-date view field or increment `_loadRequestId` if `_selectedDate != targetDate`. |
| **3. Post-Mutation Feedback & Refresh State** | `_mutationSuccessMessage`, `_mutationErrorMessage`, `_refreshWarningMessage`, `_needsRefresh` | Scoped strictly to the currently displayed `_selectedDate`. Cleared synchronously on date navigation (`loadForDate`). A mutation for `targetDate` may write feedback or `needsRefresh`/`refreshWarningMessage` **ONLY IF** `!_disposed && _selectedDate == targetDate`. |

#### Explicit Single-Flight & Control Re-Enablement Lifecycle
1. **Navigation & reads remain enabled while `_isSubmitting == true`:** `loadForDate()`, `stepDate()`, `selectToday()`, and `refresh()` do not gate on `_isSubmitting`. On `TrackingPage`, date input, previous/next day buttons, `'Hari Ini'`, `'Muat Tanggal'`, and `'Muat Ulang'` (`refresh`) stay enabled during a pending Date A write so Date B's read/navigation lifecycle is never blocked.
2. **Write controls remain strictly single-flight:** While `_isSubmitting == true`, `updateStatus()` and `recordDailySummary()` immediately return `false` (`0` HTTP calls), and `TrackingPage` disables only the write buttons (4 check-in `PUT` buttons and `'Simpan Ringkasan Harian'`).
3. **Clean control re-enablement on completion:** Every mutation's `finally` block checks `if (!_disposed)` before setting `_isSubmitting = false` and calling `_safeNotify()`. If the user navigated to Date B while Date A's write was pending, clearing `_isSubmitting = false` notifies listeners to re-enable Date B's eligible write buttons (`!noCoveringPeriod && !isDailySummaryReadOnly`) **without** touching Date B's `_selectedDate`, `_tracking`, `_isLoading`, `_loadRequestId`, or feedback.
4. **Zero post-disposal mutations:** If `_disposed == true` when `finally` executes, `_isSubmitting` is not mutated and `notifyListeners()` is never invoked.

### C. Immutable Request Snapshots for Mutations (P0)

Before issuing any HTTP call, every mutating method captures an immutable local snapshot of all request-specific parameters and **never** re-reads mutable `_selectedDate` or `coveringPeriod` after an `await`:

- **`updateStatus(TrackingStatus status)` snapshot:** `targetDate = _selectedDate`, `targetStatus = status`.
- **`recordDailySummary(...)` snapshot:** `targetDate = _selectedDate`, `targetPeriodId = coveringPeriod.id`, `targetAmount = amount`, `targetNote = normalizedNote`.

Every primary write, post-`201` follow-up `GET`, and ambiguous-error reconciliation `GET` uses **only** the captured snapshot values.

### D. Bounded Multi-Page `listPeriods` Loader (Finding P2)
- Private `_fetchAllPeriods({required bool Function() isStale})`:
  1. Requests `page = 1..kMaxReferencePages` (`pageSize = 100`).
  2. Checks `isStale()` (`_disposed || requestId != _loadRequestId`) after every `await`.
  3. Deduplicates collected periods by `period.id`.
  4. Stops immediately when `batch.length < 100` (`isPeriodsTruncated = false`, no extra page request).
  5. When page `10` returns `100` records, stops at page `10` and sets `isPeriodsTruncated = true`.
  6. If any page `k >= 2` throws an error, fails the load cleanly (`loadErrorMessage` set, `_periods` never falsely committed as a complete partial list, and `noCoveringPeriod` is **not** falsely set from an incomplete period fetch).

### E. Read Streams & Date Navigation (`loadForDate`, `stepDate`, `selectToday`, `refresh`)
- Monotonic `_loadRequestId` governs read streams only.
- `loadForDate(String isoDate)` (never blocked by `_isSubmitting`):
  - Validates strict `YYYY-MM-DD` upfront; on invalid format, sets `_mutationErrorMessage` with `0` HTTP calls and returns `false` without altering `_selectedDate`.
  - Synchronously switches `_selectedDate = normalizedDate`, clears prior date's view state (`_tracking = null`, `_noCoveringPeriod = false`, `_loadErrorMessage = null`) and prior date's feedback/refresh state (`_mutationSuccessMessage = null`, `_mutationErrorMessage = null`, `_refreshWarningMessage = null`, `_needsRefresh = false`), increments `_loadRequestId`, sets `_isLoading = true`, and fetches periods + `GET /api/v1/tracking/days/$normalizedDate`.
  - Maps `GET` `404` to `noCoveringPeriod = true`, `_tracking = null`, `_loadErrorMessage = null`; maps `409`/other errors to `_loadErrorMessage`; discards stale responses and stale `500` errors when `_disposed || requestId != _loadRequestId`.

### F. `updateStatus()` Behavior Across Same-Date, Date-Switch, and Disposal
- Upfront guards (`0` HTTP calls, returns `false`): `_disposed || _isSubmitting`, `status == TrackingStatus.dailySummary`, `_noCoveringPeriod == true`, or `_tracking?.status == TrackingStatus.dailySummary`.
- Captures immutable `(targetDate, targetStatus)`, sets `_isSubmitting = true`, clears feedback on `targetDate`, and calls `_api.updateDailyTracking(trackingDate: targetDate, status: targetStatus)`.
- **Confirmed `200` (`persisted = true`):**
  - `_disposed`: returns `true` (`0` post-disposal mutations/notifications).
  - `_selectedDate != targetDate`: returns `true`; does **NOT** increment `_loadRequestId`, overwrite Date B's view/loading state, or write Date A's feedback onto Date B. `finally` clears `_isSubmitting = false` and notifies listeners so Date B controls re-enable.
  - `_selectedDate == targetDate`: increments `_loadRequestId += 1`, updates `_tracking` from the authoritative `200` response, sets `_mutationSuccessMessage`, clears error/refresh warning, returns `true`.
- **`PUT` failure (`persisted == false`):**
  - `_disposed`: returns `false` (`0` post-disposal mutations/notifications).
  - `_selectedDate != targetDate`: returns `false` without touching Date B's view, `_loadRequestId`, or feedback (`finally` clears `_isSubmitting = false`).
  - `_selectedDate == targetDate`: sets `_mutationErrorMessage = formatApiErrorMessage(error)` (distinguishing definitive `4xx` rejection vs. transient connection/server failure cleanly without fabricating local state) and returns `false`.

### G. `recordDailySummary()` Error Classification, Safe `GET` Reconciliation, and Complete Outcome Matrix (Revision 2 P1 + Revision 3 Clarification 2)

No app-scoped `ConsentGateController.refresh()` applies to Tracking (scoped exclusively to `SettingsController.updateProfile()` per Revision 4).

Upfront guards (`0` HTTP calls, returns `false`): `_disposed || _isSubmitting`, `coveringPeriod == null` or `_noCoveringPeriod`, `_tracking?.status == TrackingStatus.dailySummary`, `RupiahFormatter.parse(totalAmountInput) == null`, or trimmed `note.length > 500`.

#### Verified Error Classification (Grounded in `errors.py`, `sakuva_api_client.dart`, and `create_daily_summary`)
- **Definitive API Rejection (`_isDefinitiveApiRejection(Object error)`):** `error is SakuvaApiException && error.statusCode >= 400 && error.statusCode < 500` (covers `400`, `401`, `403`, `404`, `409` `daily_summary_and_detail_conflict`, `422` validation). Backend/PostgreSQL rejected or rolled back the request; **definitively NOT persisted**. Zero follow-up `GET`s, zero `POST` retries.
- **Confirmed `POST` (`201 Created`):** Server returned `DailySummaryEnvelope` (`success: true`); **definitively persisted**.
- **Ambiguous Write Outcome:** `NetworkApiException` (`statusCode == 0`: connection drop/timeout), `InvalidResponseApiException` (`502`: malformed envelope), `SakuvaApiException` with `statusCode >= 500` (`500`/`502`/`503`/`504`), or any other unexpected transport exception. Commit status **cannot** be determined from the `POST` response alone.
  - **Prohibited:** NEVER claim the summary definitely was not saved; NEVER automatically retry `POST`; NEVER claim HTTP idempotency (verified: `create_daily_summary` has no idempotency key and performs an upsert on `(user_id, tracking_date)`).
  - **Safe Read-Only `GET` Reconciliation Strategy:** When an ambiguous `POST` error occurs and the controller is still alive on the original date (`!_disposed && _selectedDate == targetDate`), execute at most **one** read-only reconciliation call: `await _api.getDailyTracking(targetDate)` using the captured immutable `targetDate`:
    1. **Reconciled as matching `DAILY_SUMMARY`** (`status == dailySummary`, `summary != null`, `summary.periodId == targetPeriodId`, `summary.totalAmount == targetAmount`, `summary.note == targetNote`): authoritative server state confirms the matching summary is present! Sync view on `targetDate` (incrementing `_loadRequestId` strictly when `_selectedDate == targetDate`), set `_mutationSuccessMessage`, return **`true`**.
    2. **Reconciled as non-matching `DAILY_SUMMARY`** (`status == dailySummary` with different `periodId`/`totalAmount`/`note`, e.g., written by another device): sync authoritative read-only `_tracking` on `targetDate`, set `_refreshWarningMessage` explaining a different daily summary is already recorded on the server (do not advise resubmitting), return **`false`**.
    3. **Reconciled as non-summary** (`status != dailySummary`, e.g., `UNKNOWN`/`INCOMPLETE`/`COMPLETE`/`NO_SPENDING`): server state confirms no summary exists for `targetDate`; sync `_tracking` on `targetDate`, set `_mutationErrorMessage` stating the summary was not saved and user may review/retry, return **`false`**.
    4. **Reconciliation `GET` fails (or skipped because `_disposed` or `_selectedDate != targetDate`):** commit status remains **unverified**. Return **`false`**. If still alive on `targetDate`, set `_needsRefresh = true` and `_refreshWarningMessage` instructing the user to tap `'Muat Ulang'` first to check whether the summary was saved **before** trying again (never claiming it definitely failed and never advising an immediate duplicate `POST`).
  - **Explicit Limitations of `GET` Reconciliation (Documented Honesty):**
    1. *No server idempotency key or client request ID:* `DailySummary` does not carry a client request nonce, so if another session concurrently wrote the identical `(period_id, total_amount, note)` on `targetDate`, `GET` confirms matching authoritative server state rather than proving which request won.
    2. *Sustained connectivity/server outage:* If the reconciliation `GET` also fails, commit status remains unverified until the user later succeeds with `'Muat Ulang'` (or revisits `targetDate`).
    3. *Navigation away before reconciliation:* If the user navigated to Date B before the ambiguous `POST` error arrived, reconciliation is skipped to avoid unnecessary network traffic for an unmounted date; navigating back to Date A later runs `loadForDate(Date A)` and displays authoritative server state.

#### Complete Outcome Matrix for `recordDailySummary()`

| Outcome | Scenario Variant | Return Value | Persistence Certainty | HTTP Request Count | State Mutation Behavior | Disposal Behavior | User-Facing Feedback |
|---|---|---|---|---|---|---|---|
| **1A. Definitive `POST` Rejection (`4xx`: `400`/`401`/`403`/`404`/`409`/`422`)** | **1A-a. Still on `targetDate` (alive)** | `false` | Definitively NOT persisted | `1` (`POST` only; `0` `GET`s) | Clears `_isSubmitting`; does **not** alter `_tracking` or `_loadRequestId`. | N/A | Sets `_mutationErrorMessage` (maps `409` detail-vs-summary conflict clearly); clears success & refresh warning. |
| | **1A-b. Navigated to Date B while pending (alive)** | `false` | Definitively NOT persisted | `1` (`POST` only; `0` `GET`s) | Clears `_isSubmitting` only. Zero changes to Date B view, `_isLoading`, `_loadRequestId`, or feedback. | N/A | **None written to Date B.** |
| | **1A-c. Disposed while pending** | `false` | Definitively NOT persisted | `1` (`POST` only; `0` `GET`s) | Zero post-disposal state mutations. | Zero `notifyListeners()`, zero exceptions. | None (disposed). |
| **1B. Ambiguous `POST` Outcome (`5xx`, `NetworkApiException`, `InvalidResponseApiException`)** | **1B-a. Still on `targetDate`, recon `GET` finds matching `DAILY_SUMMARY`** | `true` | Reconciled as present on server | `2` (`POST` + 1 read-only recon `GET /days/$targetDate`) | Increments `_loadRequestId += 1` (same date), syncs `_tracking`, clears `_isSubmitting`, `_needsRefresh = false`. | If disposed during recon `GET`: returns `true`, `0` post-disposal notifications. | Sets `_mutationSuccessMessage` confirming summary is recorded on server; `_mutationErrorMessage == null`. |
| | **1B-b. Still on `targetDate`, recon `GET` finds non-matching `DAILY_SUMMARY`** | `false` | Different summary exists on server | `2` (`POST` + 1 recon `GET /days/$targetDate`) | Increments `_loadRequestId += 1` (same date), syncs authoritative read-only `_tracking`, clears `_isSubmitting`. | If disposed during recon `GET`: returns `false`, `0` notifications. | Sets `_refreshWarningMessage` noting another summary is already recorded on server (does not advise re-POST). |
| | **1B-c. Still on `targetDate`, recon `GET` finds `status != DAILY_SUMMARY`** | `false` | Reconciled as NOT persisted | `2` (`POST` + 1 recon `GET /days/$targetDate`) | Increments `_loadRequestId += 1` (same date), syncs `_tracking`, clears `_isSubmitting`, `_needsRefresh = false`. | If disposed during recon `GET`: returns `false`, `0` notifications. | Sets `_mutationErrorMessage` explaining no summary was saved for `targetDate`. |
| | **1B-d. Still on `targetDate`, recon `GET` also fails** | `false` | **Unknown / unverified** | `2` (`POST` + failed recon `GET /days/$targetDate`) | Does **not** alter `_tracking`; sets `_needsRefresh = true`, clears `_isSubmitting`. | If disposed during recon `GET`: returns `false`, `0` notifications. | Sets `_refreshWarningMessage` stating save status is unverified and advising `'Muat Ulang'` first (**never** claims definitely unsaved; **never** encourages immediate re-POST); `_mutationSuccessMessage == null`, `_mutationErrorMessage == null`. |
| | **1B-e. Navigated to Date B (before or during recon `GET`, alive)** | `false` (or `true` if in-flight recon `GET` confirmed match) | Unverified (or matched on Date A) | `1` (if switched before recon) or `2` (if switched during recon `GET`) | Clears `_isSubmitting` only. Zero changes to Date B view, `_isLoading`, `_loadRequestId`, `_needsRefresh`, or feedback. | N/A | **None written to Date B.** |
| | **1B-f. Disposed while `POST` pending** | `false` | Unknown / unverified | `1` (`POST` only; **`0`** recon `GET`s) | Zero post-disposal state mutations. | Zero `notifyListeners()`, zero recon `GET`s, zero exceptions. | None (disposed). |
| **2. `POST` Confirmed (`201`) + Follow-Up `GET` Succeeded** | **2a. Still on `targetDate` throughout (alive)** | `true` | Confirmed persisted | `2` (`POST` + `GET /days/$targetDate`) | Increments `_loadRequestId += 1` (same date), syncs `_tracking = DailySummaryTracking`, clears `_isSubmitting`, `_needsRefresh = false`. | N/A | Sets `_mutationSuccessMessage`; `_mutationErrorMessage == null`. |
| | **2b. Navigated to Date B while `POST` pending (alive)** | `true` | Confirmed persisted | `1` (`POST` only; skips unneeded `GET` for non-selected `targetDate`) | Clears `_isSubmitting` only. Zero changes to Date B view, `_isLoading`, `_loadRequestId`, or feedback. | N/A | **None written to Date B.** |
| | **2c. Navigated to Date B while follow-up `GET` pending (alive)** | `true` | Confirmed persisted | `2` (`POST` + in-flight `GET /days/$targetDate`) | Discards Date A `GET` response; clears `_isSubmitting` only. Zero changes to Date B view, `_isLoading`, `_loadRequestId`, or feedback. | N/A | **None written to Date B.** |
| | **2d. Disposed while `POST` pending** | `true` | Confirmed persisted | `1` (`POST` only; **`0`** follow-up `GET`s) | Zero post-disposal state mutations. | Zero `notifyListeners()`, zero follow-up `GET`s, zero exceptions. | None (disposed). |
| | **2e. Disposed while follow-up `GET` pending** | `true` | Confirmed persisted | `2` (`POST` + in-flight `GET /days/$targetDate`) | Zero post-disposal state mutations. | Zero `notifyListeners()`, zero exceptions. | None (disposed). |
| **3. `POST` Confirmed (`201`) + Follow-Up `GET` Failed** | **3a. Still on `targetDate` (alive)** | `true` | Confirmed persisted | `2` (`POST` + failed `GET /days/$targetDate`) | Does **not** fabricate optimistic `DailySummaryTracking`; sets `_needsRefresh = true`, clears `_isSubmitting`. | N/A | Keeps `_mutationSuccessMessage` confirming summary saved + sets `_refreshWarningMessage` advising `'Muat Ulang'` (**never** advises re-POST); `_mutationErrorMessage == null`. |
| | **3b. Navigated to Date B while follow-up `GET` pending (alive)** | `true` | Confirmed persisted | `2` (`POST` + failed `GET /days/$targetDate`) | Clears `_isSubmitting` only. Zero changes to Date B view, `_isLoading`, `_loadRequestId`, `_needsRefresh`, or feedback. | N/A | **None written to Date B.** |
| | **3c. Disposed while follow-up `GET` pending** | `true` | Confirmed persisted | `2` (`POST` + failed `GET /days/$targetDate`) | Zero post-disposal state mutations. | Zero `notifyListeners()`, zero exceptions. | None (disposed). |

---

## 5. UI, Responsive Layout, and Accessibility Design (`TrackingPage`)

File: `lib/features/tracking/tracking_page.dart`

### A. Lifecycle & Controller Ownership
- `TrackingPage extends StatefulWidget` with `required this.api`, optional `this.controller`, optional `this.now`, optional `this.onNavigateToSettings`.
- Matches Stage 2A / Stage 2B-1 ownership contract: externally injected `controller` initialized once if `!hasInitialized` and never disposed on unmount; page-owned `TrackingController` created in `initState`, re-bound in `didUpdateWidget` if `controller`/`api` changes, disposed in `dispose`.
- All `TextEditingController`s (`_dateController`, `_summaryAmountController`, `_summaryNoteController`) are owned directly by `_TrackingPageState`, initialized in `initState()`, and disposed in `dispose()`.

### B. Material 3 Layout & Narrow-Viewport (`320 × 640 dp`) Safety
Uses `SakuvaTheme` semantic tokens exclusively, supportive Indonesian copy, `>= 44 dp` touch targets, and flat cards (no unnecessary nested cards):

1. **Header Row:** `Expanded(child: Text('Tracking Harian', style: theme.textTheme.headlineSmall))` + `>= 44 dp` refresh `IconButton` (`Key('tracking_refresh_button')`, **remains enabled during `_isSubmitting`**).
2. **Status Banners (Conditional):** `mutationErrorMessage` (`errorContainer`), `mutationSuccessMessage` (`secondaryContainer`), `refreshWarningMessage` (`tertiaryContainer` + `>= 44 dp` `'Muat Ulang'` `OutlinedButton`), `isPeriodsTruncated` notice, and `loadErrorMessage` (when `refreshWarningMessage == null`, with `>= 44 dp` `'Coba Lagi'` `OutlinedButton`).
3. **Date Selector Card (`Key('tracking_date_card')` — remains enabled during `_isSubmitting`):**
   - `TextField` (`Key('tracking_date_input')`, `'Tanggal (YYYY-MM-DD)'`).
   - Narrow-viewport-safe `Wrap` with `>= 44 dp` controls: Previous Day (`44×44`), Next Day (`44×44`), `'Hari Ini'`, and `'Muat Tanggal'`.
4. **Loading / Uncovered Date (`noCoveringPeriod`) / Status Display:**
   - Loading: centered `CircularProgressIndicator` when `isLoading && tracking == null && !noCoveringPeriod`.
   - Uncovered date: `Card(key: const Key('tracking_no_period_card'))` with `>= 44 dp` `'Buka Pengaturan'` button navigating to `/app/settings` (or `onNavigateToSettings`).
   - Status Card (`Key('tracking_status_card')`): renders all 5 statuses distinctly (stacked vertically to avoid `320 dp` horizontal overflow), with `NO_SPENDING` explicitly `'Tidak Ada Pengeluaran (Rp0 Terkonfirmasi)'`, `INCOMPLETE`/`UNKNOWN` explicitly noting the day is unconfirmed and **tidak dihitung sebagai Rp0**, and `DAILY_SUMMARY` rendered strictly read-only (`Key('tracking_daily_summary_readonly_card')`) with complete untruncated Rupiah, optional note, `confirmedAt`, and zero Edit/Delete summary controls.
5. **Status Check-in Actions Card (`Key('tracking_checkin_card')`):**
   - 4 full-width `>= 48 dp` buttons (`COMPLETE`, `NO_SPENDING`, `INCOMPLETE`, `UNKNOWN`), disabled when `isSubmitting || noCoveringPeriod || isDailySummaryReadOnly`, with clear read-only lock notice when `isDailySummaryReadOnly`.
6. **Daily Summary Form Card (`Key('tracking_summary_form_card')`):**
   - Shown only when `coveringPeriod != null && !noCoveringPeriod && !isDailySummaryReadOnly`.
   - Integer Rupiah input, optional note input, and full-width `>= 48 dp` `'Simpan Ringkasan Harian'` button (disabled while `isSubmitting`). Clears inputs on confirmed save while mounted on the same date.

---

## 6. Controller & Widget Testing Strategy (`test/features/tracking/tracking_page_test.dart`)

All mocked non-2xx responses use local `_errorResponse({required int statusCode, required String errorCode, required String message})` emitting `'success': false`; all concurrency, race, and single-flight tests use deterministic `Completer` synchronization with **zero `Future.delayed`**.

*Note: Test counts below are planning estimates, not rigid quotas. Additional isolated tests are permitted during authorized implementation whenever helpful to demonstrate correctness cleanly.*

### Planned Coverage Inventory (Estimated `~26` New Tests)

#### A. Core Date, Statuses, Upfront Guards & Definitive Rejections
1. Injected `Asia/Jakarta` default date (`now`), parsing of all 5 displayable statuses, and `404` uncovered date mapped to `noCoveringPeriod == true`.
2. Upfront `0`-HTTP rejections: `updateStatus(TrackingStatus.dailySummary)`, `updateStatus` while `noCoveringPeriod`, `updateStatus` while current status is `DAILY_SUMMARY`, invalid calendar dates (`2026-02-30`, `bad`), zero/negative/decimal summary Rupiah, and note `> 500` chars.
3. All 4 supported `PUT /tracking/days/{date}` transitions (`COMPLETE`, `NO_SPENDING`, `INCOMPLETE`, `UNKNOWN`) + `409` `NO_SPENDING`-with-expenses conflict + definitive `409`/`422` `POST /summary` rejection (`0` reconciliation `GET`s, `0` `POST` retries).

#### B. P2 `periods` Loader Bounded Pagination
4. `< 100` early termination with deduplication (`isPeriodsTruncated == false`), page-10 `100`-record truncation cap (`isPeriodsTruncated == true`), and page-2 `500` fail-closed error (`loadErrorMessage != null`, `periods` empty, `noCoveringPeriod == false`).

#### C. Three-Outcome Contract, Ambiguous `POST` Reconciliation & P1 Disposal
5. `recordDailySummary` `201` + follow-up `GET` `500` while alive on same `targetDate` → returns `true`, `mutationSuccessMessage != null`, `needsRefresh == true`, `refreshWarningMessage != null`, `mutationErrorMessage == null` (never advises re-POSTing).
6. Ambiguous `POST` failure (`NetworkApiException` / `500`) + read-only reconciliation `GET /days/$targetDate` finds **matching `DAILY_SUMMARY`** → `0` `POST` retries, returns `true`, syncs view, sets `mutationSuccessMessage`.
7. Ambiguous `POST` failure (`500`) + read-only reconciliation `GET /days/$targetDate` finds **non-summary (`UNKNOWN`)** → `0` `POST` retries, returns `false`, syncs view, reports `mutationErrorMessage`.
8. Ambiguous `POST` failure (`NetworkApiException`) + read-only reconciliation `GET /days/$targetDate` **also fails** → `0` `POST` retries, returns `false`, sets `needsRefresh == true` + `refreshWarningMessage` advising `'Muat Ulang'` first (never claims definitely unsaved; never advises immediate re-POST).
9. Ambiguous `POST` failure (`500`) + read-only reconciliation `GET /days/$targetDate` finds **non-matching `DAILY_SUMMARY`** → syncs authoritative read-only summary, returns `false`, sets non-duplicative warning.
10. P1 Disposal — `updateStatus`: dispose while `PUT` is pending → `200` returns `true`, `500`/network error returns `false`, `0` post-disposal mutations/notifications.
11. P1 Disposal — `recordDailySummary` during pending `POST`: dispose while `POST /summary` is pending → `201` returns `true` (`0` follow-up `GET`s), `500`/network error returns `false` (`0` reconciliation `GET`s), `0` post-disposal mutations/notifications.
12. P1 Disposal — `recordDailySummary` during follow-up or reconciliation `GET`: dispose while `GET /days/$targetDate` is pending → `0` post-disposal mutations/notifications; confirmed `201` preserves `true`.
13. Date-switch read race (`Completer`): discards stale read data and stale `500` read errors from superseded dates.

#### D. Single-Flight Write Guard vs. Date Navigation & Mandatory Concurrency Tests (Deterministic `Completer` Only)
14. Deterministic single-flight guard (`Completer<void> firstRequestReachedTransport`): blocks overlapping writes (`updateStatus` and `recordDailySummary`, including on Date B while Date A's write is pending), while **allowing** Date B read/navigation (`loadForDate(Date B)`) to run cleanly, and re-enabling Date B write controls once Date A's write settles.
15. **`PUT` for Date A succeeds after navigation to Date B:** returns `true`, Date B's `_selectedDate`, `_tracking`, and feedback remain intact.
16. **`POST` for Date A succeeds after navigation to Date B:** returns `true`, `POST` targeted Date A with Date A's captured `periodId`, `0` follow-up `GET`s after navigation, Date B's view/loading/feedback remain intact.
17. **`POST` for Date A succeeds, follow-up `GET` fails after navigation to Date B:** follow-up `GET` targeted original Date A, returns `true`, Date B's `_selectedDate`, `_tracking`, `_isLoading`, `_needsRefresh == false`, `_refreshWarningMessage == null`, and `_mutationErrorMessage == null` remain intact.
18. **`GET` for Date B completes before Date A mutation resolves:** Date B's completed `_selectedDate`, `_tracking`, and `_isLoading == false` remain unchanged after Date A's mutation settles.
19. **Date A mutation completion does not invalidate a newer in-flight Date B read:** Date B's pending `GET` stays `_isLoading == true` across Date A mutation completion and then lands cleanly on Date B when resolved.
20. **Date A mutation feedback (success, definitive `4xx` failure, and ambiguous failure) is not misattributed to Date B** (and ambiguous failure after navigation skips reconciliation `GET` cleanly).

#### E. Widget, Accessibility & Narrow-Viewport (`TrackingPage`)
21. Renders `NO_SPENDING` (confirmed Rp0) distinctly from `UNKNOWN` and `INCOMPLETE` (explicitly not Rp0) and exercises check-in `PUT` button flow.
22. Renders `DAILY_SUMMARY` strictly read-only with complete untruncated Rupiah, optional note, disabled check-in `PUT` buttons, read-only lock notice, hidden summary form, and zero Edit/Delete summary controls.
23. Submits Daily Summary form (`POST /summary` payload verification) and transitions cleanly to read-only `DAILY_SUMMARY` view.
24. Renders `404` uncovered-date empty state (`Key('tracking_no_period_card')`) with `>= 44 dp` `'Buka Pengaturan'` CTA callback, plus load error `'Coba Lagi'` retry.
25. Injected `TrackingController` initializes once across parent rebuilds and is not disposed when `TrackingPage` unmounts.
26. `320 × 640 dp` (`devicePixelRatio = 1.0`, `addTearDown(tester.view.reset)`) narrow-viewport test across `UNKNOWN` (with summary form) and `DAILY_SUMMARY` (with long note and `Rp1.250.000`): `tester.takeException() == null`, all interactive controls `>= 44 dp` (`48 dp` primary/check-in buttons), and complete untruncated Rupiah.

- **Estimated full-suite count after Stage 2B-2:** `~122` tests (`96` verified Stage 2B-1 baseline + `~26` estimated new Tracking tests) — strictly an estimate; acceptance is governed by observable behavior and data integrity.

---

## 7. Verification Strategy (Policy 1 — Only After Separate Approval)

| Step | Owner | Environment | Exact Command | Expected Outcome |
|---|---|---|---|---|
| 1 | Antigravity | Standard Terminal Sandbox (`BypassSandbox: false`) | `dart format lib/features/tracking/tracking_controller.dart lib/features/tracking/tracking_page.dart test/features/tracking/tracking_page_test.dart` | Exit `0` |
| 2 | Antigravity | Standard Terminal Sandbox (`BypassSandbox: false`) | `dart format --output=none --set-exit-if-changed lib test` | Exit `0`, `0` files changed |
| 3 | Antigravity | Standard Terminal Sandbox (`BypassSandbox: false`) | `dart analyze` | Exit `0`, `No issues found!` |
| 4 | Antigravity | Standard Terminal Sandbox (`BypassSandbox: false`) | Read-only `git status --short -uall -- lib test` and `git diff --stat -- lib test` | Exit `0`; strictly the 3 Stage 2B-2 files added, zero unauthorized files touched |
| 5 | **Owner** | **Host PowerShell** | `flutter test --no-pub` | Exit `0`; `100%` of discovered tests pass (`~122` estimated), `0` failures, `0` skipped |

---

## 8. Acceptance Criteria (Observable Behavior & Data Integrity)

1. **Scope integrity:** Only the exact 3 authorized Stage 2B-2 files (`tracking_controller.dart`, `tracking_page.dart`, `tracking_page_test.dart`) are created; zero other source, test, router, backend, frontend, contract, dependency, or plan files are modified.
2. **Status semantics & zero double-counting:** All 5 displayable statuses are clearly distinguished (`NO_SPENDING` = confirmed Rp0; `INCOMPLETE`/`UNKNOWN` = unconfirmed, not Rp0); `DAILY_SUMMARY` is blocked client-side on `PUT` (`0` calls), locks check-in `PUT` buttons when active, and exposes zero invented Edit/Delete summary controls.
3. **Single-flight & navigation separation:** `_isSubmitting` enforces strict single-flight writes without blocking Date B read/navigation (`_isLoading`), re-enables eligible write controls cleanly on completion, and never mutates state or notifies after `dispose()`.
4. **Immutable snapshot & date-switch race integrity:** Mutations use captured `(targetDate, targetPeriodId, ...)` snapshots across primary writes, follow-up `GET`s, and reconciliation `GET`s; late Date A responses never overwrite Date B's view, never misattribute feedback, and never invalidate newer in-flight Date B reads.
5. **Definitive vs. ambiguous `POST` handling & safe `GET` reconciliation:** `4xx` rejections fail cleanly with `0` reconciliation calls; ambiguous `5xx`/network/invalid-envelope outcomes never claim "definitely not persisted", never auto-retry `POST`, perform bounded read-only `GET /days/$targetDate` reconciliation when alive on `targetDate`, and guide the user to `'Muat Ulang'` rather than duplicate submission if commit status remains unverified.
6. **Three-outcome & P1 disposal integrity:** Confirmed `201`/`200` writes return `true` even on disposal or follow-up `GET` failure without advising re-POSTing or emitting post-disposal notifications.
7. **Bounded pagination integrity (P2):** `listPeriods` implements bounded multi-page loading (`100` × `10`), deduplication, early stop on `< 100`, explicit `isPeriodsTruncated` signaling, and fail-closed later-page error handling.
8. **Input accuracy, responsive layout & verification:** Strict `YYYY-MM-DD` date, integer Rupiah `>= 1`, and `<= 500` char note validation reject invalid inputs with `0` calls; `320 × 640 dp` renders cleanly with `>= 44 dp` targets and untruncated Rupiah; sandbox `dart format`/`dart analyze` exit `0` and owner Host PowerShell `flutter test --no-pub` passes 100%.

---

## 9. Risks, Assumptions, and Unresolved Decisions

### Risks & Mitigations
| Risk | Impact | Mitigation |
|---|---|---|
| Ambiguous `POST /summary` failure (`5xx`/network drop) treated as "not saved" and blindly retried | Accidental overwrite of committed summary or confusing error | Separate `4xx` definitive rejections from ambiguous failures; never auto-retry `POST`; perform single read-only `GET /days/$targetDate` reconciliation when alive on `targetDate`, or surface `'Muat Ulang'` guidance if still unverified. |
| Global `_isSubmitting` blocking date browsing during slow write | Sluggish/frozen navigation on other dates | Decouple `_isSubmitting` (write controls only) from `_isLoading` (read/navigation controls stay enabled); re-enable write controls in `finally` when `!_disposed`. |
| Late Date A mutation overwriting Date B view or cancelling Date B's in-flight read | Wrong status displayed or dropped Date B load | Capture immutable request snapshots before network calls; gate view/feedback updates and `_loadRequestId` increment strictly on `!_disposed && _selectedDate == targetDate`. |
| Calling `PUT /tracking/days/{date}` while `DAILY_SUMMARY` is active | Silent deletion of `daily_expense_summaries` by SQL RPC | Enforce upfront controller guard (`0` HTTP calls) and disabled check-in buttons when `tracking?.status == TrackingStatus.dailySummary`. |
| Partial `periods` fetch (`page >= 2` error) producing false `noCoveringPeriod` | Blocks valid Daily Summary entry | Fail load closed on any `listPeriods` page error (`loadErrorMessage` + `'Coba Lagi'`), never committing partial pages or setting `noCoveringPeriod = true`. |
| `TextEditingController` disposal race | Runtime exception | Own all 3 `TrackingPage` `TextEditingController`s directly in `_TrackingPageState` (`initState` / `dispose`). |

### Verified Assumptions & Known Limitations
- **No backend idempotency key on `POST /tracking/days/{date}/summary`:** Verified in `202611230003_refine_daily_tracking_triggers.sql:64–90`; `GET` reconciliation confirms authoritative server state rather than a client request nonce, and sustained network failure leaves status unverified until `'Muat Ulang'` succeeds.
- Stage 1 `SakuvaFinancialApi` and DTOs need zero edits; `/app/tracking` router wiring stays deferred to Stage 2B-4.
- Under-18 institutional/legal validation (`P11-D08`), physical Android UAT, and live end-to-end integration testing remain deferred per Revision 4 Section 14.

### Unresolved Decisions
- **None.**

---

## 10. Explicit Owner Approval Gate

**STOP — IMPLEMENTATION IS NOT AUTHORIZED.**

This document (`PH-02G-Stage-2B-2` — `Revision 3`, status `PREPARED — PENDING OWNER REVIEW`) is strictly a planning artifact. Implementation authorization is **NOT GRANTED**. Stage 2B-3 and Stage 2B-4 remain unauthorized. No Stage 2B-2 implementation, formatting, analysis, testing, or Git write operations may begin until the project owner explicitly approves Revision 3 and authorizes creation of the exact 3 Stage 2B-2 files under Policy 1 constraints (`BypassSandbox: false`).
