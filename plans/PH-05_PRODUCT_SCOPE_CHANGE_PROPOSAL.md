# PH-05 Product Scope Change Proposal — Financial Capability & Decision Support

**Document ID:** `PROP-PH05-01`  
**Revision:** `1` *(Single internal consistency and evidence-quality revision completed — 1 of 1 maximum)*  
**Status:** `DRAFT_FOR_PROJECT_OWNER_REVIEW` *(Proposal only — not approved; zero implementation, roadmap, PRD/TDD, database, API, or Git changes authorized)*  
**Prepared Date:** `2026-12-01`  
**Prepared For:** Project Owner, SAKUVA Informatics  
**Repository Baseline Inspected:** `D:\Flutter\sakuva` — Branch `feature/f1-03-database-foundation`, `HEAD` `320dcd0ecdaa7bc4d45da085281d071e7a1cdea1`, [DEVELOPMENT_ROADMAP.md](../DEVELOPMENT_ROADMAP.md) (`Last verified: 2026-12-01`)  
**Product Identity:** SAKUVA — *“Uangmu, Lebih Terarah.”* (Smart Allowance & Personal Finance Intelligence for youth aged 17–20)  

> **Statement Epistemic Labels Used Throughout This Proposal:**
> - **Existing Fact:** Verified directly from inspected repository artifacts, documents, schema, contracts, or code.
> - **Approved Direction:** Explicitly decided by the Project Owner prior to this proposal.
> - **Proposal:** A concrete product, technical, or governance recommendation requiring formal Project Owner approval.
> - **Open Question:** An unresolved ambiguity or trade-off requiring an explicit Project Owner decision before PRD/TDD updates or PH-05 implementation planning.

---

## 1. Executive Summary

- **Existing Fact:** Across `PH-01` through `PH-04`, SAKUVA has delivered its core modular-monolith foundation, manual allowance tracking, budgets, daily completeness tracking (`F3-01`), the explainable Financial Behavior Intelligence Engine (“Ritme Saku”, `F3-02`), and Predictive Cashflow & Budget Forecasting (“Prediksi Saku”, `F4-01`/`F4-02`), with `PH-04` closed as `COMPLETE WITH LIMITATIONS` (`docs/DEVELOPMENT_ROADMAP.md`, `2026-12-01`). `PH-05` (`F5-01`, `F5-02`, `F5-03`) remains `NOT_STARTED` across backend (`21/67` OpenAPI operations unimplemented), web user portal, Flutter Android, and admin UI (`frontend/app/admin/page.tsx` is an 8-line placeholder).
- **Existing Fact:** While zero quiz endpoints or UI screens exist in application code today, quiz structures are already embedded in authoritative requirements (`PRD v1.2` `FR-19`/`FR-21`, `BRD v1.1` `BR-10`/`BR-11`, `TDD v1.2` `§4.2`/`§5.1`/`§9`/`§13`), `contracts/openapi.json` (`4` dedicated quiz endpoints, `1` coupled `LessonDetail.quiz_questions` field, `7` quiz schemas), `backend/app/core/errors.py` (`3` quiz error-string mappings), `supabase/seed.sql` (`3` seeded questions), pgTAP tests (`11` quiz assertions), and **live database objects deployed both locally and to remote Supabase (`zustwhsvmpxkqkzwmhva`) during `F1-03`** (`public.quiz_questions`, `public.quiz_attempts`, `public.quiz_questions_public`, `public.submit_quiz_lesson(uuid, jsonb)`, triggers, RLS policies, and privileges).
- **Approved Direction:** Reposition `PH-05` as **Financial Capability & Decision Support**, eliminate quiz features comprehensively (not optional, secondary, or deferred), keep `PH-04` follow-up validation as the immediate priority without restarting `PH-04` implementation, and make zero baseline edits until this proposal is formally approved.
- **Proposal:** Refocus `PH-05` into three tightly aligned MVP deliverables on SAKUVA’s existing FastAPI + Supabase PostgreSQL/RLS + Next.js + Flutter architecture:
  1. **`F5-01` — Contextual Financial Guidance & Decision Support:** Short, practical microlearning guides (“Belajar dari Pola”) mapped directly to `behavior_rules.rule_key` and financial/forecast conditions, paired with supportive decision checklists and deep-links to actionable SAKUVA tools (`/budgets`, `/tracking`, `/transactions`, `/forecast`). Zero quizzes, scores, or school-like progression.
  2. **`F5-02` — Administrative Content & Governance:** Next.js Admin CMS for contextual guidance modules/guides and `rule_key` mappings, validated `behavior_rules` parameter administration, and immutable `admin_audit_logs` viewing—removing all quiz authoring workflows while strictly barring admin access to individual user financial records.
  3. **`F5-03` — Aggregate Analytics & Cross-Platform Integration:** Privacy-preserving aggregate analytics (user activity, guidance engagement, insight resolution/dismissal, tracking/forecast data quality, and feature adoption) enforced in PostgreSQL with `n >= 5` cohort suppression and trusted `app_metadata.role = 'admin'`, plus end-to-end Android/Web/Admin consistency verification.
- **Proposal:** Execute quiz elimination via a safe, forward-only deprecation and removal sequence (contract & docs → backend/seed/test cleanup → forward-only Supabase CLI migration revoking/archiving or dropping legacy quiz objects after explicit Project Owner decision `P5-D01`). Keep `FUT-02` (*What-if purchase simulation*), `FUT-01` (*Savings goals*), and *Safe-to-Spend* (`P4-D07`) **outside** the `PH-05` MVP boundary to protect delivery realism and stability.

---

## 2. Background and Approved Product Direction

- **Existing Fact:** SAKUVA targets Indonesian teenagers and early college students aged 17–20 (`BRD v1.1 §3.1`, `PRD v1.2 §2`). Its brand positioning (*“Uangmu, Lebih Terarah.”*) emphasizes low-friction manual allowance management, explainable behavior insights, modest data-qualified forecasts, and supportive non-judgmental guidance—not banking, payments, or formal financial advising (`PRD v1.2 §1`, `§12.3`).
- **Existing Fact:** Early baseline documents (`BRD v1.1`, `2026-11-07`; `PRD v1.2`, `2026-11-10`; `TDD v1.2`, `2026-11-10`) coupled microlearning with 3–5 question multiple-choice quizzes (`FR-19`), quiz scoring (`quiz_attempts`), quiz authoring in the admin panel (`FR-21`), and quiz-based learning analytics (`FR-23`, `PRD §10`).
- **Existing Fact:** `PRD v1.2 §10` already cautioned that real financial behavior change cannot be inferred merely from transaction counts or quiz scores, and `PRD v1.2 §3` established the principle of **Learning in context** (*“Materi ditawarkan setelah pola terdeteksi, bukan hanya sebagai katalog artikel”*).
- **Approved Direction:** The Project Owner has established five binding product-direction decisions for this proposal:
  1. `PH-05` is repositioned as **Financial Capability & Decision Support**.
  2. **Quiz features must be eliminated comprehensively** from the intended product scope; quizzes must not remain as optional, secondary, or deferred product features, nor be reintroduced under another label.
  3. **`PH-04` remains the next priority** (addressed through its remaining validation/closeout obligations—Stage 2 manual/live-stack browser verification and Stage 3 physical-device UAT—rather than restarting `PH-04` implementation).
  4. This work is strictly limited to preparing the consolidated **PH-05 Product Scope Change Proposal** (one revision cycle maximum).
  5. No roadmap, PRD, TDD, database, API, application code, dependency, or Git changes are authorized at this stage.

---

## 3. Existing PH-05 Baseline

### 3.1 Documented Scope Baseline

- **Existing Fact:** `docs/DEVELOPMENT_ROADMAP.md` (`§3 PH-05`, `§4 F5-01`–`F5-03`, `2026-12-01`) defines `PH-05` (*Learning, admin, and cross-platform integration*) as `NOT_STARTED` with three `P0` tasks:
  - **`F5-01`:** Implement microlearning, quizzes (`3–5` questions per lesson), and contextual learning links (`PRD FR-18`, `FR-19`, `FR-20`).
  - **`F5-02`:** Implement admin content, quiz, and allowed rule management with audit (`PRD FR-21`, `FR-22`).
  - **`F5-03`:** Implement aggregate admin analytics and cross-platform integration tests (`PRD FR-23`, `NFR-04`).

### 3.2 Technical & Repository Implementation Baseline

- **Existing Fact (Database — Implemented in `F1-03`):** `supabase/migrations/202611190001`–`202611190006` (applied locally **and** pushed to remote Supabase `zustwhsvmpxkqkzwmhva` on `2026-11-19`) already created:
  - Learning & quiz tables: `public.learning_modules`, `public.lessons`, `public.quiz_questions`, `public.quiz_attempts`, `public.learning_progress`.
  - Governance tables & triggers: `public.behavior_rules` (seeded in local-only `M-05` `202611290001`), `public.admin_audit_logs` with immutability trigger `prevent_admin_audit_mutation`, and automatic audit triggers (`learning_modules_admin_audit`, `lessons_admin_audit`, `quiz_questions_admin_audit`, `behavior_rules_admin_audit`) via `write_admin_audit_from_trigger()`.
  - Quiz mechanisms: `public.quiz_questions_public` (`security_barrier = true`), `public.submit_quiz_lesson(uuid, jsonb)` (`SECURITY DEFINER`, hardened in `202611190005`), and RLS policies (`learning_modules_published_read`, `lessons_published_read`, `quiz_attempts_owner_all`, `learning_progress_owner_all`, `content_admin_all`, `lessons_admin_all`, `quiz_admin_all`, `behavior_rules_admin_all`, `audit_admin_select`).
  - **Critical Baseline Gap (Existing Fact):** Neither `public.learning_modules` nor `public.lessons` contains a `rule_key` mapping column/table or an `action_route` field required by `PRD FR-20` / `§7`. Furthermore, **zero** admin aggregate SQL RPC functions exist in `supabase/migrations/` yet.
- **Existing Fact (OpenAPI Contract — Defined, Unimplemented):** `contracts/openapi.json` (`3.1.0`, `67` operations total) contains **`21` unimplemented `PH-05` operations**: `5` Learning operations (`GET /learning/modules`, `GET /learning/lessons/{id}`, `POST /learning/lessons/{id}/complete`, `POST /learning/lessons/{id}/quiz/submit`, `GET /learning/progress`) and `16` Admin operations (`2` dashboard analytics, `4` module CRUD, `4` lesson CRUD, `3` quiz question CRUD, `2` behavior rule read/patch, `1` audit log list).
- **Existing Fact (Backend FastAPI):** `46/67` operations (`PH-01`–`PH-04`) are live in `backend/app/api/v1/`. Zero `education` or `admin` routers/services/repositories exist. Only `backend/app/core/errors.py` (L124–L130) and `backend/tests/unit/test_error_mapping.py` (L38–L46) reference quiz PostgreSQL exception strings.
- **Existing Fact (Clients):** Flutter (`lib/`) has zero learning/quiz code and `5` bottom tabs (`Dashboard`, `Transaksi`, `Anggaran`, `Tracking`, `Pengaturan`) plus `/app/insights` and `/app/forecast` via Dashboard CTAs (`lib/app/router.dart`). Next.js (`frontend/`) has zero user learning/quiz pages; `frontend/app/admin/layout.tsx` already enforces fail-closed `requireAdmin()` (`app_metadata.role === 'admin'`), while `frontend/app/admin/page.tsx` is an 8-line placeholder.
- **Existing Fact (Fixtures):** `contracts/fixtures/f1-02-core.json` contains **zero** quiz or learning fixture records (`0` hits). `supabase/seed.sql` contains `1` synthetic module, `1` lesson, and `3` quiz questions (`b0000000-...-0001`..`0003`).

### 3.3 Document Conflicts Identified During Inspection

1. **Existing Fact / Conflict (`PH-04` Status vs. Priority Wording):** `docs/DEVELOPMENT_ROADMAP.md` (`2026-12-01`) records `PH-04` as `COMPLETE WITH LIMITATIONS` (not `NOT_STARTED`), while Approved Direction Item 3 states *“PH-04 remains the next priority.”* **Resolution (consistent with Section 2G):** `PH-04` implementation is complete and accepted with reservations; `PH-04`’s remaining validation obligations (Stage 2 manual/live-stack browser verification and Stage 3 physical-device UAT) remain the immediate operational priority without restarting `PH-04` implementation.
2. **Existing Fact / Conflict (Baseline Docs vs. Approved Direction):** `BRD v1.1`, `PRD v1.2`, `TDD v1.2`, `contracts/openapi.json`, and `docs/DEVELOPMENT_ROADMAP.md` still mandate quizzes (`FR-19`, `BR-10`/`BR-11`, `4` quiz endpoints, `2` quiz tables). **Resolution:** Treat the Project Owner’s Approved Product Direction as superseding intended `PH-05` scope; schedule synchronized updates to `BRD`/`PRD`/`TDD`/`openapi.json`/`DEVELOPMENT_ROADMAP.md` only after explicit approval of this proposal.
3. **Existing Fact / Conflict (`TDD §7.1` vs. Accepted `PH-04` `REM-01`):** `TDD v1.2 §7.1` still states legacy single-window projection wording, whereas approved `Plan 013 Revision 1` (`REM-01`/`REM-02`) enforces strict two-window (`>= 5` days in both windows) eligibility. **Boundary:** Per mandatory constraints, this proposal does **not** alter `PH-04` forecasting rules; any `TDD §7.1` prose sync remains governed separately under `P4-D09`.

---

## 4. Existing Scope vs. Proposed Scope

| Dimension | Existing PH-05 Baseline (**Existing Fact**) | Proposed PH-05 Scope (**Approved Direction / Proposal**) | Disposition | Rationale & Product Value |
|---|---|---|---|---|
| **Phase Positioning** | Learning, admin, and cross-platform integration (`ROADMAP §3`) | **Financial Capability & Decision Support** | **Revise** (**Approved Direction**) | Aligns `PH-05` directly with SAKUVA’s core promise (“Uangmu, Lebih Terarah.”) instead of bolting on a school-like LMS. |
| **Microlearning (`FR-18`)** | Generic catalog of short articles/lessons | Practical, action-oriented **Contextual Guidance** guides (2–3 min read, allowance scenarios, reflection prompts, zero exam tone) | **Revise** (**Proposal**) | Youth aged 17–20 gain value from actionable guides tied to real allowance friction, not textbook chapters. |
| **Interactive Quizzes (`FR-19`)** | 3–5 MCQ questions per lesson, scoring, attempts (`quiz_questions`, `quiz_attempts`, `submit_quiz_lesson`) | **Eliminated comprehensively** across product, API, UI, admin, analytics, and forward-only DB deprecation | **Remove** (**Approved Direction**) | Prevents school/exam fatigue, eliminates low-signal score vanity metrics, reduces surface area & maintenance cost. |
| **Contextual Mapping (`FR-20`)** | Mentioned in `PRD §7` (`rule_key` → module), but absent from DB schema and OpenAPI | First-class **`rule_key` & condition-to-guidance mapping** + **actionable deep-links** (`/budgets`, `/tracking`, `/transactions`, `/forecast`) | **Retain & Complete** (**Proposal**) | Connects Ritme Saku insights and Prediksi Saku data-quality states directly to practical next actions. |
| **Decision Support Guidance** | Not structured in `PH-05` (only `FUT-02` P1 simulation existed) | Contextual **Decision Checklists & Action Prompts** linked from Insights, Forecast quality states, and Guidance cards (no speculative ML or unapproved `FUT-02` simulator) | **Proposal (New Focus)** | Translates passive insights/forecasts into concrete budgeting or check-in actions within existing MVP data models. |
| **Admin Content CMS (`FR-21`)** | CRUD for modules, lessons, **and quiz questions** | CRUD & publish/archive for **guidance modules, guides, `rule_key` tags, and validated action links**; zero quiz management | **Revise** (**Proposal**) | Keeps content curation agile while cutting 3 unneeded quiz CRUD endpoints and UI forms. |
| **Admin Rule Governance (`FR-22`)** | View/patch `behavior_rules` (`GET/PATCH /admin/behavior-rules/{key}`) + `admin_audit_logs` | **Retain** validated `behavior_rules` parameter updates (with strict bounds + version bump) + immutable `admin_audit_logs` | **Retain** (**Proposal**) | Preserves explainability, safety bounds, and auditability of Ritme Saku rules. |
| **Admin Aggregate Analytics (`FR-23`)** | Aggregate overview + learning analytics (assumed quiz/lesson completion) | Privacy-safe **Aggregate Capability & Engagement Analytics** (guidance opens/completions, insight action rates, tracking/forecast quality distribution, feature adoption) with DB-enforced `n >= 5` suppression | **Revise** (**Proposal**) | Replaces meaningless quiz scores with operational indicators that measure real product utility without exposing personal data. |
| **`FUT-02` What-If Simulation & `FUT-01` Savings Goals** | `P1` backlog (`PRD FR-24`/`FR-25`, `ROADMAP §3`) | Remain **Future Enhancements (Post-PH-05)**; not silently pulled into `PH-05` MVP | **Defer** (**Proposal**) | Protects MVP schedule and avoids adding unapproved financial calculation formulas during `PH-05`. |
| **Safe-to-Spend (`FR-17`)** | Explicitly unavailable placeholder (`P11-D03`/`P4-D07`) | Remains **Out of Scope / Placeholder** in `PH-05` unless flexible-budget schema is separately authorized | **Defer** (**Proposal**) | Preserves approved `PH-02`/`PH-04` contract stability. |

---

## 5. Revised PH-05 Functional Architecture

- **Proposal:** Keep SAKUVA’s locked modular-monolith architecture unchanged (`Flutter + supabase_flutter` + `Next.js + @supabase/ssr` → `FastAPI /api/v1` → `Supabase PostgREST + PostgreSQL RLS`). Introduce zero microservices, zero background queues, zero new client state-management libraries, and zero backend `service_role` usage.
- **Proposal (Backend as Authoritative Source of Truth):**
  - Financial calculations (`financial_aggregator.py`, `behavior_engine.py`, `forecast_engine.py`) remain strictly in FastAPI.
  - Contextual guidance resolution (matching a caller’s active `behavior_insights.rule_key` and/or latest `forecast_runs.data_quality` / `trend_status` to published contextual guides) runs in a new FastAPI `guidance` / `education` service—clients never re-implement rule-matching logic.
  - Admin aggregate analytics execute via dedicated PostgreSQL `SECURITY DEFINER` RPC functions with fixed `search_path = pg_catalog, public`, explicit `public.is_trusted_admin()` (`app_metadata.role = 'admin'`) verification, and hard-coded `HAVING COUNT(DISTINCT user_id) >= 5` cohort suppression—invoked by FastAPI with the verified admin’s caller JWT.
- **Proposal (Integrated User Flow — Not an Isolated LMS):**
  - **From Ritme Saku (Insights):** Each active insight card (`BUDGET_EXCEEDED`, `HIGH_SPENDING_PACE`, `CATEGORY_SPENDING_SPIKE`) surfaces a concise contextual card (*“Pelajari & Tindak Lanjuti”*) linking directly to the mapped guidance guide and its recommended SAKUVA action (e.g., review `/budgets`).
  - **From Prediksi Saku (Forecast):** When `data_quality` is `INSUFFICIENT` or `LOW`, or projected budget variance is over budget, surfaces a contextual guidance link (e.g., *“Cara Menjaga Kelengkapan Tracking Harian”* → action link to `/tracking`, or *“Membaca Estimasi vs. Saldo Aktual”*).
  - **From Lightweight Guidance Hub (“Belajar dari Pola”):** Accessible from Dashboard CTA (Flutter `/app/guidance`, preserving all `5` bottom navigation tabs) and User Portal nav (Next.js `/guidance`) so users can browse published practical guides by topic (`Anggaran`, `Pengeluaran`, `Menabung Terencana`, `Kelengkapan Data`, `Membaca Prediksi`) and track read/applied status—with zero quiz prompts, grades, or coercive streaks. *(Under recommended `P5-D03` Option A, backend API paths retain `/api/v1/learning/*` + `/api/v1/learning/contextual` over existing `learning_modules`/`lessons`/`learning_progress` tables while user-facing client routes and labels use `/guidance` / `/app/guidance` and “Belajar dari Pola”.)*

```mermaid
flowchart LR
  subgraph Clients["Clients (No Business/Rule Duplication)"]
    FL["Flutter Android\n/app/insights, /app/forecast, /app/guidance"]
    WEB["Next.js User Portal\n/insights, /forecast, /guidance"]
    ADM["Next.js Admin\n/admin (CMS, Rules, Analytics, Audit)"]
  end

  subgraph API["FastAPI Modular Monolith (Caller JWT Verified)"]
    BE["Behavior & Forecast Services\n(Existing PH-03 / PH-04)"]
    GD["Contextual Guidance Service\n(F5-01: Rule/Condition -> Guide + Action Link)"]
    AD["Admin Governance & Aggregate Service\n(F5-02 / F5-03: CMS, Rule Validation, Audit, Aggregates)"]
  end

  subgraph DB["Supabase PostgreSQL + RLS"]
    FIN["User Financial Tables\n(Owner-only RLS; Zero Admin SELECT)"]
    CNT["Guidance Modules, Guides & Mappings\n(Published read; Admin write + Audit trigger)"]
    RUL["behavior_rules & admin_audit_logs\n(Admin validated write; Immutable audit)"]
    RPC["Aggregate RPCs (SECURITY DEFINER)\n(is_trusted_admin + n >= 5 suppression)"]
  end

  FL --> BE & GD
  WEB --> BE & GD
  ADM --> AD
  BE --> FIN & RUL
  GD --> CNT & FIN
  AD --> CNT & RUL & RPC
  RPC -. "Aggregate counts only (n >= 5)" .-> FIN & CNT
```

---

## 6. Revised F5-01 Scope — Contextual Financial Guidance & Decision Support

- **Approved Direction:** Eliminate all quizzes, quiz attempts, quiz scoring, and quiz-gated progression; reposition as contextual financial guidance and decision support for youth aged 17–20.
- **Proposal (In-Scope Capabilities):**
  1. **Practical Microlearning Guides (“Belajar dari Pola”):** Short, non-judgmental Indonesian guides (2–3 min read, structured plain text/markdown body, practical allowance scenario, 2–3 concrete *Langkah yang Bisa Dicoba* action tips) grouped into published modules covering core youth money topics—including budgeting, spending pace control, **saving habits & planning toward saving goals** (*“Menabung Terencana dari Uang Saku”*, `PRD §7` L254; while interactive `FUT-01` savings-goal contribution tracking remains a post-PH-05 future enhancement), daily tracking completeness, and interpreting actuals vs. forecasts.
  2. **Contextual Mapping to Financial States:** Server-driven recommendation endpoint (e.g., `GET /api/v1/guidance/contextual` or query parameter on guidance catalog) mapping active `behavior_insights.rule_key` (`BUDGET_EXCEEDED`, `HIGH_SPENDING_PACE`, `CATEGORY_SPENDING_SPIKE`) and non-judgmental tracking/forecast states (`INSUFFICIENT` / `LOW` data quality, over-budget projection) to relevant published guides.
  3. **Actionable Deep-Links (`action_target`):** Each guide may carry a validated internal SAKUVA action target from a strict allowlist (e.g., `BUDGETS`, `TRACKING`, `TRANSACTIONS`, `FORECAST`, `INSIGHTS`, or `NONE`) rendered as a clear CTA button on Android (`/app/budgets`, `/app/tracking`, `/app/transactions`, `/app/forecast`) and Web (`/budgets`, `/tracking`, `/transactions`, `/forecast`). External arbitrary URLs are disallowed in MVP to prevent phishing/open-redirect risks.
  4. **Lightweight Self-Paced Engagement Status (Non-Quiz):** Users can mark a guide as read/completed (`POST /api/v1/learning/lessons/{id}/complete` or revised equivalent) and inspect their own saved/completed guides (`GET /api/v1/learning/progress`) strictly for personal bookmarking/clarity—never gated by a quiz, score, badge, or streak penalty.
  5. **Contextual Entry Points in Existing Flows:** Concise contextual links inside Ritme Saku (`/insights` / `/app/insights`) and Prediksi Saku (`/forecast` / `/app/forecast`) plus a calm, browsable guidance view.
- **Proposal (Explicit Exclusions):**
  - Zero quizzes, practice questions, graded reflections, scores, certificates, leaderboards, or gamified streaks.
  - Zero GenAI/LLM advice generation or personalized investment/loan recommendations (`BRD §5.2`).
  - Zero client-side financial rule evaluation or duplicate calculation formulas.

---

## 7. Revised F5-02 Scope — Administrative Content & Governance

- **Approved Direction:** Remove all quiz creation, editing, publishing, and deletion workflows; retain contextual content administration, validated `behavior_rules` configuration, trusted `app_metadata.role = 'admin'` authorization, immutable audit logging, and strict isolation from personal user financial data.
- **Proposal (PH-05 MVP Administrative Capabilities):**
  1. **Contextual Guidance Module & Guide CMS:** List, create, update, publish/unpublish, and archive guidance modules and guides (`learning_modules`, `lessons`), including assigning validated `trigger_rule_key` / context tags and allowlisted `action_target` deep-links.
  2. **Validated `behavior_rules` Governance:** View all `behavior_rules` (including inactive rules via existing `behavior_rules_admin_all` RLS) and update only allowlisted parameters per `rule_key` (`BUDGET_EXCEEDED`: `threshold`; `HIGH_SPENDING_PACE`: `threshold_gap`, `minimum_elapsed_ratio`; `CATEGORY_SPENDING_SPIKE`: `increase_threshold`, `min_previous_daily_average`; plus `is_active`), with strict numeric bounds validation, automatic integer version increment (`+1` serialized safely against the existing `TEXT` `behavior_rules.version` column seeded in `M-05` `202611290001` so OpenAPI `BehaviorRule.version: integer` stays consistent), and hard locks preventing admins from altering structural engine invariants (`window_days = 7`, `min_confirmed_days = 5`) or injecting unknown keys/formulas.
  3. **Immutable Audit Trail Visibility:** Paginated, read-only admin view of `public.admin_audit_logs` (`GET /api/v1/admin/audit-logs`), automatically populated atomically by database trigger `write_admin_audit_from_trigger()` on every admin mutation to `learning_modules`, `lessons`, `behavior_rules`, and any new mapping table. Direct `INSERT`/`UPDATE`/`DELETE` on `admin_audit_logs` remains revoked and trigger-blocked.
  4. **Strict Financial-Data Separation:** Zero admin endpoints, SQL policies, or UI views may expose individual users’ `income_transactions`, `expense_transactions`, `daily_expense_summaries`, `financial_periods`, `budgets`, `behavior_insights`, `forecast_runs`, or personal notes.
- **Proposal (Future Admin Enhancements — Explicitly Outside PH-05 MVP):**
  - Rich WYSIWYG/media asset upload pipeline (Supabase Storage is not an MVP dependency per `TDD §1.2`).
  - Multi-step editorial approval workflows, scheduled publishing, content localization beyond Indonesian, or A/B content experimentation.
  - Creating brand-new custom `rule_key` engines dynamically via UI (new rules require versioned backend code + deterministic tests per root `AGENTS.md §6`).
  - Fine-grained sub-admin RBAC roles (`content_admin` vs. `system_admin` split); MVP uses the existing single trusted `app_metadata.role = 'admin'` role.

---

## 8. Revised F5-03 Scope — Aggregate Analytics & Cross-Platform Integration

- **Approved Direction:** Retain privacy-preserving aggregate analytics and cross-platform integration verification; eliminate quiz-dependent learning metrics; enforce `n >= 5` cohort suppression and zero admin access to individual financial data.
- **Proposal (Metric Disposition — Retain, Replace, Remove):**

| Metric Category | Baseline Assumption | Proposed PH-05 Disposition | Proposed Metric Definition (Aggregate Only, `n >= 5`) | Why |
|---|---|---|---|---|
| **Quiz Score / Pass Rate / Quiz Attempts** | Implied by `quiz_attempts` & `GET /admin/dashboard/learning` | **Remove** | None | Quiz elimination removes all quiz attempt/score tracking. |
| **Account & Active User Counts** | `PRD §8` overview (`jumlah akun`, `pengguna aktif`) | **Retain** | Total registered profiles (`profiles`), active users in last 7/30 days (distinct users with confirmed tracking, transaction, or guidance activity; suppressed if `< 5`). | Core operational health signal without PII. |
| **Contextual Guidance Engagement** | Replaced quiz-coupled learning progress | **Replace** | Total guidance completions (`learning_progress` where `completion_status = 'COMPLETED'`), distinct users completing `>= 1` guide, and top completed guides/topics (only for guides with `>= 5` distinct users). | Measures practical guidance utility without exam metrics. |
| **Insight & Rule Trigger Distribution** | `PRD §8` (`kategori insight yang paling sering muncul`) | **Retain & Refine** | Aggregate counts of `behavior_insights` grouped by `rule_key` and `status` (`ACTIVE`/`RESOLVED`/`DISMISSED`), emitted only when distinct user count per bucket is `>= 5`. | Helps admins evaluate whether `behavior_rules` thresholds are calibrated cleanly. |
| **Forecast & Tracking Data Quality Distribution** | `PRD §8` (`status kualitas data secara agregat`) | **Retain** | Aggregate counts of `forecast_runs` by `data_quality` (`HIGH`/`MEDIUM`/`LOW`/`INSUFFICIENT`) and confirmed vs. unconfirmed `daily_tracking_status` distribution across cohorts of `>= 5` distinct users. | Tracks data completeness health without claiming forecast accuracy (`PRD §10`). |
| **Financial-Planning Feature Adoption** | `PRD §8` (`penggunaan fitur`) | **Retain & Expand** | Distinct users (if `>= 5`) using Budgets, Daily Check-in/Summary, Ritme Saku (`behavior_insights`), Prediksi Saku (`forecast_runs`), and Contextual Guidance (`learning_progress`). | Directly measures Financial Capability & Decision Support adoption. |

- **Proposal (Privacy & Suppression Architecture):**
  - Every aggregate metric bucket MUST carry `cohort_size` (distinct `user_id` count) and be **suppressed** (omitted or returned with `value: null, suppressed: true`, per `P5-D05` decision) whenever `cohort_size < 5`, matching `contracts/openapi.json` `AdminAggregate.cohort_size.minimum = 5` and `ARCHITECTURE §6`.
  - No cross-tabulation (e.g., `age_group × rule_key × date`) that enables differencing or singling out an individual user.
- **Proposal (Cross-Platform Integration Verification):**
  - Automated + staging verification that Android (`Flutter`), Web User Portal (`Next.js`), and Admin (`Next.js`) operate against the same FastAPI + Supabase PostgreSQL source of truth: an admin publishing/updating a contextual guide or tuning a `behavior_rules` threshold reflects cleanly on both Android and Web, while User A/B isolation and Admin zero-transaction-access boundaries hold end-to-end.

---

## 9. Comprehensive Quiz Elimination Strategy

### 9.1 Definition of “Comprehensive Quiz Elimination”

- **Proposal:** At the product level, comprehensive quiz elimination means:
  1. **Zero user-facing quiz journeys:** No quiz UI, multiple-choice tests, scores, pass/fail indicators, or quiz-gated lesson completion on Android or Web—and **no rebranded equivalents** (e.g., “knowledge check”, “mini-test”, “self-quiz”).
  2. **Zero administrative quiz tooling:** No admin endpoints or screens to create, edit, publish, or delete quiz questions.
  3. **Zero quiz analytics or acceptance criteria:** No product KPI, admin dashboard chart, or MVP acceptance criterion depends on quiz attempts or scores.
  4. **Zero active quiz execution surfaces in API or database:** No live FastAPI quiz endpoints, no callable `submit_quiz_lesson` RPC for `authenticated`/`anon`, and clean forward-only database deprecation/removal without rewriting historical migrations.

### 9.2 Cross-System Quiz Artifact Classification Matrix

| Layer / Artifact (**Existing Fact**) | Exact Inspected Reference | Current Status | Proposed Treatment (**Proposal**) | Notes / Compatibility Impact |
|---|---|---|---|---|
| **BRD (`v1.1`)** | `docs/BRD.md` L103, L165, L198 (`BR-10`), L199 (`BR-11`) | Documented | **Remove from scope** (update via approved revision) | Replace “kuis dasar” / “mengelola materi, kuis” with contextual financial guidance & governance. |
| **PRD (`v1.2`)** | `docs/PRD.md` L208 (`FR-19`), L210 (`FR-21`), L249, L260, L300, L322, L338 | Documented | **Remove `FR-19`; Revise `FR-18`/`20`/`21`/`23`** | Mark `FR-19` as `REMOVED` (preserve ID numbering to avoid shifting `FR-20`–`FR-27`). |
| **TDD (`v1.2`)** | `docs/TDD.md` L119, L128, L150, L261–262, L318, L395, L403–404, L626, L635, L782 | Documented | **Remove quiz tables/endpoints/screens** | Update ERD notes, §4.2/§4.6, §5.1, §9.1/§9.2, §13; keep `learning_modules`, `lessons`, `learning_progress`. |
| **Roadmap & Agent Docs** | `docs/DEVELOPMENT_ROADMAP.md` L14, L97, L147–148; `docs/AGENTS.md` L79; `docs/copilot-instructions.md` L79 | Documented | **Revise** (only after formal proposal approval) | Historical `plans/003`–`013` and prior roadmap change-history rows remain **immutable history**. |
| **DB Table `public.quiz_questions`** | `supabase/migrations/202611190001` L214–222; `202611190002` L16, L143–146; `202611190003` L473–475; `202611190004` L1 | **Implemented** (local + remote `F1-03`) | **Deprecate → Remove via forward-only migration** (`P5-D01`) | Contains only synthetic seed data locally; verify remote row count (`0` expected) before any `DROP TABLE`. |
| **DB Table `public.quiz_attempts`** | `supabase/migrations/202611190001` L224–231; `202611190002` L17, L111–114 | **Implemented** (local + remote `F1-03`) | **Deprecate → Remove via forward-only migration** (`P5-D01`) | No production user rows exist yet (pre-pilot); verify remote row count before any `DROP TABLE`. |
| **DB View `public.quiz_questions_public`** | `supabase/migrations/202611190003` L393–402; `202611190004` L4 | **Implemented** (local + remote `F1-03`) | **Deprecate → Remove via forward-only migration** | Revoke `SELECT` from `anon, authenticated` first; drop view alongside `quiz_questions`. |
| **DB Function `public.submit_quiz_lesson(uuid, jsonb)`** | `supabase/migrations/202611190003` L299–391; `202611190004` L6, L8; `202611190005` L1–96 | **Implemented** (local + remote `F1-03`) | **Deprecate → Remove via forward-only migration** | Revoke `EXECUTE` from `authenticated` immediately in PH-05 migration; drop function safely. |
| **DB Trigger `quiz_questions_admin_audit`** | `supabase/migrations/202611190003` L473–475 | **Implemented** (local + remote `F1-03`) | **Remove with `quiz_questions`** | Preserve `admin_audit_logs` historical rows (do **not** delete past audit entries). |
| **DB Tables `learning_modules`, `lessons`, `learning_progress`** | `supabase/migrations/202611190001` L196–212, L233–240; `202611190002` L14–15, L18, L97–109, L116–119, L133–141 | **Implemented** (local + remote `F1-03`) | **Retain for valid non-quiz purpose** (extend via additive migration) | Repurpose cleanly for contextual guidance modules, guides, and non-quiz completion/bookmarking; add `rule_key` mapping & `action_target`. |
| **Seed Data (`supabase/seed.sql`)** | `supabase/seed.sql` L73–96 (module/lesson), L98–126 (`3` quiz questions) | **Implemented** (local only) | **Retain L73–96 (enrich); Remove L98–126** | Replace synthetic quiz questions with realistic Indonesian contextual guidance seed data. |
| **pgTAP Tests** | `supabase/tests/database_foundation_test.sql` L22, L23, L26, L28, L41–43 (`7` checks); `database_foundation_behavior_test.sql` L26–56 (`4` checks) | **Implemented** (local `99/99`) | **Replace / Update alongside DB migration** | Replace legacy quiz pgTAP assertions with assertions proving quiz surfaces are revoked/absent and new contextual guidance + `n >= 5` aggregate RPCs work safely. |
| **OpenAPI Contract (`contracts/openapi.json`)** | `4` quiz paths (`POST /learning/lessons/{id}/quiz/submit`, `POST /admin/learning/lessons/{id}/quiz/questions`, `PUT/DELETE /admin/learning/quiz/questions/{id}`); `LessonDetail.quiz_questions`; `7` quiz schemas + `2` envelopes | Documented (unimplemented) | **Remove from contract** (versioned contract sync under `P5-D02`) | Zero live callers exist, so removing unimplemented quiz routes/schemas before PH-05 implementation prevents dead API debt. |
| **Backend Error Mapping & Unit Test** | `backend/app/core/errors.py` L124, L126, L130; `backend/tests/unit/test_error_mapping.py` L38, L41, L46 | **Implemented** | **Deprecate → Remove after DB function removal** | Keep L125 (`"lesson unavailable"`) for guidance; remove 3 quiz-only strings once `submit_quiz_lesson` is removed. |
| **Backend Routers / Services / Schemas** | `backend/app/api/v1/`, `services/`, `schemas/` | **Not implemented** | **Never implement** | Build only guidance, rule governance, audit, and aggregate analytics endpoints. |
| **Flutter Android (`lib/`, `test/`)** | Zero quiz files (`0` hits) | **Not implemented** | **Never implement** | Build only contextual guidance UI and links from Dashboard / Ritme Saku / Prediksi Saku. |
| **Next.js User Portal & Admin (`frontend/`)** | Zero quiz files (`0` hits); `app/admin/page.tsx` placeholder | **Not implemented** | **Never implement** | Build only contextual guidance user pages and non-quiz Admin CMS / Rules / Analytics / Audit. |
| **Core Fixtures (`contracts/fixtures/f1-02-core.json`)** | `0` quiz references | Frozen (`F1-02`) | **Retain untouched** | No modification required. |
| **Remote DB Data State** | Remote Supabase `zustwhsvmpxkqkzwmhva` (migrations `0001`–`0006`) | **Investigate further** | **Investigate before remote migration** | Confirm `0` live rows in remote `quiz_questions` / `quiz_attempts` via authorized operator check prior to any remote drop. |

### 9.3 Safe Removal & Deprecation Sequence (For Future Authorized Execution)

- **Proposal (Zero Rewriting of `202611190001`–`0006`):** Because migrations `0001`–`0006` are already applied remotely (`F1-03`), **never edit historical migration files**. Execute elimination strictly through forward-only steps once approved:
  1. **Step 1 — Authoritative Docs & Contract Alignment:** Approve this proposal; update `BRD`, `PRD`, `TDD`, `contracts/openapi.json`, and `docs/DEVELOPMENT_ROADMAP.md` to remove quiz requirements, remove the `4` unimplemented quiz endpoints and `7` quiz schemas, and remove `quiz_questions` from `LessonDetail`.
  2. **Step 2 — Forward-Only Local DB Migration (`M-06`):**
     - **Option A (Recommended under `P5-D01`, pre-pilot):** Revoke all privileges on `quiz_questions_public` and `submit_quiz_lesson`, drop `quiz_questions_admin_audit`, `quiz_questions_public`, `submit_quiz_lesson`, `quiz_attempts`, and `quiz_questions` cleanly (preserving any historical `admin_audit_logs` rows), and add contextual guidance mapping columns/tables + `n >= 5` aggregate RPCs.
     - **Option B (Conservative two-step deprecation if historical data preservation is required):** In `M-06`, revoke all `anon`/`authenticated` grants on `quiz_questions_public`, `submit_quiz_lesson`, and `quiz_attempts`, drop `quiz_questions_admin_audit`, and freeze legacy tables read-only for postgres/operator export; defer `DROP TABLE` to a post-check `M-07` migration.
  3. **Step 3 — Seed, pgTAP & Backend Error-Map Cleanup:** Remove `supabase/seed.sql` L98–126 quiz rows, update `database_foundation_test.sql` & `database_foundation_behavior_test.sql`, and remove the 3 quiz-only strings in `backend/app/core/errors.py` & `test_error_mapping.py`.
  4. **Step 4 — Verification Gate for Technical Completion:** Verify via automated checks: (a) `0` quiz endpoints in `contracts/openapi.json` and live FastAPI router, (b) `0` quiz UI routes/widgets/components in `frontend/` and `lib/`, (c) `supabase db reset` + `supabase test db` + `supabase db lint --schema public` pass with `0` callable quiz RPCs/views for `anon`/`authenticated`, and (d) codebase scan confirms zero active quiz code paths.

---

## 10. PRD, TDD, Database, API, Android, Web, and Admin Impact Assessment

### 10.1 PRD (`docs/PRD.md`, v1.2, `2026-11-10`)
1. **Existing baseline evidence:** `FR-18` (Microlearning), `FR-19` (Quiz, 3–5 questions), `FR-20` (Contextual learning), `FR-21` (Admin content + quizzes), `FR-22` (Admin rules), `FR-23` (Admin analytics); `§7` Interactive quiz row; `§8` Content management (kuis); `§10` Learning completion & quiz note; `§10.1` acceptance criteria; `§11` MVP release scope.
2. **Proposed change:** Mark `FR-19` `REMOVED`; revise `FR-18` & `FR-20` into Contextual Financial Guidance & Decision Support (practical guides + `rule_key`/condition mapping + actionable SAKUVA links); remove quizzes from `FR-21`, `§7`, `§8`, `§10.1`, `§11`; refine `FR-23` & `§10` pilot metrics to contextual guidance engagement, insight actionability, and data completeness.
3. **Dependencies:** Project Owner approval of this proposal (`P5-D01`–`P5-D09`).
4. **Potential breaking changes:** None to live users; changes PRD acceptance baseline (`§10.1`) and `FR-19` status.
5. **Security & privacy considerations:** Reaffirms admin privacy (`§6`, `§10.2`), `n >= 5` aggregate-only analytics, and non-judgmental youth communication (`§12.3`).
6. **Recommended implementation sequence:** Revise `PRD` first (Wave 0) before creating the `PH-05` implementation plan.
7. **Items requiring further investigation:** Confirm whether `BRD v1.1` (`BR-10`/`BR-11`) should be revised in the same Wave 0 documentation update (`P5-D08`).

### 10.2 TDD (`docs/TDD.md`, v1.2, `2026-11-10`)
1. **Existing baseline evidence:** `§2.1`–`§2.2` (`education` module with quiz), `§4.2`/`§4.6` (`quiz_questions`, `quiz_attempts`), `§5.1` (`4` quiz endpoints), `§9.1`–`§9.2` (Learning screen & Admin quiz management), `§13` Week 5 breakdown.
2. **Proposed change:** Update `education` module to `guidance` (contextual guides, rule/condition mapping, action targets, read completion); document new `n >= 5` aggregate SQL RPCs (`SECURITY DEFINER`, fixed `search_path`, `is_trusted_admin()`); document quiz table/RPC deprecation/removal; update API table (§5.1) and client screen lists (§9.1–§9.2).
3. **Dependencies:** Approved `PRD` update and database/OpenAPI design decisions (`P5-D01`–`P5-D05`).
4. **Potential breaking changes:** Removes documented quiz API contract before any backend/client implementation exists.
5. **Security & privacy considerations:** Must explicitly specify `SECURITY DEFINER` RPC hardening (`set search_path = pg_catalog, public`, `is_trusted_admin()`, `revoke all from public/anon`, `HAVING COUNT(DISTINCT user_id) >= 5`) and allowlisted internal action targets.
6. **Recommended implementation sequence:** Wave 0 (alongside OpenAPI contract update), prior to `PH-05` Stage 1 implementation.
7. **Items requiring further investigation:** Exact `behavior_rules` editable parameter schema & validation bounds per `rule_key` (`P5-D06`).

### 10.3 Database (`supabase/migrations/`, `supabase/seed.sql`, `supabase/tests/`)
1. **Existing baseline evidence:** `10` migrations (`202611190001`–`202611290001`), `99` passing local pgTAP assertions. `public.learning_modules`, `public.lessons`, `public.learning_progress`, `public.behavior_rules`, and `public.admin_audit_logs` exist; `public.quiz_questions`, `public.quiz_attempts`, `public.quiz_questions_public`, and `public.submit_quiz_lesson` exist locally and remotely (`F1-03`). Zero rule-to-content mapping columns/tables and zero admin aggregate RPC functions exist yet.
2. **Proposed change:** Forward-only migration(s): (a) revoke/drop quiz objects per `P5-D01`; (b) add contextual metadata to `lessons` (or a normalized `guidance_rule_mappings` table + `action_target` check constraint + `estimated_read_minutes` + `is_archived` / `updated_at` as needed); (c) create `SECURITY DEFINER` admin aggregate RPCs (`admin_get_overview_aggregates`, `admin_get_capability_aggregates`) enforcing `is_trusted_admin()` and `cohort_size >= 5`; (d) update `seed.sql` and pgTAP suites.
3. **Dependencies:** Explicit operational authorization for new Supabase CLI migration(s) (`AGENTS.md §16`); local Docker Supabase (`127.0.0.1:55422`).
4. **Potential breaking changes:** Dropping `quiz_questions`/`quiz_attempts`/`submit_quiz_lesson` will require updating `11` existing pgTAP assertions (`database_foundation_test.sql` & `database_foundation_behavior_test.sql`) and verifying `0` active remote dependencies before any remote push.
5. **Security & privacy considerations:** Must preserve `admin_audit_logs` immutability, extend `write_admin_audit_from_trigger()` to any new admin-managed mapping table, never grant admin `SELECT` on user financial tables, and test aggregate RPCs as `admin`, regular `authenticated`, and `anon`.
6. **Recommended implementation sequence:** `PH-05` Stage 1A (local migration + pgTAP + `db lint` first, before FastAPI wiring; zero remote push without separate operator approval).
7. **Items requiring further investigation:** Remote Supabase row check on `quiz_questions`/`quiz_attempts` before remote deployment; whether `learning_progress` keeps its table name for backward compatibility (`P5-D03`).

### 10.4 Backend API (`contracts/openapi.json`, `backend/app/`)
1. **Existing baseline evidence:** `46/67` OpenAPI ops live (`PH-01`–`PH-04`). `21` unimplemented `PH-05` ops exist in `contracts/openapi.json` (`5` Learning + `16` Admin). `backend/app/core/errors.py` (L124–L130) maps `3` quiz error strings.
2. **Proposed change:**
   - **Remove** `4` unimplemented quiz endpoints and `7` quiz schemas (`+ 2` envelopes); remove `quiz_questions` from `LessonDetail`.
   - **Retain & Revise** user guidance endpoints (`GET /learning/modules`, `GET /learning/lessons/{id}`, `POST /learning/lessons/{id}/complete`, `GET /learning/progress`) + add `GET /learning/contextual` (or query filter on modules/lessons returning guides mapped to the caller’s active insights & forecast quality).
   - **Retain & Revise** admin endpoints (`GET /admin/dashboard/overview`, `GET /admin/dashboard/learning` [or `/admin/dashboard/capability`], `GET/POST/PUT/DELETE /admin/learning/modules`, `GET/POST/PUT/DELETE /admin/learning/lessons`, `GET /admin/behavior-rules` [list addition recommended alongside existing `GET/PATCH /admin/behavior-rules/{key}`], `GET /admin/audit-logs`).
   - Implement FastAPI routers, Pydantic v2 schemas, services, caller-JWT repositories, `SyntheticPostgRESTStore` extensions, and unit/integration tests; remove the 3 quiz error strings in `errors.py` once DB function is retired.
3. **Dependencies:** Approved OpenAPI contract sync (`P5-D02`) and Stage 1A local DB migration.
4. **Potential breaking changes:** OpenAPI total operation count changes from `67` (removing `4` quiz ops; potentially adding `1` contextual guidance op and `1` admin list-rules op → e.g. `65` total ops). `LessonDetail` drops required `quiz_questions`. All affected endpoints are currently **unimplemented** (`0` live callers).
5. **Security & privacy considerations:** All user endpoints require verified caller JWT + non-admin or standard RLS scope; all `/admin/*` endpoints require verified `app_metadata.role == "admin"` (rejecting `user_metadata` escalation with `403`); zero `SUPABASE_SECRET_KEY` / service-role usage; strict allowlist validation on `behavior_rules` parameters and `action_target`.
6. **Recommended implementation sequence:** `PH-05` Stage 1B (right after Stage 1A local DB + pgTAP pass).
7. **Items requiring further investigation:** Exact route path naming—retain `/learning/*` paths for continuity vs. introduce `/guidance/*` (`P5-D03`), and confirm `GET /admin/behavior-rules` list endpoint addition (`P5-D06`).

### 10.5 Android (`lib/`, `test/` — Flutter)
1. **Existing baseline evidence:** `5` bottom navigation tabs (`Dashboard`, `Transaksi`, `Anggaran`, `Tracking`, `Pengaturan`) in `lib/app/router.dart`; `/app/insights` and `/app/forecast` sit inside `ShellRoute` via Dashboard CTAs (`dashboard_page.dart`); `ChangeNotifier` controllers with monotonic race-safety tokens; locked `SakuvaTheme` (`0` hard-coded hex colors); `218/218` passing tests. Zero learning/quiz files exist.
2. **Proposed change:** Add `/app/guidance` (and guide detail view `/app/guidance/:lessonId`) inside the authenticated, consent-gated `ShellRoute` (preserving all `5` bottom tabs unchanged); add contextual guidance cards/links inside `InsightsPage` (mapped by `rule_key`) and `ForecastPage` (mapped by `data_quality`/variance) plus a concise Dashboard CTA (*“Belajar dari Pola”*); add `GuidanceController` (`ChangeNotifier` with monotonic tokens), strict immutable models, `SakuvaFinancialApi` guidance methods, and widget/router tests.
3. **Dependencies:** Stage 1B backend guidance endpoints; `PH-04` Stage 3 codebase preserved intact.
4. **Potential breaking changes:** None to existing `PH-01`–`PH-04` routes or tabs.
5. **Security & privacy considerations:** Inherits `authRedirect` and fail-closed `consentRedirect` on `/app/*`; never accepts or launches arbitrary external URLs from `action_target` (strict client-side allowlist mapping to internal GoRouter paths).
6. **Recommended implementation sequence:** `PH-05` Stage 3 (after backend Stage 1 and alongside/after Web Stage 2).
7. **Items requiring further investigation:** Confirm navigation entry placement—Dashboard CTA + in-context Insight/Forecast cards vs. bottom-nav change (Proposal strongly recommends keeping exact `5` bottom tabs unchanged, `P5-D07`).

### 10.6 Web User Portal (`frontend/app/(user)/`, `frontend/components/portal/`, `frontend/lib/portal/`)
1. **Existing baseline evidence:** `7` user-portal nav items in `AppShell` (`Dashboard`, `Transaksi`, `Anggaran`, `Tracking Harian`, `Insight`, `Prediksi`, `Pengaturan`), `force-dynamic` SSR pages, `import "server-only"` loaders, React 19 `useActionState` workspaces, `91/91` passing tests (Tier 1 + Tier 2 `jsdom`/`@testing-library/react`). Zero learning/quiz code exists.
2. **Proposed change:** Add `/guidance` (and `/guidance/[id]`) user-portal route, `guidance-loader.ts` (`import "server-only"`), Server Action for marking a guide completed (`executeCompleteGuidance`), `GuidanceWorkspace` client component with `useActionState`, user-only `AppShell` nav item (*“Panduan”* or *“Belajar”*), contextual guidance cards embedded in `/insights` and `/forecast`, and Tier 1 + Tier 2 DOM tests + `smoke.test.mjs` boundary assertions.
3. **Dependencies:** Stage 1B backend endpoints.
4. **Potential breaking changes:** None to existing `/`, `/transactions`, `/budgets`, `/tracking`, `/insights`, `/forecast`, or `/settings` routes (`page.tsx` L323 & `budgets/page.tsx` L255 remain untouched unless separately authorized).
5. **Security & privacy considerations:** Fail-closed `requireOnboardingComplete()` auth + consent gate, `cache: "no-store"`, caller JWT forwarding, strict server-only loader isolation, allowlisted internal action links only.
6. **Recommended implementation sequence:** `PH-05` Stage 2A (Web User Portal) or paired with Stage 2B (Web Admin).
7. **Items requiring further investigation:** Confirm whether contextual guidance links should appear directly on `/insights` and `/forecast` cards in MVP (`Proposal: Yes`, high product value).

### 10.7 Admin Portal (`frontend/app/admin/`)
1. **Existing baseline evidence:** `frontend/app/admin/layout.tsx` enforces `requireAdmin()` (`app_metadata.role === 'admin'`, `force-dynamic`, `<AppShell role="admin">`). `frontend/app/admin/page.tsx` is an 8-line placeholder (`SAKUVA Admin`). Zero admin API client methods, schemas, or views exist in `frontend/`.
2. **Proposed change:** Build modular Admin Portal under `frontend/app/admin/` (and `frontend/lib/admin/` with `import "server-only"`):
   - `/admin` — Aggregate Overview & Capability Analytics (displaying only `n >= 5` cohorts and explicit suppression notices when `cohort_size < 5`).
   - `/admin/guidance` — Contextual Guidance Module & Guide CMS (create/edit/publish/archive, `rule_key` mapping, allowlisted `action_target`; **zero quiz forms**).
   - `/admin/rules` — Validated `behavior_rules` configuration UI showing current version, bounds, active toggle, and explanation.
   - `/admin/audit` — Read-only paginated `admin_audit_logs` table.
   - Add dedicated admin navigation strictly inside `AppShell` when `role === "admin"`, plus Tier 1 + Tier 2 DOM & isolation tests (`smoke.test.mjs` verifying zero admin links to user financial routes and zero user links to `/admin`).
3. **Dependencies:** Stage 1A DB aggregate RPCs & Stage 1B Admin FastAPI endpoints; trusted admin test account with `app_metadata.role = 'admin'`.
4. **Potential breaking changes:** None (replaces existing placeholder `frontend/app/admin/page.tsx`).
5. **Security & privacy considerations:** Dual enforcement (Next.js `requireAdmin()` + FastAPI `app_metadata.role == "admin"` + PostgreSQL `is_trusted_admin()`); zero personal user financial data rendered or fetched; every write triggers immutable `admin_audit_logs`.
6. **Recommended implementation sequence:** `PH-05` Stage 2B (immediately after Stage 1B backend).
7. **Items requiring further investigation:** Confirm minimum admin navigation tabs and whether content preview mode is needed in MVP (`P5-D09`).

---

## 11. MVP Boundaries and Future Enhancements

| Conceptual Domain | **PH-05 MVP (In Scope)** | **Future Enhancement (Post-PH-05 / P1)** | **Out of Scope (Rejected / P2)** |
|---|---|---|---|
| **1. Contextual Education** | Short practical Indonesian guides (2–3 min read), `rule_key` & forecast-quality contextual mapping, self-paced read/complete toggle, curated initial catalog (`4–6` practical guides). | Personalized reading pathways, seasonal student finance packs, rich media/video assets (Supabase Storage), multi-language support. | **All quizzes (`FR-19`), scores, attempts, certificates, gamified streaks, leaderboards, school-like LMS exams.** |
| **2. Financial Insights** | Contextual guidance links attached to existing Ritme Saku rules (`BUDGET_EXCEEDED`, `HIGH_SPENDING_PACE`, `CATEGORY_SPENDING_SPIKE`); admin threshold tuning within safe bounds (`F5-02`). | New behavior rule types (e.g., weekend spike, recurring subscription drift) with new versioned engine code + tests. | Unexplained black-box ML/GenAI behavior scoring or judgmental “boros” nudges. |
| **3. Decision Support** | Actionable deep-links from Insights, Forecast quality states, and Guidance cards directly into SAKUVA tools (Budgets, Daily Check-in, Quick Add, Forecast) + static structured reflection/action checklists inside guides. | **`FUT-01` Savings goals & contributions (`PRD FR-24`)**; **`FUT-02` What-if purchase simulation (`PRD FR-25`)**; **Safe-to-Spend (`FR-17`)** once flexible-budget schema is separately approved. | Automated financial advice / GenAI chatbot advisor, investment/loan/credit product recommendations, bank/e-wallet integration (`FUT-04`), OCR/voice (`FUT-03`). |
| **4. Administration & Governance** | Non-quiz Guidance CMS (modules, guides, `rule_key` tags, allowlisted `action_target`), validated `behavior_rules` parameter updates, read-only immutable `admin_audit_logs`, and `n >= 5` aggregate analytics dashboard. | Multi-role admin RBAC (`content_admin` vs. `system_admin`), editorial review/scheduled publishing, CSV export of suppressed aggregates. | Admin quiz management, admin access to individual user transactions/balances/descriptions, direct SQL/dashboard schema edits, `service_role` runtime queries. |

### Explicit Evaluation of `FUT-02` (*What-If Purchase Simulation*)

- **Existing Fact:** `PRD v1.2 FR-25` & `§12.1` (*“Cek Sebelum Beli”*), `BRD v1.1 §5.2` & `BR-12`, `TDD v1.2 §15`, and `docs/DEVELOPMENT_ROADMAP.md` (`FUT-02`) classify *What-if purchase simulation* as **`P1` / post-core-stability**, requiring a clear model of mandatory expenses, allocated budgets, and hypothetical transaction impact (`TDD §15`).
- **Proposal:** **Keep `FUT-02` explicitly OUTSIDE the `PH-05` MVP** (classify as **Future Enhancement — Post-PH-05 / P1**).
  - **Rationale:** (1) Pulling `FUT-02` into `PH-05` would introduce new backend simulation contracts, new mathematical edge-case governance (e.g., how hypothetical purchases interact with `REM-01` two-window suppression, `REM-02` zero-baselines, and missing flexible budgets), and cross-platform UI scope while `PH-05` already delivers three substantial workstreams (`F5-01`, `F5-02`, `F5-03`) plus quiz elimination. (2) `PH-05` can provide immediate decision-support value *now* through contextual guidance and actionable links to existing Budgets and Prediksi Saku without altering `PH-04` forecast math. (3) Once `PH-05` is complete and `PH-04` validation obligations close, `FUT-02` can be scoped cleanly in a dedicated post-MVP plan that reuses `PH-04`’s verified forecast engine.

---

## 12. Dependencies and Implementation Sequence

### 12.1 Key Dependencies
1. **PH-04 Validation Priority (Operational Prerequisite):** `PH-04` is `COMPLETE WITH LIMITATIONS` (`2026-12-01`). Remaining validation obligations—Stage 2 manual/live-stack browser verification (`OUTSTANDING`) and Stage 3 physical-device UAT (`NOT EXECUTED`)—remain the immediate validation priority and must be tracked separately without restarting `PH-04` implementation.
2. **PH-03 Behavior Rules & Insights (`F3-02` — Satisfied Baseline):** `F5-01` contextual mapping depends on stable `behavior_rules.rule_key` (`BUDGET_EXCEEDED`, `HIGH_SPENDING_PACE`, `CATEGORY_SPENDING_SPIKE`) and `behavior_insights` persisted in `M-05`.
3. **PH-04 Forecast Quality & Trend States (`F4-01`/`F4-02` — Satisfied Automated Baseline):** `F5-01` contextual guidance for forecast states and `F5-03` aggregate data-quality analytics depend on `public.forecast_runs.data_quality` (`HIGH`/`MEDIUM`/`LOW`/`INSUFFICIENT`) without modifying any `PH-04` calculation formula.
4. **Wave 0 Governance & Contract Approvals:** Formal approval of this proposal + decisions `P5-D01`–`P5-D09`, followed by synchronized updates to `BRD`/`PRD`/`TDD`/`contracts/openapi.json`/`DEVELOPMENT_ROADMAP.md` and a dedicated `PH-05` Implementation Plan (`Plan 014`) per `AGENTS.md §16`.
5. **Local Supabase & Trusted Admin Claims:** Local Docker Supabase (`127.0.0.1:55422`) for forward-only migrations and pgTAP testing; synthetic admin JWT (`app_metadata.role = 'admin'`) already supported in `supabase/seed.sql` (`10000000-0000-4000-8000-000000000003`) and `SyntheticPostgRESTStore`.
6. **Under-18 Consent Governance (`P11-D08`):** Any real-user pilot involving ages 17–18 still requires institutional/legal validation of consent policy prior to production pilot (`PH-06`).

### 12.2 Recommended Phased Implementation Sequence (Post-Approval)

1. **Pre-PH-05 Gate:** Complete or explicitly schedule `PH-04` validation follow-up (Stage 2 browser verification + Stage 3 physical-device UAT) per Project Owner priority.
2. **Wave 0 (Docs & Contract Sync — Separate Approval):** Update `PRD`, `TDD` (and `BRD` if approved), `contracts/openapi.json`, and `DEVELOPMENT_ROADMAP.md`, and author bounded `Plan 014` for `PH-05`.
3. **Stage 1A (Database & Local pgTAP):** Forward-only migration(s) for quiz deprecation/removal, contextual guidance mapping schema, and `n >= 5` aggregate RPCs; update `seed.sql` and pgTAP tests (`supabase db reset`, `supabase test db`, `supabase db lint`).
4. **Stage 1B (Backend FastAPI — `F5-01`/`F5-02`/`F5-03` APIs):** Implement guidance, admin CMS, validated rule tuning, immutable audit read, and aggregate analytics endpoints + unit/integration/security/isolation tests + OpenAPI parity + `SERVICE_ROLE_REFS=0` + local Uvicorn `401`/`403` probe.
5. **Stage 2 (Next.js Web User Portal + Admin Portal):** Implement `/guidance`, contextual links in `/insights` & `/forecast`, and `/admin` (`Overview/Analytics`, `Guidance CMS`, `Rules`, `Audit`) + Tier 1 & Tier 2 `jsdom`/`useActionState` tests + `typecheck` + `lint` + `next build --webpack`.
6. **Stage 3 (Flutter Android):** Implement `/app/guidance`, contextual links in `InsightsPage`, `ForecastPage`, and `DashboardPage` (preserving `5` bottom tabs) + `dart format` + `flutter analyze` + `flutter test`.
7. **Stage 4 (Cross-Platform Integration, Security & Privacy Audit, Closeout):** End-to-end Android/Web/Admin consistency tests, `n < 5` suppression proof, admin zero-transaction-access proof, and PH-05 closeout review.

---

## 13. Functional and Technical Acceptance Criteria

### 13.1 Revised `F5-01` — Contextual Financial Guidance & Decision Support
- **Objective:** Deliver contextual, non-judgmental financial guidance and actionable tool links mapped to a user’s actual insights and data-quality states, with zero quiz features.
- **In-Scope Capabilities:** Published guidance modules/guides, server-side contextual matching (`rule_key`, forecast `data_quality`/variance), allowlisted internal `action_target` deep-links, self-paced read/complete status, and contextual entry points on Android and Web.
- **Explicit Exclusions:** Quizzes, scores, attempts, badges/streaks, GenAI advice, arbitrary external links, `FUT-01`/`FUT-02`, Safe-to-Spend math.
- **Dependencies:** `F3-02` `behavior_rules`/`behavior_insights`, `F4-01` `forecast_runs`, Stage 1A DB migration, Stage 1B backend APIs.
- **Deliverables:** Guidance schema/API endpoints, Next.js `/guidance` + `/insights`/`/forecast` contextual links, Flutter `/app/guidance` + `InsightsPage`/`ForecastPage`/`DashboardPage` links, automated tests.
- **Functional Acceptance Criteria:**
  - `AC-F501-F1`: A user with an active `BUDGET_EXCEEDED`, `HIGH_SPENDING_PACE`, or `CATEGORY_SPENDING_SPIKE` insight receives the exact published guide(s) mapped to that `rule_key` on both Android and Web.
  - `AC-F501-F2`: A user with `INSUFFICIENT` or `LOW` forecast quality receives contextual guidance linked to `/tracking` (Web) / `/app/tracking` (Android) without altering `PH-04` forecast suppression rules.
  - `AC-F501-F3`: Tapping a guide’s `action_target` navigates directly to the allowlisted SAKUVA route (`/budgets`, `/tracking`, `/transactions`, `/forecast`, `/insights`).
  - `AC-F501-F4`: Users can mark a guide completed (`POST /api/v1/learning/lessons/{id}/complete` under `P5-D03` Option A) and view their completed guides (`GET /api/v1/learning/progress`) on `/guidance` (Web) and `/app/guidance` (Android) with zero quiz prompt or score requirement; unpublished/archived modules never appear to non-admin users.
- **Technical Acceptance Criteria:**
  - `AC-F501-T1`: Contextual matching executes exclusively in FastAPI; clients contain zero duplicated rule-matching logic.
  - `AC-F501-T2`: `LessonDetail` / guide responses contain zero `quiz_questions` fields; `POST /learning/lessons/{id}/quiz/submit` does not exist in OpenAPI or FastAPI (`404`).
  - `AC-F501-T3`: All Flutter (`dart format`, `flutter analyze`, `flutter test`), Next.js (`test` Tier 1 + Tier 2 DOM, `typecheck`, `lint`, `next build --webpack`), and backend (`pytest`) checks pass with `0` failures.
- **Security & Privacy Acceptance Criteria:**
  - `AC-F501-S1`: User A cannot read or mutate User B’s `learning_progress` via FastAPI or PostgREST RLS (`404`/empty).
  - `AC-F501-S2`: Unauthenticated requests return `401 UNAUTHORIZED`; unconsented users remain fail-closed blocked by existing consent gates.
  - `AC-F501-S3`: Any non-allowlisted `action_target` is rejected (`422 VALIDATION_ERROR`) by backend validation and DB `CHECK` constraint.
- **Cross-Platform Verification:** Automated contract tests + cross-platform parity verification proving identical published guides, mappings, and completion state across Android and Web for the same authenticated user.

### 13.2 Revised `F5-02` — Administrative Content & Governance
- **Objective:** Enable trusted administrators to manage contextual guidance content, tune allowed `behavior_rules` parameters safely, and review immutable audit logs without any quiz tooling or access to personal financial data.
- **In-Scope Capabilities:** Admin CRUD/publish/archive for guidance modules/guides and `rule_key` mappings, validated `behavior_rules` read/update with version increment, read-only paginated `admin_audit_logs`, Next.js `/admin` governance UI.
- **Explicit Exclusions:** Quiz authoring/editing/deletion, custom dynamic rule creation, Supabase Storage media uploads, multi-role sub-admin RBAC, admin access to individual user financial data.
- **Dependencies:** Trusted `app_metadata.role = 'admin'` JWT claims, `admin_audit_logs` immutability triggers (`202611190003`), Stage 1A DB migration.
- **Deliverables:** Admin CMS/Rule/Audit FastAPI endpoints, Next.js `/admin/guidance`, `/admin/rules`, `/admin/audit`, automated unit/integration/DOM/RLS tests.
- **Functional Acceptance Criteria:**
  - `AC-F502-F1`: An admin can create, edit, publish, unpublish, and archive a guidance module/guide with `rule_key` mapping and allowlisted `action_target`; publishing makes it visible to standard users immediately on refresh.
  - `AC-F502-F2`: An admin can update allowed `behavior_rules` parameters within documented bounds (`threshold > 0`, `0 < threshold_gap < 1`, `0 <= minimum_elapsed_ratio < 1`, `increase_threshold > 0`, integer `min_previous_daily_average >= 0`) and toggle `is_active`; valid parameter updates increment `version` by `+1` (handled safely across PostgreSQL `TEXT` storage and OpenAPI `integer` serialization) while keeping structural `CATEGORY_SPENDING_SPIKE` parameters (`window_days = 7`, `min_confirmed_days = 5`) immutable.
  - `AC-F502-F3`: Invalid/out-of-bounds rule parameters or unknown keys are rejected with `422 VALIDATION_ERROR` and zero DB mutations.
  - `AC-F502-F4`: Every admin insert/update/delete on modules, guides, mappings, or `behavior_rules` atomically creates an immutable row in `admin_audit_logs` visible on `/admin/audit`.
- **Technical Acceptance Criteria:**
  - `AC-F502-T1`: Zero admin quiz endpoints (`POST/PUT/DELETE .../quiz/questions`) exist in OpenAPI, FastAPI, or Next.js `/admin`.
  - `AC-F502-T2`: All Next.js admin data access lives behind `import "server-only"` loaders using `cache: "no-store"` and verified caller JWT.
- **Security & Privacy Acceptance Criteria:**
  - `AC-F502-S1`: Regular users and users with spoofed `user_metadata.role = 'admin'` receive `403 FORBIDDEN` on all `/api/v1/admin/*` endpoints and cannot render `/admin` routes (`requireAdmin()`).
  - `AC-F502-S2`: Direct `INSERT`/`UPDATE`/`DELETE` on `admin_audit_logs` fails closed with PostgreSQL `42501` / trigger error.
  - `AC-F502-S3`: Trusted admin queries against `income_transactions`, `expense_transactions`, `daily_expense_summaries`, `budgets`, `behavior_insights`, and `forecast_runs` return `0` rows (pgTAP + integration proof).
- **Cross-Platform Verification:** Admin publication/rule update via Next.js `/admin` verified reflected in FastAPI responses consumed by both Next.js User Portal and Flutter Android.

### 13.3 Revised `F5-03` — Aggregate Analytics & Cross-Platform Integration
- **Objective:** Provide privacy-preserving aggregate product/capability analytics (`n >= 5`) for admins and verify end-to-end consistency across Android, Web, Admin, FastAPI, and Supabase PostgreSQL.
- **In-Scope Capabilities:** Aggregate overview & capability analytics RPCs + FastAPI endpoints + Next.js `/admin` analytics view (`n >= 5` suppression), cross-platform integration and isolation test suite.
- **Explicit Exclusions:** Quiz score/attempt analytics, individual user drill-downs, small-cohort (`n < 5`) disaggregation, real-time streaming BI.
- **Dependencies:** `F5-01`, `F5-02`, `PH-02`/`PH-03`/`PH-04` tables, Stage 1A `SECURITY DEFINER` aggregate RPCs.
- **Deliverables:** PostgreSQL aggregate RPCs + pgTAP tests, FastAPI `/admin/dashboard/*` endpoints, Next.js `/admin` aggregate dashboard, cross-platform integration test suite.
- **Functional Acceptance Criteria:**
  - `AC-F503-F1`: Admin overview and capability analytics display aggregate counts for users, guidance completions, insight rule/status distribution, tracking/forecast data quality, and feature adoption—with zero quiz metrics.
  - `AC-F503-F2`: Any metric bucket whose distinct user count is `1..4` (`< 5`) is explicitly suppressed at the database layer (never emitted with exact count `1..4`) and clearly labelled as suppressed in the UI.
  - `AC-F503-F3`: A synthetic cohort of `>= 5` distinct users produces exact verified aggregate counts matching deterministic database fixtures.
- **Technical Acceptance Criteria:**
  - `AC-F503-T1`: Aggregate RPC functions use `SECURITY DEFINER`, `SET search_path = pg_catalog, public`, explicit `public.is_trusted_admin()` check, and `REVOKE ALL FROM PUBLIC, anon`.
  - `AC-F503-T2`: `SERVICE_ROLE_REFS=0` across `backend/app/`, `frontend/`, and `lib/`.
- **Security & Privacy Acceptance Criteria:**
  - `AC-F503-S1`: pgTAP and FastAPI tests verify `anon` and non-admin `authenticated` callers are rejected (`42501` / `403`) on every aggregate RPC and endpoint.
  - `AC-F503-S2`: Response payloads contain zero `user_id`, email, display name, transaction note, or individual balance fields.
- **Cross-Platform Verification:** End-to-end integration test suite verifying (1) admin content/rule change propagates to Web + Android, (2) user transaction/insight/forecast/guidance completion on one client reads identically on the other, and (3) admin analytics reflects aggregate changes only when `cohort_size >= 5`.

---

## 14. Security, Privacy, and Data Governance

- **Existing Fact & Mandatory Invariants Preserved Across PH-05:**
  1. **Authentication & Caller-JWT Forwarding:** Supabase Auth remains the sole identity provider (`supabase_flutter` / `@supabase/ssr`). FastAPI verifies JWT signature + claims (`iss`, `aud`, `exp`, `sub`, `role`) via JWKS and forwards caller JWT per request to PostgREST (`apikey: SUPABASE_PUBLISHABLE_KEY`). Zero `SUPABASE_SECRET_KEY` / service-role usage in runtime backend or clients.
  2. **Trusted Admin Role Only:** Admin access checks `app_metadata.role = 'admin'` in Next.js (`requireAdmin()`), FastAPI (`Depends`), and PostgreSQL (`public.is_trusted_admin()`). `user_metadata` is never trusted.
  3. **Zero Admin Access to Personal Financial Data:** No RLS `SELECT` policy for admins on `income_transactions`, `expense_transactions`, `daily_expense_summaries`, `daily_tracking_status`, `financial_periods`, `budgets`, `transaction_templates`, `behavior_insights`, or `forecast_runs`.
  4. **Mandatory `n >= 5` Cohort Suppression:** Enforced inside SQL aggregate RPCs before data reaches FastAPI or Next.js—preventing accidental suppression bypass in application code and avoiding multi-dimensional differencing queries.
  5. **Immutable Audit Trail:** Every admin mutation to guidance modules, guides, rule mappings, or `behavior_rules` fires `write_admin_audit_from_trigger()` into `admin_audit_logs`, which remains append-only via `prevent_admin_audit_mutation` and revoked privileges.
  6. **Financial & Youth Privacy Invariants:** Rupiah values remain integer `BIGINT`; dates follow `Asia/Jakarta`; actual vs. estimate separation and non-`Rp0` `UNKNOWN`/`INCOMPLETE` rules remain untouched; under-18 consent gate (`P11-D08`) continues protecting `/guidance` and `/app/guidance`; zero secrets or `.env.local` access; synthetic data only in development/tests/demos.

---

## 15. Proposed Timeline and Milestones

> **Planning Disclaimer (Proposal — Not an Approved Commitment):** Durations below are engineering estimates assuming sequential gated execution by a small team/agent workflow after formal approval of this proposal and `Plan 014`. They do **not** alter `PH-04`’s priority or restart `PH-04` implementation.

| Milestone / Stage | Estimated Effort | Prerequisites / Critical Path | Primary Deliverables |
|---|---|---|---|
| **Gate 0 — PH-04 Validation Follow-Up** *(Priority Retained)* | 1–2 days | Existing accepted `PH-04` (`COMPLETE WITH LIMITATIONS`) | Close or formally disposition PH-04 Stage 2 manual/live-stack browser verification (`OUTSTANDING`) and Stage 3 physical-device UAT (`NOT EXECUTED`). |
| **Wave 0 — Docs, Contract & Plan 014** | 1–2 days | Project Owner approval of `PROP-PH05-01` & `P5-D01`–`P5-D09` | Synchronized `PRD`, `TDD` (+ `BRD`), `contracts/openapi.json`, `DEVELOPMENT_ROADMAP.md`, and bounded `Plan 014`. |
| **Stage 1A — Database & Local pgTAP** | 1–2 days | Wave 0 + separate migration operational authorization | Forward-only migration(s) (`M-06`: quiz deprecation/removal, contextual mapping, `n >= 5` aggregate RPCs), updated `seed.sql`, passing local `supabase db reset`/`test db`/`db lint`. |
| **Stage 1B — Backend FastAPI (`F5-01`/`F5-02`/`F5-03`)** | 3–4 days | Stage 1A | Guidance, Admin CMS, Rule Governance, Audit, and Aggregate Analytics APIs + `pytest` + OpenAPI parity + `401`/`403` Uvicorn probe. |
| **Stage 2 — Next.js User Portal & Admin Portal** | 3–5 days | Stage 1B | `/guidance`, contextual Insight/Forecast links, `/admin` (Analytics, CMS, Rules, Audit), Tier 1 & Tier 2 DOM tests, `typecheck`, `lint`, `next build --webpack`. |
| **Stage 3 — Flutter Android (`F5-01` / Integration)** | 2–3 days | Stage 1B (parallelizable with Stage 2) | `/app/guidance`, contextual cards in `InsightsPage`/`ForecastPage`/`DashboardPage` (`5` tabs preserved), `dart format`, `flutter analyze`, `flutter test`. |
| **Stage 4 — Integration, Security/Privacy QA & Acceptance** | 2 days | Stages 1–3 | Cross-platform consistency tests, `n < 5` suppression proof, admin isolation audit, quiz-elimination verification, and PH-05 closeout review. |

- **Estimated Total PH-05 Duration (Waves 0–4, excluding Gate 0):** ~**12–18 working days** (or ~2–3 weeks with Stage 2 & Stage 3 parallelized).

---

## 16. Risk Register and Mitigation

| ID | Risk | Prob. | Impact | Mitigation | Accountable Workstream / Role |
|---|---|---|---|---|---|
| **R-01** | **Scope expansion into `FUT-01`/`FUT-02`, Safe-to-Spend, or media CMS** | High | High | Lock MVP boundary in §11; reject any new financial simulator or Storage dependency unless separately planned and approved. | Project Owner + Product Analyst |
| **R-02** | **Legacy quiz dependencies breaking local/remote DB or pgTAP tests** (`202611190001`–`0006` already deployed remotely) | Medium | High | Never edit historical migrations; use forward-only CLI migration (`M-06`); check remote row counts before any remote push; update all `11` pgTAP quiz assertions atomically. | Database / Backend Workstream |
| **R-03** | **API breaking changes in `contracts/openapi.json`** (`LessonDetail.quiz_questions`, operation count `67` → revised) | Low | Medium | Affected endpoints are currently unimplemented (`0` live callers); execute single synchronized OpenAPI + parity-test update in Wave 0 (`P5-D02`). | Backend Architect |
| **R-04** | **Cross-platform inconsistency** (Android vs. Web guidance links, rule labels, or completion state diverging) | Medium | Medium | Keep all rule-to-guidance matching and allowlisted `action_target` enums authoritative in FastAPI; verify via shared contract fixtures and Stage 4 cross-platform tests. | Flutter + Next.js Workstreams |
| **R-05** | **Privacy or admin-access violation** (small-cohort re-identification `n < 5` or accidental admin `SELECT` on transactions) | Medium | Critical | Enforce `HAVING COUNT(DISTINCT user_id) >= 5` and `is_trusted_admin()` inside `SECURITY DEFINER` SQL RPCs; prohibit admin policies on financial tables; require pgTAP + FastAPI `403`/suppression tests. | Backend / Database Security |
| **R-06** | **Quiz re-introduction under another name** (e.g., “cek pemahaman” / “self-check”) | Medium | Medium | Enforce explicit ban in PRD/acceptance criteria and code review checklist; restrict interactive controls in guides to read completion and SAKUVA tool deep-links. | Product Analyst + QA |
| **R-07** | **Inadequate acceptance coverage** (automated tests passing while live browser/device flows remain unverified, repeating PH-04 reservations) | Medium | High | Mandate Tier 1 + Tier 2 DOM tests on Web, widget/router tests on Flutter, pgTAP on DB, and schedule explicit live-stack verification before declaring limitation-free closeout. | QA / Integration Workstream |
| **R-08** | **Timeline & resource contention with PH-04 validation follow-up** | Medium | Medium | Treat PH-04 Stage 2 browser verification and Stage 3 device UAT as short, focused Gate 0 validation checks without reopening PH-04 code; sequence PH-05 cleanly behind Gate 0. | Project Owner / Delivery Lead |

---

## 17. Open Questions and Decisions Requiring Project Owner Approval

Each item below is an **Open Question** requiring explicit Project Owner confirmation before Wave 0 doc/contract updates or `Plan 014` authoring:

| Decision ID | Topic | Options | Proposal Recommendation |
|---|---|---|---|
| **`P5-D01`** | **Database removal strategy for existing remote-deployed quiz objects** (`quiz_questions`, `quiz_attempts`, `quiz_questions_public`, `submit_quiz_lesson`) | **Option A:** Single forward-only `M-06` migration revoking privileges and dropping quiz tables/view/function (after verifying `0` production rows on remote before push; preserving `admin_audit_logs` history).<br>**Option B:** Two-step deprecation (`M-06` revokes all `anon`/`authenticated` access & freezes tables; `M-07` drops later). | **Option A** (pre-pilot synthetic data only; cleanly eliminates dead schema objects while preserving `admin_audit_logs` history). |
| **`P5-D02`** | **OpenAPI contract (`contracts/openapi.json`) update scope** | **Option A:** Remove the `4` unimplemented quiz ops and `7` quiz schemas, remove `LessonDetail.quiz_questions`, add `GET /learning/contextual` and `GET /admin/behavior-rules` (list), updating parity baseline from `67` to `65` ops.<br>**Option B:** Keep `67` op count by leaving deprecated `410 Gone` stubs. | **Option A** (zero live callers exist; avoids dead quiz stubs and aligns contract cleanly with comprehensive quiz elimination). |
| **`P5-D03`** | **URL path & table naming continuity (`/learning/*` vs. `/guidance/*`; `learning_modules`/`lessons`/`learning_progress`)** | **Option A:** Retain existing PostgreSQL table names (`learning_modules`, `lessons`, `learning_progress`) and `/api/v1/learning/*` API prefix (adding `/learning/contextual`), while using user-facing label **“Belajar dari Pola” / “Panduan”** in Android & Web UI.<br>**Option B:** Rename DB tables and API paths to `/guidance/*` & `guidance_*`. | **Option A** (minimizes migration churn and preserves existing RLS/audit triggers on `learning_modules` & `lessons` while delivering full product repositioning in UI/copy). |
| **`P5-D04`** | **Contextual mapping schema design (`rule_key` & forecast state → guide)** | **Option A:** Add a normalized `public.guidance_context_mappings(id, lesson_id, context_type, context_key)` table (supporting `BEHAVIOR_RULE` keys like `BUDGET_EXCEEDED` and `FORECAST_QUALITY` keys like `INSUFFICIENT`/`LOW`, audited via `write_admin_audit_from_trigger()`) + `action_target` column with `CHECK` constraint on `public.lessons`.<br>**Option B:** Single nullable `rule_key` column on `lessons` (limits each guide to one trigger). | **Option A** (cleanly supports both Ritme Saku `rule_key` and Prediksi Saku `data_quality` contexts without overloading a single column). |
| **`P5-D05`** | **API representation of `n < 5` suppressed aggregate buckets** | **Option A:** Omit buckets with `cohort_size < 5` from array results and return a top-level `suppressed_bucket_count` metadata field (strictly matching existing `AdminAggregate.cohort_size.minimum: 5`).<br>**Option B:** Return suppressed bucket rows with `value: null, cohort_size: null, suppressed: true`. | **Option B** for fixed named KPI cards (so admins see *“Tersupresi (kohort < 5 pengguna)”* explicitly) and **Option A** for dynamic top-N breakdowns, updating `AdminAggregate` schema explicitly. |
| **`P5-D06`** | **Editable `behavior_rules` bounds & `GET /admin/behavior-rules` list endpoint** | Confirm allowlisted numeric bounds for `BUDGET_EXCEEDED`, `HIGH_SPENDING_PACE`, and `CATEGORY_SPENDING_SPIKE`, plus adding `GET /admin/behavior-rules` (currently OpenAPI only has `GET/PATCH /admin/behavior-rules/{key}`). | Approve allowlisted bounds + `GET /admin/behavior-rules` list endpoint so `/admin/rules` loads cleanly in one call. |
| **`P5-D07`** | **Flutter Android navigation entry point for Contextual Guidance** | **Option A:** Preserve all `5` bottom navigation tabs (`Dashboard`, `Transaksi`, `Anggaran`, `Tracking`, `Pengaturan`) and expose `/app/guidance` via Dashboard CTA + contextual cards in `InsightsPage` & `ForecastPage`.<br>**Option B:** Replace or add a 6th bottom navigation tab. | **Option A** (consistent with `P4-D08` and Material 3 5-tab ceiling). |
| **`P5-D08`** | **Wave 0 documentation update scope** | **Option A:** Synchronize `BRD v1.1` → `v1.2`, `PRD v1.2` → `v1.3`, `TDD v1.2` → `v1.3`, `contracts/openapi.json`, and `docs/DEVELOPMENT_ROADMAP.md` together after proposal approval.<br>**Option B:** Synchronize `PRD`, `TDD`, `openapi.json`, and `DEVELOPMENT_ROADMAP.md` first; defer `BRD` revision. | **Option A** (eliminates lingering `BR-10`/`BR-11` quiz references across all authoritative sources at once). |
| **`P5-D09`** | **PH-04 Gate 0 validation timing relative to PH-05 Wave 0** | **Option A:** Complete PH-04 Stage 2 browser verification and Stage 3 physical-device UAT (or formally waive/defer them) *before* starting PH-05 Stage 1 code implementation, while allowing Wave 0 doc/contract sync to proceed once this proposal is approved.<br>**Option B:** Block even Wave 0 documentation updates until PH-04 live validation finishes. | **Option A** (respects PH-04 operational priority while keeping documentation unblocked). |

---

## 18. Final Recommendation

- **Proposal:** Approve **`PROP-PH05-01`** as the target product scope for **PH-05 — Financial Capability & Decision Support** and confirm decisions **`P5-D01` through `P5-D09`** (recommended defaults: `Option A` for `P5-D01`–`P5-D04`, `P5-D06`–`P5-D09`, and hybrid explicit-suppression `Option B`/`A` for `P5-D05`).
- Upon Project Owner approval:
  1. Keep **PH-04 validation follow-up** (Stage 2 manual/live-stack browser verification and Stage 3 physical-device UAT) as the immediate operational priority without restarting `PH-04` implementation.
  2. Authorize a bounded **Wave 0** documentation and OpenAPI contract synchronization (`BRD`/`PRD`/`TDD`/`contracts/openapi.json`/`docs/DEVELOPMENT_ROADMAP.md`) followed by a dedicated **Plan 014** for `PH-05` Stage 1–4 execution.
- Do **not** begin any database, API, backend, frontend, Flutter, or quiz-deletion changes until those explicit authorizations are granted.

---

## 19. Appendix: Evidence and Source Inventory

All facts in this proposal were verified strictly via read-only inspection on `2026-12-01` (`.env.local` and sensitive environment files were **never** accessed):

| Source Artifact | Version / Date | Key Evidence Extracted |
|---|---|---|
| [docs/DEVELOPMENT_ROADMAP.md](../DEVELOPMENT_ROADMAP.md) | `Last verified: 2026-12-01` | `PH-01`–`PH-03` `COMPLETED` (with limitations; `A06-01` `DEFERRED`); `PH-04` `COMPLETE WITH LIMITATIONS` (Stage 2 browser verification `OUTSTANDING`, Stage 3 device UAT `NOT EXECUTED`, remote `NOT PERFORMED`); `PH-05`/`PH-06` `NOT_STARTED`; `F1-03` remote deployment of migrations `0001`–`0006`. |
| [docs/BRD.md](../BRD.md) | `v1.1` / `2026-11-07` | Target youth 17–20, product positioning, `BR-10`/`BR-11` (quizzes), `BR-12` (`FUT-01`/`FUT-02`), §5.2 MVP exclusions (no ML/GenAI/bank/gamification), §10 admin privacy. |
| [docs/PRD.md](../PRD.md) | `v1.2` / `2026-11-10` | `FR-17`–`FR-27` (incl. `FR-19` Quiz, `FR-20` Contextual learning, `FR-21`–`FR-23` Admin, `FR-24`/`FR-25` P1), §3 *Learning in context*, §7–§8 Education & Admin, §10 pilot metrics & caution against quiz-score over-interpretation, §12 brand tokens & microcopy. |
| [docs/TDD.md](../TDD.md) | `v1.2` / `2026-11-10` | Modular monolith architecture, §4.2/§4.6 learning/quiz/audit tables & RLS, §5.1 API list (`4` quiz endpoints), §7.1–§7.6 forecasting & Safe-to-Spend, §9.1–§9.2 Flutter/Web/Admin screens, §10 privacy (`n >= 5`), §13 Week 5 plan, §15 `FUT-02` prerequisites. |
| [docs/ARCHITECTURE_TECH_STACK_SAKUVA_v1.2.md](../ARCHITECTURE_TECH_STACK_SAKUVA_v1.2.md) | `v1.2` / `2026-11-10` | Caller-JWT PostgREST pattern, zero `SUPABASE_SECRET_KEY` in routine requests, `app_metadata.role = 'admin'`, `SECURITY DEFINER` + fixed `search_path` + `n >= 5` aggregate rule (§6), Supabase CLI-only migrations (§8). |
| [contracts/openapi.json](../../contracts/openapi.json) | OpenAPI `3.1.0` (`67` ops) | Exact `21` unimplemented `PH-05` ops (`5` Learning + `16` Admin), `4` quiz ops, `LessonDetail.quiz_questions`, `7` quiz schemas, `AdminAggregate` (`cohort_size.minimum: 5`), `BehaviorRule`, `AdminAuditLog`; absence of rule-to-content mapping fields. |
| [contracts/fixtures/f1-02-core.json](../../contracts/fixtures/f1-02-core.json) | `F1-02` frozen baseline | Confirmed `0` quiz/learning records (`13` top-level financial/rule/scenario keys). |
| [202611190001_create_sakuva_core_schema.sql](../../supabase/migrations/202611190001_create_sakuva_core_schema.sql) | `2026-11-19` | `learning_modules`, `lessons`, `quiz_questions`, `quiz_attempts`, `learning_progress`, `admin_audit_logs` DDL; confirmed no `rule_key`/`action_target` columns exist yet. |
| [202611190002_enable_sakuva_rls.sql](../../supabase/migrations/202611190002_enable_sakuva_rls.sql) | `2026-11-19` | RLS policies for learning, quiz, rules, audit, and `public.is_trusted_admin()`. |
| [202611190003_add_database_mechanisms.sql](../../supabase/migrations/202611190003_add_database_mechanisms.sql) | `2026-11-19` | `submit_quiz_lesson`, `quiz_questions_public`, `prevent_admin_audit_mutation`, `write_admin_audit_from_trigger` (+ `quiz_questions_admin_audit`). |
| [202611190004_apply_privileges.sql](../../supabase/migrations/202611190004_apply_privileges.sql) & [202611190005_harden_database_validation.sql](../../supabase/migrations/202611190005_harden_database_validation.sql) | `2026-11-19` | Grants/revokes on `quiz_questions`, `quiz_questions_public`, `submit_quiz_lesson`, `admin_audit_logs`; hardened `submit_quiz_lesson` validation. |
| [202611290001_seed_behavior_rules_and_insight_dedup.sql](../../supabase/migrations/202611290001_seed_behavior_rules_and_insight_dedup.sql) | `2026-11-29` (`M-05`, local-only) | Confirmed exact seeded `behavior_rules` JSONB keys (incl. `CATEGORY_SPENDING_SPIKE` `window_days: 7`, `min_confirmed_days: 5`, `min_current_spending_days: 2`) and `TEXT` `'1'` `version` column representation. |
| [supabase/seed.sql](../../supabase/seed.sql) | Local seed | `1` synthetic module, `1` lesson, `3` `quiz_questions` rows (`b0000000-...-0001`..`0003`); synthetic admin `10000000-...-0003`. |
| [database_foundation_test.sql](../../supabase/tests/database_foundation_test.sql) & [database_foundation_behavior_test.sql](../../supabase/tests/database_foundation_behavior_test.sql) | Local pgTAP | `7` + `4` = `11` existing pgTAP assertions covering quiz tables, view, and `submit_quiz_lesson`; verified admin zero-access to `expense_transactions` and atomic audit trigger tests. |
| [backend/app/core/errors.py](../../backend/app/core/errors.py) & [test_error_mapping.py](../../backend/tests/unit/test_error_mapping.py) | Current branch | `3` quiz-only error mappings (L124, L126, L130) + reusable `"lesson unavailable"` (L125); confirmed zero education/admin routers in `backend/app/api/v1/`. |
| [frontend/app/admin/layout.tsx](../../frontend/app/admin/layout.tsx) & [page.tsx](../../frontend/app/admin/page.tsx) | Current branch | Fail-closed `requireAdmin()` layout (`app_metadata.role === 'admin'`) + 8-line placeholder `AdminPage`; zero user learning/quiz pages in `frontend/`. |
| [lib/app/router.dart](../../lib/app/router.dart) | Current branch | Confirmed `5` bottom tabs (`Dashboard`, `Transaksi`, `Anggaran`, `Tracking`, `Pengaturan`), `/app/insights`, `/app/forecast`, and zero learning/quiz files in `lib/` or `test/`. |
