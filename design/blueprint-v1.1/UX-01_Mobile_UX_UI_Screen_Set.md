# UX-01 — Mobile UX/UI Screen Set Specification
**Project:** SAKUVA — Smart Allowance & Personal Finance Intelligence for Young People  
**Visual Baseline:** [`docs/SAKUVA_Design_System_v1.0.md`](file:///d:/Flutter/sakuva/docs/SAKUVA_Design_System_v1.0.md) (authoritative) + 6-screen Mobile Reference (`media_1796223399372_70d53865.jpg`)  
**Product Scope:** [`docs/SAKUVA_Product_Innovation_Blueprint_v1.1.md`](file:///d:/Flutter/sakuva/docs/SAKUVA_Product_Innovation_Blueprint_v1.1.md)  
**Target Viewport:** Mobile-first `390×844` (scales cleanly `360px`–`430px`, 4-column grid, `16px` gutters, `16px` horizontal padding)  
**Date:** `2026-12-02`

---

## 1. Visual Governance Applied From Design System v1.0 & Screenshot Reference

| Visual Dimension | Rule Applied | Provenance |
|---|---|---|
| **Primary Theme** | Light mode (`#F7F9F7` canvas, `#FFFFFF` cards, `#143D35` Deep Forest hero/primary, `#172B27` ink, `#DFE8E2` 1px border). | `[Design System v1.0 §1.2]` |
| **Surface Restraint** | Standard cards use `1px solid #DFE8E2`, `16px` radius, `20px` padding, **no permanent shadow, no glassmorphism** (overriding Figma `"Clean glass"` frame subtitle). | `[Design System v1.0 §0, §1.8, §2.3]` |
| **Typography & Numbers** | `Plus Jakarta Sans` (`400/500/600/700`), sentence case, Indonesian integer Rupiah (`Rp500.000`), `font-variant-numeric: tabular-nums lining-nums`. | `[Design System v1.0 §1.6]` |
| **Bottom Navigation** | Strictly **5 permanent tabs** (`Beranda`, `Transaksi`, `Anggaran`, `Insight`, `Profil`), `44×44dp+` touch targets, soft `#E2F6EB` selected pill + `#143D35` active icon/label. | `[Blueprint v1.1 §7.1]` + `[Screenshot Ref]` |
| **Data Separation** | Actual vs Projection vs Simulation vs Concept badges visible on every financial screen; never use color alone. | `[Blueprint v1.1 §9.3]` + `[Design System v1.0 §2.7]` |

---

## 2. Core Baseline Anchor Screens (Adapted From 6-Screen Reference)

1. **`CORE-01` Beranda (Tab 1):**
   - Greeting header (`Halo, Pengguna Demo` + SAKUVA brand mark + period chip `Des 2026`).
   - Deep Forest (`#143D35`) **Saldo Tersedia (Data Aktual)** hero panel (`24px` radius) with subtle income/expense split inside (`Masuk` / `Keluar` — clearly labeled `Data Aktual`) and compact link `Ringkasan Sumber Dana (Konsep)` -> `CA-01`.
   - 2×2 Quick Actions (`44dp+` height): `Catat Keluar`, `Catat Masuk`, `Simulasi What If?` (-> `WF-01`), `Playground` (-> `FP-01`).
   - **Financial Health Check Summary Card** (`FH-01` shortcut) showing Data Readiness chip + illustrative indicator preview.
   - Compact **Ritme Saku** bar summary & latest transactions preview.
2. **`CORE-02` Transaksi (Tab 2):**
   - Period filter + filter chips (`Semua`, `Pemasukan`, `Pengeluaran`), daily tracking status strip (`COMPLETE`, `NO_SPENDING`, `DAILY_SUMMARY`, `INCOMPLETE`), grouped chronological list with source provenance tag (`Manual`), and non-operational shortcut `Import Mutasi (Konsep)` -> `CA-08`.
3. **`CORE-03` Anggaran (Tab 3):**
   - Period total utilization bar (amount + budget + `%` text, never color alone), category budget rows (`Makanan`, `Transportasi`, `Hiburan`), and contextual CTA `Uji pembelian sebelum bayar di What If?` -> `WF-01`.
4. **`CORE-04` Insight (Tab 4):**
   - Segmented top overview linking **Financial Health Check (`FH-01`)**, **Prediksi Saku (`Proyeksi SMA-7`, dashed amber line vs solid forest actual line + `as_of_date` + data quality)**, **Ritme Saku** explainable alert card (metric + threshold + supportive copy), and contextual **Financial Playground (`FP-01`)** / **Panduan Belajar (`LC-01`)** strip.
5. **`CORE-05` Profil (Tab 5):**
   - User profile card (synthetic demo persona), account preferences, privacy & consent status (including under-18 guardian acknowledgement disclosure), and dedicated entry row **`Sumber Dana & Koneksi Akun`** with `Konsep — Belum Tersedia` badge -> `CA-01`.

---

## 3. Five-Pillar Mobile Screen Specifications

### 3.1 Pillar 01 — Financial Health Check (`FH-01`–`FH-04`)
- **`FH-01` Financial Health Overview:**
  - Top bar with Back button + title `Financial Health Check`.
  - Persistent amber/accent notice: `Data Ilustrasi · Model Skor Belum Divalidasi`.
  - Interactive **Data Readiness Switcher** (for discovery/prototype review): `SUFFICIENT` (`Data cukup`), `LIMITED` (`Data terbatas`), `INSUFFICIENT` (`Data belum cukup`), `UNKNOWN` (`Status tidak diketahui`).
  - When `SUFFICIENT` or `LIMITED`: Displays calm circular/linear illustrative indicator summary, evaluation period (`18 Nov – 1 Des 2026`), completeness (`14/14 hari terkonfirmasi` or `7/14 hari`), non-judgmental summary sentence (from Blueprint §6), and action links to `FH-02`, `FH-03`, `FH-04`.
  - When `INSUFFICIENT` or `UNKNOWN`: **Withholds total score completely** (shows empty/limitation card explaining why `UNKNOWN`/`INCOMPLETE` is never treated as `Rp0` and never penalized) + primary CTA `Lengkapi Tracking Harian`.
- **`FH-02` Health Score Explanation:**
  - Structured breakdown cards: `Periode Evaluasi`, `Jumlah & Kelengkapan Data`, `Dasar Perhitungan (Ilustrasi)`, `7 Prinsip Evaluasi Adil` (e.g., uang saku kecil tidak diberi penalti, bukan penilaian kredit), and `Keterbatasan Hasil`.
- **`FH-03` Financial Indicators:**
  - Five expandable/readable indicator rows:
    1. `Spending Awareness` (Pemahaman terhadap pengeluaran)
    2. `Budget Discipline` (Pengelolaan anggaran)
    3. `Saving Habit` (Kebiasaan menyisihkan uang — explicitly notes partial/optional data input)
    4. `Financial Consistency` (Konsistensi pencatatan)
    5. `Emergency Readiness` (Persiapan pengeluaran tak terduga — explicitly notes unconfigured emergency fund is not penalized as `Rp0` failure)
- **`FH-04` Recommendations & Improvement Plan:**
  - Prioritized 3-step non-judgmental plan with checkboxes (in-memory demo) and direct deep-links to `Anggaran`, `Tracking`, `Scenario Lab`, and `Learning Companion (LC-02)`.

### 3.2 Hub — Financial Playground (`FP-01`)
- **`FP-01` Financial Playground:**
  - Calm header: `Financial Playground` + subtitle `Ruang aman untuk berlatih keputusan keuangan tanpa mengubah saldo aktualmu.`
  - Info badge: `Mode Simulasi & Belajar · Saldo Aktual Aman`.
  - Three structured entry cards (progressive disclosure — never crowded):
    1. **Scenario Lab** (`P1`) — *"Atur Uang Sakumu Selama 7 Hari (Rp500.000)"* -> `SL-01`
    2. **What If?** (`P1`) — *"Simulasi dampak sebelum membeli barang"* -> `WF-01`
    3. **Financial Learning Companion** (`P2`) — *"Materi mikro kontekstual dari 7 kategori (tanpa kuis)"* -> `LC-01`

### 3.3 Pillar 02 — Scenario Lab (`SL-01`–`SL-05`)
- **`SL-01` Scenario Selection:** Active flagship card *"Atur Uang Sakumu Selama 7 Hari"* (`Rp500.000`, `3–4 menit`, `Simulasi`) + 2 clearly labeled preview scenario cards (*"Minggu Ujian & Tugas Kelompok"*, *"Rencana Liburan Singkat"*).
- **`SL-02` Scenario Introduction:** Challenge brief, 7-day timeline, `Rp500.000` simulation capital card, 3 simple rules, and primary CTA `Mulai Alokasi`.
- **`SL-03` Budget Allocation:** Sticky summary strip (`Modal: Rp500.000`, `Dialokasikan`, `Sisa/Selisih`), 5 category inputs/steppers (`Makanan`, `Transportasi`, `Kebutuhan Kuliah`, `Hiburan`, `Tabungan`) in integer Rupiah (`±Rp25.000` quick buttons + direct numeric input), helpful neutral starter presets (`Seimbang`, `Fokus Tabungan`, `Atur Sendiri` — explicitly noting no single pattern is universally right), inline validation preventing advance until total == `Rp500.000`.
- **`SL-04` Unexpected Event & Decision Adjustment:** Alert panel (`Kejadian Tak Terduga Hari ke-4: Cetak & jilid tugas kuliah mendadak Rp75.000`), interactive sliders/inputs to deduct `Rp75.000` from user-chosen categories (`Tabungan`, `Hiburan`, `Makanan`, etc.) without allowing negative category balances, live remaining gap indicator (`Rp0 tersisa untuk ditutup`).
- **`SL-05` Scenario Result & Financial Reflection:** Evaluates the 5 Blueprint dimensions (Kesesuaian anggaran, Pemenuhan kebutuhan pokok, Adaptasi kejadian tak terduga, Pemahaman konsekuensi, Refleksi), before/after comparison bars, interactive reflection choice chip, and contextual recommendation card -> `LC-02` (*"Bagaimana Menentukan Prioritas Pengeluaran?"*).

### 3.4 Pillar 03 — What If? (`WF-01`–`WF-04`)
- **`WF-01` What If Introduction:** Explains 3-step flow with prominent `SIMULASI HIPOTETIS` chip and CTA `Mulai Simulasi Pembelian`.
- **`WF-02` Purchase Simulation:** Editable simulation balance (default `Rp800.000`), item label (default `Headphone / Keinginan`), category selector (`Hiburan`, `Makanan`, `Kebutuhan Kuliah`, `Transportasi`, `Lainnya`), integer Rupiah purchase input (default `Rp250.000`) with quick-amount chips (`Rp50.000`, `Rp150.000`, `Rp250.000`, `Rp400.000`), inline integer validation, and CTA `Lihat Dampak Simulasi`.
- **`WF-03` Impact Analysis:** Prominent banner `Simulasi Hipotetis — Saldo Aktual Tidak Berubah`; side-by-side `Saldo Simulasi Awal (Rp800.000)` -> `Saldo Setelah Simulasi (Rp550.000)` (`-Rp250.000 / 31%`), visual comparison bar (solid baseline vs dashed hypothetical delta), category budget impact (`Anggaran Hiburan` simulated utilization), optional savings target impact (with transparent disclosure when unconfigured), and CTA `Bandingkan Alternatif`.
- **`WF-04` Alternative Comparison & Reflection:** 3 non-judgmental option cards:
  1. *Beli Sekarang* (`Rp250.000` -> sisa `Rp550.000`)
  2. *Cari Alternatif Lebih Hemat* (`Rp150.000` -> sisa `Rp650.000`, hemat `Rp100.000`)
  3. *Tunda 7 Hari & Sisihkan Bertahap* (`Rp0` hari ini -> sisa tetap `Rp800.000`)
  Followed by in-memory reflection buttons (`Aku mau tunda dulu`, `Aku pilih alternatif hemat`, `Tetap lanjut setelah cek anggaran`) — explicitly zero save to real transactions.

### 3.5 Pillar 04 — Financial Learning Companion (`LC-01`–`LC-02`, Zero Quiz)
- **`LC-01` Learning Home:** Contextual recommendation banner reacting to recent Scenario Lab / What If / Financial Health session, horizontal scrollable filter chips for all **7 Blueprint categories** (`Financial Fundamentals`, `Needs vs Wants`, `Budgeting`, `Saving Habits`, `Financial Planning`, `Responsible Spending`, `Financial Decision Making`), progress summary (`X dari Y materi dibaca`), and clean micro-lesson cards (`reading time`, category chip, `Pelajari` CTA). Zero quiz tab or score counter.
- **`LC-02` Learning Detail & Reflection:** Back navigation, category badge, `max-w-prose` readable body (`16px/1.6`), concrete student Rupiah example box, 3-point actionable checklist, non-graded self-reflection prompt (`Apa satu langkah kecil yang ingin kamu coba minggu ini?`), `Tandai Selesai` (`read -> completed` toggle in memory), contextual next action (`Coba di What If?` / `Atur Anggaran`), and subtle governance note explaining `LC-03`/`LC-04` quizzes are intentionally excluded per `FR-19 REMOVED`.

### 3.6 Pillar 05 — Connected Financial Accounts (`CA-01`–`CA-08` — Visual-Only Mockup)
Every screen carries a high-contrast persistent concept banner: **`Konsep — Belum Tersedia · Prototype Visual · Data Ilustrasi · Koneksi belum diaktifkan`**.
- **`CA-01` Connected Accounts & Unified Overview:** Illustrative consolidated total (`Rp2.650.000` = `Bank Rp1.500.000` + `E-Wallet Rp350.000` + `Cash Rp300.000` + `Other Savings Rp500.000`) with explicit partial-data warning (`Total hanya mencakup sumber ilustrasi yang tampil — bukan posisi finansial penuh`). Lists **6 fictional accounts** demonstrating all 6 mandatory UX states:
  1. `Bank Nusantara Ilustrasi` — **`Connected Account`** *(Ilustrasi)*
  2. `Kas Tunai Pribadi` — **`Manual Account`**
  3. `Dompet Saku Ilustrasi (CSV)` — **`Import-Based Account`** *(Ilustrasi)*
  4. `Tabungan Kampus Ilustrasi` — **`Disconnected Account`**
  5. `E-Wallet Cepat Ilustrasi` — **`Sync Failed`** *(Saldo terakhir tetap ditahan — tidak diubah menjadi Rp0)*
  6. `Bank Pelajar Ilustrasi` — **`Authorization Expired`**
- **`CA-02` Add Financial Source:** Hybrid Connection choice cards (`Catat Manual` [Aktif di MVP], `Import Mutasi CSV` [Konsep -> `CA-08`], `Koneksi Otomatis via Mitra` [Konsep -> `CA-03`]).
- **`CA-03` Connection Consent:** Mockup read-only consent summary (scope: saldo & riwayat transaksi baca-saja, tidak bisa transfer, dapat dicabut kapan saja, kelayakan usia `18+` & pengakuan wali untuk `<18`), CTA `Lihat Simulasi Layar Otorisasi (Konsep)` -> `CA-04`.
- **`CA-04` Account Authorization:** Non-operational mockup showing how an external regulated partner screen would work **without ever asking for Bank PIN, Password, or OTP** inside SAKUVA. Zero input fields; only `Kembali ke Konsep Sumber Dana`.
- **`CA-05` Sync Status:** Illustrative sync timeline showing `last_successful_sync`, `last_attempted_sync`, failed-sync non-zero rule, and data freshness badges.
- **`CA-06` Account Details:** Account metadata (`Account Reference`, `Institution`, `Account Type`, `Connection Status`, `Consent Status`, `Data Source`, `Data Freshness`), transfer-reconciliation callout (*"Transfer antar akun milik sendiri tidak dihitung sebagai pemasukan/pengeluaran baru"*), and button `Lihat Konsep Putuskan Koneksi` -> `CA-07`.
- **`CA-07` Disconnect Account:** Non-operational confirmation mockup specifying exactly what disconnecting would stop (sync stops, historical data clarity preserved) with disabled/illustrative action notice.
- **`CA-08` Import Statement:** Static illustrative CSV preview table (3 fictional rows), category-mapping chip preview, duplicate-detection warning badge (`Potensi duplikat terdeteksi — dilewati`), and non-operational `Konfirmasi Import (Non-Aktif di Prototype)`.
