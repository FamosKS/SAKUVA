Ran full read-only Git working-tree inventory

# SAKUVA PH-03 (`F3-02` — Ritme Saku) — Revised Stage 2 Remediation Implementation Plan
## `REM-01` (`A03-02`), `REM-02` (`A03-03`) & `REM-03 Tier 1` (`A02-02`)

> **Revision Status:** Incorporates all Project Owner revision directives (strict `import "server-only"` + DI loader architecture, full Git working-tree preservation inventory, explicit PH-02 exclusions, and reinforced technical safeguards). Zero repository files were modified.

---

## 1. Revised Repository Baseline & Git Preservation Inventory

- **Branch:** `feature/f1-03-database-foundation`
- **HEAD Commit:** `320dcd0ecdaa7bc4d45da085281d071e7a1cdea1`
- **Staged Index (`git diff --cached --name-status`):** Empty (`0` staged files)
- **Complete Working-Tree Inventory (`git status --short --branch -uall`):** `12` modified (`M`), `1` deleted (`D`), `34` untracked (`??`).

### A. Existing Changes Outside Remediation Scope (MUST Remain 100% Untouched)

| Category | Status | Exact Paths |
|---|---|---|
| **Stage 1 Backend / Contract / Roadmap (Modified — 6)** | `M` | `backend/app/core/errors.py`, `backend/app/main.py`, `backend/tests/support/synthetic_postgrest.py`, `backend/tests/test_app_startup.py`, `contracts/openapi.json`, `docs/DEVELOPMENT_ROADMAP.md` |
| **Stage 1 Backend / Migration / pgTAP (Untracked — 9)** | `??` | `backend/app/api/v1/behavior.py`, `backend/app/repositories/behavior.py`, `backend/app/schemas/behavior.py`, `backend/app/services/behavior.py`, `backend/app/services/behavior_engine.py`, `backend/tests/integration/test_behavior_insights.py`, `backend/tests/unit/test_behavior_engine.py`, `supabase/migrations/202611290001_seed_behavior_rules_and_insight_dedup.sql`, `supabase/tests/ph03_behavior_migrations_test.sql` |
| **Stage 2 Frontend Outside Target Files (Modified — 5, Untracked — 1)** | `M` / `??` | `M frontend/components/app-shell.tsx`, `M frontend/lib/portal/actions-core.ts`, `M frontend/lib/portal/api.ts`, `M frontend/lib/portal/forms.ts`, `M frontend/schemas/financial.ts`, `?? frontend/app/(user)/insights/loading.tsx` |
| **Pre-Existing Excluded Entries & Saved Plans/Reports (Deleted — 1, Untracked — 20)** | `D` / `??` | `D frontend/.env.example`, `?? batch-report.yaml`, `?? plans/# SAKUVA — PH-02H Cross-Stack Integ.txt`, `?? plans/# SAKUVA — Plan 012 Revision 6.txt`, `?? plans/002-custom-sakuva-skills-architecture.md`, `?? plans/012-workspace-preservation-and-safe-repository-recovery-revision-4-DRAFT.md`, `?? plans/012-workspace-preservation-and-safe-repository-recovery-revision-5-DRAFT.md`, `?? plans/012-workspace-preservation-and-safe-repository-recovery-revision-6-DRAFT.md`, `?? plans/012-workspace-preservation-draft.md`, `?? plans/PH-02G-stage-2B-execution-plan-revision-1.md`, `?? plans/PH-02G-stage-2B-execution-plan-revision-2.md`, `?? plans/PH-02G-stage-2B-execution-plan-revision-3.md`, `?? plans/PH-02H-Closeout\` Revision 8 — Presented Directly in Response.txt`, `?? plans/PH-02H-cross-stack-verification-and-closeout-execution-plan-revision-3-DRAFT.md`, `?? plans/SAKUVA PH-03 (F3-02 — Ritme Saku) — Stage 2 Formal Evidence Audit Report.md`, `?? plans/SAKUVA PH-03 (F3-02 — Ritme Saku) — Stage 2 Remediation Implementation Plan.md`, `?? plans/SAKUVA — GAP-01 Read-Only Repository Source Recovery Report.md`, `?? plans/SAKUVA — PH-03 (F3-02 — Ritme Saku) Read-Only Assessment & Implementation Plan.md`, `?? plans/SAKUVA — PH-03 (F3-02 — Ritme Saku) Stage 2 Implementation Plan (Next.js Integration).md`, `?? plans/SAKUVA — Plan 012 Revision 6 Blocker 5 — Formal Manifest Schema & Validator Proposal.md`, `?? plans/SAKUVA — Plan 012 Revision 6.txt` |

### B. Existing Changes Within Proposed Target Files (5 Existing + 3 New Pure/Adapter Files)

| Target File | Current Git Status | Pre-Existing Stage 2 Content to Preserve |
|---|---|---|
| [insights-workspace.tsx](file:///d:/Flutter/sakuva/frontend/components/portal/insights-workspace.tsx) | `??` (Stage 2) | Full `"use client"` Ritme Saku UI, `useActionState` pending states, non-judgmental Indonesian copy, `>= 44px` controls, empty/error/active/history sections. |
| [insights/page.tsx](file:///d:/Flutter/sakuva/frontend/app/(user)/insights/page.tsx) | `??` (Stage 2) | `export const dynamic = "force-dynamic"`, `requireOnboardingComplete()`, fail-closed `!access.ready` alert, `<InsightsWorkspace ... />` props. |
| [insights/actions.ts](file:///d:/Flutter/sakuva/frontend/app/(user)/insights/actions.ts) | `??` (Stage 2) | `"use server"`, `getServerActionContext()`, `executeAnalyzeBehavior`, `executeUpdateInsightStatus`, `redirect("/login")`, `redirect("/onboarding")`, `revalidatePath("/insights")` + `revalidatePath("/")`. |
| [portal-insights.test.mjs](file:///d:/Flutter/sakuva/frontend/tests/portal-insights.test.mjs) | `??` (Stage 2) | All existing `INS-01` through `INS-06` test suites unchanged; new `INS-07`–`INS-10` appended additively. |
| [smoke.test.mjs](file:///d:/Flutter/sakuva/frontend/tests/smoke.test.mjs) | `M` (Stage 2) | All pre-existing PH-01/PH-02/PH-03 smoke assertions preserved intact; boundary assertions extended additively. |

### C. Preservation Safeguards
- Perform narrow, surgical `edit_file` edits only on the 5 existing target files and `write_file` only for the 3 new `frontend/lib/portal/` modules.
- **Zero** `git reset`, `git clean`, `git stash`, `git checkout`, `git restore`, `git add`, `git commit`, or `git push`.
- Zero edits to `frontend/package.json`, `frontend/package-lock.json`, `frontend/lib/format/rupiah.ts`, `frontend/app/(user)/budgets/page.tsx`, `frontend/app/(user)/page.tsx`, or any file outside `frontend/`.
- Verify preservation post-implementation by diffing `git status --short --branch -uall` and `git diff --cached --name-status` against the baseline inventory above.

---

## 2. Revised Server/Client Dependency Architecture

To avoid weakening Next.js server/client isolation for Node testability, page loading is split into a **pure DI core** and a **strict `import "server-only"` adapter**:

```text
Client Bundle ("use client")
  frontend/components/portal/insights-workspace.tsx
    └──> frontend/lib/portal/insights-view.ts          [PURE / CLIENT-SAFE]
           ├──> ../format/rupiah.ts                    (runtime — unchanged integer formatRupiah)
           ├──> type { Insight, Period }               (type-only from ../../schemas/financial.ts)
           └──> type { PortalActionResult }            (type-only from ./actions-core.ts)

Server Action ("use server")
  frontend/app/(user)/insights/actions.ts
    ├──> next/cache (revalidatePath) & next/navigation (redirect)   [REMAINS IN SERVER ACTIONS]
    ├──> frontend/lib/portal/server.ts                 [import "server-only"]
    ├──> frontend/lib/portal/actions-core.ts
    └──> frontend/lib/portal/insights-view.ts          (pure resolveInsightActionOutcome)

Server Component (Dynamic SSR)
  frontend/app/(user)/insights/page.tsx
    ├──> frontend/lib/portal/server.ts                 [import "server-only"]
    ├──> frontend/lib/portal/insights-loader.ts        [import "server-only" ADAPTER]
    │      ├──> "server-only"                          (compile-time Next.js guard)
    │      ├──> ./api.ts (formatPortalError, type PortalApi)
    │      └──> ./insights-loader-core.ts              [PURE DI CORE — zero server/API imports]
    │             ├──> ./forms.ts (isValidUuid)
    │             └──> type { Insight, Period }        (type-only from ../../schemas/financial.ts)
    └──> frontend/components/portal/insights-workspace.tsx

Node Test Runner (node --import tsx --test)
  frontend/tests/portal-insights.test.mjs
    ├──> ../lib/portal/insights-view.ts                (pure — no server-only / no Next runtime)
    ├──> ../lib/portal/insights-loader-core.ts         (pure DI — injects mock listPeriods/listInsights/formatError)
    ├──> ../lib/portal/api.ts                          (passes real formatPortalError into DI core in tests)
    └──> ../lib/portal/actions-core.ts, ../lib/portal/forms.ts, ../schemas/financial.ts
```

### Key Boundary Guarantees
1. **`insights-loader.ts` enforces `import "server-only";` on line 1:** Any accidental import into a `"use client"` component fails `next build --webpack` at compile time.
2. **`insights-loader-core.ts` uses pure Dependency Injection (`InsightsPageLoaderDeps`):** Accepts `{ listPeriods, listInsights, formatError }` and imports ONLY `isValidUuid` from `./forms` plus type-only `{ Insight, Period }` from `../../schemas/financial`. It has zero runtime or transitive dependency on `lib/api/*`, `lib/portal/api.ts`, `lib/portal/server.ts`, or `FASTAPI_BASE_URL`.
3. **`insights-view.ts` is strictly client-safe and pure:** Uses type-only imports for `Insight`, `Period`, and `PortalActionResult`; imports `formatRupiah` (unchanged) for integer Rupiah formatting; exposes `resolveInsightActionOutcome(result)` as a pure decision helper while `redirect()` and `revalidatePath()` remain strictly inside `app/(user)/insights/actions.ts`.
4. **Defense-in-depth static test (`smoke.test.mjs`):** Verifies `insights-loader.ts` declares `import "server-only"` AND verifies zero `"use client"` components import `lib/api/client`, `lib/api/server`, `lib/portal/api`, `lib/portal/server`, `lib/portal/insights-loader`, `lib/portal/insights-loader-core`, or reference `FASTAPI_BASE_URL`.

---

## 3. Updated Exact File-Change Inventory (`frontend/` Only)

| # | File Path | Action | Remediation | Essential / Optional | Why & Proposed Change |
|---|---|---|---|---|---|
| 1 | `frontend/lib/portal/insights-view.ts` | Create | `REM-01`, `REM-02`, `REM-03 Tier 1` | **Essential** | Pure client-safe module exporting formatting/display helpers (`formatSafeRupiah`, `formatDecimalRupiahAverage`, `formatPercent`, `formatInteger`, `formatTimestamp`, `getResolved*`, `getRuleTitle`, `getSeverityMeta`, `getStatusMeta`, `getScopeLabel`, `getPeriodRangeLabel`, `extractMetricRows` with `BUDGET_EXCEEDED` threshold fixed to `>= ${threshold}`), `partitionInsights`, and pure `resolveInsightActionOutcome`. Keeps `formatRupiah()` unchanged; `formatDecimalRupiahAverage` enforces `typeof value === "number" && Number.isFinite(value) && value >= 0 && value <= Number.MAX_SAFE_INTEGER` and deterministic 2-decimal formatting (`value.toFixed(2)` → `Rp14.285,71`, or `Rp15.000` when `.00`), matching `behavior_engine.py`'s `round(avg, 2)`. |
| 2 | `frontend/lib/portal/insights-loader-core.ts` | Create | `REM-03 Tier 1` | **Essential** | Pure DI page-data loader `loadInsightsPageDataCore(deps, rawPeriodId)` handling UUID validation (`isValidUuid`), owned period selection/fallback, `listInsights({ periodId, page: 1, pageSize: 50 })` invocation, and error delegation to injected `deps.formatError`. Zero server/API imports; directly testable in Node. |
| 3 | `frontend/lib/portal/insights-loader.ts` | Create | `REM-03 Tier 1` | **Essential** | Strict `import "server-only";` adapter wiring `PortalApi` (`listPeriods`, `listInsights`) and `formatPortalError` into `loadInsightsPageDataCore` for `insights/page.tsx`. |
| 4 | [insights-workspace.tsx](file:///d:/Flutter/sakuva/frontend/components/portal/insights-workspace.tsx) | Modify | `REM-01`, `REM-02`, `REM-03 Tier 1` | **Essential** | Replace inlined helper definitions with imports from `@/lib/portal/insights-view`; preserve all existing JSX structure, accessibility attributes, `useActionState` pending states, and component behavior unchanged. |
| 5 | [insights/page.tsx](file:///d:/Flutter/sakuva/frontend/app/(user)/insights/page.tsx) | Modify | `REM-03 Tier 1` | **Essential** | Replace inlined `try/catch` period-selection & `listInsights` block with `loadInsightsPageData(access.api, rawPeriodId)` from `@/lib/portal/insights-loader`; preserve `force-dynamic`, `requireOnboardingComplete()`, and fail-closed UI unchanged. |
| 6 | [insights/actions.ts](file:///d:/Flutter/sakuva/frontend/app/(user)/insights/actions.ts) | Modify | `REM-03 Tier 1` | **Essential** | Use pure `resolveInsightActionOutcome(result)` to drive existing `redirect()` and `revalidatePath()` calls inside `"use server"` actions; API contracts and redirect/revalidation behavior remain unchanged. |
| 7 | [portal-insights.test.mjs](file:///d:/Flutter/sakuva/frontend/tests/portal-insights.test.mjs) | Modify | `REM-01`, `REM-02`, `REM-03 Tier 1` | **Essential** | Preserve `INS-01`–`INS-06` intact; append `INS-07`–`INS-10` verifying exact formatted metric values, numeric/boundary semantics, and loader/action-outcome logic. |
| 8 | [smoke.test.mjs](file:///d:/Flutter/sakuva/frontend/tests/smoke.test.mjs) | Modify | `REM-03 Tier 1` | **Essential** | Preserve all existing checks; add assertion that `lib/portal/insights-loader.ts` starts with `import "server-only";` and expand `"use client"` static scan to reject `lib/portal/insights-loader`, `lib/portal/insights-loader-core`, `lib/portal/api`, and `lib/portal/server`. |

---

## 4. Updated Test Scenarios (`REM-03 Tier 1`)

All assertions below verify **actual computed/formatted values and boundary semantics**, not merely label presence:

- **`INS-07` — Fractional & Integer Rupiah Formatting (`REM-01`):**
  - `formatDecimalRupiahAverage`: asserts exact output values:
    - `14285.71` → `"Rp14.285,71"`
    - `21428.57` → `"Rp21.428,57"`
    - `14285.5` → `"Rp14.285,50"`
    - `15000` → `"Rp15.000"`
    - `0` → `"Rp0"`
    - `14999.996` → `"Rp15.000"` (deterministic rounding carry-over without malformed `"Rp14.999,100"`)
  - Safe numeric boundaries / invalid inputs: asserts `-0.01`, `-100`, `Number.NaN`, `Number.POSITIVE_INFINITY`, `Number.NEGATIVE_INFINITY`, `"14285.71"`, `null`, `undefined`, and `Number.MAX_SAFE_INTEGER + 1` all return `null`.
  - Integer-strict guard: asserts `formatSafeRupiah(550000)` → `"Rp550.000"` and `formatSafeRupiah(14285.71)` → `null` (while untouched `rupiah-format.test.mjs` continues proving `formatRupiah` throws `RangeError` on floats).
- **`INS-08` — Metric Values & Boundary Semantics Across All Three Rules (`REM-01`, `REM-02`, `REM-03 Tier 1`):**
  - **`BUDGET_EXCEEDED` boundary snapshots (`<`, `==`, `>`):**
    - Below boundary (`actual_spending: 499999`, `budget_amount: 500000`, `utilization: 0.999998`, `threshold: 1.0`): verifies exact formatted values (`Rp499.999`, `Rp500.000`, `100,0%`, `>= 100,0%`) without crashing.
    - Exact equality boundary (`actual_spending: 500000`, `budget_amount: 500000`, `utilization: 1.0`, `threshold: 1.0`): verifies exact rows `Pengeluaran aktual = "Rp500.000"`, `Batas anggaran = "Rp500.000"`, `Pemakaian anggaran = "100,0%"`, and **`Ambang aturan = ">= 100,0%"`** (explicitly asserting value is NOT `"> 100,0%"`).
    - Above boundary (`actual_spending: 550000`, `budget_amount: 500000`, `utilization: 1.1`, `threshold: 1.0`): verifies `Rp550.000`, `Rp500.000`, `110,0%`, and `>= 100,0%`.
    - Also verifies custom threshold (e.g., `threshold: 0.85` → `>= 85,0%`) and `metric_snapshot` fallbacks for `rule_key`, `rule_version`, and `recommendation`.
  - **`HIGH_SPENDING_PACE`:** verifies exact formatted values `Pengeluaran / Anggaran = "Rp350.000 / Rp500.000"`, `Proporsi anggaran terpakai = "70,0%"`, `Proporsi waktu berjalan = "30,0% (9/30 hari)"`, `Selisih laju = "+40,0%"`, `Ambang selisih laju = ">= 20,0%"`.
  - **`CATEGORY_SPENDING_SPIKE`:** verifies exact decimal averages `Rata-rata harian (7 hari terakhir) = "Rp21.428,57"`, `Rata-rata harian (7 hari sebelumnya) = "Rp14.285,71"`, `Kenaikan relatif = "+50,0%"`, `Ambang lonjakan = ">= 30,0%"`, `Hari terkonfirmasi (kini / lalu) = "7/7 & 7/7 hari"`, `Hari aktif belanja kategori = "4 hari"`; also verifies negative/NaN average fields are omitted safely without throwing while valid sibling rows still render.
- **`INS-09` — Action-Core Edge Cases (`REM-03 Tier 1`):**
  - `executeAnalyzeBehavior` returning `data: []` yields `{ ok: true, data: [] }` with non-judgmental zero-insight copy.
  - `executeUpdateInsightStatus` with `status: "DISMISSED"` sends `PATCH` `{ status: "DISMISSED" }` and returns `"Insight berhasil diabaikan."`.
- **`INS-10` — Pure DI Page Loader, Partitioning & Action Outcome Dispatch (`REM-03 Tier 1`):**
  - `loadInsightsPageDataCore` (tested with injected mocks + real `formatPortalError`):
    - Owned `period_id` selects that exact period and calls `listInsights({ periodId, page: 1, pageSize: 50 })`.
    - Invalid or unowned `period_id` falls back to caller's `ACTIVE` period (or first period) and never passes the unowned ID to `listInsights`.
    - Empty `periods` returns `{ periods: [], selectedPeriod: null, insights: [], loadError: null }` with `0` `listInsights` calls.
    - Rejected `listPeriods` / `listInsights` with `FastApiError(409, ...)` populates normalized Indonesian `loadError` via `formatPortalError` without throwing.
  - `partitionInsights`: verifies exact separation and order preservation between `activeInsights` (`ACTIVE`) and `historyInsights` (`RESOLVED` / `DISMISSED`).
  - `resolveInsightActionOutcome`: verifies exact decision objects for `UNAUTHENTICATED` (`{ redirectTo: "/login", shouldRevalidate: false }`), `CONSENT_REQUIRED` (`{ redirectTo: "/onboarding", shouldRevalidate: false }`), `ok: true` (`{ redirectTo: null, shouldRevalidate: true }`), and `VALIDATION_ERROR` / `API_ERROR` (`{ redirectTo: null, shouldRevalidate: false }`).
- **`smoke.test.mjs`:** Verifies `import "server-only"` on `insights-loader.ts` and zero `"use client"` imports of any server/loader/API module.

---

## 5. Explicit PH-02 Exclusions (`A03-03` Scope Clarification)

- **`frontend/app/(user)/budgets/page.tsx` (`L255`: `status.actual_expense > status.budget_amount`)** and **`frontend/app/(user)/page.tsx` (`L323`: `item.actual_expense > item.budget_amount`)** are **explicitly EXCLUDED** from `REM-02` and will **NOT** be modified.
- Both files belong to already-checkpointed PH-02 budget/dashboard views outside the PH-03 F3-02 Stage 2 Ritme Saku scope.
- Both locations are recorded strictly as **separate unresolved PH-02 observations** requiring an explicit future Project Owner scope decision and are **NOT** classified as resolved by `REM-02`.

---

## 6. Updated Execution Sequence

1. Create `frontend/lib/portal/insights-view.ts` (`REM-01`, `REM-02`, pure view helpers + `partitionInsights` + `resolveInsightActionOutcome`).
2. Create `frontend/lib/portal/insights-loader-core.ts` (pure DI loader core — zero server/API imports).
3. Create `frontend/lib/portal/insights-loader.ts` (`import "server-only";` adapter wiring `PortalApi` + `formatPortalError`).
4. Surgically update [insights-workspace.tsx](file:///d:/Flutter/sakuva/frontend/components/portal/insights-workspace.tsx), [insights/page.tsx](file:///d:/Flutter/sakuva/frontend/app/(user)/insights/page.tsx), and [insights/actions.ts](file:///d:/Flutter/sakuva/frontend/app/(user)/insights/actions.ts) preserving all existing Stage 2 behavior and contracts.
5. Append `INS-07`–`INS-10` in [portal-insights.test.mjs](file:///d:/Flutter/sakuva/frontend/tests/portal-insights.test.mjs) and extend static boundary assertions in [smoke.test.mjs](file:///d:/Flutter/sakuva/frontend/tests/smoke.test.mjs).
6. Run local validation suite and read-only Git preservation verification.

---

## 7. Updated Validation & Layer 3 Evidence Requirements

### Validation Commands (To Execute Only After Approval)
1. `npm --prefix frontend test` — `exit 0`, `0` failures; report the **actual total number of tests executed and passed** (relative to the `61`-test pre-remediation baseline), including `rupiah-format.test.mjs`, `INS-01`–`INS-10`, and `smoke.test.mjs`.
2. `npm --prefix frontend run typecheck` — `tsc --noEmit`, `exit 0`, `0` errors.
3. `npm --prefix frontend run lint` — `eslint .`, `exit 0`, `0` errors and `0` warnings.
4. `npm --prefix frontend run build` (`next build --webpack`) — `exit 0`, verifying `ƒ /insights` compiles cleanly and Next.js `server-only` isolation holds with zero client-bundle violations.
5. Read-only `git -c core.quotepath=false status --short --branch -uall`, `git diff --cached --name-status`, `git diff --name-status frontend/package.json frontend/package-lock.json frontend/lib/format/rupiah.ts`, and `git diff --check frontend/` — proving `0` staged files, `0` edits outside the 8 authorized `frontend/` paths, `0` new dependencies, unchanged `formatRupiah()`, and full preservation of all pre-existing Stage 1, Stage 2, and excluded working-tree entries.

### Required Evidence Package for Subsequent Layer 3 Evaluation
- Exact changed/created file list and diff summary (`frontend/` only; zero edits to PH-02 `budgets/page.tsx` or `(user)/page.tsx`).
- Verbatim outputs and exit codes of `test` (with actual achieved test count), `typecheck`, `lint`, and `next build --webpack`.
- Verified confirmation of `import "server-only"` on `insights-loader.ts`, zero client imports of server/loader modules, and preserved `formatRupiah()` integer strictness.
- Explicit Layer 3 tracking statement recording `REM-01`, `REM-02`, and `REM-03 Tier 1` evidence while keeping **`A02-02` OPEN** pending Tier 2 and **`A06-01` DEFERRED** pending live E2E.

---

## 8. Explicit Tier 2 Exclusion Confirmation

- **`REM-03 Tier 2` (component DOM rendering & `useActionState` hook interaction tests) remains strictly EXCLUDED** — neither planned nor authorized here.
- **Live cross-stack browser E2E (`A06-01`) remains DEFERRED.**
- **`A02-02` MUST remain OPEN** upon completion of `REM-03 Tier 1` until Tier 2 is separately authorized, executed, validated, and accepted by the Project Owner.

---

Awaiting explicit Project Owner approval before making any repository changes.

**FINAL STATUS: IMPLEMENTATION NOT STARTED — EXECUTION APPROVAL PENDING.**