# SAKUVA — PH-03 (`F3-02` — Ritme Saku) Stage 2 Implementation Plan (Next.js Integration)

> **Authorization status:** Plan preparation only — **zero repository files modified, zero dependencies installed, zero Git mutations performed.**

---

### 1. Current Implementation Findings

- **Backend Stage 1 (`ACCEPTED`, Layer 2):** All `3` behavior endpoints are live in [backend/app/api/v1/behavior.py](file:///d:/Flutter/sakuva/backend/app/api/v1/behavior.py) and synced with [contracts/openapi.json](file:///d:/Flutter/sakuva/contracts/openapi.json#L1147-L1248):
  - `POST /api/v1/intelligence/behavior/analyze` (`{ period_id }` → `200 InsightListEnvelope` returning current `ACTIVE` insights; `401`/`404`/`409`/`422`).
  - `GET /api/v1/intelligence/behavior/insights` (`page`, `page_size`, optional `period_id` → `200 InsightListEnvelope`; `401`).
  - `PATCH /api/v1/intelligence/behavior/insights/{insight_id}` (`{ status: "RESOLVED" | "DISMISSED" }` → `200 InsightEnvelope`; `401`/`404`/`422`).
- **Next.js `frontend/` current state:**
  - `6` dynamic user routes exist under [frontend/app/(user)/](file:///d:/Flutter/sakuva/frontend/app/(user)/layout.tsx): `/` (Dashboard), `/onboarding`, `/transactions`, `/budgets`, `/tracking`, `/settings`.
  - **Zero** behavior-insights types, API methods, Server Actions, routes, navigation items, or tests exist in `frontend/`.
  - Existing test suite: `54` mocked tests (`npm --prefix frontend test`), `typecheck`, `lint`, and `next build --webpack`.

---

### 2. Existing Functionality to Reuse

- **Server-only FastAPI transport:** [frontend/lib/api/server.ts](file:///d:/Flutter/sakuva/frontend/lib/api/server.ts) (`import "server-only";`, `createServerFastApiClient`, `cache: "no-store"`, verified per-request JWT snapshot, server-only `FASTAPI_BASE_URL`).
- **Auth, user isolation & fail-closed consent:** [frontend/app/(user)/layout.tsx](file:///d:/Flutter/sakuva/frontend/app/(user)/layout.tsx) (`force-dynamic` + `requireUser`), [frontend/lib/portal/server.ts](file:///d:/Flutter/sakuva/frontend/lib/portal/server.ts) (`requireOnboardingComplete()`, `getServerActionContext()`), and `requireAuthorizedPortalSession()` in [frontend/lib/portal/actions-core.ts](file:///d:/Flutter/sakuva/frontend/lib/portal/actions-core.ts).
- **Portal API, zero-trust form parsing & error mapping:** [frontend/lib/portal/api.ts](file:///d:/Flutter/sakuva/frontend/lib/portal/api.ts) (`createPortalApi`, `formatPortalError`), [frontend/lib/portal/forms.ts](file:///d:/Flutter/sakuva/frontend/lib/portal/forms.ts) (`isValidUuid`, `parseEntityId`), [frontend/lib/format/rupiah.ts](file:///d:/Flutter/sakuva/frontend/lib/format/rupiah.ts) (`formatRupiah`).
- **UI primitives & Design System:** [frontend/components/ui/](file:///d:/Flutter/sakuva/frontend/components/ui/card.tsx) (`Alert`, `Badge`, `Button`, `Card`, `Label`, `Select`), Tailwind CSS v4 semantic tokens in [frontend/app/globals.css](file:///d:/Flutter/sakuva/frontend/app/globals.css) (locked SAKUVA palette, `min-height: 44px`, `:focus-visible`), and [frontend/components/app-shell.tsx](file:///d:/Flutter/sakuva/frontend/components/app-shell.tsx) (`role === "user"` navigation isolation protecting `/admin`).
- **Zero new npm dependencies required.**

---

### 3. Remaining Stage 2 Implementation Tasks

1. **Contract Types & Runtime Validators (`frontend/schemas/financial.ts`):** Add `Insight`, `InsightStatus`, `InsightStatusUpdate`, `BehaviorAnalysisRequest`, `InsightEnvelope`, `InsightListEnvelope`, and strict runtime guards (`isInsight`, `isInsightEnvelope`, `isInsightListEnvelope`).
2. **Server-Side Portal API & Form Parsers (`frontend/lib/portal/{api,forms,actions-core}.ts`):**
   - Add `analyzeBehavior(periodId)`, `listInsights({ periodId, page, pageSize })`, and `updateInsightStatus(insightId, { status })` to `createPortalApi` (pure transport — zero rule calculation in Next.js).
   - Add zero-trust parsers `parseBehaviorAnalyzeForm(formData)` and `parseInsightStatusUpdateForm(formData)` rejecting spoofed `user_id`/`role` and allowing only `"RESOLVED" | "DISMISSED"`.
   - Add `executeAnalyzeBehavior` and `executeUpdateInsightStatus` behind `requireAuthorizedPortalSession` (fail-closed auth + consent gate).
3. **Insights Route, Loading Skeleton, Actions & Interactive Controls (`frontend/app/(user)/insights/` + `frontend/components/portal/insights-workspace.tsx`):**
   - `page.tsx` (`export const dynamic = "force-dynamic"`, `requireOnboardingComplete()`): period selector (`period_id` search param), **Analyze ("Analisis Ritme Saku")** action, Active Insights section, and History section (`RESOLVED` / `DISMISSED`).
   - Render every backend-provided `PRD FR-14` / Design System §2.7 field cleanly without re-computing rules: severity badge (`CRITICAL`/`WARNING` paired with text, never color alone), rule label (`BUDGET_EXCEEDED`, `HIGH_SPENDING_PACE`, `CATEGORY_SPENDING_SPIKE`), observed metrics & threshold from `metric_snapshot` (formatted in Rupiah / percentages), applicable period & `generated_at` timestamp, `rule_version`, and supportive Indonesian `recommendation` — plus explicit empty states (0 periods vs. 0 insights), error alert with retry, and Resolve/Dismiss actions.
   - `loading.tsx`: lightweight route loading skeleton matching card geometry.
   - Minimal `"use client"` interactive component (`insights-workspace.tsx`) using React `useActionState` / `useTransition` for inline pending/loading button states (`aria-busy="true"`, disabled while submitting) and non-destructive status updates.
   - `actions.ts` (`"use server"`): `analyzeBehaviorAction` and `updateInsightStatusAction` calling `actions-core.ts`, redirecting on `UNAUTHENTICATED`/`CONSENT_REQUIRED`, and calling `revalidatePath("/insights")` + `revalidatePath("/")`.
4. **Navigation Integration (`frontend/components/app-shell.tsx`):** Add `{ href: "/insights", label: "Insight" }` inside `USER_PORTAL_NAV_ITEMS` (strictly scoped to `role === "user"`, leaving `/admin` untouched).
5. **Automated Tests (`frontend/tests/portal-insights.test.mjs` + `frontend/tests/smoke.test.mjs`):**
   - Schema guard validation, `createPortalApi` request/response contracts (`POST /analyze`, `GET /insights`, `PATCH /insights/{id}`), form parsing (`RESOLVED`/`DISMISSED` only, spoofed fields ignored), fail-closed unauthenticated/missing-consent rejection (`0` fetch calls), `401`/`404`/`409`/`422` error normalization, `force-dynamic` & admin-isolation smoke checks, and static verification that `"use client"` never imports `lib/api/*` or `FASTAPI_BASE_URL`.

---

### 4. Ordered Implementation Plan

| Step | Scope & Target Files | Acceptance / Validation |
|---|---|---|
| **Step 1 — Contracts & Portal API Layer** | Modify [frontend/schemas/financial.ts](file:///d:/Flutter/sakuva/frontend/schemas/financial.ts), [frontend/lib/portal/api.ts](file:///d:/Flutter/sakuva/frontend/lib/portal/api.ts), [frontend/lib/portal/forms.ts](file:///d:/Flutter/sakuva/frontend/lib/portal/forms.ts), [frontend/lib/portal/actions-core.ts](file:///d:/Flutter/sakuva/frontend/lib/portal/actions-core.ts) | Strict TypeScript types + runtime validators; zero rule math in frontend; fail-closed auth/consent in `executeAnalyzeBehavior` & `executeUpdateInsightStatus`. |
| **Step 2 — Insights Route, Loading & UI** | Create `frontend/app/(user)/insights/{page.tsx,actions.ts,loading.tsx}` and `frontend/components/portal/insights-workspace.tsx`; modify [frontend/components/app-shell.tsx](file:///d:/Flutter/sakuva/frontend/components/app-shell.tsx) | `force-dynamic`, `requireOnboardingComplete()`, loading/empty/error/success states, `PRD FR-14` fields displayed from `metric_snapshot`, `>= 44px` touch targets, `/admin` isolation preserved. |
| **Step 3 — Integration & Security Tests** | Create `frontend/tests/portal-insights.test.mjs`; update [frontend/tests/smoke.test.mjs](file:///d:/Flutter/sakuva/frontend/tests/smoke.test.mjs) | Full coverage of API wrappers, form guards, auth/consent fail-closed (`0` fetches), `409` conflict / `404` / `422` handling, `force-dynamic`, and server-only bundle boundary. |
| **Step 4 — Local Validation Suite** | Run `npm --prefix frontend test`, `npm --prefix frontend run typecheck`, `npm --prefix frontend run lint` (Standard Sandbox); optional single `npm --prefix frontend run build` (`next build --webpack`) if separately authorized | All tests pass (`0` failures), `0` TypeScript errors, `0` ESLint errors/warnings; `frontend/package.json` & `package-lock.json` unchanged (`0` new dependencies). |

---

### 5. Relevant Risks and Blockers

1. **Production Webpack Build in Windows Standard Sandbox:** As previously observed in `CP-03`/`CP-04`, `npm run build` (`next build --webpack`) can fail inside Windows Standard Sandbox with transient `EPERM mkdir` under `frontend/.next/`. Running `test`, `typecheck`, and `lint` succeeds in Standard Sandbox; verifying `next build --webpack` requires either a single scoped `BypassSandbox: true` invocation or Owner Host PowerShell.
2. **Backend `metric_snapshot` Shape Resilience:** Because OpenAPI `Insight.metric_snapshot` is an open JSON object (`additionalProperties: true`), frontend rendering must safely format known fields (`actual_spending`, `budget_amount`, `utilization`, `pace_gap`, `threshold_gap`, `current_daily_average`, `previous_daily_average`, `relative_increase`, `scope`, `category_name`, `as_of_date`) with defensive fallbacks so older or future rule versions never crash SSR rendering.
3. **Uncommitted Working-Tree Discipline:** Stage 1 backend/migration/roadmap changes and the `18` excluded working-tree entries remain uncommitted; Stage 2 edits must remain strictly isolated inside `frontend/` with zero Git mutations.

---

### 6. Explicit Confirmation

- **No repository changes were made:** `0` files created, modified, or deleted; `0` dependencies installed; `0` commands executed that alter files or Git state; `0` PH-04/PH-05/Stage 3 work started.

**STOPPED — Waiting for explicit Project Owner approval to execute this Stage 2 Next.js implementation plan (and specify whether `npm run build` verification should be included).**