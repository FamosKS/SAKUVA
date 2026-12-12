# PD-04 — User Flow Diagrams
**Project:** SAKUVA — Smart Allowance & Personal Finance Intelligence for Young People  
**Authoritative Source:** [`docs/SAKUVA_Product_Innovation_Blueprint_v1.1.md`](file:///d:/Flutter/sakuva/docs/SAKUVA_Product_Innovation_Blueprint_v1.1.md) (§8.1–§8.5)  
**Date:** `2026-12-02`

---

## 1. Flow 01 — Financial Health Check (`FH-01` → `FH-04`)

Includes entry points, mandatory fail-closed **Data Readiness** branching, indicator inspection, and non-judgmental improvement planning. *(Model score strictly labeled illustrative until validated.)*

```mermaid
flowchart TD
    E1["Entry: Beranda CTA or Tab 4 Insight"] --> FH01["FH-01 Financial Health Overview"]
    FH01 --> DR{"Data Readiness Check"}
    DR -->|"SUFFICIENT (e.g. >=14 confirmed days)"| OK["Show Illustrative Score + Readiness Badge 'Data cukup'"]
    DR -->|"LIMITED (e.g. 5-13 confirmed days)"| LIM["Show Qualified Illustrative View + Badge 'Data terbatas' + Limitation Banner"]
    DR -->|"INSUFFICIENT (<5 confirmed days)"| INS["Withhold Total Score! Show Empty/Limitation State + CTA 'Lengkapi Tracking Harian'"]
    DR -->|"UNKNOWN (validity unverified)"| UNK["Withhold Total Score! State 'Status data belum terverifikasi' (Never treat as Rp0)"]

    OK --> FH02["FH-02 Health Score Explanation (Period, Basis, Completeness, Limitations)"]
    LIM --> FH02
    FH02 --> FH03["FH-03 Financial Indicators (5 Indicators + Individual Readiness)"]
    FH03 --> FH04["FH-04 Recommendations & Improvement Plan"]
    FH04 --> ACT1["Action: Buka Anggaran / Tracking Harian"]
    FH04 --> ACT2["Action: Pelajari di Learning Companion (LC-02)"]
    INS --> TRK["Redirect to Transaksi / Tracking Harian"]
```

**Edge & Error States Covered:**
- **Small allowance fairness:** Low Rupiah balance never triggers a negative score or judgmental wording.
- **Missing data (`UNKNOWN` / `INCOMPLETE`):** Explicitly excluded from denominator/averages and never coerced to `Rp0`.
- **Unvalidated model disclosure:** Persistent disclaimer banner (`Data Ilustrasi — Model skor memerlukan validasi sebelum implementasi produksi`).

---

## 2. Flow 02 — Scenario Lab (`SL-01` → `SL-05`)

Demonstrates Blueprint's flagship 7-day `Rp500.000` interactive simulation with unexpected-event adaptation and zero impact on real user records.

```mermaid
flowchart TD
    E2["Entry: Beranda / Insight -> FP-01 Financial Playground"] --> SL01["SL-01 Scenario Selection"]
    SL01 --> SL02["SL-02 Scenario Intro: Atur Uang Sakumu Selama 7 Hari (Modal Rp500.000)"]
    SL02 --> SL03["SL-03 Budget Allocation (Makanan, Transport, Kuliah, Hiburan, Tabungan)"]
    SL03 --> VAL{"Total Allocation == Rp500.000?"}
    VAL -->|"Over Rp500.000 (Error State)"| ERR1["Inline Validation: Kurangi alokasi sebesar RpX agar sesuai modal"]
    ERR1 --> SL03
    VAL -->|"Under Rp500.000 (Warning State)"| ERR2["Hint: Masih ada RpX belum dialokasikan (tambahkan ke Tabungan/pos lain)"]
    ERR2 --> SL03
    VAL -->|"Exact Rp500.000"| SL04["SL-04 Unexpected Event: Pengeluaran Mendadak Rp75.000 (Cetak & Jilid Tugas)"]
    SL04 --> ADJ["Decision Adjustment: Pilih sumber dana penyesuaian (Tabungan / Hiburan / Campuran)"]
    ADJ --> VAL2{"Penyesuaian menutup Rp75.000 tanpa membuat pos < Rp0?"}
    VAL2 -->|"No"| ERR3["Inline Guidance: Pastikan sumber penyesuaian cukup untuk Rp75.000"]
    ERR3 --> ADJ
    VAL2 -->|"Yes"| SL05["SL-05 Scenario Result & Financial Reflection"]
    SL05 --> REF["User picks 1 Reflection Takeaway (In-Memory Only)"]
    SL05 --> CTX["Contextual Bridge -> LC-02: Bagaimana Menentukan Prioritas Pengeluaran?"]
    SL05 --> RETRY["Coba Skenario Lagi (Reset In-Memory Simulation)"]
```

---

## 3. Flow 03 — What If? (`WF-01` → `WF-04`)

Demonstrates Blueprint's pre-purchase hypothetical calculator (`Rp800.000` - `Rp250.000` = `Rp550.000`) with strict separation from actual records.

```mermaid
flowchart TD
    E3["Entry: FP-01 / Beranda Quick Action / Anggaran CTA"] --> WF01["WF-01 What If Introduction (Banner: Simulasi Hipotetis)"]
    WF01 --> WF02["WF-02 Purchase Input (Saldo Simulasi Rp800.000, Barang, Kategori, Nominal Rp250.000)"]
    WF02 --> VWF{"Valid Integer Rupiah > 0?"}
    VWF -->|"Empty / <= 0 / Non-integer"| EWF["Inline Validation: Masukkan nominal bulat lebih dari Rp0"]
    EWF --> WF02
    VWF -->|"Amount > Simulation Balance"| OVR["Non-Judgmental Deficit Warning: Melebihi saldo simulasi sebesar RpX"]
    OVR --> WF03
    VWF -->|"Valid <= Balance"| WF03["WF-03 Impact Analysis (Sisa Rp550.000, % Saldo, Dampak Anggaran & Target Tabungan)"]
    WF03 --> WF04["WF-04 Alternative Comparison (Beli Sekarang vs Hemat Rp150rb vs Tunda 7 Hari)"]
    WF04 --> RWF["Reflection Selection: Keputusan Sementara (Tidak Disimpan ke Transaksi Aktual)"]
    RWF --> DONE["Return to FP-01 / Beranda (Saldo Aktual Tetap Utuh)"]
```

---

## 4. Flow 04 — Financial Learning Companion (`LC-01` → `LC-02`, Zero Quiz)

Honors Blueprint §8.4's contextual educational loop while strictly enforcing the Project Owner's binding **`FR-19 REMOVED` (zero quiz)** restriction.

```mermaid
flowchart TD
    E4["Entry: FP-01 / Insight / SL-05 / FH-04"] --> LC01["LC-01 Learning Home"]
    LC01 --> FILT["Filter 7 Blueprint Categories or Open Contextual Recommended Card"]
    FILT --> EMPTY{"Category has matching lessons?"}
    EMPTY -->|"Empty Filter"| ELC["Empty State: Belum ada materi untuk filter ini + Reset Filter"]
    EMPTY -->|"Has Lessons"| LC02["LC-02 Learning Detail (Penjelasan, Ilustrasi Contoh, Checklist Praktis)"]
    LC02 --> REF4["Non-Graded Learning Reflection Prompt (No Quiz / No Scoring Gate)"]
    REF4 --> COMP["Tandai Selesai (read -> completed in-memory preview)"]
    COMP --> NEXT["Next Contextual Action: Coba di What If? / Scenario Lab / Anggaran"]
    LC02 -.->|"EXCLUDED PER FR-19"| EXQ["LC-03 Quiz & LC-04 Score — NOT IMPLEMENTED (Future Concept Only)"]
```

---

## 5. Flow 05 — Connected Financial Accounts (`CA-01` → `CA-08` — Visual-Only Demonstration)

**GOVERNANCE BOUNDARY:** Every transition below is **visual mockup navigation only**. Zero real bank/e-wallet connections, zero OAuth, zero PIN/OTP/credential fields, zero file uploads/parsing, and zero backend calls exist.

```mermaid
flowchart TD
    E5["Entry: Tab 5 Profil -> Sumber Dana (Konsep) or Beranda Source Link"] --> CA01["CA-01 Connected Accounts (Banner: Konsep — Belum Tersedia · Data Ilustrasi)"]
    CA01 --> STATE["Inspect 6 Illustrative States: Connected, Manual, Import-Based, Disconnected, Sync Failed, Auth Expired"]
    CA01 --> CA02["CA-02 Add Financial Source (Hybrid Connection Concept)"]
    CA01 --> CA05["CA-05 Sync Status (Fictional Logs, Failed Sync != Rp0)"]
    CA01 --> CA06["CA-06 Account Details (Provenance & Transfer Reconciliation Note)"]

    CA02 --> M1["Option A: Catat Manual (Active Core SAKUVA Path)"]
    CA02 --> CA08["Option B: CA-08 Import Statement (Static Mockup — Zero File Upload)"]
    CA02 --> CA03["Option C: CA-03 Connection Consent (Mockup — Read-Only, 18+/Wali Notice)"]

    CA03 --> CA04["CA-04 Account Authorization (Mockup — Fictional Bank Nusantara, Zero PIN/OTP)"]
    CA04 -->|"Back / Concept Notice Only"| CA01

    CA06 --> CA07["CA-07 Disconnect Account (Mockup — Non-Operational Confirmation Preview)"]
    CA07 -->|"Back to Mockup"| CA01
```
