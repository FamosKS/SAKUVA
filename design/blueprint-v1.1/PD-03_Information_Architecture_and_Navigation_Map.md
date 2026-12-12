# PD-03 — Information Architecture and Navigation Map
**Project:** SAKUVA — Smart Allowance & Personal Finance Intelligence for Young People  
**Authoritative Product Source:** [`docs/SAKUVA_Product_Innovation_Blueprint_v1.1.md`](file:///d:/Flutter/sakuva/docs/SAKUVA_Product_Innovation_Blueprint_v1.1.md) (§7.1–§7.3)  
**Authoritative Design Source:** [`docs/SAKUVA_Design_System_v1.0.md`](file:///d:/Flutter/sakuva/docs/SAKUVA_Design_System_v1.0.md) (§1.7, §2.6)  
**Visual Reference:** 6-Screen Mobile Reference (`Welcome`, `Beranda`, `Transaksi`, `Anggaran`, `Insight`, `Profil`)  
**Date:** `2026-12-02`

---

## 1. Navigation Strategy & Five-Tab Constraint

- **[Blueprint v1.1 §7.1] & Owner Directive §4:** Retain strictly **five** permanent mobile bottom-navigation tabs — **no sixth permanent tab**:
  1. **Beranda** (Home / Overview + contextual innovation entry points)
  2. **Transaksi** (Manual transaction log, quick add, daily check-in/tracking status)
  3. **Anggaran** (Category & period budgets, utilization progress, contextual What If? trigger)
  4. **Insight** (Behavior intelligence `Ritme Saku`, `Prediksi Saku`, **Financial Health Check**, and contextual link to **Financial Playground**)
  5. **Profil** (Account preferences, privacy/consent, and **Connected Financial Accounts** visual-only concept hub)
- **[Executor Proposal] Progressive Disclosure via `Financial Playground (FP-01)`:**
  - Rather than cramming all five innovation pillars onto `Beranda` or adding a 6th tab, **`Financial Playground (FP-01)`** organizes the three interactive learning/simulation pillars under one calm hub:
    - **Scenario Lab (`SL-01`–`SL-05`)**
    - **What If? (`WF-01`–`WF-04`)**
    - **Financial Learning Companion (`LC-01`–`LC-02`)**
  - **Financial Health Check (`FH-01`–`FH-04`)** naturally anchors inside **`Insight`** (alongside `Ritme Saku` and `Prediksi Saku`) with a summary shortcut card on **`Beranda`** so analytical intelligence stays grouped together.
  - **Connected Financial Accounts (`CA-01`–`CA-08` — Visual Concept Only)** naturally anchors inside **`Profil` -> Sumber Dana (Konsep)** with a clearly labeled illustrative source-overview drawer/link from **`Beranda`**, preventing unfinished/concept integrations from cluttering daily manual recording.
- **[Design System v1.0 §1.7 & §2.6] Responsive Web Mapping (Desktop `>=1024px`):**
  - Uses **`248px` persistent left sidebar + `64px` top bar + `12`-column responsive content grid** (max `1280px` centered).
  - Sidebar sections cleanly mirror the mobile mental model without introducing a second visual identity:
    - **Utama:** `Beranda`, `Transaksi`, `Anggaran`, `Insight`
    - **Eksplorasi & Belajar:** `Financial Health`, `Financial Playground` (`Scenario Lab`, `What If?`, `Panduan Belajar`)
    - **Akun & Sumber Dana:** `Profil`, `Sumber Dana (Konsep)`
  - *(Note: Admin portal conceptual analytics extensions from Blueprint §10 remain strictly aggregate-only, zero individual transactions, zero `Kuis` tab per `FR-19 REMOVED`.)*

---

## 2. Information Architecture Map (Mermaid)

```mermaid
flowchart TD
    APP["SAKUVA Mobile App (5-Tab Bottom Navigation)"]

    APP --> T1["Tab 1: Beranda"]
    APP --> T2["Tab 2: Transaksi"]
    APP --> T3["Tab 3: Anggaran"]
    APP --> T4["Tab 4: Insight"]
    APP --> T5["Tab 5: Profil"]

    T1 --> T1A["Saldo & Ringkasan Aktual"]
    T1 --> T1B["Quick Actions (Catat Keluar, Catat Masuk, Simulasi What If?, Playground)"]
    T1 --> T1C["Shortcut: Financial Health Check (FH-01)"]
    T1 --> T1D["Shortcut: Financial Playground (FP-01)"]
    T1 --> T1E["Illustrative Source Overview Link (CA-01 Konsep)"]

    T2 --> T2A["Riwayat Transaksi Aktual & Filter"]
    T2 --> T2B["Status Tracking Harian (COMPLETE / NO_SPENDING / SUMMARY)"]
    T2 --> T2C["Konsep Import Mutasi Link (CA-08 Konsep)"]

    T3 --> T3A["Anggaran Periode & Kategori"]
    T3 --> T3B["Contextual CTA: Uji Pembelian di What If? (WF-01)"]

    T4 --> T4A["Ritme Saku (Behavior Insights)"]
    T4 --> T4B["Prediksi Saku (SMA-7 Estimasi)"]
    T4 --> FH1["FH-01 Financial Health Overview"]
    FH1 --> FH2["FH-02 Health Score Explanation"]
    FH1 --> FH3["FH-03 Financial Indicators (5 Indikator)"]
    FH1 --> FH4["FH-04 Recommendations & Improvement Plan"]

    T1D --> FP1["FP-01 Financial Playground Hub"]
    T4 --> FP1

    FP1 --> SL1["SL-01 Scenario Selection"]
    SL1 --> SL2["SL-02 Scenario Intro (Rp500.000 / 7 Hari)"]
    SL2 --> SL3["SL-03 Budget Allocation"]
    SL3 --> SL4["SL-04 Unexpected Event & Adjustment"]
    SL4 --> SL5["SL-05 Scenario Result & Reflection"]
    SL5 -.->|"Contextual Recommendation"| LC2

    FP1 --> WF1["WF-01 What If Introduction"]
    WF1 --> WF2["WF-02 Purchase Simulation Input"]
    WF2 --> WF3["WF-03 Impact Analysis (Rp800rb -> Rp550rb)"]
    WF3 --> WF4["WF-04 Alternative Comparison & Reflection"]

    FP1 --> LC1["LC-01 Learning Home (7 Kategori)"]
    LC1 --> LC2["LC-02 Learning Detail & Reflection"]
    LC2 -.->|"EXCLUDED (FR-19 REMOVED)"| LCX["LC-03/LC-04 Quiz & Result — Future Concept Only"]

    T5 --> T5A["Preferensi Akun, Privasi & Persetujuan"]
    T5 --> CA1["CA-01 Connected Accounts (Konsep — Belum Tersedia)"]
    CA1 --> CA2["CA-02 Add Financial Source (Hybrid Concept)"]
    CA2 --> CA3["CA-03 Connection Consent (Mockup)"]
    CA3 --> CA4["CA-04 Account Authorization (Mockup — Zero PIN/OTP)"]
    CA1 --> CA5["CA-05 Sync Status (Mockup)"]
    CA1 --> CA6["CA-06 Account Details (Mockup)"]
    CA6 --> CA7["CA-07 Disconnect Account (Mockup)"]
    CA2 --> CA8["CA-08 Import Statement (Mockup — Zero Upload)"]
```

---

## 3. Complete Screen Inventory (`32` Screens Mapped)

### 3.1 Existing Core Baseline Screens (Contextual Anchors)
| Screen ID | Screen Name | Platform Anchor | Data Classification |
|---|---|---|---|
| `CORE-00` | Welcome / Onboarding Intro *(Ref Screenshot #1)* | Standalone pre-auth | Static brand onboarding |
| `CORE-01` | Beranda (Dashboard) | Tab 1 | **Aktual** (with distinct **Ilustrasi/Simulasi** shortcuts) |
| `CORE-02` | Transaksi & Tracking Harian | Tab 2 | **Aktual** |
| `CORE-03` | Anggaran Bulanan | Tab 3 | **Aktual + Batas Anggaran** |
| `CORE-04` | Insight (`Ritme Saku` + `Prediksi Saku`) | Tab 4 | **Aktual + Estimasi Proyeksi** |
| `CORE-05` | Profil & Keamanan | Tab 5 | **Profil + Consent** |

### 3.2 Blueprint v1.1 Innovation Screens (`26` Blueprint IDs)
| Screen ID | Screen Name `[Blueprint v1.1 §7.2]` | Pillar | Parent Anchor | Prototype Status |
|---|---|---|---|---|
| `FH-01` | Financial Health Overview | Pillar 01 | Tab 4 (`Insight`) & `Beranda` CTA | **Interactive (Illustrative Model)** |
| `FH-02` | Health Score Explanation | Pillar 01 | `FH-01` | **Interactive (Illustrative Model)** |
| `FH-03` | Financial Indicators | Pillar 01 | `FH-01` / `FH-02` | **Interactive (5 Indicators)** |
| `FH-04` | Recommendations & Improvement Plan | Pillar 01 | `FH-01` / `FH-03` | **Interactive (Actionable Plan)** |
| `FP-01` | Financial Playground | Hub (P02–P04) | `Beranda` CTA & `Insight` CTA | **Interactive Hub** |
| `SL-01` | Scenario Selection | Pillar 02 | `FP-01` | **Interactive** |
| `SL-02` | Scenario Introduction | Pillar 02 | `SL-01` | **Interactive** |
| `SL-03` | Budget Allocation (`Rp500.000` / 7 Hari) | Pillar 02 | `SL-02` | **Interactive (Live Rp Arithmetic)** |
| `SL-04` | Unexpected Event & Decision Adjustment | Pillar 02 | `SL-03` | **Interactive (Live Rebalancing)** |
| `SL-05` | Scenario Result & Financial Reflection | Pillar 02 | `SL-04` | **Interactive + Contextual Bridge to `LC-02`** |
| `WF-01` | What If Introduction | Pillar 03 | `FP-01`, `Beranda`, `Anggaran` | **Interactive** |
| `WF-02` | Purchase Simulation (`Rp800.000` / `Rp250.000`) | Pillar 03 | `WF-01` | **Interactive (Live Input & Validation)** |
| `WF-03` | Impact Analysis (`Rp550.000` Remaining) | Pillar 03 | `WF-02` | **Interactive (Live Chart & Budget Impact)** |
| `WF-04` | Alternative Comparison & Reflection | Pillar 03 | `WF-03` | **Interactive (3 Non-Judgmental Options)** |
| `LC-01` | Learning Home (7 Categories + Recommendations) | Pillar 04 | `FP-01` & `Insight` | **Interactive (Zero Quiz)** |
| `LC-02` | Learning Detail & Self-Reflection | Pillar 04 | `LC-01`, `SL-05`, `FH-04` | **Interactive (`read -> completed`, Zero Quiz)** |
| `LC-03` | Interactive Quiz | Pillar 04 | — | **EXCLUDED (`FR-19 REMOVED` — Future Concept Note Only)** |
| `LC-04` | Learning Result (Quiz Score) | Pillar 04 | — | **EXCLUDED (`FR-19 REMOVED` — Future Concept Note Only)** |
| `CA-01` | Connected Accounts & Unified Overview | Pillar 05 | Tab 5 (`Profil`) & `Beranda` link | **Visual-Only Mockup (`Konsep — Belum Tersedia`)** |
| `CA-02` | Add Financial Source (Hybrid Selection) | Pillar 05 | `CA-01` | **Visual-Only Mockup** |
| `CA-03` | Connection Consent | Pillar 05 | `CA-02` | **Visual-Only Mockup (Non-Operational)** |
| `CA-04` | Account Authorization | Pillar 05 | `CA-03` | **Visual-Only Mockup (Zero PIN/OTP/OAuth)** |
| `CA-05` | Sync Status | Pillar 05 | `CA-01` | **Visual-Only Mockup** |
| `CA-06` | Account Details | Pillar 05 | `CA-01` | **Visual-Only Mockup** |
| `CA-07` | Disconnect Account | Pillar 05 | `CA-06` | **Visual-Only Mockup (Non-Operational)** |
| `CA-08` | Import Statement | Pillar 05 | `CA-02` / `CA-01` | **Visual-Only Mockup (Zero File Upload/Parsing)** |

---

## 4. Primary & Secondary User Journeys

1. **Primary Exhibition Journey (`4–6 minutes`, Blueprint §12):**
   `Beranda` -> `FH-01` (check habits + Data Readiness) -> `FP-01` -> `SL-01`–`SL-05` (allocate `Rp500.000`, absorb surprise expense, reflect) -> `LC-02` (contextual lesson *"Bagaimana Menentukan Prioritas Pengeluaran?"*) -> `WF-01`–`WF-04` (simulate `Rp250.000` purchase on `Rp800.000`, compare alternatives) -> `Profil` -> `CA-01`–`CA-08` (demonstrate Hybrid Connection concept safely with `Konsep — Belum Tersedia` badges).
2. **Secondary Daily Pre-Purchase Journey (`<20 seconds`):**
   `Beranda` (Quick Action `Simulasi What If?`) or `Anggaran` -> `WF-02` -> `WF-03` -> `WF-04` -> Back to `Beranda` (zero actual balance change).
3. **Secondary Weekly Habit Check-In Journey:**
   `Insight` -> `FH-01` -> `FH-02` (Why this score? / Data completeness) -> `FH-03` (5 indicators) -> `FH-04` (pick 1 improvement step) -> `LC-02` or `Anggaran`.
4. **Secondary Account Source Clarity Journey (Conceptual Only):**
   `Profil` -> `CA-01` (inspect 6 illustrative account states + Unified Overview partial-data warning) -> `CA-06` (check provenance & transfer reconciliation) -> `CA-02` -> `CA-08` (preview CSV import concept).

---

## 5. Data Provenance Visual Separation Contract

To enforce Blueprint §9.3 and Design System v1.0 §0, every screen uses an explicit semantic context strip/badge:

| Data Kind | Visual Badge & Surface Treatment | Example Copy |
|---|---|---|
| **Aktual (Actual)** | Solid subtle chip (`bg-secondary`, `text-primary`) + solid line (`chart-actual` `#143D35`) | `Data Aktual · Periode Des 2026` |
| **Estimasi / Proyeksi (Forecast)** | Soft warning chip (`bg-warning-soft`, `text-warning-soft-foreground`) + dashed line (`chart-projection` `#A16207`) | `Proyeksi · Estimasi SMA-7` |
| **Simulasi / Hipotetis (Playground)** | Soft info chip (`bg-info-soft`, `text-info-soft-foreground`) + dashed container border + explicit banner | `Simulasi Hipotetis · Tidak Mengubah Saldo Aktual` |
| **Konsep / Ilustrasi (Connected Accounts / Unvalidated Model)** | Soft accent chip (`bg-accent`, `text-accent-foreground`) + persistent top notice | `Konsep — Belum Tersedia · Data Ilustrasi` |
