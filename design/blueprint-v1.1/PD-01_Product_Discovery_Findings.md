# PD-01 — Product Discovery Findings
**Project:** SAKUVA — Smart Allowance & Personal Finance Intelligence for Young People  
**Authoritative Product Source:** [`docs/SAKUVA_Product_Innovation_Blueprint_v1.1.md`](file:///d:/Flutter/sakuva/docs/SAKUVA_Product_Innovation_Blueprint_v1.1.md)  
**Authoritative Design Source:** [`docs/SAKUVA_Design_System_v1.0.md`](file:///d:/Flutter/sakuva/docs/SAKUVA_Design_System_v1.0.md)  
**Visual Reference:** Supplied 6-screen mobile reference (`Welcome`, `Beranda`, `Transaksi`, `Anggaran`, `Insight`, `Profil`)  
**Date:** `2026-12-02`  
**Work Mode:** Discovery, UX/UI Design & Isolated Clickable Prototype Only *(Production Implementation: NOT AUTHORIZED)*

---

## 1. Attribution Legend (Governance Clarity)

Every finding and recommendation in this discovery set distinguishes four provenance levels:

- **[Blueprint v1.1]** — Requirement, feature, principle, or constraint directly stated in `SAKUVA_Product_Innovation_Blueprint_v1.1.md`.
- **[Design System v1.0]** — Visual, token, layout, copy, or accessibility rule directly defined in `SAKUVA_Design_System_v1.0.md`.
- **[Executor Proposal]** — Synthesis, UX pattern, or scoping recommendation proposed by the executor for Project Owner review.
- **[Open Owner Decision]** — Ambiguity, conflict, or governance gate requiring explicit Project Owner resolution prior to any implementation plan.

---

## 2. Product Positioning Shift & Baseline Alignment

### 2.1 Strategic Positioning `[Blueprint v1.1]`
- Blueprint v1.1 elevates SAKUVA from a manual personal finance recorder to **"Financial Intelligence & Education"** (*"SAKUVA bukan hanya membantumu mencatat uang, tetapi membantumu memahami, merencanakan, dan mengambil keputusan tentang uang."*).
- Target audience remains students aged 17–20 (SMA/SMK and early university), preserving SAKUVA's calm, non-judgmental tone (*"Uangmu, Lebih Terarah."*).
- Two flagship product-level architectural stances in v1.1:
  1. **Financial Health Check -> Explainable Health Score:** Never a black-box number; requires indicator breakdown, calculation basis, evaluation period, data completeness/readiness, limitations, and practical recommendations.
  2. **Financial Connectivity -> Hybrid Connection:** Manual entry remains first-class, supplemented conceptually by Statement Import and conditional Automatic Account Aggregation (strictly discovery/visual prototype only in this task).

### 2.2 Baseline Codebase Inventory (Read-Only Assessment)
A read-only inspection of the existing SAKUVA repository (`lib/`, `frontend/`, `backend/`, `supabase/`) confirms strong foundational alignment for Pillars 01–04 and strict safety boundaries for Pillar 05:

| Existing SAKUVA Capability | Verified Production Baseline | Overlap / Gap with Blueprint v1.1 |
|---|---|---|
| **Core Tracking & Budgets** | Periods, income/expense (integer Rupiah), daily tracking (`COMPLETE`, `NO_SPENDING`, `DAILY_SUMMARY`, `INCOMPLETE`, `UNKNOWN`), anti-double-count `409`, budgets, dashboard summary. | Direct input foundation for **Pillar 01 (Financial Health Check)** data readiness & indicators, and contextual anchor for **Pillar 03 (What If?)**. |
| **Behavior Intelligence (`Ritme Saku`)** | Versioned explainable rules (`BUDGET_EXCEEDED`, `HIGH_SPENDING_PACE`, `CATEGORY_SPIKE`) with metric, threshold, period, and supportive copy. | Directly reusable philosophy and signal source for Pillar 01 (`Budget Discipline`, `Spending Awareness`) and Pillar 04 contextual triggers. |
| **Forecasting (`Prediksi Saku`)** | `SMA7_TREND_V1`, 7-day completed windows, `HIGH`/`INSUFFICIENT` data quality, `as_of_date`, assumptions, explicit `UNKNOWN`/`INCOMPLETE != Rp0`. | Establishes exact **Data Readiness** precedent required by Pillar 01 (`SUFFICIENT`, `LIMITED`, `INSUFFICIENT`, `UNKNOWN`). |
| **Contextual Guidance (`Panduan Saku`)** | Published modules & lessons mapped to `BEHAVIOR_RULE` and `FORECAST_QUALITY`, `read -> completed` tracking, `action_target` deep-links, Admin CMS, immutable audit. **Zero quizzes (`FR-19 REMOVED`).** | Directly serves as the existing foundation for **Pillar 04 (Financial Learning Companion)** micro-learning & contextual tips, while honoring the binding zero-quiz restriction. |
| **Navigation Architecture** | Flutter (`lib/app/router.dart`): 5 tabs (`Dashboard`, `Transaksi`, `Anggaran`, `Tracking`, `Pengaturan`) + pushed routes (`/insights`, `/forecast`, `/guidance`, `/quick-add`). Web (`frontend/components/app-shell.tsx`): top header bar with 8 user links / 5 admin links. | **Alignment Gap Identified:** Blueprint v1.1 §7.1 and the 6-screen reference use 5 mobile tabs (`Beranda`, `Transaksi`, `Anggaran`, `Insight`, `Profil`), whereas Design System v1.0 §2.6 recommends desktop `248px` sidebar + `64px` top bar and mobile `Beranda, Transaksi, Anggaran, Insight, Belajar`. See Section 4 Conflicts & Ambiguities. |
| **Admin Portal & Privacy** | Aggregate-only analytics with `n >= 5` cohort suppression, immutable audit logs, RLS + caller-JWT forwarding, zero service-role key, zero individual transaction exposure. | Directly compatible with Blueprint §10 Admin Dashboard Implications (aggregate scenario/learning completion & operational health only). |
| **Account Connectivity & Simulations** | Not implemented (`0` simulation tables, `0` financial-account/bank-connection tables, `0` provider SDKs). | Entirely greenfield. **Pillar 02 & 03** can be designed cleanly as isolated client/ephemeral simulations; **Pillar 05** remains strictly discovery & visual prototype only. |

---

## 3. Pillar-by-Pillar Discovery Findings

### Pillar 01 — Financial Health Check `[Blueprint v1.1 §3, §6]`
- **User Problem:** Students see raw balances, individual behavior alerts, and 7-day forecasts separately, but lack a calm, unified monthly/period mirror showing *how their money habits are doing* without shaming small allowances.
- **Core Blueprint Requirements:**
  - Five proposed indicators: `Spending Awareness`, `Budget Discipline`, `Saving Habit`, `Financial Consistency`, `Emergency Readiness`.
  - Mandatory **Data Readiness** gate (`SUFFICIENT`, `LIMITED`, `INSUFFICIENT`, `UNKNOWN`). Total score **must never be forced** when data is insufficient or unknown.
  - Seven non-negotiable fairness principles (small allowance is not penalized, low balance != bad habit, missing data != `Rp0`, zero transactions != proof of health, no credit/loan scoring, no absolute health claims, explainable & testable indicators).
- **Discovery Finding / Governance Gap `[Open Owner Decision]`:**
  - Blueprint §6 explicitly states: *"The scoring model requires separate validation before implementation. No arbitrary weighting or universal financial health threshold is approved by this blueprint."*
  - Additionally, SAKUVA's current data model has no explicit "emergency fund" or dedicated "savings account" entity yet (`Saving Habit` and `Emergency Readiness` currently have partial or unmeasured inputs unless derived from unspent surplus or future savings goals).
  - **Design Response `[Executor Proposal]`:** Prototype uses clearly labeled illustrative values (`Data Ilustrasi — Model Skor Belum Divalidasi`), exposes interactive Data Readiness switching (`SUFFICIENT` / `LIMITED` / `INSUFFICIENT` / `UNKNOWN`) so reviewers can verify fail-closed score withholding, and shows explicit indicator-level data availability.

### Pillar 02 — Scenario Lab `[Blueprint v1.1 §3, §8.2]`
- **User Problem:** Financial habits are hardest to learn through passive articles alone; students need a safe sandbox to practice trade-offs *before* facing real mid-month shortfalls.
- **Core Blueprint Requirements:**
  - Flagship exhibition experience: **Atur Uang Sakumu Selama 7 Hari** with illustrative capital **`Rp500.000`** across five categories (`Makanan`, `Transportasi`, `Kebutuhan Kuliah`, `Hiburan`, `Tabungan`), followed by an **Unexpected Event**, **Decision Adjustment**, **Scenario Result**, and **Financial Reflection**.
  - Must never impose one universal "correct" allocation ratio; evaluation focuses on total budget fit, essential-needs coverage, adaptation capacity, consequence understanding, and reflection.
- **Discovery Finding `[Executor Proposal]`:**
  - High exhibition and onboarding value with **zero regulatory risk** and **zero contamination of real financial tables** because state is completely isolated from actual transactions.
  - Natural bridge into Pillar 04: if a user struggles to absorb the unexpected expense (e.g., draws `Tabungan` to `Rp0` or leaves essential needs short), the Result screen surfaces the exact Blueprint contextual learning recommendation (*"Bagaimana Menentukan Prioritas Pengeluaran?"*).

### Pillar 03 — What If? `[Blueprint v1.1 §3, §8.3]`
- **User Problem:** Students often make impulse discretionary purchases (e.g., `Rp250.000` headphones/concert/clothing) without immediately seeing the ripple effect on remaining weekly/monthly allowance, category budgets, or savings goals.
- **Core Blueprint Requirements:**
  - Illustrative example: Simulation balance **`Rp800.000`**, hypothetical purchase **`Rp250.000`**, simulated remaining balance **`Rp550.000`**, plus category selection, budget impact, savings-goal impact (when available), alternative comparison, and reflection.
  - Strict isolation rules: zero actual transactions created/modified/saved, integer Rupiah only, unambiguous visual separation between `Aktual`, `Estimasi`, and `Hipotetis / Simulasi`.
- **Discovery Finding `[Executor Proposal]`:**
  - Highest daily practical utility among the P1 innovations because it takes <15 seconds right before a real-world purchase decision.
  - Visual separation is critical: the prototype must use a dedicated simulation banner, dashed/tinted comparison framing, and explicit `"Simulasi Hipotetis — Saldo Aktual Tidak Berubah"` microcopy so no student can mistake a simulation for a recorded expense.

### Pillar 04 — Financial Learning Companion `[Blueprint v1.1 §3, §8.4]`
- **User Problem:** Generic financial literacy articles feel disconnected from a student's immediate decisions; learning sticks when triggered by an actual insight or a simulation outcome.
- **Core Blueprint Requirements:**
  - Seven content categories: `Financial Fundamentals`, `Needs vs Wants`, `Budgeting`, `Saving Habits`, `Financial Planning`, `Responsible Spending`, `Financial Decision Making`.
  - Features: Micro Learning, Contextual Financial Tips, Learning Progress, Recommended Materials, Learning Reflection.
- **Critical Governance Conflict (`FR-19 REMOVED` vs Blueprint `LC-03`/`LC-04`):**
  - Blueprint §3/§7.2/§8.4 lists `Interactive Quiz` (`LC-03`) and `Learning Result` (`LC-04`).
  - **Binding Project Owner Restriction:** Quiz functionality (`FR-19`) is explicitly **REMOVED / PROHIBITED**. No quiz UI, scoring logic, persistence, or completion gating is implemented or made functional in this prototype.
  - **Design Response `[Executor Proposal]`:** Map the learning loop cleanly to `Recommended Material -> Learning Detail (LC-02) -> Non-graded Self-Reflection -> Next Contextual Action`, and list `LC-03`/`LC-04` strictly as excluded future considerations requiring separate reversal of `FR-19` if ever revisited.

### Pillar 05 — Connected Financial Accounts `[Blueprint v1.1 §3, §4, §5, §7.3, §8.5]`
- **Status:** **DISCOVERY & VISUAL-ONLY PROTOTYPE ONLY — ZERO IMPLEMENTATION AUTHORIZED.**
- **User Problem:** Manual logging has friction for students who split money across a bank account, e-wallets, and cash, leading to incomplete tracking (`UNKNOWN`/`INCOMPLETE` days).
- **Core Blueprint Requirements (Conceptual):**
  - Hybrid Connection model: `Manual Connection`, `Statement Import` (CSV preview, category mapping, duplicate detection, user confirmation), and conditional `Automatic Account Aggregation` via a qualified partner (e.g., candidates named for future due diligence only: Brankas, Ayoconnect — none selected).
  - Six mandatory account UX states: `Connected Account`, `Manual Account`, `Import-Based Account`, `Disconnected Account`, `Sync Failed`, `Authorization Expired`.
  - Unified Financial Overview (`Bank Rp1.500.000`, `E-Wallet Rp350.000`, `Cash Rp300.000`, `Other Savings Rp500.000`, `Total Rp2.650.000` — strictly illustrative) with partial-data warnings, source provenance, and transfer reconciliation rules (internal transfers != income/expense).
  - Hard security/legal boundaries: never ask for bank PIN, password, or OTP; under-18 child data protection & adult-only provider eligibility cannot be bypassed; regulatory scope under **Bank Indonesia SNAP** and **OJK POJK No. 4/2025 (PAJK)** requires formal legal assessment before any partnership or build.
- **Discovery Finding:** Automatic aggregation is **Conditional (Technical)**, **Not Yet Verified (Commercial)**, and **Requires Legal Assessment (Regulatory)**. Manual entry + future user-confirmed Statement Import carry vastly lower regulatory and commercial risk than live bank aggregation.

---

## 4. Documented Conflicts, Ambiguities & Design System Precedence

| # | Conflict / Ambiguity Found | Sources Involved | Resolution Applied in Design & Prototype | Owner Decision Needed? |
|---|---|---|---|---|
| **AMB-01** | **5th Mobile Tab Label & Structure:** Current Flutter app uses `Dashboard, Transaksi, Anggaran, Tracking, Pengaturan`; Design System v1.0 §2.6 suggests `Beranda, Transaksi, Anggaran, Insight, Belajar`; Blueprint v1.1 §7.1 + Screenshot + Owner Directive §4 specify `Beranda, Transaksi, Anggaran, Insight, Profil`. | `router.dart` vs `Design System v1.0` vs `Blueprint v1.1` + Screenshot | Followed **Blueprint v1.1 §7.1 & Owner Directive §4** (`Beranda, Transaksi, Anggaran, Insight, Profil`). Placed `Tracking Harian` inside `Transaksi`/`Beranda`, `Financial Health` inside `Insight`/`Beranda`, `Financial Playground` (`Scenario Lab`, `What If?`, `Belajar`) via contextual hub from `Beranda` & `Insight`, and `Connected Accounts` concept inside `Profil` & `Beranda`. | **Yes (`DEC-01` Q1)** — confirm whether future production mobile nav adopts `Profil` (replacing `Pengaturan` and moving `Tracking` into `Transaksi`). |
| **AMB-02** | **Quiz Feature (`LC-03` / `LC-04`) & Admin `Kuis` Nav:** Blueprint v1.1 §3/§7.2/§8.4 includes `Interactive Quiz` and Design System v1.0 §2.6 lists `Kuis` in web admin nav, conflicting with binding Project Owner restriction (`FR-19 REMOVED`). | `Blueprint v1.1` + `Design System v1.0` vs `Project Owner Directive` | **Strictly obeyed Project Owner restriction:** zero quiz implementation, zero quiz scoring/gating, zero quiz nav item; `LC-03`/`LC-04` documented as excluded future considerations only. | **Confirmed binding** (revisit only if Owner explicitly reverses `FR-19`). |
| **AMB-03** | **Screenshot "Clean glass" Caption vs Design System v1.0 No-Glassmorphism Rule:** The Figma screenshot frame header reads `"Clean glass"` and uses soft elevated cards, while Design System v1.0 §0 & §1.8 explicitly forbid glassmorphism and permanent shadows on every card (`1px` semantic border instead). | Screenshot Reference vs `Design System v1.0` | **Design System v1.0 takes precedence** (per Prompt §2 Source C): used quiet `#FFFFFF` cards on `#F7F9F7` canvas with `1px solid #DFE8E2` borders, zero glassmorphism/backdrop blur, while preserving the screenshot's clean spacing, Deep Forest hero card, and 5-tab proportions. | No (precedence rule already given by Owner). |
| **AMB-04** | **Error Color HEX Drift:** Blueprint §7.4 lists `Error #B3261E`, while Design System v1.0 §1.2 specifies `danger #B42318` (and `danger-soft #FEECEB` / `danger-soft-foreground #8A1C13`). | `Blueprint v1.1 §7.4` vs `Design System v1.0 §1.2` | **Design System v1.0 takes precedence** (`#B42318` for `danger` token). Documented for future token sync. | Minor — confirm `#B42318` as single canonical token. |
| **AMB-05** | **Financial Health Scoring Formula & Savings/Emergency Data Availability:** Blueprint §6 prohibits inventing an unvalidated scoring formula or weights, and existing SAKUVA schema lacks dedicated savings/emergency-fund accounts. | `Blueprint v1.1 §3 & §6` vs Existing Schema | Prototype clearly labels scores as **`Ilustrasi — Model Skor Belum Divalidasi`** and allows testing all 4 Data Readiness states without claiming a production formula. | **Yes (`DEC-01` Q2)** — approve/commission formal scoring validation before any Pillar 01 implementation. |
| **AMB-06** | **Web Navigation Layout Transition:** Existing Next.js app (`app-shell.tsx`) uses a horizontal top bar, whereas Design System v1.0 §1.7/§2.6 specifies a `248px` desktop sidebar + `64px` top bar (`12`-column grid). | Existing `app-shell.tsx` vs `Design System v1.0 §1.7 & §2.6` | Applied **Design System v1.0** (`248px` sidebar + `64px` top bar + `12`-column grid) in UX-02 and Desktop Web mode of the isolated prototype, without modifying production `app-shell.tsx`. | **Yes (`DEC-01` Q3)** — confirm desktop sidebar migration for future web roadmap. |
| **AMB-07** | **Under-18 Eligibility for Pillar 05 & Consent Depth:** SAKUVA's core audience includes 17-year-olds (`SMA/SMK`), while Indonesian bank/aggregator OAuth flows typically enforce adult-only (`18+`) eligibility and child-data protection rules. | `Blueprint v1.1 §9.5` vs Target Audience (`17–20`) | Visual mockup explicitly surfaces a `18+ / Pengakuan Wali` eligibility notice in `CA-03` consent preview; flagged as mandatory legal gate in `FEAS-01`. | **Yes (`DEC-01` Q4)** — legal review gate before any Pillar 05 scope decision. |
