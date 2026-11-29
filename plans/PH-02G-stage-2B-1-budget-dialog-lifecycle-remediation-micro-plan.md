# SAKUVA — PH-02G Stage 2B-1 Budget Dialog Lifecycle Remediation Micro-Plan (Revision 2)

- **Plan ID:** `PH-02G-Stage-2B-1-Remediation`
- **Revision:** `Revision 2` (incorporates owner review findings on Revision 1)
- **Governing Parent Plan:** `plans/PH-02G-stage-2B-execution-plan-revision-4.md` (Approved)
- **Authoring Mode:** Planning Only — Planning-Document Revision Only
- **Status:** `PENDING_OWNER_REVIEW`
- **Implementation Status:** `IMPLEMENTATION_NOT_AUTHORIZED`
- **Project Root:** `D:\Flutter\sakuva`
- **Updated:** `2026-11-25`

### Revision History

| Revision | Summary of Changes |
|---|---|
| **Revision 1** | Initial micro-plan analyzing `TextEditingController` post-disposal exception in `_showBudgetDialog()` and proposing `_BudgetDialog` (`StatefulWidget`) extraction + `_BudgetDialogResult`. |
| **Revision 2** | Removed duplicate dropdown normalization from `_BudgetDialogState.initState()` (caller owns input normalization); removed unsubstantiated `_isClosing` double-pop guard; strengthened `_BudgetDialogResult` immutability contract (value-only snapshot captured before `Navigator.pop`); explicitly reconciled preserved vs. augmented vs. new tests across Sections 6, 7, and 10 (`78 + 15 + 3 = 96` full-suite tests). |

---

## 1. Problem Summary and Confirmed Evidence

Stage 2B-1 implementation passed sandbox `dart format` (`0` changed across `45` files) and `dart analyze` (`No issues found!`), but owner Host PowerShell `flutter test --no-pub` verification is blocked by one reproducible widget-test failure.

### Confirmed Failure Evidence
- **Failing Test:** `BudgetsPage widget and responsive tests renders configured and unconfigured budgets verbatim without division-by-zero and opens prefilled configure dialog` in [budgets_page_test.dart](file:///D:/Flutter/sakuva/test/features/budgets/budgets_page_test.dart#L1341-L1452).
- **Reported Exception:**
  ```text
  A TextEditingController was used after being disposed.

  Relevant widget:
  TextField-[<'budget_dialog_amount'>]

  Location:
  lib/features/budgets/budgets_page.dart:185
  ```
- **Observed Code in [budgets_page.dart](file:///D:/Flutter/sakuva/lib/features/budgets/budgets_page.dart#L87-L233):**
  - Line 105 creates a method-local `final amountCtrl = TextEditingController(...)` inside `_BudgetsPageState._showBudgetDialog()`.
  - Lines 109–124 already compute and normalize `selectedPeriodId` against `periods` and `selectedCategoryId` against `categoryOptions`.
  - Line 126 opens `showDialog<bool>(...)` with `StatefulBuilder` and binds `amountCtrl` to `TextField(key: const Key('budget_dialog_amount'), controller: amountCtrl)` at lines 185–194.
  - Line 201 (`Batal`) calls `Navigator.of(dialogContext).pop(false)` and line 207 (`Simpan`) calls `Navigator.of(dialogContext).pop(true)`.
  - Lines 215–230 await `_activeController.createBudget(...)` or `_activeController.updateBudget(...)` when `submit == true && mounted`.
  - Line 232 calls `amountCtrl.dispose()` immediately after `showDialog()` (and any mock-resolved mutation) completes.

---

## 2. Root-Cause Analysis (Confirmed Facts vs. Hypotheses)

### Confirmed Facts (Directly Verified in Repository Source)
1. **Controller ownership is decoupled from dialog route unmount:** `amountCtrl` is instantiated inside `_showBudgetDialog()` (`budgets_page.dart:105`) and disposed unconditionally at the end of `_showBudgetDialog()` (`budgets_page.dart:232`), rather than inside a `State.dispose()` tied to the dialog subtree's unmount.
2. **Failing test focuses and enters text into the dialog's `TextField` before popping:** In `budgets_page_test.dart:1439–1444`, the test enters `'150000'` into `TextField-[<'budget_dialog_amount'>]`, taps `budget_dialog_save` (`Navigator.pop(true)`), and runs `tester.pumpAndSettle()`.
3. **`MockClient` resolves the post-dialog mutation without advancing Flutter's frame clock:** In the failing test, `createBudget()` (mocked `POST /api/v1/budgets` + follow-up `GET /api/v1/budgets`) completes via Dart microtasks before the dialog route's reverse transition frames are pumped, causing `amountCtrl.dispose()` at line 232 to execute while the dialog route is still closing.
4. **The existing narrow-viewport test did not focus or enter text into `budget_dialog_amount`:** In `budgets_page_test.dart:1688–1706`, the dialog opened and cancelled without typing into `budget_dialog_amount`.
5. **No controller defect exists in `BudgetsController`:** Inspection of [budgets_controller.dart](file:///D:/Flutter/sakuva/lib/features/budgets/budgets_controller.dart#L1-L481) confirms `BudgetsController` owns zero `TextEditingController` instances and has no lifecycle coupling to dialog widgets.

### Framework Lifecycle Mechanism (Verified Flutter Behavior)
- Calling `Navigator.of(dialogContext).pop(result)` inside `showDialog()` resolves the `showDialog()` `Future` **immediately** when popping begins, while the `DialogRoute` remains mounted in the `Overlay` for its reverse transition animation (`~150 ms`) before `OverlayEntry.remove()` unmounts the subtree and invokes `State.dispose()`.
- Disposing `amountCtrl` at `budgets_page.dart:232` therefore executes while `TextField-[<'budget_dialog_amount'>]` is still mounted inside the closing `DialogRoute`. On subsequent frames pumped by `tester.pumpAndSettle()`, the still-mounted `TextField` / `EditableTextState` accesses the disposed controller and throws `A TextEditingController was used after being disposed`.
- The same premature-disposal hazard exists on `'Batal'` or barrier dismissal whenever the user has focused or entered text in `budget_dialog_amount`.

*(Out-of-scope observation: Stage 2A's [transactions_page.dart](file:///D:/Flutter/sakuva/lib/features/transactions/transactions_page.dart#L162-L547) uses a similar local controller pattern; it is explicitly excluded from Stage 2B-1 and MUST NOT be touched.)*

---

## 3. Proposed Design and Lifecycle Ownership

### Explicit Ownership Boundary

| Responsibility | Owner |
|---|---|
| Guard empty periods, build canonical `categoryOptions`, compute & normalize `initialPeriodId` (against `periods`) and `initialCategoryId` (against `categoryOptions`), and determine `initialAmountText` | `_BudgetsPageState._showBudgetDialog()` |
| Own `TextEditingController` lifecycle (`initState` / `dispose`), own transient `_selectedPeriodId` and `_selectedCategoryId` selection state, capture immutable value snapshot before popping | `_BudgetDialogState` (private `StatefulWidget` `_BudgetDialog`) |
| Receive immutable `_BudgetDialogResult?` (`null` on cancel/dismiss) and dispatch to existing `BudgetsController.createBudget()` or `updateBudget()` while `mounted` | `_BudgetsPageState._showBudgetDialog()` |

### Proposed Private Types (Local to `lib/features/budgets/budgets_page.dart`)

#### A. Strict Value-Only Immutable Result — `_BudgetDialogResult`
```dart
final class _BudgetDialogResult {
  const _BudgetDialogResult({
    required this.periodId,
    required this.categoryId,
    required this.amountInput,
  });

  final String periodId;
  final String? categoryId;
  final String amountInput;
}
```
- Contains **only** immutable value data (`String periodId`, `String? categoryId`, `String amountInput`).
- **No** `TextEditingController`, mutable form state, `BuildContext`, callback, or mutable collection may escape `_BudgetDialog`.
- `amountInput` (`_amountController.text`) is captured into `_BudgetDialogResult` **before** calling `Navigator.of(context).pop(result)`.
- Cancellation (`Batal`), barrier tap, or back navigation returns `null` and triggers zero mutations.

#### B. Minimal Private `StatefulWidget` — `_BudgetDialog`
- **Constructor Parameters (pre-validated immutable inputs from `_showBudgetDialog()`):**
  - `required String title` (`'Tambah Anggaran'` or `'Edit Anggaran'`)
  - `required List<FinancialPeriod> periods` (non-empty)
  - `required List<({String? value, String label})> categoryOptions` (canonical list starting with `(value: null, label: 'Total Periode')` + active expense categories)
  - `required String initialPeriodId` (already validated by caller against `periods`)
  - `required String? initialCategoryId` (already validated by caller against `categoryOptions`)
  - `required String initialAmountText`
- **Owned State (`_BudgetDialogState`):**
  - `late final TextEditingController _amountController;` created in `initState()` with `text: widget.initialAmountText` and disposed **exclusively** in `_BudgetDialogState.dispose()`.
  - `late String _selectedPeriodId;` initialized directly from `widget.initialPeriodId` in `initState()` (no duplicate normalization).
  - `String? _selectedCategoryId;` initialized directly from `widget.initialCategoryId` in `initState()` (no duplicate normalization).
  - No extra defensive state (no `_isClosing` flag).
  - Preserves exact widget keys (`budget_dialog_period`, `budget_dialog_category`, `budget_dialog_amount`, `budget_dialog_save`), adds non-breaking `Key('budget_dialog_cancel')` on `'Batal'`, preserves `isExpanded: true`, canonical `selectedItemBuilder` (single-line ellipsis on collapsed label only; full text in popup items), `>= 44 dp` action button targets, and existing Indonesian labels.
- **Lifecycle Guarantee:** Flutter unmounts `_BudgetDialog` and invokes `_BudgetDialogState.dispose()` only after the `DialogRoute` reverse transition completes and `TextField-[<'budget_dialog_amount'>]` has detached from `_amountController`.

#### C. Thin Caller Orchestration — `_BudgetsPageState._showBudgetDialog()`
- Guards `if (periods.isEmpty) return;`.
- Builds `categoryOptions` and normalizes `initialPeriodId` and `initialCategoryId` using the existing caller logic (`budgets_page.dart:97–124`).
- Calls `final result = await showDialog<_BudgetDialogResult>(context: context, builder: (_) => _BudgetDialog(...));`.
- Guards `if (result == null || !mounted) return;`.
- Dispatches `result.periodId`, `result.categoryId`, and `result.amountInput` to existing `_activeController.createBudget(...)` (when `existing == null`) or `_activeController.updateBudget(...)` (when `existing.id != null`).

---

## 4. Exact Implementation File Inventory

Strict two-file implementation scope within Stage 2B-1:

| File | Planned Action | Rationale |
|---|---|---|
| [lib/features/budgets/budgets_page.dart](file:///D:/Flutter/sakuva/lib/features/budgets/budgets_page.dart) | **Modify** | Extract `_BudgetDialogResult` and `_BudgetDialog` (`StatefulWidget`), move `TextEditingController` and dropdown selection state into `_BudgetDialogState`, keep input normalization and result dispatch in `_showBudgetDialog()`. |
| [test/features/budgets/budgets_page_test.dart](file:///D:/Flutter/sakuva/test/features/budgets/budgets_page_test.dart) | **Modify** | Preserve all 15 existing tests (adding `expect(tester.takeException(), isNull)` to the 1 previously failing widget test) and add 3 non-redundant dialog lifecycle regression tests. |
| [lib/features/budgets/budgets_controller.dart](file:///D:/Flutter/sakuva/lib/features/budgets/budgets_controller.dart) | **Untouched** | Zero `TextEditingController` ownership and zero controller defects; remains unmodified. |

---

## 5. Detailed Implementation Sequence

1. **Add `_BudgetDialogResult` and `_BudgetDialog` / `_BudgetDialogState` in `lib/features/budgets/budgets_page.dart`:**
   - Define immutable value-only `_BudgetDialogResult` (`periodId`, `categoryId`, `amountInput`).
   - Implement minimal `_BudgetDialog extends StatefulWidget` with `_BudgetDialogState` owning `_amountController`, `_selectedPeriodId`, and `_selectedCategoryId`, capturing `_amountController.text` into `_BudgetDialogResult` before `Navigator.of(context).pop(result)`, and disposing `_amountController` exclusively in `dispose()`.
2. **Simplify `_BudgetsPageState._showBudgetDialog()` in `lib/features/budgets/budgets_page.dart`:**
   - Retain existing period/category normalization and `initialAmountText` computation in `_showBudgetDialog()`.
   - Remove local `amountCtrl`, local `StatefulBuilder`, and post-`showDialog` `amountCtrl.dispose()`.
   - Await `showDialog<_BudgetDialogResult>(...)`; if `result != null && mounted`, dispatch to `_activeController.createBudget(...)` or `_activeController.updateBudget(...)`.
3. **Update `test/features/budgets/budgets_page_test.dart`:**
   - Preserve all 15 existing tests without weakening, removing, skipping, or replacing any existing assertion.
   - Add `expect(tester.takeException(), isNull)` to the existing configured/unconfigured dialog test after submit + `pumpAndSettle()`.
   - Add the 3 non-redundant regression tests specified in Section 6.
4. **Run Policy 1 Sandbox Validation:**
   - Format strictly the 2 modified files, verify `dart format --output=none --set-exit-if-changed lib test` (`0` changed), run `dart analyze` (`No issues found!`), and run read-only Git scope audit.
5. **Hand Off to Owner for Host PowerShell Verification:**
   - Owner runs `flutter test --no-pub` in Host PowerShell and verifies `96/96` pass (`0` failures, `0` skipped).

---

## 6. Reconciled Regression-Test Plan and Exact Test Inventory

### A. Complete Reconciled Test Count Breakdown

| Category | Scope / File | Count | Status |
|---|---|---:|---|
| Prior verified Stage 2A test suite | Existing Stage 1 & Stage 2A test files (untouched) | `78` | Preserved untouched |
| Existing Stage 2B-1 controller unit tests | `budgets_page_test.dart` (validation/CRUD `2`, P2 3-loader pagination `3`, 3-outcome/P1 disposal/concurrency `6`) | `11` | Preserved untouched |
| Existing Stage 2B-1 widget tests (no changes) | `budgets_page_test.dart` (0-period empty state `1`, injected controller lifecycle `1`, `320×640` narrow viewport `1`) | `3` | Preserved untouched |
| Existing Stage 2B-1 widget test (additive assertion only) | `budgets_page_test.dart` (`renders configured and unconfigured budgets verbatim without division-by-zero and opens prefilled configure dialog`) | `1` | Existing assertions preserved verbatim + additive `expect(tester.takeException(), isNull)` |
| **New Stage 2B-1 dialog lifecycle regression tests** | `budgets_page_test.dart` (Tests #1–#3 below) | `3` | Newly added |
| **Total in `budgets_page_test.dart`** | `11` unit + `7` widget | **`18`** | |
| **Total expected full repository suite** | `78 + 15 + 3` | **`96`** | |

### B. Specific Existing Augmentation and New Tests (Non-Redundant)

1. **Existing test augmented (all existing assertions preserved verbatim):**
   - `renders configured and unconfigured budgets verbatim without division-by-zero and opens prefilled configure dialog`: keeps configured (`75%`, `125%`) and unconfigured (`'Anggaran belum diatur'`) rendering checks and `'Atur Anggaran'` prefilled `POST` payload check intact; adds `expect(tester.takeException(), isNull)` after tapping `budget_dialog_save` and `pumpAndSettle()` to assert clean route exit with zero disposed-controller exception.
2. **New Test 1 — New budget dialog open, default prefill, exact `POST` payload, and clean exit:**
   - Taps `Key('budgets_add_button')` to open `'Tambah Anggaran'`.
   - Verifies default prefill: active period `_kPeriodB` (`'November 2026'`), category `'Total Periode'` (`null`), and empty `budget_dialog_amount`.
   - Enters `'450000'`, taps `Key('budget_dialog_save')`, pumps through closing transition (`pump()` + `pumpAndSettle()`).
   - Verifies exact `POST /api/v1/budgets` payload `{'period_id': _kPeriodB, 'category_id': null, 'budget_amount': 450000}` and `expect(tester.takeException(), isNull)`.
3. **New Test 2 — Edit budget dialog prefill, exact `PUT` payload, and clean exit:**
   - Taps `Key('budget_edit_$_kBudgetFood')` on configured category budget (`_kPeriodB`, `_kCatFood`, `200000`).
   - Verifies `'Edit Anggaran'` prefills `_kPeriodB`, `_kCatFood`, and amount `'200000'`.
   - Enters `'275000'`, taps `Key('budget_dialog_save')`, pumps through closing transition (`pumpAndSettle()`).
   - Verifies exact `PUT /api/v1/budgets/$_kBudgetFood` payload `{'period_id': _kPeriodB, 'category_id': _kCatFood, 'budget_amount': 275000}` and `expect(tester.takeException(), isNull)`.
4. **New Test 3 — Cancel after entering text closes cleanly with zero mutation and zero disposed-controller exception:**
   - Opens `'Tambah Anggaran'`, focuses and enters `'999000'` into `Key('budget_dialog_amount')`.
   - Taps `'Batal'` (`Key('budget_dialog_cancel')`), pumps through closing transition (`pump()` + `pumpAndSettle()`).
   - Verifies dialog is dismissed (`find.byKey(const Key('budget_dialog_amount'))` finds nothing), `0` `POST`/`PUT` calls occurred, and `expect(tester.takeException(), isNull)`.

*(Existing narrow-viewport `320 × 640 dp` test remains completely untouched and continues validating 60+ char period/category names, dropdown open/close, `>= 44 dp` touch targets, and untruncated Rupiah amounts.)*

---

## 7. Validation Commands and Expected Results (Policy 1 — Only After Approval)

| Step | Owner | Environment | Exact Command | Expected Outcome |
|---|---|---|---|---|
| 1 | Antigravity | Standard Terminal Sandbox (`BypassSandbox: false`) | `dart format lib/features/budgets/budgets_page.dart test/features/budgets/budgets_page_test.dart` | Exit `0` |
| 2 | Antigravity | Standard Terminal Sandbox (`BypassSandbox: false`) | `dart format --output=none --set-exit-if-changed lib test` | Exit `0`, `0` files changed across `45` files |
| 3 | Antigravity | Standard Terminal Sandbox (`BypassSandbox: false`) | `dart analyze` | Exit `0`, `No issues found!` |
| 4 | Antigravity | Standard Terminal Sandbox (`BypassSandbox: false`) | `git status --short -uall -- lib test` and `git diff --stat -- lib test` | Exit `0`; only Stage 2B-1 files affected (`budgets_controller.dart` untouched) |
| 5 | **Owner** | **Host PowerShell** | `flutter test --no-pub` | Exit `0`; **`96/96`** tests pass (`78` Stage 2A baseline + `15` existing Stage 2B-1 + `3` new dialog regression tests), `0` failures, `0` skipped |

---

## 8. Scope Exclusions and Security Constraints

- **Explicitly Excluded (MUST NOT Be Touched):**
  - `lib/features/budgets/budgets_controller.dart` (no changes required).
  - `lib/app/router.dart` (Stage 2B-4 only) and `test/app/router_test.dart`.
  - All Stage 1 and Stage 2A files (including `lib/features/transactions/transactions_page.dart`).
  - Stage 2B-2 (Tracking) and Stage 2B-3 (Settings) files.
  - `pubspec.yaml`, `pubspec.lock`, `backend/`, `frontend/`, `supabase/`, `contracts/`, `plans/011-ph02-core-financial-management.md`, `plans/PH-02G-stage-2B-execution-plan-revision-{1,2,3,4}.md`, and `docs/DEVELOPMENT_ROADMAP.md`.
  - Git staging, commits, pushes, resets, or history changes.
- **Security & Operational Constraints:**
  - `BypassSandbox: false` mandatory throughout; no sandbox bypass or alternate execution environment.
  - Never run `flutter test` inside the Antigravity sandbox.
  - No remote Supabase access, network calls, secrets, or personal data.
  - Preserve existing `BudgetsController` validation, integer Rupiah enforcement, single-flight guard, P1 disposal guarantees, and P2 pagination contracts untouched.

---

## 9. Risks and Mitigation

| Risk | Impact | Mitigation |
|---|---|---|
| `BudgetsPage` unmounts while `_BudgetDialog` is open or dismissing | Calling `_activeController` on an unmounted page | Check `if (result == null || !mounted) return;` in `_showBudgetDialog()` after `await showDialog()`. `_BudgetDialogState.dispose()` still cleans up `_amountController` safely on route unmount. |
| `selectedItemBuilder` index drift on `'Total Periode'` (`null`) sentinel | Wrong collapsed label or `RangeError` | Derive both `items` and `selectedItemBuilder` inside `_BudgetDialogState` from the exact same `widget.categoryOptions` list passed by `_showBudgetDialog()`. |
| Unvalidated `initialPeriodId`/`initialCategoryId` passed to `_BudgetDialog` | `DropdownButtonFormField` assertion error | Maintain explicit caller normalization in `_showBudgetDialog()` before constructing `_BudgetDialog`, verifying `initialPeriodId` exists in `periods` and `initialCategoryId` exists in `categoryOptions`. |
| Leakage of controller or mutable dialog state to caller | Reintroduces disposal or mutation race | Enforce value-only `_BudgetDialogResult` (`String periodId`, `String? categoryId`, `String amountInput`) constructed from `_amountController.text` before `Navigator.of(context).pop(result)`. |
| Regression on existing validation, mutation success/refresh-warning, or API payloads | Functional drift | Keep `BudgetsController` untouched and verify exact `POST` and `PUT` JSON payloads across prefilled configure, new budget, and edit budget widget tests. |

---

## 10. Acceptance Criteria

1. `_BudgetDialog` (`StatefulWidget`) owns `TextEditingController` and transient period/category selection state in `_BudgetDialogState`, disposing `_amountController` exclusively in `_BudgetDialogState.dispose()` (with no duplicate dropdown normalization and no unsubstantiated `_isClosing` flag).
2. `_BudgetDialogResult` exposes strictly immutable value data (`periodId`, `categoryId`, `amountInput`) captured prior to `Navigator.pop(result)`; cancellation/dismissal returns `null` with zero mutations.
3. `_showBudgetDialog()` owns input normalization and result dispatch to `BudgetsController.createBudget()` / `updateBudget()`, leaving `lib/features/budgets/budgets_controller.dart` untouched.
4. All 15 existing tests in `budgets_page_test.dart` are preserved without weakening or removing assertions, the previously failing widget test passes with zero exceptions, and all 3 new non-redundant dialog regression tests (new `POST`, edit `PUT`, cancel after typing) pass (`18` tests in `budgets_page_test.dart`; `96` full-suite tests).
5. Sandbox `dart format --output=none --set-exit-if-changed lib test` and `dart analyze` exit `0` with `No issues found!`.
6. Owner Host PowerShell `flutter test --no-pub` passes `96/96` (`0` failures, `0` skipped).
7. Scope audit confirms only `lib/features/budgets/budgets_page.dart` and `test/features/budgets/budgets_page_test.dart` were modified for remediation.

---

## 11. Explicit Owner Approval Gate

**STOP — IMPLEMENTATION IS NOT AUTHORIZED.**

This document (`PH-02G-Stage-2B-1-Remediation` — `Revision 2`) is strictly a planning artifact pending owner review. No source, test, formatting, analysis, or Git write operation may begin until the project owner explicitly approves Revision 2 and authorizes implementation.
