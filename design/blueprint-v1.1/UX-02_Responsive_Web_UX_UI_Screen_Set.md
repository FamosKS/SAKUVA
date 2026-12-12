# UX-02 — Responsive Web UX/UI Screen Set Specification
**Project:** SAKUVA — Smart Allowance & Personal Finance Intelligence for Young People  
**Authoritative Design Source:** [`docs/SAKUVA_Design_System_v1.0.md`](file:///d:/Flutter/sakuva/docs/SAKUVA_Design_System_v1.0.md) (§1.7, §2.6, §4)  
**Product Scope:** [`docs/SAKUVA_Product_Innovation_Blueprint_v1.1.md`](file:///d:/Flutter/sakuva/docs/SAKUVA_Product_Innovation_Blueprint_v1.1.md) (§10, §11)  
**Date:** `2026-12-02`

---

## 1. Responsive Web Layout Grid (`[Design System v1.0 §1.7 & §2.6]`)

Same visual identity, semantic tokens, typography, and calm financial hierarchy as mobile — zero separate web branding.

| Breakpoint | Shell Layout | Grid Columns | Gutters / Page Padding | Navigation Pattern |
|---|---|---|---|---|
| **Mobile `<640px`** | Single column | `4` columns | `16px` gutter / `16px` pad | 5-tab bottom navigation (`Beranda, Transaksi, Anggaran, Insight, Profil`) |
| **Tablet `640–1023px`** | Collapsible drawer + `64px` top bar | `8` columns | `24px` gutter / `24px` pad | 2-column KPI grid; stacked secondary panels |
| **Desktop `1024–1279px`** | **`248px` fixed sidebar + `64px` top bar** | `12` columns | `24px` gutter / `24–32px` pad | Persistent left sidebar; 3-column KPI & side-by-side detail panels |
| **Wide `>=1280px`** | **`248px` fixed sidebar + `64px` top bar** | `12` columns (`max-w-[1280px]` centered) | `24px` gutter / `32px` pad | Persistent left sidebar; split workspace for simulations & analytics |

---

## 2. Desktop User Portal Architecture (`248px` Sidebar + `64px` Top Bar)

### 2.1 Left Sidebar Structure (`248px`)
- **Brand Header:** SAKUVA mark + `"Uangmu, Lebih Terarah."` + mode badge (`Portal Pengguna`).
- **Group 1 — Keuangan Utama:**
  - `Beranda` (`CORE-01`)
  - `Transaksi` (`CORE-02`)
  - `Anggaran` (`CORE-03`)
  - `Insight & Prediksi` (`CORE-04`)
- **Group 2 — Inovasi & Belajar:**
  - `Financial Health` (`FH-01`–`FH-04`)
  - `Financial Playground` (`FP-01`: `Scenario Lab`, `What If?`, `Panduan Belajar`)
- **Group 3 — Akun & Sumber Dana:**
  - `Profil & Privasi` (`CORE-05`)
  - `Sumber Dana` + compact badge `Konsep` (`CA-01`–`CA-08`)
- **Active State (`[Design System v1.0 §2.6]`):** `bg-secondary` (`#E2F6EB`), `text-primary` (`#143D35`), `600` weight label + filled/accent icon (never only a thin hairline).

### 2.2 Top Bar (`64px`)
- Left: Current page breadcrumb / Back button when inside a sub-flow (`Financial Playground > Scenario Lab > Alokasi`).
- Right: Period context pill (`Des 2026 · Asia/Jakarta`), data-classification indicator (`Data Aktual` vs `Mode Simulasi` vs `Konsep — Belum Tersedia`), and Light/Dark token preview toggle (Light default).

---

## 3. Desktop Multi-Column Screen Translations (12-Column Grid)

| Flow / Screen | Desktop 12-Column Composition | Key Advantage Over Mobile |
|---|---|---|
| **Beranda (`CORE-01`)** | Top row: 4-col Deep Forest Saldo Hero + 8-col 2×2 KPI & Quick Action grid. Bottom row: 7-col `Ritme Saku` + 5-col `Financial Health` & `Financial Playground` entry cards. | Immediate side-by-side view of actual balance, rhythm, and sandbox shortcuts without vertical fatigue. |
| **Financial Health (`FH-01`–`FH-04`)** | Left 5 cols: Data Readiness selector + Illustrative Score summary + `FH-02` Calculation Basis/Limitations. Right 7 cols: `FH-03` 5-Indicator accordion table + `FH-04` Improvement Plan checklist. | Lets students compare readiness, indicators, and recommendations simultaneously. |
| **Financial Playground (`FP-01`)** | Full-width calm simulation banner + 3-column (`4+4+4`) balanced card grid for `Scenario Lab`, `What If?`, and `Learning Companion`. | Clear equal visual footing across all 3 interactive pillars. |
| **Scenario Lab (`SL-03` & `SL-04`)** | Split workspace (`7+5` cols): Left 7 cols = 5 category allocation inputs/steppers; Right 5 cols = sticky live `Rp500.000` budget gauge, proportional stacked bar, and `SL-04` Unexpected Event panel. | Zero scrolling back and forth between inputs and remaining Rupiah total. |
| **What If? (`WF-02`–`WF-04`)** | Split workspace (`5+7` cols): Left 5 cols = Hypothetical Purchase form (`Rp800.000` balance, `Rp250.000` item, category); Right 7 cols = live `Rp550.000` Impact Analysis chart + 3-column Alternative Comparison cards. | Instantaneous visual feedback as amount changes, clearly framed in `Simulasi Hipotetis` styling. |
| **Learning Companion (`LC-01`–`LC-02`)** | `LC-01`: 7-category filter bar + 3-col lesson grid + top contextual recommendation strip. `LC-02`: Centered `max-w-prose` (`8` cols) reading canvas + `4`-col sticky Reflection & Next Action rail. Zero quiz panels. | Comfortable reading measure (`60–72ch`) alongside practical reflection controls. |
| **Connected Accounts (`CA-01`–`CA-08` — Visual Only)** | Full-width `Konsep — Belum Tersedia · Data Ilustrasi` banner; 4-col Unified Illustrative Overview + 8-col 6-state account table/cards with provenance chips and mockup navigation drawers (`CA-02`–`CA-08`). | Clearly exposes all 6 account states (`Connected`, `Manual`, `Import-Based`, `Disconnected`, `Sync Failed`, `Auth Expired`) and transfer reconciliation rules at a glance. |

---

## 4. Admin Portal Conceptual Extensions (`[Blueprint v1.1 §10]`)

Consistent with SAKUVA's locked privacy boundary and `FR-19 REMOVED` (zero `Kuis` menu):
- **Sidebar (`248px`):** `Beranda Admin`, `Analitik Agregat`, `CMS Panduan`, `Aturan Perilaku`, `Log Audit`.
- **Conceptual Aggregate Analytics Additions (Strictly `n >= 5` Cohort-Suppressed, Zero Individual Balances/Transactions):**
  - `Scenario Lab Completion Rate` (aggregate count & % completion across `n >= 5` cohorts).
  - `What If? Simulation Usage` (aggregate session volume, zero personal amounts/items).
  - `Learning Companion Completion` (existing aggregate learning progress; **zero quiz scores**).
  - *(Future conditional ops only if Pillar 05 is ever approved)*: `Sync Health Rate`, `Provider Uptime`, `Non-PII Error Rate` — explicitly omitting any individual account number, balance, or transaction record.
