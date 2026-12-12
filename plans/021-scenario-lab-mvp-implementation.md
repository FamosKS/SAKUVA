# SAKUVA — Plan 021 Revision 2: Scenario Lab MVP Implementation Plan

- **Plan ID:** `021`
- **Revision:** `2` *(Final targeted remediation incorporating `REM-01`–`REM-04` before Gate 1 approval; single permitted revision cycle)*
- **Status:** `COMPLETED (STAGES 1–5 EXECUTED; GATE 3 NOT AUTHORIZED)` *(Gate 1 & Gate 2 approved `2026-12-03`; Stages 1–5 executed and verified `2026-12-03`)*
- **Created:** `2026-12-03`
- **Last Revised:** `2026-12-03`
- **Closed Out:** `2026-12-03`
- **Project:** SAKUVA Informatics — *“Uangmu, Lebih Terarah.”*
- **Repository:** `D:\Flutter\sakuva`
- **Verified Pre-Plan Branch:** `feature/f1-03-database-foundation`
- **Verified Pre-Plan HEAD:** `fe0f9e3ab5051986ee71d3f006bbc4788874e9be`
- **Pre-Plan Working Tree:** `45` pre-existing entries (`0` staged) -> `46` entries prior to Stage 1 -> `48` entries post-Stage 5
- **Step 5 Planning Authorization:** `APPROVED` (`2026-12-03` — Project Owner *Step 5 Execution Directive* & single Revision 2 remediation directive)
- **Gate 1 (Plan 021 Revision 2 Content Approval):** `APPROVED` (`2026-12-03`)
- **Gate 2 (Step 6 — Stages 1–5 Implementation Authorization):** `APPROVED` (`2026-12-03`)
- **Gate 3 (Git Staging, Commit, Push):** `NOT AUTHORIZED`

---

## 1. Executive Summary & Carried-Forward Governance Decisions

This plan defines the bounded, additive Flutter MVP implementation of **Scenario Lab** (Priority Innovation Candidate) built cleanly alongside—and without modifying—the existing **What If? MVP** ([`plans/020-what-if-mvp-implementation.md`](file:///d:/Flutter/sakuva/plans/020-what-if-mvp-implementation.md)).

It directly incorporates and preserves every accepted decision from Steps 1–4:

1. **Step 1 (Accepted Baseline):** What If? remains an existing standalone local MVP (`ACCEPT WITH MINOR RESERVATIONS`, Gate 4 `NOT AUTHORIZED`). Prior `EXEC-001` artifacts (`design/blueprint-v1.1/exec-001-what-if-scenario-lab/`) remain non-binding discovery inputs only.
2. **Step 2 (Accepted Concept Definition):** Scenario Lab implements a bounded, **6-stage, non-quiz educational decision sandbox** (`Intro -> Initial Allocation -> Unexpected Event -> Decision Adjustment -> Before/After Comparison -> Non-Graded Reflection`) across three student allowance scenarios (`SL-01`, `SL-02`, `SL-03`).
3. **Step 3 (Accepted Technical Feasibility — `FEASIBLE WITH CONDITIONS`):**
   - **Additive engine isolation:** Build a pure `ScenarioLabEngine` under `lib/features/scenario_lab/`; **do NOT modify or overload `lib/features/what_if/`**.
   - **Exact integer-Rupiah conservation model:** Enforce `M = sum(A_i) + U` (initial) and `M + D = sum(F_i) + E + O + U'` (post-event/adjustment) with `U' >= 0`, `D >= 0`, `U' * D == 0`, integer-only Rupiah, and `kMaxSimulationRupiah = 999999999999`.
   - **Explicit `SL-02` & role modeling:** Separate mandatory essential repair `E = Rp110.000` from optional spending choice `O = Rp180.000`; tag every category with an explicit role (`essential`, `flexible`, `savings`); model `SL-03` `savingsGoalTarget = 120000` as a non-mandatory savings intent.
   - **Option A — Stateless, parameter-driven local execution:** Zero database migrations, zero backend endpoints, zero new packages, zero persistence of reflections or attempts.
4. **Step 4 (Accepted Concept Validation — `CONCEPT VALIDATED WITH CONDITIONS`):**
   - **`Q1` Resolved (`REM-02` Exact Label):** Default all Step 2 allocations to `Rp0` (`U = M`), paired with an explicitly optional non-prescriptive helper button labeled **`Isi Contoh Netral — Bukan Patokan`** and `>= 44dp` quick-step chips (`+Rp25.000` / `-Rp25.000`).
   - **`Q2` Resolved:** Keep `SL-02` optional decision strictly binary (`Ikut / Beli Rp180.000` vs. `Tunda / Lewati Rp0`).
   - **`Q3` Resolved:** Expose Scenario Lab via a single calm secondary CTA on `BudgetsPage` (`Anggaran`, tab index `2`), preserving all `5` bottom tabs and keeping `lib/features/what_if/` 100% untouched.
   - **Mandatory UX & Copy Safeguards (`F-SL-H01`, `F-SL-H02`, `F-SL-M01`, `F-SL-M02`, `F-SL-M03`, `F-SL-L01`, `F-SL-L02`):** Step 3 never calls `E - U > 0` a "defisit" before adjustment (`Perlu Penyesuaian RpX dari Pos Alokasi`); `SL-03` never uses pass/fail icons or grades for `< Rp120.000`; Step 2/4 distinguish `Rencana Alokasi` from `Biaya Tak Terduga` / `Pilihan Tambahan`; Step 2/4 mitigate 5-category mobile input burden via `F-SL-M02` (`Q1` `Rp0` start + optional `Isi Contoh Netral — Bukan Patokan` + `>= 44dp` quick-step chips + sticky live balance bar); Step 5 uses stacked mobile-friendly rows with explicit `+Rp`/`-Rp` signs; Step 6 renders static read-only reflection prompts with zero text inputs.
   - **Empirical Validation Transparency (`F-SL-H03`):** Real 17–20 student comprehension testing and physical Android device manual UAT remain explicitly tracked as post-implementation verification items and are never claimed from automated tests alone.
5. **Preserved Project Governance:** `PH-05` (`COMPLETE WITH LIMITATIONS`), `F6-01` (`COMPLETE WITH LIMITATIONS`), `F6-BLK-01` (`OPEN`), `F6-FIND-01`–`03` (`DEFERRED`), `WS-7 / M-07` (`DEFERRED / BLOCKED`), `REMOTE-C01` / `REMOTE-D10` (`PENDING / UNVERIFIED`), `P11-D08` (`OUTSTANDING`), `FR-19 REMOVED` (zero quizzes/scores/grades/self-checks), and `F6-02` (`2026-12-06` dry-run & `2026-12-07` presentation protected).

### 1.1 Explicit `F-SL-M02` Traceability (`REM-01` & `REM-02`)

| Traceability Field | Specification |
|---|---|
| **Finding ID** | `F-SL-M02` *(Step 4 Concept Validation Report §12)* |
| **Exact Accepted Requirement Definition** | **Mobile Input Burden Across 5 Categories:** Repeated manual text entry across Steps 2 and 4 creates mobile friction. **Fix condition:** Apply `Q1` (`Rp0` start + optional labeled `Isi Contoh Netral — Bukan Patokan` + `>= 44dp` quick-step chips) and a sticky live balance bar during Steps 2 and 4. |
| **Implementation File & Component Mapping** | - `lib/features/scenario_lab/scenario_lab_catalog.dart`: stores neutral non-prescriptive example integer splits for `SL-01`, `SL-02`, and `SL-03` (never auto-applied on load).<br>- `lib/features/scenario_lab/scenario_lab_controller.dart`: initializes all Step 2 category allocations to `Rp0` (`U = M`), carries Step 2 values into Step 4 for in-place editing, exposes opt-in `applyNeutralExample()` and bounded integer `stepAllocation(categoryId, delta)` (`+Rp25.000` / `-Rp25.000`).<br>- `lib/features/scenario_lab/scenario_lab_presenter.dart`: provides exact helper button label **`Isi Contoh Netral — Bukan Patokan`** and concise live-bar status copy.<br>- `lib/features/scenario_lab/scenario_lab_page.dart`: renders the opt-in **`Isi Contoh Netral — Bukan Patokan`** button (`>= 44dp`), `>= 44dp` `+Rp25.000` / `-Rp25.000` quick-step chips per category, and a pinned sticky live balance bar (`Teralokasi` / `Sisa Bebas` in Step 2; live adjustment/conservation readout in Step 4). |
| **Corresponding Test Coverage** | - `test/features/scenario_lab/scenario_lab_controller_test.dart`: verifies `Rp0` initial state (`U == M`), opt-in `applyNeutralExample()` population without auto-fill, quick-step `+Rp25.000` / `-Rp25.000` non-negative clamping, and Step 2 -> Step 4 carry-over.<br>- `test/features/scenario_lab/scenario_lab_page_test.dart`: verifies exact button text **`Isi Contoh Netral — Bukan Patokan`** (and tapping it populates allocations cleanly), `>= 44dp` touch targets on the helper button and quick-step chips, and persistent visibility of the sticky live balance bar (`Key('scenario_lab_sticky_balance_bar')`) on `360dp` width during Steps 2 and 4. |
| **Acceptance Criterion Mapping** | Directly verified under **`AC-3`** (Step 4 UX & Copy Safeguards — `Q1` & `F-SL-M02`) and **`AC-6`** (Design System & Accessibility — `>= 44dp` touch targets & mobile layout). |

---

## 2. Authoritative References

- [`AGENTS.md`](file:///d:/Flutter/sakuva/AGENTS.md) (especially `§4`, `§8`, `§9`, `§10`, `§15`, `§16`)
- [`docs/DEVELOPMENT_ROADMAP.md`](file:///d:/Flutter/sakuva/docs/DEVELOPMENT_ROADMAP.md) & [`docs/PRD.md`](file:///d:/Flutter/sakuva/docs/PRD.md#L208) (`FR-19 REMOVED`)
- [`plans/020-what-if-mvp-implementation.md`](file:///d:/Flutter/sakuva/plans/020-what-if-mvp-implementation.md) (accepted What If? MVP baseline)
- Accepted Step 1–4 outputs (Innovation Direction Assessment, Concept Definition, Read-Only Technical Feasibility Review, Concept Validation Report)
- Reference-only non-binding inputs: [`docs/SAKUVA_Product_Innovation_Blueprint_v1.1.md`](file:///d:/Flutter/sakuva/docs/SAKUVA_Product_Innovation_Blueprint_v1.1.md) & `design/blueprint-v1.1/exec-001-what-if-scenario-lab/`

---

## 3. Repository Baseline & Overlapping-File Dependency Disclosure (`REM-03`)

Verified read-only on `2026-12-03`:

- **Branch:** `feature/f1-03-database-foundation`
- **HEAD:** `fe0f9e3ab5051986ee71d3f006bbc4788874e9be`
- **Staged Files:** `0`
- **Pre-Plan Working Tree:** `45` pre-existing entries (including `D frontend/.env.example` untouched, `M docs/DEVELOPMENT_ROADMAP.md`, `12` Plan 019 UI files, `2` Plan 020 edited files, and `29` untracked files/directories) + `1` new plan file (`plans/021-scenario-lab-mvp-implementation.md`) = **`46` entries**.
- **Critical Overlapping-File Dependency (`Plan 020` -> `Plan 021`) — Complete 64-Character SHA-256 Baselines (`REM-03`):**
  The two additive integration targets below **already contain uncommitted Plan 020 Rev 2 edits** (because Plan 020 Gate 4 is currently `NOT AUTHORIZED`). Their complete 64-character SHA-256 digests verified on `2026-12-03` are:
  - `lib/app/router.dart`: `dacb1a9646c15fc8f4bad63e0c5fd0ac2c038ef7d4e62d4de4399b0de3bbd2b3`
  - `lib/features/budgets/budgets_page.dart`: `3aa87d2aa6551bddb2dc81b841dd204790852a42b06bb83157aed9bba19fd89b`
  - **Rule for Future Step 6 Execution:** Stage 1 MUST verify **complete 64-character SHA-256 digest equality** for both files before any authorized modification, preserve every existing Plan 020 What If? route and CTA line verbatim, and stop immediately if either digest differs.

---

## 4. Exact 12-File Implementation Allowlist (Not Yet Authorized)

No file below may be created or modified until explicit Project Owner approval of **Plan 021 Revision 2** (**Gate 1**) and separate **Gate 2 (Step 6 Implementation Authorization)**.

### 4.1 Source Files (`8`)

| # | Path | Change Type | Purpose |
|---|---|---|---|
| 1 | `lib/features/scenario_lab/scenario_lab_models.dart` | New | Immutable data models: `ScenarioCategoryRole` (`essential`, `flexible`, `savings`), `ScenarioCategory`, `ScenarioMandatoryEvent`, `ScenarioOptionalDecision`, `ScenarioDefinition`, `ScenarioLabStep` (`intro`, `allocation`, `event`, `adjustment`, `comparison`, `reflection`), `ScenarioCategoryComparison`, `ScenarioLabResult`, `ScenarioLabOutput`. Zero score/quiz fields. |
| 2 | `lib/features/scenario_lab/scenario_lab_catalog.dart` | New | Declarative predefined starter catalog for `SL-01` (`Rp500.000`, `E = Rp95.000`, `5` categories), `SL-02` (`Rp900.000`, `E = Rp110.000`, optional `O = Rp180.000`, `5` categories), and `SL-03` (`Rp600.000`, `E = Rp100.000`, savings intent `Rp120.000`, `5` categories), each storing optional neutral splits for **`Isi Contoh Netral — Bukan Patokan`** (`Q1` / `F-SL-M02`) and 2–3 static non-graded reflection prompts. |
| 3 | `lib/features/scenario_lab/scenario_lab_engine.dart` | New | Pure stateless integer-Rupiah engine (`ScenarioLabEngine`) importing `kMaxSimulationRupiah` (`999999999999`). Enforces initial `M = sum(A_i) + U` (`sum(A_i) <= M`) and post-event conservation `M + D = sum(F_i) + E + O + U'` (`U' >= 0`, `D >= 0`, `U' * D == 0`), computes raw shock need `max(0, E - U)` without calling it a deficit, computes per-category & role-grouped before/after deltas, `SL-02` `O` accounting, and `SL-03` `savingsTargetDelta`. |
| 4 | `lib/features/scenario_lab/scenario_lab_controller.dart` | New | Plain Flutter `ChangeNotifier` (Option A stateless; zero write APIs, zero `SakuvaFinancialApi` dependency). Manages scenario selection, 6-stage step navigation, raw integer parsing via `RupiahFormatter.parse(allowZero: true, allowNegative: false)`, `Q1` / `F-SL-M02` `Rp0` start + opt-in `applyNeutralExample()` (backing **`Isi Contoh Netral — Bukan Patokan`**) + bounded quick `+Rp25.000` / `-Rp25.000` steppers + Step 2 -> Step 4 value carry-over, `Q2` binary `setAcceptOptionalDecision(bool)`, and reset back to Step 2 or Step 1. |
| 5 | `lib/features/scenario_lab/scenario_lab_presenter.dart` | New | Pure static Indonesian copy & explanation helpers using `RupiahFormatter.format(..., showPlus: true)`. Implements exact `Q1` / `F-SL-M02` helper label **`Isi Contoh Netral — Bukan Patokan`**, `F-SL-H01` (neutral Step 3 adjustment copy), `F-SL-H02` (non-grading `SL-03` savings-intent copy), `F-SL-M01` (allocation vs. outflow labels), `F-SL-M03` (neutral `SL-02` optional choice copy), and expandable assumptions disclosure lines. |
| 6 | `lib/features/scenario_lab/scenario_lab_page.dart` | New | Material 3 6-stage UI using `Theme.of(context)` (`SakuvaTheme`, zero hardcoded hex colors), persistent hypothetical provenance banner, `F-SL-M02` pinned sticky live balance bar (`Key('scenario_lab_sticky_balance_bar')`) during Steps 2 & 4, opt-in **`Isi Contoh Netral — Bukan Patokan`** button (`>= 44dp`), `>= 44dp` `+Rp25.000` / `-Rp25.000` quick-step chips, stacked mobile-safe before/after comparison (`F-SL-L01`), and read-only reflection cards (`F-SL-L02`). |
| 7 | `lib/app/router.dart` | Additive edit | Register `GoRoute(path: '/app/scenario-lab', ...)` inside `ShellRoute` and map `/app/scenario-lab` to tab index `2` (`Anggaran`) in `_selectedDestinationIndex`, preserving all `5` bottom tabs, `authRedirect`, `consentRedirect`, and existing `/app/what-if`. |
| 8 | `lib/features/budgets/budgets_page.dart` | Additive edit | Add one calm secondary CTA (`key: Key('budgets_scenario_lab_cta')`, `>= 48dp`) under `BudgetsPage` (`Q3`) navigating to `/app/scenario-lab`, preserving `budgets_what_if_cta` and all existing budget flows untouched. |

### 4.2 Test Files (`4`)

| # | Path | Change Type | Coverage Focus |
|---|---|---|---|
| 9 | `test/features/scenario_lab/scenario_lab_engine_test.dart` | New | Conservation invariant (`M + D == sum(F_i) + E + O + U'`, `U' * D == 0`) across `SL-01`, `SL-02` (`O = 0` and `O = 180000`), and `SL-03` (`>= 120000` and `< 120000`); zero double deduction when reducing `Tabungan / Cadangan`; Step 3 `U = 0` raw adjustment calculation; shortfall `D > 0` without inventing money; negative, over-modal (`sum(A_i) > M`), and `kMaxSimulationRupiah` overflow/boundary checks; zero floating-point/quiz invariants. |
| 10 | `test/features/scenario_lab/scenario_lab_controller_test.dart` | New | `Q1` / `F-SL-M02` `Rp0` initial state (`U == M`), opt-in `applyNeutralExample()` behavior, `+Rp25.000` / `-Rp25.000` quick-step clamping & bounds, Step 2 -> Step 4 carry-over, `Q2` binary `SL-02` toggle, multi-adjustment idempotence (editing 5+ times produces identical snapshot math), reset behavior, invalid decimal/negative/empty Rupiah parse validation. |
| 11 | `test/features/scenario_lab/scenario_lab_page_test.dart` | New | End-to-end 6-stage widget walkthrough on `360dp` mobile width (zero overflow), `F-SL-M02` exact helper button text **`Isi Contoh Netral — Bukan Patokan`** + `>= 44dp` helper/quick-step targets + sticky live balance bar visibility in Steps 2 & 4, `F-SL-H01` Step 3 neutral `Perlu Penyesuaian` wording (never premature `"Defisit"`), `F-SL-H02` `SL-03` non-grading copy, `F-SL-M03` `SL-02` separate `E` vs `O` cards & neutral wording, `F-SL-L02` zero editable reflection `TextField`s in Step 6. |
| 12 | `test/features/scenario_lab/scenario_lab_router_test.dart` | New | Unauthenticated `/app/scenario-lab` -> `/login`, unsatisfied consent -> `/app/onboarding`, `BudgetsPage` CTA navigation -> `ScenarioLabPage` preserving `5` bottom tabs & index `2`, plus regression proof that `/app/what-if` remains independently functional. |

### 4.3 Explicit Exclusions (Strictly Prohibited Under Plan 021)

- **Zero edits to `lib/features/what_if/*` or `test/features/what_if/*`** (strict What If? isolation).
- **Zero edits to `lib/features/dashboard/dashboard_page.dart`** or any other pre-existing Plan 019 dirty file.
- **Zero backend (`backend/`), Next.js (`frontend/`), database (`supabase/`), OpenAPI (`contracts/`), or dependency (`pubspec.yaml`, `pubspec.lock`) modifications.**
- **Zero roadmap (`docs/DEVELOPMENT_ROADMAP.md`), PRD, TDD, or Blueprint modifications.**
- **Zero quiz, MCQ, score, grade, pass/fail, XP, leaderboard, or self-check functionality (`FR-19 REMOVED`).**
- **Zero `.env*` inspection or modification** (preserving untouched `D frontend/.env.example`).
- **Zero Git staging, commits, pushes, branch switches, or remote operations (`Gate 3` separate).**
- **Zero interference with `F6-02` `2026-12-06` dry-run or `2026-12-07` presentation.**

---

## 5. Ordered Implementation Stages (Executed Only After Gate 1 & Gate 2 Approval)

1. **Stage 1 — Pre-Execution Baseline Lock (`REM-03` & `REM-04`, Read-Only):**
   - Re-verify branch (`feature/f1-03-database-foundation`), HEAD (`fe0f9e3ab5051986ee71d3f006bbc4788874e9be`), `0` staged files, and working-tree baseline.
   - Verify **complete 64-character SHA-256 digest equality** (`REM-03`) before any authorized modification:
     - `lib/app/router.dart` == `dacb1a9646c15fc8f4bad63e0c5fd0ac2c038ef7d4e62d4de4399b0de3bbd2b3`
     - `lib/features/budgets/budgets_page.dart` == `3aa87d2aa6551bddb2dc81b841dd204790852a42b06bb83157aed9bba19fd89b`
     *(Stop immediately if either complete digest does not match.)*
   - Capture empirical pre-edit baselines (`REM-04`):
     - `dart format --output=none --set-exit-if-changed lib test`
     - `flutter analyze --no-pub`
     - `flutter test --no-pub` — record the **actual observed passing count as `N_baseline`** (the historical `2026-12-03` reference count is `257`, which is an **expected reference only, NOT a hardcoded assumption**). **Fail-stop discrepancy rule:** If the observed `N_baseline` differs from `257` or any pre-existing failure appears, **stop, document, and investigate the discrepancy** before proceeding to Stage 2.
2. **Stage 2 — Pure Multi-Step Engine & Catalog (`lib/features/scenario_lab/{models,catalog,engine}.dart` + `scenario_lab_engine_test.dart`):**
   - Implement immutable models, `SL-01`–`SL-03` catalog (including neutral starter splits for **`Isi Contoh Netral — Bukan Patokan`**), and pure conservation-verified `ScenarioLabEngine`.
   - Verify targeted single-file test run: `flutter test --no-pub test/features/scenario_lab/scenario_lab_engine_test.dart`.
3. **Stage 3 — State Controller, Copy Presenter & 6-Stage UI (`lib/features/scenario_lab/{controller,presenter,page}.dart` + `controller_test` & `page_test`):**
   - Implement stateless `ScenarioLabController`, non-judgmental `ScenarioLabPresenter`, and Material 3 `ScenarioLabPage` enforcing `Q1` (**`Isi Contoh Netral — Bukan Patokan`**), `Q2`, `F-SL-M02` (sticky live balance bar + `>= 44dp` quick-step chips), and all remaining `F-SL-*` safeguards.
   - Verify targeted single-file runs: `scenario_lab_controller_test.dart` and `scenario_lab_page_test.dart`.
4. **Stage 4 — Protected Shell Routing & `BudgetsPage` CTA (`lib/app/router.dart`, `lib/features/budgets/budgets_page.dart`, `scenario_lab_router_test.dart`):**
   - Wire `/app/scenario-lab` inside `ShellRoute` (tab index `2`) and add `budgets_scenario_lab_cta` (`Q3`), preserving every Plan 020 What If? edit verbatim.
   - Verify separate single-file runs: `scenario_lab_router_test.dart`, `what_if_router_test.dart`, `budgets_page_test.dart`, `router_test.dart`, and `stage2b_router_test.dart`.
5. **Stage 5 — Full Regression, Formatter Parity & Integrity Audit:**
   - Format ONLY the `12` allowlisted paths, then verify read-only `dart format --output=none --set-exit-if-changed lib test` (`0` changed), `flutter analyze --no-pub` (`0` issues), `flutter test --no-pub test/features/scenario_lab` (`N_new` passed, `0` failed), `flutter test --no-pub test/features/what_if` (`31/31` untouched), `flutter test --no-pub` verifying **`N_final = N_baseline + N_new`** (`0` failures), and `git diff --check`.
   - Verify exact preservation of all pre-existing working-tree files (`0` staged, `0` `.env*` access) and record closeout evidence in Section 9.

---

## 6. Risk Register & Rollback / Recovery Plan

| Risk | Severity | Mitigation |
|---|---|---|
| Uncommitted Plan 020 edits in `router.dart` & `budgets_page.dart` conflict or drift | High | Verify **complete 64-character SHA-256 digests** (`dacb1a9646c15fc8f4bad63e0c5fd0ac2c038ef7d4e62d4de4399b0de3bbd2b3` and `3aa87d2aa6551bddb2dc81b841dd204790852a42b06bb83157aed9bba19fd89b`) in Stage 1; apply narrow additive edits only; re-run `what_if_router_test.dart` & `budgets_page_test.dart` in Stage 4. |
| Double deduction when adjusting `Tabungan / Cadangan` to cover `E` | High | Compute all post-event values solely from snapshot `(M, F_i, E, O)` and assert `(sum(F_i) + E + O + U') == (M + D)` and `(U' == 0 || D == 0)` in unit tests. |
| Accidental quiz/grading tone in `SL-03` or `SL-02` | High | Enforce explicit negative assertions in `scenario_lab_page_test.dart` verifying neutral wording and zero editable reflection inputs / scores. |
| `F6-02` Dec 6–7 demo disruption | High | Do not execute Stage 1–5 unless explicitly authorized by Project Owner under Gate 2; keep Plan 021 strictly documentation-only until authorized. |
| Mobile input friction (`F-SL-M02`) & narrow-screen overflow on `360dp` screens | Medium | Implement `Q1` (`Rp0` start + opt-in **`Isi Contoh Netral — Bukan Patokan`** + `>= 44dp` quick-step chips), sticky live balance bar, and stacked before/after rows verified at `360×780` in `scenario_lab_page_test.dart`. |

**Rollback / Recovery Strategy:** Because Option A introduces zero migrations, zero backend edits, and zero dependency changes, rollback (if ever authorized) is completely isolated to the `10` new files under `lib/features/scenario_lab/` & `test/features/scenario_lab/` and the two small additive hunks in `router.dart` and `budgets_page.dart`—preserving Plan 020 What If? edits intact without destructive Git reset commands (`AGENTS.md §16`).

---

## 7. Measurable Acceptance Criteria (`AC-1`–`AC-8`)

- [x] **`AC-1` (Multi-Step Conservation Math):** Pure integer-only `ScenarioLabEngine` (`kMaxSimulationRupiah = 999999999999`) satisfies `M = sum(A_i) + U` and `M + D = sum(F_i) + E + O + U'` (`U' >= 0`, `D >= 0`, `U' * D == 0`) with zero double counting across `SL-01`, `SL-02`, and `SL-03`.
- [x] **`AC-2` (Scenario Fidelity):** `SL-02` strictly separates mandatory essential repair `E = Rp110.000` from binary optional decision `O ∈ {0, 180000}` (`Q2`); `SL-03` models `Rp120.000` as non-mandatory savings intent with neutral wording (`F-SL-H02`).
- [x] **`AC-3` (Step 4 UX, Copy & `F-SL-M02` Input Safeguards):** `Q1` & `F-SL-M02` (`Rp0` start + optional button labeled exactly **`Isi Contoh Netral — Bukan Patokan`** + `>= 44dp` quick-step chips + pinned sticky live balance bar in Steps 2 & 4), `F-SL-H01` (no premature `"Defisit"` in Step 3), `F-SL-M01`/`M03` neutral labels, `F-SL-L01` stacked comparison at `360dp`, and `F-SL-L02` read-only reflection prompts (`0` text inputs).
- [x] **`AC-4` (Zero-Quiz & Data Integrity):** Zero quizzes/scores/grades/self-checks (`FR-19 REMOVED`), zero write API calls, zero synthetic transactions, zero actual balance mutations, persistent hypothetical provenance banner.
- [x] **`AC-5` (Protected Routing & What If? Isolation):** `/app/scenario-lab` enforces `authRedirect` & `consentRedirect`, launches from `BudgetsPage` (`Q3`), preserves `5` bottom tabs (index `2`), and leaves `lib/features/what_if/*` & `31/31` What If? tests 100% untouched.
- [x] **`AC-6` (Design System & Accessibility):** Uses `SakuvaTheme` & `RupiahFormatter` (`0` hardcoded hex), `>= 44dp` touch targets (including **`Isi Contoh Netral — Bukan Patokan`** and quick-step chips per `F-SL-M02`), explicit `+Rp`/`-Rp` signed deltas (no color-only meaning), calm Indonesian copy.
- [x] **`AC-7` (Empirical Regression, Analysis & Formatting — `REM-04`):** Empirical Stage 1 `N_baseline = 257` recorded and matched expected reference `257`; final `dart format --output=none --set-exit-if-changed lib test` (`85` files, `0` changed), `flutter analyze --no-pub` (`0` issues), `flutter test --no-pub test/features/scenario_lab` (`N_new = 22` passed, `0` failed), `flutter test --no-pub test/features/what_if` (`31/31 PASS`), and full `flutter test --no-pub` verifying **`N_final = 279` (`257 + 22`)** (`0` failures).
- [x] **`AC-8` (Strict Governance & Scope):** Exact `12`-file allowlist, `0` edits outside allowlist, complete 64-character SHA-256 baseline verification of overlapping targets (`REM-03`), `0` `.env*` access, `0` staged files, Gate 3 not performed without separate authorization, and explicit disclosure that live-student comprehension (`F-SL-H03`) & physical-device manual UAT remain post-implementation verification items.

---

## 8. Owner Approval & Authorization Gates

- **Step 5 Planning Directive (`2026-12-03`):** `APPROVED` — *"PROJECT OWNER DIRECTIVE: APPROVED — BEGIN STEP 5."* + single Revision 2 remediation directive.
- **Gate 1 — Plan 021 Revision 2 Content Approval:** `APPROVED` (`2026-12-03` — *"Gate 1: APPROVED — Plan 021 Revision 2 accepted with implementation conditions."*)
- **Gate 2 — Step 6 (Stages 1–5 Implementation Authorization):** `APPROVED` (`2026-12-03` `08:19 +07:00` — *"PROJECT OWNER DECISION: GATE 2 APPROVED. I explicitly authorize you to execute Step 6 — Scenario Lab MVP Implementation, Stages 1–5, directly under: plans/021-scenario-lab-mvp-implementation.md — Revision 2..."*)
- **Gate 3 — Git Staging, Commit, Push:** `NOT AUTHORIZED` *(Not performed)*

---

## 9. Revision History & Execution Evidence Log

| Revision | Date | Status | Summary |
|---|---|---|---|
| `1` | `2026-12-03` | `PENDING_APPROVAL` *(superseded by Rev 2)* | Initial bounded Scenario Lab MVP implementation plan created under approved Step 5 Execution Directive, carrying forward all accepted Step 1–4 decisions, exact `12`-file allowlist, and 5 ordered stages. |
| `2` | `2026-12-03` | `APPROVED` *(executed `2026-12-03`)* | Single targeted remediation cycle applying `REM-01`–`REM-04` (`F-SL-M02` traceability, exact `Q1` label `Isi Contoh Netral — Bukan Patokan`, complete 64-character SHA-256 digests, empirical `N_baseline` discrepancy gate), followed by Gate 1 + Gate 2 approval and full Stages 1–5 execution recorded below. |

### 9.1 Stages 1–5 Execution Evidence (`2026-12-03`)

| Stage / Check | Command / Verification | Result |
|---|---|---|
| **Stage 1 Git & Full SHA-256 Lock (`REM-03`)** | `git status --short`, `Get-FileHash -Algorithm SHA256` | **PASS** — `feature/f1-03-database-foundation`, HEAD `fe0f9e3ab5051986ee71d3f006bbc4788874e9be`, `0` staged, `46` entries; `router.dart` == `dacb1a9646c15fc8f4bad63e0c5fd0ac2c038ef7d4e62d4de4399b0de3bbd2b3`, `budgets_page.dart` == `3aa87d2aa6551bddb2dc81b841dd204790852a42b06bb83157aed9bba19fd89b` |
| **Stage 1 Formatter / Analyzer / Test Baseline (`REM-04`)** | `dart format --output=none --set-exit-if-changed lib test`; `flutter analyze --no-pub`; `flutter test --no-pub` | **PASS** — `75` files (`0` changed), `No issues found!` (`21.0s`), **`N_baseline = 257`** (`257/257 PASS`, `0` failed) |
| **Stage 2 Engine & Catalog** | `flutter test --no-pub test/features/scenario_lab/scenario_lab_engine_test.dart` | **PASS** — `11/11` passed (`exit 0`) |
| **Stage 3 Controller, Presenter & 6-Stage UI** | Separate single-file runs: `scenario_lab_controller_test.dart` (`5/5`), `scenario_lab_page_test.dart` (`3/3`) | **PASS** — `8/8` passed (`exit 0`) |
| **Stage 4 Protected Routing & `BudgetsPage` CTA** | Separate single-file runs: `scenario_lab_router_test.dart` (`3/3`), `what_if_router_test.dart` (`3/3`), `budgets_page_test.dart` (`18/18`), `router_test.dart` (`14/14`), `stage2b_router_test.dart` (`7/7`) | **PASS** — `100%` passed (`exit 0`) |
| **Stage 5 Allowlisted Format & Read-Only Check** | `dart format` (`12` allowlist paths: `6` new files formatted); `dart format --output=none --set-exit-if-changed lib test` | **PASS** — `Formatted 85 files (0 changed)` (`exit 0`) |
| **Stage 5 Analyzer** | `flutter analyze --no-pub` | **PASS** — `No issues found!` (`15.3s`, `exit 0`) |
| **Stage 5 Scenario Lab Directory Suite** | `flutter test --no-pub test/features/scenario_lab` | **PASS** — **`N_new = 22`** passed, `0` failed (`exit 0`) |
| **Stage 5 What If? Isolation Regression** | `flutter test --no-pub test/features/what_if` | **PASS** — `31/31` passed, `0` failed (`exit 0`, zero edits to `lib/features/what_if/*` or `test/features/what_if/*`) |
| **Stage 5 Full Regression** | `flutter test --no-pub` | **PASS** — **`N_final = 279`** (`257 + 22`), `0` failed (`exit 0`) |
| **Stage 5 Final Diff & Working-Tree Integrity** | `git diff --check`; `Get-FileHash -Algorithm SHA256` | **PASS** — `DIFF_CHECK_EXIT=0`, `0` staged, `48` entries (`46` + `lib/features/scenario_lab/` + `test/features/scenario_lab/`), all `13` pre-existing dirty SHA-256 hashes unchanged; final `router.dart` SHA-256 `e2e53528c312f8cd318a68c2e10a964d5678f63883364092198ccdc913c28c68`, `budgets_page.dart` SHA-256 `889adeec10f68d95a2e00345b94aa0986e23bde857fbe508a4849ffd09a6e478` |
