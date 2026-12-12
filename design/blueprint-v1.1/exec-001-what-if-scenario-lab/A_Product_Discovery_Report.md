# Deliverable A — Product Discovery Report (What If? & Scenario Lab)
**Execution ID:** `SAKUVA-INNOVATION-EXEC-001`  
**Project:** SAKUVA — Smart Allowance & Personal Finance Intelligence for Young People  
**Authoritative References:** [`docs/SAKUVA_Product_Innovation_Blueprint_v1.1.md`](file:///d:/Flutter/sakuva/docs/SAKUVA_Product_Innovation_Blueprint_v1.1.md), [`docs/SAKUVA_Design_System_v1.0.md`](file:///d:/Flutter/sakuva/docs/SAKUVA_Design_System_v1.0.md), 6-Screen Mobile Reference (`media_1796223399372_70d53865.jpg`)  
**Date:** `2026-12-02`  
**Status:** Design & Prototype Authorization Only *(Production Implementation: NOT AUTHORIZED)*

---

## 1. Executive Discovery Summary

Following the Project Owner's approved Innovation Feasibility Assessment comparing **Priority 1 — What If?** and **Priority 2 — Scenario Lab**, this discovery establishes a cohesive MVP product foundation built on one **Shared Logical Simulation Engine**:

`User Input → Validation → Simulation → Result`

- **Priority 1 — What If?** empowers students aged 17–20 to test a **single financial decision** before acting (planned purchase impact, savings target simulation, expense reduction simulation, time-to-target estimation, and live assumption modification).
- **Priority 2 — Scenario Lab** empowers students to select guided financial experiment templates, edit assumptions without input overload, and **compare up to 3 scenarios side-by-side** across savings, spending, remaining balance, and target timeline—using the **exact same calculation rules** as What If?.
- Both features keep **Data Aktual** (read-only snapshot), **Asumsi Pengguna** (editable user inputs), and **Hasil Simulasi (Estimasi)** visually and logically isolated so no simulation can ever create a synthetic transaction or mutate actual SAKUVA balances.

---

## 2. Target User Personas & Core Needs (Ages 17–20)

| Persona | Profile | Core Financial Pain Point | Primary Goal in What If? / Scenario Lab |
|---|---|---|---|
| **Persona 1 — Raka (18, Mahasiswa Semester 1, Anak Kos)** | Monthly allowance `Rp1.500.000` (weekly pacing ~`Rp350.000`). Records most meals manually; occasionally uses `DAILY_SUMMARY` on busy exam days. | Impulsively buys wants (`Rp200.000–Rp300.000`) mid-month and wonders if remaining allowance will cover food & transport until month-end. | **What If?:** Test a planned purchase (`Rp250.000` on `Rp800.000` balance) in `<15 seconds` and see expense-reduction trade-offs before paying. |
| **Persona 2 — Nabila (17, Pelajar SMA Kelas 12)** | Weekly allowance `Rp250.000`–`Rp500.000`; saving for an entry exam prep book / laptop accessory (`Rp1.200.000`). Has occasional `UNKNOWN` days when busy. | Struggles to know how many weeks/months her target will take if she trims snack spending by `Rp15.000/minggu` or `Rp50.000/bulan`. | **What If? + Scenario Lab:** Estimate time-to-target with manual assumptions when tracking is incomplete, and compare 2–3 saving/spending plans side-by-side without feeling judged. |
| **Persona 3 — Dimas (20, Mahasiswa Semester 4, Penerima Beasiswa/Part-Time)** | Irregular side income + fixed allowance; faces sudden college costs (printing, lab dues). | Needs a safe sandbox to test how different weekly/monthly plans absorb unexpected expenses without breaking essential needs. | **Scenario Lab:** Start from a guided template (*Atur Uang Saku 7 Hari — Rp500.000* or *Hemat Pos Harian*) and compare up to 3 scenarios (`Konservatif`, `Seimbang`, `Agresif Menabung`). |

---

## 3. Primary User Journeys

### 3.1 Priority 1 — What If? (5 Required Journeys)
1. **WJ-01 — Planned Purchase Impact:** User enters/keeps simulation balance (`Rp800.000`), item (`Headphone Belajar`), category (`Hiburan`), and planned purchase (`Rp250.000`) -> validates integer Rupiah -> views remaining balance (`Rp550.000`), budget utilization impact, and non-judgmental alternatives.
2. **WJ-02 — Savings Target Simulation:** User sets target (`Rp1.200.000`), current savings assumption (`Rp300.000`), and periodic contribution (`Rp150.000/bulan`) -> views total progress (`25%`), remaining gap (`Rp900.000`), and projected target achievement.
3. **WJ-03 — Expense Reduction Simulation:** User chooses a discretionary category (`Hiburan` or `Jajan Harian`), sets reduction amount (e.g., `Rp50.000/minggu` or `Rp150.000/bulan`) -> observes projected extra savings across 1 period, 3 periods, and accelerated savings-target timeline.
4. **WJ-04 — Time-to-Target Estimation:** Engine computes deterministic ceiling periods (`ceil((target - current) / effective_contribution)`) and displays explicit explanation + zero-contribution guard (`Kontribusi Rp0/periode: target tidak akan tercapai sebelum menyisihkan dana`).
5. **WJ-05 — Modify Assumptions & Live Re-Simulation:** User edits balance, income, recurring expense, purchase, reduction, or savings contribution—explicitly switching between read-only `Data Aktual` snapshot (when `COMPLETE`/`NO_SPENDING`/`DAILY_SUMMARY`) and `Asumsi Pengguna` (mandatory fallback when tracking is `INCOMPLETE`/`UNKNOWN`)—and sees updated estimates immediately.

### 3.2 Priority 2 — Scenario Lab (5 Required Journeys)
1. **SJ-01 — Select Guided Experiment Template:** User picks 1 of 3 starter templates (*Atur Uang Saku 7 Hari `Rp500.000`*, *Kejar Target Tabungan Semester `Rp1.200.000`*, *Uji Belanja Terencana vs Hemat Harian*) so inputs are pre-structured instead of a blank form.
2. **SJ-02 — Create & Modify Scenarios:** User customizes scenario name and concise core levers (modal/pemasukan, pengeluaran rutin, penghematan pos, pembelian terencana, kontribusi tabungan, target tabungan) via progressive disclosure.
3. **SJ-03 — Compare Up to 3 Scenarios Side-by-Side:** User maintains 1–3 scenarios (hard cap `max = 3`, explicit guardrail blocking a 4th with supportive explanation) and compares them cleanly on both mobile (card/table stack) and desktop (3-column matrix).
4. **SJ-04 — Inspect Differences Across Savings, Spending & Targets:** System highlights exact integer-Rupiah deltas relative to Scenario 1 (Baseline) across total spending, net savings/remaining balance, and estimated periods to reach target—never declaring one single ratio universally "best".
5. **SJ-05 — Inspect Assumptions & Limitations:** Every scenario card exposes its exact inputs, provenance (`Data Aktual` vs `Asumsi Pengguna`), formula summary, and estimation disclaimer.

---

## 4. Use-Case Definitions

| Use Case ID | Title | Actor | Preconditions | Main Flow | Postcondition |
|---|---|---|---|---|---|
| `UC-WF-01` | Simulasi Pembelian Terencana | Student | Prototype/App open; balance from actual snapshot or manual assumption | Input balance, item, category, integer price -> Validate -> Run Shared Engine -> View remaining balance, category budget impact & alternatives | Zero actual transactions created; estimate shown |
| `UC-WF-02` | Simulasi Target & Waktu Menabung | Student | Savings target `> 0` and periodic contribution `>= 0` | Input target, current savings, periodic contribution -> Validate -> Compute gap & ceiling periods -> Display timeline estimate | Time-to-target estimate & limitation shown |
| `UC-WF-03` | Simulasi Pengurangan Pengeluaran | Student | Expense baseline & reduction amount `>= 0` | Input category, reduction per period -> Validate (`reduction <= baseline`) -> Compute extra savings & faster target timeline | Projected savings gain & updated timeline shown |
| `UC-WF-04` | Ubah Asumsi saat Data Tidak Lengkap | Student | Tracking status is `INCOMPLETE` or `UNKNOWN` | System flags actual data incomplete (never `Rp0`), activates labeled `Asumsi Pengguna` inputs -> Re-run simulation | Result labeled `Estimasi Berbasis Asumsi Pengguna` |
| `UC-SL-01` | Pilih Template Eksperimen | Student | User enters Scenario Lab | Pick template -> Pre-populate 2–3 contrasting starter scenarios -> Open editor/comparison | Scenarios loaded in memory via Shared Engine |
| `UC-SL-02` | Tambah / Edit / Hapus Skenario (Maks. 3) | Student | `1 <= count <= 3` | Edit inputs inline -> Validate -> Recompute comparison; if `count == 3`, disable `Tambah Skenario` with cap notice | Up to 3 valid scenarios compared deterministically |
| `UC-SL-03` | Bandingkan Selisih & Asumsi | Student | `2–3` active scenarios | Compare spending, savings, remaining balance, and time-to-target deltas vs Baseline + expand Assumption panel | User understands trade-offs without judgment |

---

## 5. Functional Requirements (`FR`)

### Shared Simulation Engine (`FR-SIM`)
- **`FR-SIM-01`:** Both What If? and Scenario Lab MUST execute the exact same pure pipeline (`validateSimulationInput -> runSimulation -> compareScenarios`) with zero conflicting formulas.
- **`FR-SIM-02`:** All monetary inputs and outputs MUST use integer Rupiah only (`Math.trunc` / whole numbers, zero decimals, `id-ID` formatting).
- **`FR-SIM-03`:** Simulation execution MUST be 100% read-only with respect to actual SAKUVA records (zero synthetic transactions, zero balance mutations).
- **`FR-SIM-04`:** System MUST distinguish and label `Data Aktual`, `Asumsi Pengguna`, and `Hasil Simulasi (Estimasi)` on every result surface.
- **`FR-SIM-05`:** Tracking statuses `COMPLETE`, `NO_SPENDING`, `DAILY_SUMMARY`, `INCOMPLETE`, and `UNKNOWN` MUST be respected: `UNKNOWN`/`INCOMPLETE` MUST NEVER be coerced to `Rp0`; `DAILY_SUMMARY` MUST remain strictly read-only summary-only (never disaggregated into fake line items or edited by simulation).

### Priority 1 — What If? (`FR-WF`)
- **`FR-WF-01`:** Support planned purchase simulation (balance, item, category, integer amount -> remaining balance, `%` used, deficit warning if `amount > balance`).
- **`FR-WF-02`:** Support savings target simulation & deterministic time-to-target calculation (`ceil((target - current) / effective_contribution)`), with explicit zero-contribution and already-achieved states.
- **`FR-WF-03`:** Support expense reduction simulation showing projected periodic savings gain and reduced periods-to-target.
- **`FR-WF-04`:** Support modifying any assumption live and immediately recalculating outputs + human-readable Indonesian explanations.
- **`FR-WF-05`:** Provide clear validation errors when inputs are negative, empty, non-integer, or logically invalid (e.g., expense reduction exceeding category baseline).

### Priority 2 — Scenario Lab (`FR-SL`)
- **`FR-SL-01`:** Provide curated experiment templates with concise guided inputs (progressive disclosure).
- **`FR-SL-02`:** Allow creating, duplicating, editing, and removing scenarios within bounds `1 <= active_scenarios <= 3`.
- **`FR-SL-03`:** Strictly enforce a maximum of **3 scenarios** (`max = 3`) with a supportive explanation when the limit is reached.
- **`FR-SL-04`:** Display side-by-side differences in total spending, net savings/remaining balance, and time-to-target relative to Scenario 1 (Baseline).
- **`FR-SL-05`:** Display explicit assumptions, provenance, calculation formulas, and estimation caveats for every scenario.

---

## 6. Non-Functional Requirements (`NFR`)

- **Determinism:** Identical inputs produce bit-for-bit identical integer Rupiah and period counts across both modules.
- **Performance:** Client-side in-memory recalculation completes in `<16ms` on standard mobile and desktop browsers.
- **Accessibility:** WCAG 2.2 AA contrast, `>= 44×44px/dp` primary touch targets, full keyboard navigation, `aria-describedby` errors, accessible SVG chart `<title>`/`<desc>` + data tables, `prefers-reduced-motion`.
- **Language & Tone:** Calm, supportive, non-judgmental Indonesian copy; zero shame language; explicit estimate qualification (`perkiraan`, `estimasi`, `berdasarkan asumsi`).
- **Privacy & Security:** Zero real sync, zero external calls, zero admin access to individual records, under-18 consent alignment preserved.

---

## 7. MVP Boundaries, Assumptions & Unresolved Questions

### In Scope (EXEC-001 Design & Prototype)
- Complete product discovery, UX/UI specs, shared logical engine prototype (`What If?` + `Scenario Lab` max-3 comparison), and technical handoff inside `design/blueprint-v1.1/exec-001-what-if-scenario-lab/`.

### Out of Scope (Strictly Excluded)
- Production Flutter/Next.js/FastAPI/Supabase implementation, database migrations, new backend endpoints, dependencies, real bank/e-wallet connections, quiz features (`FR-19 REMOVED`), and roadmap changes.

### Assumptions & Unresolved Questions for Project Owner Review
1. **Persistence of Saved Scenarios (Future Production):** Should future MVP production keep What If? strictly ephemeral (stateless) while allowing users to save up to 3 named Scenario Lab drafts per period, or keep both ephemeral in Phase 1?
2. **Actual Data Snapshot Source:** When `DAILY_SUMMARY` days exist in the current period, the aggregate period total is known while per-category breakdown may be partial; should What If? default to overall period balance (`Data Aktual`) and require manual category assumption when `DAILY_SUMMARY` is present? *(Proposed: Yes — implemented this way in prototype.)*
3. **Time Unit Default:** Should time-to-target default to **Mingguan (`7 hari`)** for SMA/early-college students on weekly allowance or **Bulanan (`30 hari`)** with a unit toggle? *(Prototype supports switching `Mingguan` / `Bulanan` cleanly.)*
4. **Scenario Lab 7-Day `Rp500.000` Event Mode vs Multi-Scenario Comparison:** Blueprint v1.1 §3 describes an interactive 7-day `Rp500.000` allocation + unexpected event challenge, while `EXEC-001` prioritizes multi-scenario comparison (max 3). The prototype integrates the `Rp500.000 / 7 Hari` template directly into Scenario Lab's 3-scenario comparison (including an optional unexpected-expense stress toggle) so both Blueprint v1.1 and `EXEC-001` align seamlessly.
