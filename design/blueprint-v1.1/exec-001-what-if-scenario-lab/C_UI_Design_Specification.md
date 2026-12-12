# Deliverable C — UI Design Specification (What If? & Scenario Lab)
**Execution ID:** `SAKUVA-INNOVATION-EXEC-001`  
**Authoritative Design System:** [`docs/SAKUVA_Design_System_v1.0.md`](file:///d:/Flutter/sakuva/docs/SAKUVA_Design_System_v1.0.md)  
**Visual Layout Reference:** 6-Screen Mobile Reference (`media_1796223399372_70d53865.jpg`)  
**Date:** `2026-12-02`

---

## 1. Visual Identity & Semantic Tokens

Every UI surface uses SAKUVA's locked brand anchors mapped strictly through Design System v1.0 semantic tokens (Light mode primary; Dark mode overrides supported):

| Semantic Role | Light HEX | Usage in What If? & Scenario Lab |
|---|---:|---|
| `brand-primary` / `primary` | `#143D35` | Dominant CTA buttons (`Simulasikan`, `Bandingkan di Scenario Lab`), active pills, baseline chart series (`chart-actual`) |
| `brand-secondary` | `#64D8A3` | Dark-mode primary CTA, inverse-header focus ring (`#64D8A3` on `#143D35`), subtle positive accents |
| `brand-accent` / `accent` | `#F2B95E` / `#FFF2D8` | Cautious highlight pills (`Data Aktual Belum Lengkap`, `Konsep`), secondary contrast surface (`#4A3510` ink) |
| `brand-ink` / `foreground` | `#172B27` | Primary headings, labels, and tabular Rupiah values (`14.06:1` on `#F7F9F7`) |
| `background` | `#F7F9F7` | Main app canvas |
| `surface` / `card` | `#FFFFFF` | Flat cards with `1px solid #DFE8E2`, `16px` radius, **zero permanent shadow, zero glassmorphism** |
| `info-soft` / `info-soft-fg` | `#EFF6FF` / `#1849A9` | **Hasil Simulasi (Estimasi)** banners, dashed simulation result frames (`1.5px dashed #175CD3`) |
| `warning-soft` / `warning-soft-fg` | `#FFF6E5` / `#7C3E00` | **Asumsi Pengguna** pills, `DAILY_SUMMARY` / `INCOMPLETE` disclosures, projected/dashed bars (`#A16207`) |
| `success-soft` / `success-soft-fg` | `#EAF7EF` / `#14532D` | Positive savings deltas (`+Rp150.000 lebih hemat`), target-reached chips |
| `danger-soft` / `danger` | `#FEECEB` / `#B42318` | Validation errors, deficit purchase warnings (`#8A1C13` text on `#FEECEB`) |

---

## 2. Shared Design Component System

1. **`ProvenanceTriadBar` (Actual vs Assumption vs Estimate Distinction):**
   - Compact 3-badge legend & live status header rendered at the top of both What If? and Scenario Lab:
     - `Data Aktual` (`bg-secondary`, `text-primary`) — read-only period snapshot
     - `Asumsi Pengguna` (`bg-warning-soft`, `text-warning-soft-foreground`) — editable user overrides
     - `Hasil Estimasi` (`bg-info-soft`, `text-info-soft-foreground`) — calculated simulation output
2. **`TrackingStatusGuardPanel`:**
   - Displays current period's tracking status (`COMPLETE`, `NO_SPENDING`, `DAILY_SUMMARY`, `INCOMPLETE`, `UNKNOWN`) with clear Indonesian guidance:
     - `COMPLETE` / `NO_SPENDING`: allows one-tap `"Gunakan Data Aktual"` or custom override.
     - `DAILY_SUMMARY`: locks summary total as read-only and marks category breakdown as `"Asumsi Pengguna"`.
     - `INCOMPLETE` / `UNKNOWN`: warns that missing days are never `Rp0` and explicitly routes inputs into `"Asumsi Pengguna"`.
3. **`RupiahInputField` (`>= 48px` height, `1px solid #71877B` border):**
   - Label always positioned above input; leading `Rp` prefix; `inputmode="numeric"`; `font-variant-numeric: tabular-nums lining-nums`; quick-adjust chips (`44px` min height); inline `aria-describedby` error slot.
4. **`EstimateSummaryCard` (Dashed Simulation Frame):**
   - `1.5px dashed var(--info)` border, clear `"Estimasi Simulasi"` pill, primary tabular metric (`H1/H2`), comparison delta badge (`+Rp` / `-Rp` + `%`), and footnote `"Tidak mengubah saldo atau transaksi aktual."`
5. **`ScenarioComparisonCard` & `DeltaBadge` (Scenario Lab Max-3):**
   - Equal-width comparison card (stacked on mobile, 2–3 columns on desktop) displaying: Scenario Title + `Baseline` / `Skenario #2` / `Skenario #3` badge, 3 aligned tabular KPIs (`Total Pengeluaran`, `Sisa / Tabungan Bersih`, `Estimasi Waktu Target`), explicit delta vs Scenario 1 (`Lebih hemat Rp150.000`, `Lebih cepat 2 bulan`), and `Edit` / `Duplikat` / `Hapus` controls (`>= 44px`).
6. **`AssumptionDisclosurePanel` (`<details>`):**
   - Progressive disclosure keeping main screens airy while giving 1-click transparency into exact input assumptions, integer-Rupiah formula, tracking-status caveat, and non-advisory disclaimer.

---

## 3. High-Fidelity Screen Specifications

### 3.1 Priority 1 — What If? High-Fidelity Screens (`WF-S1`–`WF-S4`)
- **Top Focus Mode Tabs (`44px+` pills):** `Pembelian Terencana` | `Target & Waktu Tabungan` | `Kurangi Pengeluaran` | `Simulasi Gabungan (Semua Asumsi)`.
- **Left/Top Input Column:** Clean single-card form (avoiding nested card-inside-card clutter) with integer Rupiah fields, quick presets (`Rp50.000`, `Rp150.000`, `Rp250.000`, `Rp500.000`), time-unit toggle (`Bulanan` / `Mingguan`), and `"Reset ke Nilai Default"`.
- **Right/Bottom Result Column:**
  - **KPI Trio:** `Saldo Setelah Simulasi` (e.g., `Rp550.000`), `Total Penghematan / Tabungan per Periode`, and `Estimasi Waktu Mencapai Target` (e.g., `6 bulan`).
  - **Accessible SVG Comparison Bar:** Solid `#143D35` baseline bar vs dashed/tinted `#175CD3` / `#A16207` simulated bar + legend + concise accessible summary table.
  - **Contextual Action Strip:** `"Kirim Asumsi Ini ke Scenario Lab (Bandingkan)"` — carries the exact What If? parameters straight into Scenario Lab as a comparable scenario!

### 3.2 Priority 2 — Scenario Lab High-Fidelity Screens (`SL-S1`–`SL-S4`)
- **Template Strip (`3` Guided Templates):**
  1. `Atur Uang Saku 7 Hari (Rp500.000)` *(aligns with Blueprint v1.1 flagship exhibition scenario, including optional `Rp75.000` unexpected-expense toggle)*
  2. `Kejar Target Tabungan Semester (Rp1.200.000)` *(compares Baseline vs Hemat Jajan vs Tunda Belanja)*
  3. `Pembelian Terencana vs Hemat Rutin (Rp800.000)` *(bridges directly from What If?)*
- **Scenario Header Strip:** Counter badge `2 / 3 Skenario` (or `3 / 3 Skenario · Batas Maksimal`), `+ Tambah Skenario` button (disabled with clear tooltip/helper text at `3`).
- **Focused Scenario Editor (Progressive Disclosure):** Only 1 selected scenario's editor is expanded at a time so users never face 18 simultaneous inputs; shows 5 concise integer-Rupiah fields + optional `"Kejadian Tak Terduga"` toggle.
- **Comparison Matrix + Grouped SVG Bar Chart:** Compares all active scenarios (`1–3`) side-by-side on Total Pengeluaran, Sisa Saldo / Tabungan Bersih, Dampak Target Tabungan, and Estimasi Waktu Target, with non-judgmental comparison insight text and expandable Assumptions per scenario.

---

## 4. Responsive Considerations

| Breakpoint | Layout Behavior |
|---|---|
| **Mobile (`360–639px`, tested at `390px`)** | Single-column stack; 5-tab bottom navigation (`Beranda`, `Transaksi`, `Anggaran`, `Insight`, `Profil`); What If? stacks Input -> Results; Scenario Lab stacks compact Scenario Cards + scrollable accessible comparison table (`overflow-x: auto` strictly on table wrapper, `0px` page overflow). |
| **Tablet (`640–1023px`)** | 2-column KPI & template grid; collapsible navigation header. |
| **Desktop (`>=1024px`, tested at `1280px`)** | `248px` persistent left sidebar + `64px` top bar + `12`-column grid: What If? uses `5+7` split workspace (live inputs left, live results right); Scenario Lab renders up to `3` equal comparison columns (`4+4+4`) side-by-side. |

---

## 5. Indonesian Supportive Microcopy Catalog

| Context | Approved SAKUVA Copy (Non-Judgmental, Qualified) | Prohibited Copy |
|---|---|---|
| **Simulation Guard** | *"Simulasi Hipotetis — Hasil berupa estimasi berdasarkan asumsi dan tidak mengubah saldo atau transaksi aktualmu."* | *"Saldo barumu sekarang Rp550.000"* |
| **Deficit Warning** | *"Pembelian ini melebihi saldo simulasi sebesar RpX. Coba kurangi nominal, tunda sementara, atau sesuaikan pos lain."* | *"Kamu boros! Uangmu tidak cukup."* |
| **Expense Reduction** | *"Mengurangi pos Hiburan sebesar Rp75.000/bulan berpotensi menambah tabungan Rp225.000 dalam 3 bulan."* | *"Kamu wajib berhenti jajan!"* |
| **Zero Contribution** | *"Dengan kontribusi Rp0/periode, waktu pencapaian target belum dapat diperkirakan. Coba sisihkan nominal kecil secara bertahap."* | *"Kamu gagal menabung."* |
| **`UNKNOWN` / `INCOMPLETE`** | *"Catatan periode ini belum lengkap. Hari yang belum dicatat tidak dianggap Rp0—gunakan Asumsi Pengguna untuk melanjutkan simulasi."* | *"Pengeluaranmu bulan ini Rp0."* |
| **`DAILY_SUMMARY`** | *"Periode ini memakai Ringkasan Harian (baca-saja). Total periode dipakai sebagai acuan; rincian kategori menggunakan asumsi manual."* | *"Ubah transaksi ringkasan harian"* |
| **Max 3 Scenarios** | *"Maksimal 3 skenario dapat dibandingkan sekaligus agar selisihnya tetap jernih dan mudah dipahami."* | *"Error: limit exceeded"* |
