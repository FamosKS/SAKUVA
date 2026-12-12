# FEAS-01 — Technical Feasibility and Risk Assessment
**Project:** SAKUVA — Smart Allowance & Personal Finance Intelligence for Young People  
**Authoritative Product Source:** [`docs/SAKUVA_Product_Innovation_Blueprint_v1.1.md`](file:///d:/Flutter/sakuva/docs/SAKUVA_Product_Innovation_Blueprint_v1.1.md) (§4, §6, §9, §10, §14)  
**Date:** `2026-12-02`  
**Implementation Status:** **ZERO IMPLEMENTATION PERFORMED** *(Discovery & Visual Prototype Only)*

---

## 1. Existing Architecture Compatibility (`[Blueprint v1.1 §9.1]`)

SAKUVA's locked modular monolith (`Flutter/Dart` mobile, `Next.js/TypeScript` web & admin, `Python FastAPI` domain API, `Supabase Auth + PostgreSQL + PostgREST/RLS`) requires **no technology replacement** to explore Pillars 01–04.

| Proposed Logical Module `[Blueprint v1.1 §9.2]` | Compatibility With Existing Stack | Data Integrity / Security Impact |
|---|---|---|
| **Scenario Simulation** (Pillar 02) | **High** — pure deterministic integer-Rupiah logic; can run client-side or via stateless FastAPI endpoints without touching core transaction tables. | Zero mutation of `income_transactions`, `expense_transactions`, `daily_expense_summaries`, or balances. |
| **What If Calculation** (Pillar 03) | **High** — deterministic arithmetic using read-only snapshot of active period balance/budgets (or custom simulation balance). | Must enforce strict isolation: zero DB writes to transactions; clear `hypothetical` flag on any response DTO. |
| **Learning Content** (Pillar 04 — Zero Quiz) | **High** — directly extends existing `learning_modules`, `lessons`, `guidance_context_mappings`, and `learning_progress` (`read -> completed`) with 7 Blueprint categories and non-graded reflection prompts. | Preserves `FR-19 REMOVED` (zero quiz tables/endpoints) and immutable admin CMS audit triggers. |
| **Financial Health Evaluation** (Pillar 01) | **Conditional (Medium)** — `financial_aggregator.py`, `behavior_engine.py`, and `forecast_engine.py` already compute period actuals, daily tracking completeness, and behavior signals. | **Gated on formal scoring validation `[Blueprint v1.1 §6]`.** Also requires deciding how `Saving Habit` and `Emergency Readiness` behave when no savings/emergency account exists yet. |
| **Statement Import** (Pillar 05B) | **Medium–High (Future)** — FastAPI parser + preview/confirmation staging model with stable hash deduplication and explicit `source_type = 'IMPORT'` provenance. | Requires explicit duplicate detection, transfer-reconciliation guidance, user confirmation before commit, and strict file-size/CSV-injection sanitization. **Not implemented in this task.** |
| **Financial Account Management / Account Sync / Reconciliation** (Pillar 05C) | **Conditional / High Complexity** — requires external partner orchestration, encrypted token lifecycle, webhook/polling retry queues, consent revocation, and transfer matching. | **NOT IMPLEMENTED. Feasibility remains unverified and subject to separate legal, security, provider, and commercial validation.** |

---

## 2. Pillar 05 — Connected Financial Accounts Feasibility Assessment

> **EXPLICIT GOVERNANCE DISCLOSURE:** No bank, e-wallet, Brankas, Ayoconnect, OAuth, credential collection, statement import, or synchronization functionality was implemented in this task. All Connected Accounts screens in `PROTO-01` are **visual-only, non-operational mockups** with fictional institutions. **Feasibility has NOT been established and remains strictly subject to separate technical, legal, security, provider, and commercial validation.**

### 2.1 Multi-Dimensional Feasibility Verdict (`[Blueprint v1.1 §4.7]`)

| Dimension | Current Verdict | Open Validation Questions Requiring Evidence Before Any Decision |
|---|---|---|
| **Technical Feasibility** | **CONDITIONAL** | Which Indonesian banks and e-wallets actually expose stable balance + transaction history APIs via SNAP or qualified partners? What are real sync latencies, rate limits, pagination windows, and webhook failure modes? How reliably can external transaction IDs deduplicate and detect self-transfers across heterogeneous institutions? |
| **Regulatory & Legal Feasibility** | **REQUIRES LEGAL ASSESSMENT** | Does SAKUVA's planned connectivity fall within **OJK POJK No. 4 Tahun 2025** (*Penyelenggara Agregasi Jasa Keuangan / PAJK*) licensing/registration scope, or can it legally operate as a client of a licensed PAJK partner? Does partner use still leave SAKUVA with direct consumer-protection, PDP Law (UU No. 27/2022), or **Bank Indonesia SNAP** obligations? |
| **Age & Consent Feasibility (`17–20` Target)** | **REQUIRES LEGAL & PROVIDER REVIEW** | SAKUVA serves 17-year-old SMA/SMK students, yet most banks and aggregation partners enforce **adult-only (`18+`)** account-linking eligibility and strict child data-protection/guardian-consent rules (`[Blueprint v1.1 §9.5]`). Provider adult-only eligibility must never be bypassed. |
| **Security & Privacy Feasibility** | **CONDITIONAL (HIGH BAR)** | How are partner access/refresh tokens isolated per caller without breaking SAKUVA's **no-service-role-in-app-backend** and **RLS caller-JWT** invariants? How is zero collection of bank PIN/password/OTP enforced end-to-end? How are sync failures prevented from displaying `Rp0`? How are sensitive connection/revocation events audited without leaking PII or credentials? |
| **Provider Due Diligence** | **PENDING (0 PROVIDERS SELECTED)** | Candidates mentioned in Blueprint §4.4 (`Brankas`, `Ayoconnect`, or other qualified providers) have **not** been evaluated or selected. All 15 Blueprint due-diligence criteria (legal status, bank/e-wallet coverage, balance & history APIs, sync frequency, consent UX, security certifications, SLA, pricing, contract terms, retention, incident response, sandbox access) remain **`Pending`**. |
| **Commercial Feasibility** | **NOT YET VERIFIED** | Student personal-finance apps operate at low/zero ARPU. Per-connection or per-API-call aggregator fees, minimum monthly commitments, and legal compliance costs could exceed student-MVP unit economics unless validated by a concrete cost-benefit analysis. |

---

## 3. Cross-Pillar Risk Register & Mitigations

| Risk ID | Risk Description | Severity | Pillar(s) | Mitigation Strategy |
|---|---|---|---|---|
| **R-01** | **Unvalidated Financial Health Score misleads or shames students** (e.g., penalizing small allowance or unmeasured savings). | High | P01 | Enforce Blueprint §6 scoring validation gate before any production code; fail closed (`INSUFFICIENT`/`UNKNOWN` withholds total score); never treat missing data as `Rp0`; prohibit credit/loan terminology. |
| **R-02** | **User confuses What If? / Scenario Lab numbers with actual balances or transactions.** | High | P02, P03 | Zero DB writes to actual transaction tables; persistent `Simulasi Hipotetis` banner, dashed visual styling, and explicit `"Saldo Aktual Tidak Berubah"` confirmation on every simulation screen. |
| **R-03** | **Accidental re-introduction of prohibited Quiz logic (`FR-19 REMOVED`).** | High | P04 | Enforce zero-quiz policy across IA, UX, prototype, and admin analytics; replace `LC-03`/`LC-04` with non-graded self-reflection + `read -> completed` tracking. |
| **R-04** | **Regulatory violation under OJK POJK 4/2025 (PAJK) or BI SNAP / UU PDP (under-18 users).** | Critical | P05 | Keep Pillar 05 strictly in Discovery & Visual-Only Prototype mode; require formal legal opinion and guardian/18+ eligibility review before contracting or building. |
| **R-05** | **Double-counting or `Rp0` distortion during future hybrid multi-source consolidation.** | High | P05 | Preserve source provenance (`MANUAL`, `IMPORT`, `CONNECTED`), retain last-known balance with `Sync Failed` warning (never `Rp0`), reconcile self-transfers so they are not counted as income/expense, and surface partial-data warnings. |
| **R-06** | **Navigation bloat / 6th mobile tab degrading daily manual-entry speed.** | Medium | All | Lock 5-tab mobile bottom bar (`Beranda, Transaksi, Anggaran, Insight, Profil`); group interactive simulations & learning inside `Financial Playground (FP-01)` and health intelligence inside `Insight`. |
| **R-07** | **Violation of SAKUVA RLS / no-service-role / admin privacy boundaries.** | Critical | All | Any future backend endpoints must use caller JWT -> PostgREST RLS, integer Rupiah, `Asia/Jakarta` dates, and `n >= 5` aggregate-only admin metrics with zero individual financial record exposure. |
