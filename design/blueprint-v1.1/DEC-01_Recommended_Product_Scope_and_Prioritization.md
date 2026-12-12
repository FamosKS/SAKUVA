# DEC-01 — Recommended Product Scope and Prioritization
**Project:** SAKUVA — Smart Allowance & Personal Finance Intelligence for Young People  
**Authoritative Source:** [`docs/SAKUVA_Product_Innovation_Blueprint_v1.1.md`](file:///d:/Flutter/sakuva/docs/SAKUVA_Product_Innovation_Blueprint_v1.1.md) (§11, §12, §15, §16)  
**Date:** `2026-12-02`  
**Status:** Recommendation Only — Does NOT Modify Official Roadmap or Authorize Implementation

---

## 1. Recommended Phased Innovation Scope (`[Executor Proposal]`)

Aligned with Blueprint v1.1 §11–§12 and SAKUVA's governance discipline, the recommended sequence maximizes student learning impact and exhibition readiness while isolating regulatory and scoring-model risks:

| Proposed Phase | Scope | Blueprint Priority | Why This Order | Prerequisite Gate Before Implementation |
|---|---|---|---|---|
| **Phase I1 — Interactive Playground MVP** | **Pillar 03 (`What If?`: `WF-01`–`WF-04`)** + **Pillar 02 (`Scenario Lab`: `SL-01`–`SL-05`)** organized under **`FP-01 Financial Playground`** | **P1** | Highest exhibition & daily-utility impact; pure integer-Rupiah sandbox; zero regulatory dependency; zero risk of corrupting real financial records. | Project Owner approval of `FP-01` IA & scope plan (no DB writes to actual transactions). |
| **Phase I2 — Contextual Learning Expansion (Zero Quiz)** | **Pillar 04 (`Financial Learning Companion`: `LC-01`–`LC-02`)** with all 7 Blueprint categories, Playground-triggered recommendations, and non-graded self-reflection | **P2** | Directly extends existing `Panduan Saku` backend/CMS/RLS foundation with minimal schema impact and strong habit reinforcement after simulations. | Project Owner sign-off on 7-category content taxonomy & confirmation that `FR-19 REMOVED` (zero quiz) remains permanent. |
| **Phase I3 — Validated Financial Health Check** | **Pillar 01 (`Financial Health Check`: `FH-01`–`FH-04`)** with fail-closed `Data Readiness` (`SUFFICIENT`/`LIMITED`/`INSUFFICIENT`/`UNKNOWN`) | **P1** *(gated)* | Strong product differentiation, but Blueprint §6 forbids shipping an unvalidated scoring formula or arbitrary thresholds. | **Mandatory Scoring Validation Gate:** formal scoring specification, weights/rules, handling of `Saving Habit` & `Emergency Readiness` without dedicated savings accounts, and deterministic test fixtures. |
| **Phase I4 — Manual Multi-Source & Statement Import (Optional Future)** | Manual multi-account tracking (`Bank`, `E-Wallet`, `Cash` labels) + **Pillar 05B (`CA-08` CSV Statement Import)** with preview, mapping, deduplication, and user confirmation | **P2** | Delivers unified financial overview (`Blueprint §5`) and reduces manual entry friction *without* PAJK/bank-aggregation licensing complexity. | Formal provenance & transfer-reconciliation data contract + CSV parser security review. |
| **Phase I5 — Automatic Account Aggregation (Discovery Track Only)** | **Pillar 05C (`CA-01`–`CA-07` live aggregation)** via qualified partner | **P3** | Strategic long-term opportunity, currently **Conditional (Tech) / Unverified (Commercial) / Pending Legal Assessment (OJK POJK 4/2025 & BI SNAP)**. | Completed legal opinion (PAJK/SNAP/UU PDP), under-18 eligibility policy, 15-point provider due diligence, and commercial unit-economics approval. |

---

## 2. Explicit Scope Exclusions Maintained

1. **Zero Quiz Functionality (`LC-03`, `LC-04`, Admin `Kuis`):** Excluded per binding Project Owner `FR-19 REMOVED` directive.
2. **Zero Live Financial Account Connectivity:** No bank/e-wallet APIs, Brankas/Ayoconnect SDKs, OAuth, credential/PIN/OTP forms, CSV upload/parsing, or background sync.
3. **Zero Credit Scoring / Financial Advice Claims:** Financial Health Check and What If? remain educational, qualified, and non-advisory.
4. **Zero Roadmap Mutation:** This document proposes priorities for Project Owner review only; `docs/DEVELOPMENT_ROADMAP.md` remains untouched.

---

## 3. Open Questions Requiring Project Owner Decisions (`[Open Owner Decision]`)

| ID | Decision Required | Options to Consider | Impact |
|---|---|---|---|
| **Q1** | **Canonical 5-Tab Mobile Navigation Alignment** (`AMB-01`) | **(A) Recommended:** Adopt Blueprint v1.1 + Screenshot 5-tab bar (`Beranda, Transaksi, Anggaran, Insight, Profil`) and host `Tracking Harian` inside `Transaksi`/`Beranda`. **(B)** Keep current Flutter 5-tab bar (`Dashboard, Transaksi, Anggaran, Tracking, Pengaturan`) and surface `Insight` + `Playground` via `Beranda` CTAs. | Determines future Flutter navigation migration when any innovation phase is authorized. |
| **Q2** | **Financial Health Scoring Validation Methodology** (`AMB-05`) | **(A)** Commission a formal, deterministic, explainable scoring spec (including whether `Saving Habit` & `Emergency Readiness` show `"Belum terukur"` until Savings Goals ship). **(B)** Ship qualitative indicator-only check-in first (no composite numerical score) until scoring validation completes. | Unblocks Phase I3 (`Pillar 01`) while preserving Blueprint §6 fairness principles. |
| **Q3** | **Desktop Web Portal Shell Transition** (`AMB-06`) | **(A) Recommended:** Adopt Design System v1.0 `248px` sidebar + `64px` top bar for future web innovation phases (as demonstrated in `UX-02` & `PROTO-01`). **(B)** Retain current horizontal top bar in `frontend/components/app-shell.tsx`. | Aligns web navigation capacity as `Financial Playground` & `Financial Health` expand routes. |
| **Q4** | **Pillar 05 Legal & Age-Eligibility Track** (`AMB-07`) | **(A)** Keep Automatic Aggregation in Discovery Only and prioritize Manual Multi-Source + CSV Statement Import (`CA-08`) first. **(B)** Initiate formal OJK POJK 4/2025 (PAJK) + BI SNAP legal assessment and provider RFI (`15`-point due diligence) with explicit `18+` eligibility separation from `17`-year-old users. | Sets legal, budget, and timeline boundaries for Pillar 05. |
| **Q5** | **Exhibition Demonstration Packaging (`4–6 min`, Blueprint §12)** | **(A)** Use the isolated `PROTO-01` clickable prototype alongside the existing local MVP demo for exhibition storytelling across all 5 pillars (keeping Connected Accounts explicitly labeled `Konsep — Belum Tersedia`). **(B)** Authorize a dedicated future implementation plan for Phase I1 (`What If?` + `Scenario Lab`) ahead of exhibition. | Determines whether exhibition uses isolated prototype or production-built Phase I1. |
| **Q6** | **Canonical Error Token HEX Sync** (`AMB-04`) | Confirm Design System v1.0 `danger #B42318` as canonical over Blueprint §7.4 `#B3261E`. | Keeps Flutter & Web semantic error tokens 100% consistent. |
