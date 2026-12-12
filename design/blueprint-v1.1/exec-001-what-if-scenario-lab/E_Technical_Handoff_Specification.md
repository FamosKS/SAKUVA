# Deliverable E — Technical Handoff Specification (What If? & Scenario Lab)
**Execution ID:** `SAKUVA-INNOVATION-EXEC-001`  
**Target Future Architecture:** Existing SAKUVA Modular Monolith (`Flutter/Dart` Mobile, `Next.js/TypeScript` Web, `FastAPI/Python` Backend, `Supabase Auth + PostgreSQL + PostgREST/RLS`)  
**Implementation Status:** **HANDOFF SPECIFICATION ONLY — ZERO PRODUCTION CODE MODIFIED**  
**Date:** `2026-12-02`

---

## 1. Shared Logical Simulation Engine Contract

Both **What If?** and **Scenario Lab** MUST share one pure, deterministic integer-Rupiah engine with zero side effects:

`User Input → validateSimulationInput() → runSimulation() → compareScenarios()`

Reference implementation verified in [`prototype/simulation-engine.js`](file:///d:/Flutter/sakuva/design/blueprint-v1.1/exec-001-what-if-scenario-lab/prototype/simulation-engine.js).

### 1.1 Canonical Input Schema (`SimulationInput`)
All monetary fields are **non-negative integers (`int64` / whole Rupiah)**:

| Field | Type | Constraints | Provenance |
|---|---|---|---|
| `periodUnit` | `"MONTHLY" \| "WEEKLY"` | Required | User Assumption |
| `trackingStatus` | `"COMPLETE" \| "NO_SPENDING" \| "DAILY_SUMMARY" \| "INCOMPLETE" \| "UNKNOWN"` | Read-only from active period snapshot | Data Aktual Metadata |
| `usingManualAssumptions` | `boolean` | Forced `true` when `trackingStatus` is `INCOMPLETE` or `UNKNOWN` | Derived / User Toggle |
| `startingBalance` | `int` (`>= 0`) | Integer Rupiah; from actual snapshot or manual assumption | Actual or Assumption |
| `periodicIncome` | `int` (`>= 0`) | Planned allowance/income for simulated period | Actual or Assumption |
| `recurringExpense` | `int` (`>= 0`) | Baseline recurring expense for simulated period | Actual or Assumption |
| `expenseReduction` | `int` (`>= 0`) | Must satisfy `expenseReduction <= recurringExpense` | User Assumption |
| `plannedPurchase` | `int` (`>= 0`) | One-time hypothetical purchase | User Assumption |
| `unexpectedExpense` | `int` (`>= 0`) | Optional stress-test expense (e.g., `Rp75.000` in 7-day template) | User Assumption |
| `currentSavings` | `int` (`>= 0`) | Starting savings toward target | User Assumption |
| `savingsTarget` | `int` (`>= 0`) | Target goal amount (`0` means no active target) | User Assumption |
| `baseSavingsContribution` | `int` (`>= 0`) | Planned periodic saving contribution before expense reduction | User Assumption |
| `applyReductionToSavings` | `boolean` | When `true`, `expenseReduction` adds directly to `effectiveContribution` | User Assumption |

### 1.2 Deterministic Validation Rules (`validateSimulationInput`)
1. Every monetary field must be a finite integer `>= 0` (reject `NaN`, decimals, negative numbers, empty required values).
2. `expenseReduction <= recurringExpense` (cannot reduce spending below `Rp0`).
3. Scenario Lab collection constraint: `1 <= scenarios.length <= 3`.
4. If `trackingStatus` is `INCOMPLETE` or `UNKNOWN`, engine flags `requiresManualAssumption = true` and **never substitutes `Rp0` for missing actual days**.
5. If `trackingStatus` is `DAILY_SUMMARY`, engine flags `summaryOnlyReadOnly = true` (actual period total is read-only; category-level reductions are explicitly labeled `Asumsi Pengguna`).

### 1.3 Deterministic Calculation Formulas (`runSimulation`)
All arithmetic is strictly integer Rupiah (except ceiling period count and integer rounded percentages):

- `adjustedRecurringExpense = recurringExpense - expenseReduction`
- `totalSimulatedExpense = adjustedRecurringExpense + plannedPurchase + unexpectedExpense`
- `remainingBalance = startingBalance + periodicIncome - totalSimulatedExpense` *(may be negative -> triggers non-judgmental deficit state)*
- `purchaseSharePct = startingBalance > 0 ? Math.round((plannedPurchase * 100) / startingBalance) : (plannedPurchase > 0 ? 100 : 0)`
- `effectiveSavingsContribution = baseSavingsContribution + (applyReductionToSavings ? expenseReduction : 0)`
- `projectedSavings3Periods = currentSavings + (effectiveSavingsContribution * 3)`
- `savingsGap = Math.max(0, savingsTarget - currentSavings)`
- **Time-to-Target (`periodsToTarget`):**
  - If `savingsTarget === 0`: `targetStatus = "NO_TARGET"`, `periodsToTarget = null`.
  - Else if `savingsGap === 0`: `targetStatus = "ALREADY_REACHED"`, `periodsToTarget = 0`.
  - Else if `effectiveSavingsContribution <= 0`: `targetStatus = "UNREACHABLE_ZERO_CONTRIBUTION"`, `periodsToTarget = null`.
  - Else: `targetStatus = "ESTIMATED"`, `periodsToTarget = Math.ceil(savingsGap / effectiveSavingsContribution)` *(exact integer division ceiling: `Math.floor((savingsGap + effectiveSavingsContribution - 1) / effectiveSavingsContribution)`)*.
- **Acceleration From Expense Reduction:**
  - `baselinePeriodsToTarget = baseSavingsContribution > 0 && savingsGap > 0 ? ceil(savingsGap / baseSavingsContribution) : null`
  - `periodsSavedByReduction = (baselinePeriodsToTarget !== null && periodsToTarget !== null) ? Math.max(0, baselinePeriodsToTarget - periodsToTarget) : null`

### 1.4 Deterministic Multi-Scenario Comparison (`compareScenarios`)
- Accepts `1..3` scenarios (throws/returns validation error if `0` or `> 3`).
- Runs `runSimulation()` on each scenario individually (guaranteeing 100% formula parity with What If?).
- Computes explicit deltas relative to `scenarios[0]` (Baseline):
  - `deltaExpense = s.totalSimulatedExpense - base.totalSimulatedExpense` (negative = lebih hemat)
  - `deltaRemainingBalance = s.remainingBalance - base.remainingBalance` (positive = saldo tersisa lebih besar)
  - `deltaContribution = s.effectiveSavingsContribution - base.effectiveSavingsContribution`
  - `deltaPeriodsToTarget = (s.periodsToTarget !== null && base.periodsToTarget !== null) ? (s.periodsToTarget - base.periodsToTarget) : null` (negative = lebih cepat mencapai target)

---

## 2. Data Requirements & Integrity Contracts

| Requirement | Contract |
|---|---|
| **Zero Mutation of Actual Tables** | Neither What If? nor Scenario Lab may write to `income_transactions`, `expense_transactions`, `daily_expense_summaries`, `daily_tracking_status`, `financial_periods`, or `budgets`. |
| **Read-Only Actual Snapshot** | When connected in a future authorized phase, read-only baseline numbers come strictly from existing caller-JWT endpoints (`/api/v1/dashboard/summary`, `/api/v1/tracking/days`, `/api/v1/budgets`). |
| **`DAILY_SUMMARY` Contract** | `DAILY_SUMMARY` days remain strictly read-only summary-only aggregates; simulations never split a `DAILY_SUMMARY` into synthetic line items or attempt to modify it. |
| **`UNKNOWN` & `INCOMPLETE` Contract** | Days marked `UNKNOWN` or `INCOMPLETE` are missing observations, never `Rp0`. The UI discloses data incompleteness and switches affected inputs to `Asumsi Pengguna`. |
| **Admin Privacy Boundary** | Administrators never view individual user simulation inputs, planned purchase items, or personal balances. Any future admin telemetry must remain strictly aggregate-only with `n >= 5` cohort suppression. |
| **Under-18 Consent Alignment** | Simulations remain accessible only after existing SAKUVA onboarding/consent gate (including under-18 guardian acknowledgement); zero new PII collection required. |

---

## 3. Proposed Future Integration Boundaries (For Future Implementation Plan)

| Layer | Proposed Boundary (NOT Authorized Yet) |
|---|---|
| **Backend (FastAPI)** | Optional stateless pure-Python domain module (`backend/app/domain/simulation_engine.py`) mirrored 1:1 with deterministic test fixtures; zero service-role key, zero new DB migrations required for stateless Phase 1. |
| **Database (Supabase PostgreSQL)** | **Phase 1 (Recommended): `0` schema migrations** (stateless / ephemeral simulation). Only if Project Owner later approves saving Scenario Lab drafts (`max 3/user`), add a dedicated RLS-protected `simulation_scenarios` table strictly scoped to `auth.uid()` and physically separate from transaction tables. |
| **Flutter Mobile (`lib/`)** | Presentation feature screens under `lib/features/playground/` consuming shared theme tokens (`SakuvaTheme`) and pure Dart mirror of the engine (or stateless FastAPI call), anchored behind existing 5-tab navigation. |
| **Next.js Web (`frontend/`)** | Portal routes `/what-if` and `/scenario-lab` (or `/playground`) under authenticated user shell, using Design System v1.0 semantic CSS variables and integer Rupiah formatting. |

---

## 4. Technical Dependencies & Implementation Considerations

- **New External Dependencies Required:** **None (`0`)** — pure integer arithmetic, native `Intl.NumberFormat('id-ID')`, and standard Flutter/Next.js components suffice.
- **Cross-Platform Parity Testing:** Maintain one shared JSON fixture file (`contracts/fixtures/simulation-engine-v1.json` in a future authorized implementation) verified identically by `pytest`, `flutter test`, and `npm --prefix frontend test`.
- **Connected Accounts Boundary:** Any future account-aggregation work remains strictly separate from What If? and Scenario Lab and is **not** a dependency of either product.
