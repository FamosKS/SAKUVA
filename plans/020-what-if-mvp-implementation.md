# SAKUVA — Plan 020 Revision 2: What If? MVP Implementation Plan

- **Plan ID:** `020`
- **Revision:** `2` *(Incorporating Clarifications `C-01`–`C-04` and Mandatory Execution Clarifications `E-01`–`E-05`)*
- **Status:** `COMPLETED`
- **Created:** `2026-12-02`
- **Last Revised:** `2026-12-02`
- **Closed Out:** `2026-12-02`
- **Repository:** `D:\Flutter\sakuva`
- **Verified Pre-Execution Branch:** `feature/f1-03-database-foundation`
- **Verified Pre-Execution HEAD:** `fe0f9e3ab5051986ee71d3f006bbc4788874e9be`
- **Gate 1 (Plan Content Approval):** `APPROVED` (`2026-12-02`)
- **Gate 2 (Repository Plan Storage):** `AUTHORIZED` (`2026-12-02`)
- **Gate 3 (Stages 1–5 Implementation):** `AUTHORIZED` (`2026-12-02`)
- **Gate 4 (Git Staging, Commit, Push):** `NOT AUTHORIZED`

---

## 1. Executive Summary

Implement **Priority 1 — What If? MVP** in the SAKUVA Flutter Android application using a pure, deterministic, integer-Rupiah **Shared Dart Simulation Engine** (`User Input → Validation → Simulation → Result`) designed for future Scenario Lab parity without implementing Scenario Lab in this plan.

The implementation runs 100% locally and statelessly, consuming existing authorized read-only `SakuvaFinancialApi` endpoints where available while strictly separating **Actual Financial Data**, **User-Provided Assumptions**, and **Simulation Results (Estimates)**. It introduces zero database migrations, zero backend API changes, zero new packages, and zero edits to any pre-existing dirty repository file.

## 2. Objective and Success Criteria

1. **Planned purchase impact simulation:** remaining balance, integer percentage share when `availableFunds > 0`, explicit unavailable-percentage state (`null`) when `availableFunds <= 0` (`C-01`), `> 100%` over-funds explanation, and non-judgmental deficit framing.
2. **Savings target & deterministic ceiling time-to-target estimation:** explicit zero-contribution and already-reached guards.
3. **Expense reduction simulation:** explicitly toggled allocation to savings vs unallocated cashflow headroom (`C-02`, `E-02`), preventing double counting.
4. **Live assumption editing:** strict three-way provenance separation (`ActualFinancialSnapshot`, `WhatIfUserAssumptions`, `WhatIfSimulationResult`) distinguishing API availability from financial-data validity (`C-04`, `E-01`).
5. **Clean navigation integration:** `/app/budgets` (`BudgetsPage`) -> `/app/what-if` (`WhatIfPage`) protected by existing auth & consent gates, verified against an empirically captured Stage 1 Flutter test & formatter baseline (`C-03`, `E-03`, `E-04`).

## 3. Authoritative References

- [`docs/SAKUVA_Product_Innovation_Blueprint_v1.1.md`](file:///d:/Flutter/sakuva/docs/SAKUVA_Product_Innovation_Blueprint_v1.1.md)
- [`docs/SAKUVA_Design_System_v1.0.md`](file:///d:/Flutter/sakuva/docs/SAKUVA_Design_System_v1.0.md)
- `EXEC-001` Deliverables: `design/blueprint-v1.1/exec-001-what-if-scenario-lab/` (`A`–`F` + `prototype/simulation-engine.js`)
- Repository Governance: [`AGENTS.md`](file:///d:/Flutter/sakuva/AGENTS.md)

## 4. Repository Baseline (Revalidated in Stage 1)

- **Branch:** `feature/f1-03-database-foundation`, **HEAD:** `fe0f9e3ab5051986ee71d3f006bbc4788874e9be`, **Staged:** `0`.
- **Pre-Execution Working Tree:** `40` pre-existing entries (including `13` modified, `1` path-only excluded deletion `D frontend/.env.example`, and `26` untracked entries) + `plans/020-what-if-mvp-implementation.md` (`41` entries prior to Stage 2).
- **Clean Target Baseline Digests:** `lib/app/router.dart` (`f1b5f28763fa474b`), `lib/features/budgets/budgets_page.dart` (`e79673d732ca6778`).

## 5. Mandatory Execution Clarifications (`C-01`–`C-04` & `E-01`–`E-05`)

- **`C-01` (Purchase Percentage):** `availableFunds <= 0` -> `purchaseSharePct = null` (`unavailableNonPositiveFunds`), never `100%`. Purchase exceeding positive `availableFunds` produces `> 100%` (`exceedsAvailableFunds`) with explicit explanation. Pure integer arithmetic only.
- **`C-02` & `E-02` (Savings Contribution vs Cashflow Headroom):** `expenseReduction` represents total simulated expense reduction. When `allocateReductionToSavings == true`, `allocatedReductionToSavings = expenseReduction`, `unallocatedExpenseReduction = 0`, `effectiveSavingsContribution = baseSavingsContribution + expenseReduction`. When `allocateReductionToSavings == false`, `allocatedReductionToSavings = 0`, `unallocatedExpenseReduction = expenseReduction` (freed cashflow headroom), `effectiveSavingsContribution = baseSavingsContribution`. Never double-count the same amount as two independent benefits.
- **`C-03` & `E-03` (Empirical Test Baseline & CLI Compatibility):** Capture exact pre-execution Flutter test baseline (`flutter test --no-pub`) in Stage 1. Execute `flutter test --no-pub` using directory targets or separate single-file invocations. Record `N_baseline`, `N_new`, `N_final`, separating pre-existing failures from newly introduced failures.
- **`C-04` & `E-01` (Three-Category Data Provenance & Validity):** Separate API reachability from financial-data validity. `ActualFinancialSnapshot` originates only from successful authorized read-only API calls. Disable `useActualBalanceAsStarting` when `TrackingStatus` is `incomplete` or `unknown` (or actual data unavailable), preserving unavailable/invalid values as `null` and requiring labeled manual assumptions. `DAILY_SUMMARY` remains strictly read-only summary-only.
- **`E-04` (Formatter Baseline):** Capture read-only `dart format --output=none --set-exit-if-changed lib test` before editing; format only within the exact `10`-file allowlist.
- **`E-05` (Accurate Preparation Statement):** *No repository files were created, modified, or staged during plan preparation. Repository inspection was read-only; `.env*` files were not accessed.*

## 6. Exact 10-File Implementation Allowlist

### Source Files (`6`)
1. `lib/features/what_if/what_if_simulation_engine.dart` *(new)*
2. `lib/features/what_if/what_if_controller.dart` *(new)*
3. `lib/features/what_if/what_if_presenter.dart` *(new)*
4. `lib/features/what_if/what_if_page.dart` *(new)*
5. `lib/app/router.dart` *(clean edit)*
6. `lib/features/budgets/budgets_page.dart` *(clean edit)*

### Test Files (`4`)
7. `test/features/what_if/what_if_simulation_engine_test.dart` *(new)*
8. `test/features/what_if/what_if_controller_test.dart` *(new)*
9. `test/features/what_if/what_if_page_test.dart` *(new)*
10. `test/features/what_if/what_if_router_test.dart` *(new)*

## 7. Ordered Implementation Stages

1. **Stage 1:** Pre-execution repository, clean-target SHA-256, read-only formatter baseline (`E-04`), analyzer baseline, and empirical `flutter test --no-pub` baseline (`C-03`).
2. **Stage 2:** Workstream 1 — `WhatIfSimulationEngine` & `what_if_simulation_engine_test.dart`.
3. **Stage 3:** Workstream 2 — `WhatIfController`, `WhatIfPresenter`, `WhatIfPage`, `what_if_controller_test.dart`, & `what_if_page_test.dart`.
4. **Stage 4:** Workstream 3 — `lib/app/router.dart`, `lib/features/budgets/budgets_page.dart`, & `what_if_router_test.dart`.
5. **Stage 5:** Workstream 4 — Full regression (`flutter test --no-pub`), `flutter analyze --no-pub`, formatter baseline comparison (`E-04`), working-tree audit, and closeout evidence update.

## 8. Acceptance Criteria (`AC-1`–`AC-8`)

- [x] **AC-1:** Pure Dart integer-only engine (`kMaxSimulationRupiah = 999999999999`), `C-01` unavailable (`null`) & `> 100%` percentage rules, all 5 `C-01` fixtures passing.
- [x] **AC-2:** All 4 simulation modes + `C-02`/`E-02` explicit `allocateReductionToSavings` semantics (zero double counting, both states tested).
- [x] **AC-3:** `C-04`/`E-01` three-category provenance & validity guards (`UNKNOWN`/`INCOMPLETE`/API error never `Rp0`, `useActualBalanceAsStarting` disabled on invalid tracking, `DAILY_SUMMARY` read-only summary-only).
- [x] **AC-4:** Zero write API calls, zero synthetic transactions, zero actual balance mutations, zero DB/backend/dependency/auth/RLS changes.
- [x] **AC-5:** `/app/what-if` enforces `authRedirect` + `consentRedirect`, launches cleanly from `BudgetsPage`, and preserves 5 bottom nav tabs.
- [x] **AC-6:** Reuses `SakuvaTheme` & `RupiahFormatter`, `>= 44dp` touch targets, non-judgmental Indonesian copy.
- [x] **AC-7:** Empirical Stage 1 vs Stage 5 test baseline comparison (`226 + 31 = 257`, `0` pre-existing failures, `0` new failures), clean analyzer (`No issues found!`), and clean formatter (`75` files, `0` changed).
- [x] **AC-8:** Strict `10`-file allowlist (+ `plans/020-what-if-mvp-implementation.md`), all `40` pre-existing entries intact, `0` staged, `0` `.env*` access, Gate 4 not performed.

## 9. Owner Approval Record

- **Plan ID & Revision:** `Plan 020 Revision 2`
- **Gate 1 (Plan Content):** `APPROVED` (`2026-12-02`, incorporating `E-01`–`E-05`)
- **Gate 2 (Repository Storage):** `AUTHORIZED` (`2026-12-02` — `"Project Owner has explicitly authorized Gate 2 and Gate 3. Execute immediately: 1. Store the approved Plan 020 Revision 2 at plans/020-what-if-mvp-implementation.md."`)
- **Gate 3 (Stages 1–5 Implementation):** `AUTHORIZED` (`2026-12-02` — `"2. Execute Stages 1–5 in their approved order."`)
- **Gate 4 (Git Staging/Commit/Push):** `NOT AUTHORIZED` *(Not performed)*

## 10. Closeout & Execution Evidence (`2026-12-02`)

| Check / Stage | Command | Result |
|---|---|---|
| **Stage 1 Formatter Baseline (`E-04`)** | `dart format --output=none --set-exit-if-changed lib test` | **PASS** — `Formatted 67 files (0 changed)` |
| **Stage 1 Analyzer Baseline** | `flutter analyze --no-pub` | **PASS** — `No issues found!` |
| **Stage 1 Test Baseline (`C-03`)** | `flutter test --no-pub` | **PASS** — `N_baseline = 226` passed, `0` failed |
| **Stage 2 Engine Unit Tests** | `flutter test --no-pub test/features/what_if/what_if_simulation_engine_test.dart` | **PASS** — `16/16` passed |
| **Stage 3 Controller Tests** | `flutter test --no-pub test/features/what_if/what_if_controller_test.dart` | **PASS** — `6/6` passed |
| **Stage 3 Widget Tests** | `flutter test --no-pub test/features/what_if/what_if_page_test.dart` | **PASS** — `6/6` passed |
| **Stage 4 Router & Budgets Tests (`E-03`)** | Separate single-file runs: `what_if_router_test.dart` (`3/3`), `budgets_page_test.dart` (`18/18`), `router_test.dart` (`14/14`), `stage2b_router_test.dart` (`7/7`) | **PASS** — `100%` passed |
| **Stage 5 What If? Directory Suite** | `flutter test --no-pub test/features/what_if` | **PASS** — `N_new = 31` passed, `0` failed |
| **Stage 5 Final Formatter (`E-04`)** | `dart format --output=none --set-exit-if-changed lib test` | **PASS** — `Formatted 75 files (0 changed)` |
| **Stage 5 Final Analyzer** | `flutter analyze --no-pub` | **PASS** — `No issues found!` |
| **Stage 5 Full Regression (`C-03`)** | `flutter test --no-pub` | **PASS** — `N_final = 257` passed (`226 + 31`), `0` failed |
