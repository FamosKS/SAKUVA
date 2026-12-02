# SAKUVA PH-03 (`F3-02` — Ritme Saku) — Stage 2 Remediation Implementation Plan

> **Authorization Mode:** Read-Only Remediation Planning only. Zero repository files were created, modified, deleted, or staged.

---

## A. Repository Baseline

- **Current Branch:** `feature/f1-03-database-foundation`
- **Current HEAD Commit:** `320dcd0ecdaa7bc4d45da085281d071e7a1cdea1`
- **Staged Index:** Empty (`0` staged files)
- **Working Tree Status:**
  - Stage 1 uncommitted files (`backend/*`, `contracts/openapi.json`, `docs/DEVELOPMENT_ROADMAP.md`, `supabase/migrations/202611290001_*`, `supabase/tests/ph03_behavior_migrations_test.sql`) remain intact.
  - Stage 2 uncommitted files (`6` modified + `5` untracked files strictly inside `frontend/`) remain intact.
  - `frontend/package.json` and `frontend/package-lock.json` are unmodified (`0` new dependencies).
  - Pre-existing excluded entries (`D frontend/.env.example`, `batch-report.yaml`, and prior `plans/*` drafts/notes) remain intact.
- **Changes Detected Since the Stage 2 Formal Evidence Audit:**
  - One new untracked plan/report document added in `plans/`: [SAKUVA PH-03 (F3-02 — Ritme Saku) — Stage 2 Formal Evidence Audit Report.md](file:///d:/Flutter/sakuva/plans/SAKUVA%20PH-03%20(F3-02%20—%20Ritme%20Saku)%20—%20Stage%202%20Formal%20Evidence%20Audit%20Report.md).
  - **Zero** changes to any file inside `frontend/`, `backend/`, `supabase/`, `contracts/`, or `docs/` since the audit.

---

## B. Finding Verification

### `REM-01` (`A03-02`) — Financial Metric Formatting (`CATEGORY_SPENDING_SPIKE` Decimal Averages)
- **Relevant Files:**
  - [insights-workspace.tsx](file:///d:/Flutter/sakuva/frontend/components/portal/insights-workspace.tsx#L44-L49) & [insights-workspace.tsx](file:///d:/Flutter/sakuva/frontend/components/portal/insights-workspace.tsx#L243-L263)
  - [rupiah.ts](file:///d:/Flutter/sakuva/frontend/lib/format/rupiah.ts#L14-L30) & [rupiah-format.test.mjs](file:///d:/Flutter/sakuva/frontend/tests/rupiah-format.test.mjs#L16-L21)
  - [behavior_engine.py](file:///d:/Flutter/sakuva/backend/app/services/behavior_engine.py#L440-L441) *(read-only contract reference)*
- **Current Implementation Behavior:** `behavior_engine.py` emits `"current_daily_average": round(current_avg, 2)` and `"previous_daily_average": round(previous_avg, 2)` (Python `float`). `insights-workspace.tsx` routes both values through `formatSafeRupiah(value)`, which requires `Number.isSafeInteger(value)` and returns `null` for any non-integer float.
- **Verification Evidence:** Confirmed verbatim at `insights-workspace.tsx#L44-L49` and `#L244-L245`. Also confirmed that `rupiah-format.test.mjs#L16-L21` explicitly enforces `formatRupiah(12.5)` throwing `RangeError` to protect integer Rupiah ledger invariants (`AGENTS.md §5`).
- **Original Finding Still Valid:** **YES — REPRODUCED.**

### `REM-02` (`A03-03`) — Inclusive Threshold Semantics (`BUDGET_EXCEEDED`)
- **Relevant Files:**
  - [insights-workspace.tsx](file:///d:/Flutter/sakuva/frontend/components/portal/insights-workspace.tsx#L207-L208)
  - [behavior_engine.py](file:///d:/Flutter/sakuva/backend/app/services/behavior_engine.py#L188-L191) *(read-only contract reference)*
- **Current Implementation Behavior:** `behavior_engine.py` triggers `BUDGET_EXCEEDED` inclusively (`actual_spending >= budget_amount` / `spending_ratio + _FLOAT_EPSILON >= threshold`), while `insights-workspace.tsx#L208` displays `value: \`> ${threshold}\``.
- **Verification Evidence:** Confirmed verbatim at `insights-workspace.tsx#L208` (`if (threshold) rows.push({ label: "Ambang aturan", value: \`> ${threshold}\` });`).
- **Original Finding Still Valid:** **YES — REPRODUCED.**

### `REM-03` (`A02-02`) — Automated Test Coverage Gaps
- **Relevant Files:**
  - [portal-insights.test.mjs](file:///d:/Flutter/sakuva/frontend/tests/portal-insights.test.mjs#L1-L493)
  - [smoke.test.mjs](file:///d:/Flutter/sakuva/frontend/tests/smoke.test.mjs#L150-L224)
  - [insights-workspace.tsx](file:///d:/Flutter/sakuva/frontend/components/portal/insights-workspace.tsx), [insights/page.tsx](file:///d:/Flutter/sakuva/frontend/app/(user)/insights/page.tsx), [insights/actions.ts](file:///d:/Flutter/sakuva/frontend/app/(user)/insights/actions.ts)
  - [package.json](file:///d:/Flutter/sakuva/frontend/package.json#L10-L35) & [tsconfig.json](file:///d:/Flutter/sakuva/frontend/tsconfig.json#L25-L29)
- **Current Implementation Behavior:**
  - The test runner is Node's built-in `node --import tsx --test` with zero browser/DOM test libraries (`jsdom`, `@testing-library/react`, Playwright are not installed).
  - Existing tests import pure `lib/portal/*.ts` modules using relative paths (matching `actions-core.ts`, `forms.ts`, `api.ts`) because `app/` and `components/` rely on Next.js `@/*` aliases and `next/navigation` / `next/cache` / `server-only` runtime bindings.
  - `extractMetricRows`, `InsightsPage` period-selection/error-handling logic, and `actions.ts` redirect/revalidation branching are currently inlined inside `insights-workspace.tsx`, `page.tsx`, and `actions.ts` with zero unit tests; `INS-01`–`INS-06` only test a `BUDGET_EXCEEDED` fixture and do not test `HIGH_SPENDING_PACE`, `CATEGORY_SPENDING_SPIKE`, `0`-insight responses, or `DISMISSED` action execution.
- **Original Finding Still Valid:** **YES — REPRODUCED.**

---

## C. Proposed Remediation

### `REM-01` (`A03-02`) — Safe Decimal Rupiah Formatting for Daily Averages
- **Proposed Approach:**
  - Keep [rupiah.ts](file:///d:/Flutter/sakuva/frontend/lib/format/rupiah.ts) (`formatRupiah`) **completely unchanged** so integer Rupiah invariants for transactions, budgets, and ledger balances remain strictly enforced.
  - Create a pure, relative-import helper module `frontend/lib/portal/insights-view.ts` containing the pure Ritme Saku view-model and formatting helpers (moved cleanly out of `insights-workspace.tsx`), including a dedicated `formatDecimalRupiahAverage(value: unknown): string | null`:
    - Guards `typeof value === "number" && Number.isFinite(value) && value >= 0 && value <= Number.MAX_SAFE_INTEGER` (returns `null` for negative numbers, `NaN`, `Infinity`, strings, `null`, `undefined`, or unsafe magnitudes).
    - Uses `value.toFixed(2).split(".")` so exact backend `round(avg, 2)` precision is preserved with deterministic, ICU-independent Indonesian formatting:
      - If fractional part is `"00"` (integers such as `15000` or `0`, or carry-over like `14999.996` → `15000.00`), returns `formatRupiah(whole)` (e.g., `Rp15.000`, `Rp0`).
      - Otherwise returns `` `${formatRupiah(whole)},${fracStr}` `` (e.g., `14285.71` → `Rp14.285,71`, `14285.5` → `Rp14.285,50`).
  - Route `CATEGORY_SPENDING_SPIKE`'s `current_daily_average` and `previous_daily_average` through `formatDecimalRupiahAverage`, while keeping `BUDGET_EXCEEDED` and `HIGH_SPENDING_PACE` `actual_spending` / `budget_amount` on integer-strict `formatSafeRupiah`.
- **Expected Files Modified / Created:**
  - Create `frontend/lib/portal/insights-view.ts`
  - Modify [insights-workspace.tsx](file:///d:/Flutter/sakuva/frontend/components/portal/insights-workspace.tsx) (import pure formatting/view helpers from `@/lib/portal/insights-view`)
- **Expected Behavioral Outcome:** Finite non-negative decimal daily averages render accurately with Indonesian Rupiah formatting (`Rp14.285,71`) without truncating/losing decimal precision or omitting rows; invalid/negative/non-finite inputs still degrade safely to omitted rows without throwing; integer `formatRupiah` behavior is preserved 100%.
- **Potential Regression Risks:** Low — `formatRupiah` is untouched; only `CATEGORY_SPENDING_SPIKE` average display changes; safe-integer bounds remain checked before calling `formatRupiah(whole)`.

### `REM-02` (`A03-03`) — Align `BUDGET_EXCEEDED` Threshold Label to Inclusive `>=`
- **Proposed Approach:**
  - In `extractMetricRows` (inside `frontend/lib/portal/insights-view.ts`), change the `BUDGET_EXCEEDED` threshold value string from `` `> ${threshold}` `` to `` `>= ${threshold}` ``.
- **Expected Files Modified:**
  - `frontend/lib/portal/insights-view.ts` (replacing the moved line from [insights-workspace.tsx](file:///d:/Flutter/sakuva/frontend/components/portal/insights-workspace.tsx#L208)).
- **Expected Behavioral Outcome:** `BUDGET_EXCEEDED` displays `Ambang aturan: >= 100,0%` (matching `behavior_engine.py#L188-L191`, `HIGH_SPENDING_PACE`, and `CATEGORY_SPENDING_SPIKE`).
- **Potential Regression Risks:** Negligible — single character change in display string.

### `REM-03` (`A02-02`) — Deterministic Test Coverage Expansion (Zero New Dependencies)
- **Proposed Approach:**
  - Follow SAKUVA's established `actions-core.ts` testability pattern (pure relative-import logic in `lib/portal/`, thin Next.js route/action/UI wrappers):
    1. **Pure View-Model Helpers (`frontend/lib/portal/insights-view.ts`):** Export `formatSafeRupiah`, `formatDecimalRupiahAverage`, `formatPercent`, `formatInteger`, `formatTimestamp`, `getResolvedRuleKey`, `getResolvedRuleVersion`, `getResolvedRecommendation`, `getRuleTitle`, `getSeverityMeta`, `getStatusMeta`, `getScopeLabel`, `getPeriodRangeLabel`, `extractMetricRows`, and `partitionInsights(insights)`.
    2. **Pure `InsightsPage` Loader (`frontend/lib/portal/insights-view.ts`):** Extract `loadInsightsPageData(api, rawPeriodId)` from [insights/page.tsx](file:///d:/Flutter/sakuva/frontend/app/(user)/insights/page.tsx) so `page.tsx` becomes a thin Server Component calling `requireOnboardingComplete()` → `loadInsightsPageData(access.api, rawPeriodId)` → `<InsightsWorkspace ... />`.
    3. **Pure Server Action Outcome Dispatcher (`frontend/lib/portal/insights-view.ts`):** Extract `resolveInsightActionOutcome(result)` (returning `{ redirectTo: "/login" | "/onboarding" | null; shouldRevalidate: boolean }`) used by [insights/actions.ts](file:///d:/Flutter/sakuva/frontend/app/(user)/insights/actions.ts) so `actions.ts` redirect and `revalidatePath` branching is deterministically tested without requiring a Next.js runtime harness.
    4. **Additive Test Suites (`INS-07` through `INS-10`) in [portal-insights.test.mjs](file:///d:/Flutter/sakuva/frontend/tests/portal-insights.test.mjs):** Add targeted tests without duplicating existing `INS-01`–`INS-06` or `portal-security.test.mjs` coverage.
- **Expected Files Modified / Created:**
  - Create `frontend/lib/portal/insights-view.ts`
  - Modify [insights-workspace.tsx](file:///d:/Flutter/sakuva/frontend/components/portal/insights-workspace.tsx)
  - Modify [insights/page.tsx](file:///d:/Flutter/sakuva/frontend/app/(user)/insights/page.tsx)
  - Modify [insights/actions.ts](file:///d:/Flutter/sakuva/frontend/app/(user)/insights/actions.ts)
  - Modify [portal-insights.test.mjs](file:///d:/Flutter/sakuva/frontend/tests/portal-insights.test.mjs)
- **Expected Behavioral Outcome:** Full deterministic test coverage of metric extraction/formatting for all three rules, decimal averages, inclusive threshold semantics, `0`-insight and `DISMISSED` action-core paths, `InsightsPage` period selection/empty/error behavior, and `actions.ts` redirect/revalidation decisions — with zero new npm dependencies.
- **Potential Regression Risks:** Low — pure refactoring of helper extraction into `lib/portal/insights-view.ts`; must ensure `insights-view.ts` remains client-safe (zero `server-only`, zero `lib/api/*`, zero `FASTAPI_BASE_URL` imports) so importing it from `"use client"` `insights-workspace.tsx` does not violate server-only bundle boundaries or break `next build --webpack`. *(Note: `loadInsightsPageData` will accept a minimal structural `Pick<PortalApi, "listPeriods" | "listInsights">` type-only parameter and use `formatPortalError` only via a clean pure boundary or keep `loadInsightsPageData` in a server-safe module `frontend/lib/portal/insights-loader.ts` so `insights-workspace.tsx` never pulls `portal/api.ts` or `lib/api/client.ts` into the client bundle!)*
  - **Refined boundary split (critical safety catch):**
    - `frontend/lib/portal/insights-view.ts` *(client-safe, pure presentation/formatting + `partitionInsights` + `resolveInsightActionOutcome`; imports ONLY `../format/rupiah`, type-only `../../schemas/financial`, and type-only `./actions-core`)* — imported by `insights-workspace.tsx`, `actions.ts`, and `portal-insights.test.mjs`.
    - `frontend/lib/portal/insights-loader.ts` *(pure server-side page loader `loadInsightsPageData`; imports `./api`, `./forms`, type-only `../../schemas/financial`)* — imported ONLY by `app/(user)/insights/page.tsx` and `portal-insights.test.mjs`.
    - This guarantees **zero** `lib/api/*` transitive imports into the `"use client"` bundle!

---

## D. Test and Validation Strategy

### New Test Cases to Add in [portal-insights.test.mjs](file:///d:/Flutter/sakuva/frontend/tests/portal-insights.test.mjs)

1. **`INS-07` — Decimal Average & Integer Rupiah Formatting (`REM-01`):**
   - `formatDecimalRupiahAverage`: asserts `14285.71` → `"Rp14.285,71"`, `14285.5` → `"Rp14.285,50"`, `15000` → `"Rp15.000"`, `0` → `"Rp0"`, `14999.996` → `"Rp15.000"`.
   - Invalid inputs: asserts `-1`, `-0.01`, `Number.NaN`, `Number.POSITIVE_INFINITY`, `"14285.71"`, `null`, `undefined`, and `Number.MAX_SAFE_INTEGER + 1` return `null`.
   - Existing integer guard: asserts `formatSafeRupiah(550000)` → `"Rp550.000"` and `formatSafeRupiah(14285.71)` → `null`.
2. **`INS-08` — `extractMetricRows` & Presentation Metadata for All Three Rules (`REM-01`, `REM-02`, `REM-03`):**
   - `BUDGET_EXCEEDED`: asserts `Pengeluaran aktual`, `Batas anggaran`, `Pemakaian anggaran`, and **`Ambang aturan` === `">= 100,0%"`** (specifically rejecting `"> 100,0%"`); tests fallback resolution of `rule_key`, `rule_version`, and `recommendation` from `metric_snapshot`.
   - `HIGH_SPENDING_PACE`: asserts `Pengeluaran / Anggaran`, `Proporsi anggaran terpakai`, `Proporsi waktu berjalan` including `(elapsed/total hari)`, `Selisih laju`, and `Ambang selisih laju` (`">= 20,0%"`).
   - `CATEGORY_SPENDING_SPIKE`: asserts non-integer `current_daily_average` (`21428.57` → `"Rp21.428,57"`) and `previous_daily_average` (`14285.71` → `"Rp14.285,71"`) appear alongside `Kenaikan relatif`, `Ambang lonjakan` (`">= 30,0%"`), `Hari terkonfirmasi (kini / lalu)`, and `Hari aktif belanja kategori`; also verifies malformed/negative snapshot fields omit safely without throwing.
3. **`INS-09` — Action-Core Edge Cases: Zero-Insight Analysis & `DISMISSED` Status (`REM-03`):**
   - `executeAnalyzeBehavior` when backend returns `data: []` returns `{ ok: true, data: [] }` with non-judgmental zero-insight Indonesian copy (`Tidak ada pola pengeluaran yang memerlukan perhatian khusus`).
   - `executeUpdateInsightStatus` with `status: "DISMISSED"` sends `PATCH /api/v1/intelligence/behavior/insights/{id}` `{ status: "DISMISSED" }` and returns `"Insight berhasil diabaikan."`.
4. **`INS-10` — `InsightsPage` Data Loader, Partitioning & Server Action Outcome Dispatch (`REM-03`):**
   - `loadInsightsPageData`:
     - Valid owned `period_id` selects that period and calls `listInsights({ periodId, page: 1, pageSize: 50 })`.
     - Invalid or unowned `period_id` falls back to caller's `ACTIVE` period (or first period) and never queries an unowned period.
     - Empty `periods` returns `selectedPeriod: null`, `insights: []`, `loadError: null`, and makes `0` `listInsights` calls.
     - Backend error populates normalized Indonesian `loadError` via `formatPortalError` without throwing.
   - `partitionInsights`: cleanly separates `ACTIVE` insights from `RESOLVED`/`DISMISSED` history while preserving order.
   - `resolveInsightActionOutcome`: asserts `UNAUTHENTICATED` → `{ redirectTo: "/login", shouldRevalidate: false }`, `CONSENT_REQUIRED` → `{ redirectTo: "/onboarding", shouldRevalidate: false }`, `ok: true` → `{ redirectTo: null, shouldRevalidate: true }`, and `VALIDATION_ERROR`/`API_ERROR` → `{ redirectTo: null, shouldRevalidate: false }`.

### Existing Validation Commands (To Run Upon Execution Authorization)
1. `npm --prefix frontend test` — all existing + new tests pass (`65/65`, `0` failures), including `rupiah-format.test.mjs` and `smoke.test.mjs` (server-only boundary walk).
2. `npm --prefix frontend run typecheck` — `tsc --noEmit` (`0` errors).
3. `npm --prefix frontend run lint` — `eslint .` (`0` errors, `0` warnings).
4. `npm --prefix frontend run build` (`next build --webpack`) — verifies dynamic route `ƒ /insights` compiles cleanly and zero `server-only` boundary violations enter the client bundle.
5. Read-only `git status --short --branch` and `git diff --check frontend/` — confirms strict `frontend/`-only scope, `0` staged files, and `package.json`/`package-lock.json` untouched.

### Criteria for Considering Each Finding Remediated
- **`REM-01` (`A03-02`):** `CATEGORY_SPENDING_SPIKE` finite non-negative decimal averages render with exact `2`-decimal Indonesian Rupiah formatting (`Rp14.285,71`), integer Rupiah `formatRupiah` remains strict (`rupiah-format.test.mjs` passes), and `INS-07` + `INS-08` pass.
- **`REM-02` (`A03-03`):** `BUDGET_EXCEEDED` threshold renders `>= 100,0%` matching `behavior_engine.py`, verified by `INS-08`.
- **`REM-03` (`A02-02`):** `INS-07` through `INS-10` pass deterministically alongside all `61` existing tests (`65/65`), `typecheck`, `lint`, and `next build --webpack`, with explicit note that live interactive browser E2E (`A06-01`) remains a separate deferred cross-stack check.

---

## E. Execution Sequence

1. **Create pure client-safe view module (`frontend/lib/portal/insights-view.ts`):** Move presentation/metric helpers from `insights-workspace.tsx`, add `formatDecimalRupiahAverage` (`REM-01`), fix `BUDGET_EXCEEDED` threshold to `>= ${threshold}` (`REM-02`), and export `partitionInsights` and `resolveInsightActionOutcome`.
2. **Create pure server-side page loader (`frontend/lib/portal/insights-loader.ts`):** Extract `loadInsightsPageData` from `app/(user)/insights/page.tsx`.
3. **Wire thin wrappers:** Update [insights-workspace.tsx](file:///d:/Flutter/sakuva/frontend/components/portal/insights-workspace.tsx), [insights/page.tsx](file:///d:/Flutter/sakuva/frontend/app/(user)/insights/page.tsx), and [insights/actions.ts](file:///d:/Flutter/sakuva/frontend/app/(user)/insights/actions.ts) to delegate to `insights-view.ts` and `insights-loader.ts`.
4. **Add `INS-07`–`INS-10` tests:** Update [portal-insights.test.mjs](file:///d:/Flutter/sakuva/frontend/tests/portal-insights.test.mjs).
5. **Run local validation suite & preservation check:** Execute `test`, `typecheck`, `lint`, `build` (`next build --webpack`), and read-only `git status` / `git diff --check`.

---

## F. Scope and Governance Confirmation

- **Limited to the three authorized findings:** Covers strictly `REM-01` (`A03-02`), `REM-02` (`A03-03`), and `REM-03` (`A02-02`).
- **Strictly within `frontend/`:** All proposed additions and edits reside exclusively inside `frontend/`. No backend, OpenAPI contract, database migration, documentation, or Flutter changes are required.
- **Zero new dependencies:** Reuses existing `node --import tsx --test`, TypeScript, ESLint, and Next.js Webpack toolchain; `frontend/package.json` and `frontend/package-lock.json` remain untouched.
- **No unrelated refactoring or feature work:** No PH-04, PH-05, Stage 3 Flutter, roadmap updates, or Git mutations are included.
- **Known limitation (transparent boundary):** Because no browser/DOM testing library is installed in `frontend/`, interactive DOM event simulation (`useActionState` browser transitions) and live Next.js ↔ FastAPI ↔ Supabase round-trips remain covered by `A06-01` (deferred cross-stack E2E verification), not by this bounded unit/integration remediation.

---

**STOPPED — No repository modifications were made. Awaiting explicit Project Owner approval and separate execution authorization before implementing any part of this plan.**

**REMEDIATION PLANNING: COMPLETED**  
**REPOSITORY MODIFICATIONS: NONE**  
**REMEDIATION EXECUTION: NOT AUTHORIZED**  
**PROJECT OWNER APPROVAL: PENDING**