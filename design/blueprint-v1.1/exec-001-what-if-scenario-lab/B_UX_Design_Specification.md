# Deliverable B — UX Design Specification (What If? & Scenario Lab)
**Execution ID:** `SAKUVA-INNOVATION-EXEC-001`  
**Authoritative References:** [`docs/SAKUVA_Product_Innovation_Blueprint_v1.1.md`](file:///d:/Flutter/sakuva/docs/SAKUVA_Product_Innovation_Blueprint_v1.1.md), [`docs/SAKUVA_Design_System_v1.0.md`](file:///d:/Flutter/sakuva/docs/SAKUVA_Design_System_v1.0.md)  
**Date:** `2026-12-02`

---

## 1. Information Architecture

Retains SAKUVA's 5-tab mobile navigation (`Beranda`, `Transaksi`, `Anggaran`, `Insight`, `Profil` — zero 6th permanent tab) and desktop `248px` sidebar + `64px` top bar. Both simulation products are accessed cleanly through **`Financial Playground`** or direct contextual CTAs from `Beranda`, `Anggaran`, and `Insight`:

```mermaid
flowchart TD
    NAV["SAKUVA Navigation (Mobile 5-Tab / Web 248px Sidebar)"]
    NAV --> B["Beranda (Data Aktual)"]
    NAV --> A["Anggaran (Batas Kategori)"]
    NAV --> I["Insight (Ritme & Prediksi)"]

    B -->|"Quick CTA"| WF["Priority 1: What If? (Simulasi Keputusan Tunggal)"]
    A -->|"Contextual CTA"| WF
    I -->|"Contextual CTA"| SL["Priority 2: Scenario Lab (Bandingkan Maks. 3 Skenario)"]
    B -->|"Hub CTA"| HUB["Financial Playground"]
    HUB --> WF
    HUB --> SL

    WF --> WF_MODE["Pilih Fokus Simulasi (Tab Mode)"]
    WF_MODE --> WF1["1. Belanja Terencana (Rp800rb -> Rp550rb)"]
    WF_MODE --> WF2["2. Target & Waktu Menabung"]
    WF_MODE --> WF3["3. Kurangi Pengeluaran Rutin"]
    WF_MODE --> WF4["4. Ubah Asumsi & Status Data Aktual"]

    WF1 & WF2 & WF3 & WF4 --> ENG["Shared Logical Simulation Engine (Input -> Validasi -> Simulasi -> Hasil Estimasi)"]
    ENG --> WF_RES["Hasil Estimasi + Penjelasan Asumsi + Aksi Lanjut ke Scenario Lab"]

    SL --> SL1["1. Pilih Template Eksperimen Terpandu"]
    SL1 --> SL2["2. Daftar & Editor Skenario (1–3 Skenario, Progressive Disclosure)"]
    SL2 --> ENG
    ENG --> SL3["3. Matriks Perbandingan Sisi-ke-Sisi (Tabungan, Pengeluaran, Target)"]
    SL3 --> SL4["4. Panel Penjelasan Asumsi & Keterbatasan per Skenario"]
```

---

## 2. User Flow Diagrams

### 2.1 Shared Engine & Data-Status Branching Flow
```mermaid
flowchart TD
    S["Start Simulation (What If? or Scenario Lab)"] --> CHK{"Cek Status Data Aktual Periode"}
    CHK -->|"COMPLETE / NO_SPENDING"| ACT["Tampilkan Snapshot Data Aktual (Read-Only) + Izinkan Override ke Asumsi Pengguna"]
    CHK -->|"DAILY_SUMMARY"| SUM["Tampilkan Total Periode Read-Only (Ringkasan Saja) + Peringatan Rincian Kategori Memakai Asumsi"]
    CHK -->|"INCOMPLETE / UNKNOWN"| INC["JANGAN Anggap Rp0! Tampilkan Banner Keterbatasan + Wajibkan Asumsi Manual Berlabel"]

    ACT & SUM & INC --> INP["User Input (Integer Rupiah, Kategori, Target, Penghematan)"]
    INP --> VAL{"Validasi Deterministik"}
    VAL -->|"Invalid (Negatif / Non-Integer / Penghematan > Pos)"| ERR["Inline Error (aria-describedby) — Tahan Recalc Tidak Valid"]
    ERR --> INP
    VAL -->|"Valid"| SIM["Jalankan Shared Logical Engine (runSimulation / compareScenarios)"]
    SIM --> RES["Tampilkan Hasil Estimasi + Badge Provenance + Rumus & Asumsi (Saldo Aktual Tetap Utuh)"]
```

### 2.2 Scenario Lab Max-3 Lifecycle Flow
```mermaid
flowchart TD
    TPL["Pilih Template (7 Hari Rp500rb / Target Semester / Hemat vs Belanja)"] --> LOAD["Muat 2 Skenario Awal (Baseline + Alternatif)"]
    LOAD --> ACT{"Aksi Pengguna"}
    ACT -->|"Tambah Skenario (count < 3)"| ADD["Buat Skenario #3 (Dari Duplikat atau Kosong Terpandu)"]
    ACT -->|"Tambah Skenario (count == 3)"| CAP["Tombol Non-Aktif + Info Ramah: Maksimal 3 skenario agar perbandingan tetap jernih"]
    ACT -->|"Edit Skenario"| ED["Buka Panel Edit Ringkas (Progressive Disclosure) -> Live Recalc"]
    ACT -->|"Hapus Skenario (count > 1)"| DEL["Hapus dari Memori Sesi (Minimal 1 Skenario Tersisa)"]
    ADD & ED & DEL --> CMP["Perbarui Tabel & Grafik Perbandingan Sisi-ke-Sisi + Selisih vs Baseline"]
```

---

## 3. Screen Inventory (`EXEC-001`)

| Screen ID | Product | Screen / View Name | Primary Purpose |
|---|---|---|---|
| `EX-01` | Shared Context | **Ringkasan Data Aktual & Konteks Tracking** *(Banner + Status Switcher in Prototype)* | Clearly shows read-only actual snapshot & tracking status (`COMPLETE`, `NO_SPENDING`, `DAILY_SUMMARY`, `INCOMPLETE`, `UNKNOWN`) before any simulation. |
| `WF-S1` | **Priority 1: What If?** | **Simulasi Pembelian Terencana** | Test planned purchase impact (`Rp800.000 - Rp250.000 = Rp550.000`), category budget % impact, and non-judgmental alternatives. |
| `WF-S2` | **Priority 1: What If?** | **Simulasi Target & Estimasi Waktu Menabung** | Calculate savings gap, progress %, and deterministic ceiling periods to reach a savings target. |
| `WF-S3` | **Priority 1: What If?** | **Simulasi Pengurangan Pengeluaran** | Test trimming a recurring expense category and see cumulative savings gain + faster target timeline. |
| `WF-S4` | **Priority 1: What If?** | **Panel Asumsi & Penjelasan Hasil (Shared Detail)** | Displays `Data Aktual` vs `Asumsi Pengguna` vs `Hasil Estimasi`, exact formula, and CTA `"Bandingkan di Scenario Lab"`. |
| `SL-S1` | **Priority 2: Scenario Lab** | **Pilihan Template Eksperimen** | 3 guided templates preventing blank-slate paralysis. |
| `SL-S2` | **Priority 2: Scenario Lab** | **Editor Skenario Terpandu (Progressive Disclosure)** | Clean collapsible/focused editor for 1–3 scenarios (core levers visible first; optional stress event/advanced assumptions tucked one level deeper). |
| `SL-S3` | **Priority 2: Scenario Lab** | **Matriks Perbandingan Skenario (Maks. 3)** | Side-by-side comparison of Total Pengeluaran, Sisa/Tabungan Bersih, Estimasi Waktu Target, and delta badges vs Baseline. |
| `SL-S4` | **Priority 2: Scenario Lab** | **Penjelasan Asumsi & Keterbatasan per Skenario** | Transparent per-scenario provenance, calculation basis, and non-prescriptive takeaway summary. |

---

## 4. Layout Wireframes (Mobile `390px` & Desktop `1280px`)

### 4.1 What If? Wireframe (`WF-S1`–`WF-S4`)
```text
MOBILE (390px — Single Column)                DESKTOP (1280px — 248px Sidebar + 12-Col Split)
+------------------------------------+        +----------+--------------------------------------------------+
| [<-] What If?        [ESTIMASI]    |        | SAKUVA   | What If? · Simulasi Keputusan Tunggal [ESTIMASI] |
+------------------------------------+        | Sidebar  +--------------------------------------------------+
| [i] Simulasi Hipotetis · Saldo     |        | 248px    | [Banner: Actual vs Asumsi vs Estimasi + Status]  |
|     Aktual Tidak Berubah           |        |          +------------------------+-------------------------+
| [Status Data: COMPLETE | SUMMARY | |        | > WhatIf | INPUT & ASUMSI (5 col) | HASIL ESTIMASI (7 col)  |
|  INCOMPLETE | UNKNOWN]             |        |   ScenLab| [Mode Tabs: Belanja |  | Saldo Awal -> Simulasi  |
+------------------------------------+        |   Shared |  Target | Hemat]       | Rp800.000 -> Rp550.000  |
| [Belanja] [Target] [Hemat]         |        |          | - Saldo/Modal (Rp)     | [SVG Bar + Data Table]  |
+------------------------------------+        |          | - Pembelian (Rp)       | Estimasi Waktu Target:  |
| INPUT & ASUMSI PENGGUNA            |        |          | - Target Tabungan (Rp) | 6 bulan (Rp150rb/bln)   |
| Saldo Simulasi: [Rp 800.000    ]   |        |          | - Kontribusi/Bln (Rp)  |                         |
| Pembelian:      [Rp 250.000    ]   |        |          | - Penghematan (Rp)     | [v] Penjelasan Rumus &  |
| Penghematan:    [Rp  50.000    ]   |        |          | [Inline Validation]    |     Asumsi Digunakan    |
+------------------------------------+        |          | [Reset ke Data Aktual] | [Bandingkan di Scenario |
| HASIL SIMULASI (ESTIMASI)          |        |          |                        |  Lab ->]                |
| Sisa Simulasi: Rp550.000 (-31%)    |        +----------+------------------------+-------------------------+
| Waktu Target:  6 bulan             |
| [v] Penjelasan Asumsi & Batasan    |
| [Bandingkan di Scenario Lab ->]    |
+------------------------------------+
```

### 4.2 Scenario Lab Wireframe (`SL-S1`–`SL-S4`)
```text
MOBILE (390px)                                DESKTOP (1280px — 248px Sidebar + 12-Col Grid)
+------------------------------------+        +----------+--------------------------------------------------+
| [<-] Scenario Lab   [2/3 SKENARIO] |        | Sidebar  | Scenario Lab · Bandingkan Maks. 3 Skenario [2/3] |
+------------------------------------+        | 248px    +--------------------------------------------------+
| Template: [7 Hari 500rb][Target]   |        |          | [Template Picker: 7 Hari Rp500rb | Target | Hemat]|
+------------------------------------+        |          +--------------------------------------------------+
| Skenario Aktif (2/3)  [+ Tambah]   |        |          | COMPARISON MATRIX (Up to 3 Equal Columns)        |
| [Edit: Skenario A (Baseline) v]    |        |          | +--------------+ +--------------+ +------------+ |
| [Edit: Skenario B (Hemat)    v]    |        |          | | Skenario A   | | Skenario B   | | Skenario C | |
+------------------------------------+        |          | | Baseline     | | Hemat Jajan  | | Tunda Beli | |
| PERBANDINGAN HASIL (ESTIMASI)      |        |          | | Keluar: ...  | | Delta: -Rp.. | | Delta: ... | |
| [SVG Grouped Bar Chart + Table]    |        |          | | Tabung: ...  | | Delta: +Rp.. | | Delta: ... | |
| Metrik | A (Base) | B (Delta)      |        |          | | Target: 6bln | | 4bln (-2bln) | | 5bln       | |
| Keluar | Rp...    | -Rp...         |        |          | | [Edit] [x]   | | [Edit] [x]   | | [Edit] [x] | |
| Tabung | Rp...    | +Rp...         |        |          | +--------------+ +--------------+ +------------+ |
| Target | 6 bln    | 4 bln (-2 bln) |        |          | [Accessible Comparison Table + Assumptions Panel]|
+------------------------------------+        +----------+--------------------------------------------------+
```

---

## 5. Interaction Specifications, Error States & Empty States

| State / Interaction | Trigger | Visual & Behavioral Response |
|---|---|---|
| **Live Recalculation** | User edits any valid integer Rupiah field or clicks a quick-adjust chip | Shared engine validates & recalculates immediately (`<16ms`), updating KPIs, SVG chart, delta badges, and explanation text without page reload. |
| **Negative / Non-Integer Validation Error** | User enters `< 0`, decimal (`12.5`), or empty required numeric field | Input border turns `danger` (`#B42318`), inline corrective text appears below via `aria-describedby` (`"Masukkan nominal bulat (integer Rupiah) minimal Rp0"`), and last valid result is paused with an error banner rather than displaying `NaN`. |
| **Expense Reduction > Expense Baseline** | User enters reduction larger than current recurring expense | Validation stops illogical negative spending (`"Pengurangan pengeluaran tidak dapat melebihi pengeluaran rutin RpX"`). |
| **Zero-Contribution Target State** | User sets savings target `> current savings`, but periodic contribution `== Rp0` | Displays calm empty/limitation state: `"Belum dapat diperkirakan (kontribusi Rp0/periode)"` + suggestion `"Tambahkan kontribusi rutin atau pengurangan pengeluaran untuk melihat estimasi waktu."` (never divides by zero or displays `Infinity`). |
| **Target Already Reached State** | `current_savings >= savings_target` | Displays positive badge `"Target sudah terpenuhi dalam asumsi saat ini (0 periode tersisa)"`. |
| **Deficit Purchase Warning** | `planned_purchase > available_balance` | Non-judgmental `warning`/`danger-soft` panel: `"Pembelian hipotetis ini melebihi saldo simulasi sebesar RpX. Coba kurangi nominal, tambah penghematan, atau tunda pembelian."` |
| **Tracking `UNKNOWN` / `INCOMPLETE` State** | Simulated/actual tracking status is `UNKNOWN` or `INCOMPLETE` | Prominent notice: `"Data aktual periode ini belum lengkap (UNKNOWN/INCOMPLETE). SAKUVA tidak menganggap hari kosong sebagai Rp0—silakan isi Asumsi Pengguna di bawah."` |
| **Tracking `DAILY_SUMMARY` State** | Tracking includes `DAILY_SUMMARY` | Read-only notice: `"Periode memuat Ringkasan Harian (DAILY_SUMMARY, baca-saja). Total periode digunakan sebagai referensi, sedangkan pengurangan per kategori menggunakan Asumsi Pengguna."` |
| **Scenario Lab Max-3 Cap** | User already has `3` scenarios and attempts to add another | `+ Tambah Skenario` button becomes `disabled` with helper text `"Batas maksimal 3 skenario tercapai agar perbandingan tetap mudah dibaca. Edit atau hapus salah satu skenario untuk mencoba variasi lain."` |
| **Scenario Lab Min-1 Floor** | Only `1` scenario remains | `Hapus` button is disabled on the last remaining scenario so the workspace never breaks into an unusable empty state. |

---

## 6. Accessibility Considerations (WCAG 2.2 AA & Android)

- **Color Contrast:** All text/background pairs inherit `SAKUVA Design System v1.0` contrast-verified tokens (`>= 4.5:1` body, `>= 3:1` controls/inputs using `#71877B`, `5.23:1` focus ring `#237A5D`).
- **Touch Targets:** Minimum `44×44px/dp` on every tab, chip, stepper, input (`48px`), button, and disclosure trigger.
- **No Color-Only Meaning:** Positive/negative deltas always carry explicit sign (`+Rp`, `-Rp`), directional text (`lebih hemat`, `lebih cepat 2 bulan`), and semantic badge labels.
- **Keyboard & Screen Readers:** Full Tab/Enter/Space operation, skip link to `#main-content`, `aria-live="polite"` result announcements, `aria-describedby` form errors, and SVG `<title>`/`<desc>` paired with visible tabular summaries.
- **Reduced Motion:** `@media (prefers-reduced-motion: reduce)` suppresses non-essential transitions; numerical updates never spin/roll.
