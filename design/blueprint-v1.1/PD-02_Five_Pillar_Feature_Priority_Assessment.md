# PD-02 — Five-Pillar Feature and Priority Assessment
**Project:** SAKUVA — Smart Allowance & Personal Finance Intelligence for Young People  
**Authoritative Product Source:** [`docs/SAKUVA_Product_Innovation_Blueprint_v1.1.md`](file:///d:/Flutter/sakuva/docs/SAKUVA_Product_Innovation_Blueprint_v1.1.md)  
**Date:** `2026-12-02`  
**Status:** Discovery Assessment — No Roadmap Modification Authorized

---

## 1. Executive Five-Pillar Matrix

| Pillar | Blueprint Priority `[Blueprint v1.1]` | User Value (Students 17–20) | Technical Readiness on Current Stack | Regulatory / Governance Risk | Prototype Scope in This Task |
|---|---|---|---|---|---|
| **Pillar 01: Financial Health Check** | **P1** (Flagship Innovation) | **High** — unifies habits into one calm, explainable check-in | **Medium** — data sources exist for spending/budget/consistency; scoring methodology & savings/emergency inputs require validation | **Medium** — must never resemble credit scoring or penalize small allowances | **Interactive Illustrative Prototype** (`FH-01`–`FH-04` + Data Readiness switcher; clearly marked unvalidated model) |
| **Pillar 02: Scenario Lab** | **P1** (Flagship Exhibition Innovation) | **Very High** — memorable hands-on learning & exhibition hero | **High** — pure isolated simulation logic; zero risk to real transaction tables | **Low** — isolated sandbox; avoid prescriptive single "correct" budget | **Full Interactive Prototype** (`SL-01`–`SL-05`: 7-day `Rp500.000` allocation, unexpected event, adjustment, result, reflection) |
| **Pillar 03: What If?** | **P1** (Flagship Exhibition Innovation) | **Very High** — immediate pre-purchase decision aid | **High** — integer Rupiah arithmetic against simulation/snapshot balance; zero DB mutation | **Low** — requires unmistakable visual separation from actual balances | **Full Interactive Prototype** (`WF-01`–`WF-04`: `Rp800.000` - `Rp250.000` = `Rp550.000` + custom inputs, impact & alternatives) |
| **Pillar 04: Financial Learning Companion** | **P2** (Supporting Innovation) | **High** — reinforces decisions with contextual micro-lessons | **High** — directly extends existing `Panduan Saku` (`learning_modules`, `lessons`, `guidance_context_mappings`, `learning_progress`) | **Low** *(with `FR-19` quiz exclusion enforced)* | **Interactive Prototype (Zero Quiz)** (`LC-01`–`LC-02`, 7 categories, contextual recommendations & reflection; `LC-03`/`LC-04` excluded) |
| **Pillar 05: Connected Financial Accounts** | **P3** (Strategic Innovation; Statement Import P2) | **High (long-term)** — lowers manual logging friction across bank/e-wallet/cash | **Low–Medium** (Manual high, CSV Import medium-high, Auto Aggregation conditional) | **High** — BI SNAP, OJK POJK 4/2025 (PAJK), PDP/under-18 eligibility, provider due diligence | **Visual-Only Non-Operational Mockup** (`CA-01`–`CA-08`, fictional sources, explicit `Konsep — Belum Tersedia` banners, zero real auth/import/sync) |

---

## 2. Detailed Feature-by-Feature Assessment

### 2.1 Pillar 01 — Financial Health Check `[Blueprint v1.1 §3, §6]`

| Feature | Source | Assessment & Notes |
|---|---|---|
| **Financial Health Overview (`FH-01`)** | `[Blueprint v1.1]` | Top-level summary showing period, Data Readiness badge (`SUFFICIENT` / `LIMITED` / `INSUFFICIENT` / `UNKNOWN`), illustrative score ring/value (hidden when `INSUFFICIENT`/`UNKNOWN`), and plain-Indonesian summary. |
| **Data Readiness Assessment** | `[Blueprint v1.1]` | Mandatory fail-closed gate before any score is shown. Reuses SAKUVA's proven rule: `UNKNOWN` and `INCOMPLETE` days are missing observations, never `Rp0`. |
| **Explainable Health Score (`FH-02`)** | `[Blueprint v1.1]` | Must show indicator values, definitions, calculation basis, evaluation period, sample size, completeness %, limitations, and improvement recommendation. **Blocked for production until formal scoring validation (`[Open Owner Decision]`).** |
| **Financial Behavior Indicators (`FH-03`)** | `[Blueprint v1.1]` | Five indicators: `Spending Awareness`, `Budget Discipline`, `Saving Habit`, `Financial Consistency`, `Emergency Readiness`. Note: `Saving Habit` and `Emergency Readiness` need explicit data-source definition before build. |
| **Personalized Recommendations & Improvement Plan (`FH-04`)** | `[Blueprint v1.1]` | Actionable, non-judgmental next steps linking cleanly to existing SAKUVA actions (`Anggaran`, `Tracking Harian`, `Panduan Saku`) or `Financial Playground`. |
| **Historical Health Assessment & Improvement Tracking** | `[Blueprint v1.1]` | `[Executor Proposal]` Defer multi-period historical trend charts to Phase 2 of Pillar 01 after the single-period validated scoring model is accepted. |

### 2.2 Pillar 02 — Scenario Lab `[Blueprint v1.1 §3, §8.2]`

| Feature | Source | Assessment & Notes |
|---|---|---|
| **Scenario Selection (`SL-01`)** | `[Blueprint v1.1]` | Curated list of relatable student scenarios, led by flagship **"Atur Uang Sakumu Selama 7 Hari"** (`Rp500.000`). Secondary scenarios shown as concept cards (e.g., *"Minggu Ujian & Tugas Kelompok"*, *"Liburan Akhir Semester"*) to demonstrate extensibility. |
| **Scenario Introduction & Financial Challenge (`SL-02`)** | `[Blueprint v1.1]` | Sets clear rules, 7-day timeframe, `Rp500.000` simulation capital, and explicit disclaimer that simulation data never affects actual SAKUVA balances. |
| **Budget Allocation (`SL-03`)** | `[Blueprint v1.1]` | Interactive integer-Rupiah allocation across 5 categories (`Makanan`, `Transportasi`, `Kebutuhan Kuliah`, `Hiburan`, `Tabungan`) with live remaining-to-allocate indicator and quick presets (without declaring one preset "the only right answer"). |
| **Unexpected Event & Decision Adjustment (`SL-04`)** | `[Blueprint v1.1]` | Introduces a realistic mid-week surprise expense (e.g., cetak & jilid tugas akhir/printer rusak `Rp75.000`) and lets the student rebalance categories cleanly (`Tabungan`, `Hiburan`, `Makanan`, etc.) while keeping essential needs visible. |
| **Scenario Evaluation, Result & Reflection (`SL-05`)** | `[Blueprint v1.1]` | Evaluates across Blueprint's 5 qualitative lenses (total budget fit, needs coverage, adaptability, consequence awareness, reflection) in supportive language, plus reflection selector and direct link to Pillar 04 contextual lesson. |

### 2.3 Pillar 03 — What If? `[Blueprint v1.1 §3, §8.3]`

| Feature | Source | Assessment & Notes |
|---|---|---|
| **What If Introduction (`WF-01`)** | `[Blueprint v1.1]` | Explains the purpose in 2 sentences: test a purchase *before* paying, with zero effect on real records. |
| **Hypothetical Purchase & Category/Amount Input (`WF-02`)** | `[Blueprint v1.1]` | Pre-seeded with Blueprint example (`Saldo simulasi: Rp800.000`, `Harga barang: Rp250.000`, category `Hiburan / Keinginan`) plus editable integer Rupiah amount, item name, and category selector. |
| **Remaining Balance, Budget & Savings Impact (`WF-03`)** | `[Blueprint v1.1]` | Live calculation (`Rp800.000 -> Rp550.000`), percentage of simulated balance consumed (`31%`), simulated impact on category budget utilization and optional savings target, plus explicit data-limitation note if savings target is not set. |
| **Alternative Comparison & Reflection (`WF-04`)** | `[Blueprint v1.1]` | Side-by-side non-judgmental comparison of 3 options (e.g., *Beli sekarang `Rp250.000`*, *Cari alternatif lebih hemat `Rp150.000`*, *Tunda 7 hari / tabung bertahap*) + short reflection note (kept in memory only). |

### 2.4 Pillar 04 — Financial Learning Companion `[Blueprint v1.1 §3, §8.4]`

| Feature | Source | Assessment & Notes |
|---|---|---|
| **Learning Home (`LC-01`) & 7 Categories** | `[Blueprint v1.1]` | Organizes micro-learning across all 7 Blueprint categories: `Financial Fundamentals`, `Needs vs Wants`, `Budgeting`, `Saving Habits`, `Financial Planning`, `Responsible Spending`, `Financial Decision Making`. |
| **Recommended Materials & Contextual Financial Tips** | `[Blueprint v1.1]` | Dynamically highlights relevant lessons based on simulated activity (e.g., *"Bagaimana Menentukan Prioritas Pengeluaran?"* after Scenario Lab adjustment) or active behavior/forecast signals. |
| **Learning Detail (`LC-02`) & Learning Reflection** | `[Blueprint v1.1]` | Structured reading view with concise explanation, real student example, practical checklist, and non-graded reflection card + `Tandai Selesai` (`read -> completed`) compatible with existing `Panduan Saku`. |
| **Interactive Quiz (`LC-03`) & Learning Result (`LC-04`)** | `[Blueprint v1.1]` / **RESTRICTED** | **EXCLUDED FROM PROTOTYPE AND IMPLEMENTATION** under binding Project Owner restriction (`FR-19 REMOVED`). Documented solely as an inactive future consideration if Project Owner explicitly reverses `FR-19`. |

### 2.5 Pillar 05 — Connected Financial Accounts `[Blueprint v1.1 §3, §4, §5, §7.3]`

| Feature | Source | Assessment & Notes |
|---|---|---|
| **Connected Accounts Overview (`CA-01`) & Unified Overview** | `[Blueprint v1.1]` | **Visual-only mockup.** Displays illustrative consolidated overview (`Rp2.650.000` across fictional Bank, E-Wallet, Cash, Savings) and all 6 states (`Connected`, `Manual`, `Import-Based`, `Disconnected`, `Sync Failed`, `Authorization Expired`) with explicit `Konsep — Belum Tersedia` & `Data Ilustrasi` badges. |
| **Add Financial Source (`CA-02`)** | `[Blueprint v1.1]` | **Visual-only mockup.** Demonstrates Hybrid Connection choice (`Catat Manual`, `Import Mutasi (Konsep)`, `Koneksi Otomatis via Mitra (Konsep)`). |
| **Connection Consent (`CA-03`) & Account Authorization (`CA-04`)** | `[Blueprint v1.1]` | **Visual-only mockup.** Shows explicit read-only scope, revocability, 18+/guardian notice, and "No Bank PIN/Password/OTP ever requested" trust callout. Zero credential fields, zero OAuth redirects. |
| **Sync Status (`CA-05`), Account Details (`CA-06`), Disconnect (`CA-07`)** | `[Blueprint v1.1]` | **Visual-only mockup.** Demonstrates provenance badges, `last_successful_sync`, failed-sync non-zero rule (never becomes `Rp0`), transfer reconciliation note, and non-operational disconnect preview. |
| **Import Statement (`CA-08`)** | `[Blueprint v1.1]` | **Visual-only mockup.** Illustrates static sample CSV preview, category mapping preview, duplicate-detection warning badge, and confirmation summary — zero actual file upload or parsing. |

---

## 3. Priority Recommendation Summary `[Executor Proposal]`

Aligned with Blueprint §11 and SAKUVA's MVP stability governance:

1. **Wave 1 (Fastest Value, Lowest Risk — P1 Interactive Sandbox):** **Pillar 03 (`What If?`)** + **Pillar 02 (`Scenario Lab`)** inside a unified **Financial Playground (`FP-01`)**. Both operate cleanly with isolated simulation state, deliver immediate student & exhibition impact, and pose zero regulatory risk.
2. **Wave 2 (Build on Existing `Panduan Saku` — P2 Educational Reinforcement):** **Pillar 04 (`Financial Learning Companion`, zero-quiz)** extending the already-built `Panduan Saku` catalog with the 7 Blueprint categories, contextual triggers from Playground/Insights, and self-reflection cards.
3. **Wave 3 (Post-Scoring Validation — P1 Flagship Differentiation):** **Pillar 01 (`Financial Health Check`)**, gated strictly behind formal Project Owner approval of a validated, testable, explainable scoring specification and explicit handling of `Saving Habit` / `Emergency Readiness` inputs.
4. **Wave 4 (Separate Discovery & Legal Track — P2/P3):** **Statement Import (`CA-08`)** only after duplicate-protection & provenance design sign-off; **Automatic Account Aggregation (`CA-01`–`CA-07`)** remains **Discovery Only** until BI SNAP / OJK POJK 4/2025 legal assessment, under-18 policy review, and provider due diligence conclude.
